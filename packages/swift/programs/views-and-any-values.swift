import Foundation
@resultBuilder struct VB {
    static func buildExpression<C: V>(_ c: C) -> C { c }
    static func buildBlock() -> E { E() }
    static func buildBlock<C: V>(_ c: C) -> C { c }
    static func buildBlock<each C: V>(_ c: repeat each C) -> TV<(repeat each C)> { TV((repeat each c)) }
    static func buildIf<C: V>(_ c: C?) -> C? { c }
    static func buildEither<A: V, B: V>(first: A) -> CC<A, B> { .a(first) }
    static func buildEither<A: V, B: V>(second: B) -> CC<A, B> { .b(second) }
}
protocol V { associatedtype Body: V; @VB var body: Body { get } }
extension Never: V { var body: Never { fatalError() } }
protocol Basic: V where Body == Never {}
extension Basic { var body: Never { fatalError() } }
struct E: Basic {}
struct TV<T>: Basic { let t: T; init(_ t: T) { self.t = t } }
enum CC<A: V, B: V>: Basic { case a(A), b(B) }
extension Optional: V where Wrapped: V { typealias Body = Never; var body: Never { fatalError() } }
protocol Leaf: Basic { func box() -> Int }
struct Room: Leaf { let w: Double?; func box() -> Int { 1 } }
struct H<C: V>: Basic { let c: C; init(spacing: Double? = nil, @VB _ c: () -> C) { self.c = c() } }
struct T: Basic { let s: String; init(_ s: String) { self.s = s } }
struct Any_: Basic { let kind: String; init<X: V>(_ x: X) { kind = "\(X.self)" } }
struct Conf { struct Given: Basic { let n: Int }; let icon: Given, title: Given; var other: some V { T("o") } }
protocol Sty { associatedtype B: V; typealias Configuration = Conf; @VB func make(configuration: Configuration) -> B }
struct Default: Sty { func make(configuration c: Configuration) -> some V { H { c.icon; c.title } } }
struct Fancy: Sty { func make(configuration c: Configuration) -> some V { H { c.icon; if c.title.n > 1 { c.other }; T("x") } } }
func erased(_ s: any Sty, _ c: Conf) -> any V { func open<S: Sty>(_ s: S) -> any V { s.make(configuration: c) }; return open(s) }
let c = Conf(icon: .init(n: 1), title: .init(n: 2))
print(Any_(Default().make(configuration: c)).kind)
print(Any_(erased(Default(), c)).kind, Any_(erased(Fancy(), c)).kind)
struct Picker<L: V> { let label: L; let hidden: Bool; func made(_ wheel: Any?) -> some V { return H { if !hidden { label; Room(w: 1) }; if wheel is Int { T("wheel") } else { Room(w: wheel is String ? nil : 100) } } } }
print(Any_(Picker(label: T("a"), hidden: false).made(1)).kind)
protocol Dyn { static var n: Int { get } }
struct D1: Dyn { static let n = 1 }; struct D2: Dyn { static let n = 2 }
struct One { let type: any Dyn.Type, at: Int }
for one in [One(type: D1.self, at: 5), One(type: D2.self, at: 6)] {
    func open<X: Dyn>(_: X.Type) -> Bool { print(X.self, X.n, one.at); return X.n == 2 }
    if open(one.type) { print("found") }
}
protocol Lay { var id: Int { get } }
struct L1: Lay { let id = 1 }; struct AnyL: Lay { let own: any Lay; var id: Int { own.id } }
func box(_ l: any Lay) -> String {
    func open(_ l: some Lay) -> String { switch l { case let l as L1: return "one \(l.id)"; case let l as AnyL: return "any of " + open(l.own); default: return "other" } }
    return open(l)
}
print(box(L1()), box(AnyL(own: L1())))
class Hold<X: V> { var root: X; init(_ x: X) { root = x } }
final class Over: Hold<Any_> { let id: String; init(_ id: String, _ v: Any_) { self.id = id; super.init(v) } }
struct Shown { let id: String, view: any V }
let sh = Shown(id: "z", view: T("t")), o = Over(sh.id, Any_(sh.view)); o.root = Any_(sh.view); print(o.root.kind, o.id)
