// Swift 6
// What a function is made for when it is given an `any`: in Swift 6 what is in it, in Swift 5 only where it has to be
func name<T>(_ x: T) -> String { "\(T.self)" }
func two<T>(_ x: T, _ y: Any) -> String { "\(T.self) \(y is T)" }
func list<T>(_ x: [T]) -> String { "\(T.self)" }
func maybe<T>(_ x: T?) -> String { "\(T.self)" }
func place<T>(_ x: inout T) -> String { "\(T.self)" }
func type<T>(of x: T.Type) -> String { "\(T.self)" }
func give<T>(_ x: T) -> T { x }
func givesList<T>(_ x: T) -> [T] { [x] }
func takes<T>(_ x: T, _ f: (T) -> Void) -> String { f(x); return "\(T.self)" }
func both<T>(_ x: T, _ y: T) -> String { "\(T.self)" }
struct S { func m<T>(_ x: T) -> String { "\(T.self)" }; static func s<T>(_ x: T) -> String { "\(T.self)" }; let held: String; init<T>(_ x: T) { held = "\(T.self)" } }
extension Int { func plus<T>(_ x: T) -> String { "\(T.self)" } }
struct G<T> { let x: T; init(_ x: T) { self.x = x }; var name: String { "\(T.self)" } }
func open(_ a: Any) -> String { func one<T>(_ x: T) -> String { "\(T.self)" }; return one(a) }
protocol P {}; extension Int: P {}; extension String: P {}
func p<T: P>(_ x: T) -> String { "\(T.self)" }
func some(_ x: some Any) -> String { "\(Swift.type(of: x))" }
func o<T: AnyObject>(_ x: T) -> String { "\(T.self)" }
final class C {}
let values: [Any] = [1, "a", 2.5, [1, 2], C(), Optional<Int>.none as Any, (1, 2), { (x: Int) in x }, Int.self]
for v in values {
    print(name(v), two(v, 1), list([v]), maybe(v), open(v), S(v).held, S("").m(v), S.s(v), 1.plus(v), G(v).name, some(v), name(v as Any), (name)(v), both(v, v))
    var w = v
    print(place(&w), Swift.type(of: give(v)), Swift.type(of: givesList(v)), takes(v) { print(Swift.type(of: $0), terminator: " ") }, type(of: Swift.type(of: v)))
}
let q: any P = 1, r: P = "a"
print(name(q), p(q), p(r), open(q), list([q]), both(q, r), G(q).name, S(q).held, maybe(q))
let ob: AnyObject = C(), e: any Error = CancellationError(), h: any Hashable = 5
print(name(ob), o(ob), name(e), open(e), name(h), both(h, h))
let opt: Any? = 3
print(name(opt), maybe(opt), opt.map { name($0) } ?? "", name(opt!), name(opt as Any))
let f = name as (Any) -> String
print(f(3), values.map(name), values.map { name($0) }, [1, 2].map(name))
print(name((1 as Any)), String(describing: give(1 as Any)), name({ 1 as Any }()), name(1 as Any, ))
