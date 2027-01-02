// `if let` of a name that two go by: the one that gives an optional is meant, where both would do.
struct St { var rec: Int?; var n: Int }
struct Store<S, A> {
    var s: S
    func scope<C>(_ k: KeyPath<S, C>, action: String) -> Store<C, A> { print("plain"); return Store<C, A>(s: s[keyPath: k]) }
    func scope<C>(_ k: WritableKeyPath<S, C?>, action: String, line: UInt = #line) -> Store<C, A>? { print("optional"); return s[keyPath: k].map { Store<C, A>(s: $0) } }
}
let store = Store<St, Int>(s: St(rec: 3, n: 1))
if let x = store.scope(\.rec, action: "") { print(x.s + 1) }
guard let y = store.scope(\.rec, action: "") else { fatalError() }
print(y.s)
let z = store.scope(\.rec, action: "")
let t = store.scope(\.n, action: "")
print(z.s as Any, t.s)
func pick<T>(_ x: T) -> T { print("as it is"); return x }
func pick<T>(_ x: T, _ more: Int = 0) -> T? { print("or none"); return nil }
if let n = pick(3) { print(n) } else { print("none") }
while let n = pick("a") { print(n) }
let plain = pick(4)
print(plain)
