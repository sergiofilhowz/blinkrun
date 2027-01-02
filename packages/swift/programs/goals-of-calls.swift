// What the type of a generic call's result says of its own types, where its arguments may be taken as more
import Foundation
infix operator |+|
infix operator |-|
func |+| <K, V>(_ l: [K: V], _ r: [K: V]) -> [K: V] { said("\(V.self)"); return l.merging(r) { $1 } }
func |-| <V>(_ l: [V], _ r: [V]) -> [V] { said("\(V.self)"); return l + r }
nonisolated(unsafe) var heard: [String] = []
func said(_ s: String) { heard.append(s) }
func merged<K, V>(_ l: [K: V], _ r: [K: V]) -> [K: V] { said("\(V.self)"); return l.merging(r) { $1 } }
func twice<V>(_ l: [V]) -> [V] { said("\(V.self)"); return l + l }
func same<V>(_ l: V) -> V { said("\(V.self)"); return l }
func listed<V>(_ l: V...) -> [V] { said("\(V.self)"); return l }
func maybe<V>(_ l: V) -> V? { said("\(V.self)"); return l }
class Up {}; class Down: Up {}
struct Told<T> {
    init(_ value: T?) { said("maybe \(T.self)") }
    init(_ value: T) { said("plain \(T.self)") }
    init(both value: T?, _ n: Int) { said("maybe \(T.self)") }
    init(both value: T, _ n: Any) { said("plain \(T.self)") }
}
func takes(_ l: [String: Any]) -> Int { l.count }
func takesAll(_ l: [Any]) -> Int { l.count }
func goalsOfCalls() {
    let a = ["a": "b"], l = ["x"], d = Down(), ds = [Down()], n = [1]
    let e1: [String: Any] = a |+| a, e2: [String: Any] = merged(a, a), e3: [Any] = l |-| l, e4: [Any] = twice(l)
    print("\(e1.count + e2.count + e3.count + e4.count) \(heard)"); heard = []
    let f1: Any = same(1), f2: Any? = same(1), f3: Int? = same(1), f4: Up = same(d), f5: [Up] = twice(ds), f6: [Int?] = twice(n), f7: [Int?] = n |-| n, f8: [Any] = listed(1, 2), f9: Up? = maybe(d)
    print("\(f1) \(f2 as Any) \(f3 as Any) \(f4 === d) \(f5.count + f6.count + f7.count + f8.count) \(f9 === d) \(heard)"); heard = []
    print("\(takes(a |+| a) + takes(merged(a, a)) + takesAll(l |-| l) + takesAll(twice(l))) \(heard)"); heard = []
    func back() -> [String: Any] { a |+| a }
    func more() -> [Any] { return twice(l) }
    print("\(back().count + more().count) \(((a |+| a) as [String: Any]).count) \((twice(l) as [Any]).count) \(heard)"); heard = []
    var v: [String: Any] = a |+| ["c": "d"]
    v = a |+| a
    v = merged(a, ["c": "d"])
    print("\(v.count) \(heard)"); heard = []
    _ = Told(nil as Int?); _ = Told(1); _ = Told(both: nil as Int?, 1); _ = Told(1 as Int?)
    print("\(heard)")
}
goalsOfCalls()
