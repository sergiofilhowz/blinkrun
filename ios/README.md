# blinkrun ios

An iPhone app's own Swift code, built and run on Linux with nothing of Apple's: no Xcode, no SDK, no simulator runtime and no Mac.

The open Swift compiler builds the app's sources against modules that have Apple's names (`UIKit`, `SwiftUI`, `WebKit`, `AVFoundation`, 34 in all) and are Blinkrun's own.
The program that comes out is a Linux one: there is no iOS in it to start, and nothing to emulate.

**This is stage 2 of 3.** An app compiles whole, opens, and its screens work: they keep their state, have their places, and take fingers and keys. Nothing is drawn yet.

| Stage | What | State |
| --- | --- | --- |
| 1 | Every name an app uses, declared; what needs no screen, working | done |
| 2 | Screens that work: state, places, touches, keys | here |
| 3 | Screens drawn, with the program's own `gfx`, `text` and `paint` | not begun |

## The rule: never in silence

What isn't written yet says so and ends the process, with exit code 86. It never gives a made up answer:

```
blinkrun: not ready yet: the pixels of a view (AppTests/CartTests.swift:41)
```

`test.py` counts those apart from what fails, by what they asked for: that is the list of what to write next.

## Use

```
docker build -t blinkrun-ios ios                              # the parts of swift:6.4.2 that build, and Python
docker run --rm -it -v $PWD:/blinkrun -u $(id -u) -e HOME=/tmp -w /blinkrun blinkrun-ios bash

ios/tools/build.py plan.json                                  # the three builds; what plan.json has: build.py --help
ios/tools/test.py build/run --jobs 8 --json results.json      # the app's own tests, XCTest and Swift Testing
```

The image takes 1.2 GB; what it is made from, Swift's own of 4.0 GB, may be deleted once it is made. It is only a way to have the compiler: `build.py` runs wherever there is a Swift 6.4 for Linux, always by the same path, as a build isn't good for another. `test.py` needs neither. `build/run` has Swift's
libraries beside the program, and any Linux as new as Ubuntu 24.04 that has Python and libcurl runs it.

`example/` is a small app with 67 tests. 66 pass, and one asks for pixels: `cd ios/example && ../tools/build.py plan.json && ../tools/test.py build/run`.

## Beside Apple's simulator

An app of 554 Swift files and its 10,619 tests, on December 31, 2026:

| | Blinkrun | Apple's simulator |
| --- | --- | --- |
| All the tests | **248 s** | 1,440 s |
| Processor time | **1,804 s** | 6,034 s |
| Memory, half of the time / at most | **0.8 GB / 1.8 GB** | 48.4 GB / 52.6 GB |
| Processes at once | 20 | 1,101 at most |
| Before the first test | nothing to start | 17 s for a device never used, 2 s for one that has been |
| A build from nothing, 8 jobs | 252 s | **160 s** |
| The app and its tests again, the open packages kept | 74 s | not measured |
| On disk, to build | **1.2 GB**, the compiler's container | 12.3 GB: Xcode 4.0, iOS 8.3 |
| On disk, a build, debug | 3.3 GB | 3.3 GB |
| On disk, to run what is built | **85 MB**, Swift's libraries | the same 12.3 GB |
| Pass | 9,843 | **10,387** |
| Fail / too long | 54 / 8 | 15 / 0 |
| Not ready yet | 499 | – |
| Skipped by the tests themselves | 215 | 216 |

Of the 10,387 that pass on Apple's, 9,837 pass here, 94.7%. Of the rest, 492 asked for something that isn't written yet, nearly all pixels, web pages, JavaScript, sound or video; 53 failed, 3 took longer than
60 s and 2 were skipped. Three pass here and fail there.

Memory goes with how many processes there are, and time against it:

| At once | All the tests | Memory, half of the time / at most | Pass |
| --- | --- | --- | --- |
| 20 processes | 248 s | 0.8 GB / 1.8 GB | 9,843 |
| 8 processes | 505 s | 0.4 GB / 1.2 GB | 9,843 |

A process has about 40 MB half of the time. What is at most is nearly one test alone: the app compares two long texts in it, and takes 0.9 GB of the 1.3 GB there are by itself.

What to know of these numbers:

- **The machines aren't the same.** Blinkrun: Linux, a Ryzen 7 9800X3D, in a container with 8 threads and 20 GB, and with other work going on beside it: the processor time was 1,471 s hours before, with less of it. Apple's: a Mac mini M5 Pro, 18 cores and 64 GB, four simulators at once.
- The tests that aren't ready end at the first thing they ask for, so 5% of the work isn't done here. Those that pass on both take about as long one by one, 3,248 s here and 2,799 s there added up: many wait
  for a clock. What is saved is all that runs around them.
- Memory here is each process's share of what they have in common, added up (PSS); on the Mac, what the system charges each process with. Both were asked every 2 s.
- Each may take 60 s. A few of the test files were changed to build here: most use Apple's private functions for keys and fingers, or the Objective-C runtime. The Mac was set to Brazil and this side to the United States.
- One simulator alone had done 2,856 of the tests after 1,854 s, with 11.6 GB, when it was stopped.


## How it works

- **`tools/adapt.py`** writes a copy of the app's sources that the open compiler takes; the sources stay as they are. There is no Objective-C on Linux, so `@objc` and `#selector` become
  Swift, `@Observable` is written out, an override in an extension moves to its class, and each test is written down by name, as there is no runtime to ask. Its own text says each change it makes.
- **`modules/`** are the modules. The app's `import Foundation` becomes `import BlinkrunFoundation`, which is Linux's own Foundation and what it lacks.
- **`modules/SwiftUI`** has a node for each view, which lives as long as the view's place in the tree does and keeps its state, and a box for each thing that has a place. A body is
  asked for again when something it read has changed. A frame asks what changed, puts the boxes in their places, tells those that want to know where they are, and goes round again while that changes something.
- **`tools/build.py`** takes three builds: the open packages, the modules, and the app with its tests. Next to the modules, a package such as swift-nio would take their `Darwin` for Apple's.
- **`tools/test.py`** opens the app and runs its tests inside it, as an iPhone does, thirty to a process, or five of the slow ones, several processes at once, each with a home of its own. When a
  test ends its process, the ones after it go on in a new one. It keeps what each took in `times.json`, beside the program, and begins with the longest.

## What it doesn't do

- **Pixels.** `ImageRenderer`, `UIGraphicsImageRenderer`, a layer's `render(in:)` and a picture's `pngData` say that they aren't ready. What is drawn in a `CGContext` or a `Canvas` is noted and can be counted, not seen.
- **Pages and scripts.** `WKWebView` takes what it is given and runs none of it, and with the build of `tools/` neither does `JSContext`; the command of [DESIGN.md](DESIGN.md#scripts) runs scripts. Neither does a video, a sound file or a WebRTC call play.
- **The system's font.** An iPhone's own font isn't free to use: its text has Inter's widths and the iPhone's heights, so a line may be a few points longer or shorter than there. A font that
  the app brings is measured from its file, axes, kerning and features too, and is as wide as Core Text says to a thousandth of a point; ligatures are the exception.
- **Symbols** are as large as their font says, not as each one's own drawing is.
- **`FocusedValue`** is always nil, a menu bar's commands do nothing, and a `DatePicker` with the look of a calendar isn't ready.
- **Apple's private functions and the Objective-C runtime** (`class_getInstanceMethod`, `IOHIDEventCreate…`). A test that uses them has to be changed or left out.
- **An app that comes compiled.** It wants the sources: an `.ipa` or `.app` has Apple's code in it.
- **Being the judge.** What passes here and fails on an iPhone is a bug here.
