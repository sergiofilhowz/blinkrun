# Blinkrun: architecture and contracts

One native binary, written in [Kova](https://github.com/kovalang-org/kova) 0.3.2, that runs Playwright test suites
with the browser inside it: no Node, no Chromium process, no DevTools protocol. The first goal was the E2E suite
of one real product (386 desktop specs) with a large gain in time, CPU and memory over Playwright + Chromium, and the same
behaviour. Chromium 145 is the reference: where a standard and Chromium differ, Chromium wins.

## Where the time goes today (measured 2026-12-28, 4 CPUs, 3 workers)

| | Wall | CPU | Memory, peak |
|---|---|---|---|
| As CI runs it (trace and video of every test) | 496 s | 1,489 s | 2.7 GB |
| Nothing recorded | 312 s | 715 s | 2.5 GB |

The whole desktop suite: 386 specs, 17 of them skipped. With more workers and nothing recorded: 227 s with 4, 190 s with 8.

Shares, from an earlier run without recording that left out 22 specs (579 s of CPU): renderer 249 s, Node workers 67, GPU process 64, browser process 48, `vite preview` 48, network
service 36. The API and PostgreSQL use about 90 s on the other side: the real floor.

## The shape

One process per worker, single-threaded for everything that has state:

```
worker process
  World
    test realm    jsvm::Vm + play::TestHost    the spec files (TypeScript), `test`, `expect`, `page`…
    contexts      cookies, storage, permissions
      pages       jsvm::Vm + web::Page         DOM, styles, layout, timers, input
  event loop      timers, frames, finished I/O, waiting locators
  I/O tasks       HTTP, WebSocket, files: Kova tasks that send events into one channel
```

- **No IPC, no polling.** `locator.click()` is a pending operation of the event loop. It is tried again when the page
  changed (DOM version, style, layout, frame), not every 100 ms.
- **Every state is a value.** A `Vm` or a `Page` holds its whole state in lists and maps, without pointers to outside,
  so `.clone()` is a snapshot. A booted realm is cloned, never booted twice; loaded pages may be cloned later on.
- **Compiled once.** Scripts and style sheets are compiled by content hash once per machine and shared by all pages.
- **Lazy rendering.** Style and layout run when something reads them; pixels are made for screenshots and video only.

## Packages (`packages/<name>`, each a Kova package with path dependencies)

| Package | Holds | Depends on |
|---|---|---|
| `text` | Unicode tables, UTF-16/WTF-8, RegExp engine, BigInt, number⇄text, dates and time zones, Intl data | |
| `js` | Parser (JS + TypeScript), bytecode compiler, interpreter, garbage collector, object model, modules, promises' jobs | `text` |
| `jslib` | The ECMAScript built-ins and Intl over `js`; `jslib::template()` is the booted realm that all others are cloned from | `js`, `text` |
| `jscore` | The engine as Apple's JavaScriptCore: virtual machines with contexts in them, asked and answered in bytes, for `import JavaScriptCore` of an iPhone's app ([ios/DESIGN.md](../ios/DESIGN.md#scripts)) | `jslib`, `js` |
| `gfx` | Fonts (TrueType, CFF, WOFF/WOFF2, colour bitmaps), shaping, path rasteriser, painter, image codecs | `text` |
| `net` | URL, HTTP/1.1 client over `std::net`/`std::tls`, WebSocket client, cookies, multipart, inflate/brotli/zstd | `text` |
| `dom` | Node tree, atoms, HTML/XML parser and serialiser, mutation records | `text` |
| `css` | CSS parser, CSSOM, selectors, cascade, computed `Style`, invalidation, transitions and animations | `dom`, `text` |
| `layout` | Box tree, block/inline/flex/grid/table/positioned/SVG layout, geometry, scrolling extents, hit testing, carets | `css`, `dom`, `gfx`, `text` |
| `paint` | Stacking order, display list, painting of boxes, text, images, SVG, effects | `layout`, `css`, `dom`, `gfx` |
| `web` | `Page`: the browser realm's bindings and behaviour (events, input, editing, fetch, storage, canvas, workers…) | all above |
| `play` | Test runner, Playwright API, expect, fixtures, reporters, Node shims, screenshots and video | `web` |
| `android` | `blinkrun android`: the system out of the SDK's image, the device's sandbox, a round of an app's instrumented tests ([android/](../android/README.md)) | |
| `swift` | A compiler of Swift and C that makes x86-64 in memory, function by function as they are called, and runs it ([ios/DESIGN.md](../ios/DESIGN.md)) | `jscore`, `net`, `text` |
| `git` | Fetches one commit of a public repository over HTTPS, without its history | `net` |
| `ios` | `blinkrun ios`: reads an Xcode project or a package, runs and tests the app, paints its screen; has `ios/modules` and `ios/lib` inside ([ios/](../ios/README.md)) | `swift`, `git`, `gfx`, `net`, `text` |
| root `src/` | The `blinkrun` command | `play`, `android`, `ios` |

[ios/](../ios/README.md) has what is in Swift: the modules with the names of an iPhone's, and the standard library. `packages/ios/library.c` holds all of it, for the program; `packages/ios/tools/embed.py` writes that.

Packages can't depend on each other in a circle. A package must check, test and build **on its own**.

## Contracts

`packages/dom/src/dom.kova` and `packages/css/src/style.kova` hold the shared data types and are the contract for
their users. Names and meanings there may grow but don't change without a look at all of these.

Conventions: node ids, atoms and handles are `u32`, `0` meaning none. CSS lengths are `f32` px; layout uses
`i32` in 1/64 px (`LayoutUnit`, as Blink: same rounding and snapping). Text is UTF-8 in `String` (WTF-8: a lone
surrogate is kept as three bytes); offsets that JavaScript sees are UTF-16 units.

### `js`: what embedders use

```
pub struct Value implements std::Equality            // NaN-boxed u64, plain data
  UNDEFINED, NULL, TRUE, FALSE constants; Value.number(f64) .int(i32) .boolean(bool)
  .is_undefined() .is_null() .is_nullish() .is_boolean() .is_number() .is_string() .is_object() .is_symbol() .is_bigint()
  .as_number() f64   .as_boolean() bool
pub enum Thrown implements std::Error { Exception, Terminated }     // the thrown value waits in the Vm
pub struct Args { pub this: Value, pub base: u32, pub count: u32, pub new_target: Value }   // plain data
pub type Key: plain data; Key.atom(u32) Key.index(u32) Key.symbol(...)

pub interface Host {                                  // implemented by web::Page and play::TestHost
  fn (h: mut Self)->native(vm: mut Vm, id: u32, args: Args) Value!Thrown       // ids >= HOST_NATIVES are the host's
  fn (h: mut Self)->exotic_get(vm: mut Vm, object: Value, key: Key) ?Value!Thrown        // null: ordinary lookup goes on
  fn (h: mut Self)->exotic_set(vm: mut Vm, object: Value, key: Key, value: Value) bool!Thrown  // false: ordinary set
  fn (h: mut Self)->exotic_delete(vm: mut Vm, object: Value, key: Key) ?bool!Thrown
  fn (h: mut Self)->exotic_keys(vm: mut Vm, object: Value) List<Key>!Thrown
  fn (h: mut Self)->import_module(vm: mut Vm, specifier: String, referrer: u32, promise: Value) !Thrown  // import()
  fn (h: mut Self)->import_meta(vm: mut Vm, module: u32, meta: Value) !Thrown
  fn (h: mut Self)->rejection(vm: mut Vm, promise: Value, reason: Value, handled: bool)
  fn (h: mut Self)->now(vm: mut Vm) f64               // ms since the epoch: Date and performance use it
  fn (h: mut Self)->random(vm: mut Vm) f64
  fn (h: mut Self)->trace(marker: mut Marker)         // roots the host holds; called between tasks only, and again
                                                      // until it marks nothing new: marker->mark(v)  marker.is_marked(v)
}
```

Everything that can run JavaScript takes `(vm: mut Vm, host: mut Host, …)`:

```
Vm.new(config) Vm                 a realm with all built-ins; cloned from a template: `template.clone()`
strings     vm->string(utf8) vm->string_utf16([]u16) vm.text(v) String  vm.string_length(v)  vm.string_utf16(v) List<u16>
            vm->to_text(host, v) String!Thrown
convert     vm->to_number(host, v) f64!Thrown  vm->to_int32 vm->to_uint32 vm->to_object vm->to_key vm.truthy(v) vm.typeof(v)
atoms       vm->atom(text) u32    vm.atom_text(a) String
objects     vm->object() vm->object_with(proto) vm->array([]Value) vm->get(host, o, key) vm->set(host, o, key, v)
            vm->define(o, key, v, flags) vm->own_keys(host, o) vm->has vm->delete vm.prototype(o)
            vm->get_named(host, o, "name") vm->set_named(host, o, "name", v)      // for call sites that aren't hot
            vm->list_from_iterable(host, v) List<Value>!Thrown  vm.is_array(v) vm.is_callable(v)
functions   vm->native_function(id, name, length) vm->method(o, name, id, length) vm->getter(o, name, id)
            vm->accessor(o, name, get_id, set_id) vm->native_class(name, constructor_id, length, parent) Class{constructor, prototype}
            vm.arg(args, i) Value     vm->call(host, f, this, []Value) Value!Thrown   vm->construct(host, f, []Value)
host object vm->host_object(proto, class: u32, data: u64) Value    vm.host_class(v) u32 (0: not one)   vm.host_data(v) u64
            vm->set_exotic(v)         // property access asks the host first
            vm->take_dead() List<DeadObject>    // {class, data} of host objects that the last collections freed
errors      vm->throw_type(text) Thrown  vm->throw_range  vm->throw_syntax  vm->throw_value(v) Thrown  vm->take_exception() Value
            // used as `return vm->throw_type("…")`
promises    vm->promise() vm->resolve(host, p, v) vm->reject(host, p, v) vm.promise_state(p) vm.promise_result(p)
            vm->then_native(host, p, ok_id, error_id, data: Value)  vm->run_jobs(host)      // microtasks, until none is left
            vm->run_some_jobs(host)   // the same, but it comes back early when the heap wants a collection: go on until !vm.has_jobs()
natives     a built-in of `jslib` is a function value `fn(mut Vm, mut Host, Args) Value!Thrown` in the Vm's table; a host's native
            is an id that goes to `Host->native`
code        jsvm::compile(source, url, options) Code!SyntaxError            // pure; Code is plain lists
            // options: kind (Script, Module, or Function: a CommonJS wrapper with named parameters), typescript, and `library`:
            // code of ours, whose functions print as `[native code]` and whose frames stay out of `Error.stack`
            Code.to_bytes() / Code.from_bytes()        // the cache on disk
            vm->run_script(host, code) Value!Thrown
            vm->add_module(code, url) u32   vm.module_requests(m) List<String>   vm->set_module_target(m, i, target)
            vm->evaluate_module(host, m) Value (a promise)   vm.module_namespace(m) Value
bytes       vm->array_buffer(own List<u8>) vm->typed_array(kind, buffer, offset, length)  vm.bytes_of(v) ?[]u8   vm->bytes_of(v) ?mut []u8
clone       vm->serialize(host, v) List<u8>!Thrown    vm->deserialize(host, []u8) Value!Thrown      // structured clone, between realms
other       vm->inspect(host, v) String     vm->collect(host) (between tasks)     vm.heap_bytes()      vm->terminate()
            vm->collect_within(host) bool   // between two microtasks, while the host's functions still hold values: those from before stay
```

`Error.stack` has V8's format (`    at name (url:line:column)`), messages match V8's text (specs compare them).

### `gfx`: what layout and paint use

```
FontSystem.open(dirs, io)            // family matching as Chromium on Linux does with fontconfig; `add_face(...)` for @font-face
fonts->select(families, weight, italic, stretch, language) FontSet        // hash-consed, plain id
fonts.metrics(set, size) Metrics     // ascent, descent, line gap (rounded as Blink's SimpleFontData), x height, cap height,
                                     // zero and space width, underline position and thickness
fonts->shape(set, size, text, options, out: mut List<GlyphRun>)   // splits by script and fallback font; kerning, ligatures,
                                     // features; glyphs carry the byte offset of their cluster
Surface, Painter                     // RGBA, premultiplied; paths, strokes, gradients, images, glyph runs, clips, layers with
                                     // opacity, blend modes and filters, shadows: Skia's results are the reference
encode/decode PNG, JPEG, WebP, GIF, ICO; WOFF and WOFF2
```

## Performance rules

- Budget: 0.15 to 0.25 s of CPU per spec, all included; 80 MB per worker process.
- No work that nothing asked for. No `String` copies in hot paths: atoms, handles, views.
- Lists of plain data over many small allocations; ids over ownership graphs; hash-consing for styles and shapes.
- Measure with `perf` on release builds (`kova build --release --internal-symbols`) before and after a change.
- Release programs keep their checks (`[release] checks = true`): pages choose the input, and a wrong index has to stop with a message,
  not read past the end. Where a measurement shows a hot loop that pays dearly, that loop alone goes without, its bound proven beside it.

## Rules of work

- English in code, comments, commits and docs. Comments say why, not what.
- Tests sit beside the code (`*.test.kova`) and run in seconds. Every feature is checked against Chromium with
  `tools/oracle/oracle.sh` or against a public suite in `.suites/` (`test262`, `html5lib-tests`, `wpt`), never
  against memory alone. Keep the runner of a public suite in `packages/<name>/cmd/<runner>/` and its pass count in the package's
  README.
- `.suites/` and `fonts/` are not in git: [SUITES.md](SUITES.md) says what belongs there.
- A problem of the compiler is worked around and noted in `docs/KOVA_NOTES.md`.
- Code or data that comes from another project gets a row in `THIRD_PARTY_NOTICES.md`, in the same commit.
- What is committed must pass `tools/check.sh HEAD <package>`, which exports the commit and runs the release check (2 s; `--test` runs
  the tests too). A package that fails there blocks everybody who builds the binary.
- Give heavy programs a limit of memory, our own and loops in scripts included (`ulimit -v` or `systemd-run --user --scope -p MemoryMax=4G`):
  a `wpt` without one once grew to 65.9 GB in 90 seconds, and the kernel ended what else was running.
- End only processes of your own, by their id. Never `pkill` or `killall` by a name or a pattern.
