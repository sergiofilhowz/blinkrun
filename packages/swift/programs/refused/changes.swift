// What can't change doesn't: a `let`, what can only be read or is set by others only, and what is a part of it
let a = 1
a = 2 // refused
struct S { let x = 1; var y: Int { 1 }; private(set) var z = 1; subscript(i: Int) -> Int { 1 }; func f() { z = 2 }; mutating func g() { z = 2; x = 3; y = 1 } } // refused
var s = S(); s.x = 2; s.y = 3; s[1] = 2; s.z = 4 // refused
let t = S(); t.z = 1 // refused
func h(_ p: Int) { p = 2 } // refused
struct Q { private(set) var z = 1; nonisolated(unsafe) static private(set) var w = 1 }
var q = Q(); q.z = 2; q.z += 1; Q.w = 2 // refused
for i in 0..<2 { i = 1 } // refused
if let b = Optional(1) { b = 2 } // refused
class C { let k = 1; private(set) var l = 2 }
let c = C(); c.k = 2; c.l = 3 // refused
func inc(_ x: inout Int) {}
inc(&a); inc(&c.k); inc(&s.y); inc(&t.z) // refused
let cl = { (x: Int) in x = 1 } // refused
(s.y, a) = (1, 2) // refused
t.g() // refused
extension C { func m() { l = 3; self.k = 3 } } // refused
