// A name that a protocol gives a type, and another one of that name around it
enum D {
    protocol Serializable<Bridge> { typealias Value = Bridge.Value; typealias Serializable = Bridge.Serializable
        associatedtype Bridge: D.Bridge
        static var bridge: Bridge { get } }
    protocol Bridge { associatedtype Value; associatedtype Serializable
        func to(_ v: Value?) -> Serializable?; func from(_ s: Serializable?) -> Value? }
    struct OptionalBridge<Wrapped: Serializable>: Bridge {
        typealias Value = Wrapped.Value
        typealias Serializable = Wrapped.Serializable
        func to(_ v: Value?) -> Serializable? { Wrapped.bridge.to(v) }
        func from(_ s: Serializable?) -> Value? { Wrapped.bridge.from(s) }
    }
    struct IB: Bridge { func to(_ v: Int?) -> String? { v.map { "\($0)" } }; func from(_ s: String?) -> Int? { s.flatMap { Int($0) } } }
}
extension Int: D.Serializable { static var bridge: D.IB { D.IB() } }
print(D.OptionalBridge<Int>().to(3) ?? "", D.OptionalBridge<Int>().from("4") ?? 0)
enum F {
    protocol Ser<Bridge> { typealias Value = Bridge.Value; typealias Ser = Bridge.Ser
        associatedtype Bridge: F.Bridge
        static var bridge: Bridge { get } }
    protocol Bridge { associatedtype Value; associatedtype Ser; func to(_ v: Value?) -> Ser? }
    struct AnySer: Ser { var v: Any; static let bridge = AB(); init<Value: Ser>(_ x: Value) { v = Value.say(x) ?? () } }
    struct AB: Bridge { func to(_ v: AnySer?) -> String? { nil } }
    protocol SSer<Element>: SetAlgebra, Ser {}
    struct SB<Value: SSer>: Bridge where Value.Element: Ser { typealias Element = Value.Element; typealias Ser = Any
        func to(_ v: Value?) -> Ser? { Element.native } }
}
extension F.Ser { static func say(_ v: Self) -> Any? { v }; static var native: Bool { true } }
extension UInt: F.Ser { struct B: F.Bridge { func to(_ v: UInt?) -> UInt? { v } }; static let bridge = B() }
print(F.AnySer(UInt(4)).v)
@propertyWrapper final class _At<Value> { private var _value: Value
    var wrappedValue: Value { get { with { $0 } } set { swap(newValue) } }
    init(value: Value) { self._value = value }
    @discardableResult func with<R>(_ a: (Value) -> R) -> R { a(_value) }
    @discardableResult func modify<R>(_ a: (inout Value) -> R) -> R { a(&_value) }
    @discardableResult func swap(_ n: Value) -> Value { modify { (v: inout Value) in let o = v; v = n; return o } } }
final class S { init() { go() }; @_At(value: []) private(set) var keys: Set<Int>; func go() { _keys.modify { $0.insert(1) } } }
print(S().keys)
