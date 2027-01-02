// A variable that a protocol for classes adds is written without a change of what has it.
protocol Ref<Value>: AnyObject { associatedtype Value; var wrapped: Value { get set } }
extension Ref { var under: Value { get { wrapped } set { wrapped = newValue } } }
protocol Plain<Value> { associatedtype Value; var wrapped: Value { get set } }
extension Plain { var under: Value { get { wrapped } set { wrapped = newValue } } }
final class Kept<V>: Ref { var wrapped: V; init(_ v: V) { wrapped = v } }
struct Copied<V>: Plain { var wrapped: V }

@dynamicMemberLookup struct Lens<O> {
    let o: O
    subscript<S>(dynamicMember k: ReferenceWritableKeyPath<O, S>) -> (() -> S, (S) -> Void) { let o = o; return ({ o[keyPath: k] }, { o[keyPath: k] = $0 }) }
}
func lens<V>(_ r: some Ref<V>) -> (() -> V, (V) -> Void) { Lens(o: r).under }
func kind<R: Ref>(_ r: R) -> String { let k = \R.under; return k is ReferenceWritableKeyPath<R, R.Value> ? "by reference" : "by value" }
func kind<P: Plain>(_ p: P) -> String { let k = \P.under; return (k as AnyKeyPath) is ReferenceWritableKeyPath<P, P.Value> ? "by reference" : "by value" }
func writes() {
    let k = Kept(3), l = lens(k)
    l.1(5)
    print(l.0(), k.wrapped, kind(k), kind(Copied(wrapped: 1)))
}
writes()
