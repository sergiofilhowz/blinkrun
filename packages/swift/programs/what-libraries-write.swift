// What well-known libraries write and few apps do.
import Foundation

@objc protocol Marked { @objc var tag: Int { get set } ; @objc optional func note() }
protocol Plain: AnyObject { var tag: Int { get set } }
final class A: NSObject, Marked, Plain { var tag = 1 }
var set: [any Marked] = [A(), A()]
set.forEach { $0.tag = 5 }
for one in set { one.tag += 1 }
print(set.map(\.tag), set[0] === set[1], set[0] === set[0])
var maybe: (any Marked)? = nil
print(maybe === nil, maybe !== nil, set.firstIndex(where: { $0 === set[1] }) ?? -1)
let plain: [any Plain] = [A()]
plain.forEach { $0.tag = 9 }
print(plain[0].tag)

class Row {
    @objc (pressed) func down() {}
    @available (*, deprecated, message: "Use down instead")
    func old() -> Int { 3 }
    @available(iOS 13, *)
    func new() -> Int { 4 }
}
print(Row().new())

struct Two<A, B> { var a: A, b: B; init(a: A, b: B) { self.a = a; self.b = b } }
let two = Two
    <Int, String>(a: 1, b: "x")
print(two)

protocol Cell { associatedtype Value }
class Base<C: Cell> { var value: C.Value? }
class Many<T, C: Cell>: Base<C> where C.Value == Set<T> {
    func has(_ t: T) -> Bool { value?.contains(t) ?? false }
}
final class Numbers: Cell { typealias Value = Set<Int> }
let many = Many<Int, Numbers>()
many.value = [1, 2]
print(many.has(2), many.has(3))

struct Steps { var iterator: IndexingIterator<ClosedRange<Int>>; init() { iterator = (1...3).makeIterator() } }
var steps = Steps()
while let n = steps.iterator.next() { print(n, terminator: " ") }
print()
var open: IndexingIterator<Range<Int>> = (1..<3).makeIterator()
print(open.next() ?? 0, type(of: (1...3).makeIterator()))

struct Day: Comparable { var n: Int; static func < (a: Day, b: Day) -> Bool { a.n < b.n } }
struct Month: Comparable { var n: Int; static func < (a: Month, b: Month) -> Bool { a.n < b.n } }
typealias DayRange = ClosedRange<Day>
typealias MonthRange = ClosedRange<Month>
extension DayRange { init(containing r: ClosedRange<Int>, in k: Int) { self = Day(n: r.lowerBound * k)...Day(n: r.upperBound * k) } }
extension MonthRange { init(containing r: ClosedRange<Int>, in k: Int) { self = Month(n: r.lowerBound + k)...Month(n: r.upperBound + k) } }
print(DayRange(containing: 1...2, in: 30), MonthRange(containing: 1...2, in: 30))
typealias NextDays = NextDayParts
typealias NextDayParts = ClosedRange<Day>
typealias NextMonthParts = ClosedRange<Month>
typealias NextMonths = NextMonthParts
// The same through a second name
extension NextDayParts { func longer(by k: Int) -> Self { lowerBound...Day(n: upperBound.n + k) } }
extension NextMonths { func longer(by k: Int) -> Self { lowerBound...Month(n: upperBound.n * k) } }
print(DayRange(containing: 1...2, in: 3).longer(by: 4).upperBound.n, MonthRange(containing: 1...2, in: 3).longer(by: 4).upperBound.n)

enum Trouble: Error { case some }
func fails() throws { throw Trouble.some }
func calm() { do { try fails() } catch _ { print("calm") } }
calm()

// A case of an enum is what a `static func` asks for, and says what its types are
protocol Bindable { associatedtype State; static func binding(_ a: Act<State>) -> Self; static var none: Self { get }; static func two(_ a: Int, by: State) -> Self }
struct Act<S> { var s: S }
final class Counter {
    struct State { var n = 3 }
    enum Action: Bindable { case binding(Act<State>), none, two(Int, by: State) }
}
func every<B: Bindable>(_ s: B.State, _ t: B.Type) -> [B] { [.binding(Act(s: s)), .none, .two(1, by: s)] }
for a in every(Counter.State(n: 5), Counter.Action.self) { if case .binding(let b) = a { print("binding", b.s.n) } else if case .two(let n, let s) = a { print("two", n, s.n) } else { print("none") } }
protocol Holds { associatedtype Item; static func one(_ i: Item) -> Self }
enum Held: Holds { case one(String) }
print(Held.Item.self)

// What gives anything gives nothing where nothing is wanted
func say<T>(_ m: String) -> T { print(m, T.self); return () as! T }
func sync<A>() -> (A) -> Void { { _ in say("no") } }
let notDone: (Int) -> Void = sync()
notDone(3)

// The `Context` of a protocol, named in a type that is inside of the one that conforms to it
struct Seen<V> { let of: V }
protocol Showing { associatedtype Shown; typealias Context = Seen<Self>; func update(_ s: Shown, _ c: Context) }
struct Holding<Content, Storage>: Showing {
    let content: Content, storage: Storage, all: [(Told) -> Void]
    func update(_ s: Int, _ c: Context) { all.forEach { $0(Told(old: storage, context: c)) } }
}
extension Holding { struct Told { var old: Storage, context: Context } }
let holding = Holding(content: "a", storage: 2, all: [{ print($0.old, $0.context.of.content) }])
holding.update(1, Seen(of: holding))

// A class below one that is a collection: what the collection has for all is there for it too
class Sets: ExpressibleByArrayLiteral { var sets: [Int]; required init(arrayLiteral e: Int...) { sets = e } }
final class Bars: Sets { var width = 2 }
extension Sets: MutableCollection {
    var startIndex: Int { 0 }
    var endIndex: Int { sets.count }
    func index(after i: Int) -> Int { i + 1 }
    subscript(i: Int) -> Int { get { sets[i] } set { sets[i] = newValue } }
}
extension Sets: RandomAccessCollection { func index(before i: Int) -> Int { i - 1 } }
let bars: Bars = [1, 2, 3]
for x in bars { print(x, terminator: " ") }
print(zip(["a", "b"], bars).map { "\($0)\($1)" }, bars.map { $0 + 1 }, bars.first!, Array(bars), bars.reversed().map { $0 }, type(of: bars.makeIterator()))

// `some P` of what is in an `any`: an `any P` for who asks
protocol Styled { func said() -> String }
@resultBuilder enum StyledBuilder {
    static func buildBlock() -> some Styled { Simple() }
    static func buildPartialBlock(first: some Styled) -> some Styled { first }
    static func buildPartialBlock(accumulated: some Styled, next: some Styled) -> some Styled { Both(a: accumulated, b: next) }
}
struct Simple: Styled { var n = 1; func said() -> String { "plain\(n)" } }
struct Named: Styled { var n: String; func said() -> String { n } }
struct Both<A: Styled, B: Styled>: Styled { let a: A, b: B; func said() -> String { a.said() + "," + b.said() } }
extension Styled {
    @StyledBuilder func appending<S: Styled>(_ s: S) -> some Styled { self; s }
    func twice() -> some Styled { Both(a: self, b: self) }
    var behind: some Styled { Both(a: Named(n: "b"), b: self) }
}
func joined<A: Styled, B: Styled>(_ a: A, _ b: B) -> some Styled { Both(a: a, b: b) }
var style: any Styled = Simple()
func add(_ s: Styled) { style = style.appending(s) }
func build<S: Styled>(@StyledBuilder _ s: () -> S) { style = style.appending(s()) }
add(Named(n: "a"))
build { Named(n: "b"); Simple(n: 3) }
build {}
print(style.said(), type(of: style))
let pair = style.twice(), back = style.behind, both = joined(Simple(), style), other = joined(style, style)
print(pair.said(), back.said(), both.said(), other.said().count)
print(type(of: back), [pair, back, both].count)

// Who decodes a type that came as a value gets one of that type, and not of the one it is known as.
import Foundation
class Shape: Decodable {
    let name: String
    enum Keys: String, CodingKey { case name, sides }
    required init(from d: any Decoder) throws { name = try d.container(keyedBy: Keys.self).decode(String.self, forKey: .name) }
}
final class Polygon: Shape {
    let sides: Int
    required init(from d: any Decoder) throws { sides = try d.container(keyedBy: Keys.self).decode(Int.self, forKey: .sides); try super.init(from: d) }
}
struct Shapes: Decodable {
    var all: [Shape] = []
    enum Kinds: String, CodingKey { case all, sides }
    init(from d: any Decoder) throws {
        var list = try d.container(keyedBy: Kinds.self).nestedUnkeyedContainer(forKey: .all), ahead = list
        while !list.isAtEnd {
            let one = try list.nestedContainer(keyedBy: Kinds.self), type: AnyObject.Type = one.contains(.sides) ? Polygon.self : Shape.self
            if let type = type as? Shape.Type { all.append(try ahead.decode(type)) }
        }
    }
}
let text = #"{"all": [{"name": "circle"}, {"name": "square", "sides": 4}]}"#
print(try JSONDecoder().decode(Shapes.self, from: Data(text.utf8)).all.map { "\($0.name) \(type(of: $0))" })
let square: Shape.Type = Polygon.self
print(type(of: try JSONDecoder().decode(square, from: Data(#"{"name": "square", "sides": 4}"#.utf8))))
let list = try PropertyListSerialization.data(fromPropertyList: ["all": [["name": "circle"], ["name": "square", "sides": 4]]], format: .binary, options: 0)
print(try PropertyListDecoder().decode(Shapes.self, from: list).all.map { "\($0.name) \(type(of: $0))" })
print(Array(try Data(contentsOf: URL(string: "data:image/png,%89%50%4e%47%00a")!)))

// An object that watches itself takes that back as it goes.
class Chart: NSObject {
    @objc dynamic var bounds = 0
    @objc dynamic var frame = 0
    override init() { super.init(); addObserver(self, forKeyPath: "bounds", options: .new, context: nil); addObserver(self, forKeyPath: "frame", options: .new, context: nil) }
    deinit { removeObserver(self, forKeyPath: "bounds"); removeObserver(self, forKeyPath: "frame"); print("gone") }
    override func observeValue(forKeyPath k: String?, of: Any?, change: [NSKeyValueChangeKey: Any]?, context: UnsafeMutableRawPointer?) { print(k!, change![.newKey]!) }
}
final class BarChart: Chart { deinit { print("bar chart") } }
for _ in 0..<2 { let c = BarChart(); c.bounds = 1; c.frame = 2 }
