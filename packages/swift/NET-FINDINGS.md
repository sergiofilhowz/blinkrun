# What the compiler gets wrong, found while writing the network

The shortest program for each, and what it does now. Apple's Swift 6.4 takes all of them.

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
