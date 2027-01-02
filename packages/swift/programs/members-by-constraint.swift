// Which of two members of differently constrained extensions is meant; aliases with a parameter's name; members of an `any P<X>` with X a type parameter; what #warning says is nothing
import Foundation
#warning("a note at the top")
nonisolated(unsafe) var only = ""
@Sendable func tell(_ s: String) { print(s) }
func part(_ n: String, _ body: () async throws -> Void) async { if only.isEmpty || only == n { do { try await body() } catch { tell("thrown \(error)") } } }

protocol Told { func told() -> String }
protocol Loud: Told {}
extension Int: Loud { func told() -> String { "int" } }
extension String: Told { func told() -> String { "string" } }
extension Bool: Told { func told() -> String { "bool" } }
extension Array where Element == Int { func told() -> String { "ints" } }
extension Array where Element == String { func told() -> String { "strings" } }
extension Array: Told where Element: Told {
    func told() -> String {
        if Element.self == Int.self { return "then " + (self as! [Int]).told() }
        if Element.self == String.self { return "then " + (self as! [String]).told() }
        return "[" + map { $0.told() }.joined(separator: ",") + "]"
    }
}
func through(_ t: some Told) -> String { t.told() }
func any(_ t: any Told) -> String { t.told() }

struct Box<T> { var t: T; init(t: T) { self.t = t } }
extension Box where T == Int {
    #warning("a note in a type")
    func a() -> String { "== Int" }
    var b: String { "== Int" }
    func c(_ x: T) -> String { "== Int" }
    static func s() -> String { "== Int" }
    subscript(i: Int) -> String { "== Int" }
    init(x: T) { tell("init == Int"); t = x }
    func g<U>(_ u: U) -> String { "== Int" }
}
extension Box where T: Told {
    func a() -> String { ": Told" }
    var b: String { ": Told" }
    func c(_ x: T) -> String { ": Told" }
    static func s() -> String { ": Told" }
    subscript(i: Int) -> String { ": Told" }
    init(x: T) { tell("init : Told"); t = x }
    func g<U>(_ u: U) -> String { ": Told" }
}
extension Box where T: Loud { func l() -> String { ": Loud" }; var m: String { ": Loud" } }
extension Box where T: Told { func l() -> String { ": Told" }; var m: String { ": Told" } }
extension Box { func l() -> String { "any" }; var m: String { "any" }; func o() -> String { "any" }; var p: String { "any" } }
extension Box where T == Int { func o() -> String { "== Int" }; var p: String { "== Int" } }
extension Box where T: Collection { func q() -> String { ": Collection" }; var r: String { ": Collection" } }
extension Box where T == [Int] { func q() -> String { "== [Int]" }; var r: String { "== [Int]" } }
extension Box where T: Collection, T.Element == Int { func u() -> String { "Element == Int" }; var v: String { "Element == Int" } }
extension Box where T: Collection, T.Element: Told { func u() -> String { "Element: Told" }; var v: String { "Element: Told" } }
extension Box where T == [Int] { func u() -> String { "== [Int]" }; var v: String { "== [Int]" } }

protocol Kind { associatedtype Part; var part: Part { get } }
extension Kind where Part == Int { func a() -> String { "Part == Int" }; var b: String { "Part == Int" } }
extension Kind where Part: Told { func a() -> String { "Part: Told" }; var b: String { "Part: Told" } }
extension Kind { func a() -> String { "any" }; var b: String { "any" } }
struct Whole: Kind { var part = 1 }
struct Word: Kind { var part = "w" }
struct Real: Kind { var part = 1.5 }

func f<T>(_ x: T) -> String where T: Told { ": Told" }
func f(_ x: some Loud) -> String { ": Loud" }
func h<C: Collection>(_ c: C) -> String where C.Element: Told { "Element: Told" }
func h<C: Collection>(_ c: C) -> String where C.Element == Int { "Element == Int" }

protocol Holds { associatedtype Item; associatedtype ID; mutating func put(_ i: Item, _ id: ID); var count: Int { get } }
struct Row<Item>: Holds { typealias ID = Void; typealias Item = Item; var all: [Item] = []; var count: Int { all.count }; mutating func put(_ i: Item, _ id: ID = ()) { all.append(i) } }
struct Keyed<Item: Identifiable>: Holds where Item.ID: Comparable { typealias ID = Item.ID; typealias Item = Item; var all: [ID: Item] = [:]; var count: Int { all.count }; mutating func put(_ i: Item, _ id: ID) { all[id] = i } }
struct One: Identifiable { let id: Int }
func fill<H: Holds>(_ h: H, _ all: [(H.Item, H.ID)]) -> Int { var h = h; for (a, b) in all { h.put(a, b) }; return h.count }
enum Tree<Leaf> { typealias Leaf = Leaf; case leaf(Leaf); indirect case node(Tree<Leaf>, Tree<Leaf>); var all: [Leaf] { switch self { case .leaf(let l): [l]; case let .node(a, b): a.all + b.all } } }

struct Plain<E> { var it: any IteratorProtocol<E>; mutating func next() -> E? { it.next() }; mutating func two() -> E? { let x = it.next(); return x } }
protocol Gives<E> { associatedtype E; var e: E { get set }; func f() -> E?; mutating func m() -> E?; func take(_ e: E) -> [E]; subscript(i: Int) -> E { get } }
struct Gift: Gives { var e = 1; func f() -> Int? { e }; mutating func m() -> Int? { e += 1; return e }; func take(_ e: Int) -> [Int] { [self.e, e] }; subscript(i: Int) -> Int { e * i } }
struct Held<E> { var g: any Gives<E>; func a() -> E { g.e }; func b() -> E? { g.f() }; mutating func c() -> E? { g.m() }; mutating func d(_ e: E) -> [E] { g.e = e; return g.take(e) }; func i() -> E { g[3] } }
func counted<X>(_ g: any Sequence<X>) -> Int { var n = 0; for _ in g { n += 1 }; return n }
func mapped<X>(_ g: any Sequence<X>) -> [X] { g.map { $0 } }
func first<X>(_ g: any Collection<X>) -> X? { g.first }
func both<X, Y>(_ a: any Collection<X>, _ b: any Sequence<Y>) -> [(X, Y)] { Array(zip(mapped(a), mapped(b))) }

func question() async throws { try await asks() }
func asks() async throws {
    #warning("a note in a function")
    await part("lists") {
        tell([1].told()); tell(["a"].told()); tell([true].told()); tell(through([1])); tell(through(["a"])); tell(through([true])); tell(any([1])); tell(any([[1]])); tell([[1]].told())
    }
    await part("boxes") {
        let b = Box(x: 1)
        tell("\(b.a()) | \(b.b) | \(b.c(1)) | \(Box<Int>.s()) | \(b[0]) | \(b.g(1))")
        let s = Box(x: "a")
        tell("\(s.a()) | \(s.b) | \(s.c("b")) | \(Box<String>.s()) | \(s[0]) | \(s.g(1))")
    }
    await part("more") {
        let b = Box(t: 1), s = Box(t: "a"), d = Box(t: 1.5), l = Box(t: [1]), w = Box(t: ["a"]), c = Box(t: 1...2)
        tell("\(b.l()) | \(b.m) | \(s.l()) | \(s.m) | \(d.l()) | \(d.m)")
        tell("\(b.o()) | \(b.p) | \(s.o()) | \(s.p)")
        tell("\(l.q()) | \(l.r) | \(w.q()) | \(w.r) | \(c.q()) | \(c.r)")
        tell("\(l.u()) | \(l.v) | \(w.u()) | \(w.v) | \(c.u()) | \(c.v)")
        tell("\(Whole().a()) | \(Whole().b) | \(Word().a()) | \(Word().b) | \(Real().a()) | \(Real().b)")
    }
    await part("generic") { tell(f(1)); tell(f("a")); tell(h([1])); tell(h(["a"])); tell(h(1...2)) }
    await part("names") {
        tell("\(fill(Row<String>(), [("a", ()), ("b", ())])) \(fill(Keyed<One>(), [(One(id: 1), 1), (One(id: 1), 1), (One(id: 2), 2)]))")
        tell("\(Tree<Int>.node(.leaf(1), .leaf(2)).all) \(Tree<Int>.Leaf.self) \(Row<Bool>.Item.self) \(Keyed<One>.ID.self)")
    }
    await part("inside") {
        var p = Plain<String>(it: ["a", "b", "c"].makeIterator()); tell("\(p.next() as Any) \(p.two() as Any) \(p.next() as Any) \(p.next() as Any)")
        var g = Held<Int>(g: Gift()); tell("\(g.a()) \(g.b() as Any) \(g.c() as Any) \(g.d(7)) \(g.a()) \(g.i())")
        tell("\(counted([1, 2])) \(mapped(1...3)) \(first(["a"]) as Any) \(first([Int]()) as Any) \(both([1, 2], "ab"))")
    }
}
try await question()
