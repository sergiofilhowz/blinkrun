// What is written to is by what can write, wanted less than the one that only reads or not; and where the
// whole goes says what both sides are of.
@dynamicMemberLookup final class Store<State, Action> {
    var state: State
    init(_ s: State) { state = s }
}
protocol Binds { associatedtype State; static func binding(_ a: Change<State>) -> Self }
struct Change<Root> { let name: String }
extension Store { subscript<V>(dynamicMember p: KeyPath<State, V>) -> V { state[keyPath: p] } }
extension Store where Action: Binds, Action.State == State {
    @_disfavoredOverload subscript<V: Equatable>(dynamicMember p: WritableKeyPath<State, V>) -> V {
        get { print("read"); return state[keyPath: p] }
        set { print("write", type(of: Action.binding(Change(name: "x")))); state[keyPath: p] = newValue }
    }
}
struct Count { var count = 0 }
func write() {
    typealias State = Count
    enum Action: Binds { case binding(Change<State>) }
    let store = Store<State, Action>(State())
    store.count = 42
    store.count += 1
    print(store.count)
}

struct Path { var all: [Int] = [] }
struct Effect<A> {
    var count = 0
    static var none: Self { Self() }
    static func merge(_ e: some Sequence<Self>) -> Self { Self(count: e.reduce(0) { $0 + $1.count }) }
    static func merge(_ e: Self...) -> Self { Self(count: -1) }
    static func all(_ e: Self...) -> Self { Self(count: e.count) }
    static func all(_ e: some Collection<Self>) -> Self { Self(count: -2) }
    func kept(path: Path) -> Self { self }
}
func effects(_ after: Set<Int>, _ on: Bool) -> Effect<Int> {
    on ? .none : .merge(after.subtracting([1]).map { one in
        let p = Path(all: [one])
        return .all(.none, .none).kept(path: p).kept(path: .init())
    })
}
func writtenByTheLessWanted() {
    write()
    print(effects([1, 2, 3], false).count, effects([1], false).count, effects([1, 2], true).count)
}
writtenByTheLessWanted()
