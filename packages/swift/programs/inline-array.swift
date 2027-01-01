// `InlineArray`, numbers among the parameters of types and functions, and `for` over what lends its elements
func show<T>(_ n: String, _ v: T) { print(n, v) }
struct Nine { var a: Int = 1; var b: Int8 = 2 }
print(MemoryLayout<InlineArray<3, Int8>>.size, MemoryLayout<InlineArray<3, Int8>>.stride, MemoryLayout<InlineArray<2, Nine>>.size, MemoryLayout<InlineArray<2, Nine>>.alignment, MemoryLayout<InlineArray<0, Int>>.size, MemoryLayout<[4 of String]>.size)
var a: InlineArray<3, Int> = [1, 2, 3]
let b: InlineArray = [1.5, 2]
let c: [2 of String] = ["x", "y"]
let d: [_ of Int] = [4, 5, 6, 7]
print(type(of: a), type(of: b), type(of: c), type(of: d))
a[0] = 10; a[1] += 5; a.swapAt(0, 2)
for i in a.indices { print(a[i], terminator: " ") }; print(a.count, a.isEmpty, a.startIndex, a.endIndex, a.index(after: 0), a.index(before: 2))
print(InlineArray<3, Int>.count)
let e = InlineArray<4, Int> { $0 * $0 }; print(e[3], e[unchecked: 2])
let f = InlineArray<4, Int>(first: 1) { $0 * 2 }; print(f[3])
let g = [3 of String](repeating: "ab"); print(g[2])
func sum<let N: Int>(_ x: InlineArray<N, Int>) -> Int { var s = 0; for i in 0..<N { s += x[i] }; return s + N * 1000 }
print(sum(a), sum(e), sum([1, 2]))
struct Ring<let Size: Int, T> { var all: InlineArray<Size, T>; var at = 0; mutating func put(_ t: T) { all[at % Size] = t; at += 1 }; static var room: Int { Size } }
var r = Ring<3, String>(all: .init(repeating: "")); for x in ["a", "b", "c", "d"] { r.put(x) }; print(r.all[0], r.all[1], Ring<3, String>.room, Ring<3, String>.Size, type(of: r))
var m: [2 of [3 of Int]] = [[1, 2, 3], [4, 5, 6]]; m[1][2] = 60; print(m[1][2], m[0][1], type(of: m))
print(a.span[1], a.span.count)
func set(_ a: inout [3 of Int]) { var ms = a.mutableSpan; ms[0] = 77 }; set(&a); print(a[0]); for x in a { print(x) }
dump(c); show("a", a); print(String(describing: c), String(reflecting: d))
print(Mirror(reflecting: a).children.count)
let neg: [2 of Int8] = [-1, -2]; print(neg[0])
func z<let N: Int>(_: [N of Int].Type) { print("N", N, [N of Int].self) }; z([7 of Int].self)
// numbers among the parameters
struct A<let N: Int> { let x = N + 1; func f() -> Int { N * 2 }; typealias Row = [N of Int]; var row: Row { Row(repeating: N) } }
extension A where N == 2 { func two() { print("two", N) } }
extension A { static var twice: Int { N * 2 }; struct Inner<T> { var t: T } }
A<2>().two(); print(A< -3>.self, A< -3>.N, A<5>().x, A<5>().f(), A<4>.twice, A<0x10>.N, A<1_000>.N, A<3>().row[2])
func grid<let N: Int, let M: Int>(_ a: [N of [M of Int]]) -> Int { N * 10 + M }; print(grid([[1, 2, 3], [1, 2, 3]]))
final class Box<let Room: Int, T> { var all: [Room of T?]; var n = 0
    init() { all = .init(repeating: nil) }
    func put(_ t: T) -> Bool { if n == Room { return false }; all[n] = t; n += 1; return true }
    deinit { print("box ends", n) } }
do { let b = Box<2, String>(); print(b.put("a"), b.put("b"), b.put("c"), b.all[1] ?? "-", b) }
enum Shape<let Sides: Int> { case regular(Double), free([Sides of Double])
    var around: Double { switch self { case .regular(let x): return x * Double(Sides); case .free(let all): var s = 0.0; for x in all { s += x }; return s } } }
print(Shape<3>.regular(2).around, Shape<3>.free([1, 2, 4]).around)
protocol Sized { static var size: Int { get } }; extension A: Sized { static var size: Int { N } }
func sizeOf<S: Sized>(_: S.Type) -> Int { S.size }; print(sizeOf(A<12>.self)); let any: any Sized.Type = A<13>.self; print(any.size)
let some: Any = [1, 2] as [2 of Int]; print(some is [2 of Int], some is [3 of Int], some is [2 of Int8], (some as? [2 of Int])![1])
// what it keeps
class K { let n: Int; init(_ n: Int) { self.n = n }; deinit { print("gone", n) } }
do { let x = [3 of K] { K($0) }; let y = x; print(y.count); var z = y; z[1] = K(9); print(y[1].n, z[1].n) }
struct Sole: ~Copyable { let i: Int; deinit { print("n", i) } }
do { var x = [3 of Sole] { Sole(i: $0) }; print(x[1].i); x[0] = Sole(i: 9); x.swapAt(0, 2); for s in x { if s.i == 1 { continue }; print("see", s.i) }; print("-") }
do { let x = [2 of Sole](first: Sole(i: 20)) { Sole(i: $0.i + 1) }; print(x[1].i) }
do { var o: [2 of K]? = [K(30), K(31)]; print(o![0].n); o = nil; print("nil"); o = [K(32), K(33)]; print(o != nil ? "there" : "-") }
do { let big = [40 of String] { "text number \($0) that is long enough" }; let same = big; print(same[39], same.count); let all = [big, same]; print(all[1][7]) }
enum E: Error { case no }
do { _ = try [3 of K] { i throws(E) in if i == 2 { throw E.no }; return K(40 + i) } } catch { print(error) }
do { let x = InlineArray<3, String>(initializingWith: { s in s.append("a"); s.append("b"); s.append("c"); print(s.count, s.freeCapacity) }); print(x[2]) }
do { let t: [2 of (Int, String)] = [(1, "a"), (2, "b")]; for (n, s) in t where n == 2 { print(n, s) }; for (i, x) in [5, 6].enumerated() { print(i, x) } }
do { var x: [3 of Int] = [1, 2, 3]; withUnsafeBytes(of: &x) { print($0.count, $0[8]) }; print(MemoryLayout.size(ofValue: x)); x = [4, 5, 6]; let k = { x[1] }; print(k())
    let y = x; x[1] = 50; print(y[1], x[1], k()) }
do { let x: [3 of Int] = [1, 2, 3]; outer: for a in x { for b in x { if b == 2 { continue outer }; print(a, b) } }; for a in x { if a == 2 { break }; print(a) } }
do { let a = [1, 2, 3, 4], s = a.span; var t = 0; for i in s where i != 2 { t += i }; print(t); for var i in s { i += 1; t += i }; print(t) }
do { let e: [0 of String] = []; for x in e { print(x) }; print(e.isEmpty, e.count, MemoryLayout.size(ofValue: e)) }
func add<let N: Int>(_ a: [N of Double], _ b: [N of Double]) -> [N of Double] { .init { a[$0] + b[$0] } }
print(add([1, 2], [3, 4])[1], add([1], [5])[0])
var table: [String: [2 of Int]] = ["a": [1, 2]]; table["a"]![0] = 7; table["b", default: [0, 0]][1] += 3; print(table["a"]![0], table["b"]![1])
