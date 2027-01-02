# Notes on Kova 0.3.2

Each entry that says the compiler refuses or can't check something was run again with 0.3.2, as a program of a few lines. Times were
measured with 0.2.0; those of vectors and of `append` hold for 0.3.2 too.

What the guides (`kova doc`, `kova doc <topic>`) don't say, or what is easy to trip over. Add what costs you time.

- `kova check`, `test`, `run` and `build` rewrite your files, unless they have `--release`: they format, write missing types of locals, and
  since 0.3.2 also the marks `->`, `mut` and `own` where only one fits (it prints `marked …`). Look at what it marked: a call that you took for
  one that only reads may change its receiver. `--release` never edits, and refuses files that aren't formatted or lack a mark: CI runs that.
- The same commands wrap `//` comments to 100 columns, and join lines of one paragraph: `// source a` above `// text b` becomes one line. What a
  program reads from comments has to be a list item (`// - source a`), a table or indented; those stay, and so do comments after code.
- `export` alone is an error: `export c fn` for what C calls by name (it lands in the library's header), `c fn` for what it only gets as a
  pointer, also as a type, `c fn(i32) i32`. A package can't be called `js` (`import js` is a package's own JavaScript): ours is `jsvm`.
- No shadowing: a local can't have the name of any function of its module (all files of a directory). Prefer
  specific function names, and small modules.
- A struct with a `Ptr<T>` field is a "handle": its pointer can't be copied into a local. Pass raw pointers as
  parameters, or use an index into a `List`. `list[i]` costs 5% to 25% more than a raw pointer with checks on, and
  next to nothing with `checks = false`.
- `match` on a `u8` or an enum compiles to a jump table: an interpreter loop runs over a billion instructions a second.
- A call through an interface parameter with a `T!E` result costs about 2 ns.
- `List->reserve(n)` of a huge list only reserves addresses; memory is used as items are appended. `List.filled` touches all.
- A panic ends the process: no recovery. Parsers of outside data must check instead of index.
- No labels on `break`: move nested loops into a function and `return`.
- Big constant tables: `const TABLE: [N]u16 = [...]` is fine and costs no start-up time.
- `error[cannot-check]` means the compiler gave up on a statement: split it into simpler ones. First see whether an `import` is missing: `dom::Quirks.No` assigned to a field without `import dom` says the same. The entries below that name it are what is left of
  it in 0.3.2.
- The functions of a type live in the module that declares it. Other modules write free functions.
- A condition over several lines needs parentheses: `if (\n    a\n        && b\n) {`.
- Returning a view of a `?T` out of a list of a generic struct is `cannot-check` (`fn (s: Slab<T>).at(i: usize) T in s`, after a test for null).
  Give back the option (`?T in s`), or keep the `T`s in a list of their own.
- A `match` arm of an enum with fields binds nothing: read them through the subject, `Mutation.Inserted => use(record.node)`.
- `for b in p.list_or_text.bytes()` borrows `p` for the whole loop: a `return p->fail(…)` in it is `cannot-check`, and without the
  `return` it is `loop-change`. Look first, act after the loop.
- `kova check --release` also checks the bodies that no test reaches; the development check only warns about them.
- `kova check` in one package reads its neighbours' files as they are now. To check against what is committed, copy your package beside a
  `git archive` of the others.
- `??` takes a value, not a `return`. Bind the option, test it for null, and go on with it.
- There is no call that copies one slice into another: write `for i, b in from { to[i] = b }`. To the end of a list, `out->append(xs[a..<b])` copies
  plain items at once. Without `.clone()`: that makes a list each time and takes 11 ns where the plain call takes 2 (4 to 64 bytes); `push` in
  a loop takes 34 ns for 64 bytes and 570 for 1,024, where `append` takes 9. A list can't be appended to itself without the clone.
- There is no `kova fmt`: `kova check` formats.
- `std::math` is musl's: other last bits than V8's in `exp`, `log`, `log2`, `log10`, `log1p`, `sinh`, `cosh`, `tanh`, `asinh`, `acosh`, `atanh`, `sin`,
  `cos`, `atan2` and `pow`. `jslib::fdlibm` has V8's.
- `i32(x)` of a `u32` above its range panics, also when only the bits matter: `i32.wrap(x)`, `u32.wrap(x)`.
- Character literals are `u8`: a code point is compared with `u32('%')`.
- A function whose first parameter is a struct or an enum of the module becomes a method, in test files too.
- No lists or struct fields of slices (`List<[]u8>`, `struct S { view: []u8 }`): keep where they start and end.
- An anonymous function is an argument and nothing else, no local and no field, and it can't use a `std::Io` around it: load what it would read
  beforehand.
- A struct can't be used as a whole once one of its fields moved out (`moved`); its other fields can.
- `??` in `??` needs parentheses.
- `format` is reserved for methods, `packed` and `iterator` are reserved words, and an enum variant can't have two capitals in a row (`Html`).
- `x != x` isn't allowed as a test for NaN: `math::is_nan(x)`.
- `std::math` has `trailing_zeros`, `leading_zeros`, `count_ones` and `widening_mul` (two `u64` to the 128 bits of their product) since 0.3.0. There is
  still no 128-bit integer.
- A path of a dependency in `kova.toml` must be relative.
- `kova build --release` refuses files that `kova check` hasn't formatted.
- The compiler stops putting functions into their caller once the caller has grown to some size. In `jsvm::Vm.execute`, one loop of 1,000 lines,
  480 calls to one-line helpers stayed calls, and the interpreter was four times slower. Small functions elsewhere were fine. 0.3.2 does the
  same: of 960 calls in one `match`, 704 stayed, and `js` without its script is 2.35 times slower over its kernels. Look for it in your hot loops: `objdump -d --no-show-raw-insn kova-out/release/<program> | awk '/^[0-9a-f]+ </{f=$2} /call /{if (f ~ /your_loop/) t[$NF]++}
  END{for (k in t) print t[k], k}' | sort -rn`. What helps: move rare cases into functions of their own, or write the helpers out by hand;
  `js` does that with a script, `packages/js/tools/expand.py`.
- `--internal-symbols` needs Kova's own linker, so no `c.h` in the program. A program with C keeps its symbols anyway: `nm` and `objdump` show them.
- C with a `c.h`: a function of ours that calls C needs `#c(never_blocks)` on the line above it; a C function that returns a pointer gives `?Ptr<T>`; a struct
  with a `Ptr` field is a handle, whose `Cleanup`, `Clone` and `AnyThread` are written by hand; `ptr::cast` is only accepted as the value of a `let` with a type.
- What `std::crypto` marks `#c(blocks)` (`update` of every hash, `hmac`, `seal`, `open`) goes to another thread and back at each call, once the program has tasks, however few bytes
  it has. For a large body that costs nothing, for 32 bytes many times the hashing: PBKDF2 with 4096 turns took 31 ms of processor and stopped the loop for 50 to 200 ms. Now it takes 2.5 ms
  (`Hasher.near` in `packages/keys`). A small program may not show it: outside of a loop that waits for descriptors the call is a plain one.
- Release programs use mimalloc, whose large blocks ask for huge pages: a list of 4 MB of which 100 KB are used can take 2 MB for each
  part that is touched. `madvise(MADV_NOHUGEPAGE)` on the block, and `MADV_DONTNEED` on what isn't needed any more, brought a realm from 4 MB to 0.5 MB.
- `return` of a sum over `u32`s that can pass 4 billion panics in a check build and wraps in a build without checks: count bytes in `usize`.
- Vectors are compiled for plain x86-64 (SSE2), whatever the machine has, and only code written with vectors is vectorised. For `f32x8`, measured:
  `+`, `*`, comparisons and `select` under 1 ns; `simd::min` and `simd::max` 2.6 ns (they look for NaN: compare and select instead); `simd::fma` and
  `simd::floor` 6 ns, calls (for 0 to 2^22, `(v + 8388608.0) - 8388608.0` less 1 where that is above `v`); `v.min()` and `v.max()` 25 ns (ask a mask
  with `.any()` or `.all()`). `min()` and `max()` of integer lanes are fast.
- There are no conversions between vectors of whole and real numbers, nor between widths: a lane at a time costs about 1 ns. Three channels of a px
  fit into one `f32` (`r + 256 g + 65536 b` is below 2^24), so one conversion serves them all.
- More that is only `cannot-check`: arms of a `match` that give array literals to one slice (`xs = [1, 2]`). Constants, `xs = ONE`, are fine.
- Where `perf` isn't permitted: release programs keep frame pointers, so a library for `LD_PRELOAD` that takes a sample at each `SIGPROF` and follows
  `rbp` tells which functions a whole round spends its time in, by the symbols a program with C has.
- `for one in p.items { p->touch(one) }` is refused (`loop-change`): the list is borrowed from `p` for the whole loop. Count: `for i in 0..<p.items.len()`.
- A field with a default isn't free to add: every literal that doesn't name it needs `..` at its end, also in other packages (`missing-defaults`).
- `s->at(i).name = own given` is `cannot-check` when `name` is an optional of something that owns memory (`?String`) and the value isn't one. Bind the
  place first: `let one = mut s->at(i)`, then `one.name = own given`. `s.items[i].name = own given` is fine as well.
- Whether a release program checks its bounds is up to the `kova.toml` it is built from alone: what its dependencies say is ignored, in both
  directions, and without a setting there are checks. A fuzzer without them finds loops and no index past an end.
- `std::Stop.after(d)` is a stop that comes `d` after the one it is called on; such stops chain, and one of them can be asked for directly. `parting.after(1s)` gives a grace period that ends by itself.
- `List` has no `insert`, it is `insert_at(i, x)`, with `remove_at(i)`.
- `p.f(p->g())` is refused (`same-value`): an argument that changes the receiver has to be a statement of its own before the call.
- A number of type f64 in `"${n}"` prints as `300.0`; for JavaScript's text use `jsvm::number_text(n)`.
- A loop that calls nothing keeps its variables in registers; one call anywhere in it, also on a way that is never taken, and they live on the
  stack. An interpreter became 1.6 times as fast by giving the instructions that need no call a loop of their own, which returns to the other
  loop for the rest (`js`, `tools/plain.kova`).
- A parameter `i: mut usize` is read as `i` and written as `i.* += 1`.
- Constants can't hold `[]String`, but `[2]String` they can, and since 0.3.2 structs with optional fields. Lists of numbers in a `for` need their type,
  `for n in [_]u32([1, 2])`, and a value that isn't used needs nothing: `_ = f()` is an error, `f()` is fine.
- `let text: String = p.map.get(k) ?? ""` is a view into `p`: no call `p->…` before its last use (`borrowed`). `.clone()` it.
- A plain function, one without `io`, gets a real `std::Io` only by way of C: an `export c fn` with `io` as its last parameter that a C source calls
  by its name (not through a pointer to it). It works on the loop's own thread, on foreign ones and with one CPU. Only the exports of the root
  program are emitted; one of a dependency is a link error. So `src/main.kova` holds `blinkrun_fetch_at_once`, and `packages/play/at_once.c`
  declares it `weak`, for the programs that don't have it.
- The tasks of an outermost `taskgroup (io)` go round-robin over the I/O workers, the first to the thread of the group's own body. When the body
  blocks in C, that task never runs. Tasks of a `taskgroup (cpu)` run on another thread.
- A place that is an optional field has the type `mut ?T`, not `?mut T`. Often no local is needed: `if s.field != null { s.field.n = 4 }`.
- `let it = mut p->state(node)` can't live across another `p->…` call: end with it first, or fetch it again after the call. The same for what a `match` has open: read what is needed at the top.
- Tests that step a page's clock must begin far from the machine's time (`clock.origin + 60000.0`): within 50 ms of it the machine's own clock counts, and on a
  machine under load the steps are others.
- `let done: T!E = f()` can't be returned whole (`return-result`): `let done: T = try f()`, then `return done`.
- Seen with 0.2.0, and no small program shows them in either version, nor does `js` with the workaround taken out: a release build that stops
  with `x86-64 encoder write outside the declared clobber mask` (a `match` on a `u32` with thirty arms that copy a struct of 16 bytes) or with
  `NativeFault.Verify … InvalidBounds` (`ptr::of(xs[at])`; 0.3.2 mended one cause). To find such a function, replace one body at a time by
  `panic("stub")` in a copy of the package and build: a build takes a fifth of a second.
- A child that asks to die with its parent (`PR_SET_PDEATHSIG`, `bwrap --die-with-parent`, `setpriv --pdeathsig`) dies with the *thread* that started
  it. `process::Child.open` starts it on a pool thread, and those end after 30 s without work, all but one: of three children at once two were
  killed after 30.0 s. Put a program between that lives as long as the child (`timeout`), as `packages/android/src/box.kova` does.
- A program whose standard output nobody reads any more is ended by SIGPIPE at its next write, through `stdout::print` and `fs::FileWriter.stdout`
  alike: nothing after that line runs. A program that has something to clear away opens `/proc/self/fd/1` and `/proc/self/fd/2` at its start: with an end of
  its own the pipes never lose their last reader. It has to read there once nobody else does, or a full pipe stops it (`packages/blinkrun/src/program.kova`).
- Leaving a `taskgroup` by `try` or `return` cancels its tasks. Where they must end in order, keep the result in a `let` from before the block and
  return it behind the block.
- A task that is cancelled drops what it holds. A token that goes round in a channel is lost if its holder is stopped before it gives it back:
  let one task hand out tokens that nobody has to give back. The seeds of `testing::World` find this, a run of the program doesn't.
- When a receiver ends, what still stands in its channel is not dropped: who waits for an answer to it waits for ever. Receive to the end.
- An error that leaves `main` in a dev build prints `error trace:` with each `try` it passed. A panic prints its stack. Both name files as seen from the package that was built.
