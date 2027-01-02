# Other people's apps

What blinkrun makes of apps that weren't written for it. They are open source, each at one commit, and nothing of them is in this
repository: `ios/tools/apps.sh` fetches them into `~/.cache/blinkrun/ios/apps` and prints the numbers again.

    ios/tools/apps.sh                       # all of them
    DO=check ios/tools/apps.sh epoxy        # one, and only what the compiler says

- **Check**: how many problems `ios check` finds in the app. Of its packages it says what they lack as a whole, not what is wrong in a
  function: that is said when it runs. Many follow from one: a type that is missing takes along
  every line that uses it.
- **First screen**: whether `ios shot` shows something two seconds after the app opened. *no*: it can't be built; *no (86)*: it opens and says
  what isn't ready; *empty*: it ended well and nothing is drawn. *yes* says that there is something, not that it looks as on an iPhone.
- **Tests**: how many of its own unit tests pass, of all. Without a network, as everything here.
- **Lacks**: what is in the way, or what the numbers don't say.

Measured on 1 January 2027 on Linux without a network: the apps with d6929e60, food-truck, countries and the classic projects with
87aa32ba.

| App | Commit | Licence | Lines of Swift | iOS | Check | First screen | Tests | Lacks |
|---|---|---|--:|---|--:|---|---|---|
| [food-truck](https://github.com/apple/sample-food-truck) | 3954a76 | MIT | 8,579 | 16.4 | 2 | yes | has none | `toolbarRole`. Its weather is an error, as WeatherKit gives one to an app that Apple doesn't know |
| [backyard-birds](https://github.com/apple/sample-backyard-birds) | 1843d56 | MIT | 7,091 | 17.2 | 6 | no (86) | has none | `searchSuggestions` and `searchCompletion`; it stops at the first |
| [countries](https://github.com/nalexn/clean-architecture-swiftui) | 9eca97b | MIT | 4,659 | 18.0 | 17 | no (2) | can't be built | nothing itself. Its tests need ViewInspector, which extends 17 types of SwiftUI's that we don't have by name |
| [image-search](https://github.com/denissimon/iOS-MVVM-Clean-Architecture) | ca61560 | MIT | 8,041 | 15.0 | 0 | yes | 70 of 112 | nothing. The 42 ask a server on the internet |
| [feeds4u](https://github.com/EvgenyKarkan/Feeds4U) | 847193e | MIT | 25,469 | 17.0 | 105 | no (2) | can't be built | `NSDataDetector`, `detectedPatterns`. Its tests need the macros of swift-mocking, and OHHTTPStubs, which is in Objective-C |
| [epoxy](https://github.com/airbnb/epoxy-ios) | aaf4016 | Apache-2.0 | 28,701 | 14.1 | 0 | yes | has none | nothing |
| [charts](https://github.com/jordibruin/Swift-Charts-Examples) | 5134bcf | MIT | 7,377 | not said | 0 | yes | not counted | nothing. It has one test, which passes and proves little: it makes a picture of each chart and compares it with none |
| [metropolist](https://github.com/alexislours/metropolist) | 6e73a4a | MIT | 29,067 | 26.0 | 1 | yes | 239 of 239 | `ShaderLibrary`: Metal's language. Its first screen says that its data is missing, which its repository leaves out |
| [pocketdex](https://github.com/brillcp/PocketDex) | a2ab35d | MIT | 16,477 | 26.0 | 0 | no (86) | 0 of 136 | `tabViewSearchActivation`; it stops there, and so do its tests |
| [petnote](https://github.com/XunMengWinter/PetNote-oss) | ed28632 | MIT | 6,736 | 17.0 | 0 | yes | has none | nothing |
| [unwrap](https://github.com/twostraws/Unwrap) | dc43a07 | MIT, but not what it teaches | 39,731 | 27.0 | 1 | yes | 778 of 778 | `toolbarMinimizationBehavior` |
| [project39](https://github.com/twostraws/HackingWithSwift) | e33c441 | Unlicense | 248 | 12.0 | 0 | yes | 4 of 4 | nothing |
| [onboard](https://github.com/ollitapa/OnBoard) | 7ee36dd | MIT | 9,845 | 26.6 | 0 | no (86) | 0 of 174 | `tabViewSearchActivation`; it stops there, and so do its tests |
| [strength-training](https://github.com/danielkuhlwein/strength-training) | bc1cee5 | MIT | 11,661 | 26.2 | 0 | yes | 78 of 78 | nothing |
| hws-01 to hws-20: [HackingWithSwift](https://github.com/twostraws/HackingWithSwift) | e33c441 | Unlicense | 5,318 | 15.0 to 17.4 | 0, and 1 in hws-04 | yes, all 20 | have none | `import CoreML` in hws-04, which shows its screen and can't work anything out |
| classic-01 to classic-38, 38 projects: [HackingWithSwift](https://github.com/twostraws/HackingWithSwift) | e33c441 | Unlicense | 13,350 | 12.0 to 12.2 | 0 | yes, 37 of 38 | have none | nothing. classic-18 is *empty*, as it only prints. Those for an iPad alone are shown on an iPhone here, and cut at the side |
| simple-news, simple-scores, simple-todo: [simple-swiftui](https://github.com/twostraws/simple-swiftui) | e24d044 | MIT | 1,392 | 15.0 to 15.5 | 0 | yes, all 3 | 4 of 4 | nothing |

The lines are those of the whole repository, tests and packages in it included; those of hws and of the classic projects are of their
folder. unwrap's licence is not for what it teaches.

**69 of the 75 show their first screen.** The other six: three stop at a modifier of bars or searches that isn't written yet
(backyard-birds, pocketdex, onboard), two can't be built with their tests' packages (countries, feeds4u), and classic-18 draws nothing.
**1,173 tests pass**, 42 fail for want of a network, and 310 can't begin: those of pocketdex and onboard.

None of these screens was compared with Apple's. That an app opens and shows something sensible was looked at by eye, in small pictures.

## What is missing, by the number of apps that need it

| Apps | What |
|--:|---|
| 2 | `tabViewSearchActivation`: pocketdex, onboard |
| 1 | `searchSuggestions`, `searchCompletion`: backyard-birds |
| 1 | `toolbarRole`: food-truck |
| 1 | `toolbarMinimizationBehavior`: unwrap |
| 1 | the macros that packages bring: feeds4u |
| 1 | `NSDataDetector` and `UIPasteboard.detectedPatterns`: feeds4u |
| 1 | the types that ViewInspector extends, `_TrimmedShape`, `RotatedShape` and 15 more: countries |
| 1 | `ShaderLibrary`: metropolist |
| 1 | CoreML: hws-04 |
