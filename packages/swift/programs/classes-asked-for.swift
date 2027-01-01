// What a class has, called through `any P`, `some P` and `T: P` where `P` asks for that class
class Top { var deep = "t"; func low(_ v: String?) -> String { v ?? deep } }
class Base: Top {
    var tag = "b"; var kept: () -> String = { "-" }
    func auto(_ v: String?) -> String { v ?? tag }
    func both(_ v: String?) -> String { v ?? { self.tag + deep }() }
    func keep() { kept = { self.tag + "!" } }
    func weakly() -> () -> String { { [weak self] in self?.tag ?? "gone" } }
    func inner(_ n: Int) -> String { func again(_ k: Int) -> String { k == 0 ? tag : again(k - 1) }; return again(n) }
    var said: String { [1, 2].map { "\($0)\(tag)" }.joined() }
    subscript(i: Int) -> String { get { [i].map { "\($0)" + tag }[0] } set { [newValue].forEach { tag = $0 } } }
    func kind() -> String { { "\(type(of: self))" }() }
    func gen<X>(_ x: X) -> String { { "\(x)" + tag }() }
    func me() -> Self { { self }() }
    class func made() -> String { { "\(self)" }() }
}
protocol Pick: Base {}
protocol Deeper: Pick {}
protocol Plain: AnyObject {}
final class Field: Base, Deeper, Plain { override init() { super.init(); tag = "f" } }
func g(_ own: any Pick) { print(own.auto(nil), own.auto("x"), own.both(nil), own.low(nil), own.inner(3), own.said, own[4], own.kind(), own.gen(1), own.me().tag); own.keep(); print(own.kept()); let w = own.weakly(); print(w()); own[1] = "set"; print(own.tag); own.tag = "f"; print(type(of: own).made()) }
func s(_ own: some Pick) { print(own.auto(nil), own.auto("x"), own.both(nil), own.low(nil), own.inner(3), own.said, own[4], own.kind(), own.gen(1), own.me().tag); own.keep(); print(own.kept()); print(own.weakly()()) ; print(type(of: own).made()) }
func t<T: Pick>(_ own: T) { print(own.auto(nil), own.both(nil), own.low(nil), own.said, own[4], own.kind(), own.gen("g")); own.keep(); print(own.kept(), own.weakly()()); print(T.made()) }
func d(_ own: any Deeper) { print(own.auto(nil), own.both(nil), own.low(nil), own.said, own[4], own.kind()); own.keep(); print(own.kept(), own.weakly()()) }
func c(_ own: any Base & Plain) { print(own.auto(nil), own.both(nil), own.low(nil), own.said, own[4], own.kind(), own.gen(2)); own.keep(); print(own.kept(), own.weakly()()) }
func u<T: Base>(_ own: T) { print(own.auto(nil), own.both(nil), own.low(nil), own.said, own.kind()); own.keep(); print(own.kept(), own.weakly()()) }
func o(_ own: (any Pick)?) { print(own?.auto(nil) ?? "none", own!.both(nil)); let f = own!.auto; print(f(nil)) }
extension Pick { func ext(_ v: String?) -> String { v ?? tag }; func sub() -> String { { self.auto(nil) + deep }() }; func sup(_ v: String?) -> String { auto(v) } }
let one = Field()
g(one); s(one); t(one); d(one); c(one); u(one); o(one); o(nil as (any Pick)? ?? one)
print(one.ext(nil), one.sub(), one.sup(nil)); let any: any Pick = one; print(any.ext(nil), any.sub(), any.sup(nil))
let list: [any Pick] = [one, one]; print(list.map { $0.auto(nil) }, list.map(\.tag))
struct Oops: Error {}
class Wide {
    var n = 1 { didSet { log.append("\(oldValue)>\(n)") } }; var log: [String] = []; lazy var late = { "late\(n)" }()
    var half: Int { get { n / 2 } set { n = newValue * 2 } }
    func thr(_ v: Int?) throws -> String { guard let v else { throw Oops() }; return "\(v)\(n)" }
    func wait(_ v: Int?) async -> String { await Task.yield(); return { "\(v ?? n)" }() }
    func both(_ v: Int?) async throws -> Int { v ?? n }
    func with(_ a: Int = 5, _ b: Int? = nil) -> Int { a + (b ?? n) }
    func many(_ a: Int...) -> [Int] { a.map { $0 + n } }
    static func + (a: Wide, b: Int) -> Int { a.n + b }
}
protocol Seen: Wide { func asked(_ v: Int?) -> Int }
extension Seen { func given(_ v: Int?) -> Int { v ?? half } }
final class Own: Wide, Seen { func asked(_ v: Int?) -> Int { v ?? n }; override func many(_ a: Int...) -> [Int] { a.map { $0 - n } } }
func wide(_ w: any Seen) async {
    w.n = 4; w.n += 1; w.half = 4; w.half += 1; print(w.n, w.half, w.late, w.log)
    print((try? w.thr(nil)) ?? "threw", (try? w.thr(3)) ?? "threw", await w.wait(nil), await w.wait(2), (try? await w.both(nil)) ?? -1)
    print(w.with(), w.with(1), w.with(1, 2), w.many(1, 2), w.asked(nil), w.given(nil), w + 1, w === w)
    w.log.append("x"); w.log[0] = "y"; print(w.log.count, w.log[0], w[keyPath: \.n])
}
await wide(Own())
