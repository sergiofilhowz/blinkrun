protocol Arg {}
extension Int: Arg {}
struct Made<V> {
    let how: String
    @available(*, unavailable, message: "no") init() { how = "unavailable" }
    @available(macOS 10, *) init(_ v: V) { how = "one" }
}
extension Made where V: Arg { init() { how = "arg" } }
extension Made { init(_ a: V, _ b: V...) { how = "many" } }
print(Made<Int>().how, Made(1).how)
@available(*, unavailable) func pick(_ n: Int) -> String { "exact" }
func pick(_ n: Any) -> String { "any" }
print(pick(1))
@propertyWrapper struct W<V> {
    var wrappedValue: V { get { fatalError() } set {} }
    @available(*, unavailable) init() { print("unavailable") }
}
extension W where V: Arg { init() { print("W(Arg)") } }
struct H { @W var n: Int; @W() var m: Int }
_ = H()
