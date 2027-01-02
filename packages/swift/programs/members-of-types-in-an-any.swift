// Swift 6
// What a type has whose own type nobody says, `any P.Type`, is of that type while it runs.
public protocol TestKey<Value> {
    associatedtype Value: Sendable = Self
    static var previewValue: Value { get }
    static var testValue: Value { get }
}
public protocol Key<Value>: TestKey {
    static var liveValue: Value { get }
    associatedtype Value = Self
    static var previewValue: Value { get }
    static var testValue: Value { get }
}
extension Key {
    public static var previewValue: Value { Self.liveValue }
    public static var testValue: Value { Self.previewValue }
}
enum Context: Sendable { case live, test }
enum ContextKey: Key { static var liveValue: Context { .live }; static var testValue: Context { .test } }
struct Only: TestKey { static var testValue: Int { 4 }; static var previewValue: Int { 5 } }
func value<K: TestKey>(for key: K.Type, _ c: Context) -> K.Value? {
    let value: K.Value?
    switch c {
    case .live: value = (key as? any Key.Type)?.liveValue as? K.Value
    case .test: value = K.testValue
    }
    return value
}
public protocol Many { associatedtype Value; static var live: Value { get }; static func make() -> Value; static var n: Int { get }; var own: Value { get } }
struct Much: Many { static var live: Int { 4 }; static func make() -> Int { 5 }; static var n: Int { 3 }; var own: Int { 7 } }
func seen_a(_ key: any Many.Type) { let v = key.n; print(v) }
func seen_b(_ key: any Many.Type) { let v = key.make(); print(v) }
func seen_c(_ key: any Many) { let v = key.own; print(v) }
func seen_d(_ key: any Many) { let v = type(of: key).live; print(v) }
func seen_e(_ key: any Many.Type) { let v = key.live; print(v) }
func membersOfTypesInAnAny() {
    print(value(for: ContextKey.self, .live) as Any, value(for: ContextKey.self, .test) as Any, value(for: Only.self, .live) as Any)
    seen_a(Much.self)
    seen_b(Much.self)
    seen_c(Much())
    seen_d(Much())
    seen_e(Much.self)
}
membersOfTypesInAnAny()
