// `a ?? b` where an optional is wanted, and what stands on the left is only known with the rest: it is
// never wrapped once more, so that a `nil` of it is seen.
protocol Sized { var n: Int { get } }
class V: Sized, CustomStringConvertible { var n: Int; init(_ n: Int = 1) { self.n = n }; var description: String { "V\(n)" } }
final class W: V { init() { super.init(2) }; override var description: String { "W\(n)" } }
struct S: Sized, CustomStringConvertible {
  var n = 7
  static let zero = S(n: 0)
  static func of(_ n: Int) -> S { S(n: n) }
  var description: String { "S\(n)" }
}
func g(_ i: Int) -> V? { i > 5 ? V(i) : nil }
func h(_ i: Int) throws -> V { if i > 5 { return V(i) }; throw CancellationError() }
func s(_ i: Int) -> S? { i > 5 ? S(n: i) : nil }
func num(_ i: Int) -> Int? { i > 5 ? i : nil }
func text(_ i: Int) -> String? { i > 5 ? "t\(i)" : nil }
func list(_ i: Int) -> [Int]? { i > 5 ? [i] : nil }
func same<T>(_ x: T) -> T { x }
func show(_ x: Any?) { if let x { print(x, terminator: " ") } else { print("nil", terminator: " ") } }
let few: Int? = 3, many: Int? = 8, no: Int? = nil
let table = [8: V(8)], other: Any = 4, known: Any = V(8)

// A class made of another one, to an optional of the other
do {
  let a: V? = few.flatMap(g) ?? W(), b: V? = few.flatMap { g($0) } ?? W(), c: V? = many.flatMap(g) ?? W()
  let d: V? = few.flatMap { i in let j = i; return g(j) } ?? W(), e: V? = same(few.flatMap(g)) ?? W()
  show(a); show(b); show(c); show(d); show(e)
  let f: V = few.flatMap(g) ?? W(), i = few.flatMap(g) ?? W()
  show(f); show(i); print()
}
// One after the other
do {
  let a: V? = few.flatMap(g) ?? many.flatMap(g) ?? W(), b: V? = few.flatMap(g) ?? no.flatMap { g($0) } ?? W()
  let c: V? = few.flatMap(g) ?? no.flatMap(g), d: V = few.flatMap { g($0) } ?? no.flatMap(g) ?? W()
  show(a); show(b); show(c); show(d); print()
}
// `try?`, `as?`, dictionaries, `map`, what a list has first
do {
  let a: V? = (try? h(3)) ?? W(), b: V? = few.flatMap { try? h($0) } ?? W(), c: V? = (other as? V) ?? W(), d: V? = (known as? V) ?? W()
  let e: V? = table[3] ?? W(), f: V? = few.flatMap { table[$0] } ?? W(), m: V? = no.map { V($0) } ?? W(), i: V? = few.map(V.init) ?? W()
  let j: V? = [3].compactMap(g).first ?? W(), k: V? = [3].lazy.compactMap { g($0) }.first ?? W(), l: V? = [V]().first ?? W()
  for x in [a, b, c, d, e, f, m, i, j, k, l] { show(x) }
  print()
}
// To what a protocol asks for, to anything, and to any object
do {
  let a: (any Sized)? = few.flatMap(g) ?? W(), b: any Sized = few.flatMap(g) ?? W(), c: (any Sized)? = few.flatMap { s($0) } ?? S()
  let d: Any? = few.flatMap(g) ?? W(), e: Any = few.flatMap(g) ?? W(), f: AnyObject? = few.flatMap { g($0) } ?? W()
  show(a); show(b); show(c); show(d); show(e); show(f); print()
}
// Literals, and what is only named with a dot
do {
  let a: Int? = few.flatMap(num) ?? 5, b: Int? = few.flatMap { num($0) } ?? -1, c: String? = few.flatMap(text) ?? "b", d: String? = few.flatMap(text) ?? "\(1)!"
  let e: [Int]? = few.flatMap(list) ?? [], f: [Int]? = few.flatMap { list($0) } ?? [1, 2].map { $0 + 1 }, k: Double? = few.flatMap(real) ?? 1 / 2
  show(a); show(b); show(c); show(d); show(e); show(f); show(k); print()
}
do {
  let j: S? = few.flatMap(s) ?? .zero, k: S? = few.flatMap { s($0) } ?? .init(), l: S? = few.flatMap { i in let j = i; return s(j) } ?? .of(3)
  let m: S? = few.flatMap { i in let j = i; return s(j) } ?? .zero
  show(j); show(k); show(l); show(m); print()
}
func real(_ i: Int) -> Double? { i > 5 ? Double(i) : nil }

// Wherever a value may go
class Box<T> { var x: T?; init(_ x: T?) { self.x = x } }
func given(_ x: S?) { show(x) }
func back(_ i: Int?) -> S? { i.flatMap(s) ?? S() }
func late(_ i: Int?) -> S? { if i == nil { return nil }; return i.flatMap { s($0) } ?? .zero }
do {
  given(few.flatMap(s) ?? S()); given(few.flatMap { s($0) } ?? .zero); show(back(few)); show(late(few)); show(late(no))
  let box = Box<S>(few.flatMap(s) ?? .of(4)); show(box.x); box.x = few.flatMap { s($0) } ?? .of(5); show(box.x)
  let give: () -> S? = { few.flatMap(s) ?? S() }; show(give())
  let all: [S?] = [few.flatMap { i in let j = i; return s(j) } ?? S(), nil, [3].compactMap(s).first ?? .zero]; all.forEach(show)
  let named: [String: S?] = ["a": few.flatMap { i in let j = i; return s(j) } ?? S()]; show(named["a"]!)
  let two: (Int, S?) = (1, few.flatMap(s) ?? S()); show(two.1)
  let on: S? = few == 3 ? few.flatMap(s) ?? S() : nil; show(on); print()
}
