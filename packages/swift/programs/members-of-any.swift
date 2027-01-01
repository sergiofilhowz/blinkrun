// What was wrong once: each of these as a Mac answers it.
import Foundation
do {
    protocol P { associatedtype A; var a: A { get }; func b() -> A; func c() -> [A]; func d() -> (A, Int)?; static func make() -> Self }; struct S: P { var a = 7; func b() -> Int { 8 }; func c() -> [Int] { [a] }; func d() -> (Int, Int)? { (a, 1) }; static func make() -> S { S(a: 9) } }; let v: any P = S(); print(v.a, v.b(), v.c(), v.d() as Any, type(of: v.a), type(of: v).make().a)
}
do {
    protocol P { associatedtype A: CustomStringConvertible; var a: A { get set }; subscript(i: Int) -> A { get } }; class K: P { var a = "x"; subscript(i: Int) -> String { a + "\(i)" } }; let v: any P = K(); print(v.a.description, v[3], v.a)
}
do {
    struct I: Identifiable { var id = "x" }; let v: Any = I(); let w = (v as! any Identifiable).id; print(w, type(of: w), AnyHashable(w) == AnyHashable("x"))
}
do {
    let v: any Sequence<Int> = [1, 2]; var n = 0; for x in v { n += x }; print(n, v.reduce(0, +), v.map { $0 * 2 }, v.sorted())
}
do {
    enum E: Int { case a = 3 }; let v: any RawRepresentable = E.a; print(v.rawValue, (v as? any RawRepresentable<Int>)?.rawValue as Any)
}
do {
    let all: [any Identifiable] = [1].map { _ in struct Z: Identifiable { var id = 5 }; return Z() }; print(all.map { $0.id as! Int }, all.map { "\($0.id)" })
}
do {
    protocol P { associatedtype A = Int; var a: A? { get }; var f: () -> A { get } }; struct S: P { var a: Double? = 1.5; var f: () -> Double = { 2.5 } }; let v: any P = S(); print(v.a as Any, v.f())
}
do {
    let e: any Equatable = 3; func same<T: Equatable>(_ a: T, _ b: any Equatable) -> Bool { a == (b as? T) }; print(same(3, e), same("a", e)); let c: any Comparable = "b"; print(c)
}
do {
    let all: [any Sequence<Int>] = [[1, 2], Set([3]), 4...5]; var n = 0; for s in all { for x in s { n += x } }; print(n)
}
do {
    let s: any Sequence = ["a", "b"]; for x in s { print(x, x is String) }; print(Array(s as! [String]))
}
do {
    let s: any Sequence<(Int, String)> = zip([1], ["x"]); for (a, b) in s { print(a + 1, b + "y") }
}
do {
    protocol Q { associatedtype E: Equatable; var e: E { get } }; struct G: Q { var e = 4 }; func same(_ a: some Q, _ b: some Q) -> Bool { a.e as? Int == b.e as? Int }; let x: any Q = G(), y: any Q = G(); print(same(x, y), x.e)
}
