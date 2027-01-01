// Literals that wait for what stands beside them: lists of lists that a method is called of, what an
// operator of one type makes of a member, and values that become an `AnyHashable`.
struct Vec: Hashable, ExpressibleByArrayLiteral {
    var x, y: Double
    init(_ x: Double, _ y: Double) { self.x = x; self.y = y }
    init(size: Double) { self.init(size, size) }
    init(size: [Double]) { self.init(size[0], size[1]) }
    init(arrayLiteral parts: Double...) { self.init(parts[0], parts[1]) }
    static let right = Vec(1, 0)
    static func * (l: Vec, r: Double) -> Vec { Vec(l.x * r, l.y * r) }
    static prefix func - (l: Vec) -> Vec { Vec(-l.x, -l.y) }
}

protocol Moves { func moved(by v: Vec) -> Self }
extension Vec: Moves { func moved(by v: Vec) -> Vec { Vec(x + v.x, y + v.y) } }
extension Array: Moves where Element: Moves { func moved(by v: Vec) -> [Element] { map { $0.moved(by: v) } } }

struct Path: Moves {
    var points: [Vec]
    static func circle(radius: Double = 1) -> Path { Path(points: [Vec(radius, 0)]) }
    func moved(by v: Vec) -> Path { Path(points: points.moved(by: v)) }
}

let points: [Vec] = [[0, 0], [0, 0.5], [-0.5, 0]].moved(by: [-0.25, 0.25])
print(points.map(\.x), points.map(\.y))

func first(of path: Path, sides: Int = 1) -> Vec { path.points[0] }
let radius = 0.5
print(first(of: .circle(radius: radius).moved(by: -.right * radius * 2), sides: 4))
print(first(of: .circle().moved(by: .right * radius)))

struct Box { var low, high: Vec }
let none: Box = .init(low: .init(size: .infinity), high: .init(size: -.infinity))
print(none, Vec(size: -.pi * 2).x, Vec(size: [3, 4]).y)

struct Angle {
    var degrees: Double
    static let full = Angle(degrees: 360)
    static let half = Angle(degrees: 180)
    static func * (l: Double, r: Angle) -> Angle { Angle(degrees: l * r.degrees) }
    static func / (l: Angle, r: Angle) -> Double { l.degrees / r.degrees }
}
func measure(_ a: Angle) -> String { "\(a.degrees) degrees" }
func measure(_ a: Double) -> String { "\(a)" }
let part = 1, parts = 4
let quarter = Double(part) / Double(parts) * .full
print(quarter, measure(Double(part) * .half), 0.5 * .full / .half, Double(part) * .pi)

struct Place: Hashable { var id: Int }
struct Shape {
    var material: AnyHashable?
    init?(_ sides: [Int], material: AnyHashable? = nil) { return nil }
    init(_ sides: Int, material: AnyHashable? = nil) { self.material = material }
}
func same<T: Equatable>(_ a: T, _ b: T) -> Bool { a == b }
let here = Place(id: 1), there = Place(id: 2)
let all: Set<AnyHashable> = [here, there]
let some: [AnyHashable?] = [here]
let named: [String: AnyHashable?] = ["a": here]
print(Shape(1, material: "wood").material!, Shape(1, material: 5).material!)
print(all == [here, there], same(all, [here, there]), same([here, there], all), same(some, [there]))
print(same(named, ["a": here]), same(named, ["a": "b"]))

protocol Kind {}
struct Plain: Kind { var text: String }
struct Store<Key: Hashable, Value> {
    var all: [(Key, Value)] = []
    init() {}
    init<S: Sequence>(_ others: S) where S.Element == (Key, Value) { all = Array(others) }
}
extension Store: Sequence { func makeIterator() -> [(Key, Value)].Iterator { all.makeIterator() } }
struct Keyed {
    var parts = Store<String, any Kind>()
    var notes = Store<String, any Kind>()
}
extension Keyed {
    init<A: Sequence, B: Sequence>(parts: A, notes: B) where A.Element == (String, any Kind), B.Element == (String, any Kind) {
        self.init(parts: Store(parts), notes: Store(notes))
    }
}
func keyed(_ one: Plain) -> Keyed { Keyed(parts: Store([("a", one)]), notes: Store()) }
print(keyed(Plain(text: "b")).parts.all, keyed(Plain(text: "b")).notes.all.count)
