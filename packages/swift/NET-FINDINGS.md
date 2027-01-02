# What the compiler gets wrong, found while writing the network

The shortest program for each, and what it does now. Apple's Swift 6.4 takes all of them but those of 12 and 17, which it refuses.

1. ~~`+` between two choices of array literals has no type, and in a function's body the compiler never comes back.~~ Done in 24332ca.

2. ~~Two `String?` given as pointers in one call are both the last one's bytes (`String` is fine, and so is one alone).~~ Done in 24332ca.

3. ~~A member taken into a closure by its name alone, `[file]` for `[file = self.file]`, isn't found; the program goes on without it~~ (right since 389c603):

   ```swift
   class A { var file = 3; func f() -> () -> Int { return { [weak self, file] in file + (self == nil ? 0 : 1) } } }
   let a = A()
   print(a.f()())                             // `nothing is known of file`, and 1 instead of 4
   ```

4. ~~One `+` chain with a choice of two choices in it isn't understood: the compiler never comes back.~~ Done in 24332ca.

5. ~~An optional tuple seen as `Any` is its first part only~~ (right since 389c603):

   ```swift
   func f() -> (a: Int, b: Bool)? { (7, true) }
   print(f() as Any)                          // `Optional(7)` for `Optional((a: 7, b: true))`
   ```

6. ~~`prefix` of a `String` behind `?` with a literal after `??` is the one of any sequence, not the collection's.~~ Done in 709e252.

7. ~~What a closure of more than one statement gives to `flatMap` isn't known from what the result is given to, if its cases have short names~~ (right since 53cdab6):

   ```swift
   enum Own { case curve(Int), other }
   let one: Int? = 1
   let key: Own?
   key = one.flatMap { c in if c == 0 { return nil }; return .curve(c) }
   print(key as Any)                          // `not enough is said to know the type`, for `Optional(main.Own.curve(1))`
   ```

8. ~~What a continuation gives isn't known from a `resume()` in a closure of more than one statement inside of the closure that takes it. Apps write this often~~ (right since 53cdab6):

   ```swift
   func later(_ h: () -> Void) { h() }
   func go() async { await withCheckedContinuation { k in later { print("in"); k.resume() } } }
   await go()                                 // `not enough is said to know the type`, for `in`; with `k.resume()` alone it is understood
   ```

9. ~~A literal of tuples without names isn't taken for an optional list of tuples with them, when the initializer is called as `.init`~~ (right since 53cdab6):

   ```swift
   struct R { let h: [(name: String, value: String)]?; init(_ h: [(name: String, value: String)]?) { self.h = h } }
   let r: R = .init([("a", "b")])             // "`Array<($1, $2)>` isn't `Optional<Array<(name: String, value: String)>>`"; `R([("a", "b")])` is understood
   print(r.h?.count ?? -1)
   ```

10. ~~What becomes an `any Error` isn't asked for the error within it, so that an error can't print both as its type does and as an `NSError`.~~ Done on ios-net (`programs/error-held`): `URLError`, `CocoaError` and `POSIXError` are the `NSError` in them as an `any Error`, and print as themselves before that. What the library's classes under `NSObject` keep isn't shown by `Mirror` and `dump` any more, as it isn't on a Mac.

11. ~~An initializer that may fail can't be taken with `!` by another of the same type~~ Done in 696839d.

12. ~~A tuple of places with one behind `?`, which Swift refuses, ends the compiler.~~ Done on ios-net (`programs/refused/chained-places`; `tools/refused.sh` compares which lines are refused).

13. ~~A type and a function of one name, which Swift itself refuses but C's headers have (`kevent`, `stat`, `flock`).~~ Done in 3c1a16f.

14. ~~A place behind `?` of something that is only read, when a pointer is on the way.~~ Done in 24332ca.

15. ~~Modules in C: a variable of each thread isn't ready.~~ Done on ios-net (`programs/c-each`): each stack has its own, as each is a thread. swift-nio's `CNIOPosix` and `CNIODarwin` are its own C now.

16. ~~Modules in C: `int_least8_t` and the others like it aren't known to the importer.~~ Done in 3c1a16f.

17. ~~A function with parameters that may be nil, given to a `@convention(c)` whose parameters may not, is taken, and the program falls.~~ Done on ios-net (`programs/refused/c-functions`).

18. ~~`_runtime(_multithreaded)` and `_runtime(_ObjC)` aren't true.~~ Done in 696839d.

19. ~~Nothing says where a structure may begin or how it ends. C packs `kevent` and `mach_task_basic_info` (alignment 4, here 8) and `sockaddr_vm` (1, here 4); sizes and places of fields are Apple's (`programs/sys-shapes`), but a structure that has one of them after four bytes differs. (`@_layout` says it for the module of C and for Darwin's own; what C leaves empty at the end is nobody's now, and `print` and `Mirror` show what Apple's do: `programs/c-shown`.)~~ Done on ios-net (`programs/sys-packed`).

20. ~~Headers of C (`ios/lib/C/include`) have Linux's structures.~~ Done on ios-net: they have Apple's, with its numbers (`programs/c/apple-shapes`, `apple-numbers`), and so have the `pthread_…` of Darwin in Swift (`programs/c-locks`, `sys-pthread`).

21. ~~`AnyObject` isn't a single word.~~ Done in 696839d.

22. ~~Inside of an extension, what a refined protocol gives by default is taken before what the protocol asks for.~~ Done in 696839d.

23. ~~`x ?? .member` without `return`, whose result is an optional, gives nil when `x` is nil.~~ Done in 696839d.

24. ~~There is no `Float16` and no `_Float16` in C.~~ Done on ios-net (`programs/half-numbers`, `real-texts`, `half-in-c`), and swift-numerics compiles and says what it says on the Mac. There is no `Float80`: a simulator on arm64, which ours is now (`programs/c-machine`), has none, and nothing that asks `#if arch(x86_64)` for it comes to it.

25. ~~A member type of a concrete type as a value (`[Int].Element.self`) has no layout; as a generic argument (`MemoryLayout<[Int].Element>`) it is right.~~ Done in 24332ca.

26. ~~A variable of C that is called as its structure (`extern struct shared shared;`) is only the type in Swift.~~ Done on ios-net (`programs/c-each`).

27. ~~A property of a class with `get` and `_modify` can't be set or changed where Foundation is imported: "`value` has no place in `Box`". Without Foundation (or with only Darwin or Dispatch), and in a structure, it is right. swift-nio ends an event loop group that way, in any app that imports SwiftUI or Testing.~~ Done in bcfec0d.

28. ~~A key path whose type is written with the module Darwin: "there is no type `Darwin` here".~~ Done on ios-net (`programs/module-paths`), and so are `\.a == \.b` and a path through a type that begins with a small letter.

29. ~~A function of two parameters, kept in a name, can't be handed to who calls one of a single pair.~~ Done on ios-net (`programs/function-pairs`).

30. ~~The `deinit` of a structure that isn't `Copyable` is never called.~~ Done on ios-net (`programs/noncopyable`, `noncopyable-more`, `noncopyable-parts`, `noncopyable-calls`): such a value is moved, never copied, and ends where the Mac ends it. What would have to copy one ends the run with `unready`. `Atomic` and `Mutex` (`ios/lib/Synchronization`) still hold an object each; on Apple's they are the value itself (`MemoryLayout<Atomic<UInt8>>.size` is 1 there and 8 here), which would ask for `@_rawLayout`.

31. ~~An associated type that is only known from what a function gives isn't a member of the type in an expression.~~ Done on ios-net (`programs/asked-members`).

32. ~~What a type answers for an associated type is kept by its name, without the protocol.~~ Done on ios-net (`programs/two-askers`, with modules of its own in `two-askers.lib`): where two protocols of different modules ask for the same name, each answer is kept by its protocol too, and `Synchronization` calls its own `AtomicRepresentation`.

33. ~~A dictionary literal handed to a function with several forms is only tried with the first: `Mirror(self, children: ["v": v])` in a generic type.~~ Done on ios-net (`programs/seen-of-types`).

34. ~~A real number has an `init` for its own type only, and the others go by the generic one: `Float16(.sin(Float(x)))` finds `.sin` in no type.~~ Done on ios-net (`programs/half-in-c`).

35. The C library has no `erf`, `erfc`, `lgamma`, `tgamma`, `j0`… `yn` and `__exp10`: who calls one ends the run with `unready`. (swift-numerics' `logGamma` is the only one that we met.)

36. ~~A closure that is called where it is written, or kept, takes no place: `{ (x: inout Int) in x += 1 }(&n)`. `bytes.reduce(0) { $0 | $1 } == 0` isn't made out. `Outer.Name(…)` inside of `Name` is always of the type around it.~~ Done on ios-net (`programs/closures-at-once`).

37. ~~A `subscript` of an extension of a protocol answers for an associated type although it takes something else (`RangeSet`).~~ Done on ios-net (`programs/range-sets`).

38. ~~`borrow` and `mutate` accessors.~~ Done on ios-net (`programs/borrow-mutate`). The Mac takes only one `return` in each, and only of what is kept; ours takes more.

39. ~~Numbers among the parameters (`<let N: Int>`), `InlineArray`, `[3 of Int]`, and `for` over what is `Iterable` and no `Sequence` (spans, `InlineArray`).~~ Done on ios-net (`programs/inline-array`). Apple's own compiler (6.4.4) ends such a `for case …` at the first element that doesn't fit; ours goes on to the next, as `for` does everywhere else. It also falls on a program with a type inside of one with a number among its parameters, and on a key path through a `borrow`.

40. ~~What a generic function gives of a type goes to an `Any.Type` as `Any`: `func f() -> Any.Type { type(of: [1]) }`.~~ Done on ios-net (`programs/types-of-values`).

41. ~~Two statements on a line without a `;`, which Swift refuses, are taken.~~ Done on ios-net (`programs/refused/two-on-a-line`).

42. `AnyCollection`: its `SubSequence` is itself on the Mac, and there is no `AnyIndex`. `[kevent](repeating:count:)` of a structure of C is taken by ours without its `init()`.

43. ~~`k.t is any P.Type`, and `as?` in the same way, where `t` is read from a property or a global: what was compared was the address of the place, not the type that is kept there.~~ Done on ios-net (`programs/types-kept`).

44. ~~An `any P` given where a `T` is asked for is only opened where it has to be. Swift 6 opens it wherever `T` is free to be what is in it (SE-0352): by value, by place, in an optional, as `T.Type`, in closures that take a `T`.~~ Done on ios-net (`programs/opened-in-six`, `opened-again-in-six`; `opened-in-five` is the same in Swift 5). This is also why the closures of a structure that became an `Any` looked wrapped anew each time: they never were. In Swift 5 `T` is `Any` there, and what was compared was the address of the box. It stays so in Swift 5, where the Mac has up to three words in the `any` itself.

45. ~~`need(ps[1])` and `need(over(1))`, where `need` asks for a `T: P` and gets an `any P` from a subscript or from a function with several forms, are refused.~~ Done on ios-net (`programs/opened-where-asked`).

46. ~~`type(of: x)` of a `T` that is an `any` looks at what is in it, where the Mac says the `any`; `Self` in a protocol's extension is what the object is, where the Mac says what it is known as.~~ Done on ios-net (`programs/types-of-any`, `self-of-a-class`).

47. ~~A builder that a protocol asks for with `Self` or something associated (`@Build<Self>`) says `Self` of the protocol where a type takes it over.~~ Done on ios-net (`programs/asked-builder`, `asked-builder-plain`). That an `Optional` was named in what was refused came of it: the first try failed without a word.

48. ~~A protocol of a class (`protocol P: SomeClass`) doesn't see the types that are in the class.~~ Done on ios-net (`programs/types-of-above`).

49. ~~What another module has is taken for a declaration twice, and so are `f(_: Any)` and `f(_: Any & Sendable)`.~~ Done on ios-net (`programs/refused/declared-twice`). `f(_: @escaping () -> Void)` beside `f(_: () -> Void)` is taken by ours and refused by the Mac.

50. ~~Looking for ASCII through the bytes doesn't see the three signs that are the same characters as `;`, `K` and a grave accent; `split(separator: "")` gives the whole.~~ Done on ios-net (`programs/twins`).

51. The size of an `any` is 16 here and 32 or 40 on the Mac. `(any P).self` is named `P.Type`, on the Mac `P.Protocol`; `@Sendable` and `@MainActor` are missing in the names of types of functions. There is no `_openExistential`.

52. ~~A type that says it conforms and has not all that is asked of it is accepted, and only says so when that is used.~~ Done on ios-net (`src/lang/owes.kova`; `programs/refused/promises-kept`, `promises-of-library`, `promises-in-detail`, `promises-forced`, `local-types`). What it found in ours: no `<` for an enum's cases, `hash(into:)` not made from a `hashValue`, `X == Int` in a type keeping its own `==` from being made, operators beside a type not taken as its answers, the wrong `Failure` of a sequence over time, aliases of extensions with conditions, `S.Row` for a class below the one that has `Row` (`programs/operators-of-two`, `enums-in-order`, `iterators-that-fail`, `aliases-in-part`, `types-from-above`, `thrown-types`, `inits-of-nothing`, `functions-of-nothing`). Apple also says that a class with `Sendable` and a variable doesn't conform, which is of its checks for tasks: those aren't made here.

53. ~~A member of a class that stands for one above without `override` is accepted, as is an `override` of nothing, of what is `final`, of a `let`, of another type, of fewer who see it, a class without a `required init` of the one above, and one whose variables nobody gives a value.~~ Done on ios-net (`src/lang/overrides.kova`; `programs/refused/overrides`, `overrides-of-library`, `overrides-in-detail`).

54. ~~Nothing says that what is assigned to, given with `&` or changed by a `mutating` function can't change: a `let`, a parameter, what can only be read, a `private(set)` of another type, `self` where it stays, what a function gives.~~ Done on ios-net (`src/lang/changes.kova`; `programs/refused/changes`, `changes-in-detail`, `programs/values-of-its-own`).

55. ~~Nothing looks at the ways through a body: a `return` that is missing, a `guard` that falls through, a variable read before it has a value, a `let` given twice, `self` used or `super.init` called before all is there, an `init` that leaves without a field or without the other `init`.~~ Done on ios-net (`src/lang/flow.kova`; `programs/refused/ends`, `values-waited-for`, `values-from-inside`, `ways-through`, `always-so`, `inits-of-values`, `inits-of-classes`, `inits-in-detail`, `inits-of-views`: 232 lines, those that the Mac refuses and no others).
    What is accepted though Apple's refuses it: an end that is reached only if `#available` of something newer than the app asks for doesn't hold; what is used after `consume`, and a value that can't be copied that is used after it was given away, given away twice, in a loop, or in a closure (that is a check of its own; 24 of 41 lines of a file with all kinds of them).

56. ~~Nothing says that a `switch` leaves something out ("switch must be exhaustive").~~ Done on ios-net (`src/lang/covers.kova`; `programs/refused/switches`, `switches-in-detail`), and it says which: `.y(.b, false)`.
    What is accepted though Apple's refuses it: enums of Apple's that may get more cases, without `@unknown default` (an error in Swift 6); casts of which it isn't known here whether they always hold (`as NSString`, `[Dog]` as `[Animal]`).

57. ~~`@Entry` in extensions of `EnvironmentValues`, `Transaction`, `ContainerValues` and `FocusedValues`: "there is no type `Entry` here".~~ Done on ios-net (`programs/entries`, `entries-in-detail`, `entries-of-views`, `refused/entries`). As on the Mac, the value is worked out anew each time that it is asked for, and a `didSet` beside it is never called.
    Left: nobody reads `ContainerValues`, since there is no `Subview`.

58. ~~A variable of a global actor of one's own (`@Mine var x`) was taken for one with a wrapper; a wrapper on a variable of a file wasn't refused.~~ Done on ios-net (`programs/actors-of-ones-own`, `refused/wrappers-of-files`).

59. ~~A short method of a class called through an `any P` whose `P` asks for that class had the whole `any` as its `self`, two words: `v ?? tag` in it read address 0.~~ Done on ios-net (`programs/classes-asked-for`).

60. ~~Nobody looks at `try` and `await`: a call that throws without `try`, `throw` or `try` where nobody takes what is thrown, a `catch` that doesn't take all, `throws(E)` that is given another, a call of something `async` without `await` or in a function that isn't one.~~ Done on ios-net (`src/lang/tries.kova`; `programs/refused/try-and-await`, `try-in-detail`, `try-in-closures`, `try-with-types`, `try-with-operators`, `rethrows`), line by line as the Mac's, with what `rethrows` may pass on. Found on the way: `do throws(E) { throw .a }` didn't know its `E`, and what `throw` throws was of its own type in the `catch` where Apple's has an `any Error` (`programs/throws-in-do`); `for x in` took an `AsyncSequence`.
    What is accepted though Apple's refuses it: `try` in `#expect(…)` of a function that takes nothing that is thrown; what has to be waited for only because it is on another actor; `await` of an `async let` of a program's first file that is missing. Apple's warnings (a `try` or an `await` around nothing that throws or waits) aren't said.

61. ~~A key path that goes through an optional (`\.a?.count`) was taken by the checker, and ended the run with "a key path of which nothing is known".~~ Done on ios-net (`programs/paths-through-optionals`).
    Still accepted: an index in a key path that isn't `Hashable` (`\.[String.self]`).

62. ~~`@Observable class A { var a = 1, b = 2 }`, `var a: Int { 1 }, b: Int { 2 }`, `lazy var a = 1, b = 2`, a `lazy` variable that is observed and an `@Observable struct` were accepted.~~ Done on ios-net (`programs/refused/several-variables`, `observable-classes`).

63. ~~`@FocusedValue` was always `nil`; a `FocusState` said at once what was asked of it.~~ Done on ios-net (`ios/modules/SwiftUI/Focusing.swift`, `ios/example/AppTests/FocusTests.swift`), with `@FocusedBinding`, `@FocusedObject` and what an `@Observable` object says.
    Left: who pushes a page and asks for the focus of a field on it in the same breath gets it here and not on Apple's; a tab that isn't shown has its views made already; `focusable()` gets the focus without a keyboard of plastic.

64. ~~`"." + text.dropFirst()` was a `Substring` and `[0] + all[1...]` an `ArraySlice`; Apple's are a `String` and an `Array`.~~ Done on ios-net (`programs/sums-of-texts`): what an operator is a member of doesn't make it the more special one, and the types that a text or a list has by itself are among those that are tried.
    Left: `ContiguousArray` is another name of `Array`, and `contiguous + array` is an `Array`.

65. ~~A tuple that a condition chooses (`c ? (a, b, c) : d ? (…) : (v.first ?? 0, …)`) was given up as soon as enough operators stood in it: "`(Optional<CGFloat>, …)` isn't `(CGFloat, …)`".~~ Done on ios-net (`programs/tuples-by-choice`): where the type says what each part is, each is solved by itself.

66. ~~`override` of something that a protocol written in Swift asks for, with `NSObjectProtocol` above it, and that no class above has, was accepted.~~ Done on ios-net (`programs/refused/overrides-told`). What an extension of a class has because a protocol of Objective-C's asks for it was refused though Apple's lets it be overridden (`programs/overrides-of-extensions`).

67. ~~`var x: Int { set }` and `{ get }` outside a protocol, a setter without a getter, a getter twice or beside a `willSet`, a value beside a getter, a function without a body, and one with a body in a protocol were accepted, or ended the run later.~~ Done on ios-net (`programs/refused/accessors`).

68. ~~What is `@objc optional` in a protocol of one's own wasn't an optional here: `q.f?()` was refused, and `q.n` was an `Int` where Apple's is an `Int?`.~~ Done on ios-net (`programs/left-out`, `left-out-in-detail`, `refused/left-out`). A program sees the protocols of Apple's the same way now: what has a default in an extension here is an optional to it (`delegate?.tableView?(…)`, `delegate?.window??`), and the default isn't there for it to call. The 608 members of our protocols with `NSObjectProtocol` above them were put to the SDK: 353 may be left out in both, and of 20 more, of which there are several with one name, and 5 that it didn't say anything useful of, that isn't known; `UIContentView.supports` may not (`@_alwaysThere`), and `resourceLoader(_:shouldWaitForLoadingOfRequestedResource:)` may, and was asked for here.
    Left: a key path to one, and a subscript that may be left out, are refused with a message that says so.

69. ~~A loop in the program's own C that spends its time in functions of the C library (`while (!over) memcmp(a, b, LONG);`) never let another stack go on: the clock that gives turns rang while the library worked, and only places in Swift were stopped at after that. Who was to end the loop after a time waited until the clock happened to ring between two calls.~~ Done on ios-net (`programs/c-loops`): the functions in C that are being called are stopped where their call comes back to. Seen in an app whose engine of scripts is in C and is told by another thread that its time is up.
70. ~~Who goes on first on the main actor: a sleeper that is cancelled, a task whose value is waited for, a continuation, a stream and a group took their place in the line when they next looked, not when they were woken; the handlers of a cancel ran in no order.~~ Done on ios-net (`programs/who-is-woken`, 30 cases that an iPhone simulator of iOS 27.2 was asked 20 times each: all the same as the most frequent there): the place is taken at the moment of the wakeup; the last handler is heard first, and a group's children where the group was made.
71. ~~`["x"].first?.isEmpty == false`, `[[1]].first?.count == 1`, `[[i]][0].max() == i`, `[nil, 1].last! == 1`: the operator was chosen before what is asked of the literal was known, and the answer was "`Optional<Bool>` has no type `RawValue`".~~ Done on ios-net (`programs/asked-of-a-literal`; its expected output is ours, read and not yet compared: the question `ios-net-literals` is on its way).
72. ~~`V<-5>()` in an expression was accepted; `<-` is an operator there.~~ Done on ios-net; in a type (`let v: V<-5>`) it is right.
73. ~~A `_modify` with its `yield` in one of several places (`switch`, `guard`, before an early `return`, in a loop that is left) wasn't ready.~~ Done on ios-net (`programs/yields-in-ways`). Left: a `yield` in a loop that goes on, and in a `do` with a `catch` where there is no `set`.
74. ~~What is `unavailable` was taken where it is used, and exit tests ran, which an iPhone doesn't have.~~ Done on ios-net (`programs/refused/unavailable`, `programs/refused/exit-tests`), in Apple's words.
75. `["a"].map(String.init)` isn't Swift: Apple's refuses it as ambiguous, and so do we (`programs/refused/ambiguous-inits`). With Foundation imported we say something else of it: that `map` may throw.
76. ~~An index of a key path that isn't `Hashable` was accepted.~~ Done on ios-net (`programs/refused/path-indices`); the doubtful ones (`Any`, `any Hashable`, `Int.Type`, an index left to its default) are asked of Apple's in `ios-net-indices`.
77. ~~Parameter packs: an element was changed where its pack is gone through, a pack was the same as one type, an empty pack in the middle and `Row<>` weren't known.~~ Done on ios-net (`programs/packs-everywhere`, `refused/packs`). Left, all accepted here and refused by Apple's: a closure in a `for … in repeat each` loop, a tuple pattern over a pack's tuple, `(repeat each S)` given back as an optional tuple.
78. ~~An `Any.Type` was opened for a `T.Type`, which Swift 5 doesn't do.~~ Done on ios-net (`programs/refused/any-types`).
79. ~~`#available(iOS 30, *)` was true.~~ Done on ios-net: versions are compared whole (`programs/refused/since`).
80. ~~A wrapper on a parameter did nothing, and one under another name (`typealias Raised = Up`) wasn't one.~~ Done on ios-net (`programs/wrapped-parameters`). Left: `$x:` as the label of an argument isn't read; such a parameter can be assigned to.
81. ~~A variadic function as a value ended the compiler.~~ Done on ios-net: it takes a list.
82. ~~What an `init` sets in a `defer`, a closure or a function in it called no `didSet`.~~ Done on ios-net.
83. ~~`\(date)` and the like in a regex took blanks before them, names longer than the pattern asks for, and numbers that don't fit.~~ Done on ios-net (`programs/numbers-and-dates-in-regexes`: 295 lines as Apple's).
84. ~~A URL in a text ended at a comma or a bracket, `URL.FormatStyle` kept the last `/`.~~ Done on ios-net (`programs/urls-read-and-shown`: 130 lines, one differs: `URL.FormatStyle().parseStrategy == .url` is false on Apple's).
85. ~~`func f(_ c: Int?) -> Int?? { c.map { $0 } }` gave `.some(nil)` for `nil`; `c ?? 7 as Any` made an `Any?`.~~ Done on ios-net (`programs/optionals-in-optionals`).
86. ~~`enum CircleCodingKeys` of a program, which names the values of a case, was passed over; errors called the key `_NamedKey`.~~ Done on ios-net (`programs/keys-of-cases`).
87. ~~`allowsJSON5` ended the run.~~ Done on ios-net (`ios/lib/Foundation/JSON5.swift`, ios-suites' version); of 227 lines beside Apple's one differs, the order of a dictionary (`programs/json5-faults`).
88. ~~A regex as a pattern of a `switch` was accepted.~~ Done on ios-net: Apple's has no `~=` for one.
89. ~~A `@dynamicCallable` type couldn't be called, and calling a `@dynamicMemberLookup` one never ended (and took all memory).~~ Done on ios-net (`programs/dynamic-calls`, not measured yet).
90. ~~`let b: A? = keep { A(2) }` with `func keep<S: AnyObject>(_ make: () -> S) -> S` was refused: `S` was taken for `A?`.~~ My own, from 85. Done on ios-net (`programs/optionals-asked-of-generics`, 43 lines as Apple's): what no optional can be is what is in it; and what a closure of one expression gives is asked before where it goes, of several statements it is the other way.
91. ~~`Regex("a+")` whose match goes to an `Any` was a `Regex<Any>`: with `init(_:)` and `init(_:as: = …)` the second was taken.~~ Done on ios-net: one that takes just what is given comes first (45 lines beside Apple's, 2 differ).
92. ~~An `if … else if … else` in a result builder was a chain of `buildEither`s, and an `else if` without an `else` had its own `buildOptional`.~~ Done on ios-net: a tree, and one optional around it (`programs/ways-of-builders`: 125 lines as Apple's).
93. ~~`\.!.name` was the operator `.!`; `\String?.?.count` didn't read.~~ Done on ios-net.
94. ~~`read(&own.bytes, …)` where a pointer is asked for wasn't made out when what `bytes` is was known only later.~~ Done on ios-net.
95. ~~Streams to another computer were `unready`.~~ Done on ios-net (`programs/net-streams`, not measured yet).
96. ~~`case u:` of a `String` with a `Substring` didn't go.~~ Done on ios-net.
97. ~~A sum of many parts of different kinds took the cube of its length, or was given up.~~ Done on ios-net (`programs/long-sums`); Apple's gives up five of its lines "in reasonable time", so what those are can't be asked.
98. ~~What a call leaves out was chosen by the order of the declarations.~~ Done on ios-net (`programs/left-out-of-many`: 15 lines as Apple's).
99. ~~`appending(path:)` of a `PartialKeyPath` and `x[keyPath:]` of one.~~ Done on ios-net (`programs/paths-in-part`: 12 lines as Apple's).
100. ~~`(\S.n).appending(path: \.s)` was a `WritableKeyPath`, and `\.s.count` too, which ended the program when it was used.~~ Done on ios-net (`programs/key-path-classes`): what the first path is comes first. Known: `\E.n?.s == (\E.n).appending(path: \.?.s)` is false on Apple's and true here.
101. ~~Of several functions of a class with one name an `override` stood for the wrong one when one takes a class below the other's.~~ Done on ios-net (`programs/overrides-by-what-they-take`).
102. ~~`repeat f(each a)` inside of two loops over packs went over one of them only.~~ Done on ios-net (`programs/packs-everywhere`). Left: two loops, one in the other, over the same pack, which use both of their elements: not ready, and it says so.
103. ~~A control character in a string of JSON that nobody asks for was a fault of the whole text for JSONDecoder.~~ Done on ios-net (`programs/json5-faults`).
104. ~~`didSet` in an `init` and a `deinit`, which of them is called.~~ Done on ios-net (`programs/observers-in-init`).
105. ~~A tick of the clock in the library's own C let another stack go on, in the middle of an allocation.~~ Done on ios-net (`programs/threads-keep`); the atomics of a program's C are whole (`programs/c-atomics`).
106. ~~An idle pair of streams kept the processor at work, and blocks of a queue that go on for long held up the others.~~ Done on ios-net (`programs/streams-idle`).
107. Known and left: `let l: [AnyHashable] = xs + [t]` is taken here and refused by Apple's.
108. ~~A stream or a file between two phones of MultipeerConnectivity stood still now and then, and for good.~~ My own. Done on ios-net (`NearTests/testAStreamWaitsForWhoReadsSlowly`): who carries what comes from the wire to the app's stream was let go as soon as that had no room, as only what it asks of the wire held it.
109. ~~A result builder that is itself generic in what it builds, with a pack in it or fixed parts before one, was refused.~~ Done on ios-net (`programs/builders-of-stacks`, as Apple's).
110. ~~`P.Message<X>` of a protocol's typealias that takes types, through a type parameter.~~ Done on ios-net (`programs/aliases-of-protocols`, as Apple's).
111. ~~`(each P).self` in a type with `each P` was the type of a tuple, and `.0` of `(A, repeat each B)` without any `B` ended the run.~~ Done on ios-net (`programs/types-of-packs`, as Apple's). Left: whether Apple's takes `.0` of a tuple with a pack.
112. ~~A closure of several statements whose returns are `nil`, a case by its name and a value was refused, or got the type of the first.~~ Done on ios-net (`programs/returns-of-closures`, as Apple's). Left: a first `return []` or `[:]` without a type gets its type from the later ones here, and is `[Any]` on Apple's; Apple's refuses 13 more forms that are taken here.
113. ~~A framer of one's own (`NWProtocolFramer`).~~ Done on ios-net (`programs/framers`): what is asked and when is as Apple's but for the order between two queues, and how TCP cuts what is sent at once.
114. ~~Text records, services and endpoints were written and compared in our own way.~~ Done on ios-net (`programs/services-near`), measured but for the order of dictionaries.
115. ~~`NWListener` with TLS, certificates and keys of one's own on both sides.~~ Done on ios-net (`programs/tls-serve`, `programs/certificate-files`). Works against openssl both ways, with TLS 1.2 and 1.3; which error each end hears is as Apple's (`tls-serve-3`, no line differs). Left: TLS for datagrams, resuming.
116. ~~RC2 in CommonCrypto, and in old files of keys.~~ Done on ios-net (`programs/rc2`), equal to openssl's.
117. Known and left: a result builder's attribute is taken where the parameter that it is given doesn't meet what the builder asks for (`func top<A>(@B<A> _ b: …)` with `struct B<A: P>`); Apple's says "type 'A' does not conform to protocol 'P'".
118. ~~CFNetwork's messages, hosts, sockets and proxies, streams on a socket of one's own, `.becomeStream`, `captureStreams()`, and the challenges of a `URLProtocol`.~~ Done on ios-net (`programs/cf-network`, `programs/messages-by-hand`, `programs/turns-of-answers`), as Apple's but for the order of the fields of a message, which is that of a hash there. What hangs on Apple's (a blocking read of captured streams) doesn't here.
119. ~~CryptoKit of iOS 26: `SHA3_256/384/512`, `MLKEM768/1024`, `XWingMLKEM768X25519`, `MLDSA65/87`, HPKE with X-Wing, the Secure Enclave's forms with an access control.~~ Done on ios-net (`programs/quantum-keys`): equal to OpenSSL 3.5's both ways; which error a wrong size gives is as Apple's (`quantum-2`) but for public keys, which are asked (`quantum-3`). The sums are in Kova (`src/crypt/{sponge,kem,dsa}.kova`).
120. ~~`sec_protocol_options_set_peer_authentication_optional` was there.~~ Apple's has it for the Mac only: refused now.
121. ~~`connectionProxyDictionary` was taken and not heard; `ProxyConfiguration` was a name only.~~ Done on ios-net (`programs/proxies`): of the web, tunnels, SOCKS 4a and 5, with a login, for an `NWConnection` too; as Apple's (`proxies`, `proxies-2`) but for the order of what two do at once, and for an answer of a tunnel in HTTP/1.0 that then closes (310 there, −9816 here). `unready`: proxies over TLS, relays, oblivious HTTP, scripts that choose one.
122. ~~A login given to one server went to the next one too, to which it sends on.~~ Done on ios-net (`programs/login-at-home`).
123. ~~The last bytes of a connection and its end were two segments: under load who received heard of the end by itself.~~ Done on ios-net (`programs/nw-tcp`): they go out together. Before 2 of 180 runs under load, after 0 of 180; that the system hands the second segment over later is the likely reason and not proven.
124. ~~A download heard of its first bytes before the page heard that its navigation had become one.~~ Done on ios-net (`WebTests/filesOutOfPages`).
125. ~~`TXTRecordDecoder`, the numbers of `dataTransferReport()`, what a builder's parameters come to.~~ Done on ios-net (`programs/text-decoder`, as Apple's).
126. ~~`NSURLConnection` and its delegates.~~ Done on ios-net (`programs/url-connection`): 189 of 190 lines as Apple's.
127. `MLKEM768.OneTimePrivateKey` and the like are of iOS 27 on Apple's; here a program for iOS 26 may use them without asking.
128. An own function named `print` with `Any...` is not chosen by Apple's for exactly three arguments (Swift's own `print(_:separator:terminator:)` takes them as what it prints, and goes to the standard output). Here the module's own is taken always. Left: it only matters to who writes one.
129. ~~An upload that was cut off ended with an error; its resume data were not understood.~~ Done on ios-net (`programs/upload-again`): it asks how much is there and goes on by itself. Not measured: how often.
130. ~~The rights of LocalAuthentication (`LARight`, `LASecret`, `LAPersistedRight`).~~ Done on ios-net (`programs/rights`), as Apple's. `evaluatePolicy` with the code is `unready` until it is measured (`la-2`).
131. ~~`Data(contentsOf:)` and `String(contentsOf:)` of an address of http were refused.~~ Done on ios-net (`programs/read-from-addresses`), as Apple's. Left: what `String.write(to:)` of such an address says, and `ftp:`.
132. ~~Of a `NetworkConnection` that nobody takes, or whose other end went, nobody heard as on Apple's.~~ Done on ios-net (`programs/network-ends`).
133. ~~An app's plain `http:` went through, whatever its Info.plist says (App Transport Security).~~ Done on ios-net: refused with −1022 as Apple's (`ats`, `ats-2`), with its exceptions, near names and addresses, for WebSockets too (`programs/transport-rules`, `programs/transport-strict`). Only where there is a bundle identifier. Pages of a web view have their own rules on ios-web; what Apple's do is asked (`ats-web`, `ats-web-2`).
134. ~~A request that lost its connection was sent again only when the connection had been used before.~~ Done on ios-net (`programs/asked-again`, as Apple's): GET and HEAD go three times in all, others once.
135. ~~`mailto:`, `data:` and the like that had been an `NSURL` or in a `URLRequest` still had a path.~~ Done on ios-net (`programs/asked-again`, as Apple's): they lose it, and their question.
136. The fields of a request go in the order of a hash table of Apple's. Here a table of what was measured (`field-order`): what few fields there are come as there, of many some don't.
137. ~~A file's number was used after its close.~~ Done on ios-net (`programs/numbers-stay`): who waited in `read`, `recv` or `accept` while another closed the file read from, or took in for, whoever got the number next (a close now wakes who waits for the file, as Apple's does, and `poll`, sources, handles and streams never hear of who gets the number); an `NWConnection`, its TLS and its `NWProtocolTCP.Metadata` kept the number; what was known of a socket that a `FileHandle` or a stream closed stayed for the next one. Nothing was closed twice. `BLINKRUN_FILES=1` says so aloud from now on (`ios/DESIGN.md`).
138. ~~`read` of a socket in the file system that isn't connected, or listens, said `EINVAL`, and `connect` to one whose line is full `EAGAIN`.~~ Done on ios-net (`programs/numbers-stay`): `ENOTCONN` and `ECONNREFUSED`. Measured since, with what sockets in the file system, pairs and datagrams say besides (`programs/sockets-by-name`, as Apple's). `read` and `write` of a `kqueue` say `ENXIO`.
139. ~~Parts of one message, `batch`, priorities, antecedents and a last part without content of an `NWConnection` went otherwise than on Apple's.~~ Done on ios-net (`programs/nw-contexts`, as Apple's).
140. ~~What two requests are equal by, `NSURLRequest` and `CachedURLResponse` in an archive, settings that few hear.~~ Done on ios-net (`programs/url-settings`, as Apple's; `SILENT.txt` has the settings that nothing comes of there either).
141. ~~NetworkExtension was a handful of names.~~ Done on ios-net: everything that an app sets up is told, copied, compared, archived and refused as on a phone without the entitlement (`extension-3`, `extension-4`). Not measured: what `ios/modules/GUESSES.md` has (`extension-5`). What a provider itself does with packets and flows is `unready`.
142. ~~`DispatchSource.makeFileSystemObjectSource` and kevent's `EVFILT_VNODE` weren't there.~~ Done on ios-net over inotify (`programs/files-watched`). Not measured: which of `write`, `extend`, `attrib` comes of cutting a file short, and what a folder hears besides (`watching`). `funlock` and `revoke` never come.
143. ~~Of the `sec_protocol_…` functions about twenty were missing, and `URLProtectionSpace.distinguishedNames` was always nil.~~ Done on ios-net (`programs/tls-told`); secrets made from a connection equal openssl's (`-keymatexport`) in TLS 1.2 and 1.3. Not measured: the form of the public key, the suites of each group, what the first message has for each option (`tls-metadata`). Left: choosing a shared key by a hint.
144. ~~A `URLCredentialStorage` of one's own kept credentials, none of them was the default, spaces were told apart by the case of their host, and `NSURLCredentialStorageRemoveSynchronizableCredentials` was missing.~~ Done on ios-net (`programs/credentials`, `programs/credentials-of-spaces`, both with Apple's output; asked of an app without a signature, where nothing permanent can be kept). Left: a permanent one is kept in memory and isn't seen in the keychain.
145. ~~`NWConnectionGroup` and `NWMulticastGroup` weren't there.~~ Done on ios-net (`programs/groups`), from the documentation. Not measured, as a group on a real network isn't ours to join: the errors, what is heard of one's own messages, from which port it is sent. `NWMultiplexGroup` can be made and says `unready` when it is started (QUIC).
146. ~~Of `extension Array where Element == Int` and `extension Array where Element: P` the second was meant, or whichever had more conditions: a type that is said goes before what it conforms to.~~ Done on ios-net (`programs/members-by-constraint`; Apple's answer is asked for, `particular`).
147. ~~What is in an `any P<X>`, where `X` is a type parameter, had no layout when the function was made for an `Int`.~~ Done on ios-net (the same program).
148. ~~`struct A<Item> where Item.ID: P { typealias Item = Item }`: "type alias 'Item' references itself".~~ Done on ios-net (the same program).
149. ~~`#warning("…")` and `#error("…")` were "no macro named".~~ Done on ios-net (the same program, `programs/refused/told-by-the-program`).
150. ~~A session had more connections to a server than `httpMaximumConnectionsPerHost` says, up to hundreds: who came while another waited took the connection that had been left for that one, and both had a place from then on.~~ Done on ios-net (`programs/net-crowd`, 66 at once before for a limit of 1); found by swifter's own tests.
151. ~~A pointer to bytes of no type, or to numbers with the other sign, went to C's functions but not to Objective-C's methods (`stream.write(p.baseAddress!, maxLength: n)`).~~ Done on ios-net (`programs/pointers-of-objc`, `programs/refused/pointers-of-swift`); found by Alamofire's own tests, as the two that follow.
152. ~~`extension Theirs: Equatable {}` with a `==` beside it: one was made up, and that was refused as it isn't the file of the type.~~ Done on ios-net (`programs/own-operators`).
153. ~~A session didn't hold a task that nobody had resumed: with only a `weak` variable it was gone, and `invalidateAndCancel()` left it suspended.~~ Done on ios-net (`programs/tasks-held`; the rest of it is asked of Apple, `held`).
154. ~~An argument that is `@isolated(any)` was taken for one whose type was wiped out: two marks of a function's type had the same bit, and a closure for it got no types.~~ Done on ios-net (`programs/handlers-of-any-actor`).
155. ~~`NetworkConnection(to:) { QUIC(alpn:) }`: "type 'QUIC' does not conform to protocol 'OneToOneProtocol'"; `NWParameters.quic`, `.applicationService` and `NWEndpoint(copying:newPort:)` weren't there or said other words.~~ Done on ios-net (`programs/network-values`, Apple's output). To ask an `NWProtocolQUIC.Options` for a limit that nobody has set ends the program on a phone too: it is the largest `UInt64`, and the property an `Int`.
156. ~~Nothing of Network's C functions (`nw_connection_create`, 423 of them) was there.~~ Done on ios-net (`ios/modules/Network/C.swift`; `programs/network-values`, what goes over the net is asked, `nw-c`). Left: the Wi-Fi Aware ones, a listener of a connection's streams (QUIC), fields of a relay's hop. Apple's `nw_content_context_set_relative_priority(x, 0.7)` reads back 0.5: not copied until it is known why.
157. ~~A connection to `ws://127.0.0.1` with `requiredInterfaceType = .loopback` waited for the network first.~~ Done on ios-net; `getservbyname` and `getservbyport` were missing.
158. ~~A result builder's `for`, and `Set([…])`-like conversions, called a package's own `append(_:)` or `init(_:)` where the standard library's was meant.~~ Done on ios-net (`programs/own-append`); found by swift-certificates' own tests.
159. ~~Inside a `defer` of an async function the function that waits was chosen over the one that doesn't.~~ Done on ios-net (`programs/passed-on`, asked of Apple as `any-value`, as the four that follow); found by swift-nio's own tests, as these.
160. ~~`case .success():` of a `Result<Void, _>`: "nothing says how this is compared".~~ Done on ios-net (the same program).
161. ~~A parameter `F.Type` of a function `where F == any Error` took `CancellationError.self`.~~ Done on ios-net (the same program). Left: `q((any Error).self)` may mean the free one here where Apple's means the fixed one.
162. ~~`guard case let Part.head(h) = (try c.read())!`, where only the pattern says what is read, was refused.~~ Done on ios-net (the same program); found by swift-nio-extras' own tests.
163. ~~A function that gives a `T?` and stands for one that gives a `T??` made `.some(nil)` of `nil`.~~ Done on ios-net (the same program).
164. ~~`NSNumber(value: true)` was no object that was there before: `n === kCFBooleanTrue` was false.~~ Done on ios-net (`programs/one-true`); found by swift-openapi-runtime's own tests.
165. ~~`Thread.current` and `pthread_self()` were the task's own where an actor's own executor runs it on a thread of its.~~ Done on ios-net (`programs/thread-of-executor`); found by swift-nio's own tests.
166. ~~`O_ASYNC` of a socket was forgotten.~~ Done on ios-net (`programs/flags-of-socket`).
167. ~~A type that became a pointer (`unsafeBitCast(T.self, to: UnsafeRawPointer.self)`) was what is kept of it here, which nobody who reads it knows: swift-case-paths, and with it The Composable Architecture, took no enum for one. `@_silgen_name("swift_getTypeByMangledNameInContext")` and its like had no body.~~ Done on ios-net (`ios/lib/Swift/Metadata.swift`, `programs/types-from-memory`; asked of Apple, `type-memory`). Left: the descriptors of protocols and of a function's global actor, witness tables in the arguments of generic types, a descriptor that all types of one generic share.
