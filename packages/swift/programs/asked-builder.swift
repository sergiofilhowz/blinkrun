// A builder that a protocol asks for with `Self` and with what is associated, taken over by who conforms
protocol Thing { associatedtype Rep: Repr; associatedtype Key = Int; @Build<Self> static var rep: Rep { get }; @Keys<Key> var keys: [Key] { get }; @Build<Self> func made(_ n: Int) -> Rep }
protocol Repr<Item> { associatedtype Item; var name: String { get } }
struct One<Item>: Repr { let name: String; init(_ n: String, make: (Int) -> Item) { name = n + "\(Item.self)" } }
struct Two<Item>: Repr { let name: String }
struct Maybe<R: Repr>: Repr { typealias Item = R.Item; let name: String }
@resultBuilder struct Build<Item> {
    static func buildExpression<R: Repr>(_ r: R) -> R where R.Item == Item { r }
    static func buildBlock<R: Repr>(_ r: R) -> R where R.Item == Item { r }
    static func buildBlock<A: Repr, B: Repr>(_ a: A, _ b: B) -> Two<Item> where A.Item == Item, B.Item == Item { Two(name: a.name + b.name) }
    static func buildOptional<R: Repr>(_ r: R?) -> Maybe<R> where R.Item == Item { Maybe(name: r.map { "maybe " + $0.name } ?? "none") }
}
@resultBuilder struct Keys<K> { static func buildBlock(_ k: K...) -> [K] { k } }
extension Thing { func made(_ n: Int) -> Rep { Self.rep }; var keys: [Key] { [] } }
struct T: Thing { var a = 1; static var rep: some Repr { One("x") { T(a: $0) } } }
struct U: Thing { static var rep: some Repr { One("x") { _ in U() }; One("y") { _ in U() } }; var keys: [String] { "a"; "b" } }
struct G<V>: Thing { static var rep: some Repr { One("g") { _ in G<V>() } }; var keys: [V?] { Optional<V>.none; Optional<V>.none } }
enum E { case one }
extension E: Thing { static var rep: some Repr { One("e") { _ in E.one }; if on { One("f") { _ in .one } } } }
struct Plain: Thing { typealias Rep = Two<Plain>; static var rep: Two<Plain> { One("p") { _ in Plain() }; One("q") { _ in .init() } }; func made(_ n: Int) -> Two<Plain> { One("\(n)") { _ in .init() }; One("z") { _ in Plain() } } }
nonisolated(unsafe) var on = true
func all<X: Thing>(_ x: X) -> String { X.rep.name + " \(x.keys) " + x.made(3).name }
print(T.rep.name, U.rep.name, U().keys, G<Int>.rep.name, G<Int>().keys, E.rep.name, E.one.made(1).name, Plain.rep.name, Plain().made(4).name)
print(all(T()), all(U()), all(G<String>()), all(E.one), all(Plain())); on = false; print(E.rep.name)
