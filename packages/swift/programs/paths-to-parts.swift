// Inits that take key paths to values of different generic types, given a path to a part of a parameter
struct Ident<ID: Hashable, Element> { var all: [ID: Element] }
struct Stack<Element> { var all: [Int: Element] }
struct ElementID: Hashable { var n: Int }
struct Nav: Hashable {
    var s: String
    init<Value, Root>(base: Value, keyPath: KeyPath<Root, Value?>) { s = "base" }
    init<Value, Root>(id: ElementID, keyPath: KeyPath<Root, Stack<Value>>) { s = "stack" }
    init<Value, Root, ID: Hashable & Sendable>(id: ID, keyPath: KeyPath<Root, Ident<ID, Value>>) { s = "ident" }
    init() { s = "" }
}
protocol Red { associatedtype State }
struct Each<Parent: Red, ID: Hashable & Sendable, Element: Red> {
    let to: WritableKeyPath<Parent.State, Ident<ID, Element.State>>
    func go(_ id: ID) -> Nav { let n = Nav(id: id, keyPath: self.to); return n }
}
struct StackR<Base: Red, D: Red> {
    let to: WritableKeyPath<Base.State, Stack<D.State>>
    func go(_ id: ElementID) -> Nav { Nav(id: id, keyPath: self.to) }
}
struct P: Red { struct State { var xs = Ident<String, Int>(all: [:]), ys = Stack<Int>(all: [:]) } }
struct C: Red { typealias State = Int }
print(Each<P, String, C>(to: \.xs).go("a").s, StackR<P, C>(to: \.ys).go(ElementID(n: 1)).s)
