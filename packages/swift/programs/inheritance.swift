// inheritance, init, operators, existentials
class Base { var log: [String] = []; let id: Int; init(id: Int) { self.id = id; log.append("base"); setup() }; convenience init() { self.init(id: 1); log.append("conv") }; func setup() { log.append("bsetup") }; var title: String { "base\(id)" }; class func make() -> Base { Base() }; subscript(i: Int) -> String { "b\(i)" }; deinit { print("~base", id) } }
class Mid: Base { var extra: String = "e"; override init(id: Int) { extra = "m"; super.init(id: id * 2); log.append("mid") }; override func setup() { super.setup(); log.append("msetup \(extra)") }; override var title: String { "mid(" + super.title + ")" }; override class func make() -> Base { Mid() } }
final class Leaf: Mid { override subscript(i: Int) -> String { "l" + super[i] }; override var extra: String { didSet { log.append("extra \(oldValue)->\(extra)") } }; deinit { print("~leaf") } }
do { let l = Leaf(); print(l.log, l.title, l[3], l.id); l.extra = "new"; print(l.log.last!); print(Mid.make().title, type(of: Mid.make())); let b: Base = l; print(b.title, b is Mid, b is Leaf, (b as? Leaf)?.extra ?? "-", b as! Mid === l) }
struct Vec: Equatable, Hashable { var x, y: Double; static func + (a: Vec, b: Vec) -> Vec { Vec(x: a.x + b.x, y: a.y + b.y) }; static prefix func - (a: Vec) -> Vec { Vec(x: -a.x, y: -a.y) }; static func += (a: inout Vec, b: Vec) { a = a + b }; static func * (a: Vec, k: Double) -> Vec { Vec(x: a.x * k, y: a.y * k) } }
infix operator **: MultiplicationPrecedence; infix operator <>: AdditionPrecedence; prefix operator √; postfix operator %%
func ** (a: Double, b: Int) -> Double { (0..<b).reduce(1) { r, _ in r * a } }; func <> (a: [Int], b: [Int]) -> [Int] { a + b.reversed() }; prefix func √ (x: Double) -> Double { x.squareRoot() }; postfix func %% (x: Int) -> Double { Double(x) / 100 }
var v = Vec(x: 1, y: 2) + -Vec(x: 3, y: 3) * 2; v += Vec(x: 10, y: 10); print(v, v == Vec(x: 5, y: 6), Set([v, v]).count); print(2 + 3 ** 2 * 1, [1] <> [2, 3], √16, 50%%)
precedencegroup Pipe { associativity: left higherThan: AssignmentPrecedence }; infix operator |>: Pipe; func |> <A, B>(a: A, f: (A) -> B) -> B { f(a) }
print(3 |> { $0 + 1 } |> { "n\($0)" })
protocol Animal { var name: String { get }; func speak() -> String; static var kind: String { get } }
extension Animal { func speak() -> String { "..." }; func intro() -> String { "\(name): \(speak()) [\(Self.kind)]" } }
struct Dog: Animal { let name: String; func speak() -> String { "woof" }; static let kind = "dog" }; struct Fish: Animal { let name: String; static var kind: String { "fish" } }
let zoo: [any Animal] = [Dog(name: "Rex"), Fish(name: "Nemo")]; for a in zoo { print(a.intro(), type(of: a).kind) }
func loudest(_ a: some Animal) -> some Animal { a }; print(loudest(Dog(name: "Max")).speak()); func firstOf<T: Animal>(_ xs: [T]) -> T? { xs.first }; print(firstOf([Fish(name: "F")])?.name ?? "")
protocol Stack { associatedtype E; var items: [E] { get set }; mutating func push(_ e: E); mutating func pop() -> E? }; extension Stack { mutating func push(_ e: E) { items.append(e) }; mutating func pop() -> E? { items.popLast() } }
struct IntStack: Stack { var items: [Int] = [] }; var st = IntStack(); st.push(1); st.push(2); print(st.pop()!, st.items)
func openIt(_ s: any Stack) -> Int { func inner<S: Stack>(_ s: S) -> Int { s.items.count }; return inner(s) }; print(openIt(st))
struct AnyShape { let area: () -> Double; init<S: Areal>(_ s: S) { area = { s.area } } }; protocol Areal { var area: Double { get } }; struct Sq: Areal { let s: Double; var area: Double { s * s } }; print([AnyShape(Sq(s: 2)), AnyShape(Sq(s: 3))].map { $0.area() })
class Failing { let v: Int; init?(_ s: String) { guard let n = Int(s) else { return nil }; v = n }; deinit { print("~f", v) } }; print(Failing("5")?.v ?? -1, Failing("z") == nil)
struct Failing2 { let v: Int; init(_ n: Int) throws { guard n > 0 else { throw Oops.neg(n) }; v = n } }; enum Oops: Error, Equatable { case neg(Int) }
do { _ = try Failing2(1); _ = try Failing2(-1) } catch let e as Oops { print("oops", e) } catch { print("other") }
let e: any Equatable = 5; print(e is Int, (e as? Int) == 5); let anys: [Any] = [1, "a", 2.5, [1, 2], Dog(name: "d"), Optional<Int>.none as Any, (1, 2), { 5 } as () -> Int]
for a in anys { switch a { case let i as Int: print("int", i); case let s as String: print("str", s); case is Double: print("dbl"); case let xs as [Int]: print("arr", xs.count); case let an as any Animal: print("animal", an.name); case let t as (Int, Int): print("tuple", t.0 + t.1); case let f as () -> Int: print("fn", f()); default: print("other", a) } }
extension Array where Element: Comparable { func maxTwo() -> (Element, Element)? { count < 2 ? nil : { let s = sorted(by: >); return (s[0], s[1]) }() } }; print([3, 9, 4].maxTwo()!)
extension Int { var isEven: Bool { self % 2 == 0 }; mutating func double() { self *= 2 }; static let answer = 42; func times(_ f: () -> Void) { for _ in 0..<self { f() } } }; var n = 21; n.double(); print(n, n.isEven, Int.answer); 2.times { print("hey") }
class Node<T> { var value: T; var next: Node?; init(_ v: T, _ n: Node? = nil) { value = v; next = n } }; let list = Node(1, Node(2, Node(3))); var sum = 0; var cur: Node<Int>? = list; while let c = cur { sum += c.value; cur = c.next }; print(sum)
indirect enum Expr { case num(Int), add(Expr, Expr), mul(Expr, Expr); var value: Int { switch self { case .num(let n): n; case let .add(a, b): a.value + b.value; case let .mul(a, b): a.value * b.value } } }; print(Expr.add(.num(2), .mul(.num(3), .num(4))).value)
