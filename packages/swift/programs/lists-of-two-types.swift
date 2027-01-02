// What one type is where two lists, or what is in one, are of two
import Foundation
infix operator |+|
func |+| <K, V>(_ l: [K: V], _ r: [K: V]) -> [K: V] { print("\(V.self)"); return l.merging(r) { $1 } }
func joined<V>(_ l: [V], _ r: [V]) -> [V] { print("\(V.self)"); return l + r }
func many(_ a: Any...) -> String { "\(a.count) \(a.map { "\(type(of: $0))" })" }
struct Told<T> {
    func resolve(_ value: T?, _ error: Error?) { print("maybe \(T.self)") }
    func resolve(_ value: T, _ error: Error?) { print("plain \(T.self)") }
}
func given<T>(_ f: (Told<T>) -> Void) { f(Told()) }
func listsOfTwoTypes(_ yes: Bool) {
    let a = ["a": "b"], b: [String: Any] = ["c": 1], x = 2.5
    print("\((a |+| b).count) \((b |+| a).count)")
    let e: [String: Any] = a |+| a
    print("\(e.count)")
    let c = ["a"], d: [Any] = [1], o: [Int?] = [nil], p = [1]
    print("\(joined(c, d).count) \(joined(d, c).count) \(joined(o, p).count) \(joined(p, o).count)")
    let f = [yes ? 1 : 2, 2.5], g = [2.5, yes ? 1 : nil], h = [1, yes ? 2.5 : nil], i = [yes ? 1 : nil, x], j = ["a": yes ? 1 : nil, "b": 2.5]
    print("\(type(of: f)) \(type(of: g)) \(type(of: h)) \(type(of: i)) \(type(of: j))")
    print(many([1, "a"]), many([1, 2]), many([1, "a"], 2), many(["a": 1, "b": "c"]), many([1, "a"] as [Any]), many(d), many([1, nil]))
    given { t in t.resolve(nil as Int?, nil) }
    given { t in t.resolve(1, nil) }
}
listsOfTwoTypes(true)
