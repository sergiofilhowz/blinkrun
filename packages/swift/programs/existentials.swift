protocol Shape { var area: Double { get }; var name: String { get }; init(side: Double) }
extension Shape { var name: String { "shape" }; func describe() -> String { "\(name) \(area)" } }
struct Square: Shape { let side: Double; var area: Double { side * side }; var name: String { "square" }; init(side: Double) { self.side = side } }
struct Circle: Shape { let r: Double; var area: Double { 3 * r * r }; init(side: Double) { r = side } }
func build<S: Shape>(_ t: S.Type) -> S { t.init(side: 2) }
print(build(Square.self).describe(), build(Circle.self).describe())
let types: [any Shape.Type] = [Square.self, Circle.self]; for t in types { print(t.init(side: 1).describe()) }
protocol Container { associatedtype Item; var count: Int { get }; subscript(i: Int) -> Item { get }; mutating func append(_ x: Item) }
struct Bag<T>: Container { var items: [T] = []; var count: Int { items.count }; subscript(i: Int) -> T { items[i] }; mutating func append(_ x: T) { items.append(x) } }
func all<C: Container>(_ c: C) -> [C.Item] { (0..<c.count).map { c[$0] } }
func same<A: Container, B: Container>(_ a: A, _ b: B) -> Bool where A.Item == B.Item, A.Item: Equatable { a.count == b.count && (0..<a.count).allSatisfy { a[$0] == b[$0] } }
var b = Bag<Int>(); b.append(1); b.append(2); print(all(b), same(b, b))
extension Bag: Equatable where T: Equatable {}
extension Bag: CustomStringConvertible where T: CustomStringConvertible { var description: String { "[" + items.map(\.description).joined(separator: "|") + "]" } }
print(b == b, b)
extension Array where Element: Numeric { func total() -> Element { reduce(0, +) } }
print([1, 2, 3].total(), [1.5, 2.5].total())
func largest<T: Comparable>(_ xs: T...) -> T? { xs.max() }
print(largest(3, 9, 2)!, largest("b", "a")!)
func erase(_ x: some Equatable) -> any Equatable { x }
print(erase(3), erase("x"))
func pair() -> some Collection<Int> { [1, 2, 3].lazy.map { $0 * 2 } }
print(Array(pair()), pair().count)
struct Pair<A, B> { var a: A; var b: B; func flipped() -> Pair<B, A> { Pair<B, A>(a: b, b: a) } }
let p = Pair(a: 1, b: "x").flipped(); print(p, type(of: p))
enum Tree<T: Comparable> { case leaf; indirect case node(Tree<T>, T, Tree<T>)
  func insert(_ v: T) -> Tree<T> { switch self { case .leaf: return .node(.leaf, v, .leaf); case let .node(l, x, r): return v < x ? .node(l.insert(v), x, r) : .node(l, x, r.insert(v)) } }
  func walk(_ f: (T) -> Void) { if case let .node(l, x, r) = self { l.walk(f); f(x); r.walk(f) } } }
var t = Tree<Int>.leaf; for i in [5, 2, 8, 1, 9, 3] { t = t.insert(i) }
var out: [Int] = []; t.walk { out.append($0) }; print(out)
protocol Animal { func speak() -> String }; class Dog: Animal { func speak() -> String { "woof" } }; class Puppy: Dog { override func speak() -> String { "yip" } }
let animals: [Animal] = [Dog(), Puppy()]; print(animals.map { $0.speak() })
func gen<T>(_ x: T) -> String { "generic" }; func gen(_ x: Int) -> String { "int" }; print(gen(1), gen("a"))
struct Wrapper<T> { let v: T }; extension Wrapper where T == String { var shout: String { v.uppercased() + "!" } }; print(Wrapper(v: "hey").shout)
