// Closures that are called at once, that take a place, and whose literal the closure says more of
func add(_ a: Int, _ b: Int) throws -> Int { a + b }
struct Box { var v = [1, 2, 3]; mutating func all(_ n: Int, _ f: (Int, Int) throws -> Int) rethrows { if let i = v.firstIndex(of: 2) { try { $0 = try f($0, n) }(&v[i]) } } }
var b = Box(); try b.all(5) { try add($0, $1) }; print(b.v)
var v = [1, 2, 3]; ({ (x: inout Int) in x += 1 })(&v[0]); print(v)
let k: Int? = 2; if let k = k { { $0 += k }(&v[k]) }; print(v)
print({ $0 + $1 }(1, 2), { $0.count }("abc"))
let f = { (x: inout Int) in x += 1 }; var n = 1; f(&n); print(n, type(of: f))
let g = { (a: Int, x: inout [Int]) -> Int in x.append(a); return x.count }; var l = [1]; print(g(5, &l), l, [1, 2, 3].reduce(into: 0) { $0 += $1 })
func run(_ h: (inout Int) -> Void) { var x = 4; h(&x); print(x) }; run(f); run { $0 *= 2 }
let bytes: [UInt8] = [1, 2, 200, 100]
let a1 = bytes.reduce(0) { $0 + UInt16($1) }; print(a1, type(of: a1))
let a2 = bytes.reduce(0) { $0 ^ $1 }; print(a2, type(of: a2))
let a3 = bytes.reduce(into: 0) { $0 ^= $1 }; print(a3, type(of: a3))
let a4 = bytes.reduce(into: 0) { $0 += Double($1) }; print(a4, type(of: a4))
print(bytes.reduce(0) { $0 | $1 } == 0, zip(bytes, bytes).reduce(into: 0) { $0 |= $1.0 ^ $1.1 } == 0)
let a6 = bytes.reduce(0, { a, x in a &+ x }); print(a6, type(of: a6))
func same<L: Collection, R: Collection>(_ l: L, _ r: R) -> Bool where L.Element == UInt8, R.Element == UInt8 {
    return zip(l, r).reduce(into: 0) { $0 |= $1.0 ^ $1.1 } == 0
}
print(same([1, 2], [1, 2] as [UInt8]), same([1, 2], [1, 3] as [UInt8]))
print(bytes.reduce(0) { max($0, $1) } + 1, 1 + bytes.reduce(0) { $0 + Double($1) }, bytes.map { Int($0) }.reduce(0) { $0 + $1 } == 303, bytes.reduce(0) { $0 + Int($1) } > 300)
// `Outer.Name(…)` inside of `Name` is any of them, and `Name(…)` is this one
enum M { struct P<R> { var n: Int; init(name: Int) { n = name } }; struct A {}; struct B {} }
extension M.P where R == M.A { func other() -> M.P<M.B> { let k = n + 1; return M.P(name: k) }; func same() -> M.P<M.A> { .init(name: 3) } }
print(M.P<M.A>(name: 2).other(), M.P<M.A>(name: 2).same()); struct Q<R> { var r: R; func own() -> Any.Type { type(of: Q(r: r)) } }; print(Q(r: 1).own())
// What a closure writes that it gives is what it gives, whatever that becomes
let any: Any = { () -> Int in let x = 1; return x }(); let shown: CustomStringConvertible = { (x: Int) -> Int in x }(2); print(any, shown)
let held: [String: Any] = ["a": 1, "b": { () -> [Int] in var s = [1]; s.append(2); return s }()]; print(held["a"]!, held["b"]!, [2, { () -> String in "s" }()] as [Any])
let maybe: Double? = { () -> Double in 1 }(); print(maybe!)
