// The same without `buildExpression`: what a function asks of its type is looked at before an optional is tried
protocol Thing { associatedtype Rep: Repr; @Build<Self> static var rep: Rep { get } }
protocol Repr<Item> { associatedtype Item; var name: String { get } }
struct One<Item>: Repr { let name: String; init(_ n: String, make: (Int) -> Item) { name = n + "\(Item.self)" } }
struct Two<Item>: Repr { let name: String }
@resultBuilder struct Build<Item> {
    static func buildBlock<R: Repr>(_ r: R) -> R where R.Item == Item { r }
    static func buildBlock<A: Repr, B: Repr>(_ a: A, _ b: B) -> Two<Item> where A.Item == Item, B.Item == Item { Two(name: a.name + b.name) }
}
struct T: Thing { var a = 1; static var rep: some Repr { One("x") { T(a: $0) } } }
struct U: Thing { static var rep: some Repr { One("x") { _ in U() }; One("y") { _ in U() } } }
extension Optional: Repr where Wrapped: Repr { typealias Item = Wrapped.Item; var name: String { "?" + (self?.name ?? "") } }
func pick<R: Repr>(_ r: R) -> String where R.Item == Int { "\(R.self) " + r.name }
func pick<R: Repr>(_ r: R) -> String where R.Item == String { "text \(R.self) " + r.name }
func maybe<R: Repr>(_ r: R?) -> String where R.Item == Int { "\(R.self) " + (r?.name ?? "nil") }
let one: One<Int>? = One("o") { $0 }
print(T.rep.name, U.rep.name, pick(One("a") { $0 }), pick(One("b") { "\($0)" }), maybe(One("c") { $0 }), maybe(one), pick(one))
