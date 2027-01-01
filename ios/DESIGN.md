# blinkrun ios: the design of stage 3

What it has to be in the end: `blinkrun ios`, in the one program that there already is, takes an iPhone app's sources, compiles them, opens the app, shows it, runs its tests. On the machine there is nothing else:
no Docker, no Swift toolchain, no C compiler, no linker, no Python, no library or program of others. `ldd blinkrun` stays what it is today.

So these go, one by one, and each has its place taken by our own:

| Today | Then |
| --- | --- |
| `swiftc`, `swift build`, Clang, `lld` | `packages/swift`: a compiler of Swift and C, in Kova, that makes machine code in memory |
| Swift's standard library, `libswiftCore`, `lib_Concurrency` | `ios/lib/Swift`: our own, in Swift, over what the compiler knows by itself |
| Linux's Foundation, ICU | `ios/lib/Foundation`: our own, in Swift, over `packages/text` and `packages/net` |
| swift-crypto (BoringSSL) | CryptoKit and Security over Kova's `std::crypto` and `packages/net` |
| `ios/tools/*.py` | `packages/ios`: the command |

Until all of it stands, stage 2's container goes on being the judge of what we write: what our compiler runs has to do what `swiftc`'s does.

What an app brings as *source* is compiled like the app: its Swift packages, its C targets (`cmark`, `quickjs`). What it brings as a binary of Apple's kind (`.xcframework`) can't run; a module of ours has the same names.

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
- It behaves like Clang on Linux for x86-64, with `-fwrapv -fno-strict-aliasing`: no value is undefined that the machine has an answer for. `long double` is a `double`. Vectors, complex numbers, functions within functions and assembly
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

## The command

```
blinkrun ios run   [PROJECT]      opens the app in a window
blinkrun ios test  [PROJECT]      its tests, XCTest and Swift Testing
blinkrun ios shot  [PROJECT]      a picture of a screen
blinkrun ios check [PROJECT]      every error of its sources
```

`PROJECT` is a folder with an `.xcodeproj` or a `Package.swift`; the targets, their settings, the asset catalogues and the packages come from there.

## In what order

1. The compiler reads all of the app and its tests.
2. Small programs run, each checked against what `swiftc` makes of them.
3. The standard library, then Foundation; `ios/example` passes with neither container nor toolchain.
4. The whole app: the same tests pass as in stage 2.
5. Meanwhile, apart from it, the pixels: first with stage 2's build, as they only need `ios/modules`.
6. The command, on a system that has nothing: a bare image with the program alone.
