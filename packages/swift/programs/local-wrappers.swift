// Variables of bodies that have a wrapper, closures after what makes a value that can be called, and
// closures that take a tuple apart.
@propertyWrapper struct Clamped {
    private var value: Int
    let range: ClosedRange<Int>
    init(wrappedValue: Int, _ range: ClosedRange<Int>) {
        self.range = range
        value = min(max(wrappedValue, range.lowerBound), range.upperBound)
    }
    var wrappedValue: Int {
        get { value }
        set { value = min(max(newValue, range.lowerBound), range.upperBound) }
    }
    var projectedValue: ClosedRange<Int> { range }
}
@propertyWrapper struct Plain<T> {
    var wrappedValue: T
}
@propertyWrapper final class Counted<T> {
    private var value: T
    var reads = 0
    init(wrappedValue: T) { value = wrappedValue }
    var wrappedValue: T {
        get { reads += 1; return value }
        set { value = newValue }
    }
    var projectedValue: Counted<T> { self }
}
func clamped() {
    @Clamped(0...10) var n = 42
    print(n, $n)
    n -= 3
    print(n)
    n = -5
    let add = { n += 4 }
    add(); add()
    print(n)
}
clamped()
func others() {
    @Plain var text: String? = "a"
    text?.append("b")
    print(text ?? "none")
    text = nil
    print(text as Any)
    @Counted var list = [1, 2]
    list.append(3)
    print(list, $list.reads)
    for i in 0..<2 {
        @Plain var double: Double = 1
        double += Double(i)
        print(double)
    }
}
others()

struct Table {
    var gap = 1
    var width = 2
    func callAsFunction(_ made: () -> [String]) -> String {
        made().joined(separator: String(repeating: " ", count: gap * width))
    }
    func callAsFunction(from start: Int, _ made: (Int) -> String) -> String { made(start + gap) }
}
print(Table(gap: 2) { ["a", "b"] })
print(Table { ["c", "d"] } + "!")
print(Table(gap: 1, width: 1) { let x = "e"; return [x, x] })
let table = Table(gap: 5)
print(table(from: 2) { "\($0)" }, table { ["f"] })

struct Each<D: RandomAccessCollection, K: Hashable> {
    let text: String
    init(_ data: D, id: KeyPath<D.Element, K>, _ made: (D.Element) -> String) {
        text = data.map { "\($0[keyPath: id]):" + made($0) }.joined(separator: ",")
    }
}
struct Item { let name: String, size: Int }
let items = [Item(name: "x", size: 3), Item(name: "y", size: 4)]
print(Each(Array(items.enumerated()), id: \.offset) { i, item in "\(i)\(item.name)" }.text)
print(Each(Array(items.enumerated()), id: \.element.name) { _, item in "\(item.size)" }.text)
print(Each(Array(items.enumerated()), id: \.offset) { "\($0.element.size)" }.text)

func spaces(_ text: String) -> String { String(text.reversed().prefix { $0 == " " || $0 == "\t" }.reversed()) + "|" }
print(spaces("ab \t"))
