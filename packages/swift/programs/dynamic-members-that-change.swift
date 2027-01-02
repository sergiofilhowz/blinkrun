// What is written to by a name that isn't there goes by the `subscript` that has a `set`, also where that is the disfavored one
@dynamicMemberLookup final class Store<State, Action> {
    var s: State
    init(_ s: State) { self.s = s }
}
protocol Obs {}
protocol Bind { associatedtype State; static func set(_ s: String) -> Self }
extension Store where State: Obs { subscript<V>(dynamicMember k: KeyPath<State, V>) -> V { s[keyPath: k] } }
extension Store where State: Obs, Action: Bind, Action.State == State {
    @_disfavoredOverload
    subscript<V: Equatable & Sendable>(dynamicMember k: WritableKeyPath<State, V>) -> V {
        get { print("get"); return s[keyPath: k] }
        set { print("set", newValue); s[keyPath: k] = newValue }
    }
}
struct S: Obs { var count = 1; var name = "a" }
enum A: Bind { typealias State = S; case b; static func set(_ s: String) -> A { .b } }
let st = Store<S, A>(S())
st.count = 42
st.count += 1
st.name.append("b")
print(st.count, st.name)
