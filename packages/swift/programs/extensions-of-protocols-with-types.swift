// `extension Collection<Int>`, and what the types of a signature ask of its own parameters
protocol Named { var name: String { get } }
struct Dog: Named { var name = "Rex" }

extension Collection<Int> {
    var total: Int { reduce(0, +) }
}
extension Collection<Named> {
    func eachName(_ body: (Named) -> Void) { for one in self { body(one) } }
}
extension RandomAccessCollection<Int> where Index == Int {
    var first2: Int { self[startIndex] + self[startIndex + 1] }
}
extension Collection<Collection<Int>> {
    var sizes: [Int] { map(\.count) }
}
print([1, 2, 3].total, Set([4]).total, [5, 6, 7].first2)
let named: [Named] = [Dog(), Dog(name: "Bo")]
named.eachName { print($0.name) }
let lists: [any Collection<Int>] = [[1], [2, 3]]
print(lists.sizes)

protocol Maker { associatedtype Result }
struct Text: Maker { typealias Result = Int }
struct Pair<Key, Value: Maker> { typealias All = [Value] }
func first<K, V>(_ type: Pair<K, V>.Type) -> String where V.Result == Int { "\(K.self), \(V.self)" }
print(first(Pair<Int, Text>.self))

protocol Reads { func read<K, V>(_ type: Pair<K, V>.Type, all: Pair<K, V>.All) -> Int where V.Result == Int }
struct Reader: Reads {
    func read<K, V>(_ type: Pair<K, V>.Type, all: Pair<K, V>.All) -> Int where V.Result == Int { all.count }
}
print(Reader().read(Pair<Int, Text>.self, all: [Text()]))

// A type that has the name of a protocol of the library
protocol Section {
    associatedtype Collection: Swift.Collection
    var elements: Collection { get }
    init<C: Swift.Collection>(of source: Self, elements: C) where C.Element == Collection.Element
}
struct ListSection<Model, Element>: Section {
    var model: Model, elements: [Element]
    init<C: Collection>(model: Model, elements: C) where C.Element == Element {
        self.model = model
        self.elements = Array(elements)
    }
    init<C: Collection>(of source: ListSection, elements: C) where C.Element == Element {
        self.init(model: source.model, elements: elements)
    }
}
print(ListSection(of: ListSection(model: "a", elements: [2]), elements: Set([3])).elements)
