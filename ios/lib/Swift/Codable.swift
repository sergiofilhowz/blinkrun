// Written by codable.py

protocol Encodable { func encode(to encoder: any Encoder) throws }
protocol Decodable { init(from decoder: any Decoder) throws }
typealias Codable = Decodable & Encodable

protocol CodingKey: CustomStringConvertible, CustomDebugStringConvertible, Sendable {
    var stringValue: String { get }
    init?(stringValue: String)
    var intValue: Int? { get }
    init?(intValue: Int)
}
extension CodingKey {
    var description: String { return "\(_typeName(Self.self, false))(stringValue: \"\(stringValue)\", intValue: \(intValue.map { String($0) } ?? "nil"))" }
    var debugDescription: String { return description }
}
extension CodingKey where Self: RawRepresentable, RawValue == String {
    var stringValue: String { return rawValue }
    init?(stringValue: String) { self.init(rawValue: stringValue) }
    var intValue: Int? { return nil }
    init?(intValue: Int) { return nil }
}
extension CodingKey where Self: RawRepresentable, RawValue == Int {
    var stringValue: String { return "\(rawValue)" }
    init?(stringValue: String) { return nil }
    var intValue: Int? { return rawValue }
    init?(intValue: Int) { self.init(rawValue: intValue) }
}
struct CodingUserInfoKey: RawRepresentable, Hashable, Sendable {
    let rawValue: String
    init?(rawValue: String) { self.rawValue = rawValue }
}

protocol Encoder {
    var codingPath: [any CodingKey] { get }
    var userInfo: [CodingUserInfoKey: Any] { get }
    func container<Key: CodingKey>(keyedBy type: Key.Type) -> KeyedEncodingContainer<Key>
    func unkeyedContainer() -> any UnkeyedEncodingContainer
    func singleValueContainer() -> any SingleValueEncodingContainer
}
protocol Decoder {
    var codingPath: [any CodingKey] { get }
    var userInfo: [CodingUserInfoKey: Any] { get }
    func container<Key: CodingKey>(keyedBy type: Key.Type) throws -> KeyedDecodingContainer<Key>
    func unkeyedContainer() throws -> any UnkeyedDecodingContainer
    func singleValueContainer() throws -> any SingleValueDecodingContainer
}

protocol KeyedEncodingContainerProtocol<Key> {
    associatedtype Key: CodingKey
    var codingPath: [any CodingKey] { get }
    mutating func encodeNil(forKey key: Key) throws
    mutating func encode(_ value: Bool, forKey key: Key) throws
    mutating func encode(_ value: String, forKey key: Key) throws
    mutating func encode(_ value: Double, forKey key: Key) throws
    mutating func encode(_ value: Float, forKey key: Key) throws
    mutating func encode(_ value: Int, forKey key: Key) throws
    mutating func encode(_ value: Int8, forKey key: Key) throws
    mutating func encode(_ value: Int16, forKey key: Key) throws
    mutating func encode(_ value: Int32, forKey key: Key) throws
    mutating func encode(_ value: Int64, forKey key: Key) throws
    mutating func encode(_ value: UInt, forKey key: Key) throws
    mutating func encode(_ value: UInt8, forKey key: Key) throws
    mutating func encode(_ value: UInt16, forKey key: Key) throws
    mutating func encode(_ value: UInt32, forKey key: Key) throws
    mutating func encode(_ value: UInt64, forKey key: Key) throws
    mutating func encode(_ value: Int128, forKey key: Key) throws
    mutating func encode(_ value: UInt128, forKey key: Key) throws
    mutating func encode<T: Encodable>(_ value: T, forKey key: Key) throws
    mutating func encodeIfPresent(_ value: Bool?, forKey key: Key) throws
    mutating func encodeIfPresent(_ value: String?, forKey key: Key) throws
    mutating func encodeIfPresent(_ value: Double?, forKey key: Key) throws
    mutating func encodeIfPresent(_ value: Float?, forKey key: Key) throws
    mutating func encodeIfPresent(_ value: Int?, forKey key: Key) throws
    mutating func encodeIfPresent(_ value: Int8?, forKey key: Key) throws
    mutating func encodeIfPresent(_ value: Int16?, forKey key: Key) throws
    mutating func encodeIfPresent(_ value: Int32?, forKey key: Key) throws
    mutating func encodeIfPresent(_ value: Int64?, forKey key: Key) throws
    mutating func encodeIfPresent(_ value: UInt?, forKey key: Key) throws
    mutating func encodeIfPresent(_ value: UInt8?, forKey key: Key) throws
    mutating func encodeIfPresent(_ value: UInt16?, forKey key: Key) throws
    mutating func encodeIfPresent(_ value: UInt32?, forKey key: Key) throws
    mutating func encodeIfPresent(_ value: UInt64?, forKey key: Key) throws
    mutating func encodeIfPresent(_ value: Int128?, forKey key: Key) throws
    mutating func encodeIfPresent(_ value: UInt128?, forKey key: Key) throws
    mutating func encodeIfPresent<T: Encodable>(_ value: T?, forKey key: Key) throws
    mutating func encodeConditional<T: AnyObject & Encodable>(_ object: T, forKey key: Key) throws
    mutating func nestedContainer<NestedKey: CodingKey>(keyedBy keyType: NestedKey.Type, forKey key: Key) -> KeyedEncodingContainer<NestedKey>
    mutating func nestedUnkeyedContainer(forKey key: Key) -> any UnkeyedEncodingContainer
    mutating func superEncoder() -> any Encoder
    mutating func superEncoder(forKey key: Key) -> any Encoder
}
extension KeyedEncodingContainerProtocol {
    mutating func encodeIfPresent(_ value: Bool?, forKey key: Key) throws { if let one = value { try encode(one, forKey: key) } }
    mutating func encodeIfPresent(_ value: String?, forKey key: Key) throws { if let one = value { try encode(one, forKey: key) } }
    mutating func encodeIfPresent(_ value: Double?, forKey key: Key) throws { if let one = value { try encode(one, forKey: key) } }
    mutating func encodeIfPresent(_ value: Float?, forKey key: Key) throws { if let one = value { try encode(one, forKey: key) } }
    mutating func encodeIfPresent(_ value: Int?, forKey key: Key) throws { if let one = value { try encode(one, forKey: key) } }
    mutating func encodeIfPresent(_ value: Int8?, forKey key: Key) throws { if let one = value { try encode(one, forKey: key) } }
    mutating func encodeIfPresent(_ value: Int16?, forKey key: Key) throws { if let one = value { try encode(one, forKey: key) } }
    mutating func encodeIfPresent(_ value: Int32?, forKey key: Key) throws { if let one = value { try encode(one, forKey: key) } }
    mutating func encodeIfPresent(_ value: Int64?, forKey key: Key) throws { if let one = value { try encode(one, forKey: key) } }
    mutating func encodeIfPresent(_ value: UInt?, forKey key: Key) throws { if let one = value { try encode(one, forKey: key) } }
    mutating func encodeIfPresent(_ value: UInt8?, forKey key: Key) throws { if let one = value { try encode(one, forKey: key) } }
    mutating func encodeIfPresent(_ value: UInt16?, forKey key: Key) throws { if let one = value { try encode(one, forKey: key) } }
    mutating func encodeIfPresent(_ value: UInt32?, forKey key: Key) throws { if let one = value { try encode(one, forKey: key) } }
    mutating func encodeIfPresent(_ value: UInt64?, forKey key: Key) throws { if let one = value { try encode(one, forKey: key) } }
    mutating func encodeIfPresent(_ value: Int128?, forKey key: Key) throws { if let one = value { try encode(one, forKey: key) } }
    mutating func encodeIfPresent(_ value: UInt128?, forKey key: Key) throws { if let one = value { try encode(one, forKey: key) } }
    mutating func encodeIfPresent<T: Encodable>(_ value: T?, forKey key: Key) throws { if let one = value { try encode(one, forKey: key) } }
    mutating func encodeConditional<T: AnyObject & Encodable>(_ object: T, forKey key: Key) throws { try encode(object, forKey: key) }
}

struct KeyedEncodingContainer<K: CodingKey>: KeyedEncodingContainerProtocol {
    typealias Key = K
    var _box: _KeyedEncodingBase<K>
    init<C: KeyedEncodingContainerProtocol>(_ container: C) where C.Key == K { _box = _KeyedEncodingBox(container) }
    var codingPath: [any CodingKey] { return _box.codingPath }
    mutating func encodeNil(forKey key: K) throws { try _box.encodeNil(key) }
    mutating func encode(_ value: Bool, forKey key: K) throws { try _box.encode(value, key) }
    mutating func encode(_ value: String, forKey key: K) throws { try _box.encode(value, key) }
    mutating func encode(_ value: Double, forKey key: K) throws { try _box.encode(value, key) }
    mutating func encode(_ value: Float, forKey key: K) throws { try _box.encode(value, key) }
    mutating func encode(_ value: Int, forKey key: K) throws { try _box.encode(value, key) }
    mutating func encode(_ value: Int8, forKey key: K) throws { try _box.encode(value, key) }
    mutating func encode(_ value: Int16, forKey key: K) throws { try _box.encode(value, key) }
    mutating func encode(_ value: Int32, forKey key: K) throws { try _box.encode(value, key) }
    mutating func encode(_ value: Int64, forKey key: K) throws { try _box.encode(value, key) }
    mutating func encode(_ value: UInt, forKey key: K) throws { try _box.encode(value, key) }
    mutating func encode(_ value: UInt8, forKey key: K) throws { try _box.encode(value, key) }
    mutating func encode(_ value: UInt16, forKey key: K) throws { try _box.encode(value, key) }
    mutating func encode(_ value: UInt32, forKey key: K) throws { try _box.encode(value, key) }
    mutating func encode(_ value: UInt64, forKey key: K) throws { try _box.encode(value, key) }
    mutating func encode(_ value: Int128, forKey key: K) throws { try _box.encode(value, key) }
    mutating func encode(_ value: UInt128, forKey key: K) throws { try _box.encode(value, key) }
    mutating func encode<T: Encodable>(_ value: T, forKey key: K) throws { try _box.encodeAny(value, key) }
    mutating func encodeIfPresent(_ value: Bool?, forKey key: K) throws { try _box.encodeIfPresent(value, key) }
    mutating func encodeIfPresent(_ value: String?, forKey key: K) throws { try _box.encodeIfPresent(value, key) }
    mutating func encodeIfPresent(_ value: Double?, forKey key: K) throws { try _box.encodeIfPresent(value, key) }
    mutating func encodeIfPresent(_ value: Float?, forKey key: K) throws { try _box.encodeIfPresent(value, key) }
    mutating func encodeIfPresent(_ value: Int?, forKey key: K) throws { try _box.encodeIfPresent(value, key) }
    mutating func encodeIfPresent(_ value: Int8?, forKey key: K) throws { try _box.encodeIfPresent(value, key) }
    mutating func encodeIfPresent(_ value: Int16?, forKey key: K) throws { try _box.encodeIfPresent(value, key) }
    mutating func encodeIfPresent(_ value: Int32?, forKey key: K) throws { try _box.encodeIfPresent(value, key) }
    mutating func encodeIfPresent(_ value: Int64?, forKey key: K) throws { try _box.encodeIfPresent(value, key) }
    mutating func encodeIfPresent(_ value: UInt?, forKey key: K) throws { try _box.encodeIfPresent(value, key) }
    mutating func encodeIfPresent(_ value: UInt8?, forKey key: K) throws { try _box.encodeIfPresent(value, key) }
    mutating func encodeIfPresent(_ value: UInt16?, forKey key: K) throws { try _box.encodeIfPresent(value, key) }
    mutating func encodeIfPresent(_ value: UInt32?, forKey key: K) throws { try _box.encodeIfPresent(value, key) }
    mutating func encodeIfPresent(_ value: UInt64?, forKey key: K) throws { try _box.encodeIfPresent(value, key) }
    mutating func encodeIfPresent(_ value: Int128?, forKey key: K) throws { try _box.encodeIfPresent(value, key) }
    mutating func encodeIfPresent(_ value: UInt128?, forKey key: K) throws { try _box.encodeIfPresent(value, key) }
    mutating func encodeIfPresent<T: Encodable>(_ value: T?, forKey key: K) throws { try _box.encodeAnyIfPresent(value, key) }
    mutating func encodeConditional<T: AnyObject & Encodable>(_ object: T, forKey key: K) throws { try _box.encodeConditional(object, key) }
    mutating func nestedContainer<NestedKey: CodingKey>(keyedBy keyType: NestedKey.Type, forKey key: K) -> KeyedEncodingContainer<NestedKey> { return _box.nested(keyType, key) }
    mutating func nestedUnkeyedContainer(forKey key: K) -> any UnkeyedEncodingContainer { return _box.nestedUnkeyed(key) }
    mutating func superEncoder() -> any Encoder { return _box.superEncoder() }
    mutating func superEncoder(forKey key: K) -> any Encoder { return _box.superEncoder(key) }
    // For what the compiler writes
    mutating func _encode<T: Encodable>(_ value: T, _ name: String) throws { try encode(value, forKey: K(stringValue: name)!) }
    mutating func _encode<T: Encodable>(_ value: T?, _ name: String) throws { try encodeIfPresent(value, forKey: K(stringValue: name)!) }
}
class _KeyedEncodingBase<K: CodingKey> {
    var codingPath: [any CodingKey] { fatalError() }
    func encodeNil(_ key: K) throws { fatalError() }
    func encode(_ value: Bool, _ key: K) throws { fatalError() }
    func encode(_ value: String, _ key: K) throws { fatalError() }
    func encode(_ value: Double, _ key: K) throws { fatalError() }
    func encode(_ value: Float, _ key: K) throws { fatalError() }
    func encode(_ value: Int, _ key: K) throws { fatalError() }
    func encode(_ value: Int8, _ key: K) throws { fatalError() }
    func encode(_ value: Int16, _ key: K) throws { fatalError() }
    func encode(_ value: Int32, _ key: K) throws { fatalError() }
    func encode(_ value: Int64, _ key: K) throws { fatalError() }
    func encode(_ value: UInt, _ key: K) throws { fatalError() }
    func encode(_ value: UInt8, _ key: K) throws { fatalError() }
    func encode(_ value: UInt16, _ key: K) throws { fatalError() }
    func encode(_ value: UInt32, _ key: K) throws { fatalError() }
    func encode(_ value: UInt64, _ key: K) throws { fatalError() }
    func encode(_ value: Int128, _ key: K) throws { fatalError() }
    func encode(_ value: UInt128, _ key: K) throws { fatalError() }
    func encodeAny<T: Encodable>(_ value: T, _ key: K) throws { fatalError() }
    func encodeIfPresent(_ value: Bool?, _ key: K) throws { fatalError() }
    func encodeIfPresent(_ value: String?, _ key: K) throws { fatalError() }
    func encodeIfPresent(_ value: Double?, _ key: K) throws { fatalError() }
    func encodeIfPresent(_ value: Float?, _ key: K) throws { fatalError() }
    func encodeIfPresent(_ value: Int?, _ key: K) throws { fatalError() }
    func encodeIfPresent(_ value: Int8?, _ key: K) throws { fatalError() }
    func encodeIfPresent(_ value: Int16?, _ key: K) throws { fatalError() }
    func encodeIfPresent(_ value: Int32?, _ key: K) throws { fatalError() }
    func encodeIfPresent(_ value: Int64?, _ key: K) throws { fatalError() }
    func encodeIfPresent(_ value: UInt?, _ key: K) throws { fatalError() }
    func encodeIfPresent(_ value: UInt8?, _ key: K) throws { fatalError() }
    func encodeIfPresent(_ value: UInt16?, _ key: K) throws { fatalError() }
    func encodeIfPresent(_ value: UInt32?, _ key: K) throws { fatalError() }
    func encodeIfPresent(_ value: UInt64?, _ key: K) throws { fatalError() }
    func encodeIfPresent(_ value: Int128?, _ key: K) throws { fatalError() }
    func encodeIfPresent(_ value: UInt128?, _ key: K) throws { fatalError() }
    func encodeAnyIfPresent<T: Encodable>(_ value: T?, _ key: K) throws { fatalError() }
    func encodeConditional<T: AnyObject & Encodable>(_ object: T, _ key: K) throws { fatalError() }
    func nested<N: CodingKey>(_ type: N.Type, _ key: K) -> KeyedEncodingContainer<N> { fatalError() }
    func nestedUnkeyed(_ key: K) -> any UnkeyedEncodingContainer { fatalError() }
    func superEncoder() -> any Encoder { fatalError() }
    func superEncoder(_ key: K) -> any Encoder { fatalError() }
}
final class _KeyedEncodingBox<C: KeyedEncodingContainerProtocol>: _KeyedEncodingBase<C.Key> {
    var c: C
    init(_ c: C) { self.c = c }
    override var codingPath: [any CodingKey] { return c.codingPath }
    override func encodeNil(_ key: C.Key) throws { try c.encodeNil(forKey: key) }
    override func encode(_ value: Bool, _ key: C.Key) throws { try c.encode(value, forKey: key) }
    override func encode(_ value: String, _ key: C.Key) throws { try c.encode(value, forKey: key) }
    override func encode(_ value: Double, _ key: C.Key) throws { try c.encode(value, forKey: key) }
    override func encode(_ value: Float, _ key: C.Key) throws { try c.encode(value, forKey: key) }
    override func encode(_ value: Int, _ key: C.Key) throws { try c.encode(value, forKey: key) }
    override func encode(_ value: Int8, _ key: C.Key) throws { try c.encode(value, forKey: key) }
    override func encode(_ value: Int16, _ key: C.Key) throws { try c.encode(value, forKey: key) }
    override func encode(_ value: Int32, _ key: C.Key) throws { try c.encode(value, forKey: key) }
    override func encode(_ value: Int64, _ key: C.Key) throws { try c.encode(value, forKey: key) }
    override func encode(_ value: UInt, _ key: C.Key) throws { try c.encode(value, forKey: key) }
    override func encode(_ value: UInt8, _ key: C.Key) throws { try c.encode(value, forKey: key) }
    override func encode(_ value: UInt16, _ key: C.Key) throws { try c.encode(value, forKey: key) }
    override func encode(_ value: UInt32, _ key: C.Key) throws { try c.encode(value, forKey: key) }
    override func encode(_ value: UInt64, _ key: C.Key) throws { try c.encode(value, forKey: key) }
    override func encode(_ value: Int128, _ key: C.Key) throws { try c.encode(value, forKey: key) }
    override func encode(_ value: UInt128, _ key: C.Key) throws { try c.encode(value, forKey: key) }
    override func encodeAny<T: Encodable>(_ value: T, _ key: C.Key) throws { try c.encode(value, forKey: key) }
    override func encodeIfPresent(_ value: Bool?, _ key: C.Key) throws { try c.encodeIfPresent(value, forKey: key) }
    override func encodeIfPresent(_ value: String?, _ key: C.Key) throws { try c.encodeIfPresent(value, forKey: key) }
    override func encodeIfPresent(_ value: Double?, _ key: C.Key) throws { try c.encodeIfPresent(value, forKey: key) }
    override func encodeIfPresent(_ value: Float?, _ key: C.Key) throws { try c.encodeIfPresent(value, forKey: key) }
    override func encodeIfPresent(_ value: Int?, _ key: C.Key) throws { try c.encodeIfPresent(value, forKey: key) }
    override func encodeIfPresent(_ value: Int8?, _ key: C.Key) throws { try c.encodeIfPresent(value, forKey: key) }
    override func encodeIfPresent(_ value: Int16?, _ key: C.Key) throws { try c.encodeIfPresent(value, forKey: key) }
    override func encodeIfPresent(_ value: Int32?, _ key: C.Key) throws { try c.encodeIfPresent(value, forKey: key) }
    override func encodeIfPresent(_ value: Int64?, _ key: C.Key) throws { try c.encodeIfPresent(value, forKey: key) }
    override func encodeIfPresent(_ value: UInt?, _ key: C.Key) throws { try c.encodeIfPresent(value, forKey: key) }
    override func encodeIfPresent(_ value: UInt8?, _ key: C.Key) throws { try c.encodeIfPresent(value, forKey: key) }
    override func encodeIfPresent(_ value: UInt16?, _ key: C.Key) throws { try c.encodeIfPresent(value, forKey: key) }
    override func encodeIfPresent(_ value: UInt32?, _ key: C.Key) throws { try c.encodeIfPresent(value, forKey: key) }
    override func encodeIfPresent(_ value: UInt64?, _ key: C.Key) throws { try c.encodeIfPresent(value, forKey: key) }
    override func encodeIfPresent(_ value: Int128?, _ key: C.Key) throws { try c.encodeIfPresent(value, forKey: key) }
    override func encodeIfPresent(_ value: UInt128?, _ key: C.Key) throws { try c.encodeIfPresent(value, forKey: key) }
    override func encodeAnyIfPresent<T: Encodable>(_ value: T?, _ key: C.Key) throws { try c.encodeIfPresent(value, forKey: key) }
    override func encodeConditional<T: AnyObject & Encodable>(_ object: T, _ key: C.Key) throws { try c.encodeConditional(object, forKey: key) }
    override func nested<N: CodingKey>(_ type: N.Type, _ key: C.Key) -> KeyedEncodingContainer<N> { return c.nestedContainer(keyedBy: type, forKey: key) }
    override func nestedUnkeyed(_ key: C.Key) -> any UnkeyedEncodingContainer { return c.nestedUnkeyedContainer(forKey: key) }
    override func superEncoder() -> any Encoder { return c.superEncoder() }
    override func superEncoder(_ key: C.Key) -> any Encoder { return c.superEncoder(forKey: key) }
}

protocol KeyedDecodingContainerProtocol<Key> {
    associatedtype Key: CodingKey
    var codingPath: [any CodingKey] { get }
    var allKeys: [Key] { get }
    func contains(_ key: Key) -> Bool
    func decodeNil(forKey key: Key) throws -> Bool
    func decode(_ type: Bool.Type, forKey key: Key) throws -> Bool
    func decode(_ type: String.Type, forKey key: Key) throws -> String
    func decode(_ type: Double.Type, forKey key: Key) throws -> Double
    func decode(_ type: Float.Type, forKey key: Key) throws -> Float
    func decode(_ type: Int.Type, forKey key: Key) throws -> Int
    func decode(_ type: Int8.Type, forKey key: Key) throws -> Int8
    func decode(_ type: Int16.Type, forKey key: Key) throws -> Int16
    func decode(_ type: Int32.Type, forKey key: Key) throws -> Int32
    func decode(_ type: Int64.Type, forKey key: Key) throws -> Int64
    func decode(_ type: UInt.Type, forKey key: Key) throws -> UInt
    func decode(_ type: UInt8.Type, forKey key: Key) throws -> UInt8
    func decode(_ type: UInt16.Type, forKey key: Key) throws -> UInt16
    func decode(_ type: UInt32.Type, forKey key: Key) throws -> UInt32
    func decode(_ type: UInt64.Type, forKey key: Key) throws -> UInt64
    func decode(_ type: Int128.Type, forKey key: Key) throws -> Int128
    func decode(_ type: UInt128.Type, forKey key: Key) throws -> UInt128
    func decode<T: Decodable>(_ type: T.Type, forKey key: Key) throws -> T
    func decodeIfPresent(_ type: Bool.Type, forKey key: Key) throws -> Bool?
    func decodeIfPresent(_ type: String.Type, forKey key: Key) throws -> String?
    func decodeIfPresent(_ type: Double.Type, forKey key: Key) throws -> Double?
    func decodeIfPresent(_ type: Float.Type, forKey key: Key) throws -> Float?
    func decodeIfPresent(_ type: Int.Type, forKey key: Key) throws -> Int?
    func decodeIfPresent(_ type: Int8.Type, forKey key: Key) throws -> Int8?
    func decodeIfPresent(_ type: Int16.Type, forKey key: Key) throws -> Int16?
    func decodeIfPresent(_ type: Int32.Type, forKey key: Key) throws -> Int32?
    func decodeIfPresent(_ type: Int64.Type, forKey key: Key) throws -> Int64?
    func decodeIfPresent(_ type: UInt.Type, forKey key: Key) throws -> UInt?
    func decodeIfPresent(_ type: UInt8.Type, forKey key: Key) throws -> UInt8?
    func decodeIfPresent(_ type: UInt16.Type, forKey key: Key) throws -> UInt16?
    func decodeIfPresent(_ type: UInt32.Type, forKey key: Key) throws -> UInt32?
    func decodeIfPresent(_ type: UInt64.Type, forKey key: Key) throws -> UInt64?
    func decodeIfPresent(_ type: Int128.Type, forKey key: Key) throws -> Int128?
    func decodeIfPresent(_ type: UInt128.Type, forKey key: Key) throws -> UInt128?
    func decodeIfPresent<T: Decodable>(_ type: T.Type, forKey key: Key) throws -> T?
    func nestedContainer<NestedKey: CodingKey>(keyedBy type: NestedKey.Type, forKey key: Key) throws -> KeyedDecodingContainer<NestedKey>
    func nestedUnkeyedContainer(forKey key: Key) throws -> any UnkeyedDecodingContainer
    func superDecoder() throws -> any Decoder
    func superDecoder(forKey key: Key) throws -> any Decoder
}
extension KeyedDecodingContainerProtocol {
    func decodeIfPresent(_ type: Bool.Type, forKey key: Key) throws -> Bool? {
        if !contains(key) { return nil }
        if try decodeNil(forKey: key) { return nil }
        return try decode(type, forKey: key)
    }
    func decodeIfPresent(_ type: String.Type, forKey key: Key) throws -> String? {
        if !contains(key) { return nil }
        if try decodeNil(forKey: key) { return nil }
        return try decode(type, forKey: key)
    }
    func decodeIfPresent(_ type: Double.Type, forKey key: Key) throws -> Double? {
        if !contains(key) { return nil }
        if try decodeNil(forKey: key) { return nil }
        return try decode(type, forKey: key)
    }
    func decodeIfPresent(_ type: Float.Type, forKey key: Key) throws -> Float? {
        if !contains(key) { return nil }
        if try decodeNil(forKey: key) { return nil }
        return try decode(type, forKey: key)
    }
    func decodeIfPresent(_ type: Int.Type, forKey key: Key) throws -> Int? {
        if !contains(key) { return nil }
        if try decodeNil(forKey: key) { return nil }
        return try decode(type, forKey: key)
    }
    func decodeIfPresent(_ type: Int8.Type, forKey key: Key) throws -> Int8? {
        if !contains(key) { return nil }
        if try decodeNil(forKey: key) { return nil }
        return try decode(type, forKey: key)
    }
    func decodeIfPresent(_ type: Int16.Type, forKey key: Key) throws -> Int16? {
        if !contains(key) { return nil }
        if try decodeNil(forKey: key) { return nil }
        return try decode(type, forKey: key)
    }
    func decodeIfPresent(_ type: Int32.Type, forKey key: Key) throws -> Int32? {
        if !contains(key) { return nil }
        if try decodeNil(forKey: key) { return nil }
        return try decode(type, forKey: key)
    }
    func decodeIfPresent(_ type: Int64.Type, forKey key: Key) throws -> Int64? {
        if !contains(key) { return nil }
        if try decodeNil(forKey: key) { return nil }
        return try decode(type, forKey: key)
    }
    func decodeIfPresent(_ type: UInt.Type, forKey key: Key) throws -> UInt? {
        if !contains(key) { return nil }
        if try decodeNil(forKey: key) { return nil }
        return try decode(type, forKey: key)
    }
    func decodeIfPresent(_ type: UInt8.Type, forKey key: Key) throws -> UInt8? {
        if !contains(key) { return nil }
        if try decodeNil(forKey: key) { return nil }
        return try decode(type, forKey: key)
    }
    func decodeIfPresent(_ type: UInt16.Type, forKey key: Key) throws -> UInt16? {
        if !contains(key) { return nil }
        if try decodeNil(forKey: key) { return nil }
        return try decode(type, forKey: key)
    }
    func decodeIfPresent(_ type: UInt32.Type, forKey key: Key) throws -> UInt32? {
        if !contains(key) { return nil }
        if try decodeNil(forKey: key) { return nil }
        return try decode(type, forKey: key)
    }
    func decodeIfPresent(_ type: UInt64.Type, forKey key: Key) throws -> UInt64? {
        if !contains(key) { return nil }
        if try decodeNil(forKey: key) { return nil }
        return try decode(type, forKey: key)
    }
    func decodeIfPresent(_ type: Int128.Type, forKey key: Key) throws -> Int128? {
        if !contains(key) { return nil }
        if try decodeNil(forKey: key) { return nil }
        return try decode(type, forKey: key)
    }
    func decodeIfPresent(_ type: UInt128.Type, forKey key: Key) throws -> UInt128? {
        if !contains(key) { return nil }
        if try decodeNil(forKey: key) { return nil }
        return try decode(type, forKey: key)
    }
    func decodeIfPresent<T: Decodable>(_ type: T.Type, forKey key: Key) throws -> T? {
        if !contains(key) { return nil }
        if try decodeNil(forKey: key) { return nil }
        return try decode(type, forKey: key)
    }
}

struct KeyedDecodingContainer<K: CodingKey>: KeyedDecodingContainerProtocol {
    typealias Key = K
    let _box: _KeyedDecodingBase<K>
    init<C: KeyedDecodingContainerProtocol>(_ container: C) where C.Key == K { _box = _KeyedDecodingBox(container) }
    var codingPath: [any CodingKey] { return _box.codingPath }
    var allKeys: [K] { return _box.allKeys }
    func contains(_ key: K) -> Bool { return _box.contains(key) }
    func decodeNil(forKey key: K) throws -> Bool { return try _box.decodeNil(key) }
    func decode(_ type: Bool.Type, forKey key: K) throws -> Bool { return try _box.decode(type, key) }
    func decode(_ type: String.Type, forKey key: K) throws -> String { return try _box.decode(type, key) }
    func decode(_ type: Double.Type, forKey key: K) throws -> Double { return try _box.decode(type, key) }
    func decode(_ type: Float.Type, forKey key: K) throws -> Float { return try _box.decode(type, key) }
    func decode(_ type: Int.Type, forKey key: K) throws -> Int { return try _box.decode(type, key) }
    func decode(_ type: Int8.Type, forKey key: K) throws -> Int8 { return try _box.decode(type, key) }
    func decode(_ type: Int16.Type, forKey key: K) throws -> Int16 { return try _box.decode(type, key) }
    func decode(_ type: Int32.Type, forKey key: K) throws -> Int32 { return try _box.decode(type, key) }
    func decode(_ type: Int64.Type, forKey key: K) throws -> Int64 { return try _box.decode(type, key) }
    func decode(_ type: UInt.Type, forKey key: K) throws -> UInt { return try _box.decode(type, key) }
    func decode(_ type: UInt8.Type, forKey key: K) throws -> UInt8 { return try _box.decode(type, key) }
    func decode(_ type: UInt16.Type, forKey key: K) throws -> UInt16 { return try _box.decode(type, key) }
    func decode(_ type: UInt32.Type, forKey key: K) throws -> UInt32 { return try _box.decode(type, key) }
    func decode(_ type: UInt64.Type, forKey key: K) throws -> UInt64 { return try _box.decode(type, key) }
    func decode(_ type: Int128.Type, forKey key: K) throws -> Int128 { return try _box.decode(type, key) }
    func decode(_ type: UInt128.Type, forKey key: K) throws -> UInt128 { return try _box.decode(type, key) }
    func decode<T: Decodable>(_ type: T.Type, forKey key: K) throws -> T { return try _box.decodeAny(type, key) }
    func decodeIfPresent(_ type: Bool.Type, forKey key: K) throws -> Bool? { return try _box.decodeIfPresent(type, key) }
    func decodeIfPresent(_ type: String.Type, forKey key: K) throws -> String? { return try _box.decodeIfPresent(type, key) }
    func decodeIfPresent(_ type: Double.Type, forKey key: K) throws -> Double? { return try _box.decodeIfPresent(type, key) }
    func decodeIfPresent(_ type: Float.Type, forKey key: K) throws -> Float? { return try _box.decodeIfPresent(type, key) }
    func decodeIfPresent(_ type: Int.Type, forKey key: K) throws -> Int? { return try _box.decodeIfPresent(type, key) }
    func decodeIfPresent(_ type: Int8.Type, forKey key: K) throws -> Int8? { return try _box.decodeIfPresent(type, key) }
    func decodeIfPresent(_ type: Int16.Type, forKey key: K) throws -> Int16? { return try _box.decodeIfPresent(type, key) }
    func decodeIfPresent(_ type: Int32.Type, forKey key: K) throws -> Int32? { return try _box.decodeIfPresent(type, key) }
    func decodeIfPresent(_ type: Int64.Type, forKey key: K) throws -> Int64? { return try _box.decodeIfPresent(type, key) }
    func decodeIfPresent(_ type: UInt.Type, forKey key: K) throws -> UInt? { return try _box.decodeIfPresent(type, key) }
    func decodeIfPresent(_ type: UInt8.Type, forKey key: K) throws -> UInt8? { return try _box.decodeIfPresent(type, key) }
    func decodeIfPresent(_ type: UInt16.Type, forKey key: K) throws -> UInt16? { return try _box.decodeIfPresent(type, key) }
    func decodeIfPresent(_ type: UInt32.Type, forKey key: K) throws -> UInt32? { return try _box.decodeIfPresent(type, key) }
    func decodeIfPresent(_ type: UInt64.Type, forKey key: K) throws -> UInt64? { return try _box.decodeIfPresent(type, key) }
    func decodeIfPresent(_ type: Int128.Type, forKey key: K) throws -> Int128? { return try _box.decodeIfPresent(type, key) }
    func decodeIfPresent(_ type: UInt128.Type, forKey key: K) throws -> UInt128? { return try _box.decodeIfPresent(type, key) }
    func decodeIfPresent<T: Decodable>(_ type: T.Type, forKey key: K) throws -> T? { return try _box.decodeAnyIfPresent(type, key) }
    func nestedContainer<NestedKey: CodingKey>(keyedBy type: NestedKey.Type, forKey key: K) throws -> KeyedDecodingContainer<NestedKey> { return try _box.nested(type, key) }
    func nestedUnkeyedContainer(forKey key: K) throws -> any UnkeyedDecodingContainer { return try _box.nestedUnkeyed(key) }
    func superDecoder() throws -> any Decoder { return try _box.superDecoder() }
    func superDecoder(forKey key: K) throws -> any Decoder { return try _box.superDecoder(key) }
    // For what the compiler writes
    func _decode<T: Decodable>(_ key: K) throws -> T { return try decode(T.self, forKey: key) }
    func _decodeIfPresent<T: Decodable>(_ key: K) throws -> T? { return try decodeIfPresent(T.self, forKey: key) }
    func _decode<T: Decodable>(_ name: String) throws -> T { return try decode(T.self, forKey: K(stringValue: name)!) }
    func _decodeIfPresent<T: Decodable>(_ name: String) throws -> T? { return try decodeIfPresent(T.self, forKey: K(stringValue: name)!) }
}
class _KeyedDecodingBase<K: CodingKey> {
    var codingPath: [any CodingKey] { fatalError() }
    var allKeys: [K] { fatalError() }
    func contains(_ key: K) -> Bool { fatalError() }
    func decodeNil(_ key: K) throws -> Bool { fatalError() }
    func decode(_ type: Bool.Type, _ key: K) throws -> Bool { fatalError() }
    func decode(_ type: String.Type, _ key: K) throws -> String { fatalError() }
    func decode(_ type: Double.Type, _ key: K) throws -> Double { fatalError() }
    func decode(_ type: Float.Type, _ key: K) throws -> Float { fatalError() }
    func decode(_ type: Int.Type, _ key: K) throws -> Int { fatalError() }
    func decode(_ type: Int8.Type, _ key: K) throws -> Int8 { fatalError() }
    func decode(_ type: Int16.Type, _ key: K) throws -> Int16 { fatalError() }
    func decode(_ type: Int32.Type, _ key: K) throws -> Int32 { fatalError() }
    func decode(_ type: Int64.Type, _ key: K) throws -> Int64 { fatalError() }
    func decode(_ type: UInt.Type, _ key: K) throws -> UInt { fatalError() }
    func decode(_ type: UInt8.Type, _ key: K) throws -> UInt8 { fatalError() }
    func decode(_ type: UInt16.Type, _ key: K) throws -> UInt16 { fatalError() }
    func decode(_ type: UInt32.Type, _ key: K) throws -> UInt32 { fatalError() }
    func decode(_ type: UInt64.Type, _ key: K) throws -> UInt64 { fatalError() }
    func decode(_ type: Int128.Type, _ key: K) throws -> Int128 { fatalError() }
    func decode(_ type: UInt128.Type, _ key: K) throws -> UInt128 { fatalError() }
    func decodeIfPresent(_ type: Bool.Type, _ key: K) throws -> Bool? { fatalError() }
    func decodeIfPresent(_ type: String.Type, _ key: K) throws -> String? { fatalError() }
    func decodeIfPresent(_ type: Double.Type, _ key: K) throws -> Double? { fatalError() }
    func decodeIfPresent(_ type: Float.Type, _ key: K) throws -> Float? { fatalError() }
    func decodeIfPresent(_ type: Int.Type, _ key: K) throws -> Int? { fatalError() }
    func decodeIfPresent(_ type: Int8.Type, _ key: K) throws -> Int8? { fatalError() }
    func decodeIfPresent(_ type: Int16.Type, _ key: K) throws -> Int16? { fatalError() }
    func decodeIfPresent(_ type: Int32.Type, _ key: K) throws -> Int32? { fatalError() }
    func decodeIfPresent(_ type: Int64.Type, _ key: K) throws -> Int64? { fatalError() }
    func decodeIfPresent(_ type: UInt.Type, _ key: K) throws -> UInt? { fatalError() }
    func decodeIfPresent(_ type: UInt8.Type, _ key: K) throws -> UInt8? { fatalError() }
    func decodeIfPresent(_ type: UInt16.Type, _ key: K) throws -> UInt16? { fatalError() }
    func decodeIfPresent(_ type: UInt32.Type, _ key: K) throws -> UInt32? { fatalError() }
    func decodeIfPresent(_ type: UInt64.Type, _ key: K) throws -> UInt64? { fatalError() }
    func decodeIfPresent(_ type: Int128.Type, _ key: K) throws -> Int128? { fatalError() }
    func decodeIfPresent(_ type: UInt128.Type, _ key: K) throws -> UInt128? { fatalError() }
    func decodeAny<T: Decodable>(_ type: T.Type, _ key: K) throws -> T { fatalError() }
    func decodeAnyIfPresent<T: Decodable>(_ type: T.Type, _ key: K) throws -> T? { fatalError() }
    func nested<N: CodingKey>(_ type: N.Type, _ key: K) throws -> KeyedDecodingContainer<N> { fatalError() }
    func nestedUnkeyed(_ key: K) throws -> any UnkeyedDecodingContainer { fatalError() }
    func superDecoder() throws -> any Decoder { fatalError() }
    func superDecoder(_ key: K) throws -> any Decoder { fatalError() }
}
final class _KeyedDecodingBox<C: KeyedDecodingContainerProtocol>: _KeyedDecodingBase<C.Key> {
    let c: C
    init(_ c: C) { self.c = c }
    override var codingPath: [any CodingKey] { return c.codingPath }
    override var allKeys: [C.Key] { return c.allKeys }
    override func contains(_ key: C.Key) -> Bool { return c.contains(key) }
    override func decodeNil(_ key: C.Key) throws -> Bool { return try c.decodeNil(forKey: key) }
    override func decode(_ type: Bool.Type, _ key: C.Key) throws -> Bool { return try c.decode(type, forKey: key) }
    override func decode(_ type: String.Type, _ key: C.Key) throws -> String { return try c.decode(type, forKey: key) }
    override func decode(_ type: Double.Type, _ key: C.Key) throws -> Double { return try c.decode(type, forKey: key) }
    override func decode(_ type: Float.Type, _ key: C.Key) throws -> Float { return try c.decode(type, forKey: key) }
    override func decode(_ type: Int.Type, _ key: C.Key) throws -> Int { return try c.decode(type, forKey: key) }
    override func decode(_ type: Int8.Type, _ key: C.Key) throws -> Int8 { return try c.decode(type, forKey: key) }
    override func decode(_ type: Int16.Type, _ key: C.Key) throws -> Int16 { return try c.decode(type, forKey: key) }
    override func decode(_ type: Int32.Type, _ key: C.Key) throws -> Int32 { return try c.decode(type, forKey: key) }
    override func decode(_ type: Int64.Type, _ key: C.Key) throws -> Int64 { return try c.decode(type, forKey: key) }
    override func decode(_ type: UInt.Type, _ key: C.Key) throws -> UInt { return try c.decode(type, forKey: key) }
    override func decode(_ type: UInt8.Type, _ key: C.Key) throws -> UInt8 { return try c.decode(type, forKey: key) }
    override func decode(_ type: UInt16.Type, _ key: C.Key) throws -> UInt16 { return try c.decode(type, forKey: key) }
    override func decode(_ type: UInt32.Type, _ key: C.Key) throws -> UInt32 { return try c.decode(type, forKey: key) }
    override func decode(_ type: UInt64.Type, _ key: C.Key) throws -> UInt64 { return try c.decode(type, forKey: key) }
    override func decode(_ type: Int128.Type, _ key: C.Key) throws -> Int128 { return try c.decode(type, forKey: key) }
    override func decode(_ type: UInt128.Type, _ key: C.Key) throws -> UInt128 { return try c.decode(type, forKey: key) }
    override func decodeIfPresent(_ type: Bool.Type, _ key: C.Key) throws -> Bool? { return try c.decodeIfPresent(type, forKey: key) }
    override func decodeIfPresent(_ type: String.Type, _ key: C.Key) throws -> String? { return try c.decodeIfPresent(type, forKey: key) }
    override func decodeIfPresent(_ type: Double.Type, _ key: C.Key) throws -> Double? { return try c.decodeIfPresent(type, forKey: key) }
    override func decodeIfPresent(_ type: Float.Type, _ key: C.Key) throws -> Float? { return try c.decodeIfPresent(type, forKey: key) }
    override func decodeIfPresent(_ type: Int.Type, _ key: C.Key) throws -> Int? { return try c.decodeIfPresent(type, forKey: key) }
    override func decodeIfPresent(_ type: Int8.Type, _ key: C.Key) throws -> Int8? { return try c.decodeIfPresent(type, forKey: key) }
    override func decodeIfPresent(_ type: Int16.Type, _ key: C.Key) throws -> Int16? { return try c.decodeIfPresent(type, forKey: key) }
    override func decodeIfPresent(_ type: Int32.Type, _ key: C.Key) throws -> Int32? { return try c.decodeIfPresent(type, forKey: key) }
    override func decodeIfPresent(_ type: Int64.Type, _ key: C.Key) throws -> Int64? { return try c.decodeIfPresent(type, forKey: key) }
    override func decodeIfPresent(_ type: UInt.Type, _ key: C.Key) throws -> UInt? { return try c.decodeIfPresent(type, forKey: key) }
    override func decodeIfPresent(_ type: UInt8.Type, _ key: C.Key) throws -> UInt8? { return try c.decodeIfPresent(type, forKey: key) }
    override func decodeIfPresent(_ type: UInt16.Type, _ key: C.Key) throws -> UInt16? { return try c.decodeIfPresent(type, forKey: key) }
    override func decodeIfPresent(_ type: UInt32.Type, _ key: C.Key) throws -> UInt32? { return try c.decodeIfPresent(type, forKey: key) }
    override func decodeIfPresent(_ type: UInt64.Type, _ key: C.Key) throws -> UInt64? { return try c.decodeIfPresent(type, forKey: key) }
    override func decodeIfPresent(_ type: Int128.Type, _ key: C.Key) throws -> Int128? { return try c.decodeIfPresent(type, forKey: key) }
    override func decodeIfPresent(_ type: UInt128.Type, _ key: C.Key) throws -> UInt128? { return try c.decodeIfPresent(type, forKey: key) }
    override func decodeAny<T: Decodable>(_ type: T.Type, _ key: C.Key) throws -> T { return try c.decode(type, forKey: key) }
    override func decodeAnyIfPresent<T: Decodable>(_ type: T.Type, _ key: C.Key) throws -> T? { return try c.decodeIfPresent(type, forKey: key) }
    override func nested<N: CodingKey>(_ type: N.Type, _ key: C.Key) throws -> KeyedDecodingContainer<N> { return try c.nestedContainer(keyedBy: type, forKey: key) }
    override func nestedUnkeyed(_ key: C.Key) throws -> any UnkeyedDecodingContainer { return try c.nestedUnkeyedContainer(forKey: key) }
    override func superDecoder() throws -> any Decoder { return try c.superDecoder() }
    override func superDecoder(_ key: C.Key) throws -> any Decoder { return try c.superDecoder(forKey: key) }
}

protocol UnkeyedEncodingContainer {
    var codingPath: [any CodingKey] { get }
    var count: Int { get }
    mutating func encodeNil() throws
    mutating func encode(_ value: Bool) throws
    mutating func encode(_ value: String) throws
    mutating func encode(_ value: Double) throws
    mutating func encode(_ value: Float) throws
    mutating func encode(_ value: Int) throws
    mutating func encode(_ value: Int8) throws
    mutating func encode(_ value: Int16) throws
    mutating func encode(_ value: Int32) throws
    mutating func encode(_ value: Int64) throws
    mutating func encode(_ value: UInt) throws
    mutating func encode(_ value: UInt8) throws
    mutating func encode(_ value: UInt16) throws
    mutating func encode(_ value: UInt32) throws
    mutating func encode(_ value: UInt64) throws
    mutating func encode(_ value: Int128) throws
    mutating func encode(_ value: UInt128) throws
    mutating func encode<T: Encodable>(_ value: T) throws
    mutating func encodeConditional<T: AnyObject & Encodable>(_ object: T) throws
    mutating func encode<T: Sequence>(contentsOf sequence: T) throws where T.Element: Encodable
    mutating func nestedContainer<NestedKey: CodingKey>(keyedBy keyType: NestedKey.Type) -> KeyedEncodingContainer<NestedKey>
    mutating func nestedUnkeyedContainer() -> any UnkeyedEncodingContainer
    mutating func superEncoder() -> any Encoder
}
extension UnkeyedEncodingContainer {
    mutating func encodeConditional<T: AnyObject & Encodable>(_ object: T) throws { try encode(object) }
    mutating func encode<T: Sequence>(contentsOf sequence: T) throws where T.Element: Encodable { for one in sequence { try encode(one) } }
}
protocol UnkeyedDecodingContainer {
    var codingPath: [any CodingKey] { get }
    var count: Int? { get }
    var isAtEnd: Bool { get }
    var currentIndex: Int { get }
    mutating func decodeNil() throws -> Bool
    mutating func decode(_ type: Bool.Type) throws -> Bool
    mutating func decode(_ type: String.Type) throws -> String
    mutating func decode(_ type: Double.Type) throws -> Double
    mutating func decode(_ type: Float.Type) throws -> Float
    mutating func decode(_ type: Int.Type) throws -> Int
    mutating func decode(_ type: Int8.Type) throws -> Int8
    mutating func decode(_ type: Int16.Type) throws -> Int16
    mutating func decode(_ type: Int32.Type) throws -> Int32
    mutating func decode(_ type: Int64.Type) throws -> Int64
    mutating func decode(_ type: UInt.Type) throws -> UInt
    mutating func decode(_ type: UInt8.Type) throws -> UInt8
    mutating func decode(_ type: UInt16.Type) throws -> UInt16
    mutating func decode(_ type: UInt32.Type) throws -> UInt32
    mutating func decode(_ type: UInt64.Type) throws -> UInt64
    mutating func decode(_ type: Int128.Type) throws -> Int128
    mutating func decode(_ type: UInt128.Type) throws -> UInt128
    mutating func decode<T: Decodable>(_ type: T.Type) throws -> T
    mutating func decodeIfPresent(_ type: Bool.Type) throws -> Bool?
    mutating func decodeIfPresent(_ type: String.Type) throws -> String?
    mutating func decodeIfPresent(_ type: Double.Type) throws -> Double?
    mutating func decodeIfPresent(_ type: Float.Type) throws -> Float?
    mutating func decodeIfPresent(_ type: Int.Type) throws -> Int?
    mutating func decodeIfPresent(_ type: Int8.Type) throws -> Int8?
    mutating func decodeIfPresent(_ type: Int16.Type) throws -> Int16?
    mutating func decodeIfPresent(_ type: Int32.Type) throws -> Int32?
    mutating func decodeIfPresent(_ type: Int64.Type) throws -> Int64?
    mutating func decodeIfPresent(_ type: UInt.Type) throws -> UInt?
    mutating func decodeIfPresent(_ type: UInt8.Type) throws -> UInt8?
    mutating func decodeIfPresent(_ type: UInt16.Type) throws -> UInt16?
    mutating func decodeIfPresent(_ type: UInt32.Type) throws -> UInt32?
    mutating func decodeIfPresent(_ type: UInt64.Type) throws -> UInt64?
    mutating func decodeIfPresent(_ type: Int128.Type) throws -> Int128?
    mutating func decodeIfPresent(_ type: UInt128.Type) throws -> UInt128?
    mutating func decodeIfPresent<T: Decodable>(_ type: T.Type) throws -> T?
    mutating func nestedContainer<NestedKey: CodingKey>(keyedBy type: NestedKey.Type) throws -> KeyedDecodingContainer<NestedKey>
    mutating func nestedUnkeyedContainer() throws -> any UnkeyedDecodingContainer
    mutating func superDecoder() throws -> any Decoder
}
extension UnkeyedDecodingContainer {
    mutating func decodeIfPresent(_ type: Bool.Type) throws -> Bool? {
        if isAtEnd { return nil }
        if try decodeNil() { return nil }
        return try decode(type)
    }
    mutating func decodeIfPresent(_ type: String.Type) throws -> String? {
        if isAtEnd { return nil }
        if try decodeNil() { return nil }
        return try decode(type)
    }
    mutating func decodeIfPresent(_ type: Double.Type) throws -> Double? {
        if isAtEnd { return nil }
        if try decodeNil() { return nil }
        return try decode(type)
    }
    mutating func decodeIfPresent(_ type: Float.Type) throws -> Float? {
        if isAtEnd { return nil }
        if try decodeNil() { return nil }
        return try decode(type)
    }
    mutating func decodeIfPresent(_ type: Int.Type) throws -> Int? {
        if isAtEnd { return nil }
        if try decodeNil() { return nil }
        return try decode(type)
    }
    mutating func decodeIfPresent(_ type: Int8.Type) throws -> Int8? {
        if isAtEnd { return nil }
        if try decodeNil() { return nil }
        return try decode(type)
    }
    mutating func decodeIfPresent(_ type: Int16.Type) throws -> Int16? {
        if isAtEnd { return nil }
        if try decodeNil() { return nil }
        return try decode(type)
    }
    mutating func decodeIfPresent(_ type: Int32.Type) throws -> Int32? {
        if isAtEnd { return nil }
        if try decodeNil() { return nil }
        return try decode(type)
    }
    mutating func decodeIfPresent(_ type: Int64.Type) throws -> Int64? {
        if isAtEnd { return nil }
        if try decodeNil() { return nil }
        return try decode(type)
    }
    mutating func decodeIfPresent(_ type: UInt.Type) throws -> UInt? {
        if isAtEnd { return nil }
        if try decodeNil() { return nil }
        return try decode(type)
    }
    mutating func decodeIfPresent(_ type: UInt8.Type) throws -> UInt8? {
        if isAtEnd { return nil }
        if try decodeNil() { return nil }
        return try decode(type)
    }
    mutating func decodeIfPresent(_ type: UInt16.Type) throws -> UInt16? {
        if isAtEnd { return nil }
        if try decodeNil() { return nil }
        return try decode(type)
    }
    mutating func decodeIfPresent(_ type: UInt32.Type) throws -> UInt32? {
        if isAtEnd { return nil }
        if try decodeNil() { return nil }
        return try decode(type)
    }
    mutating func decodeIfPresent(_ type: UInt64.Type) throws -> UInt64? {
        if isAtEnd { return nil }
        if try decodeNil() { return nil }
        return try decode(type)
    }
    mutating func decodeIfPresent(_ type: Int128.Type) throws -> Int128? {
        if isAtEnd { return nil }
        if try decodeNil() { return nil }
        return try decode(type)
    }
    mutating func decodeIfPresent(_ type: UInt128.Type) throws -> UInt128? {
        if isAtEnd { return nil }
        if try decodeNil() { return nil }
        return try decode(type)
    }
    mutating func decodeIfPresent<T: Decodable>(_ type: T.Type) throws -> T? {
        if isAtEnd { return nil }
        if try decodeNil() { return nil }
        return try decode(type)
    }
}
protocol SingleValueEncodingContainer {
    var codingPath: [any CodingKey] { get }
    mutating func encodeNil() throws
    mutating func encode(_ value: Bool) throws
    mutating func encode(_ value: String) throws
    mutating func encode(_ value: Double) throws
    mutating func encode(_ value: Float) throws
    mutating func encode(_ value: Int) throws
    mutating func encode(_ value: Int8) throws
    mutating func encode(_ value: Int16) throws
    mutating func encode(_ value: Int32) throws
    mutating func encode(_ value: Int64) throws
    mutating func encode(_ value: UInt) throws
    mutating func encode(_ value: UInt8) throws
    mutating func encode(_ value: UInt16) throws
    mutating func encode(_ value: UInt32) throws
    mutating func encode(_ value: UInt64) throws
    mutating func encode(_ value: Int128) throws
    mutating func encode(_ value: UInt128) throws
    mutating func encode<T: Encodable>(_ value: T) throws
}
protocol SingleValueDecodingContainer {
    var codingPath: [any CodingKey] { get }
    func decodeNil() -> Bool
    func decode(_ type: Bool.Type) throws -> Bool
    func decode(_ type: String.Type) throws -> String
    func decode(_ type: Double.Type) throws -> Double
    func decode(_ type: Float.Type) throws -> Float
    func decode(_ type: Int.Type) throws -> Int
    func decode(_ type: Int8.Type) throws -> Int8
    func decode(_ type: Int16.Type) throws -> Int16
    func decode(_ type: Int32.Type) throws -> Int32
    func decode(_ type: Int64.Type) throws -> Int64
    func decode(_ type: UInt.Type) throws -> UInt
    func decode(_ type: UInt8.Type) throws -> UInt8
    func decode(_ type: UInt16.Type) throws -> UInt16
    func decode(_ type: UInt32.Type) throws -> UInt32
    func decode(_ type: UInt64.Type) throws -> UInt64
    func decode(_ type: Int128.Type) throws -> Int128
    func decode(_ type: UInt128.Type) throws -> UInt128
    func decode<T: Decodable>(_ type: T.Type) throws -> T
}

enum EncodingError: Error {
    struct Context: Sendable {
        let codingPath: [any CodingKey]
        let debugDescription: String
        let underlyingError: (any Error)?
        init(codingPath: [any CodingKey], debugDescription: String, underlyingError: (any Error)? = nil) {
            self.codingPath = codingPath
            self.debugDescription = debugDescription
            self.underlyingError = underlyingError
        }
    }
    case invalidValue(Any, Context)
}
enum DecodingError: Error {
    struct Context: Sendable {
        let codingPath: [any CodingKey]
        let debugDescription: String
        let underlyingError: (any Error)?
        init(codingPath: [any CodingKey], debugDescription: String, underlyingError: (any Error)? = nil) {
            self.codingPath = codingPath
            self.debugDescription = debugDescription
            self.underlyingError = underlyingError
        }
    }
    case typeMismatch(Any.Type, Context)
    case valueNotFound(Any.Type, Context)
    case keyNotFound(any CodingKey, Context)
    case dataCorrupted(Context)
    static func dataCorruptedError<C: KeyedDecodingContainerProtocol>(forKey key: C.Key, in container: C, debugDescription: String) -> DecodingError {
        return .dataCorrupted(Context(codingPath: container.codingPath + [key], debugDescription: debugDescription))
    }
    static func dataCorruptedError(in container: any UnkeyedDecodingContainer, debugDescription: String) -> DecodingError {
        return .dataCorrupted(Context(codingPath: container.codingPath, debugDescription: debugDescription))
    }
    static func dataCorruptedError(in container: any SingleValueDecodingContainer, debugDescription: String) -> DecodingError {
        return .dataCorrupted(Context(codingPath: container.codingPath, debugDescription: debugDescription))
    }
}

extension CodingKey {
    // Names that have what a path is written with are put in backticks.
    var _escaped: String {
        let name = stringValue
        var special = false
        for c in name.utf8 where c == 46 || c == 92 || c == 96 { special = true }
        if !special { return name }
        var out = "`"
        for c in name {
            if c == "\\" || c == "`" { out += "\\" }
            out.append(c)
        }
        return out + "`"
    }
}
func _codingProblem(_ what: String, _ path: [any CodingKey], _ text: String, _ under: (any Error)?) -> String {
    var out = what
    if !path.isEmpty {
        out += ". Path: "
        var first = true
        for key in path {
            if let i = key.intValue {
                out += "[" + i.description + "]"
            } else {
                if !first { out += "." }
                out += key._escaped
            }
            first = false
        }
    }
    if !text.isEmpty { out += ". Debug description: " + text }
    if let one = under { out += ". Underlying error: " + String(describing: one) }
    return out
}
extension EncodingError {
    var _domain: String { return "NSCocoaErrorDomain" }
    var _code: Int { return 4866 }
}
extension DecodingError {
    var _domain: String { return "NSCocoaErrorDomain" }
    var _code: Int {
        switch self {
        case .keyNotFound, .valueNotFound: return 4865
        case .typeMismatch, .dataCorrupted: return 4864
        }
    }
}
extension EncodingError: CustomDebugStringConvertible {
    var debugDescription: String {
        switch self {
        case let .invalidValue(value, c):
            return _codingProblem("EncodingError.invalidValue: \(String(reflecting: value)) (\(type(of: value)))", c.codingPath, c.debugDescription, c.underlyingError)
        }
    }
}
extension DecodingError: CustomDebugStringConvertible {
    var debugDescription: String {
        switch self {
        case let .typeMismatch(type, c):
            return _codingProblem("DecodingError.typeMismatch: Expected value of type \(type)", c.codingPath, c.debugDescription, c.underlyingError)
        case let .valueNotFound(type, c):
            return _codingProblem("DecodingError.valueNotFound: Expected value of type \(type)", c.codingPath, c.debugDescription, c.underlyingError)
        case let .keyNotFound(key, c):
            return _codingProblem("DecodingError.keyNotFound: Key '\(key.stringValue)' not found in keyed decoding container", c.codingPath, c.debugDescription, c.underlyingError)
        case let .dataCorrupted(c):
            return _codingProblem("DecodingError.dataCorrupted: Data was corrupted", c.codingPath, c.debugDescription, c.underlyingError)
        }
    }
}

// The types of what is kept, from who would read it: nobody does.
func _decodeType<W, T>(_ read: (W) -> T) -> T.Type { return T.self }
func _decodeIfPresentType<W, T>(_ read: (W) -> T?) -> T.Type { return T.self }
func _encode<T>(_ value: T, _ write: (T) throws -> Void) throws { try write(value) }
func _encode<T>(_ value: T?, _ write: (T) throws -> Void) throws { if let value = value { try write(value) } }

// A key by its name alone, for what the compiler writes for enums with values
struct _NamedKey: CodingKey {
    let stringValue: String
    init(_ name: String) { stringValue = name }
    init?(stringValue: String) { self.stringValue = stringValue }
    var intValue: Int? { return nil }
    init?(intValue: Int) { return nil }
}
func _onlyKey<K: CodingKey, T>(_ c: KeyedDecodingContainer<K>, _ decoder: any Decoder, _ whole: T.Type) throws -> K {
    let all = c.allKeys
    if all.count != 1 {
        throw DecodingError.typeMismatch(T.self, DecodingError.Context(codingPath: decoder.codingPath, debugDescription: "Invalid number of keys found, expected one."))
    }
    return all[0]
}

extension RawRepresentable where Self: Decodable, RawValue: Decodable {
    init(_raw decoder: any Decoder) throws {
        let raw = try decoder.singleValueContainer().decode(RawValue.self)
        guard let made = Self(rawValue: raw) else {
            throw DecodingError.dataCorrupted(DecodingError.Context(codingPath: decoder.codingPath, debugDescription: "Cannot initialize \(_typeName(Self.self, false)) from invalid \(_typeName(RawValue.self, false)) value \(raw)"))
        }
        self = made
    }
}
extension RawRepresentable where Self: Encodable, RawValue == Bool { func encode(to encoder: any Encoder) throws { var c = encoder.singleValueContainer(); try c.encode(rawValue) } }
extension RawRepresentable where Self: Decodable, RawValue == Bool { init(from decoder: any Decoder) throws { try self.init(_raw: decoder) } }
extension RawRepresentable where Self: Encodable, RawValue == String { func encode(to encoder: any Encoder) throws { var c = encoder.singleValueContainer(); try c.encode(rawValue) } }
extension RawRepresentable where Self: Decodable, RawValue == String { init(from decoder: any Decoder) throws { try self.init(_raw: decoder) } }
extension RawRepresentable where Self: Encodable, RawValue == Double { func encode(to encoder: any Encoder) throws { var c = encoder.singleValueContainer(); try c.encode(rawValue) } }
extension RawRepresentable where Self: Decodable, RawValue == Double { init(from decoder: any Decoder) throws { try self.init(_raw: decoder) } }
extension RawRepresentable where Self: Encodable, RawValue == Float { func encode(to encoder: any Encoder) throws { var c = encoder.singleValueContainer(); try c.encode(rawValue) } }
extension RawRepresentable where Self: Decodable, RawValue == Float { init(from decoder: any Decoder) throws { try self.init(_raw: decoder) } }
extension RawRepresentable where Self: Encodable, RawValue == Int { func encode(to encoder: any Encoder) throws { var c = encoder.singleValueContainer(); try c.encode(rawValue) } }
extension RawRepresentable where Self: Decodable, RawValue == Int { init(from decoder: any Decoder) throws { try self.init(_raw: decoder) } }
extension RawRepresentable where Self: Encodable, RawValue == Int8 { func encode(to encoder: any Encoder) throws { var c = encoder.singleValueContainer(); try c.encode(rawValue) } }
extension RawRepresentable where Self: Decodable, RawValue == Int8 { init(from decoder: any Decoder) throws { try self.init(_raw: decoder) } }
extension RawRepresentable where Self: Encodable, RawValue == Int16 { func encode(to encoder: any Encoder) throws { var c = encoder.singleValueContainer(); try c.encode(rawValue) } }
extension RawRepresentable where Self: Decodable, RawValue == Int16 { init(from decoder: any Decoder) throws { try self.init(_raw: decoder) } }
extension RawRepresentable where Self: Encodable, RawValue == Int32 { func encode(to encoder: any Encoder) throws { var c = encoder.singleValueContainer(); try c.encode(rawValue) } }
extension RawRepresentable where Self: Decodable, RawValue == Int32 { init(from decoder: any Decoder) throws { try self.init(_raw: decoder) } }
extension RawRepresentable where Self: Encodable, RawValue == Int64 { func encode(to encoder: any Encoder) throws { var c = encoder.singleValueContainer(); try c.encode(rawValue) } }
extension RawRepresentable where Self: Decodable, RawValue == Int64 { init(from decoder: any Decoder) throws { try self.init(_raw: decoder) } }
extension RawRepresentable where Self: Encodable, RawValue == UInt { func encode(to encoder: any Encoder) throws { var c = encoder.singleValueContainer(); try c.encode(rawValue) } }
extension RawRepresentable where Self: Decodable, RawValue == UInt { init(from decoder: any Decoder) throws { try self.init(_raw: decoder) } }
extension RawRepresentable where Self: Encodable, RawValue == UInt8 { func encode(to encoder: any Encoder) throws { var c = encoder.singleValueContainer(); try c.encode(rawValue) } }
extension RawRepresentable where Self: Decodable, RawValue == UInt8 { init(from decoder: any Decoder) throws { try self.init(_raw: decoder) } }
extension RawRepresentable where Self: Encodable, RawValue == UInt16 { func encode(to encoder: any Encoder) throws { var c = encoder.singleValueContainer(); try c.encode(rawValue) } }
extension RawRepresentable where Self: Decodable, RawValue == UInt16 { init(from decoder: any Decoder) throws { try self.init(_raw: decoder) } }
extension RawRepresentable where Self: Encodable, RawValue == UInt32 { func encode(to encoder: any Encoder) throws { var c = encoder.singleValueContainer(); try c.encode(rawValue) } }
extension RawRepresentable where Self: Decodable, RawValue == UInt32 { init(from decoder: any Decoder) throws { try self.init(_raw: decoder) } }
extension RawRepresentable where Self: Encodable, RawValue == UInt64 { func encode(to encoder: any Encoder) throws { var c = encoder.singleValueContainer(); try c.encode(rawValue) } }
extension RawRepresentable where Self: Decodable, RawValue == UInt64 { init(from decoder: any Decoder) throws { try self.init(_raw: decoder) } }
extension RawRepresentable where Self: Encodable, RawValue == Int128 { func encode(to encoder: any Encoder) throws { var c = encoder.singleValueContainer(); try c.encode(rawValue) } }
extension RawRepresentable where Self: Decodable, RawValue == Int128 { init(from decoder: any Decoder) throws { try self.init(_raw: decoder) } }
extension RawRepresentable where Self: Encodable, RawValue == UInt128 { func encode(to encoder: any Encoder) throws { var c = encoder.singleValueContainer(); try c.encode(rawValue) } }
extension RawRepresentable where Self: Decodable, RawValue == UInt128 { init(from decoder: any Decoder) throws { try self.init(_raw: decoder) } }
extension String: Codable {
    init(from decoder: any Decoder) throws { self = try decoder.singleValueContainer().decode(String.self) }
    func encode(to encoder: any Encoder) throws { var c = encoder.singleValueContainer(); try c.encode(self) }
}
extension Range: Codable where Bound: Codable {
    init(from decoder: any Decoder) throws {
        var c = try decoder.unkeyedContainer()
        let low = try c.decode(Bound.self)
        let high = try c.decode(Bound.self)
        if !(low <= high) {
            throw DecodingError.dataCorrupted(DecodingError.Context(codingPath: decoder.codingPath, debugDescription: "Cannot initialize \(Range.self) with a lowerBound (\(low)) greater than upperBound (\(high))"))
        }
        self.init(uncheckedBounds: (lower: low, upper: high))
    }
    func encode(to encoder: any Encoder) throws {
        var c = encoder.unkeyedContainer()
        try c.encode(lowerBound)
        try c.encode(upperBound)
    }
}
extension PartialRangeUpTo: Codable where Bound: Codable {
    init(from decoder: any Decoder) throws { var c = try decoder.unkeyedContainer(); self.init(try c.decode(Bound.self)) }
    func encode(to encoder: any Encoder) throws { var c = encoder.unkeyedContainer(); try c.encode(upperBound) }
}
extension PartialRangeThrough: Codable where Bound: Codable {
    init(from decoder: any Decoder) throws { var c = try decoder.unkeyedContainer(); self.init(try c.decode(Bound.self)) }
    func encode(to encoder: any Encoder) throws { var c = encoder.unkeyedContainer(); try c.encode(upperBound) }
}
extension PartialRangeFrom: Codable where Bound: Codable {
    init(from decoder: any Decoder) throws { var c = try decoder.unkeyedContainer(); self.init(try c.decode(Bound.self)) }
    func encode(to encoder: any Encoder) throws { var c = encoder.unkeyedContainer(); try c.encode(lowerBound) }
}
extension ClosedRange: Codable where Bound: Codable {
    init(from decoder: any Decoder) throws {
        var c = try decoder.unkeyedContainer()
        let low = try c.decode(Bound.self)
        let high = try c.decode(Bound.self)
        if !(low <= high) {
            throw DecodingError.dataCorrupted(DecodingError.Context(codingPath: decoder.codingPath, debugDescription: "Cannot initialize \(ClosedRange.self) with a lowerBound (\(low)) greater than upperBound (\(high))"))
        }
        self.init(uncheckedBounds: (lower: low, upper: high))
    }
    func encode(to encoder: any Encoder) throws {
        var c = encoder.unkeyedContainer()
        try c.encode(lowerBound)
        try c.encode(upperBound)
    }
}

// ---- integers of 128 bits, where a container has nothing for them ----

extension KeyedEncodingContainerProtocol {
    mutating func encode(_ value: Int128, forKey key: Key) throws { throw EncodingError.invalidValue(value, EncodingError.Context(codingPath: codingPath + [key], debugDescription: "Encoder has not implemented support for Int128")) }
    mutating func encode(_ value: UInt128, forKey key: Key) throws { throw EncodingError.invalidValue(value, EncodingError.Context(codingPath: codingPath + [key], debugDescription: "Encoder has not implemented support for UInt128")) }
}
extension UnkeyedEncodingContainer {
    mutating func encode(_ value: Int128) throws { throw EncodingError.invalidValue(value, EncodingError.Context(codingPath: codingPath, debugDescription: "Encoder has not implemented support for Int128")) }
    mutating func encode(_ value: UInt128) throws { throw EncodingError.invalidValue(value, EncodingError.Context(codingPath: codingPath, debugDescription: "Encoder has not implemented support for UInt128")) }
}
extension SingleValueEncodingContainer {
    mutating func encode(_ value: Int128) throws { throw EncodingError.invalidValue(value, EncodingError.Context(codingPath: codingPath, debugDescription: "Encoder has not implemented support for Int128")) }
    mutating func encode(_ value: UInt128) throws { throw EncodingError.invalidValue(value, EncodingError.Context(codingPath: codingPath, debugDescription: "Encoder has not implemented support for UInt128")) }
}
extension KeyedDecodingContainerProtocol {
    func decode(_ type: Int128.Type, forKey key: Key) throws -> Int128 { throw DecodingError.typeMismatch(Int128.self, DecodingError.Context(codingPath: codingPath + [key], debugDescription: "Decoder has not implemented support for Int128")) }
    func decode(_ type: UInt128.Type, forKey key: Key) throws -> UInt128 { throw DecodingError.typeMismatch(UInt128.self, DecodingError.Context(codingPath: codingPath + [key], debugDescription: "Decoder has not implemented support for UInt128")) }
}
extension UnkeyedDecodingContainer {
    mutating func decode(_ type: Int128.Type) throws -> Int128 { throw DecodingError.typeMismatch(Int128.self, DecodingError.Context(codingPath: codingPath, debugDescription: "Decoder has not implemented support for Int128")) }
    mutating func decode(_ type: UInt128.Type) throws -> UInt128 { throw DecodingError.typeMismatch(UInt128.self, DecodingError.Context(codingPath: codingPath, debugDescription: "Decoder has not implemented support for UInt128")) }
}
extension SingleValueDecodingContainer {
    func decode(_ type: Int128.Type) throws -> Int128 { throw DecodingError.typeMismatch(Int128.self, DecodingError.Context(codingPath: codingPath, debugDescription: "Decoder has not implemented support for Int128")) }
    func decode(_ type: UInt128.Type) throws -> UInt128 { throw DecodingError.typeMismatch(UInt128.self, DecodingError.Context(codingPath: codingPath, debugDescription: "Decoder has not implemented support for UInt128")) }
}
