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
ios/tools/build.py plan.json                                  # the three builds; what plan.json has: build.py --help
ios/tools/test.py build/run --jobs 8 --json results.json  # the app's own tests, XCTest and Swift Testing
```

Run both tools inside that container, or wherever there is a Swift 6.4 for Linux.

## How it works

- **`tools/adapt.py`** writes a copy of the app's sources that the open compiler takes; the sources stay as they are. There is no Objective-C on Linux, so `@objc` and `#selector` become
  Swift, `@Observable` is written out, an override in an extension moves to its class, and each test is written down by name, as there is no runtime to ask. Its own text says each change it makes.
- **`modules/`** are the modules. The app's `import Foundation` becomes `import BlinkrunFoundation`, which is Linux's own Foundation and what it lacks.
- **`tools/build.py`** takes three builds: the open packages, the modules, and the app with its tests. Next to the modules, a package such as swift-nio would take their `Darwin` for Apple's.
- **`tools/test.py`** runs the tests fifteen to a process, several at once, each with a home of its own. When a test ends its process, the ones after it go on in a new one.

## What it doesn't do

- **Screens.** Views keep what they were given. A window that shows lays its views out, by frames and by constraints, once a turn as an iPhone does; a SwiftUI view in it
  says that it isn't ready, and so does whatever needs a picture or the width of a text.
- **Apple's private functions and the Objective-C runtime** (`class_getInstanceMethod`, `IOHIDEventCreate…`). A test that uses them has to be changed or left out.
- **An app that comes compiled.** It wants the sources: an `.ipa` or `.app` has Apple's code in it.
- **Being the judge.** What passes here and fails on an iPhone is a bug here.
