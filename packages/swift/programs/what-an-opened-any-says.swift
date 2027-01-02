// What is in an `any` says what the other types of a call are, its value as well as its type.
private protocol Ref<Value>: AnyObject { associatedtype Value; var value: Value { get } }
private protocol Seen {}
private final class Box<Value>: Ref, Seen { let value: Value; init(_ v: Value) { value = v } }
private struct Bound<V> { var v: V }
private extension Ref { var bound: Bound<Value> { Bound(v: value) } }
private struct Keeps<Value> {
    var b: Bound<Value>
    init(_ base: any Ref<Value>) {
        guard let reference = base as? any Ref & Seen else { fatalError("unseen") }
        func open<V>(_ r: some Ref<V> & Seen) -> Bound<Value> { print(V.self); return r.bound as! Bound<Value> }
        func beside<V>(_ r: some Ref<V>, _ w: V) { print(V.self, w) }
        beside(base, base.value)
        b = open(reference)
    }
}
private func one<V>(_ r: some Ref<V>) { print(V.self) }
private func two<V, R: Ref<V>>(_ r: R) { print(V.self) }
private func three<V, R: Ref>(_ r: R) where R.Value == V { print(V.self) }
private func four<V>(_ r: some Ref<V> & Seen) { print(V.self) }
private func all(_ a: any Ref, _ b: any Ref & Seen) { one(a); two(a); three(a); one(b); two(b); three(b); four(b) }
func whatAnOpenedAnySays() {
    all(Box(4), Box("a"))
    print(Keeps<Int>(Box(4)).b.v)
}
whatAnOpenedAnySays()
