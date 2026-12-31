# The native half of `play`

`packages/play/src` is what `packages/play/lib/native.d.ts` promises, over `js`, `web`, `net`, `gfx`, `css` and `dom`. This page holds the decisions that
the code can't tell. How a page itself works is in WEB.md; what the library does with all this in PLAY.md.

## Shape

| Module | Holds |
|---|---|
| `play` | `Host` (the `jsvm::Host` of the test realm): the loop, `N`'s functions (`node_*.kova`, `to_browser.kova`), modules, scripts and the cache of compiled code |
| `play::browser` | Contexts, pages, waiting operations, actions, routing, sockets, downloads, dialogs, DevTools sessions, pictures, PDF, recordings, traces |
| `play::selector`, `play::aria` | Playwright's selectors over a `dom::Dom`: parser, engines, roles and names, ARIA snapshots, the generator. Pure: what they must know of styles, boxes and form state comes through `selector::View`, which is read only |
| `play::os` | What a native must do at once, without `std::Io` (natives get none): files, processes, clocks, terminal, over libc (`c.h`) |
| `play::wire` | The tasks beside the loop, and the messages between processes |
| `play::clone` | Values that go from one realm to another, by the rules of `page.evaluate` |
| `play::syntax`, `coding`, `zip`, `pattern`, `pictures`, `video` | CSS as Playwright parses it, encodings, zip files, globs and regular expressions over `text::regexp`, the comparison of pictures, VP8 and WebM |
| `play::library` | `packages/play/lib`, embedded (`tools/embed.mjs` writes `lib/library.c`) |

Written by tools: `native_table.kova` (`node tools/natives.mjs`, from native.d.ts), `browser/helper_source.kova` and `clock_source.kova`
(`node tools/helper.mjs`), `browser/layout_table.kova` (`tools/keyboard.mjs`).

## The loop

- One thread owns all state: the test realm, the contexts, the pages. Tasks do the I/O and send `wire::Event`s into one inbox; the loop sleeps in it until an
  event or the nearest deadline. Nothing polls. Many events that wait together are taken together.
- A native only makes a `Command` or a promise and returns; the page obeys in its turn. What a turn has to say (`Out`: answers, events) lies in `Ways` until the
  loop tells the realm. After an answer the test's next command is there as a rule, so that pages and the realm take turns without sleeping (`ROUNDS`), and
  only then the network is heard again.
- Order within a turn (`browser/turn.kova`): commands, what came from the network, letters of other pages, tasks, a frame when one is due, waiting operations
  when something moved, the page's events.
- `web` ends a page's turn after 12 ms (`turn_ms`), wherever it stands. Waiting operations look at the page only when it has done what was due, or after five such
  turns when it never ends (`run_due`): else a loaded machine shows a test a picture without its size, whose bytes come in the next task.
- The realm's collector runs at the end of a round when `vm.wants_collection()` says so: between tasks nothing but roots holds values. A page's collector runs after
  its tasks and at the end of each turn, as what a test evaluates is no task of the page.
- Time comes from `Host.clock()`; the browser gets it as `ways.now`. A virtual clock would go there. `page.clock` is Playwright's own (`browser/clock.js`), in the page.
- `Stand`: while somebody listens to `dialog`, the page's turn runs on a pthread, because `confirm()` must block its script while the test realm answers. The loop
  waits for that thread, except while a dialog shows: then what the page had borrowed goes back, a placeholder takes its commands, and the other
  contexts go on. Nobody listens: no thread, the dialog is dismissed at once.

## What belongs to whom

- Ids: contexts, pages and downloads count from 1 in one row; frames, handles and requests have the page's or context's id in their upper half, so an id says where to look.
- `web::Shared` (jar, storage, permissions, clipboard, blob URLs) belongs to the context and lies in a page only during its turn. `Shared.machine` (fonts, what was
  measured of them, decoded pictures) belongs to the browser and goes along: one `FontSystem` for the process. Fonts are opened when the first context is made, from
  fontconfig's usual folders or `BLINKRUN_FONTS`.
- A permission without a name says that something was granted to its origin: `navigator.permissions` answers `prompt` until then and `denied` for all else afterwards.
- The last 200 lines of a page's console stay with the page, with their values until the document goes, and the records of its last 100 requests with the context,
  without the bodies (`browser/past.kova`): `page.consoleMessages()` and `page.requests()` tell what nobody listened to. Both lose a tenth at a time, as in Playwright.
- Tabs of which one was opened by a script of the other see into each other's windows: for the turn of one the others lie in `shared.lent` (`Context.lend_tabs`), and
  a script that opens a window has its tab at once (`page.open_now`); the page is made around it after the turn.
- Each document is a realm of its own, cloned from one template. Handles into a document die with it. Events of a document that went, which come before the
  `Committed` of its follower, are told without their values (`is_of_the_past`).
- Compiled code is lent to the page for its turn, like the fonts. On disk it lies in the project's `node_modules/.cache/blinkrun` (or `BLINKRUN_CACHE`),
  by the hash of the source and the stamp of the program.

## Waiting operations

`act`, `expect`, `waitForFunction`, `goto`… are records (`browser/wait.kova`), tried when made and again when `tab.version()` moved or when Playwright's pause
between two tries is over (0, 20, 100, 100, 500 ms for actions; 100, 250, 500, 1000 for assertions). Before each try (`browser/checks.kova`) the main frame's pending
navigation is waited for and locator handlers get their chance.

Engines of the test's own (`selectors.register`, `browser/engines.kova`) are script, and the native engine calls none: it notes what it would have to ask them, the page
answers all of that, and the selector runs again until nothing is left to ask. So they work wherever a selector does, and cost nothing where there are none.

A page that answers at once shows races that Chromium's slowness hides, in applications and in tests. These rules keep what tests rely on without knowing, and
each has its test in `oracle/projects/native`:

- An element stands still when it has the same box in two frames (`stands_still`), at least 15 ms apart as in Playwright: ours come as soon as a turn
  ends, and within a tenth of a millisecond nothing gets anywhere. Frames are asked for only while something may move. An element that moved is
  followed frame by frame, where Playwright sleeps up to 500 ms.
- Chromium puts input before all else a page has to do. No timer, no message and no frame of the page comes between the move, the button's way down and its way up
  that a click consists of, nor between keys that are typed; what they asked for comes after the last of them (`between.spec.ts`). Moves of their own
  (`page.mouse.move`, `dragTo`) have a frame before the next event (`let_draw`), as Chromium hands moves over when a frame begins: dnd-kit measures in it.
- While the page waits for the network (`expects_answers`: requests under way, something said on a WebSocket within the last second that nothing has come after,
  or tasks due), what missed at its first look holds back until Playwright would have
  looked again, and a click at least two frames; not a moment longer than the network needs (`holds_back`). A list that comes with the next answer is then there
  before the click that follows its button. The time counts from when the page was looked at (`Page.clock`), not from the turn's beginning, and what came meanwhile
  is heard first (`Page.heard`).
- While a page is being left, what only reads waits for the new document (`leaving.kova`); a click or a key waits for the navigation that it began.
- A worker is evaluated in like a frame, under its own number. What is asked of it before its script has come waits for that script, which
  in Chromium runs before anything the test can ask.
- What a test hears keeps the order in which the page did it: what a turn has said and what it wants of the loop, requests among it, are merged (`Wish.after`).
  A document's request ends after `framenavigated` and after what the document asked for while it was read, before `domcontentloaded` (`Page.end_documents`);
  another one that was answered with a status from 400 on ends after the console's line about it (`Page.tell_end`).
- A request that writes is not cut off with its page or document for a second (`Flight.part`): in Chromium it is long on its way when a quick test closes or reloads.

The order of checks, the texts and the logs are those of Playwright 1.58's `dom.ts`, `frames.ts` and injected script. `log.kova` keeps a line that repeats a limited
number of times: the library folds them. How often something was retried depends on the machine, so comparisons differ there and nowhere else.

The selector engine holds what it computes (roles, names, texts) by the DOM's version. `tools/oracle`'s counterpart here is `oracle/selectors.mjs`: the real injected
script over the same pages, replayed by `src/fake/replay.kova` against a page without layout.

## Scripts that never end

A page has no process of its own here: a script of it that never ends would hold the test, its time limit and the whole worker. So the library says until when the
present test, hook or fixture may run (`N.limitScripts`), each turn of a page takes that as `web::Machine.until`, and the engine asks the page for the time at every
256th head of a loop, call or microtask. Past the limit `Page->now` ends the realm. A script gets one second in any case, and never more than ten seconds beyond
the limit of an operation that waits for its page. Afterwards `stuck.kova` lets the page be silent like one of Chromium's that hangs: what is asked of it waits for
its own limit, or for the end of the page. Pictures and the text for the error report are still made, as they need no script. Compared in `oracle/projects/native`
(`endless.spec.ts`): evaluate, timers, microtasks, a click's listener, a frame. What stays within one native function (a regular expression that goes back for
ever), and loops in the test's own code, are ended by the runner, which kills a worker that is silent for five seconds past its limit.

## The browser's outside

- Network: `flights.kova` (routes in `routes.kova`) around `net::fetch`, which holds the rules of cookies, redirects and headers. Routes stop a request until the library answers. Requests of
  `request.*` go the same way without a page (`calls.kova`). HAR and events come from `exchanges.kova`.
- What a test sees of answers follows DevTools, not the wire: a stored document or fetch that the server found good (304) is a 200 with its body, a script or
  style sheet with a status from 400 on has failed with `net::ERR_ABORTED` and no body, a fetch answered 204 too (`show_stored`, `breaks_off`).
- The request for the next document lets the page's writes go first (`head_start.kova`): a POST or DELETE that a click has begun is given 10 ms to be answered
  before `reload()` or `goto()` asks the server. Chromium needs 7 to 35 ms from such a write to the new page's first question, by its own weight, and specs that read
  back what they have just saved live by it. A write that is still out when the document goes is given a second more to arrive (`Flight.part`).
- A `blob:` is answered by the page and noted afterwards (`blobs.kova`), as Playwright tells of it: a request, an answer and an end, without routes; with any route
  on only those that fail; never to a route. `data:` is never told.
- The records of requests outlive their context, without bodies, for the last eight contexts: a test may hear of a request after it has closed the page.
- File bodies that several contexts load (scripts, styles, fonts, pictures with an `ETag`) are kept once per process and asked for with `If-None-Match`, so a server
  sees conditional requests. `BLINKRUN_SHARED_BODIES=0` turns that off. See "Files that contexts share" in `packages/net/README.md`.
- `N.serve` answers for a built app (`toBeServed` of PLAY.md): files, the fallback to index.html, proxies.
- Downloads are written beside each other in a temporary folder under a random name, as Playwright does; `suggestedFilename` by `Content-Disposition`, `download`, the URL.
- DevTools sessions know the commands listed in PLAY.md; what isn't there fails as an unknown command does.
- Pictures: `shots.kova` prepares the page as Playwright does and says so in the log; `watch.kova` is `toHaveScreenshot`; `pictures` compares as pixelmatch and gives
  the same three files.
- PDF: pages of pictures with the text in an invisible layer, so that it can be found and copied. A picture holds what isn't white of its sheet, without loss where
  that is small (text, plain areas, gradients), as a JPEG otherwise: pdf.js, which many apps show PDFs with, decodes a JPEG in JavaScript, 3 s for a sheet.
  `printBackground: false` is ignored.
- Videos: `recording.kova` sketches the page (`web::Sketch`: its display list, not painted) when it has changed, at most 25 times per second. Once somebody wants the
  file, or the program ends, the sketches are painted at the video's size and only blocks that differ are encoded. No motion search, no loop filter: a page that
  stands costs nothing. What the runner throws away (`retain-on-failure`) is never painted, nor written to disk.
- Traces: a page notes what happens in its turns (`trace_page.kova`), the context's `Trace` takes the notes after each turn (`trace.kova`), and texts are made in
  `readTrace` only. `trace_film.kova` keeps sketches, and `tracePicture` paints them. A context that closes stays for its requests until `freeTrace`.
- Sketches wait in `sketched.kova`: 32 MB for each video and for each page's film at most, then the oldest are painted until half of that is free. Large canvases that
  change get there, for their pixels are kept as they were; nothing else of the page is.

## Processes

Workers are the same program with `--blinkrun-worker`; messages go over pipes, a length before each, values in `play::clone`'s form.
Signals come as events. A worker that dies is reported with its signal. Nothing is left behind when the runner goes, killed or not:
a worker waits for its end (`os::follow_parent`, a descriptor of the parent, no polling) and ends too, also in the middle of a script.

A server's port is open when `listen()` returns and free when `close()` does, as in Node: the loop opens it before it takes a request of a page, and waits
until the task that accepts connections has let go of it.

A worker's end is told once its messages have been read to their end (`hear_last_message`): both come from tasks of their own, and the last message, which carries
the errors of its teardown, would else be lost now and then. A process that a worker leaves behind can hold the pipe open: two seconds, then the end is told.

Each worker has a limit of memory, 2 GB unless `--worker-memory` or `workerMemory` says otherwise: `os::guard_memory` reads
`/proc/PID/statm`, twice a second far from the limit and up to a hundred times near it, ends the worker that goes over, and the test that
ran fails with "worker used N MB (limit M MB)"; the others go on in a new worker. No `setrlimit`: it counts addresses, and each realm
reserves gigabytes of them for a heap that it never fills.

## Tools for work on it

| | |
|---|---|
| `BLINKRUN_DEBUG=1` | Stacks show the library's frames |
| `BLINKRUN_TRACE=1` | Every command, event and native call with its time, on stderr |
| `BLINKRUN_STRAIN=<words>` | The collectors of all realms run after so many words (200000 is bearable for a suite) and overwrite what they free: finds values that nobody traces |
| `BLINKRUN_JOURNAL=<dir>` | Each worker keeps the last 600 things that its pages had to do with the network in memory (requests with their status or error, WebSockets with the beginning of every message, navigations, the console, turns that came late or took long, operations that gave up, with the requests still open then and the connections that hold unread bytes). When a test fails they are written there, one file for each attempt that failed, its title on top; a test that passes leaves none, whatever it waited for in vain. |
| `BLINKRUN_LIBRARY=<dir>` | The library from there instead of the embedded one |
| `packages/play/oracle/library.sh` | The library's own checks with this program (`node`, `expect`, `runner`), and projects run by both this and the real Playwright, printed line by line (`pages`; `pages native` for those in `oracle/projects/native`) |

## Where the processor goes

Samples of each millisecond of processor in the runner and its workers, over two folders of tests of one application (React, a production build, a WebSocket for changes),
with `trace: 'retain-on-failure'` and three workers. December 2026, one round each.

| Part | 60 tests with boards and lists, 46.9 s | 31 tests on a phone, 12.0 s |
|---|---|---|
| The interpreter, the page's scripts | 49.3 % | 41.6 % |
| The interpreter, the library's own | 2.3 % | 4.1 % |
| Style | 7.6 % | 7.2 % |
| Lists, maps, system calls | 7.3 % | 8.3 % |
| Memory allocation | 5.8 % | 5.4 % |
| The collector of the scripts' heaps | 4.7 % | 2.1 % |
| Layout and text | 4.5 % | 3.7 % |
| DOM and the page's interfaces | 4.5 % | 3.9 % |
| What drives the browser | 3.3 % | 4.2 % |
| Painting | 3.1 % | 1.7 % |
| Keys from passwords, for connections to a database | 2.5 % | 8.3 % |
| Network, with TLS and inflate | 1.8 % | 2.4 % |
| Compiling scripts | 1.7 % | 5.0 % |
| Waiting and changing between tasks | 1.0 % | 1.7 % |
| Pictures | 0.3 % | 0.0 % |

- The pictures that a trace keeps while the test runs are 4.1 and 2.7 % of it, spread over painting, layout and DOM.
- The keys were a mistake and are nearly gone since: see `Hasher.near` in `packages/keys`.
- In the interpreter no single instruction stands out. Of all the processor, reading a property takes 8.4 %, more than half of it at two loads of the object's memory; going from
  one instruction to the next 6.0 %; a call 3.0 %; every other one less than 1.5 %. That is the first folder.

## Known differences from Playwright

- `textContent` right after an `evaluate` that sets `location.href` still sees the old page; in Chromium the new one is there as a rule.
- `press` gives keydown and keyup without anything between. In Chromium a frame and the tasks of the first one come between in about half of the presses, so a page
  that moves the focus in a task has keyup elsewhere now and then. `keyboard.down()` and `up()` have both between, as there.
- `body()` of a `blob:` picture that is broken gives its bytes; Playwright fails with "Unsupported URL scheme". Requests of workers for a `blob:` have no `Referer`.
- Only one browser, `chromium`, version 145.0.7632.6, which is this one.
- Requests of pages to `N.serve` in the same process still go through a socket.
- While a script of a page runs, the test stands still: `const p = page.evaluate(() => { while (true); }); await page.waitForTimeout(100); await page.close()` passes
  in Playwright and runs out of time here.
- A test's script has one realm in a page, the page's own: `selectors.register(…, { contentScript: true })` isn't kept from what the page changed.
- `screenshot({ fullPage: true })` of a page higher than the viewport shows the generic `monospace` in another face in Chromium than the page itself does
  (Liberation Mono for WenQuanYi Zen Hei Mono in the image v1.58.2-noble); here it stays as it is.
- A request of `page.requests()` that nobody had listened for has its head and its answer's, no body.
- `https.request` in a spec doesn't use `ca`, `cert`, `key` and `servername` yet: a server with a certificate of its own is refused, unless `rejectUnauthorized` is
  `false`. `tls.connect` uses `ca` and `servername`.
- `server.close()` of `node:http` calls back while a connection that never asked for anything is still open; Node waits for it.
