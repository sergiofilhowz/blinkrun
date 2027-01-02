public protocol ExpressionType { associatedtype U; var t: String { get }; init(_ t: String, _ b: [Int]) }
public protocol Value { associatedtype D }
extension String: Value { public typealias D = String }
public struct Expression<Datatype>: ExpressionType { public typealias UnderlyingType = Datatype; public typealias U = Datatype; public var t: String; public init(_ t: String, _ b: [Int]) { self.t = t } }
extension ExpressionType { public init(_ l: String) { self.init(l, []) } }
public struct B {
    public init() {}
    public func column<V: Value>(_ name: Expression<V>, unique: Bool = false, defaultValue: Expression<V>? = nil) -> String { "a" + name.t }
    public func column<V: Value>(_ name: Expression<V>, unique: Bool = false, defaultValue: V) -> String { "b" + name.t }
    public func column<V: Value>(_ name: Expression<V?>, unique: Bool = false, defaultValue: V) -> String { "c" + name.t }
}
