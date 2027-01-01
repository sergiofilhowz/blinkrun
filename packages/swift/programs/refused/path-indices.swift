// What a key path has for an index is kept and compared: all that the subscript takes has to be `Hashable`.
// Operators that are written together are one; an `init` as a value, where several take the same
import Foundation
struct N { let x = 1 }
enum E { case a, b }
enum F { case a(Int), b }
class C {}
struct G<T> { var t: T }
extension G: Equatable where T: Equatable {}
extension G: Hashable where T: Hashable {}
struct A {
  subscript(n: N) -> Int { n.x }
  subscript(i: Int, s: String) -> Int { i }
  subscript(i: Int, n: N) -> Int { i }
  subscript(f f: () -> Int) -> Int { f() }
  subscript<T>(g g: T) -> Int { 1 }
  subscript(o o: Int?) -> Int { 1 }
  subscript(p p: N?) -> Int { 1 }
  subscript(c c: C) -> Int { 1 }
  subscript(t t: (Int, Int)) -> Int { 1 }
  subscript(e e: E) -> Int { 1 }
  subscript(h h: F) -> Int { 1 }
  subscript(m m: Int.Type) -> Int { 1 }
  subscript(a a: Any) -> Int { 1 }
  subscript(y y: any Hashable) -> Int { 1 }
  subscript(z z: AnyHashable) -> Int { 1 }
  subscript(l l: [N]) -> Int { 1 }
  subscript(j j: G<Int>) -> Int { 1 }
  subscript(k k: G<N>) -> Int { 1 }
  subscript(v v: N...) -> Int { 1 }
  subscript(w w: Int...) -> Int { 1 }
  subscript(d d: Int, n: N = N()) -> Int { 1 }
  subscript(q q: NSObject) -> Int { 1 }
}
func t1<T>(_ t: T) { _ = \A.[g: t] } // refused
func t2<T: Hashable>(_ t: T) { _ = \A.[g: t] }
let n = N(), i = 2
_ = \A.[n] // refused
_ = \A.[i, "a"]
_ = \A.[i, n] // refused
_ = \A.[f: { 1 }] // refused
_ = \A.[o: nil]
_ = \A.[o: 2]
_ = \A.[p: nil] // refused
_ = \A.[c: C()] // refused
_ = \A.[t: (1, 2)] // refused
_ = \A.[e: .a]
_ = \A.[h: .b] // refused
_ = \A.[m: Int.self] // refused
_ = \A.[a: 1] // refused
_ = \A.[y: 1] // refused
_ = \A.[z: 1]
_ = \A.[l: [n]] // refused
_ = \A.[j: G(t: 1)]
_ = \A.[k: G(t: n)] // refused
_ = \A.[v: n] // refused
_ = \A.[w: 1]
_ = \A.[d: 1] // refused
_ = \A.[q: NSObject()]
_ = \[Int].[0]
_ = \[String: Int].["a", default: 0] // refused
_ = [A()].map(\.[n]) // refused
let a = 1, b = 2, yes = true, no = false
_ = a<-5 // refused
_ = a==-b // refused
_ = yes&&!no // refused
_ = a+-b // refused
_ = a*-b // refused
_ = a<b
_ = ["a b"].map(String.init) // refused
let _: [String] = ["a b"].map(String.init) // refused
let _: (String) -> String = String.init // refused
_ = ["a b"].map(Data.init) // refused
_ = ["a b"].map(Substring.init) // refused
_ = ["a b"].map(NSString.init)
_ = ["a b"].compactMap(URL.init)
_ = [1].map(NSNumber.init)
