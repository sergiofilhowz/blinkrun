// What key paths print as, what two of them compare as, and which class one is of that is made of two; what it prints is the Mac's, but for `a == c`, which is left out.
import Foundation
struct E { var n: N?; var m = [1, 2]; var t = (1, "b"); var twice: Int { m.count * 2 }; var both: Int { get { m[0] } set { m[0] = newValue } }; static var s = 1; subscript(i: Int) -> Int { m[i] }; subscript(name s: String, of k: Int) -> String { s }; lazy var l = 5; let c = 1; private(set) var v = 1; final class N { var e: E; var o: Int? = 5; var s = "a"; var z: String { s }; init(_ e: E) { self.e = e } } }
@Observable final class Seen { var n = 1; let c = 2 }
class Base { var b = 1; var w: Int { 1 } }; class Derived: Base { var d = 1; override var w: Int { 2 } }
func clean(_ s: Any) -> String { var t = "\(s)"; while let r = t.range(of: "0x[0-9a-f]+", options: .regularExpression) { t.replaceSubrange(r, with: "PLACE") }; return t }
func p1() {
    for p in [\E.n, \E.m, \E.t, \E.twice, \E.both, \E.c, \E.v, \E.self, \E.t.0, \E.t.1, \E.t.1.count, \E.m.count, \E.m.first, \E.m.first!, \E.m[0], \E[0], \E[name: "a", of: 2], \E.m[1...2], \E.n?.s, \E.n?.o, \E.n?.e.n, \E.n!.s, \E.n?.z, \E.n?.s.count, \E.n!, \E.n!.o!, \E.n?.e.n?.s] as [PartialKeyPath<E>] { print(clean(p)) }
    for p in [\[Int].count, \[Int].[0], \[String: Int].["a"], \String.count, \String?.?.count, \String?.!.count, \Int?.hashValue, \Int?.self, \(Int, a: String).0, \(Int, a: String).a, \Seen.n, \Seen.c, \Base.b, \Base.w, \Derived.b, \Derived.d, \Derived.w, \Date.timeIntervalSince1970, \URL.path, \CGPoint.x, \CGRect.size.width] as [AnyKeyPath] { print(clean(p)) }
}
func p2() {
    let a = \E.n?.s, b = a.appending(path: \.?.count), c = (\E.n).appending(path: \.?.s), d = (\E.n).appending(path: \.!.s), e = (\E.m).appending(path: \.[0]), f: KeyPath<E, Int> = \.m[1]
    print(clean(a), clean(b), clean(c), clean(d), clean(e), clean(f)); print(d == \E.n!.s, e == \E.m[0], f == \E.m[1], f == \E.m[0], e.hashValue == (\E.m[0]).hashValue)
    print(type(of: a), type(of: b), type(of: d), type(of: e), type(of: \E.twice), type(of: \E.both), type(of: \E.c), type(of: \E.v), type(of: \Seen.c), type(of: \Derived.w))
    print(type(of: a).rootType, type(of: a).valueType, String(reflecting: a).hasPrefix("\\"), clean(String(reflecting: a)))
    print((a as AnyKeyPath).appending(path: \String?.?.count).map(clean) as Any, (\E.m as AnyKeyPath).appending(path: \String.count) as Any, (\E.m as PartialKeyPath<E>).appending(path: \[Int].count).map(clean) as Any)
    var x = E(); x.n = .init(E()); print(x[keyPath: a] as Any, x[keyPath: b] as Any, x[keyPath: d], x[keyPath: \.self].c, [S()].map(\.a!), [S().a].map(\.!.count), [S().a].map(\.?.count), [x].map(\.t.1), [x].map(\.[1]), [x].map(\.m[0]), x[keyPath: \E.twice as AnyKeyPath] as Any, x[keyPath: \E.twice as PartialKeyPath<E>])
    print(MemoryLayout<E>.offset(of: \.m) as Any, MemoryLayout<E>.offset(of: \.twice) as Any, MemoryLayout<E>.offset(of: \.t.1) as Any, MemoryLayout<E>.offset(of: \.self) as Any)
}
struct S { var a: String? = "b" }
func go() { p1(); p2() }
go()
