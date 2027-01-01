// An associated type may be called as a protocol of Swift's, which a type that answers it still means by that name in a bound.
protocol Section {
    associatedtype Collection: Swift.Collection where Collection.Element: Equatable
    var elements: Collection { get }
    init<C: Swift.Collection>(source: Self, elements: C) where C.Element == Collection.Element
}
struct Array2<Model, Element: Equatable>: Section {
    var model: Model
    var elements: [Element]
    init<C: Collection>(model: Model, elements: C) where C.Element == Element { self.model = model; self.elements = Array(elements) }
    init<C: Collection>(source: Array2, elements: C) where C.Element == Element { self.init(model: source.model, elements: elements) }
}
let a = Array2(model: 1, elements: [1, 2].prefix(1))
print(Array2(source: a, elements: [4, 5]).elements)
func again<S: Section>(_ s: S) -> S { S(source: s, elements: s.elements.reversed()) }
print(again(Array2(model: "x", elements: [1, 2, 3])).elements)
struct Array3<Model, Element: Equatable>: Section {
    var model: Model
    var elements: [Element]
    init<C: Swift.Collection>(source: Array3, elements: C) where C.Element == Element { (model, self.elements) = (source.model, Array(elements)) }
    init(_ m: Model, _ e: [Element]) { (model, elements) = (m, e) }
}
print(again(Array3("y", ["a", "b"])).elements, Array3(source: Array3("y", ["a"]), elements: "bcd".map { String($0) }).elements)
