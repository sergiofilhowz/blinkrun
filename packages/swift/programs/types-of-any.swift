// What `type(of:)` says of a value of a type parameter that is an `any`: that type, as nothing is looked at, and what is in it once it is seen as an `Any`
protocol P {}
extension Int: P {}
class B: P {}
final class D: B {}
func direct<T>(_ x: T) -> String { "\(type(of: x))" }
func seen<T>(_ x: T) -> String { "\(type(of: x as Any))" }
func inside<T>(_ x: [T]) -> String { "\(type(of: x[0])) \(type(of: x.first!)) \(x.map { "\(type(of: $0))" })" }
func maybe<T>(_ x: T?) -> String { "\(type(of: x)) \(type(of: x!))" }
func same<T, U>(_ x: T, _ y: U) -> Bool { type(of: x) == type(of: y) }
func object<T: AnyObject>(_ x: T) -> String { "\(type(of: x))" }
func bound<T: B>(_ x: T) -> String { "\(type(of: x))" }
struct Box<T> { var x: T; var kind: String { "\(type(of: x)) \(type(of: self))" } }
func asked(_ x: Any) -> String { "\(type(of: x))" }
func anyP(_ x: any P) -> String { "\(type(of: x))" }
extension P { var own: String { "\(type(of: self)) \(Self.self)" } }
let v: Any = 1, p: any P = 2, o: AnyObject = D(), b: B = D(), e: any Error = CancellationError(), q: any P = D(), h: any Hashable = "a", n: Any = Optional<Int>.none as Any
print(direct(v), direct(p), direct(o), direct(b), direct(e), direct(q), direct(h), direct(n), direct(1))
print(seen(v), seen(p), seen(o), seen(b), seen(e), seen(q), seen(h), seen(n), seen(1))
print(inside([v]), inside([p]), inside([o]), inside([b]), inside([1]))
print(maybe(v), maybe(p), maybe(o), maybe(b), maybe(1))
print(same(v, 1), same(p, 2), same(v, p), same(b, D()), same(1, 2))
print(object(o), object(b), bound(b), Box(x: v).kind, Box(x: p).kind, Box(x: b).kind, Box(x: o).kind)
print(asked(v), asked(p), asked(o), anyP(p), anyP(q), p.own, q.own, b.own)
print([v, 1, "a"].map { "\(type(of: $0))" }, [v].map(direct), type(of: v), type(of: p), type(of: o), type(of: e))
