# text

Everything about text that needs no browser: UTF-16, Unicode, regular expressions, numbers, big integers, dates and Intl.
The judge is Chromium 145 (ICU 77.1, Unicode 16, CLDR 47). Nothing here does I/O: the time zones are in the program too.

Text is WTF-8 in a `String`; functions for JavaScript take and give UTF-16 units (`[]u16`), and most that layout needs have a
twin ending in `_text`. Encodings other than UTF-8 and UTF-16 are in the package `charset`.

| module | what it is for |
|---|---|
| `utf16` | WTF-8, UTF-16 and latin1 into each other, offsets from one to the other |
| `unicode` | properties, case, normal forms |
| `segment` | graphemes, words, sentences, places where a line may end |
| `bidi` | levels and runs of right-to-left text |
| `regexp` | the regular expressions of ES2025, with V8's errors |
| `number` | `Number` to text and back |
| `bigint` | `BigInt` |
| `real` | `sin`, `exp`, `log`, `pow` and the rest of `math.h`, the same on every machine |
| `date` | calendar arithmetic, `Date`'s texts and parser, time zones |
| `collation` | the order of texts, CLDR's root and the tailorings of `es` and `de` |
| `intl` | the `Intl` classes |

## One example of each

```kova
utf16::from_text("a\u{1F600}b")                          // 4 units
utf16::byte_offset("a\u{1F600}b", 3)                     // 5; for many offsets of one text, `utf16::OffsetMap.of(text)`

unicode::upper_text("straße", unicode::CaseRules.of("de"))   // STRASSE
unicode::normalize_text("e\u{301}", unicode::Form.Nfc)       // é

segment::grapheme_end_text("e\u{301}x", 0)               // 3
segment::words_text("Hello, you")                        // ends 5 6 7 10; `word_like` is true, false, false, true
segment::line_breaks(units, segment::LineRules{ .. })    // as Blink breaks; `standard_line_breaks` is UAX #14

bidi::runs_of_text("a \u{5D0}\u{5D1}", bidi::Base.Auto)  // 0-2 level 0, 2-6 level 1; `visual_order` orders a line's runs

let program = regexp::Program.compile(utf16::from_text("(\\d+)-(\\d+)"), regexp::Flags{ .. })
var captures = List<i32>.new()                           // start and end of each group, -1 for one that took no part
program.exec(subject, 0, mut captures)                   // `exec_latin1` for latin1; `search_text` also says TooDeep

number::to_text(1e21)                                    // 1e+21
number::from_text(utf16::from_text(" 0x1F "))            // 31
bigint::BigInt.of(3).power(bigint::BigInt.of(50))        // null when the result is too large for V8

let zone = date::Zone.named("America/Sao_Paulo")
date::parse(utf16::from_text("2026-12-28T10:00"), zone)  // 1798462800000
date::to_text(0, zone)                                   // Wed Dec 31 1969 21:00:00 GMT-0300 (Brasilia Standard Time)

collation::Order{ is_numeric: true, .. }.compare("item 10", "item 9")   // 1

var options = intl::Options.new()
options->set("style", "currency")
options->set("currency", "BRL")
let money = try intl::NumberFormat.new(["pt-BR"], options)
money.format_number(1234.5)                              // R$ 1.234,50
money.formatted(intl::Decimal.from_f64(-2)).parts        // each with its kind, its source and where it ends
```

The Intl classes are all alike: `X.new(requested, options)`, then `formatted`, `compare`, `select`, `of` or `segments`, and
`resolved()` for `resolvedOptions`. The caller reads the options from the JavaScript object: `intl::option_rules("NumberFormat")`
lists them in V8's order with their types. All values are set as text; `useGrouping` is `always` for `true` and `false` for anything
falsy. An `IntlError` carries V8's message and says whether it is a TypeError or a RangeError. `requested` must be canonical
(`intl::canonical_locale`). A formatter is slow to make (some 60 µs for dates) and quick to use: keep it. For `formatRange` of dates
keep `f.ranges()` as well.

## What was compared

`tools/against/check.sh <chromium|node> <generator> [seed] [zone]` makes random cases, has the engine answer them and counts. With
seed 101 (locales with 103, after its last change), agreeing / differing:

| generator | cases |
|---|---|
| `regexp` | 24,640 / 2 (V8 matches inside a surrogate pair) |
| `unicode` | 60,579 / 0 (all properties and all characters' case, random texts) |
| `segments` | 215,571 / 0 (words without Han and kana, see below) |
| `lines`, Blink's layer | 17,979 / 21 (Blink forgets what came before a line's start) |
| `number`, `bigint` (Node 24) | 40,000 / 0, 85,000 / 0 |
| `date` in São Paulo | 42,284 / 0 |
| `date` in all 418 zones | 42,024 / 713 (all in the tz database, see below) |
| `locale` | 24,972 / 28 (tags where ICU leaves the standard: twice the same key, `ZZ`) |
| `likely`, subtags of every script and region | 34,522 / 0 |
| `locale_info`, `Segmenter`, `supportedValuesOf` | 12,491 / 6 (regions `001` and `ZZ`, order of two errors) |
| `number_format`, ranges and plurals, 165 locales | 28,461 / 0 |
| `names`: ListFormat, RelativeTimeFormat, DisplayNames | 31,000 / 0 |
| `collation` | 36,000 / 0 |
| `date_format`, `zone_name` | 20,000 / 0, 25,080 / 0 |
| `date_range` | 19,957 / 1 |

Unicode's and CLDR's own tests (`cmd/ucd_tests <directory>`, `… collation`):

| suite | passed | failed |
|---|---|---|
| NormalizationTest | 19,965 | 0 |
| GraphemeBreakTest, forwards and backwards | 1,093 each | 0 |
| WordBreakTest | 1,811 | 15: a colon between letters cuts, as in ICU |
| SentenceBreakTest | 512 | 0 |
| LineBreakTest | 16,540 | 132: small kana may start a line, as in Chromium |
| BidiTest, BidiCharacterTest | 770,241 and 91,707 | 0 |
| CollationTest (non-ignorable) | 204,537 | 12: contractions of three characters around U+0334 |

Regular expressions took 0.21 times what QuickJS' libregexp takes, the geometric mean of 22 patterns (`cmd/bench`). Two were slower:
back references 1.34 times, lookahead 1.25 times.

## Tables

They are written by scripts from public data in `.suites` and are not edited by hand:

    python3 -I tools/unicode_tables.py ../../.suites/ucd16 src/unicode
    python3 -I tools/cldr_tables.py ../../.suites/cldr47 src
    python3 -I tools/zone_table.py <IANA's tzdata2026f.tar.gz, unpacked> data/zones.bin
    python3 tools/real_table.py > src/real/tables.kova
    kova run --release cmd/trees -- <ICU's dictionaries> <TeX's patterns> cmd/trees/measured.txt data/trees.bin
    python3 tools/locale_table.py <icu4c-78.3-data.zip, unpacked>/data <CLDR's common/supplemental/likelySubtags.xml> data/locales.bin
    python3 tools/measure.py <the same two> <what an iPhone answered: files>  # what Apple's says otherwise, into tools/measured.txt
    python3 tools/names_table.py <ICU's .../data> data/names.bin
    python3 tools/order_table.py <ICU's .../data> data/orders.bin

`data/zones.bin` has every zone and link of the tz database 2026f, which is in the public domain, with all changes and the rule that goes on: 55 KB, where
the machine's files are 3 MB. A zone is found by halves and only that one is unpacked. `tools/against/zones.sh` compares every change of each with what
`zdump` says of the machine's.

`src/real/tables.kova` is worked out by `tools/exact.py`, in whole numbers of 420 bits: 8 KB. `tools/against/real.py` compares each function with the same:
of 48,000 numbers each all answers were the nearest `f64`, but for those that are rounded on the way as Apple's are (`tan`, `acos`, `asinh`, `atanh`,
`hypot`: one or two off in some of a hundred). Apple's own were compared with 250,000 answers of an iPhone's: `exp`, `log`, `pow`, `sinh` and the like are
the same but for 1 in 1,000, `sin`, `cos` and `atan` for 3 in 100, `hypot` and `atanh` always; `sinpi`, `erf`, the gamma functions and Bessel's for 2 to 5 in 10, by their last digit.

`data/trees.bin` has the 179,033 words of ICU's dictionaries of Thai, Lao, Khmer and Burmese, and the patterns by which TeX cuts
words of 18 languages, as they were when Apple took them: 448 KB, where plain tables took 2 MB (`src/trees`). Of 20,100 usual words that an iPhone was asked
for, 209 were cut otherwise and are in `cmd/trees/measured.txt` (735 before these patterns were taken). A language's tree is unpacked when a text asks for it the first
time, in less than 1 ms for Italian, some 20 for English and German, 50 for Thai and 210 for Khmer, which then takes 586 KB of memory.

Each language's patterns can be taken out by themselves, without a source and without a change of code; its words then aren't cut any more:

    kova run --release cmd/trees -- drop sv data/trees.bin

`data/locales.bin` has what CLDR 48 says in its 246 languages and 909 places, for the Foundation of `ios/lib`: 1,643 KB, where Zstandard with a language near to it as the
dictionary took 2,688. Names of languages are 325 KB of it, those of time zones 276, money 307, countries 217, units 157, numbers and dates 151. `src/languages` walks a part as it
is written and asks at each step what is likely by what English and a language near to it say there, which it reads first: byte for byte what it was packed from, in 0.5 to 2 ms for
what an app asks for as it starts and 4 to 20 ms for all names of countries, languages, money, units and zones, once for a process. English, and what isn't of a language, are
frames of Zstandard and there in 0.1 ms. The tool's `patch` and `tools/measured.txt` have what Apple's says otherwise, as it was measured.

`data/names.bin` has the names that Unicode gives to 148,668 characters, 116 KB, and is unpacked when a name is first asked for.

`data/orders.bin` has how 115 orders of 100 languages differ from Unicode's own, as CLDR's rules in ICU say, 126 KB, of which Chinese by pinyin is 43, Korean 41, Chinese by
strokes 19 and Japanese 12. An order is laid out when a text is first compared in its language, in less than 1 ms, for Chinese and Korean in 4 to 6. Of 332,358 pairs of texts made of each
language's own letters and others, 5 come out otherwise than with ICU 78.3, all with letters that are there only for the sake of older character sets. Left out are `zhuyin` (43 KB
more), `unihan` and the orders of old Chinese character sets.

## What is missing

- **Words in Chinese and Japanese**: ICU cuts them with a dictionary, which is not here.
- **Locales**: data for `en`, `es`, `pt` and `de` with all their regions. Any other becomes `en-US`, and
  `supportedLocalesOf` leaves it out.
- **Calendars**: Gregorian only. Another one is accepted as an option and resolves to `gregory`.
- **Intl.DurationFormat** and Temporal values as arguments.
- **Time zones** are of a newer tz database than Chromium's and differ in what changed since (Vancouver, Casablanca…).
- `upper` of a whole text knows Turkish, Azeri and Lithuanian, not the Greek and Armenian rules.
- `line-break: strict` and `loose`.
- The collations `emoji`, `eor` and `search` order as the standard one.
