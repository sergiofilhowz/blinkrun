# net

The network of Blinkrun: URLs, HTTP/1.1, WebSockets, TLS, and what a browser does with them (cookies, cache, CORS, redirects),
as Chromium 145 does it. It depends on `std` only.

## The two halves

1. **I/O** (`net`): `net::Pool` runs requests and sockets in tasks of the loop's task group. They hold no state that
   needs a decision; they send `net::Event`s into one bounded channel, so a slow page slows the server down.
2. **Decisions** (every other module): plain structs that the loop owns and functions without I/O. The clock is an argument
   (seconds since 1970).

| Call | What it does |
| --- | --- |
| `spawn pool.run_request(request, stop, sender, io)` | One hop. `Responded`, then any number of `Data`; the last of them has `end`. Or one `Failed`. `report_upload` adds `Sent`. |
| `pool.start(request, io)`, `pool.read(mut e, io)`, `pool.close(e, io)` | The same without events, for a task of its own (`page.request`, Node's `http`). |
| `pool.add_socket(id)`, then `spawn pool.run_socket(request, protocols, stop, sender, io)` | `Opened`, `Received` with all messages of one read, `Sent`, one `Closed`. Or one `Failed` before it opened. |
| `pool.send(id, message)`, `pool.close_socket(id, code, reason)` | Never wait. |
| `stop.request()` on the loop's own `Stop`, whose `stop.after(0s)` the task got | Aborts. |
| `session->begin(mut f, now)`, `session->answered(mut f, …)`, `session->received(mut f, bytes, ended)` | A whole `fetch` with its preflight, redirects, cookies, cache and login, as steps: `Send`, `Answer`, `Fail`, `Elsewhere`. |
| `session->screen(mut f, own event, now)`, `f.is_withheld` | What the pool tells of `f.wire` goes through here before anything else, and what comes back is dealt with: mostly the event itself. A page that asks another origin without CORS is kept from documents and data (Chromium's opaque response blocking): the answer waits in `f` until up to 1024 bytes of its body are here, and then goes on in one piece, or `Failed` with `net::ERR_BLOCKED_BY_ORB` takes its place. `fetch` and `rel=prefetch` get an answer without headers and body instead. With `is_withheld` the request can be stopped. What a route of the test answers doesn't go through it. |
| `f.encoded`, `f.was_asked`, `f.recalled` | For `performance` and for tests: how long the body was on the wire (the caller sets it from `Completion.content_bytes` before the last `received`; the cache remembers it), whether a server was asked for the last address, and the addresses that the cache answered by itself since the caller last emptied the list. |
| `answer.outside` | What a server elsewhere said (status, its words, all headers) when the answer is opaque: a script element fires `error` for a 404, a style sheet needs its type. Also where a redirect leads that is followed by hand (`redirect: "manual"`). For the engine only: script must not learn of it. |
| `answer.referrer` | What `Referer` said to the last address: the `document.referrer` of a page that a navigation makes. For the engine only as well. |
| `f.media()` | For `<video>` and `<audio>`, also when the answer is opaque: `Unusable` (error 4), `Whole` (no seeking) or `Parts`. For the engine only: script must not learn of it. |
| `bodies->sending(ask, mut request)`, `bodies->heard(mut event)`, `bodies->drop(id)` | The store of files for the whole process, between the pool and the contexts: see below. |
| `session->socket_request(…)`, `session->socket_opened(…)` | The handshake of a WebSocket, and the cookies of its answer. |

`cmd/loop/main.kova` is a whole loop in under 200 lines. Its heart:

```kova
// One for each context, one for each request.
var session = fetch::Session.new(chromium::Identity.headless(), 64 << 20)
var f = fetch::Fetch.new(own ask, own body, top_site, "fetch")
let step: fetch::Step = session->begin(mut f, now)
match step {
    fetch::Step.Send => spawn pool.run_request(step.request.clone(), stop.after(0s), sender.clone(), io)
    fetch::Step.Answer => {}     // What the page sees; with `body` when it came from the cache.
    fetch::Step.Fail => {}       // `failure.text()` is `net::ERR_…`; `text` is for the console.
    fetch::Step.Elsewhere => {}  // `blob:`, `file:`, `about:`: the loop answers itself.
}
// An event belongs to the fetch whose `wire` is `event.id()`; one with an older `wire` is the body of a redirect: drop it. The others go
// through `session->screen`, which gives back what to deal with. On `Responded`: `session->answered`, then do as its step says, and give
// the body to `session->received`.
```

A page fills in a `chromium::Ask`: address, origin, method, its own headers, mode, destination, credentials, cache, redirect,
referrer and policy. The headers that go out follow from it.

## Modules

`url` (parser, setters, `URLSearchParams`, origins, sites), `idna`, `headers`, `http1`, `inflate`, `zstd`, `brotli`, `tls`, `ws`,
`mime` (types and sniffing), `date`, `cookies` (`Jar`; `to_json` and `from_json` in Playwright's shape), `chromium` (headers,
referrers, identity), `redirect`, `cors`, `orb` (which opaque answers are kept back), `cache`, `bodies`, `login` (Basic, Digest, the proxy's bypass list), `sri`, `data_url` (also ranges of
blobs), `form` (multipart, urlencoded, `Content-Disposition`, names of downloads), `glob` (Playwright's URL patterns), `fetch`
(all of it together), `serve` and `site` (servers).

`site::Site` serves a built app as `vite preview` does. From the shell:
`preview dist --port 4173 --proxy /api=http://localhost:5201 --proxy /ws=ws://localhost:5203`. A rule cuts its prefix off.

## Files that contexts share

Every test has a new context with an empty cache, so every test loads all files of the application again, and most servers compress them
again for each. `bodies::Bodies` keeps those files for the process. When a context asks for one that another got before, the request goes out
with `If-None-Match` and `If-Modified-Since`, and a 304 becomes the whole 200 that the server would have sent: stored body, status, headers
(the 304's over them), `Content-Encoding` and the sizes of all of it. **So a server sees conditional requests where Chromium would send plain ones**;
`BLINKRUN_SHARED_BODIES=0` turns that off. A test sees no difference, and because the server is asked every time, no old file is ever used.

- Only `GET`s for scripts, styles, fonts and images. Not with `Authorization`, `Range` or an `If-…` header, nor when the page or the test said
  `Cache-Control`, `Pragma`, `no-store` or `reload`. What `fetch()` and XHR ask for goes out as it is.
- Only 200s with an `ETag`, without `Set-Cookie`, `no-store`, `private` or a `Vary` on `*`, `Cookie` or `Authorization`. `Accept-Encoding` and the other
  fields of `Vary` have to be the same. Any other answer takes the place of what is stored.
- A `Set-Cookie` in a 304 goes to the context that asked, and isn't kept.
- What was used least recently goes when the limit is passed. A body stays while a request asks after it, also if a newer one came meanwhile.
- Two servers that use one port after another, with one `ETag` for different files, would be mixed up: an `ETag` has to change with its file.

`tools/check_bodies.sh` compares all that a test sees over eight contexts with the store and without (cookies, changed files, routes, a reload).

## Results

Checked with public suites:

| Suite | Passed |
| --- | --- |
| WPT `urltestdata` / `setters_tests` / `toascii` | 987 of 987 / 284 of 284 / 87 of 87 |
| WPT `IdnaTestV2` / `IdnaTestV2-removed` | 2,665 of 2,676 (10 use code points without a meaning in Unicode 16, one is an empty host) / 20 of 20 |
| WPT `percent-encoding` | 12 of 18; the others want legacy charsets |

Compared with the original (needs `kova build`, docker for Chromium):

| Tool | Against | As the original |
| --- | --- | --- |
| `tools/check_cookies.py` | Chromium | 688 of 688 jobs |
| `tools/check_fetch.py` | Chromium | requests 352, their order 349, what script sees 354, cookies 356, console 355, of 356 jobs |
| `tools/check_pure.py` | Playwright (globs), Chromium (the rest) | globs 33,440 of 33,440, `data:` 50 of 50, forms 7 of 7, bodies that `formData()` reads or refuses 3,520 of 3,520, names of downloads 66 of 68, integrity 8 of 8, what `<audio>` makes of an answer 29 of 29 |
| `tools/check_codecs.py` | reference encoders | 1072 streams right, 0 wrong, no crash on broken input |
| `tools/check_bodies.sh` | Blinkrun without the shared files | all of some 15,250 values |
| `tools/check_ends.sh` | Chromium | 84 of 84: ways in which a connection ends before, in or after an answer (plain, TLS 1.3 and 1.2, with `close_notify`, without, in the middle of a record, reset), and heads with a NUL byte |
| `tools/check_kept.sh` | Chromium | the headers that the cache keeps and a 304 renews (345 lines), the sizes that a page reads of 28 answers, 12 writes to servers that hang up, and which answers of other origins a page is kept from (some 14,000: 53 types, 70 bodies and 4,000 at random, 8 statuses, `nosniff`) with what a test hears of them (110 lines), and what 30 clicks on links with `download` save and ask: nothing differs |
| `tools/oracle/serve_check.sh dist` | Chromium as the client | a built app, ranges, the proxy, 5,000 messages on a WebSocket |

`integrity` was compared with hashes made by Python, not with Chromium. `order` leaves out requests with headers of the script's
own. The file server was compared with `vite preview` over the 323 files of a real build: every plain `GET` had the same status,
body, type, length and `Cache-Control`. It differs on purpose with `Range` (RFC 9110; Vite reads `bytes=-5` as `0-5`, and ignores ranges of the
`index.html` that stands in for a route) and with paths that leave the root (404).

`kova test`: 99 tests; the simulated ones passed with 25 seeds.

Speed on this computer, the client on one core and the server on another, with bounds checks on (`cmd/bench_net`, `cmd/unpack -q`):

| | |
| --- | --- |
| small keep-alive `GET`s, 6 at a time | 104,000 a second |
| the same, one at a time | 57,000 to 67,000 a second |
| large bodies | 13 GB/s |
| small WebSocket messages | 5.3 million a second, many to a read |
| a page's 60 files, 3.6 MB, from the shared store instead of the wire | 0.1 ms, with the copy that the page gets |
| gzip / zstd / Brotli | 610 / 400 / 210 to 290 MB/s of JavaScript |

## Decisions

- The pool gives 6 places to a scheme, host and port. A waiting request gets the next free place by `priority`. A connection that died while it was idle is replaced once, in silence. Before what must not come twice (`POST`, `PUT`…) the pool looks whether the server has hung up, for 60 µs; Chromium looks before a `GET` as well.
- TLS is a copy of `std::tls`'s client (`NOTICE.md`), so that it can ignore certificates, split into two halves and take over a connection in use (`client_over`). A self-signed certificate that is itself among the roots is trusted, as in Node; `client_showing` also gives the certificate that was refused.
- A TLS peer that ends without `close_notify` has ended, as for Chromium and Node: what is missing shows in the lengths and chunks of HTTP. A head that is cut off is an error over TLS only.
- What the cache keeps of an answer's headers, and what a 304 renews, follows Chromium's lists: nothing of the connection, of cookies or of logins; an `ETag` stays what it was.
- WebSockets take compressed messages and send plain ones.
- `Host`, `Connection` and `Content-Length` are written in front when the request has none.
- `extraHTTPHeaders` count as the page's own headers: they cause preflights, as in Chromium, and don't go with WebSockets.
- A picture from another site is never worth a login, as in Chromium.
- Mixed content and CSP are judged by `web`, before a `Fetch` begins.

## Missing, or different from Chromium

- HTTP/2, HTTP/3, SOCKS proxies, client certificates, Ed25519 certificates, HSTS, NTLM and Negotiate.
- `stale-while-revalidate`: the answer is asked for anew instead of behind the page's back.
- `fetch` with `keepalive` and beacons follow 20 redirects; in Chromium 19, as navigations and workers do here too.
- The cache doesn't put ranges together, and keeps answers that came over an ignored certificate, which Chromium doesn't.
- Two or more headers of the script's own may go out in another order: Chromium's comes from a hash table.
- `extraHTTPHeaders` with `Cookie`, `Origin`, `User-Agent` or `If-None-Match` differ in redirects to another site and in preflights.
- A WebSocket to an unsafe port is tried. A login isn't answered in a handshake.
- After `split()`, the TLS reader can't answer a `KeyUpdate`.
- The proxy of `site` reads a whole upload before it passes it on.
- A download named only of characters like `?` gets underscores where Chromium takes the address's name.
- A link with `download` whose server leads to another origin saves what is there, under the link's name if the answer has none. Chromium goes there, as after any other link.
- A test hears of the request of a link with `download`. Playwright with Chromium says nothing of it, only of the download.
