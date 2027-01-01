// Wrappers that can be made of nothing, and what the `init` that nobody wrote takes for them
@propertyWrapper struct W<V> { var wrappedValue: V; init(wrappedValue: V) { self.wrappedValue = wrappedValue } }
extension W where V: ExpressibleByNilLiteral { init() { self.init(wrappedValue: nil) } }
@propertyWrapper struct F<V> { var wrappedValue: V; init(wrappedValue: V) { self.wrappedValue = wrappedValue }; init() where V == Bool { wrappedValue = false } }
struct S { @W var a: Int; @W private var b: Int?; var c = 1; func say() { print(a, b as Any, c) } }
S(a: 1).say(); S(a: 2, c: 3).say()
struct T { @W private var b: Int?; @F private var on: Bool; var x = 2; func say() { print(b as Any, on, x) } }
T().say(); T(x: 4).say()
struct U { @W var b: Int?; @F var on: Bool; init() {}; func say() { print(b as Any, on) } }
U().say()
struct X { @F var on: Bool; var y: Int; func say() { print(on, y) } }
X(y: 1).say(); X(on: F(wrappedValue: true), y: 1).say()
final class K { @W var b: Int?; @F var on: Bool; func say() { print(b as Any, on) } }
K().say()
struct Y { @W var b: Int?; var c: Int; func say() { print(b as Any, c) } }
Y(c: 1).say(); Y(b: 2, c: 3).say()
struct Z { @W(wrappedValue: 5) var a: Int; @F() var on: Bool; @W var c = 7; @F var d = true; func say() { print(a, on, c, d) } }
Z().say(); Z(a: W(wrappedValue: 1)).say(); Z(on: F(wrappedValue: true), c: 2, d: false).say()
