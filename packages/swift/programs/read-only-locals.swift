// Swift 6
// A wrapped variable of a body that can only be read is no variable that changes: whatever runs beside may read it.
@propertyWrapper struct Given<V: Sendable>: Sendable { let v: V; init(_ v: V) { self.v = v }; var wrappedValue: V { v } }
func run(_ f: @escaping @Sendable () -> Void) { f() }
func read() {
    @Given(3) var three: Int
    let four = 4
    var seven: Int { three + four }
    run { print(three) }
    run { print(seven) }
}
read()
