// Swift 6
// What an `any` is given to is made for what is in it, where that is asked for once
func name<T>(_ x: T) -> String { "\(T.self)" }
protocol P { var n: Int { get } }; extension Int: P { var n: Int { self } }; extension String: P { var n: Int { count } }
final class C: P { var n = 7 }; class B {}; final class D: B {}
struct Two: P { var a = 1, b = 2, c = "three"; var n: Int { a + b } }
let v: Any = 1, p: any P = "abc", q: any P = Two(), o: AnyObject = D(), all: [Any] = [1, "a", Two(), D()], ps: [any P] = [1, "b", C(), Two()]
func getAny() -> Any { 1 }
func getting(_ x: Int) -> Any { x }
func getting(_ x: String) -> Any { x }
func same<T>(_ x: T, _ f: (T) -> T) -> String { "\(T.self)" }
func made<T>(_ x: T, _ f: () -> T) -> String { "\(T.self)" }
func used<T, R>(_ x: T, _ f: (T) -> R) -> (String, R) { ("\(T.self)", f(x)) }
func ofType<T>(_ x: T.Type) -> String { "\(T.self)" }
func typeOf<T>(_ x: T) -> T.Type { T.self }
func table<T>(_ x: T) -> [String: T] { ["a": x] }
func pair<T>(_ x: T) -> (T, Int) { (x, 1) }
func maybe<T>(_ x: T) -> T? { x }
func later<T>(_ x: T) -> () -> T { { x } }
func taker<T>(_ x: T) -> (T) -> String { { _ in "\(T.self)" } }
func many<T>(_ x: T...) -> String { "\(T.self)" }
func two<T, U>(_ x: T, _ y: U) -> String { "\(T.self) \(U.self)" }
func withDefault<T>(_ x: T, by y: Int = 3) -> String { "\(T.self) \(y)" }
func fails<T>(_ x: T) throws -> String { "\(T.self)" }
func waits<T>(_ x: T) async -> String { "\(T.self)" }
func change<T>(_ x: inout T, _ y: Any) -> String { if let y = y as? T { x = y }; return "\(T.self)" }
func need<T: P>(_ x: T) -> Int { x.n }
func needy<T: P>(_ x: inout T) -> String { "\(T.self) \(x.n)" }
func lazily<T>(_ x: @autoclosure () -> T) -> String { "\(T.self)" }
struct G<T> { var x: T; func with<U>(_ u: U) -> String { "\(T.self) \(U.self)" }; func own(_ x: T) -> String { "\(T.self)" }; static func s(_ x: T) -> String { "\(T.self)" }; subscript<K>(k: K) -> String { "\(K.self)" } }
extension P { func beside<U>(_ u: U) -> String { "\(Self.self) \(U.self)" } }
prefix operator ~~~; prefix func ~~~ <T>(_ x: T) -> String { "\(T.self)" }
infix operator <+>; func <+> <T>(_ x: T, _ y: Int) -> String { "\(T.self)" }
struct H { var held: Any; var some: any P; func look() -> String { name(held) + name(self.held) + name(some) + name(some.n) } }

print(name(v), name(p), name(q), name(o), name(getAny()), name(getting(1)), name(all[1]), name(all.last as Any), name(ps[2]))
let tv = type(of: v), tp = type(of: p), tq = type(of: q)
var w: Any = 1, x: any P = 5, y: any P = Two()
let e: any Error = CancellationError(), h: any Hashable = "h", many2: any Collection = [1, 2]
func twice(_ x: some P, _ y: some P) -> String { "\(type(of: x)) \(type(of: y)) \(name(x))" }
print(name(v as! any P), name(v as Any), name((v as Any)), name(p as Any), name(p as any P), name(v as! Int), name((v as? any P)!))
print(same(v) { $0 }, made(v) { 1 }, used(v) { $0 }, used(v) { type(of: $0) }, used(p) { $0.n }, used(q) { $0.n + 1 })
print(ofType(tv), ofType(tp), ofType(tq), typeOf(v), typeOf(p), typeOf(q))
print(table(v), type(of: table(v)), type(of: pair(v)), type(of: maybe(v)), type(of: later(v)()), taker(v)(2), type(of: table(p)), type(of: pair(q)))
print(many(v), many(v, v), many(p), two(v, p), two(p, v), two(v, v), two(p, 1), two(1, q), withDefault(v), withDefault(p, by: 4), lazily(v), lazily(p))
print(try fails(v), try fails(q), await waits(v), await waits(q))
print(change(&w, 2), w, change(&w, "no"), w, change(&x, 9), x, change(&y, Two(a: 5)), y, needy(&x), needy(&y))
print(need(p), need(q), G(x: 1).with(v), G(x: 1).with(q), G(x: v).own(v), G.s(v), G<Any>.s(v), G(x: 1)[v], p.beside(v), q.beside(p), q.beside(q))
print(~~~v, ~~~q, v <+> 1, q <+> 1)
print(H(held: 1, some: Two()).look(), String(describing: q), String(describing: v))
print(all.map { name($0) }, ps.map { name($0) }, ps.map(name), ps.map { two($0, $0) }, ps.map { need($0) })
for one in ps { print(name(one), need(one), used(one) { $0.n }, terminator: " ") }

print(name(e), name(h), name(many2), name(many2.count), Set([h as! String]).count)
print(twice(p, q), twice(1, p))
if let one = all.first { print(name(one)) }
switch v { case let k: print(name(k)) }
