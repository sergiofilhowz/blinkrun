// Variables of a body that are computed without a `set`, by themselves or by their wrapper
@propertyWrapper struct Kept<V> { let wrappedValue: V; init(_ v: V) { wrappedValue = v } }
@propertyWrapper struct Two<V> { var wrappedValue: V; var projectedValue: Int { 1 }; init(_ v: V) { wrappedValue = v } }
@propertyWrapper final class Box<V> { var wrappedValue: V { get { v } set { v = newValue } }; var v: V; init(_ v: V) { self.v = v } }
func b() {
    @Kept(4) var n
    @Two(5) var t
    @Box(3) var q
    var k: Int { 5 }
    var m: Int { get { 5 } set { print(newValue) } }
    var o = 5 { didSet { print(o) } }
    lazy var r = 4
    n = 5 // refused: cannot assign to value: 'n' is a get-only property
    k = 6 // refused: cannot assign to value: 'k' is a get-only property
    k += 1 // refused: left side of mutating operator isn't mutable: 'k' is a get-only property
    m = 6; o = 7; q = 8; r = 9; t = 2
    m += 1; o += 1; q += 1; r += 1; t += 1
    $t = 4 // refused
    print(n, $t, k, m, r)
}
