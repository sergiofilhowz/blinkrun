import Foundation
// Defaults that say what a type parameter is.
protocol Space { var name: String { get } }
struct LocalSpace: Space { var name: String { "local" } }
struct NamedSpace: Space { let n: String; var name: String { "named " + n } }
extension Space where Self == LocalSpace { static var local: LocalSpace { LocalSpace() } }
extension Space where Self == NamedSpace { static func named(_ s: String) -> NamedSpace { NamedSpace(n: s) } }
func tap(_ n: Int = 1, in s: some Space = .local, _ f: (Int) -> Void) { print(n, s.name, type(of: s)); f(n) }
func fill<S: Space>(_ s: S = .local, even: Bool) -> [S] { print(s.name, even); return [s] }
tap { print($0) }; tap(2, in: .named("a")) { print($0) }; tap(in: LocalSpace()) { print($0) }
print(fill(even: true).count, type(of: fill(.named("b"), even: false)))
struct Tap { let n: Int, s: any Space; init(n: Int = 1, s: some Space = .local) { (self.n, self.s) = (n, s) } }
print(Tap().s.name, Tap(n: 3, s: .named("x")).s.name)
struct Id { init(idType: (some Hashable & Sendable).Type = Never.self) { print(idType) } }
_ = Id(); _ = Id(idType: Int.self)
struct Tri<A, B, C> { let a: A, b: B, c: C; init(a: () -> A, b: () -> B = { 7 }, c: () -> C = { "none" }) { (self.a, self.b, self.c) = (a(), b(), c()) } }
print(Tri(a: { 1.5 })); print(Tri(a: { 1 }, c: { 2 })); print(Tri(a: { 1 }, b: { [2] }))
// Requirements in any order.
struct Rows<D, I: Hashable> {
    let n: Int
    init<C>(_ c: C, id: KeyPath<C.Element, I>) where D == LazyMapSequence<C.Indices, (C.Index, I)>, C: MutableCollection & RandomAccessCollection, C.Index: Hashable { n = c.count; print(D.self, c.map { $0[keyPath: id] }) }
}
print(Rows([1, 2, 3], id: \.self).n)
// What a `where` says of the type's own parameter.
struct Kept<V> {
    let v: V, how: String
    static func plain(_ v: V) -> Kept { Kept(v: v, how: "plain") }
    private init(v: V, how: String) { (self.v, self.how) = (v, how) }
    init(wrapped: V) where V == Bool { self = Self.plain(wrapped) }
    init(wrapped: V) where V == Int { self = .plain(wrapped + 1) }
    init(wrapped: V) where V: RawRepresentable, V.RawValue == String { print(wrapped.rawValue); self.init(v: wrapped, how: "raw") }
}
enum Way: String { case up }
print(Kept(wrapped: true), Kept(wrapped: 3), Kept(wrapped: Way.up))
struct Anchor<V> { struct Source { let name: String, values: [Double]; func at(_ v: V) -> Anchor<V> { Anchor(v: v) } }; let v: V }
extension Anchor.Source where V == Bool { static var bounds: Self { Self(name: "bounds", values: []) }; static func rect(_ r: Double) -> Self { Self(name: "rect", values: [r]) } }
func use(_ s: Anchor<Bool>.Source) { print(s) }
use(.bounds); use(.rect(2)); print(Anchor<Bool>.Source.bounds.at(true))
// A closure that takes nothing of a type that has nothing.
struct Told<V> { func ended(_ f: @escaping (V) -> Void) -> () -> Void where V == Void { { f(()) } }; func each(_ f: (V) -> Void, _ v: V) { f(v) } }
Told<Void>().ended { print("done") }(); Told<()>().each({ print("none") }, ())
// Trailing closures and two that could have it.
class Box { let of: (Double) -> Double; let out: ((Int, Int) -> Bool)?; init(_ n: Int, out: ((Int, Int) -> Bool)? = nil, _ of: @escaping (Double) -> Double = { $0 }) { (self.of, self.out) = (of, out) } }
let (w, h): (Double?, Double?) = (nil, 2)
print(Box(1) { (w ?? $0) + (h ?? $0) }.of(5), Box(1).of(3), Box(1, out: { $0 > $1 }).out!(2, 1), Box(2) { $0 * 2 }.of(4))

// That a `U: Kind` is a `Kind` is no answer: the type around says what it is.
class Kind {}
final class Hot: Kind {}
struct Usage<U: Kind> { var name: String; static var general: Self { Self(name: "general") } }
struct Measure<U: Kind> {
    var value: Double
    struct Style {
        var usage: Usage<U>, width: Int
        init(width: Int, usage: Usage<U> = .general) { (self.width, self.usage) = (width, usage) }
        func format(_ m: Measure) -> String { "\(m.value) \(usage.name) \(width) \(U.self)" }
    }
    func formatted() -> String { Style(width: 2).format(self) }
}
print(Measure<Hot>(value: 3).formatted())
