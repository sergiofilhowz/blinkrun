extension Int: @retroactive Identifiable { public var id: Int { self } }
struct User: Identifiable, Equatable { let id: String; var name: String }
struct Keyed<ID: Hashable, Element> {
    var ids: [ID] = [], all: [Element] = []
    subscript(id id: ID) -> Element? { ids.firstIndex(of: id).map { all[$0] } }
}
extension Keyed: ExpressibleByArrayLiteral where Element: Identifiable, ID == Element.ID {
    init(arrayLiteral elements: Element...) { self.init(ids: elements.map(\.id), all: elements) }
}
extension Keyed: Equatable where Element: Equatable {}
var a: Keyed = [1, 2, 3]
print(a, type(of: a))
let b: Keyed = [User(id: "a", name: "n")]
print(b, type(of: b), b[id: "a"] as Any, b[id: "b"] == nil)
print(a == [1, 2, 3], b[id: "a"] == User(id: "a", name: "n"))
