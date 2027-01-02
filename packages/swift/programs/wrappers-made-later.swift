// Variables of a body whose wrappers get what they begin with further down, or from what is written for the variable
@propertyWrapper struct Bound<Value> {
    final class Box { var v: Value; init(_ v: Value) { self.v = v } }
    let box: Box
    var wrappedValue: Value { get { box.v } nonmutating set { box.v = newValue } }
    var projectedValue: Bound<Value> { self }
    init(box: Box) { self.box = box }
    static func constant(_ v: Value) -> Bound { Bound(box: Box(v)) }
    init(initialValue: Value) { box = Box(initialValue) }
}
@propertyWrapper struct Reader<Value> { let read: () -> Value; var wrappedValue: Value { read() }; var projectedValue: Reader { self }; init(read: @escaping () -> Value) { self.read = read } }
@propertyWrapper struct Plain<Value> { var wrappedValue: Value { didSet { print("set", wrappedValue) } }; init(wrappedValue: Value) { print("made", wrappedValue); self.wrappedValue = wrappedValue } }
func late() throws {
    @Bound var count: Int
    _count = .constant(0)
    count += 1
    print(count, $count.box.v)
    @Bound var status: String
    _status = Bound(initialValue: "a")
    let s = $status
    s.wrappedValue += "b"
    print(status)
    @Reader var lhs: Int
    @Reader var rhs: Int
    _lhs = Reader { count * 2 }
    _rhs = Reader { count * 3 }
    print(lhs == rhs, lhs, $rhs.read())
    @Bound var either: Int
    if count > 0 { _either = .constant(5) } else { _either = .constant(6) }
    either = 7
    print(either)
}
func plain() {
    @Plain var a: Int
    a = 5
    a = 6
    print(a)
    @Plain var b: Int
    if a > 3 { b = 1 } else { b = 2 }
    b += 1
    print(b)
}
struct Key<V> { let name: String }
extension Key { static func stored(_ n: String) -> Key where V == Int? { Key(name: n + " int") }; static func stored(_ n: String) -> Key where V == Bool? { Key(name: n + " bool") } }
@propertyWrapper struct Shared<V> { var wrappedValue: V; let name: String; init(wrappedValue: V, _ k: Key<V>) { (self.wrappedValue, name) = (wrappedValue, k.name) }; init<W>(_ k: Key<V>) where V == W? { (wrappedValue, name) = (nil, k.name) } }
@propertyWrapper struct Nothing<V> { var wrappedValue: V? ; init() {}; init(wrappedValue: V?) { self.wrappedValue = wrappedValue } }
func by() {
    @Shared(.stored("on")) var on: Bool?
    @Shared(.stored("many")) var many: Int? = 3
    @Plain var maybe: Int?
    @Nothing var none: Int?
    print(on as Any, _on.name, many as Any, _many.name, maybe as Any, none as Any)
    let f = { (n: Int) -> Int in @Plain var inner: Int; inner = n; inner += 1; return inner }
    print(f(3))
}
try late()
plain()
by()
