# What the compiler gets wrong, found while writing JavaScriptCore

The shortest program for each, and what it does now. Apple's Swift 6.4.4 takes all of them.

1. What an `init!` gives isn't unwrapped where a value is needed. JavaScriptCore is full of them: `JSValue(object: 1, in: context).toString()`, or a `JSContext()` given to who takes a `JSContext`:

   ```swift
   final class N { let x = 1; init!() {} }
   print(N().x)                               // `Optional<N>` has no member `x`
   func take(_ n: N) -> Int { n.x }
   print(take(N()))                           // `Optional<N>` isn't `N`
   func f(_ n: N?) -> N { n ?? N() }          // the same
   ```

2. `a?.b ?? c` with two `Any.Type`, in a function that is generic, is an `Any?` and not an `Any.Type`:

   ```swift
   protocol P { static var inner: Any.Type { get } }
   extension Optional: P { static var inner: Any.Type { Wrapped.self } }
   func g<A>(_ a: A.Type) { let inner = (A.self as? any P.Type)?.inner ?? A.self; print(inner == Int.self) }
   g(Int?.self)                               // no `==` takes `Optional<Any>`, `Int.Type`; `let inner: Any.Type = …` helps
   ```

3. `[:]` and `[]` for an `Any!` have no type. They are `[AnyHashable: Any]` and `[Any]`:

   ```swift
   func show(_ x: Any!) -> String { "\(x!)" }
   print(show([:]), show([]))                 // `$0` has no layout; on a Mac `[:] []`
   ```

4. A class that Objective-C doesn't know can't be an `AnyObject`:

   ```swift
   class K {}
   let c = K.self as AnyObject                // Could not cast value to that type
   print(c as? K.Type as Any)                 // on a Mac Optional(K)
   ```

5. `@objc(Name)` before a class doesn't name it: `NSStringFromClass` says `main.One`, on a Mac `Other`. Scripts see that name too.

   ```swift
   import Foundation
   @objc(Other) class One: NSObject {}
   print(NSStringFromClass(One.self))
   ```

6. Nothing remembers that a function is a `@convention(block)` one: `type(of:)` says `(Int) -> Int`. So a closure of Swift that somebody gives to a script without `@convention(block)` can be called with us; with Apple it is an object that says nothing of itself, and calling it a `TypeError`. A test that relies on that passes here and not there.

   ```swift
   let plain = { (a: Int) -> Int in a + 1 }
   let block: @convention(block) (Int) -> Int = { $0 + 1 }
   print(type(of: block), type(of: plain))    // on a Mac @convention(block) (Int) -> Int (Int) -> Int
   ```

7. A literal of a list that stands in an expectation which fails is gone when what both sides were is told. The test ends there, and nobody reads what was wrong (`ios test`):

   ```swift
   import Testing
   struct Lists {
       @Test func ints() { let all = [2, 1]; #expect(all == [1, 3]) }   // nothing answers `count` (make::Qk.Getter) for what is at 0
   }                                                                    // with `let b = [1, 3]; #expect(all == b)` it is told
   ```
