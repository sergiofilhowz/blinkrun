# js

The JavaScript engine: `jsvm::compile` turns JavaScript or TypeScript into `Code`, a `jsvm::Vm` is a realm that runs it, a `jsvm::Host` is what
the realm lives in. ECMAScript 2025 with annex B, and `using` of ES2026; not `import defer` or decorators. The judge is
Chromium's V8, to the text of its errors and the columns in `Error.stack`. The built-ins are in `jslib`, over this package's API.

```kova
var vm: jsvm::Vm = jslib::template().clone()                      // a realm: 0.1 to 0.25 ms, 0.5 MB
let code: jsvm::Code!jsvm::SyntaxError = jsvm::compile(source, url, jsvm::Options{ kind: jsvm::Kind.Module, .. })
let m: u32 = vm->add_module(code, url)                          // then its requests and targets
let done: jsvm::Value = try vm->evaluate_module(mut host, m)      // a promise
try vm->run_jobs(mut host)                                      // microtasks
if vm.wants_collection() {
    vm->collect(mut host)
}
```

## For who embeds it

- **`Code` is one copy for the whole process.** Compiling is pure and needs no realm; `code.clone()` counts a reference and may go to
  another thread. Compile a file once and give it to every page. `to_bytes()` and `Code.from_bytes(bytes)` are the cache on disk:
  `from_bytes` gives `null` for bytes of another version of the compiler and for all that isn't sound code: a file is input like any other, so
  it is verified as what the compiler makes is. `code.is_module()` says which of the two it is; `run_script` and `add_module` each take only one.
- **Collections are the host's to start**, between tasks: no JavaScript and no native on the stack, no `Value` in a variable of the host.
  `vm.wants_collection()` says when it is worth it. What only the host leads to is marked in `Host->trace`; the objects of the host that
  died are in `vm->take_dead()`. A task that makes 2 GB (`Config.heap_bytes`) of objects ends the process.
- **Microtasks that make others** would fill the heap before a collection comes. `vm->run_some_jobs(host)` is `run_jobs` that ends early when the heap
  wants one: call `vm->collect_within(host)` then, and go on until `vm.has_jobs()` says no. This collection may come while functions of the host
  wait for the microtasks to end, whatever they have in variables: all that was there before counts as alive. It gives false when it only noted what
  that is, and nothing was traced. When the queue is empty `vm.wants_collection()` holds again: a whole collection is due.
- **A `Value` is a word** and stays valid until the next collection: nothing moves.
- **`Thrown`** says that there is an exception, `vm->take_exception()` what it is; `Thrown.Terminated` has none. Write
  `return vm->throw_type("…")`.
- **A script without an end** ends when the host wants it: `Host->now` is asked after every 256 heads of loops, calls and microtasks, and may
  call `vm->terminate()`. Nothing of the realm runs after that, and `vm.is_terminated()` tells of it. Natives count as well: loops over
  a length, which a page may say is 2 ** 53, regular expressions that go back for ever, and so does what they do in one go, by its size. Only one
  operation on a BigInt of millions of digits goes on to its end.
- **`vm.thrown_place()`** is where the exception that waits was thrown, `{ url, line, column }`: for values that have no `stack`. `Options.first_line`
  is what errors call the first line of a text: 0 for a text with a line of the host's own before it.
- **Exotic objects** of the host (`vm->set_exotic(o)`) ask it before every access: give the flag to classes that need it only. Reads of all
  others, getters on prototypes among them, are remembered where they stand in the code.
  `vm->set_exotic_attributes(id)` names a native that gives the attributes of what `exotic_get` answers for, else they are writable, enumerable and
  configurable. In `exotic_set` and `exotic_delete`, `vm.throws_when_refused()` says whether a refusal is a TypeError: in strict code, for built-ins
  and definitions, not in sloppy code, `Reflect.set` and `Reflect.deleteProperty`.
- `vm.running_url()` is the name that the file was compiled with whose code runs, also in what it gives to `eval` and `Function`: what the
  specifiers of `import()` and other addresses in a script are relative to.
- `vm->fix_prototype(o)`: nobody gives `o` another prototype from then on, as the global object of a page has it.
- `vm->inspect(host, v)` is an argument of `console.log` as `msg.text()` of Playwright gives it. `vm->set_describer(id)` names a native of the
  host that says what to call its own objects, also within other values: `[div#a.x]`.
- `vm.async_context()` and `vm->set_async_context(v)`: a value that every callback of a promise and everything after an `await` gets back, as it
  was when it was made. It is what `AsyncLocalStorage` needs.
- `vm->serialize_with(host, v, transfer)`, `vm->deserialize(host, bytes)`: structured clones, also between processes. Objects of the host go
  through `Host->write_object` and `Host->read_object`.
- `Options.library`: code of ours; its functions print as `[native code]` (unless `shows_source`), its frames stay out of `Error.stack`.
- `vm->speak_webkit()`, for a realm, and `Options.webkit`, for what is compiled, have errors say what Safari's engine says: the text with the piece of source
  (`null is not an object (evaluating 'a.b')`), `line`, `column` and `sourceURL`, and a `stack` of `name@url:line:column`. Only what throws asks for it.
- `vm->trace_element(id, name)`: a native that waits for several promises names itself in the stacks of what awaits it
  (`at async Promise.all (index 0)`).
- `vm->own_names(host, o)`: the names that `Object.keys` gives, from a cache by shape. `vm.memory()`: what a realm takes, by part.

Where the API differs from the sketch in `docs/ARCHITECTURE.md`, because Kova has one function per name and type:

- `vm->string_utf16(units)` makes a string, `vm.text_utf16(v)` reads one; `vm.unit_of(units, i)` reads a unit of what `vm->units(v)` gave.
- `vm.bytes_of(v)` reads a buffer or a view, `vm->write_bytes(v, at, bytes)` copies into it, and `vm->buffer_store(v)` gives the list behind it
  (a view begins at `vm.view_offset(v)`).
- `vm->to_key(host, v)` is `ToPropertyKey`; `vm->key("name")` is the key of a text (an index for `"7"`), and `Key.atom(vm->atom("name"))` the
  same for text that is known not to be an index.
- `vm->evaluate_module` can throw (a module graph that doesn't link), so it is `Value!Thrown`.
- BigInts pass as limbs (`vm->bigint(limbs, negative)`, `vm.bigint_limbs(v)`, `vm.bigint_is_negative(v)`), lowest first.
- Tables (`vm->new_table`): a position names an entry for good. Positions only grow, over removals, clears and growth, so a walk keeps the last
  position it saw and asks for `vm->table_next(t, last + 1)`.

## How it is made

| files | what is in them |
|---|---|
| `syntax/` | lexer, parser (with TypeScript, whose types it drops), scopes, the compiler, `image.kova`: the form of `Code`, `verify.kova` |
| `tools/plain.kova` | the loop for instructions that call nothing: it hands on what it can't do |
| `tools/interpret.kova` | the loop for the others. `tools/expand.py` puts the small helpers of both in line and writes them to `src/` |
| `heap`, `gc` | cells of 8-byte words in one reserved range, named by their index; mark and sweep, nothing moves |
| `shapes`, `objects`, `elements`, `exotics`, `proxies` | objects: a shape names the slots, objects used as maps have one of their own |
| `operations`, `instructions` | what the loop hands on: operators and accesses in all generality, and rare instructions |
| `frames`, `functions`, `generators`, `promises`, `modules`, `scripts`, `dynamic` | calls, and what runs code; `dynamic` is `eval` and `with` |
| `traces`, `sites`, `errors` | V8's stacks and messages |
| `serialize`, `inspect`, `access` | structured clones, the text of a console, and most of the API |

Values are 64 bits: a double, or a tag and 48 bits. Instructions are 64 bits over registers; calls among functions of ours don't call natively,
so recursion ends with `RangeError: Maximum call stack size exceeded` and a coroutine is a copy of its frame. Property accesses keep the
shape they saw last beside the instruction. After a change in `syntax/` or `tools/interpret.kova` run `python3 tools/expand.py`: it also counts the
version of the compiler that caches are named by, and a test fails until then.

## What keeps a page in its place

The loops read registers, variables and code without looking whether they are there, since `verify.kova` has proven it, once for every `Code`:

- Instructions are known and whole, jumps, tables and handlers lead to the start of one in the same function, nothing runs on behind the end,
  and all numbers of strings, functions, tables and variables name one.
- Every register that is read was written on all ways that lead there. What the engine itself keeps in registers (scopes, iterators, the state
  of a generator, where a name was found) has a kind: an instruction that needs one takes only that, one that reads a value takes none of them,
  and nothing copies them. So no value of a page is ever taken for something of the engine.
- Of which type a value is isn't proven. An instruction that needs an array, a function or a private name looks at the value itself, and throws
  `Internal error: damaged code`. The compiler makes no such code; a file that was changed can hold it.

`tools/fuzz.py` looks for holes in that. It builds an engine that overwrites registers when nothing in them counts any more, and stops when one of
those is read or a variable isn't in its scope; then it runs random programs (`tools/programs.js`), which must all be accepted and print what they
print in Node, and changes their bytecode, which must be refused or run without a fault. The tests of the package do the second for a moment.
Known differences from Node there are V8's: `using` in some places, and `return` of an iterator whose `next` threw.

`vm->set_strain(n)` is for whoever writes natives: it collects at every n-th chance, and freed cells are overwritten, so that an object that nobody
marked is found where it is used. The collector looks at its own work then too: no mark may be left, and no cell may know one that is gone. `tools/krun` runs scripts from a shell, also with `--strain`.

## Results

test262, with the built-ins of `jslib` (`packages/jslib/cmd/test262`), in strict and sloppy mode, 28 December 2026:

| `test/…` | passed | failed | skipped |
|---|--:|--:|--:|
| `annexB/language` | 843 | 0 | 26 |
| `language/arguments-object` | 458 | 0 | 2 |
| `language/eval-code` | 452 | 0 | 1 |
| `language/expressions` | 20,767 | 0 | 431 |
| `language/identifier-resolution` | 21 | 1 | 0 |
| `language/identifiers` | 535 | 0 | 0 |
| `language/literals` | 1,041 | 0 | 0 |
| `language/module-code` | 599 | 0 | 4 |
| `language/statements` | 18,189 | 0 | 34 |
| the other 20 folders of `language` | 1,979 | 0 | 115 |
| **`test/language`** | **44,041** | **1** | **587** |

Passed and failed count runs, most files run twice; skipped counts files. The 587 of the 23,987 files that are skipped need `import defer`
(252), source phase imports (243), tail calls (34), decorators (24), a second realm (19), or one of four smaller features (15). V8 has no
tail calls either; the second realm is what our runner can't give. Counted as failures they would leave 97.5 % of the files.

`test/language` gives the same result with a collection between every two microtasks and the freed memory overwritten.

Times are of a Ryzen 7 9800X3D that other work shares, so they spread:

- The 306 scripts of a large web app (9.7 MB) compile in 0.12 s on one core, 0.16 to 0.24 s while the machine is busy; parsing alone is
  0.08 to 0.09 s of it. They become 35 MB of code that all realms of the process share. Its 608 TypeScript files (3.7 MB) take 28 ms.
- A realm with all built-ins is made in 0.5 to 0.8 ms and cloned in 0.1 to 0.25 ms, for 0.4 to 0.5 MB. Adding all 306 scripts to a realm,
  without running them, takes 0.35 to 0.43 MB more.
- A collection in a page of that app takes 10 to 11 ms on average while the machine is busy: about 6 to mark, 3.5 to walk the heap, 1 for atoms and
  code. Two runs of five specs with much JavaScript had 93 and 97 collections, 1.0 and 1.1 s together.
- `fib(35)` takes 0.37 to 0.42 s, the start of the process included.

`bench/` has 51 kernels; `kova run --release -- --node` in it prints this. Nanoseconds for an operation, ours and those of
`node --jitless` (V8's interpreter, whose built-ins are compiled code), one run each. QuickJS wasn't there to compare with. 15 of the 51 are more than a
quarter slower than node's, most of all spread calls (1.9 times), callbacks of array methods (1.8) and `for…in` (1.7):

| kernel | js | node | kernel | js | node | kernel | js | node |
|---|--:|--:|---|--:|--:|---|--:|--:|
| loop | 6.0 | 6.6 | array_callbacks | 13.9 | 7.8 | spread_array | 33.6 | 23.1 |
| doubles | 8.4 | 8.9 | array_sort | 156.3 | 113.2 | spread_object | 22.1 | 18.1 |
| call_fib | 12.1 | 13.7 | typed_array | 19.6 | 13.1 | destructure_array | 39.3 | 54.2 |
| call_method | 15.7 | 19.9 | string_append | 11.8 | 11.9 | destructure_object | 19.1 | 13.8 |
| call_closure | 16.3 | 14.6 | string_template | 56.5 | 35.4 | make_object | 9.5 | 10.2 |
| make_closure | 12.7 | 34.9 | string_scan | 26.9 | 20.8 | make_array | 10.3 | 12.6 |
| get_property | 4.4 | 3.8 | string_index | 14.5 | 15.8 | make_class | 20.5 | 22.0 |
| set_property | 3.3 | 4.7 | string_slices | 34.5 | 22.9 | make_fields | 33.2 | 31.6 |
| get_inherited | 7.1 | 7.3 | string_split | 31.6 | 22.7 | make_derived | 58.2 | 44.2 |
| get_polymorphic | 14.7 | 12.3 | string_keys | 67.1 | 53.6 | private_field | 24.5 | 22.3 |
| getter | 14.8 | 15.5 | map_get_set | 28.9 | 40.1 | for_in | 18.8 | 11.0 |
| array_read | 9.5 | 10.1 | map_strings | 20.9 | 20.5 | switch_strings | 14.6 | 15.8 |
| array_write | 6.3 | 8.9 | set_has | 23.0 | 25.5 | generator | 48.8 | 36.7 |
| array_push | 18.7 | 17.0 | try_catch | 6.0 | 8.5 | json | 263.0 | 189.9 |
| array_append | 11.9 | 12.7 | throw_catch | 16.7 | 261.1 | regexp | 96.9 | 100.7 |
| array_shift | 16.7 | 35.3 | make_error | 92.1 | 1123.8 | tree_walk | 28.5 | 67.0 |
| array_for_of | 5.1 | 16.3 | spread_call | 38.5 | 20.2 | richards | 109.5 | 126.8 |

### What was tried and isn't here

What gives less than 1 % of the CPU of a real suite isn't worth a line that memory safety rests on. The first three are estimates: counted in the
five specs above, which are heavy on JavaScript, times what one costs (an exit from the plain loop is about 5 ns). The last two were built and timed.

| | Gives |
|---|---|
| natives such as `Array.isArray`, `charCodeAt` and `hasOwnProperty` within the plain loop | about 1.1 % in the five specs, less in the whole suite |
| not entering the plain loop where it does nothing or only a light instruction or two: 20 of 99 million entries | 0.4 % at most |
| 4,096 places instead of 1,024 for the reads that instructions share (`known_place`): 1.1 million exits less | about 0.1 %, for 72 KB more in each realm |
| asking for memory ahead while marking | no gain in a heap made for it, not tried in pages |
| noting what has weak links while marking, in place of a second walk over the heap | faster in a heap made for it, no gain in pages |

## What is missing

- `x = (this.x = 1)` in strict code, where the right side makes the global variable that wasn't there, doesn't throw: the one failure above.
- Decorators, TypeScript's namespaces with values and `import x = require()` are refused; `accessor` fields are plain fields.
- A function in a block of `eval` code whose name a `let` around the call has throws a `SyntaxError`; it should stay in its block.
- A function can be 255 scopes deep in others, and a `finally` can have 250 ways out: past that the compiler refuses the program.
- `inspect` says `Generator` for the object of a named generator function, where Chromium has the function's name.
