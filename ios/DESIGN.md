# blinkrun ios: the design

`blinkrun ios`, in the one program that there is, takes an iPhone app's sources, compiles them, opens the app, shows it, runs its tests. On the machine there is nothing else: no Docker, no Swift toolchain, no C compiler, no linker,
no Python, no library or program of others. `ldd blinkrun` has `libc`, `libm` and nothing more.

Each thing that an app is built with and on is our own:

| Elsewhere | Here |
| --- | --- |
| `swiftc`, `swift build`, Clang, `lld` | `packages/swift`: a compiler of Swift and C, in Kova, that makes machine code in memory |
| Swift's standard library, `libswiftCore`, `lib_Concurrency` | `ios/lib/Swift`: in Swift, over what the compiler knows by itself |
| Foundation, ICU | `ios/lib/Foundation`: in Swift, over `packages/text` and `packages/net` |
| CryptoKit, Security, swift-crypto's BoringSSL | `ios/lib/CryptoKit` over Kova's `std::crypto` and `packages/net` |
| Compression, zlib | `ios/lib/Compression` over `packages/swift/src/pack` (LZFSE, LZ4, xz) and `packages/net` (deflate, Brotli's reading); `import zlib` is zlib's own source, `ios/lib/C/src/zlib.c.z`, compiled only for who calls it |
| UIKit, SwiftUI, WebKit, AVFoundation… | `ios/modules` |
| XCTest, Swift Testing, XCUITest | `ios/modules` too, and the runner in `packages/ios` |
| QuartzCore's server, the simulator's window | `packages/ios/src/paint` over `packages/gfx`, and a page that shows it |
| `git`, `swift package resolve`, `xcodebuild` | `packages/git` and `packages/ios/src/project` |

What an app brings as *source* is compiled like the app: its Swift packages, its C targets (`cmark`, `quickjs`). What it brings as a binary of Apple's kind (`.xcframework`) can't run; a module of ours has the same names.

### Where packages come from

A project's packages are fetched the first time, each as the one state that is wanted: `packages/git` speaks version 2 of git's protocol over HTTPS and asks for a commit without its history (`deepen 1`). Every object is checked
against its name, which for the commit is the revision that the `Package.resolved` has. The files go to `~/.cache/blinkrun/ios/packages/<package>-<revision>`, read-only, and the folder gets its name once it is whole. The next run
finds them there and opens no connection.

What a `Package.resolved` doesn't say, or says of a version that no longer suits, is the newest version by the repository's tags, as SwiftPM picks it (`version.test.kova` has what it answered on a Mac). What was chosen is kept in the cache, in `resolved`,
and never written into the project. Only packages of which something is used are read: of an app with four packages, Xcode 27 takes eight and we seven, in the same versions.

Nothing that was fetched is run but its `Package.swift` and what makes its macros, both by our own compiler. Only public repositories are read, at their HTTPS address also where a project has the one for SSH. `BLINKRUN_IOS_PACKAGES` names a folder that has all of them, for who wants
no network or has private ones. Binary targets and registries end the run with `not ready`. Files that a repository keeps by Git LFS stay the short texts that stand for them.

### Macros that packages bring

What makes a macro is a program in Swift. Its target, and swift-syntax under it, are compiled from their sources as the app is, in memory, and only what is called: the first macro of a package is answered 0.3 s after the build began. The compiler
(`packages/swift/src/lang/plugins.kova`) gathers what is asked before anybody looks at what a file declares, `packages/ios/src/macros.kova` asks in the words that Apple's compiler has for it, and the answer is read as if it stood in the file. That
is done again until nothing that a macro wrote has another macro in it.

It is somebody else's code that runs while an app is only being built, so it has a process of its own, which is shut in once all of its own text was read: no file, no network, no other program, nothing of the environment, 1 GB and a minute. It
can read what it is asked and write its answer, and no more. What it wrote is kept in `~/.cache/blinkrun/ios/macros`, by all its sources, this program and the question; where it is asked from counts only for one whose sources ask for that.

Not ready, and said so: a macro at a declaration in a body. Not done and not said: for a macro in an expression `lexicalContext` is empty, and a macro is known by its name alone, whichever module it is of. `ios/tools/macros` has one of every role.

Five times each, the median, against `git clone --depth 1`, both from GitHub, on January 1, 2027:

| | On the wire | Time, ours / git | Memory, ours / git | On disk, ours / git |
| --- | --- | --- | --- | --- |
| swift-nio 2.104.0 | 1.6 MB | 1.8 s / 1.7 s | 5 MB / 18 MB | 9.3 MB / 11.0 MB |
| swift-collections 1.7.8 | 6.3 MB | 2.5 s / 1.9 s | 8 MB / 18 MB | 14.3 MB / 20.8 MB |
| firebase-ios-sdk 11.0.0 | 15.6 MB | 3.0 s / 3.3 s | 26 MB / 40 MB | 64.9 MB / 81.3 MB |

## The compiler

**It compiles what is called, when it is called.** There is no build. The files are read for their declarations, with the bodies of functions skipped; a body is parsed, checked and turned into machine code the
first time that something calls it. An app of 400,000 lines opens having compiled the few thousand functions it went through. `blinkrun ios check` checks every body, for who wants all the errors.

```
source ─ syntax ─→ tree ─ names ─→ declarations ─ check ─→ typed tree ─ lower ─→ IR ─ x64 ─→ code
                                        ↑ on demand ↑            ↑ once per set of type arguments ↑
```

- **`syntax`**: tokens, tree. Nodes are plain data in one list per file, named by their index. Bodies are left as a range until asked for.
- **`names`**: what each file, type and extension declares; `#if`; imports; lookup.
- **`check`**: types are hash-consed and named by a number. Expressions are solved as `swiftc` does it, with type variables, constraints, overloads as choices to try, and the same order of preference between solutions: any other way
  would pick another overload somewhere in 400,000 lines. What it tries is undone from a trail, nothing is copied. Result builders, property wrappers, key paths, `@Observable`, `#expect` and the like are known to it.
- **`lower`**: the typed tree of a body, once for each set of type arguments: **every generic is specialized**, so no value is ever handled without knowing its type, and no witness table is passed around. It is possible because the
  compiler is there at run time: a call that opens an `any P` asks for the instance of the type that is inside, and the place of the call remembers it.
- **`x64`**: IR over virtual registers, a linear scan, code.
- **`cc`**: C11 with GNU's additions to the same IR. Its headers and its library are ours.

### Values

| | |
| --- | --- |
| Struct, tuple | fields in order, at their natural alignment |
| Enum | the payload, then a tag; a value the payload can't have serves instead where there is one (`nil` of a class is 0) |
| Class | `[type, counts: strong u32, unowned and weak u32, fields…]`. When nothing strong is left it is deinitialized; its memory goes with the last weak one |
| `any P`, `Any` | 16 bytes: a word of payload, the value itself or a counted box, and its type. The same for every protocol, so a cast between them costs nothing |
| `any P` of classes | the object |
| `String` | 16 bytes: up to 15 of UTF-8 in place, or a buffer, with its count and what is known of it |
| `Array`, `Dictionary`, `Set` | one pointer to a counted buffer |
| Function | code and a counted context |

Counting isn't atomic, as a process has one thread of Swift.

### Calls

Whole numbers and pointers in `rdi rsi rdx rcx r8 r9`, then the stack; real ones in `xmm0…7`. A value of up to four leaves goes in pieces, a larger one by address. Results the same way, in `rax rdx rcx r8` and `xmm0…3`. `r12` is the
error that was thrown, or 0. `self` is the last argument. Arguments are borrowed, results are the caller's.

### Tasks and threads

One thread of the system runs all of Swift. A `Task`, a `Thread` and a block on a queue each have a stack of their own, and switch in a few instructions; an `async` function is compiled like any other. Who waits for a semaphore, a lock,
a timer or a socket lets others run. A loop asks now and then whether it has had its share, so that one that waits for another isn't there for ever.
The library itself isn't stopped, and so needs no locks of its own; what is pure work and may be long says `@_mayTurn`, and what the runtime counts over many bytes goes to it a megabyte at a time.

So a run is the same each time, a snapshot of the process is a `fork`, and the tests of an app share the memory of all that was compiled before them.

### C

`packages/swift/src/cc` is in the same way lazy: a file is read for its declarations, a header once for all files that find the same macros in it, and a function is parsed and made when its door is first called. QuickJS (60,000 lines) is
read in 6 ms.

- **Calls** are those of Swift, so a C function and a Swift one call each other and take each other's addresses with nothing in between. A struct goes in its words as Swift's goes in its leaves, a union in words of its alignment.
  What goes by `...` stands in memory, 8 bytes or more for each, and the address of that is the last argument; a `va_list` is the address of the next one.
- **The library** is `ios/lib/C`: headers in `include`, the functions behind them in `src`, in C, over the system's own calls and the few natives of `src/native.h`. It is read like any other source, so what nobody calls costs nothing. The
  headers of the machine are never looked at. What a header declares and nobody has written says its name when it is called, and the process ends with 86.
- **A module** in C comes to Swift as text: `World.swift_of` writes a source in Swift that says what the headers have, as Clang's importer shows it. Two attributes are ours, `@_c("name")` and `@_layout(size, align, …)`; the top of
  `importer.kova` says what they mean.
- **Darwin** in Swift is written by hand in `ios/lib/Darwin` where it takes part in what waits, and for the rest comes from the same headers. `ios/lib/C/Darwin.names` says which header has which name; a header is read only when one of its
  names is in the program's text, and the program's own names come first. `kova run cmd/darwin`, in `packages/swift`, writes the list again.
- **The end** of a program in Swift is C's `exit` if C has a file that was written to or a function for `atexit`; else nothing of C is looked at.
- It behaves like Apple's Clang for the simulator on x86-64, with `-fwrapv -fno-strict-aliasing`: no value is undefined that the machine has an answer for. `long double` is a `double`. Vectors, complex numbers, functions within functions and assembly
  aren't there.

`packages/swift/cmd/cc` runs a program from `.c` files, and `packages/swift/tools/programs-c.sh` compares what programs write with what they wrote when GCC had compiled them.

### What fails

A body that doesn't type-check, a feature that isn't there and a function without a body say so with their place when they are reached, and the process ends with 86: the rule of the first two stages.

## Pixels

`ios/modules` say what is to be seen; Kova paints it. Between the two there is one thing, a **display list**: bytes, little-endian, one operation after the other. `CALayer`s, a `CGContext`, a `Canvas` and SwiftUI's boxes all end there.

- Swift makes the list and never touches a pixel; `packages/ios/src/paint` reads it and never knows a view.
- The surface has the scale of the device, 3 for an iPhone 17. Colours are extended sRGB, half floats where something is outside of 0…1.
- Text goes as glyphs of a font with their places, never as a string: lines are broken once, by who measured them.
- What was painted is kept by layer, and painted again when the layer's part of the list changed.

**The simulator is the judge**: `ios/gallery` has screens that are captured there and here, and compared. A difference of a pixel's edge is counted; one of place, colour or form is a bug.

Two things can't be the same, as they aren't ours to give: San Francisco, the system's font, and SF Symbols. What stands in for them has their widths and boxes. Who has the font may point to it (`--system-font`), and then the
letters are the same too.

## Scripts

`import JavaScriptCore` is run by Blinkrun's own engine. `ios/modules/JavaScriptCore` has Apple's classes, `packages/jscore` the machines, and between the two go bytes, as with the pixels: a request, an answer. Without a `JSContext` nothing of it is made.

- **A machine** is one heap with a realm for each context, so a value of one context can be used in another, as with Apple. Threads may share one: the module gives no turn away in the middle of a request, and calls out of scripts come back in the order last in, first out, as with Apple.
- **A script that calls Swift** runs on a stack of its own, a fiber. The call is an answer, "call this and come back": Swift does it with nothing of the engine below it, and may ask the same context again meanwhile.
- **What a `JSValue` holds** is a number in the machine's table, and is let go with the `JSValue`. What a script holds of Swift is let go when the heap is collected, and the next answer says so.
- **Collections** come between requests and between microtasks, never in the middle of a script.
- **A large script** stays compiled, by its text and its address, for the next context that loads it.
- **Errors** say what Safari's engine says, in text, place and stack. `packages/swift/programs/js-*.swift` have what a Mac answers.

What it doesn't do: `WebAssembly` isn't there; `JSExport` of static variables and of members that throw or wait isn't ready, nor is a function with more than 16 parameters, and both say so; a closure without
`@convention(block)` can be called, which Apple refuses.

## Web pages

A `WKWebView` is a page of Blinkrun's own browser engine, the one that runs Playwright's tests, drawn into the app's view. `ios/modules/WebKit` has Apple's classes, `packages/webview` the pages, and between the two go bytes, as with the
scripts. An app without a web view has nothing of it: no thread, no realm, no memory.

- **Where it runs.** In the app's own process, on one thread for all web views, which the first load begins. Not in a process of its own, as on an iPhone: a page's pictures are moved to the painter without a copy, and there is nothing to
  start. The fonts are opened there and the realm that every page is a copy of is made once. The thread takes no signals, and the app's end waits for it.
- **From the app** go messages (load this, the finger is here, run this script), and nobody waits for them. **To the app** they wait in a line, and a descriptor that the main run loop watches says that there are some. Only what stands
  still in a browser stands still here too: a page whose `alert()` is open waits for the app's answer, while the app goes on.
- **The picture** is in pieces that lie in the page, not in the window: 1536 x 640 px of the screen each, one layer for each. The app's own `UIScrollView` moves them, so scrolling paints nothing but the pieces that come near. Each
  piece has a number made from everything that is seen in it, and one that has the same number isn't painted again: when a word changes, its piece is painted, and a header that is fixed in the window takes the pieces that it lies over.
- **Scrolling** is the app's: bounce, speed, `contentInset`, `contentOffset` and zoom are `UIScrollView`'s. The page is told where it is, and sends its `scroll` events; what a script scrolls comes back as a place to scroll to.
- **Fingers and keys** go to the page as touches, which make the mouse's events and the click as on a phone. A field that gets the focus says so, and the app's keyboard comes.
- **A finger that stays.** The page says what is under it: a link or a picture has a menu, which the UI delegate may give, a word is chosen, and in a field the caret goes along. What is chosen and where the caret stands the page says each time
  that it changes, and the app draws the handles, the glass, the caret and the menu with the same code as for its own text. What a page copies is the phone's pasteboard, and the other way round.
- **Loading.** Each request passes through the thread's loop: the navigation delegate is asked there before it goes out and when its answer's head has come, a scheme of the app's own is answered by its handler, and with
  `BLINKRUN_NETWORK=off` only this process's own servers are reached. Cookies, caches and `localStorage` belong to a `WKWebsiteDataStore`.
- **Servers that ask.** A 401 waits while the navigation delegate is asked for a name. Certificates are looked at only for a delegate that has `didReceive challenge`: the library shakes hands with the server once by itself to see them, the
  delegate says what it thinks of them, and the page's requests to that server go by that.
- **Where WebKit isn't Chromium**, a page in an app sees WebKit: `packages/web` has one option for it, which no Playwright test sets.
- **Films.** One that is heard waits for a finger, or for what the configuration says, and its `play()` is refused until then; a script that the app runs counts as a finger. On a phone it plays in the page only if the app and the page both
  say so. Otherwise it is in the app's own player over the whole screen: the page has its clock, the player has one, and each hears what somebody does with the other. The controls in a page are drawn by the page, over it.
- **The whole screen.** An element that wants it waits until the app has made room: the web view goes into a window of its own, an empty view keeps its place, and the page hears `fullscreenchange` when its window has the new size. One in a frame takes
  the frame along.
- **How large a page's window is.** What the phone's bars and corners leave, or the app's own once it has said `obscuredContentInsets`. A page with `viewport-fit=cover` goes on under them, and hears how much they take
  (`env(safe-area-inset-top)`), unless the app has said itself how the scroll view adjusts. A page as on a Mac is 980 points wide on a phone, whatever it says of its viewport, and is told of a Mac (`navigator.userAgent`, `platform`).
- **The phone's keys** lie over a page, whose window stays as large as it was: the scroll view makes room for them, the field is brought to the middle of what is left, larger if its letters are smaller than 16 points,
  and `visualViewport` tells the page how much that is. As somebody writes on, the caret stays above them.
- **Finding words.** The phone's own bar (`findInteraction`, `findNavigator` in SwiftUI) asks the page where all of them stand, in its frames too, and hears of it again whenever that has changed. They are marked over the page's picture,
  not in it: what a script sees of the page stays as it was.
- **Safely.** With `preferredHTTPSNavigationPolicy` a page is asked for over HTTPS once the app has let it go, and without it after that where the policy allows it. What the Info.plist says of plain HTTP
  (`NSAppTransportSecurity`) holds for pages, where they are sent on to, what they load and their sockets: the engine asks the app once for each host and waits, and the answer is the one that `URLSession` has (`Kinds.needsSecurity`),
  but for `NSAllowsArbitraryLoadsInWebContent`, which is for pages alone. A view that stays with the app's own domains (`WKAppBoundDomains`) fails elsewhere; one that doesn't say so goes
  there, but the app has no scripts and no ears there.
- **All or nothing.** With `suppressesIncrementalRendering` the pictures of a page wait until it is whole. One that is loaded without what it asks for (`loadsSubresources`) has a list of rules of ours that blocks the rest.
- **On paper.** What `viewPrintFormatter()` gives of a web view is the page laid out anew for the sheets, with what it says for `print`, a third smaller than on the screen; afterwards it is as it was. A line, a picture and what the page wants
  together are on one sheet whole. What is behind the words is left out unless the app (`shouldPrintBackgrounds`) or the page (`print-color-adjust`) wants it. Each sheet is a picture of two dots for each point, with its words over it without ink, as in
  the PDF of a whole page.
- **Order.** What an app hears of a navigation comes in the order that Apple's answers show (`ios-web-order`): the action, the start, the response, the commit, the end, and between them the observers. A script's result comes before what the
  script led to. The title comes by itself, mostly after the end.
- **Safari and signing in.** `SFSafariViewController` and `ASWebAuthenticationSession` are a `WKWebView` of the library with Safari's bars around it. A PDF is drawn by the library's own reader, page under page.
- **What it costs.** Measured five times on 2027-01-01 with a page of 60 paragraphs on a screen of 3x, while other work kept the machine busy (a load of 15): the first page of an app is there 40 to 51 ms after its view was asked for, and its picture 21 to
  35 ms later. The process grows by 104 to 124 MB, of which 42 to 62 MB are its own and the rest is files that are only mapped. Each page after it is there in 3 to 6 ms and takes 10 to 30 MB.

What differs from an iPhone's, and is known:

- All content worlds share the built-in prototypes, what a script puts on a node and the `detail` of a `CustomEvent`. A world that is first used after the page's scripts sees the built-ins as those left them.
- A page that the app gives as text is no place of the history, as in WebKit, but what lay ahead is gone.
- A navigation that waits for the app's answer takes the place of the one before it at once; WebKit keeps that one until the answer is there.
- A custom scheme's handler gets no preflight, a download that broke off isn't taken up again, and how far an inner part is pulled over its end isn't seen.
- A PDF has no text to find and no links.
- A link that is held has no picture of the page behind it, and Safari has no reader. What a menu over a page has is from what is known of WebKit, not yet from Apple's answers. The camera, proxies, Lockdown Mode, the reading list and the page that asks whether to go on without HTTPS (`userMediatedFallbackToHTTP`) are missing by name, each where a page needs it.
- With `dataDetectorTypes` addresses of the web and of mail and telephone numbers become links once, when the page is there; dates, postal addresses, parcels and flights stay text, as does what is in a frame of another site, and a
  note says so. What the links are like is from what is known of WebKit, not yet from Apple's answers.
- On paper what is fixed is there once, not on each sheet, and a margin that a sheet ends in goes on at the top of the next one. How large a page is printed, where it is cut and what is left out is from what is known of WebKit, not yet from
  Apple's answers. HTML without a web view (`UIMarkupTextPrintFormatter`) is missing by name.
- A page that is in no window goes on as it was, whatever `inactiveSchedulingPolicy` says.
- Some settings have nothing to change here, as on a simulator: there is no other device to play on (AirPlay), no list of dangerous pages (`isFraudulentWebsiteWarningEnabled`) nor of sites that need a hand (`isSiteSpecificQuirksModeEnabled`), no Screen
  Time and no Writing Tools; the keyboard guesses no words (`allowsInlinePredictions`) and has no stickers (`supportsAdaptiveImageGlyph`).
- Where a field goes that gets the keys, and how much larger the page becomes, is from what is known of WebKit.
- How the words that the bar has found are marked, and that another page puts the bar away, is from what is known of WebKit. `find(_:configuration:)` looks only in the page itself, not in its frames. Neither looks in what stands in a field.
- `upgradeKnownHostsToHTTPS` changes nothing: WebKit has a list of such hosts, we have none. Who a page as on a Mac says that it is, and what fails for want of HTTPS, is from what is known of WebKit too.
- Nothing of a film is decoded, in a page as little as in a player: it is black, and goes by the clock. What it looks like with its controls, and in which order its events come, is from what is known of WebKit, not yet from Apple's answers.

## Whose file it is

With `BLINKRUN_FILES=1` in the environment that a program begins with (`-e BLINKRUN_FILES=1`, for tests `TEST_RUNNER_BLINKRUN_FILES=1` around the command), it is written to standard error where the program closes, reads or writes a number that no
file has, reads from what can't be read (`EINVAL`), or one module closes what another has opened: what the file is, who does it, who opened it, who closed it, and the same of the one that had the number before. Whoever closes a number twice mostly
closes somebody else's the second time, who then fails where nothing is wrong. It is `packages/swift/src/run/files.kova`; off, it costs nothing.

## Without a network

With `BLINKRUN_NETWORK=off` in the environment that a program begins with, it is on a phone in flight mode: nothing that it does reaches another machine, nor another program of this one, on loopback as little as at the machine's own
addresses. Only its own sockets find each other, and files' names (`AF_UNIX`) are as they were.

- **One place.** Every call of the kernel that a program makes, in Swift or in C, goes through `packages/swift/src/raw/flight.kova`. What is compiled has no instructions of its own for one, and there is no `syscall`.
- **Outwards**, `connect`, `sendto`, `sendmsg` and `sendmmsg` are let through only to a loopback address and port where a socket of the same process waits, seen each time by its own open files. A port that is shared with another process, by
  `SO_REUSEPORT` or for datagrams `SO_REUSEADDR`, isn't its own. What is refused says what a Mac says without a route: `ENETUNREACH` for IPv4, `EHOSTUNREACH` for IPv6.
- **Inwards**, each socket is bound to the interface `lo` when it is made, so the kernel takes nothing for it from elsewhere.
- **Around it**: sockets of other families, `io_uring`, `ptrace`, files of other processes, the calls' other numbers (x32) and pages with code that somebody wrote at run time are refused. A program that is begun gets no sockets of ours, and
  the kernel makes it none (seccomp).
- **Above it**, `getaddrinfo` has nobody for a name without asking, `URLSession` says −1009, `NWConnection` waits, `NWPathMonitor` is unsatisfied, `SCNetworkReachability` has no flags and `en0` no address.

It keeps an app from reaching what it shouldn't by mistake; it is no prison for one that sets out to get through, which still has the files of whoever runs it. `packages/swift/tools/offline.sh` tries every way, beside another process that
listens; `ON=1` shows that each of them leads there when there is a network.

## The command

```
blinkrun ios run   [PROJECT]      opens the app, on a page that has its screen
blinkrun ios test  [PROJECT]      its tests, XCTest and Swift Testing
blinkrun ios shot  [PROJECT]      a picture of a screen
blinkrun ios check [PROJECT]      every error of its sources
```

`PROJECT` is a folder with an `.xcodeproj` or a `Package.swift`; the targets, their settings, the asset catalogues and the packages come from there.

Where the time of tests goes, `--profile` says: each process leaves a text in `profile` of the output's folder, `-j 1` has fewer of them. `swift --profile=FILE` of `packages/swift` does it for one
program. A clock that only counts this thread's work has the instruction looked at each millisecond, and the calls on the program's stack; the text has the functions by their own time with who called
them, by the time of all that they call, and those that took long to be made. Without it there is no clock, and nothing is counted.

