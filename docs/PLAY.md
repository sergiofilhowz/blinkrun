# The Playwright side

`blinkrun test` runs an unchanged Playwright project: `playwright.config.ts`, specs that import `@playwright/test`, their
npm dependencies. Two halves with one boundary:

- **`packages/play/lib/`**: TypeScript, run by our engine in the test realm. The public API (`test`, `expect`, `Page`,
  `Locator`…), the runner's logic, reporters, and the Node modules that specs use. Embedded in the binary, compiled once.
- **`packages/play/src/`**: Kova. The worker's event loop, contexts and pages, the selector engine, waiting, actions,
  input, screenshots, routing, processes. All that waits or looks at a page is here: the library never polls a page.

`import … from '@playwright/test'` (and `playwright/test`, `playwright`, `playwright-core`) resolves to the library, `node:*` and
Node's bare names to the shims; everything else resolves as Node does (ESM and CommonJS, `exports`, `imports`, `type`,
`tsconfig` paths, JSON, extensionless TypeScript imports as Playwright's loader allows).

## The boundary: `globalThis.__blinkrun` (`N` below)

**`packages/play/lib/native.d.ts` is the exact list**: every function, option, event and payload. This page says what types can't.

### Start

The realm has the ECMAScript built-ins and `__blinkrun`, nothing else: `process`, `Buffer`, `console`, timers, `URL`, `fetch` and the
other globals come from the library. The native half evaluates `blinkrun:main` (`lib/main.ts`), which

1. sets `N.onEvent`, `N.onMessage`, `N.onError`, `N.resolveModule`, `N.loadModule`, `N.importMeta`, `N.asLocator`;
2. installs the globals (as lazy accessors);
3. as `main`: reads `N.process.argv`, runs, and ends with `N.process.exit(code)`; as `worker`: waits for messages.

The library's own modules have URLs `blinkrun:<path in lib>` (`blinkrun:node/fs.ts`) and import each other by relative paths. The
native half has their sources (compiled) and must resolve and load them itself, without `resolveModule`. All other URLs
are `file:`, or `blinkrun-interop:`, `blinkrun-names:` and `blinkrun-missing:` for modules that `loadModule` writes itself. A realm may be cloned after `blinkrun:main` ran as a worker and before its first message: until then the library holds
no ids and starts no timers. Library modules are loaded on demand with `N.requireModule('blinkrun:…')`; none has a top-level await.

### Order and time

- The library is one more client of the event loop. A promise of the boundary settles in a **later turn**, after the pages ran
  what was due: `while (!await locator.isVisible());` must let the page go on.
- What happened first is told first: an event is delivered before a promise that settled after it. After `await page.click()`, the
  library knows the URL, the frames and the pages that the click made (it reads its own copies: `page.url()` asks nothing).
- `onEvent` is called between tasks, never while library code runs. Microtasks run to the end after each call.
- A `dialog` that comes while a page's script waits in `alert()` still reaches the library: the test realm must get its turn while that page is
  stopped (another thread, or a nested loop that runs the test realm only).
- An unhandled rejection is one that is still unhandled when the microtasks ran out after a task (Node's rule).

### Failures

Thrown or rejected as a plain object `{name, message, log, stack, code, value}` (`Failure`). Never an `Error`: the library makes the right
class, puts `locator.click: ` in front, writes the call log behind, and gives it the stack of the caller. `log` lines are Playwright's,
with its two-space indents; the library prints each with `  - `. Texts must be Playwright's to the letter, for example:

```
{name: 'TimeoutError', message: 'Timeout 15000ms exceeded.', log: ["waiting for getByRole('button')", '  - locator resolved to …']}
{name: 'Error', message: "strict mode violation: getByText('a') resolved to 2 elements:\n    1) <b>a</b> aka …"}
{name: 'Error', message: 'net::ERR_CONNECTION_REFUSED at http://localhost:1/', log: ['navigating to "http://localhost:1/", waiting until "load"']}
{name: 'TargetClosedError', message: 'Target page, context or browser has been closed'}    or the `reason` given to closeContext / closePage
{name: 'Error', message: 'TypeError: x is not a function\n    at <anonymous>:1:7'}                  an exception in evaluate
```

`N.asLocator(selector)` gives the text of a selector for such lines (`getByRole('button', { name: 'Save' })`).

### Evaluation

`evaluate(frame, source, isFunction, argument, options)`: the source is `String(fn)` or an expression. Values cross as Playwright's
`utilityScriptSerializers` say: plain data, `undefined`, `NaN`, `-0`, `Infinity`, bigint, Date, URL, RegExp, Error, typed arrays, cycles; functions
throw (`Attempting to serialize unexpected value at position "a.b": …`), symbols are undefined, DOM nodes become `ref: <Node>`, an object with no keys
and a `toJSON` is that. An object of the realm with an own numeric property `__handle` (a JSHandle) stands for that handle's value.

| `options` | Is |
|---|---|
| (none) | `frame.evaluate` |
| `handle` | `handle.evaluate`: `fn(value, argument)` |
| `selector`, `strict: true`, `timeout` | `locator.evaluate`: waits until attached |
| `selector`, `strict: false` | `page.$eval`: at once; nothing there: `Failed to find element matching selector "…"` |
| `selector`, `all: true` | `$$eval`, `locator.evaluateAll`: at once |
| `returnHandle` | gives `{handle, preview, element}` |

The source is a function's text as the engine gives it: `String(fn)`, with its types where the engine keeps them. So **what goes to a page is compiled as
TypeScript**: `evaluate` and its kin, `waitForFunction`, and the scripts of `addInitScript`.

### Elements

A `selector` is Playwright's own internal selector text (`internal:role=button[name="Save"i] >> nth=0`), built exactly as Playwright's client
builds it, with `internal:control=enter-frame` for frames. In `query` and `act` the first argument may be an element handle: the selector is
searched within it, and `''` is the element itself.

- `query` looks once. `count`, `allTextContents`, `allInnerTexts`, `handles` give nothing found when a frame on the way isn't there. `isVisible` and
  `isHidden` are strict and never fail for an element that isn't there. `handle` is `page.$`.
- `act` waits until the element is there and actionable (visible, stable, enabled, editable, receives events, as Playwright's table for each
  action), scrolls into view, does it, and waits for a navigation that it began to be committed. `strict` errors come at once.
- `expect` waits until `matches !== isNot` or the timeout, and never rejects for a condition that isn't met (only for a closed page, or an
  argument that is wrong). Expressions, as in Playwright's protocol:

```
to.be.attached detached visible hidden enabled disabled editable readonly empty focused in.viewport (expectedNumber: ratio)
to.be.checked (expectedValue: {checked, indeterminate})
to.have.text  to.have.text.array  to.contain.text.array  (expectedText, useInnerText)
to.have.count (expectedNumber)    to.have.css  to.have.attribute  to.have.attribute.value  to.have.property (expressionArg: name; expectedValue)
to.have.class  to.have.class.array  to.contain.class  to.contain.class.array  to.have.id  to.have.value  to.have.values  to.have.role
to.have.accessible.name  .description  .error.message      to.have.title  to.have.url (selector '')      to.match.aria (expectedValue: text)
```

`received` is what Playwright's injected script gives for each: a string for texts, a list for `.array` and `to.have.values`, a number for the count,
the state's word for `to.be.*` (`visible`, `hidden`, `not focused`…), `{raw, regex}` for `to.match.aria`.

### Network

- `request`, `response`, `requestfinished`, `requestfailed` carry ids only and are sent only while someone listens (`N.listen`); the library asks
  `requestInfo` and `responseInfo` when the spec reads something. A redirect is a new request with `redirectedFrom`.
- `N.routing(page or context, true)`: from then on each of its requests stops and comes as one `route` event with the page as target. The library
  matches the URL patterns, page routes before context routes, and answers once.
- Bodies are kept for requests of pages where one of the network events is listened to, for requests that came by a route, and for documents:
  `waitForRequest(…)` and then `(await request.response()).json()` must work.
- `N.request` is one exchange with its redirects: the library has put in the base URL, parameters, default headers and the body's encoding.
  Bodies come decompressed, with the headers as they were sent.

### Traces

`trace.zip` is Playwright 1.58.2's format, version 8: its viewer is the judge (`testing/trace/`). Under `retain-on-failure` nearly every trace is thrown away, so
**what is kept is references, and all encoding waits until the test's result says that the trace stays**. The goal: a round that passes costs less than 10 % more CPU.
The library's share of that, on Node with pages that answer at once: 3 to 9 µs per call, and nothing is held after the test (120,000 calls in 400 tests).

| Who | Keeps while the test runs | Makes when the trace stays |
|---|---|---|
| library | steps, calls (class, method, arguments, result, stack), requests of `request` | `test.trace`, `before`/`after` events, HAR entries, sources, hashes, the zip |
| native, `N.startTrace` | log lines, points, console, page events, requests with their bodies, frames of the screencast | the events of `readTrace`, JPEG (`tracePicture`) |
| native, the page's tree | per snapshot what has changed since the last | the JSON text `html` |

- Life of a trace: `startTrace(context)`, then `stopTrace`, then `readTrace` and `freeTrace`, or `freeTrace` alone. The context may be closed in between: a test that
  closes its context can still fail. One trace per context at a time; a new one starts with whole trees. `freeTrace(trace, true)` while the context goes on: the
  requests stay, because the pages that the next trace of this context shows were made of them. `freeTrace(trace, false)` ends that too.
- `ago` in a tree counts the snapshots of one frame: `readTrace` gives every one that was taken, also of a call that failed or of a page that has gone.
- `traceCall(call, snapshots)` comes right before `act`, `expect`, `evaluate`, `goto`… The snapshot `before` is taken when that function is called, `after` when its
  promise is settled, before the pages go on; a call that fails or times out has one too, a page that is gone has none.
- `input`, with its snapshots, once per action and right before the events are sent: click, dblclick, tap, hover, check, uncheck, dragTo (with `point`, in CSS pixels
  of the main frame's viewport), fill, type, press, selectOption, setInputFiles (without). Retries of an action may give more than one.
- Elements that a call acts on or looks at (`act`, `expect`) are its targets from the moment they are found: `"__playwright_target__": "call@<id>"`. The mark stays until
  another call takes the element; when a call finds other elements on a new try, those of before lose it.
- `picture`: at most 800 x 600, scaled down with the page's proportions; ten of them at least 40 ms apart after a call begins, acts or ends, five a second otherwise.
  They are kept as sketches (display lists) and painted when `tracePicture` asks for them, videos too: what is thrown away was never painted.
- Scripts' bodies aren't asked for. Everything else a page loaded is: the viewer builds the page from it.

**The tree.** `html` is what `frameSnapshotStreamer` of Playwright gives (`playwright-core/lib/server/trace/recorder/snapshotterInjected.js`; what it leaves out, renames and
adds is to be the same). `["BODY", {"class": "a"}, child, …]`, a string for a text, `[[ago, index]]` for a subtree that is as it was `ago` snapshots of this frame earlier:

- Names are `nodeName` (`DIV`, `svg`). No attributes and no children: `["BR"]`; children and no attributes: `["P", {}, "text"]`.
- `index` counts the nodes that a snapshot writes out, elements and texts, children before their parent; references aren't counted, nor is what is inside of them.
- Left out: scripts, comments, `noscript` (when scripts run), `link rel=preload|prefetch`, CSP `meta`, frames in the head. `on…` attributes become empty.
- `HEAD` begins with `["BASE", {"href": baseURI}]`. A `STYLE` has the text of its rules once a script changed them, else its own.
- Added as attributes: `__playwright_value_` (input, textarea), `__playwright_checked_`, `__playwright_selected_`, `__playwright_scroll_top_`, `__playwright_scroll_left_`,
  `__playwright_bounding_rect__` (canvas, iframe: JSON of left, top, right, bottom; the viewer cuts a canvas out of the picture), `__playwright_popover_open_`,
  `__playwright_dialog_open_` (`modal` or `true`), `__playwright_current_src__` (img, picture), `__playwright_custom_elements__` (body), `__playwright_target__`.
- A shadow root is the first child, `["template", {"__playwright_shadow_root_": "open"}, …]`; adopted sheets are last, `["template", {"__playwright_style_sheet_": text}]`.
- An iframe has `"src": "/snapshot/frame@<id>"`, the id being that of the boundary, and its page is a snapshot of its own.
- A subtree that has not changed must cost nothing: neither a walk nor a comparison, but a mark that its changes leave.

### DevTools sessions

Only what one large suite uses: `Network.enable` with `requestWillBeSent`, `requestServedFromCache`, `responseReceived`, `loadingFinished`;
`Fetch.enable`, `requestPaused`, `fulfillRequest`, `continueRequest`; `Page.startScreencast`, `screencastFrame`, `screencastFrameAck`, `stopScreencast`;
`LayerTree.enable`, `disable`, `layerTreeDidChange`. Others fail with `Protocol error (X.y): 'X.y' wasn't found`.

### The engine

What the library asks of the realm besides the standard:

- `Error.stack` in V8's format, `Error.stackTraceLimit`, `Error.captureStackTrace`. The library makes an `Error` at every API call and reads its stack only when
  something fails or a step is reported: **capturing must be cheap, the text is made on first read**.
- A `SyntaxError` of a module has `line` and `column` (1-based) as own properties and the module's URL in its stack: the runner makes
  `SyntaxError: file: message (l:c)` with a code frame of it.
- Imports in TypeScript that are never used as values are dropped (Babel's rule: `import { expect, Page } from …` must not ask for `Page`).
- Function source text (`String(fn)`): with or without types, the library reads fixtures' parameters from both.
- `getAsyncContext` / `setAsyncContext`: one value of the realm that every promise reaction and `await` remembers when it is made and that is put back when it
  runs. AsyncLocalStorage and the nesting of steps are built on it; timers and events do their part in the library.

## Main and workers

`main` loads the configuration and every selected spec, to know the tests; then it starts workers (`N.spawnWorker(data)`) and gives each a group of tests of
one file. A worker loads the configuration and that file again: both compute the same test ids (Playwright's), so messages carry ids only.

- `N.workerData` is `WorkerData` of `test/worker.ts`: `{workerIndex, parallelIndex, repeatEachIndex, projectId, artifactsDir, config, overrides, metadata, env, live}`.
  `env` holds what earlier projects changed in `process.env`; the rest of the environment is the parent's.
- Main to worker: `{method: 'run', file, entries}`, then `{method: 'stop'}`. A worker that failed a test isn't given another group.
- Worker to main: a list of `[method, params]` (`testBegin`, `testEnd`, `stepBegin`, `stepEnd`, `attach`, `stdOut`, `stdErr`, `done`, `teardownErrors`, `env`). They are sent
  in lots, and at once where a reporter shows steps as they happen (`live`). The last lot comes right before `N.process.exit(0)`: **messages sent before an exit
  must arrive**, and before `workerexit`.
- A worker that ends without `done` crashed: the test that ran fails with `worker process exited unexpectedly`.
- A worker has a limit of memory: `N.spawnWorker(data, { memory })`, in bytes, 0 for none. The main process measures its workers (resident, without shared pages)
  and ends the one above it: `workerexit` then carries `memory: { used, limit }`, the test that ran fails with `worker used <N> MB (limit <M> MB)`, and another worker
  takes the rest of its group, as after a crash.
- What a worker's specs write to stdout and stderr goes through messages. What the process writes by itself comes straight to the terminal.
- `limit { left, text }`: by when the worker has to say something, in ms from now, and what the test would say if it were late; without `left` there is no limit.
  It comes whenever the time slot changes, `testEnd` and `done` end it. A worker that is 5 s past it hangs in a loop without an end, of the test or of ours: the
  runner ends it with `N.killWorker`, the test that ran is `timedOut` with that text, and another worker takes the rest, as after a crash. Without a test the
  error is the run's. Playwright waits for such a worker for good.
- `N.killWorker` is for workers that don't stop within the time Playwright gives them, and for Ctrl+C twice.

## The command line

`blinkrun test` has Playwright's options and texts (`blinkrun test --help`), and four of ours. Two are for a built app:

```
blinkrun test --serve dist --proxy /api=http://localhost:5201 --proxy /ws=ws://localhost:5203
```

serves `dist` at the `url` of `config.webServer` in place of its command (`N.serve`: files, `index.html` for routes, proxies that take the prefix away and send the
target's own `Host`, websockets too). The same in the configuration: `webServer: { url, serve: { directory: 'dist', proxies: { '/api': 'http://…' } } }`.

The others are also keys of the configuration. Playwright reads past them; its types want them spread in: `...{ workerMemory: 1024 }`.

- `--worker-memory <MB>`, `workerMemory`: what one worker may use. 2048 when it is left out, 0 for no limit.
- `--file-order longest|playwright`, `fileOrder`: `longest`, the default, starts the groups first that took longest in earlier runs, so that a run doesn't end on one
  long file alone. The time of each test is kept by its id in `node_modules/.cache/blinkrun/times.json`, from the configuration's folder upwards, or in `BLINKRUN_CACHE`;
  without either, and with a file that can't be read, the order is Playwright's. What has no time yet goes first. A worker goes on with groups that fit it while the
  longest one can wait. The order stays Playwright's with one worker and within a project with `workers: 1`; phases of projects and shards are made before.

Refused with a clear text: `--ui` and its options, `--debug`, `--headed`, `--only-changed`, `--test-list`, `--browser` other than `chromium`, the reporter `blob`. `BLINKRUN_DEBUG=1` leaves the library's own frames in stacks.

## The library

| File | Holds |
|---|---|
| `main.ts` | Start: hooks, globals, `main` or `worker` |
| `index.ts` | What `@playwright/test` exports |
| `client/` | Selectors, pages, locators, network, APIRequest |
| `expect/` | `expect`, Jest's matchers, printing and diffs, web-first matchers, snapshots |
| `test/` | `test`, fixtures, suites, test info, the worker |
| `trace/` | Traces: `context.tracing`, `use.trace`, the format and its zip. Loaded with the first trace |
| `runner/` | Command line, config, projects, dispatcher, web server, reporters |
| `node/` | Node's modules and globals, `loader.ts` with the resolution rules |
| `testing/` | Stand-ins for the native half, to run all this on Node |

## What must be the same as Playwright 1.58

- Fixtures (test and worker scope, `auto`, `option`, overrides, order of setup and teardown, timeouts), hooks, `describe` modes,
  `fullyParallel`, projects, `testMatch`/`testIgnore`/`grep`, retries, `test.step`, `test.info()`, annotations, `test.skip/fixme/fail/slow`,
  a fresh worker realm after a failure, `beforeAll` once for each worker and group.
- Locators, strictness errors, auto-waiting and actionability, `expect` matchers (web-first and Jest's), `expect.poll`,
  `toPass`, soft assertions, custom matchers, asymmetric matchers, error messages with call logs.
- Reporters `list`, `line`, `dot`, `json`, `junit`, `github`, `null` and custom ones, exit codes, `--grep`, `--workers`, `--project`, `--list`,
  `--reporter`, `--output`, `--retries`, `--repeat-each`, `--shard`, `--last-failed`, file:line filters, `-c`, `-x`, `--update-snapshots`.
- Artifacts: screenshots on failure, `error-context.md`, `video` and `trace` when kept, `context.tracing`.

## What differs, on purpose

- With several workers, the groups that took longest in earlier runs start first (`--file-order`).
- Without a number of workers there are three per CPU (`cpus.available`), at most 16 and one per 400 MB of `memory.available`; Playwright takes half the CPUs. So on
  one to three CPUs tests run beside each other here that never did there. When the configuration names a number that is less, and a run of 20 s or more shows that
  tests waited for a worker while the CPUs were less than 60 % busy, one line after the summary of `list`, `line` or `dot` says so (`runner/advice.ts`).
- `html` is a small page of our own. A trace in it opens in Playwright's viewer if the project has `playwright-core`; else `npx playwright show-trace` does it.
- Only Chromium's behaviour: `firefox` and `webkit` say that they aren't there. Refused with a clear error: `connect`, `connectOverCDP`, `launchServer`, `newBrowserCDPSession`,
  `page.agent`.
- Archives that we write (`routeFromHAR` with `update`, `recordHar`) have no `pages`, and no requests of `context.request`. `page.coverage` gives empty lists.
- `slowMo` of a browser holds for all that are open while it is.
- `route.fulfill` takes a `Uint8Array` as body; Playwright, whose types only know `Buffer`, lets such a request go on to the server.
- An argument that Playwright's protocol refuses (`client/valid.ts`) is refused here with the same words; Playwright does so before there is a step, here the step has the error.
- `http.createServer` answers what comes on one connection in turn: the second request's handler is called when the first answer is out. There is no
  `https.createServer`, and there are no trailers.
- `String(handle)` shows the element at once; Playwright says `JSHandle@node` until its browser has answered once more.
- An error in the parameters of a hook or modifier is told once, not once for each of its tests.
- A file with `import` in a package without `"type": "module"` stays an ES module. What Babel's CommonJS would have there comes by an import behind
  the source: `require`, `module`, `exports`, `__filename`, `__dirname`, and `module.exports = …` as its exports.
- Where a package has no `"type": "module"`, Playwright's Babel output is CommonJS, and the place of a call of something imported is the end of the name. Tests, suites
  and hooks have that place here too (`x.spec.ts:5:5`); the deeper lines of an error's stack point at the start of the call.
- After an `await`, a stack may have more or fewer `at async` frames than V8's.
- Videos that aren't wanted are deleted at once, not at the end of the worker.
- Jest's matchers for spies (`toHaveBeenCalled`…) aren't there: Playwright has none to give them.
- The text of a `SyntaxError` is our parser's.
- Types come from the npm package `@playwright/test`, which stays a dev dependency for editors and `tsc`; at run time nothing of it is loaded.

## Tests

All in `packages/play/lib/testing/`, on Node 24; each compares with the real thing and prints `ok` or the difference. Playwright and the packages they need: `cd tools/project && pnpm install`, once.

| Command | Compares |
|---|---|
| `node.test.sh` | The Node shims with Node: the same scripts, the same output. `PGURL=postgres://…` also tries `pg` |
| `expect.test.sh` | 1300 calls of Jest's matchers with Playwright's `expect`: messages, diffs, colours |
| `client.test.sh` | `Page`, `Locator`, `expect` over real Chromium with `playwright-core` (container) |
| `runner.test.sh [project…]` | Whole projects (`projects/`) with `@playwright/test`: what a reporter is told, the terminal, exit codes |
| `BLINKRUN=<program> runner.test.sh` | The same with the program in place of the library on Node: what only the native half does shows here |
| `PAGES=1 runner.test.sh pages` | The same with pages, screenshots, snapshots, archives, popups and what is said of wrong arguments (container). With the program: `oracle/library.sh pages pages` |
| `trace/record.sh OUT` (`BLINKRUN=<program>`: the binary), `trace/compare.ts A B`, `trace/view.ts OUT trace.zip…` | Traces of the same specs by both programs (container): events, order, names, parameters, stacks, requests, trees; then Playwright's viewer with them in Chromium, every snapshot it can show, and those after `page.screenshot()` beside that picture |
| `unit.test.ts` | What Node and Playwright can't show: functions whose text keeps its types, the dispatcher on a clock of its own (`simulate.ts`), and with `BLINKRUN=<program>` also on the binary: a worker's limit of memory, one that hangs, a mistake of the library, the journal of failed attempts, the order by earlier times |
| `kova.test.sh` (`BLINKRUN=<program>`) | Specs in Kova ([KOVA_TESTS.md](KOVA_TESTS.md)) with their twins in TypeScript, on pages with planted mistakes; what comes of a spec that is wrong, and of a worker that is killed. `JUDGE=<folder with @playwright/test>`: the twins over Chromium too |
| `kova_build.test.sh` (`BLINKRUN=<program>`) | When the program of specs in Kova is built again: a case for each thing it is made of, for runs that are cut short and for two at once. No pages |
| `host.ts test …` | Runs any project on Node, with pretended pages or (`STAND_IN=chromium`, in the container) real ones |

`BLINKRUN_LIBRARY=<path of packages/play/lib>` makes the binary read the library from there. After a file was added, renamed or removed, there or in `packages/blinkrun/src`: `node packages/play/tools/embed.mjs`.
