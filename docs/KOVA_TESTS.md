# Specs in Kova

`blinkrun test` runs browser tests written in Kova beside those in TypeScript: one configuration, one run, one report. This is a pilot. What it
lacks is at the end.

```kova
pub fn orders(t: blinkrun::Test, given: shop::Shop, io: std::Io) !blinkrun::Failure {
    let screen: shop::OrdersPage = shop::OrdersPage.new(t.page)
    t.describe("Orders", io)

    if t.it("Enter saves too", io) {
        try screen.open(given, io)
        try screen.customer.fill("Mary", io)
        try t.page.keyboard().press("Enter", io)
        try t.expect(screen.row("Mary")).to_be_visible(io)
    }
}
```

`packages/play/lib/testing/kova` has 31 tests with their twins in TypeScript, and a server that can make 26 mistakes for both to find.

## The library

`packages/blinkrun` is built into the program. In the folder of a package,

```
blinkrun kova-library
```

writes it to `blinkrun/`, or to the folder that `kova.toml` names already, and says what to add there: `blinkrun = { path = "blinkrun" }` under `[deps]`.
Nothing else is needed but the compiler. Commit the folder, or write it in CI before the tests.

It belongs to one version of Blinkrun. `blinkrun test` compares its text with its own first, and if they differ the specs of the package fail with
both versions and that command, which writes the folder anew. It writes over a folder of its own only. `BLINKRUN_LIBRARY=<packages/play/lib>` takes
it from the checkout, as it does with the library in TypeScript.

## How a spec is written

- A file `src/<folder>/<name>_spec.kova` of a package that depends on the library `blinkrun`, with a function `<name>`. For `testMatch`, `testIgnore` and
  the command line it is also a `<name>.spec.ts`, so one pattern takes both kinds.
- A test is a block `if t.it("…", io) { … }`. The function runs from its top for each test, and once to tell which tests there are. What stands
  outside the blocks runs each time: it may compute names and make page objects, nothing else. Names can be computed, in a loop too; two tests
  of a group need two names, and a name has to be the same each time.
- `t.describe("…", io)` holds until the next one. `t.with_options`, `t.serial`, `t.parallel`, `t.retries`, `t.tag` and `t.set_timeout` hold for the group
  they stand in.
- `t.before_each(function)` runs a function of `t` and `io` before each test that stands below it, in the group or in the file. A context that a test
  opened, `t.browser.new_context`, is closed after it, also when it failed.
- `t.step("…", io)` holds until the next one or the end of the test.
- Every call that can fail is tried. `t.expect(value)` takes a locator, a page or a plain value. It fails with both values and never ends the
  program: write no `panic` and no `testing::expect` in a spec.
- For a value that takes time: `let rows = t.poll()`, then `for try rows.again(io) { try rows.expect(…).to_be(3, io) }`.
- For steps that hold at a later time, `toPass` in TypeScript, the steps are a function of the spec's:

  ```kova
  let tries: blinkrun::Tries = t.tries().within_ms(5000)
  for try tries.again(io) {
      try tries.ended(total_is_ready(page, io).error, io)
  }
  ```

  Every round has to say how it ended.
- What is known only in part: `to_equal(blinkrun::object_containing(blinkrun::object().with("name", "Ada")), io)`. There are `any("number")`, `anything`,
  `string_containing`, `string_matching`, `array_containing` and `object_containing`, and they stand in each other.
  Write a list for them as `List<String>.from(["tea", "mint"])`: `kova check .` may accept a bare `["tea", "mint"]` there, and the build of the specs
  refuses it (`cannot-check`).
- `t.request`, `page.request()` and `context.request()` ask a server without a page. An answer with a status of 400 is an answer, not a failure.
- `page.route(url, answer)` gives a fixed answer. `page.route_to(url, function, text)` asks a function of the spec's, which gets the request and that text,
  and returns an answer, or null to let the request go on. It gets nothing else, for a function in Kova takes nothing along.
- `page.route_web_socket(url, function, text)` stands between a page and its server, `page.answer_web_socket` has no server behind it. The function gets each
  message of the page and says what becomes of it: `Pass`, `Drop`, `Hold` until `release`, `HoldAs` with a name, `Answer` or `Close`. What the call returns
  speaks to the pages: `send`, `close`, `refuse` for all sockets to come until `accept`, `release`, `messages` that the pages sent, `heard` for those that
  the server sent, and `sockets`.
- `line.release_only(name, io)` lets go what `HoldAs` holds under that name now. What comes later under it waits again. `release` lets go all, and from then
  on nothing is held.
- `line.hold_messages(io)` is a slow network: all that the page sends on the route's sockets from then on waits for `line.release(io)`, which lets it go
  in its order. The function is asked only then. What the server sends still comes. A page that goes away, or a `close`, takes what is held along:
  nobody gets it, as on a network that is gone.
- `line.sockets(io)` gives a route's sockets in the order the page opened them, with their `url`, the refused ones too: `is_open` is false for these, as after a close.
  A page that loads again closes its sockets with 1001, and a page that is closed leaves none open. `sent` counts the page's messages, whatever became
  of them. `received` counts only the server's: what the test sends itself isn't in it, so behind `answer_web_socket` it is always 0.
- `let held = try page.hold_requests("POST", "**/orders", io)` keeps requests waiting until `held.release(io)`, or the end of the test. Everything else goes on,
  which a function of `route_to` that waits would stop: the functions of a spec are asked one after another.
- What must begin before the click that causes it returns something to wait for: `next_response`, `next_popup`, `next_download`, `next_file_chooser`,
  `answer_next_dialog`, which knows the dialog's `message` and its `kind`.
- `page.watch_dialogs(true, io)` answers all dialogs from then on, and its `seen(io)` proves that there was none.
- `page.unroute_all(io)` and `context.unroute_all(io)` end the routes. With them ends what they do to the browser's cache: a page that is routed has none.
- What takes options in TypeScript has a second function here: `click_with(blinkrun::Click{ button: "right", .. }, io)`, `screenshot_with(…)`,
  `reload_with("commit", 2000, io)`, `mouse().move_in_steps(x, y, 4, io)`, `type_text_with_delay(text, 40, io)`, `to_be_in_viewport_by(1.0, io)`,
  `t.expect(field).by_inner_text().to_have_text("Tea", io)`.
- `page.clock()` is the time that the pages of its context see: `install`, `set_fixed_time("2026-10-08T12:00:00", io)`, `fast_forward("30:00", io)`,
  `run_for`, `pause_at`, `resume`.
- For `page.on("request", …)`: `let asked = try page.watch_requests("**/orders", io)`, and later `asked.seen(io)`, those that were made since.
- `page.context().new_cdp_session(page, io)` speaks the browser's own protocol: `send(method, params, io)`, `watch(event, io)` keeps the events of
  one name, with `seen(io)` for all so far and `next(ms, io)` for the one to come, and `answer(event, function, text, io)` asks a function which `Command`
  is sent at each: the page waits for it where the protocol lets it, as at `Fetch.requestPaused`.
- A file is a path from the package, or `blinkrun::file_of(name, type, text)`, or a list of either.
- `beforeAll` and `afterAll` are the third parameter: a type of yours that implements `blinkrun::Given` (`begin`, `end`) and can be written as JSON.

## How it runs

The main process finds the specs, copies their package to `kova-out/blinkrun` in it, writes a `main` that calls them all, and builds that as **one
program** (`test/kova_build.ts`). Runs in one package at the same time build one after another, under a lock, and each plays a copy of its program that
goes with the run. It asks the program which tests there are. From there on a spec in Kova is a suite like any other: projects,
retries, `--grep`, `file:line`, shards, reporters and the order of files know nothing of Kova.

A worker starts the program once and keeps it for the files it plays (`test/kova.ts`). The program says what the test does, a line of JSON for each
call; the worker makes the call on the `Page`, `Locator` or `expect` that a TypeScript spec has, and sends back a value or a failure. So waiting,
matchers, messages, steps, pictures and traces are not written twice, and can't drift apart. A round trip takes 0.08 ms.

The compiler's formatter runs on the copy. A file it changed is written back, if nobody has changed it since.

### When it is built

**The program is made of the texts of its packages, the compiler with its settings, and the version of Blinkrun; it is built again when one of these
isn't what it was at the last build, or can't be known to be.** `KOVA_CACHE=0 blinkrun test …` builds it in any case, and so does the first run after
`kova-out/blinkrun` was taken away.

A mark says what it was made of (`test/kova_mark.ts`). The compiler finds out by itself that nothing has, but it reads, checks and links
all the same: in a package of 52 files with eight more packages behind it, `blinkrun test --list` took 0.72 s of a processor and 147 MB each time. With the
mark it takes 0.06 s and 34 MB. The mark is `kova-out/blinkrun/built`. It names

- the text of the package's sources, of its `kova.toml` and of the `main` that was written for these specs: another choice of files is another program;
- the same of each package that `kova.toml` names by its folder, and of those that they name. The hash of a file counts, never its time;
- the compiler (what `kova version` says, its file, its runtime), the variables that begin with `KOVA`, the version of Blinkrun, the machine's kind;
- the program itself, by its hash.

It is taken away before a build and written after it, when nothing around the package has changed meanwhile. So a run that was cut short leaves none.

There is no mark, and each run builds, when a package that is used comes from a repository or has C or JavaScript in it (`c.h`, `[c]`, `js.js`, `js/`),
has a link among its sources, or has a `kova.toml` with anything else that isn't known here; when `KOVA` names a script; and with `KOVA_CACHE=0`.

### Clearing away

| What happened | What runs | With which state |
| --- | --- | --- |
| the test passed | the next test: same worker, same program, new context and page. `end` after the last one | as the tests left it |
| a `try` failed, also of an expectation | picture and trace, `end`, then a new worker, a new program and `begin` for the tests that are left | as it is in memory |
| the time is over | calls in flight fail and sleeps end; then as after a failed `try` | as it is in memory |
| … and the test goes on for 3 s | the program is killed; a new one runs `end` | as it was saved last |
| a panic | the program is dead; a new one runs `end` | as it was saved last |
| the worker is gone, killed or by Ctrl+C | the program sees its input end, its calls fail, and it runs `end` for each file it had begun, for 10 s at most. What `end` prints goes nowhere | as it is in memory |

The state is saved after `begin`, after each test, and where the spec says so with `t.save(given, io)`. Call it when something was made that has to be
cleared away: what was made after the last `save` is what a panic leaves behind.

### What is wrong with a spec

It becomes a test of that file that fails, and all other specs run: one that doesn't compile (the compiler's text), one whose program ends while it
tells its tests (the panic and its place), two tests with one name, no function of the file's name, no compiler, a library of another version. An
error in a module that specs share breaks all that are in the package: the first has the whole text.

A test whose block didn't run fails too: a name that isn't the same each time must not pass.

### Where it failed

An error that leaves a test goes on through `main`, and Kova writes the places it passed. The worker reads them, so a failure in a page object has the
line there and the line in the spec, as in TypeScript. That is known only for the call that failed. In a trace, a call that passed has the line of its step, or
of its test: name the steps.

## What it costs, measured

2026-12-30, on 6 of the 16 CPUs of a machine busy with other work (load 38 to 113), so processor time counts and the wall clock says nothing. All
processes together, the pages' server too, and the memory of their cgroup, which counts cached files. Ranges of three rounds, six for the first two
rows of the first two columns, in turns. The load makes the numbers larger: at a load of 7 to 35 the first row was 2.3 to 2.5 s, 1.9 to 2.5 s and
52 to 60 s.

| The same tests | in Kova | in TypeScript | in TypeScript, Playwright 1.58.2 and Chromium |
| --- | --- | --- | --- |
| eleven, ten times each, two workers: CPU | 2.9 to 4.0 s | 2.7 to 3.8 s | 57 to 75 s |
| … memory, peak | 99 to 114 MB, once 169 MB | 90 to 102 MB | 945 to 1,060 MB |
| all eighteen once, one worker: CPU | 0.50 to 0.78 s | 0.42 to 0.56 s | 8.1 to 8.5 s |
| … memory, peak | 77 to 158 MB | 68 to 74 MB | 666 to 675 MB |
| from an edited test to its result: CPU | 0.24 to 0.28 s | 0.17 to 0.18 s | |
| the same in a folder that was never built | 0.26 to 0.33 s | | |

A package of 126 specs, 401 tests, 28,600 lines and page objects of 10,100 lines more, all in one program: 2.5 s of CPU and 297 MB the first time, 0.7 to
1.0 s after an edit in a spec or in a page object that others import, and 0.6 to 0.8 s with nothing changed. The program has 32 MB, that of the
eighteen tests 2 MB.

## The other way, not chosen

Tests as `test "…"` blocks, `kova test` as the runner and the browser linked into the test program. It was built and measured: an edited test took
3.6 s of processor time and 1.1 GB to build, since the browser is linked again each time (9.7 s with `--release`). `kova test` has no hooks for a file, no retries, no
limits of time that leave the others alone, no tags and no reports, and the matchers would have had to be written a second time.

## What it lacks

- `toHaveScreenshot`, frames, `evaluateHandle`, `intervals` of `toPass` and more than one of `expect.poll`, `not` and `closeTo` of
  `expect.any` and its like, forms and files in the body of a request, WebSocket messages that are no text, and those of the server: they pass.
- A line for the calls that passed: Kova has no way to ask where a function was called from.
