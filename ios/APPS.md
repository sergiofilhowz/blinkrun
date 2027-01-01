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
- **Needs**: the modules of Apple's that it imports and we don't have, with the number of files.

Measured on 1 January 2027 with 41eddac, on Linux without a network.

| App | Commit | Licence | Lines of Swift | iOS | Check | First screen | Tests | Needs |
|---|---|---|--:|---|--:|---|---|---|
| [food-truck](https://github.com/apple/sample-food-truck) | 3954a76 | MIT | 8,579 | 16.4 | 157 | no | has none | StoreKit 11, WidgetKit 5, CoreLocation 4, WeatherKit 4, Charts 4, AuthenticationServices 3, AppIntents 2, ActivityKit 2, MapKit 1 |
| [backyard-birds](https://github.com/apple/sample-backyard-birds) | 1843d56 | MIT | 7,091 | 17.2 | 211 | no (86) | has none | SwiftData 58, StoreKit 9, WidgetKit 5, AppIntents 2 |
| [countries](https://github.com/nalexn/clean-architecture-swiftui) | 9eca97b | MIT | 4,659 | 18.0 | 164 * | no | can't be built | SwiftData 15 |
| [image-search](https://github.com/denissimon/iOS-MVVM-Clean-Architecture) | ca61560 | MIT | 8,041 | 15.0 | 79 | no (86) | 18 of 112 | SQLite3 1, ObjectiveC 1; 4 storyboards and xibs. Waits for its scene's delegate, and then for SQLite3 |
| [feeds4u](https://github.com/EvgenyKarkan/Feeds4U) | 847193e | MIT | 25,469 | 17.0 | 1,293 | no | can't be built | CoreData 24, SQLite3 1, FoundationModels 1; 4 storyboards and xibs; the macros of swift-mocking in its tests 28; packages in Objective-C |
| [epoxy](https://github.com/airbnb/epoxy-ios) | aaf4016 | Apache-2.0 | 28,701 | 14.1 | 110 | no | has none | ObjectiveC 2, GameplayKit 2, AppKit 1; 1 xib |
| [charts](https://github.com/jordibruin/Swift-Charts-Examples) | 5134bcf | MIT | 7,377 | not said | 302 | no | can't be built | Charts 30, with the `AXChart…` of Accessibility |
| [metropolist](https://github.com/alexislours/metropolist) | 6e73a4a | MIT | 29,067 | 26.0 | 753 | no | can't be built | WidgetKit 17, MapKit 16, SwiftData 16, CoreLocation 9, CloudKit 2, Charts 1, CoreData 1 |
| [pocketdex](https://github.com/brillcp/PocketDex) | a2ab35d | MIT | 16,477 | 26.0 | 423 | no | can't be built | SwiftData 51, MultipeerConnectivity 1 |
| [petnote](https://github.com/XunMengWinter/PetNote-oss) | ed28632 | MIT | 6,736 | 17.0 | 273 | no | has none | MapKit 5, WidgetKit 3 |
| [unwrap](https://github.com/twostraws/Unwrap) | dc43a07 | MIT, but not what it teaches | 39,731 | 27.0 | 111 | no | can't be built | AVKit 1, StoreKit 1 |
| [project39](https://github.com/twostraws/HackingWithSwift) | e33c441 | Unlicense | 248 | 12.0 | 0 | no (86) | 4 of 4 | nothing; 2 storyboards, and it begins in one |
| [onboard](https://github.com/ollitapa/OnBoard) | 7ee36dd | MIT | 9,845 | 26.6 | 367 | no | can't be built | SwiftData 13, CoreLocation 11, CoreLocationUI 1 |
| [strength-training](https://github.com/danielkuhlwein/strength-training) | bc1cee5 | MIT | 11,661 | 26.2 | 296 | no (86) | 0 of 78 | SwiftData 27, Charts 7, CloudKit 2, CoreData 1, CoreHaptics 1 |

\* Measured on another machine, with an earlier build: where the table was made, two packages of countries weren't found.

The lines are those of the whole repository, tests and packages in it included; of HackingWithSwift only project 39.

**None of the 14 shows its first screen yet.**

## What is missing, by the number of apps that need it

| Apps | What |
|--:|---|
| 6 | SwiftData: backyard-birds, countries, metropolist, pocketdex, onboard, strength-training |
| 5 | StoreKit, WidgetKit, AppIntents or ActivityKit: food-truck, backyard-birds, metropolist, petnote, unwrap |
| 4 | Charts: food-truck, charts, metropolist, strength-training |
| 4 | `NavigationSplitView` |
| 3 | CoreLocation: food-truck, metropolist, onboard |
| 3 | MapKit: food-truck, metropolist, petnote |
| 3 | CoreData: feeds4u, and a file each of metropolist and strength-training |
| 3 | storyboards and xibs: image-search and feeds4u (4 each), project39 (2). epoxy has one xib |
| 2 | `import SQLite3`: image-search, feeds4u |
| 2 | `import ObjectiveC` with associated objects: image-search, epoxy |
| 2 | CloudKit: metropolist, strength-training |

Of the compiler and of SwiftUI, UIKit and Foundation as they are:

| Apps | What |
|--:|---|
| 13 | "not enough is said to know the type", often only because a type is missing |
| 11 | "no `init` takes these arguments": lists with a selection, `URLResponse()`, sections with a `header:` |
| 3 | paddings by edge that are read as a `CGFloat`'s `horizontal` and `vertical` |
| 2 | `ObservableObject` in a file that imports only Foundation or SwiftUI |
| 2 | `UIApplicationShortcutItem`, `UIDeviceOrientation.isLandscape`, `Scanner.scanHexInt64`, `symbolEffect`, `#_sourceLocation`, 2 each |
| 1 | the macros of other people's packages aren't expanded |
