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

10. What becomes an `any Error` isn't asked for the error within it (`_getEmbeddedNSError`, as Apple's has it), so that an error can't print both as its type does and as an `NSError`. Foundation's print as the second, which is what is caught:

   ```swift
   import Foundation
   print(URLError(.timedOut))                 // `URLError(_nsError: Error Domain=NSURLErrorDomain Code=-1001 "(null)")` on a Mac; here without what is around it
   do { throw URLError(.timedOut) } catch { print(error) }   // `Error Domain=NSURLErrorDomain Code=-1001 "(null)"`, as here
   ```

11. ~~An initializer that may fail can't be taken with `!` by another of the same type~~ Done in 696839d.

12. A tuple of places with one behind `?`, which Swift refuses ("cannot assign to immutable expression of type 'Int?'"): instead of saying so, the compiler ends with `integer overflow` in `make/place.kova:118`:

   ```swift
   class A { var n = 0 }
   let a: A? = A()
   var k = 0
   (a?.n, k) = (1, 2)
   print(a!.n, k)
   ```

13. ~~A type and a function of one name, which Swift itself refuses but C's headers have (`kevent`, `stat`, `flock`).~~ Done in 3c1a16f.

14. ~~A place behind `?` of something that is only read, when a pointer is on the way.~~ Done in 24332ca.

15. Modules in C: a variable of each thread isn't ready (`cc/made.kova`, "not ready: the variable"). Each stack of ours is a thread, so each has to have its own. swift-nio keeps its event loop in two of them (`CNIOPosix`); `ios/lib/CNIOPosix` stands for that module meanwhile and can go when this works:

   ```c
   extern _Thread_local unsigned long mine;   /* and in the .c: _Thread_local unsigned long mine; */
   static inline unsigned long get_mine(void) { return mine; }
   ```

16. ~~Modules in C: `int_least8_t` and the others like it aren't known to the importer.~~ Done in 3c1a16f.

17. Something Swift refuses is taken, and the program falls when it runs: a function with parameters that may be nil, given to a `@convention(c)` whose parameters may not ("C function pointer signature … is not compatible with expected type" on a Mac; here the call ends with "the program has read or written at 18", in `(convert)`):

   ```swift
   func take(_ a: UnsafePointer<CChar>!, _ n: Int32) -> Int32 { return Int32(a[0]) + n }
   let c: @convention(c) (UnsafePointer<CChar>, Int32) -> Int32 = take
   print(c("B", 1))
   ```

18. ~~`_runtime(_multithreaded)` and `_runtime(_ObjC)` aren't true.~~ Done in 696839d.

19. Nothing says where a structure may begin or how it ends. C packs `kevent` and `mach_task_basic_info` (alignment 4, here 8) and `sockaddr_vm` (1, here 4); sizes and places of fields are Apple's (`programs/sys-shapes`), but a structure that has one of them after four bytes differs. (`@_layout` says it for the module of C and for Darwin's own; what C leaves empty at the end is nobody's now, and `print` and `Mirror` show what Apple's do: `programs/c-shown`.)

20. ~~Headers of C (`ios/lib/C/include`) have Linux's structures.~~ Done on ios-net: they have Apple's, with its numbers (`programs/c/apple-shapes`, `apple-numbers`), and so have the `pthread_…` of Darwin in Swift (`programs/c-locks`, `sys-pthread`).

21. ~~`AnyObject` isn't a single word.~~ Done in 696839d.

22. ~~Inside of an extension, what a refined protocol gives by default is taken before what the protocol asks for.~~ Done in 696839d.

23. ~~`x ?? .member` without `return`, whose result is an optional, gives nil when `x` is nil.~~ Done in 696839d.

24. There is no `Float16`, no `Float80` (which a simulator on x86-64 has; one on arm64 doesn't) and no `_Float16` in C. swift-numerics has all three, and swift-algorithms stands on it, so that no app with one of them compiles:

   ```swift
   let a: Float16 = 1.5
   print(a + 1, MemoryLayout<Float16>.size, Float16.greatestFiniteMagnitude)   // 2.5 2 65504.0
   ```

25. ~~A member type of a concrete type as a value (`[Int].Element.self`) has no layout; as a generic argument (`MemoryLayout<[Int].Element>`) it is right.~~ Done in 24332ca.

26. A variable of C that is called as its structure (`struct shared { int turn; }; extern struct shared shared;`) is only the type in Swift: `shared.turn` says "`shared.Type` has no member `turn`".

27. ~~A property of a class with `get` and `_modify` can't be set or changed where Foundation is imported: "`value` has no place in `Box`". Without Foundation (or with only Darwin or Dispatch), and in a structure, it is right. swift-nio ends an event loop group that way, in any app that imports SwiftUI or Testing.~~ Done in bcfec0d.

28. A key path whose type is written with the module Darwin: "there is no type `Darwin` here". With Swift, Foundation or Dispatch it is right, and so is `Darwin.timeval` everywhere else.

   ```swift
   import Darwin
   print(\Darwin.timeval.tv_sec)
   ```

29. A function of two parameters, kept in a name, can't be handed to who calls one of a single pair: "`Optional<([String], Int)>` can't be called". A closure written there is right.

   ```swift
   func find(_ fits: (String, Int) -> Bool) -> Int? { return [("a", 1), ("b", 2)].first(where: fits)?.1 }
   print(find { name, _ in name == "b" } as Any)   // Optional(2)
   ```

30. The `deinit` of a structure that isn't `Copyable` is never called. What is counted in it is let go as it should be, so that `Atomic` and `Mutex` (`ios/lib/Synchronization`) hold an object each; on Apple's they are the value itself (`MemoryLayout<Atomic<UInt8>>.size` is 1 there and 8 here), which would ask for `@_rawLayout`, that is for a structure whose place doesn't move.

   ```swift
   struct One: ~Copyable { let n: Int; deinit { print("gone", n) } }
   func go() { let a = One(n: 1); print(a.n) }
   go()   // 1, then gone 1
   ```

31. An associated type that is only known from what a function gives isn't a member of the type in an expression: "`S.Type` has no member `A`". With a `typealias` it is right.

   ```swift
   protocol P { associatedtype A; static func f() -> A }
   struct S: P { static func f() -> Int { 1 } }
   print(S.A.self)   // Int
   ```

32. What a type answers for an associated type is kept by its name, without the protocol. Two modules that each give `Int` a `T`, for a protocol of their own, get each other's. swift-atomics and Synchronization do that with `AtomicRepresentation`; ours has another name inside because of it.

   ```swift
   // module A
   public protocol P { associatedtype T; static func p() -> T }
   extension Int: P { public struct T {}; public static func p() -> T { T() } }
   // module B
   public protocol Q { associatedtype T; static func q() -> T }
   extension Int: Q { public typealias T = Bool; public static func q() -> Bool { true } }
   // the program
   import A
   import B
   func first<X: P>(_ x: X) -> X.T { return X.p() }
   func second<X: Q>(_ x: X) -> X.T { return X.q() }
   print(first(1), second(1))   // T() true; here "`Int` has no `p`"
   ```
