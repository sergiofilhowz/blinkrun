// What a `where` says of a type counts for all of it, however late it is said.
protocol Named { associatedtype Name: Hashable; var name: Name { get } }
struct Dog: Named { let name: String }
struct Cat: Named { let name: Int; var inner: [Dog] = [] }
struct Tree<Data: RandomAccessCollection, ID: Hashable> { let ids: [ID], of: String }
extension Tree where ID == Data.Element.Name, Data.Element: Named {
    init(_ d: Data) { ids = d.map { $0.name }; of = "names" }
}
func all<D: RandomAccessCollection>(_ d: D) -> Tree<D, D.Element.Name> where D.Element.Name: Comparable, D.Element: Named { Tree(d) }
func first<C, T>(_ c: C) -> T? where T == C.Element.Name, C.Element: Named, C: Collection { c.first?.name }
func sorted<C: Collection>(_ c: C) -> [C.Element.Name] where [C.Element.Name]: Equatable, C.Element.Name: Comparable, C.Element: Named { c.map(\.name).sorted() }
protocol Holds { associatedtype Inner: Collection; var inner: Inner { get } }
extension Cat: Holds {}
func deep<C: Collection>(_ c: C) -> [String] where C.Element.Inner.Element.Name == String, C.Element.Inner.Element: Named, C.Element: Holds { c.flatMap { $0.inner.map(\.name) } }
func twice<C: Collection>(_ c: C, _ f: (C.Element.Name) -> [C.Element.Name: Int]) -> Int where C.Element: Named { c.reduce(0) { $0 + f($1.name).count } }
let dogs = [Dog(name: "Rex"), Dog(name: "Ace")], cats = [Cat(name: 3, inner: dogs), Cat(name: 1)]
print(all(dogs).ids, all(cats).ids, all(cats[...]).of)
let n: Int? = first(cats), s: String? = first(dogs)
print(n!, s!, sorted(dogs), sorted(cats), deep(cats), twice(cats) { [$0: 1, $0 + 1: 2] })
