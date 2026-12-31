# blinkrun ios

An iPhone app's own Swift code, built and run on Linux with nothing of Apple's: no Xcode, no SDK, no simulator runtime and no Mac.

The open Swift compiler builds the app's sources against modules that have Apple's names (`UIKit`, `SwiftUI`, `WebKit`, `AVFoundation`, 33 in all) and are Blinkrun's own.
The program that comes out is a Linux one: there is no iOS in it to start, and nothing to emulate.

**This is stage 1 of 3.** An app compiles whole, and its tests run as far as they ask for nothing that isn't written yet.

| Stage | What | State |
| --- | --- | --- |
| 1 | Every name an app uses, declared; what needs no screen, working | here |
| 2 | Screens that work: state, places, touches, keys | not begun |
| 3 | Screens drawn, with the program's own `gfx`, `text` and `paint` | not begun |

## The rule: never in silence

What isn't written yet says so and ends the process, with exit code 86. It never gives a made up answer:

```
blinkrun: not ready yet: a finger on the screen (AppTests/CartTests.swift:41)
```

`test.py` counts those apart from what fails, by what they asked for: that is the list of what to write next.

## Use

```
docker build -t blinkrun-ios ios                              # swift:6.4.2 and Python
docker run --rm -it -v $PWD:/blinkrun -u $(id -u) -e HOME=/tmp -w /blinkrun blinkrun-ios bash

ios/tools/build.py plan.json                                  # the three builds; what plan.json has: build.py --help
ios/tools/test.py build/run --jobs 8 --json results.json  # the app's own tests, XCTest and Swift Testing
```

Run both tools inside that container, or wherever there is a Swift 6.4 for Linux, and always by the same path: a build isn't good for another.

`example/` is a small app with six tests, five of which pass and one asks for a finger: `cd ios/example && ../tools/build.py plan.json && ../tools/test.py build/run`.

## What it takes

Measured with an app of 554 files and its 790 files of tests, SwiftUI for the most part, on eight cores in the container above:

| | |
| --- | --- |
| Built from nothing | 4 minutes for the app and its tests, 16 s for the modules, 2 minutes for the open packages |
| Built again after a change within a function of the modules | 10 s |
| All 10,619 tests, 20 processes at once | 80 to 130 s, 7 minutes of processor |
| Memory of one process | 440 MB at most, 40 MB for the example |
| Passed | 9,320 |
| Asked for what isn't ready | 1,007: 629 for a SwiftUI view on the screen, 130 for the height or width of a text, 58 for a drawing's pixels |
| Skipped by themselves | 265 |
| Failed, crashed or late | 27 |

Of those 27, eleven want the app itself open behind them, four ask Apple's allocator what it gave, eight come and go with how busy the computer is, and four miss a time, a file
or what the app's own code says. Eight files of tests were changed first, as they call the Objective-C runtime or Apple's private functions. No run on an iPhone stands beside these numbers yet.

## How it works

- **`tools/adapt.py`** writes a copy of the app's sources that the open compiler takes; the sources stay as they are. There is no Objective-C on Linux, so `@objc` and `#selector` become
  Swift, `@Observable` is written out, an override in an extension moves to its class, and each test is written down by name, as there is no runtime to ask. Its own text says each change it makes.
- **`modules/`** are the modules. The app's `import Foundation` becomes `import BlinkrunFoundation`, which is Linux's own Foundation and what it lacks.
- **`tools/build.py`** takes three builds: the open packages, the modules, and the app with its tests. Next to the modules, a package such as swift-nio would take their `Darwin` for Apple's.
- **`tools/test.py`** runs the tests fifteen to a process, several at once, each with a home of its own. When a test ends its process, the ones after it go on in a new one.

## What it doesn't do

- **Screens.** Views keep what they were given. A window that shows lays its views out, by frames and by constraints, once a turn as an iPhone does; a SwiftUI view in it
  says that it isn't ready, and so does whatever needs a picture or the width of a text.
- **The app itself, opened.** An iPhone opens the app and then runs the tests inside it. Here they run with the app's code and no app: a test that looks for its window finds none.
- **Apple's private functions and the Objective-C runtime** (`class_getInstanceMethod`, `IOHIDEventCreate…`). A test that uses them has to be changed or left out.
- **An app that comes compiled.** It wants the sources: an `.ipa` or `.app` has Apple's code in it.
- **Being the judge.** What passes here and fails on an iPhone is a bug here.
