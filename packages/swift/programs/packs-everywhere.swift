// Parameter packs: gone through, in types, in closures, given on, in places and in requirements
import Foundation
func say(_ n: Int) { print("-- \(n)") }
enum C1 {
    static func all<each T: CustomStringConvertible>(_ t: repeat each T) -> [String] { var o: [String] = []; for x in repeat each t { o.append(x.description) }; return o }
    static func k() { print(all(1, "a", 2.5), all()) }
}
enum C2 {
    static func eq<each T: Equatable>(_ a: (repeat each T), _ b: (repeat each T)) -> Bool { for (x, y) in repeat (each a, each b) { if x != y { return false } }; return true }
    static func k() { print(eq((1, "a"), (1, "a")), eq((1, "a"), (1, "b"))) }
}
enum C3 {
    static func f<each T>(_ t: repeat each T) { for x in repeat each t { if x is String { continue }; if x is Double { break }; print(x, type(of: x)) }; print("end") }
    static func k() { f(1, "a", true, 2.5, 3); f("a"); f() }
}
enum C4 {
    static func f<each T>(_ t: repeat each T) -> [() -> String] { var o: [() -> String] = []; for x in repeat each t { let y = [x, x]; o.append { "\(y) \(T.self)" } }; return o }
    static func k() { print(f(1, "a").map { $0() }) }
}
enum C5 {
    static func f<each A, each B>(_ a: repeat each A, b: repeat each B) { for x in repeat each a { for y in repeat each b { print(x, y) } }; repeat print(each b) }
    static func k() { f(1, 2, b: "a", "b", "c") }
}
enum C6 {
    static func f<each A, each B>(_ a: repeat each A, b: repeat each B) -> ((repeat each A), (repeat each B)) { ((repeat each a), (repeat each b)) }
    static func k() { print(f(1, 2, b: "a", "b", "c")) }
}
enum C7 {
    static func f<each A>(_ a: repeat each A) { for x in repeat each a { print(x); repeat print(each a) } }
    static func k() { f(1, 2) }
}
enum C8 {
    static func f<each A>(_ a: repeat each A) throws -> Int { var n = 0; outer: for x in repeat each a { for i in 0..<3 { if let v = x as? Int, v == i { n += 1; continue outer } }; if x is Bool { throw CancellationError() } }; return n }
    static func k() { print((try? f(1, 2, "a")) as Any, (try? f(1, true)) as Any) }
}
enum C9 {
    static func all<each T: CustomStringConvertible>(_ t: repeat each T) -> [String] { var o: [String] = []; for x in repeat each t { o.append(x.description) }; return o }
    static func k() { print(all(1, "a")) }
}
enum C10 {
    static func all<each T>(_ t: repeat each T) { for x in repeat each t { print(x) } }
    static func k() { all(1, "a") }
}
enum C11 {
    static func all<each T>(_ t: repeat each T) -> Int { var n = 0; for _ in repeat each t { n += 1 }; return n }
    static func k() { print(all(1, "a")) }
}
enum C12 {
    struct Pair<each T> { var v: (repeat each T); init(_ v: repeat each T) { self.v = (repeat each v) } }
    static func k() { print(Pair(1, "a").v) }
}
enum C13 {
    static func ap<each T, each U>(_ v: repeat each T, f: repeat (each T) -> each U) -> (repeat each U) { (repeat (each f)(each v)) }
    static func k() { print(ap(1, "a", f: { $0 + 1 }, { $0.count })) }
}
enum C14 {
    static func ap<each T, each U>(_ f: repeat (each T) -> each U, v: repeat each T) -> (repeat each U) { (repeat (each f)(each v)) }
    static func k() { let a = { (x: Int) in x + 1 }; print(ap(a, { (s: String) in s.count }, v: 1, "a")) }
}
enum C15 {
    struct Pair<each T> { var v: (repeat each T); init(_ v: repeat each T) { self.v = (repeat each v) }; func each2(_ f: repeat (each T) -> Void) { repeat (each f)(each v) } }
    static func k() { Pair(1, "a").each2({ print($0) }, { print($0) }) }
}
enum C16 {
    struct Pair<each T> { var v: (repeat each T); init(_ v: repeat each T) { self.v = (repeat each v) }; func map<each U>(_ f: repeat (each T) -> each U) -> Pair<repeat each U> { Pair<repeat each U>(repeat (each f)(each v)) } }
    static func k() { print(Pair(1, "a").map({ $0 + 1 }, { $0.count }).v) }
}
enum C17 {
    struct Pair<each T> { var v: (repeat each T) }
    static func k() { print(Pair(v: (1, "a")).v, Pair<Int, String>(v: (1, "a")), type(of: Pair(v: (1, 2.5)))) }
}
enum C18 {
    struct Zip<each S: Sequence>: Sequence { let all: (repeat each S); init(_ s: repeat each S) { all = (repeat each s) }; struct Iterator: IteratorProtocol { var its: (repeat (each S).Iterator); mutating func next() -> (repeat (each S).Element)? { do { return (repeat try one(&(each its))) } catch { return nil } }; func one<I: IteratorProtocol>(_ i: inout I) throws -> I.Element { guard let x = i.next() else { throw CancellationError() }; return x } }; func makeIterator() -> Iterator { Iterator(its: (repeat (each all).makeIterator())) } }
    static func k() { for (a, b, c) in Zip([1, 2], ["a", "b"], [true, false, true]) { print(a, b, c) } }
}
enum C19 {
    static func first<each T>(_ t: (repeat each T)) -> Int { var n = 0; for _ in repeat each t { n += 1 }; return n }
    static func k() { print(first((1, "a", 2)), first(5), first(())) }
}
enum C20 {
    struct Box<T> { let t: T }
    static func un<each T>(_ b: repeat Box<each T>) -> (repeat each T) { (repeat (each b).t) }
    static func k() { print(un(Box(t: 1), Box(t: "x"))) }
}
enum C21 {
    struct Box<T> { let t: T }
    static func un<each T>(_ b: (repeat Box<each T>)) -> (repeat each T) { (repeat (each b).t) }
    static func k() { print(un((Box(t: 1), Box(t: "x")))) }
}
enum C22 {
    static func opt<each T>(_ o: repeat (each T)?) -> (repeat each T)? { do { return (repeat try un(each o)) } catch { return nil } }
    static func un<T>(_ o: T?) throws -> T { guard let o else { throw CancellationError() }; return o }
    static func k() { let a: Int? = 1, b: String? = "x", c: Int? = nil; print(opt(a, b) as Any, opt(a, c) as Any) }
}
enum C23 {
    struct Env<each D> { let make: (repeat () -> each D) }
    static func k() { let e = Env(make: ({ 1 }, { "a" })); print(type(of: e)) }
}
enum C24 {
    static func sum<each T: BinaryInteger>(_ t: repeat each T) -> Int { var s = 0; repeat s += Int(each t); return s }
    static func k() { print(sum(1, UInt8(2), Int64(3))) }
}
enum C25 {
    static func d<each T: Encodable>(_ t: repeat each T) throws -> [Data] { var o: [Data] = []; for x in repeat each t { o.append(try JSONEncoder().encode(x)) }; return o }
    static func k() { print(try! d(1, "a", [2]).map { String(decoding: $0, as: UTF8.self) }) }
}
enum C26 {
    protocol Q { associatedtype E; func n() -> E? }
    struct I<each S>: Q { var s: (repeat each S); func n() -> (repeat each S)? { s } }
    static func g<T: Q>(_ t: T) { print(t.n() as Any) }
    static func k() { let i = I(s: (1, "a")); print(i.n() as Any); g(i) }
}
enum C27 {
    protocol Q { associatedtype E; func n() -> E? }
    struct I<each S: Sequence>: Q { var s: (repeat each S); func n() -> (repeat (each S).Element)? { nil } }
    static func g<T: Q>(_ t: T) { print(t.n() as Any) }
    static func k() { let i = I(s: ([1], "a")); print(i.n() as Any); g(i) }
}
enum C28 {
    protocol Q { associatedtype E; func n() -> E }
    struct O<each S> { struct I: Q { var s: (repeat each S); func n() -> (repeat each S) { s } } }
    static func g<T: Q>(_ t: T) { print(t.n() as Any) }
    static func k() { g(O<Int, String>.I(s: (1, "a"))) }
}
enum C29 {
    static func inc<T: Numeric>(_ x: inout T) { x += 1 }
    struct I<each S: Numeric> { var s: (repeat each S); mutating func up() { repeat inc(&(each s)) } }
    static func k() { var i = I(s: (1, 2.5)); i.up(); print(i.s) }
}
enum C30 {
    static func inc<T: Numeric>(_ x: inout T) { x += 1 }
    static func up<each S: Numeric>(_ s: inout (repeat each S)) { repeat inc(&(each s)) }
    static func k() { var i = (1, 2.5); up(&i); print(i) }
}
enum C31 {
    struct I<each S: Numeric> { var s: (repeat each S); mutating func up(_ o: repeat each S) { s = (repeat (each s) + (each o)) } }
    static func k() { var i = I(s: (1, 2.5)); i.up(2, 3); print(i.s) }
}
enum C32 {
    struct I<each S: Equatable>: Equatable { let s: (repeat each S); static func == (a: Self, b: Self) -> Bool { for (x, y) in repeat (each a.s, each b.s) { guard x == y else { return false } }; return true } }
    static func k() { print(I(s: (1, "a")) == I(s: (1, "a")), I(s: (1, "a")) != I(s: (2, "a"))) }
}
enum C33 {
    struct I<each S: Sequence> { var its: (repeat (each S).Iterator); init(_ s: repeat each S) { its = (repeat (each s).makeIterator()) } ; mutating func up() { repeat print((each its).next() as Any) } }
    static func k() { var i = I([1], "a"); i.up() }
}
enum C34 {
    static func one<I: IteratorProtocol>(_ i: inout I) -> I.Element? { i.next() }
    struct I<each S: Sequence> { var its: (repeat (each S).Iterator); init(_ s: repeat each S) { its = (repeat (each s).makeIterator()) } ; mutating func up() { repeat print(one(&(each its)) as Any) } }
    static func k() { var i = I([1], "a"); i.up(); i.up() }
}
enum C35 {
    static func one<I: IteratorProtocol>(_ i: inout I) -> I.Element? { i.next() }
    struct I<each S: Sequence> { var its: (repeat (each S).Iterator); init(_ s: repeat each S) { its = (repeat (each s).makeIterator()) } ; mutating func up() { repeat print(one(&each its) as Any) } }
    static func k() { var i = I([1], "a"); i.up(); i.up() }
}
enum C36 {
    static func one<I: IteratorProtocol>(_ i: inout I) throws -> I.Element { i.next()! }
    struct I<each S: Sequence> { var its: (repeat (each S).Iterator); init(_ s: repeat each S) { its = (repeat (each s).makeIterator()) } ; mutating func up() -> (repeat (each S).Element)? { do { return (repeat try one(&(each its))) } catch { return nil } } }
    static func k() { var i = I([1], "a"); print(i.up() as Any) }
}
enum C37 {
    static func one<I: IteratorProtocol>(_ i: inout I) throws -> I.Element { i.next()! }
    struct I<each S: Sequence> { var its: (repeat (each S).Iterator); init(_ s: repeat each S) { its = (repeat (each s).makeIterator()) } ; mutating func up() throws -> (repeat (each S).Element) { return (repeat try one(&(each its))) } }
    static func k() { var i = I([1], "a"); print(try! i.up() as Any) }
}
enum C38 {
    struct Z<each S: Sequence> { struct J { var its: (repeat (each S).Iterator); mutating func up() { repeat print((each its).next() as Any) } }; let all: (repeat each S); func j() -> J { J(its: (repeat (each all).makeIterator())) } }
    static func k() { var i = Z(all: ([1], "a")).j(); i.up() }
}
enum C39 {
    struct Z<each S: Sequence> { struct J { var its: (repeat (each S).Iterator); mutating func up() { repeat print((each its).next() as Any) } }; init(_ s: repeat each S) { all = (repeat each s) }; let all: (repeat each S); func j() -> J { J(its: (repeat (each all).makeIterator())) } }
    static func k() { var i = Z([1]).j(); i.up() }
}
enum C40 {
    struct Box<T> { let t: T }
    static func boxes<each T>(_ t: repeat each T) -> (repeat Box<each T>) { (repeat Box(t: each t)) }
    static func on<each U>(_ u: repeat each U) { let b = boxes(repeat each u); print(b) }
    static func k() { on(1, "a") }
}
enum C41 {
    static func on<each U: CustomStringConvertible>(_ u: repeat each U) { print(many(repeat each u), many(0, repeat each u, "z")) }
    static func many<each T: CustomStringConvertible>(_ t: repeat each T) -> [String] { var o: [String] = []; for x in repeat each t { o.append(x.description) }; return o }
    static func k() { on(1, "a") }
}
enum C42 {
    struct P<each T> { var v: (repeat each T); init(_ v: repeat each T) { self.v = (repeat each v) }; func adding<N>(_ n: N) -> P<repeat each T, N> { P<repeat each T, N>(repeat each v, n) }; var count: Int { var n = 0; for _ in repeat each v { n += 1 }; return n } }
    static func k() { let p = P(1, "a").adding(2.5); print(p.v, p.count, type(of: p)) }
}
enum C43 {
    struct V<each T: Sendable>: Sendable { private let run: @Sendable () -> (repeat each T); init(_ r: @escaping @Sendable () -> (repeat each T)) { run = r }; func get() -> (repeat each T) { run() } }
    static func k() { let v = V { (1, "b") }; print(v.get().1) }
}
enum C44 {
    final class Cache<each K: Hashable, V> { var d: [Int: V] = [:]; func key(_ k: repeat each K) -> Int { var h = Hasher(); repeat (each k).hash(into: &h); return h.finalize() }; subscript(_ k: repeat each K) -> V? { get { d[key(repeat each k)] } set { d[key(repeat each k)] = newValue } } }
    static func k() { let c = Cache<Int, String, Double>(); c[1, "a"] = 2; print(c[1, "a"] as Any, c[2, "a"] as Any) }
}
enum C45 {
    static func memo<each A: Hashable, R>(_ f: @escaping (repeat each A) -> R) -> (repeat each A) -> R { { (a: repeat each A) in f(repeat each a) } }
    static func k() { let g = memo { (a: Int, b: String) in "\(a)\(b)" }; print(g(1, "x")) }
}
enum C46 {
    static func zipAll<each S: Sequence>(_ s: repeat each S) -> [(repeat (each S).Element)] where repeat (each S).Element: Equatable { var its = (repeat (each s).makeIterator()); var o: [(repeat (each S).Element)] = []; while true { do { o.append((repeat try nx(&(each its)))) } catch { return o } } }
    struct End: Error {}
    static func nx<I: IteratorProtocol>(_ i: inout I) throws -> I.Element { guard let x = i.next() else { throw End() }; return x }
    static func k() { print(zipAll([1, 2], ["a", "b", "c"])) }
}
enum C47 {
    static func p<each T>(_ t: repeat (String, each T)) { for (n, v) in repeat each t { print(n, v) } }
    static func k() { p(("a", 1), ("b", true)) }
}
enum C48 {
    static func w<each T, R>(_ t: repeat each T, body: (repeat each T) -> R) -> R { body(repeat each t) }
    static func k() { print(w(1, 2.5) { Double($0) + $1 }, w(1) { $0 + 1 }, w { 3 }) }
}
enum C49 {
    struct Box<T> { let t: T }
    static func boxes<each T>(_ t: repeat each T) -> (repeat Box<each T>) { (repeat Box(t: each t)) }
    static func k() { let b = boxes(1, "a"); print(b) }
}
enum C50 {
    struct Box<T> { let t: T }
    static func boxes<each T>(_ t: repeat each T) -> (repeat Box<each T>) { (repeat Box(t: each t)) }
    static func on<each U>(_ u: repeat each U) { print(boxes(repeat each u)) }
    static func k() { on(1, "a") }
}
enum C51 {
    static func boxes<each T>(_ t: repeat each T) -> (repeat [each T]) { (repeat [each t]) }
    static func on<each U>(_ u: repeat each U) { let b = boxes(repeat each u); print(b) }
    static func k() { on(1, "a") }
}
enum C52 {
    static func boxes<each T>(_ t: repeat each T) -> (repeat [each T]) { (repeat [each t]) }
    static func on<each U>(_ u: repeat each U) { let b = (repeat [each u]); print(b) }
    static func k() { on(1, "a") }
}
enum C53 {
    static func same<each T>(_ t: repeat each T) -> (repeat each T) { (repeat each t) }
    static func on<each U>(_ u: repeat each U) { let b = same(repeat each u); print(b) }
    static func k() { on(1, "a") }
}
enum C54 {
    static func w<each T, R>(_ t: repeat each T, body: (repeat each T) -> R) -> R { body(repeat each t) }
    static func k() { print(w(body: { 3 })) }
}
enum C55 {
    static func w<each T, R>(_ t: repeat each T, body: (repeat each T) -> R) -> R { body(repeat each t) }
    static func k() { print(w(1) { $0 + 1 }) }
}
enum C56 {
    static func w<each T, R>(_ t: repeat each T, body: (repeat each T) -> R) -> R { body(repeat each t) }
    static func k() { print(w(1, 2.5) { Double($0) + $1 }) }
}
enum C57 {
    static func memo<each A: Hashable, R>(_ f: @escaping (repeat each A) -> R) -> (repeat each A) -> R { { (a: repeat each A) in f(repeat each a) } }
    static func k() { let f: (Int, String) -> String = { a, b in "\(a)\(b)" }; let g = memo(f); print(g(1, "x")) }
}
enum C58 {
    static func memo<each A: Hashable, R>(_ f: @escaping (repeat each A) -> R) -> (repeat each A) -> R { f }
    static func k() { let g = memo { (a: Int, b: String) in "\(a)\(b)" }; print(g(1, "x")) }
}
enum C59 {
    static func al<each S: Sequence>(_ s: repeat each S) -> Int where repeat (each S).Element: Equatable { 1 }
    static func k() { print(al([1, 2], ["a"])) }
}
enum C60 {
    static func al<each S: Sequence>(_ s: repeat each S) -> [Bool] where repeat (each S).Element: Equatable { var o: [Bool] = []; func h<X: Sequence>(_ x: X) -> Bool where X.Element: Equatable { var i = x.makeIterator(); return i.next() == i.next() }; repeat o.append(h(each s)); return o }
    static func k() { print(al([1, 1], ["a"])) }
}
enum C61 {
    static func al<each S: Sequence>(_ s: repeat each S) -> [Int] where repeat (each S).Element == Int { var o: [Int] = []; for x in repeat each s { for y in x { o.append(y) } }; return o }
    static func k() { print(al([1, 1], Set([2]))) }
}
enum C62 {
    struct Box<each T> { let t: (repeat each T) }
    static func k() { print(Box(t: (1, "a")) == Box(t: (1, "a")), Box(t: (1, "a")) == Box(t: (1, "b"))) }
}
extension C62.Box: Equatable where repeat each T: Equatable { static func == (a: Self, b: Self) -> Bool { for (x, y) in repeat (each a.t, each b.t) { if x != y { return false } }; return true } }
enum C63 {
    static func f<each A>(_ a: repeat each A) { for x in repeat each a { print(x); repeat print(each a) } }
    static func k() { f(1, "b") }
}
enum C64 {
    static func f<each A>(_ a: repeat each A) { repeat print((repeat each a), each a) }
    static func k() { f(1, "b") }
}
enum C65 {
    static func f<each A>(_ a: repeat each A) { for x in repeat each a { for y in repeat each a { print(x, y) } } }
    static func k() { f(1, 2) }
}
enum C66 {
    static func f<each A, each B>(_ a: repeat each A, b: repeat each B) { for x in repeat each a { for y in repeat each b { print(x, y); repeat print(each a) } } }
    static func k() { f(1, "b", b: true, 2.5) }
}
say(1); C1.k()
say(2); C2.k()
say(3); C3.k()
say(4); C4.k()
say(5); C5.k()
say(6); C6.k()
say(7); C7.k()
say(8); C8.k()
say(9); C9.k()
say(10); C10.k()
say(11); C11.k()
say(12); C12.k()
say(13); C13.k()
say(14); C14.k()
say(15); C15.k()
say(16); C16.k()
say(17); C17.k()
say(18); C18.k()
say(19); C19.k()
say(20); C20.k()
say(21); C21.k()
say(22); C22.k()
say(23); C23.k()
say(24); C24.k()
say(25); C25.k()
say(26); C26.k()
say(27); C27.k()
say(28); C28.k()
say(29); C29.k()
say(30); C30.k()
say(31); C31.k()
say(32); C32.k()
say(33); C33.k()
say(34); C34.k()
say(35); C35.k()
say(36); C36.k()
say(37); C37.k()
say(38); C38.k()
say(39); C39.k()
say(40); C40.k()
say(41); C41.k()
say(42); C42.k()
say(43); C43.k()
say(44); C44.k()
say(45); C45.k()
say(46); C46.k()
say(47); C47.k()
say(48); C48.k()
say(49); C49.k()
say(50); C50.k()
say(51); C51.k()
say(52); C52.k()
say(53); C53.k()
say(54); C54.k()
say(55); C55.k()
say(56); C56.k()
say(57); C57.k()
say(58); C58.k()
say(59); C59.k()
say(60); C60.k()
say(61); C61.k()
say(62); C62.k()
say(63); C63.k()
say(64); C64.k()
say(65); C65.k()
say(66); C66.k()
