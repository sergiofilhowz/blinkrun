// Which types and properties may be in a predicate that is kept in a file. What is allowed is told; a file with a predicate isn't read or written yet.

/// A type whose properties have names in a file
public protocol PredicateCodableKeyPathProviding { static var predicateCodableKeyPaths: [String: PartialKeyPath<Self>] { get } }

public struct PredicateCodableConfiguration: Sendable, CustomDebugStringConvertible {
    private enum Thing: Hashable, Sendable { case type(ObjectIdentifier, String), partly(ObjectIdentifier, String), path(Int, String) }
    private var all: [Thing: String] = [:]
    public init() {}
    public static let standardConfiguration: Self = {
        var c = Self()
        for t in [Int.self, Int8.self, Int16.self, Int32.self, Int64.self, UInt.self, UInt8.self, UInt16.self, UInt32.self, UInt64.self, Float.self, Double.self, Bool.self, String.self, Substring.self, Character.self, Data.self, Date.self, UUID.self, URL.self, Locale.self, Decimal.self, ComparisonResult.self] as [Any.Type] { c.allowType(t) }
        return c
    }()
    public mutating func allowType(_ t: any Any.Type, identifier: String? = nil) { all[.type(ObjectIdentifier(t), "\(t)")] = identifier ?? _typeName(t) }
    public mutating func disallowType(_ t: any Any.Type) { all[.type(ObjectIdentifier(t), "\(t)")] = nil }
    public mutating func allowPartialType(_ t: any Any.Type, identifier: String) { all[.partly(ObjectIdentifier(t), "\(t)")] = identifier }
    public mutating func disallowPartialType(_ t: any Any.Type) { all[.partly(ObjectIdentifier(t), "\(t)")] = nil }
    public mutating func allowKeyPath(_ p: AnyKeyPath, identifier: String) { all[.path(p.hashValue, "\(p)")] = identifier }
    public mutating func disallowKeyPath(_ p: AnyKeyPath) { all[.path(p.hashValue, "\(p)")] = nil }
    public mutating func allowKeyPathsForPropertiesProvided<T: PredicateCodableKeyPathProviding>(by t: T.Type, recursive: Bool = false) {
        for (name, p) in T.predicateCodableKeyPaths {
            allowKeyPath(p, identifier: name)
            if recursive, let more = type(of: p).valueType as? any PredicateCodableKeyPathProviding.Type { allowKeyPathsForPropertiesProvided(by: more, recursive: true) }
        }
    }
    public mutating func disallowKeyPathsForPropertiesProvided<T: PredicateCodableKeyPathProviding>(by t: T.Type, recursive: Bool = false) {
        for p in T.predicateCodableKeyPaths.values {
            disallowKeyPath(p)
            if recursive, let more = type(of: p).valueType as? any PredicateCodableKeyPathProviding.Type { disallowKeyPathsForPropertiesProvided(by: more, recursive: true) }
        }
    }
    public mutating func allow(_ other: Self) { all.merge(other.all) { $1 } }
    public var debugDescription: String { all.values.sorted().joined(separator: "\n") }
}
extension Predicate: Codable, CodableWithConfiguration {
    public typealias EncodingConfiguration = PredicateCodableConfiguration
    public typealias DecodingConfiguration = PredicateCodableConfiguration
    public init(from d: any Decoder) throws { unready("a Predicate out of a file (Decodable)") }
    public func encode(to e: any Encoder) throws { unready("a Predicate into a file (Encodable)") as Void }
    public init(from d: any Decoder, configuration: PredicateCodableConfiguration) throws { unready("a Predicate out of a file (Decodable)") }
    public func encode(to e: any Encoder, configuration: PredicateCodableConfiguration) throws { unready("a Predicate into a file (Encodable)") as Void }
}
extension Expression: Codable, CodableWithConfiguration {
    public typealias EncodingConfiguration = PredicateCodableConfiguration
    public typealias DecodingConfiguration = PredicateCodableConfiguration
    public init(from d: any Decoder) throws { unready("an Expression out of a file (Decodable)") }
    public func encode(to e: any Encoder) throws { unready("an Expression into a file (Encodable)") as Void }
    public init(from d: any Decoder, configuration: PredicateCodableConfiguration) throws { unready("an Expression out of a file (Decodable)") }
    public func encode(to e: any Encoder, configuration: PredicateCodableConfiguration) throws { unready("an Expression into a file (Encodable)") as Void }
}
