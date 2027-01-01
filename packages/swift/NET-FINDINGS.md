# What the compiler gets wrong, found while writing the network

The shortest program for each, and what it does now. Apple's Swift 6.4 takes all of them but those of 12 and 17, which it refuses.

1. `+` between two choices of array literals has no type, and in a function's body the compiler never comes back:

   ```swift
   let a = true, b = false
   let t = (a ? [28] : []) + (b ? [1] : [])   // no `+` for these types
   func f(_ a: Bool, _ b: Bool) -> [Int] { let t = (a ? [28] : []) + (b ? [1] : []); return t }
   print(f(true, true))                       // goes on for ever
   ```

2. Two `String?` given as pointers in one call are both the last one's bytes (`String` is fine, and so is one alone):

   ```swift
   func f(_ p: UnsafePointer<CChar>!, _ q: UnsafePointer<CChar>!) { print(String(cString: p), String(cString: q)) }
   func g(_ s: String?, _ t: String?) { f(s, t) }
   g("a", "b")                                // prints `b b`
   ```

3. ~~A member taken into a closure by its name alone, `[file]` for `[file = self.file]`, isn't found; the program goes on without it~~ (right since 389c603):

   ```swift
   class A { var file = 3; func f() -> () -> Int { return { [weak self, file] in file + (self == nil ? 0 : 1) } } }
   let a = A()
   print(a.f()())                             // `nothing is known of file`, and 1 instead of 4
   ```

4. One `+` chain with a choice of two choices in it isn't understood: the compiler never comes back:

   ```swift
   func say(_ b: [UInt8]) -> [UInt8] { [1] + (b.count < 126 ? [UInt8(b.count)] : b.count < 65536 ? [126, UInt8(b.count >> 8)] : [127] + (0..<8).map { UInt8($0) }) + b }
   print(say([1, 2]))                         // nothing, for ever
   ```

5. ~~An optional tuple seen as `Any` is its first part only~~ (right since 389c603):

   ```swift
   func f() -> (a: Int, b: Bool)? { (7, true) }
   print(f() as Any)                          // `Optional(7)` for `Optional((a: 7, b: true))`
   ```

6. `prefix` of a `String` behind `?` with a literal after `??` is the one of any sequence, not the collection's:

   ```swift
   let s: String? = "abcdef"
   print(s?.prefix(3) ?? "nil")               // `PrefixSequence<String>(...)` for `abc`
   ```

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

14. A place behind `?` of something that is only read, when a pointer is on the way:

   ```swift
   struct S { var n = 0 }
   var all: [UnsafeMutablePointer<S>] = [.allocate(capacity: 1)]
   all[0].initialize(to: S())
   all.last?.pointee.n = 5                    // "`last` has no place in `Array<UnsafeMutablePointer<S>>`"
   print(all[0].pointee.n)                    // 5
   ```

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

19. Nothing says where a structure may begin or how it ends. C packs `kevent` and `mach_task_basic_info` (alignment 4, here 8) and `sockaddr_vm` (1, here 4); sizes and places of fields are Apple's (`programs/sys-shapes`), but a structure that has one of them after four bytes differs. What C leaves empty at the end is a private variable in ours (`timeval`, `dirent`, `sf_hdtr`), which `print` and `Mirror` show.

20. Headers of C (`ios/lib/C/include`): many structures are Linux's, so bytes that Swift fills and C reads, or the other way, are in other places. `struct stat` has Apple's 144 bytes and Linux's order of fields. By `sizeof`, Apple's and ours: `dirent` 1048/280, `flock` 24/32, `msghdr` 48/56, `cmsghdr` 12/16, `sockaddr_un` 106/110, `utsname` 1280/390, `sigaction` 16/152, `sigset_t` 4/128, `jmp_buf` 192/64, `dev_t` 4/8, `mode_t` 2/4, `nlink_t` 2/8, `suseconds_t` 4/8, `pthread_mutex_t` 64/40, `pthread_rwlock_t` 200/56, `pthread_attr_t` 64/56, `pthread_once_t` 16/4, `pthread_mutexattr_t` 16/4, `pthread_key_t` 8/4; `termios` and `passwd` aren't there. The `pthread_…` of Darwin in Swift are still smaller than Apple's (24, 8, 24, 8, 1 and 4 bytes) on purpose: they can only grow together with the headers, or to begin one that C made would write past its end.

21. ~~`AnyObject` isn't a single word.~~ Done in 696839d.

22. ~~Inside of an extension, what a refined protocol gives by default is taken before what the protocol asks for.~~ Done in 696839d.

23. ~~`x ?? .member` without `return`, whose result is an optional, gives nil when `x` is nil.~~ Done in 696839d.

24. There is no `Float16`, no `Float80` (which a simulator on x86-64 has; one on arm64 doesn't) and no `_Float16` in C. swift-numerics has all three, and swift-algorithms stands on it, so that no app with one of them compiles:

   ```swift
   let a: Float16 = 1.5
   print(a + 1, MemoryLayout<Float16>.size, Float16.greatestFiniteMagnitude)   // 2.5 2 65504.0
   ```
