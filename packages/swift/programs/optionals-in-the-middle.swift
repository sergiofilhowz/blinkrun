// A literal behind a `?.`, `Void` as what a protocol asks for, and a function that gives an optional beside one that throws
struct Od<K: Hashable, V>: ExpressibleByDictionaryLiteral {
    var all: [K: V] = [:]
    init(dictionaryLiteral l: (K, V)...) { for (k, v) in l { all[k] = v } }
    subscript(k: K, default d: @autoclosure () -> V) -> V { get { all[k] ?? d() } set { all[k] = newValue } }
}
struct It { var name: String, value: String? }
func thr(q: Od<String, [String?]> = [:]) { print(q.all) }
func t6(_ i: [It]?) {
    thr(q: i?.reduce(into: [:]) { query, item in query[item.name, default: []].append(item.value) } ?? [:])
}
t6([It(name: "a", value: nil)])
t6(nil)
protocol Ps { associatedtype In; associatedtype Output; func go(_ i: In) -> Output }
struct Zip<A: Ps, B: Ps>: Ps where A.In == Int, B.In == Int, A.Output == Void {
    let a: A, b: B
    func go(_ i: Int) -> B.Output { a.go(i); return b.go(i) }
}
protocol Pr: Ps { func say(_ o: Output) -> String }
extension Zip: Pr where A: Pr, B: Pr, A.Output == Void { func say(_ o: B.Output) -> String { a.say(()) + b.say(o) } }
struct V: Pr { func go(_ i: Int) {}; func say(_ o: Void) -> String { "v" } }
struct N: Pr { func go(_ i: Int) -> Int { i + 1 }; func say(_ o: Int) -> String { "\(o)" } }
struct Out { typealias Nothing = Void; typealias Is = Out }
func f(_ x: Out.Nothing, _ y: Out.Is.Nothing) { print(x, y) }
let z = Zip(a: V(), b: N()); print(z.go(1), z.say(4)); f((), ())
protocol Base {}
protocol Imm: Base {}
struct Xy: Imm {}
final class Mp<N: Base> { func map(_ j: [String: Any]) -> N? { nil }; init() {} }
extension Mp where N: Imm { func map(_ j: [String: Any]) throws -> N { fatalError() } }
let m = Mp<Xy>()
let a: Xy? = m.map([:])
let b: Xy! = m.map([:])
print(a as Any, b as Any)
