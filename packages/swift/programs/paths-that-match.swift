// Key paths as patterns and beside operators, and what a case holds taken out by a function
struct Cs<Root>: Sendable { var n = 0 }
protocol Cp { associatedtype Cases; static var cases: Cases { get }; static func has(_ v: Self, _ n: Int) -> Bool }
typealias CaseKeyPath<Root, Value> = KeyPath<Cs<Root>, Cs<Value>>
extension KeyPath {
    static func ~= <E: Cp, A>(lhs: KeyPath, rhs: E) -> Bool where Root == Cs<E>, Value == Cs<A> { E.has(rhs, Cs<E>()[keyPath: lhs].n) }
}
enum Bar: Cp { case int(Int), s; struct Cases {}; static var cases: Cases { Cases() }
  static func has(_ v: Bar, _ n: Int) -> Bool { if case .int = v { return n == 2 }; return n == 3 } }
enum Foo: Cp { case bar(Bar), baz; struct Cases {}; static var cases: Cases { Cases() }
  static func has(_ v: Foo, _ n: Int) -> Bool { switch v { case .bar(let b): return n == 1 || Bar.has(b, n); case .baz: return n == 4 } } }
extension Cs where Root == Foo { var bar: Cs<Bar> { Cs<Bar>(n: 1) }; var baz: Cs<Void> { Cs<Void>(n: 4) } }
extension Cs where Root == Bar { var int: Cs<Int> { Cs<Int>(n: 2) }; var s: Cs<Void> { Cs<Void>(n: 3) } }
switch Foo.bar(.int(42)) { case \.baz: print("no"); case \.bar.s: print("s"); case \.bar.int: print("int"); default: print("other") }
switch Foo.baz { case \.bar: print("no"); case \.baz: print("baz"); default: print("other") }
struct Tg<R, C> { }
struct Opt { var n: String? }
final class Ob<O> { struct Fd<V> { var v: V }; }
protocol Fp { associatedtype Obj; associatedtype Val }
struct Stored<O, V>: Fp { typealias Obj = O; typealias Val = V }
struct Wh<O> { var s = "" }
final class Pal { var brightness: Stored<Pal, Double> = .init() }
func >= <O, V: Comparable>(_ k: KeyPath<O, Stored<O, V>>, _ v: V) -> Wh<O> { Wh(s: "ge \(v)") }
func <= <O, V: Comparable>(_ k: KeyPath<O, Stored<O, V>>, _ v: V) -> Wh<O> { Wh(s: "le \(v)") }
func see(_ b: Bool) -> Wh<Pal> { switch b { case true: return (\.brightness >= 0.6); case false: return \.brightness <= 0.4 } }
print(see(true).s, see(false).s)
protocol Held: AnyObject {}
final class Ob1: Held {}
enum En { case proto(Held), int(Int) }
struct Pick<Root, Value> {
    let get: (Root) -> Value?
    init(_ embed: @escaping (Value) -> Root) { get = { proto($0) as? Value } }
    func extract(from r: Root) -> Value? { get(r) }
}
extension Pick where Value == Void { init(_ r: @autoclosure @escaping () -> Root) { get = { _ in nil } } }
extension Pick where Root == Value { init(_ r: Root.Type) { get = { $0 } } }
func proto(_ e: Any) -> Any? { if let e = e as? En, case .proto(let p) = e { return p }; return nil }
let object = Ob1()
func look(_ b: @autoclosure () throws -> Bool) rethrows { print(try b()) }
look(Pick(En.proto).extract(from: .proto(object)) === object)
look(Pick(En.proto).extract(from: .int(1)) === object)
