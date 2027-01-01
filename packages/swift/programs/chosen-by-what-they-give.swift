// Functions of one name that differ in what they give, in what they ask of a type, and in what follows from their types
func mp<R, V>(_ k: WritableKeyPath<R, V>) -> (@escaping (inout V) -> Void) -> (inout R) -> Void {
    return { u in { r in u(&r[keyPath: k]) } }
}
func mp<R, V>(_ k: ReferenceWritableKeyPath<R, V>) -> (@escaping (V) -> Void) -> (R) -> Void where V: AnyObject {
    return { u in { r in u(r[keyPath: k]) } }
}
func mp<R, V>(_ k: ReferenceWritableKeyPath<R, V>) -> (@escaping (inout V) -> Void) -> (R) -> Void {
    return { u in { r in u(&r[keyPath: k]) } }
}
struct P { var x = 1; var b = false }
final class C { var x = 1; var b = false }
let f = mp(\P.x)({ $0 += 1 })
var p = P(); f(&p); print(p.x)
let g = (mp(\C.b)) { $0 = !$0 }
let c = C(); g(c); print(c.b)
struct El { var n = 1 }
struct Ls: RandomAccessCollection { var a: [El]; var startIndex: Int { 0 }; var endIndex: Int { a.count }; subscript(i: Int) -> El { a[i] }
  init(_ x: [El]) { a = x }
  init<S: Sequence>(_ x: S) where S.Element == El { a = Array(x) } }
class Vis {
    func visit(_ n: El) -> El { El(n: n.n + 1) }
    func visit(_ n: Ls) -> Ls { n }
    func visit(_ n: El) -> [El] { [n] }
    func go(_ l: Ls) -> Ls { Ls(l.map { visit($0) }) }
    func see(_ l: Ls) -> [El] { l.flatMap { visit($0) } }
    func one(_ e: El) { let k: [El] = visit(e); print(k.count) }
}
print(Vis().go(Ls([El()])).a)
Vis().one(El())
func at<K, V>(_ d: [K: V], _ k: K) -> V? { d[k] }
func b<K>(_ d: Set<K>, _ k: K) -> Bool { d.contains(k) }
func c<K>(_ k: K) -> Set<K> { var s = Set<K>(); s.insert(k); return s }
struct Key<K: Hashable> { var k: K }
struct Two<A: Collection, B: Collection> where A.Element == B.Element { var a: A, b: B }
func d<K>(_ k: Key<K>) -> Int { [k.k: 1].count }
func e<X, Y>(_ t: Two<X, Y>) -> Int { t.a.count + t.b.count }
func both<X, Y>(_ t: Two<X, Y>?) -> [X.Element] where X.Element: Equatable { guard let t else { return [] }; return Array(t.a) + Array(t.b) }
func give<X>(_ t: (Key<X>) -> Void, _ x: X) { t(Key(k: x)); print(x == x) }
func s(_ k: Key<some Any>) { print(k.k == k.k) }
extension Array { func h<K>(_ t: Key<K>) where Element == Key<K> { print(contains { $0.k == t.k }) } }
extension Optional { func u<K>() -> Int where Wrapped == [K: Int] { self?.count ?? 0 } }
print(at([1: 2], 1) as Any, b([1], 1), c(3), d(Key(k: 2)), e(Two(a: [1], b: 2...3)), both(Two(a: [1], b: 2...3)))
give({ _ in }, 2); s(Key(k: 2)); [Key(k: 1)].h(Key(k: 1)); print(Optional([1: 2]).u())
