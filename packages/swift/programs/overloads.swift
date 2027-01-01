protocol P { func d(_ t: Int.Type) -> String; func d<T>(_ t: T.Type) -> String; func e(_ x: Int) -> String }
extension P { func d(_ t: Int.Type) -> String { "ext" }; func e(_ x: Int) -> String { "ext" } }
struct S: P { func d<T>(_ t: T.Type) -> String { "own" }; func e<T>(_ x: T) -> String { "own" } }
func f(_ p: any P) { print(p.d(Int.self), p.d(Bool.self), p.e(1)) }; f(S())
class B<K> { func d(_ t: String.Type, _ k: K) -> String { "b" }; func d(_ t: Int.Type, _ k: K) -> Int { 0 } }
protocol Pp { associatedtype Key; func d(_ t: String.Type, forKey: Key) -> String; func d(_ t: Int.Type, forKey: Key) -> Int }
final class C<C: Pp>: B<C.Key> { var c: C; init(_ c: C) { self.c = c }; override func d(_ t: String.Type, _ k: C.Key) -> String { c.d(t, forKey: k) }; override func d(_ t: Int.Type, _ k: C.Key) -> Int { c.d(t, forKey: k) } }
struct R: Pp { func d(_ t: String.Type, forKey: Int) -> String { "ok" }; func d(_ t: Int.Type, forKey: Int) -> Int { 1 } }
let b: B<Int> = C(R()); print(b.d(String.self, 1), b.d(Int.self, 1))
let u: UInt8 = 200; print(u <= .max / 10, u == 200, u > 100 * 1, UInt64(1) << 40 > .max / 1000, 1...3 ~= 2)
func sq(_ v: Any?...) -> Int { v.count }; print(sq(1, "a", nil), sq())
