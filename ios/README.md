# blinkrun ios

An iPhone app's own Swift, compiled, opened, shown and tested on Linux by the one program that `blinkrun` is. There is nothing of Apple's in it or around it: no Xcode, no SDK, no simulator runtime, no Mac. And
nothing of others: no Docker, no `swiftc`, no Clang, no linker, no Python, no library beside the system's `libc` and `libm`.

```
blinkrun ios run                         opens the app of this folder and shows its screen on a page, with fingers and keys
blinkrun ios test                        its tests: XCTest, Swift Testing, and those that drive the app from outside (XCUITest)
blinkrun ios shot "tap Buy" "look dark"  does the steps, and takes a picture of the screen
blinkrun ios check                       every error in its sources, with their places
```

A project is a folder with an `.xcodeproj`, or one with only a `Package.swift`. `blinkrun ios --help` has the rest. Packages are fetched from their repositories the first time, without `git`.

In an empty root with the program, three files of the system's C library and nothing else, without a network, `ios test` of [example](example) passes all but the one test that needs a font with emoji. All of that is 59 MB.

## How it works

There is no build. The sources are read for what they declare, and a function is compiled, to machine code in memory, the first time that something calls it. The modules that the app imports (`UIKit`, `SwiftUI`, `Foundation`, `WebKit`,
`AVFoundation`…) have Apple's names and are our own, in Swift, in [modules](modules) and [lib](lib); so is the standard library. They are compiled like the app, when they are called. The app is a process of Linux, and a thread of it is all
that an iPhone's screen takes. What is to be seen goes as a list to Kova, which paints it. [DESIGN.md](DESIGN.md) says how each part is made, and why.

### What an app keeps

Core Data and SwiftData have a store of our own, in the file that the app names: one that Apple's Core Data made isn't read, and says so, and a store of ours that is opened with SQLite says so too. `import SQLite3` and
`#include <sqlite3.h>` are [SQLite](lib/C/SQLITE.md) itself, whose source is compiled like the app's, function by function, when something calls it; databases that an app brings or makes that way are SQLite's as everywhere. What of SwiftData is
still a guess at Apple's is in [modules/SwiftData/GUESSES.md](modules/SwiftData/GUESSES.md).

## The rule: never in silence

What isn't written yet says so and ends the process, with exit code 86. It never gives a made up answer:

```
not ready: the gesture RotateGesture3D
    in body  App/Cart.swift:41:9
```

`blinkrun ios test` counts those apart from what fails, by what they asked for.

## Tests

`blinkrun ios test` runs XCTest, Swift Testing and XCUITest, and says for a test that failed what it printed, and for one that drives the app also its steps (`What it did:`). `--printed` says that of all. In the folder of `--output` are
`results.json`, `junit.xml` and what tests attached; a test of the interface that fails leaves the screen there, and all that was on it.

- `--timeout` is the limit of one test, also of one whose thread never comes back. Without it a test has 60 s, and one that drives an app 600.
- A test waits no longer than it has to: `waitForExistence` ends as soon as the element is there, where Xcode's looks for it once a second.
- With `--offline`, what is only waited for is passed over: while nothing of a test and its app works, and nothing is under way between them, their clocks go on to the next time that one of them waits for. Durations and the order of what happens
  are as ever, and so are the times of files that they write; the date gets ahead of this machine's. Web pages have the same clock. With `--keep-waits` all is waited for.
- What the phone asks, such as for the camera, is asked and answered as there: by an interruption monitor, by the test itself, or by the answer that is suggested. `resetAuthorizationStatus` forgets it.
- `performAccessibilityAudit` finds low contrast, places too small for a finger, things without words or with words for machines, traits that contradict each other, text that is cut and letters that keep their size. Words on the picture that are no
  elements are not looked for: an audit of all kinds says so once, and one that asks for nothing else is not ready.
- Swift Testing's tests run one after the other, where Apple's run side by side.

While the app is not in front, `com.apple.springboard` has the home screen of a new phone, and a tap on the app's icon opens it. A notification's banner is shown over the app; a tap on it tells the app, a push upwards sends it away.

Not ready are the menu of an icon and what deletes an app there, a picture of the home screen, what springboard says of a banner, apps other than the one that is tested, and Siri.

## How near it is

Numbers of Apple's simulator, an iPhone 17 with iOS 27.2, are what each part was made after: it was asked where things are, in which picture they move, what a finger makes of them, and what its XCTest says. What was measured, and what
still differs, is in [PIXELS.md](PIXELS.md). What can't be the same:

- **The system's font and symbols.** San Francisco and SF Symbols aren't ours to give. What stands in for them has the same widths and the same boxes, so that every line breaks where it does there; the letters themselves are Inter's, and those with serifs Source Serif's, Noto Serif's where they are slanted and, for Times, Liberation Serif's.
  Who has the font may name it with `--system-font`.
- **Emoji and scripts other than Latin, Greek and Cyrillic** are drawn with a font of the machine, and where there is none it is told once.
  Their letters take as much room as on an iPhone, whatever the font. The signs of Sinhala, Tibetan, Javanese and the scripts like them stay where they are typed. The lines of a German paragraph are chosen all at once, as there; nine in ten end where Apple's do. In headlines, which are cut only between the words that a long one is made of, those are known by their endings alone (`Zahlungs-informationen`, not `Daten-schutz`).

## How fast it is

The unit tests of a real app, of 535 Swift files and 3,826 tests, from nothing built to the last answer, once on each side on January 1, 2027:

| | blinkrun, on Linux | Apple's simulator |
|---|---|---|
| Before the first test | 7 s, to read all the sources | 59 s, to build |
| The tests | 39 s | 216 s, in 5 simulators at once |
| All of it | **46 s** | **275 s** |
| Pass, fail, are left out | 3,761, 6, 59 | 3,758, 8, 60 |

The machines aren't the same: a Ryzen 7 of 8 cores here, a Mac mini with an M5 Pro of 18 cores there. All processes together take at most 513 MB here; what the simulators take wasn't measured.

## What it doesn't do

- **Play** a video, a sound file or a WebRTC call.
- **Say that a program isn't safe with threads.** Isolation and `Sendable` aren't checked; `swiftc` refuses some programs that run here.
- **Be a processor of its own kind.** It is `arch(arm64)` for an app, as on today's Macs; the last bit of `sin` or `exp` may differ.
- **Apple's private functions and the Objective-C runtime** (`class_getInstanceMethod`, `IOHIDEventCreate…`). Code that uses them has to be changed or left out.
- **Read a store that Apple's Core Data made**, as an app brings along that is filled in advance. `loadPersistentStores` gives an error that says so; a database that is opened with SQLite is read.
- **Say an error of Foundation's in the app's language.** `localizedDescription` and its like, and what a `Progress` says of itself, are in English whatever the language is: the other languages' texts are Apple's, and nothing of Apple's is in here.
- **Find every day in a text.** `NSDataDetector` reads days and times in English, Portuguese, German, French, Spanish, Italian, Arabic, Japanese and Chinese, which of them by the region that the device is set to, as an iPhone does; in other languages it finds only dates written in numbers.
- **Run an app that comes compiled**, or a package that is a binary of Apple's. It wants the sources.
- **Be the judge.** What passes here and fails on an iPhone is a bug here.

## For who works on it

- `example/` is a small app whose tests are those of the modules: `blinkrun ios test ios/example`.
- `bound/` is another, for what an app says in its Info.plist that would hold for all of the first one's pages.
- `gallery/` has screens that are taken here and in Apple's simulator, and compared.
- `tools/` writes tables out of what Apple's simulator was asked, and `packages/ios/tools/embed.py` puts modules and library into the program. They are Python, and nobody else needs them.
