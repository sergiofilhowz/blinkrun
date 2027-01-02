// Members of `Self where Self == …` that take the ways to cases, with a type that the whole says
protocol WayTo<Root, Value> { associatedtype Root; associatedtype Value; func embed(_ v: Value) -> Root }
protocol Turning<Input, Output> { associatedtype Input; associatedtype Output; func apply(_ i: Input) -> Output }
struct WayOf<Root, Value>: WayTo, Turning { let f: (Value) -> Root; func embed(_ v: Value) -> Root { f(v) }; func apply(_ v: Value) -> Root { f(v) } }
protocol HasCases { associatedtype All; static var all: All { get } }
enum Shelf { case book(Int), empty; struct All { var book: WayOf<Shelf, Int> { WayOf { .book($0) } }; var empty: WayOf<Shelf, Void> { WayOf { _ in .empty } } } }
extension Shelf: HasCases { static var all: All { All() } }
struct ByWay<E: HasCases, P: WayTo>: Turning where P.Root == E { let p: P; func apply(_ v: P.Value) -> E { p.embed(v) } }
extension Turning {
    static func `case`<E: HasCases, P: WayTo>(_ k: KeyPath<E.All, P>) -> Self where Self == ByWay<E, P>, P.Root == E { print("by a way"); return ByWay(p: E.all[keyPath: k]) }
    @_disfavoredOverload static func `case`<E>(_ i: E) -> Self where Self == WayOf<E, Void> { print("by a value"); return WayOf(f: { i }) }
    @_disfavoredOverload static func `case`<V, E>(_ i: @escaping (V) -> E) -> Self where Self == WayOf<E, V> { print("by a function"); return WayOf(f: i) }
}
func turned<T: Turning>(_ t: T, _ i: T.Input) -> T.Output { print(T.self); return t.apply(i) }
func turnedTo<T: Turning>(_ t: T, _ i: T.Input) -> String where T.Output == Shelf { "\(T.self) \(t.apply(i))" }
func casesByMembers() {
    print(turned(.case(Shelf.book), 3), turned(.case(Shelf.empty), ()))
    print(turnedTo(.case(\.book), 4), turnedTo(.case(\.empty), ()))
    print(turnedTo(.case(Shelf.book), 5), turned(.case(\Shelf.All.book), 6))
}
casesByMembers()
