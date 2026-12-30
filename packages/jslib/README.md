# jslib

The built-ins of ECMAScript 2025, `Intl` and `Temporal` over the engine `js`, and what Chromium 145 has beyond them (iterator
helpers, `Array.fromAsync`, explicit resource management, base64 of `Uint8Array`, `getOrInsert` …). The judge is Chromium 145, to
the text of its errors; where Chromium has a bug that test262 knows, the specification wins.

```kova
let booted: jsvm::Vm = jslib::template()       // once per process: 256 KB with everything installed
var vm: jsvm::Vm = booted.clone()              // a realm of its own
vm.library.locale = "pt-BR"                  // the default of `Intl` and `toLocale*`; "en-US" otherwise
vm.library.time_zone = "America/Sao_Paulo"   // the zone of `Date`; "UTC" otherwise
```

| module | what is in it |
|---|---|
| `builtins` | everything but the two below; `helpers.kova` is for whoever writes natives of their own |
| `intl` | `Intl` and `toLocale*`, over the module `intl` of `text`; formatters are kept by locale and options |
| `temporal` | `Temporal`, with all of ICU's calendars |
| `fdlibm` | the functions of `Math`, V8's to the last bit |

A native that runs a script's code may find any object changed after it. No native keeps `Value`s elsewhere than in the heap or on
the stack: the collector runs when none is on it.

## How it is checked

- `kova test`: the parts that need no other judge, and the size of the booted heap.
- `kova run --release cmd/test262`: test262's `test/built-ins` and `test/intl402` in 8 processes, half a minute. It lists failures that
  aren't in `known.txt` and ends with an error if there are any; `--update` writes that file, paths narrow the run, `--all` and
  `--messages` show more. `chromium.txt` has those that fail in Chromium 145 too (`tools/chromium262.py`).
- `tools/probes`: some 1,700 expressions with what Chromium gives for each (`tools/expect.sh` asks it), most of them errors and
  their texts. `kova run --release cmd/run -- --probes tools/probes/messages.js` gives ours.
- `tools/compare.sh [name] [locale] [zone]`: scripts of real use (`tools/compare`: the date and number formats of an app, sorting,
  large JSON, what a page changes in the built-ins), 31,000 lines that must be Chromium's to the letter. They are, in `en-US`,
  `pt-BR` and `de` and in the zones of New York, São Paulo and Berlin.
- `tools/scaling.js`: times some 500 uses of built-ins with 1,000 to 16,000 items and marks what takes the square of its size.
- `kova run --release cmd/run -- [--locale=pt-BR] [--zone=…] file.js…` runs scripts, with `print` and `clock`.

test262, 28 December 2026: **52,397 passed, 507 failed, 854 skipped**. Of the failures 351 are Chromium's too: properties of
Unicode 17 where it has 16, and the newest changes of the specification. Skipped are proposals that Chromium 145 doesn't have and
tests with several realms or agents.

Of 76 small loops over built-ins, against `node --jitless`: 1.5 times its time in the middle, within twice for 56. Slowest are `bind`
(6), `replace` with a RegExp (5) and `matchAll` (4), where V8 also keeps the last results; making a formatter of `Intl` takes a tenth. Natives with a
short way past a lookup (`is_untouched` in `helpers.kova`) ask first whether the page changed what they pass by.

## What is missing

- Locale data is that of `text`: `en`, `es`, `pt` and `de` with their regions. Any other locale is formatted as `en-US`
  (`supportedLocalesOf` says so). 78 of the 156 failures that are ours alone come from this.
- `Intl.DateTimeFormat` writes the Gregorian calendar only. A `calendar` that isn't `gregory` is taken for it, and Temporal's objects
  of other calendars, `PlainYearMonth` and `PlainMonthDay` of `iso8601` among them, throw "Mismatched
  calendars.". 66 failures.
- `Atomics.wait` always throws, as on the main thread of a page; `Atomics.waitAsync` has no time limit.
- A `SyntaxError` of `new Function` names the token it met, not the argument that ended early.
