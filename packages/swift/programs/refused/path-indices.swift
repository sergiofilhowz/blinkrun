// What a key path has for an index is kept and compared: it has to be `Hashable`
struct N { let x = 1 }
enum E { case a, b }
class C {}
struct A {
    subscript(n: N) -> Int { n.x }
    subscript(i: Int, s: String) -> Int { i }
    subscript(i: Int, n: N) -> Int { i }
    subscript(f f: () -> Int) -> Int { f() }
    subscript<T>(g g: T) -> Int { 1 }
    subscript(o o: Int?) -> Int { 1 }
    subscript(c c: C) -> Int { 1 }
    subscript(t t: (Int, Int)) -> Int { 1 }
    subscript(e e: E) -> Int { 1 }
    subscript(l l: [N]) -> Int { 1 }
}
func any<T>(_ t: T) { _ = \A.[g: t] } // refused
func one<T: Hashable>(_ t: T) { _ = \A.[g: t] }
let n = N(), i = 2
_ = \A.[n] // refused
_ = \A.[i, "a"]
_ = \A.[i, n] // refused
_ = \A.[f: { 1 }] // refused
_ = \A.[o: nil]
_ = \A.[o: 2]
_ = \A.[c: C()] // refused
_ = \A.[t: (1, 2)] // refused
_ = \A.[e: .a]
_ = \A.[l: [n]] // refused
_ = \[Int].[0]
_ = \[String: Int].["a", default: 0]
_ = [A()].map(\.[n]) // refused
let a = 1
_ = a<-5 // refused
_ = a < -5
