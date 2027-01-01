"""Writes Codable.swift: the containers have one function for each type of number."""
import os
HERE = os.path.dirname(os.path.abspath(__file__))
TYPES = ['Bool', 'String', 'Double', 'Float', 'Int', 'Int8', 'Int16', 'Int32', 'Int64', 'UInt', 'UInt8', 'UInt16', 'UInt32', 'UInt64', 'Int128', 'UInt128']
# What a container may leave out
WIDE = ['Int128', 'UInt128']
def left_out(text):
    return '\n'.join(text.replace('@T', t) for t in WIDE)
def each(text, sep='\n'):
    return sep.join(text.replace('@T', t) for t in TYPES)
out = '''// Written by codable.py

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
    var description: String { return "\\(_typeName(Self.self, false))(stringValue: \\"\\(stringValue)\\", intValue: \\(intValue.map { String($0) } ?? "nil"))" }
    var debugDescription: String { return description }
}
extension CodingKey where Self: RawRepresentable, RawValue == String {
    var stringValue: String { return rawValue }
    init?(stringValue: String) { self.init(rawValue: stringValue) }
    var intValue: Int? { return nil }
    init?(intValue: Int) { return nil }
}
extension CodingKey where Self: RawRepresentable, RawValue == Int {
    var stringValue: String { return "\\(rawValue)" }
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
''' + each('    mutating func encode(_ value: @T, forKey key: Key) throws') + '''
    mutating func encode<T: Encodable>(_ value: T, forKey key: Key) throws
''' + each('    mutating func encodeIfPresent(_ value: @T?, forKey key: Key) throws') + '''
    mutating func encodeIfPresent<T: Encodable>(_ value: T?, forKey key: Key) throws
    mutating func encodeConditional<T: AnyObject & Encodable>(_ object: T, forKey key: Key) throws
    mutating func nestedContainer<NestedKey: CodingKey>(keyedBy keyType: NestedKey.Type, forKey key: Key) -> KeyedEncodingContainer<NestedKey>
    mutating func nestedUnkeyedContainer(forKey key: Key) -> any UnkeyedEncodingContainer
    mutating func superEncoder() -> any Encoder
    mutating func superEncoder(forKey key: Key) -> any Encoder
}
extension KeyedEncodingContainerProtocol {
''' + each('    mutating func encodeIfPresent(_ value: @T?, forKey key: Key) throws { if let one = value { try encode(one, forKey: key) } }') + '''
    mutating func encodeIfPresent<T: Encodable>(_ value: T?, forKey key: Key) throws { if let one = value { try encode(one, forKey: key) } }
    mutating func encodeConditional<T: AnyObject & Encodable>(_ object: T, forKey key: Key) throws { try encode(object, forKey: key) }
}

struct KeyedEncodingContainer<K: CodingKey>: KeyedEncodingContainerProtocol {
    typealias Key = K
    var _box: _KeyedEncodingBase<K>
    init<C: KeyedEncodingContainerProtocol>(_ container: C) where C.Key == K { _box = _KeyedEncodingBox(container) }
    var codingPath: [any CodingKey] { return _box.codingPath }
    mutating func encodeNil(forKey key: K) throws { try _box.encodeNil(key) }
''' + each('    mutating func encode(_ value: @T, forKey key: K) throws { try _box.encode(value, key) }') + '''
    mutating func encode<T: Encodable>(_ value: T, forKey key: K) throws { try _box.encodeAny(value, key) }
''' + each('    mutating func encodeIfPresent(_ value: @T?, forKey key: K) throws { try _box.encodeIfPresent(value, key) }') + '''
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
''' + each('    func encode(_ value: @T, _ key: K) throws { fatalError() }') + '''
    func encodeAny<T: Encodable>(_ value: T, _ key: K) throws { fatalError() }
''' + each('    func encodeIfPresent(_ value: @T?, _ key: K) throws { fatalError() }') + '''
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
''' + each('    override func encode(_ value: @T, _ key: C.Key) throws { try c.encode(value, forKey: key) }') + '''
    override func encodeAny<T: Encodable>(_ value: T, _ key: C.Key) throws { try c.encode(value, forKey: key) }
''' + each('    override func encodeIfPresent(_ value: @T?, _ key: C.Key) throws { try c.encodeIfPresent(value, forKey: key) }') + '''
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
''' + each('    func decode(_ type: @T.Type, forKey key: Key) throws -> @T') + '''
    func decode<T: Decodable>(_ type: T.Type, forKey key: Key) throws -> T
''' + each('    func decodeIfPresent(_ type: @T.Type, forKey key: Key) throws -> @T?') + '''
    func decodeIfPresent<T: Decodable>(_ type: T.Type, forKey key: Key) throws -> T?
    func nestedContainer<NestedKey: CodingKey>(keyedBy type: NestedKey.Type, forKey key: Key) throws -> KeyedDecodingContainer<NestedKey>
    func nestedUnkeyedContainer(forKey key: Key) throws -> any UnkeyedDecodingContainer
    func superDecoder() throws -> any Decoder
    func superDecoder(forKey key: Key) throws -> any Decoder
}
extension KeyedDecodingContainerProtocol {
''' + each('''    func decodeIfPresent(_ type: @T.Type, forKey key: Key) throws -> @T? {
        if !contains(key) { return nil }
        if try decodeNil(forKey: key) { return nil }
        return try decode(type, forKey: key)
    }''') + '''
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
''' + each('    func decode(_ type: @T.Type, forKey key: K) throws -> @T { return try _box.decode(type, key) }') + '''
    func decode<T: Decodable>(_ type: T.Type, forKey key: K) throws -> T { return try _box.decodeAny(type, key) }
''' + each('    func decodeIfPresent(_ type: @T.Type, forKey key: K) throws -> @T? { return try _box.decodeIfPresent(type, key) }') + '''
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
''' + each('    func decode(_ type: @T.Type, _ key: K) throws -> @T { fatalError() }') + '''
''' + each('    func decodeIfPresent(_ type: @T.Type, _ key: K) throws -> @T? { fatalError() }') + '''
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
''' + each('    override func decode(_ type: @T.Type, _ key: C.Key) throws -> @T { return try c.decode(type, forKey: key) }') + '''
''' + each('    override func decodeIfPresent(_ type: @T.Type, _ key: C.Key) throws -> @T? { return try c.decodeIfPresent(type, forKey: key) }') + '''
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
''' + each('    mutating func encode(_ value: @T) throws') + '''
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
''' + each('    mutating func decode(_ type: @T.Type) throws -> @T') + '''
    mutating func decode<T: Decodable>(_ type: T.Type) throws -> T
''' + each('    mutating func decodeIfPresent(_ type: @T.Type) throws -> @T?') + '''
    mutating func decodeIfPresent<T: Decodable>(_ type: T.Type) throws -> T?
    mutating func nestedContainer<NestedKey: CodingKey>(keyedBy type: NestedKey.Type) throws -> KeyedDecodingContainer<NestedKey>
    mutating func nestedUnkeyedContainer() throws -> any UnkeyedDecodingContainer
    mutating func superDecoder() throws -> any Decoder
}
extension UnkeyedDecodingContainer {
''' + each('''    mutating func decodeIfPresent(_ type: @T.Type) throws -> @T? {
        if isAtEnd { return nil }
        if try decodeNil() { return nil }
        return try decode(type)
    }''') + '''
    mutating func decodeIfPresent<T: Decodable>(_ type: T.Type) throws -> T? {
        if isAtEnd { return nil }
        if try decodeNil() { return nil }
        return try decode(type)
    }
}
protocol SingleValueEncodingContainer {
    var codingPath: [any CodingKey] { get }
    mutating func encodeNil() throws
''' + each('    mutating func encode(_ value: @T) throws') + '''
    mutating func encode<T: Encodable>(_ value: T) throws
}
protocol SingleValueDecodingContainer {
    var codingPath: [any CodingKey] { get }
    func decodeNil() -> Bool
''' + each('    func decode(_ type: @T.Type) throws -> @T') + '''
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
            if c == "\\\\" || c == "`" { out += "\\\\" }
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
            return _codingProblem("EncodingError.invalidValue: \\(String(reflecting: value)) (\\(type(of: value)))", c.codingPath, c.debugDescription, c.underlyingError)
        }
    }
}
extension DecodingError: CustomDebugStringConvertible {
    var debugDescription: String {
        switch self {
        case let .typeMismatch(type, c):
            return _codingProblem("DecodingError.typeMismatch: Expected value of type \\(type)", c.codingPath, c.debugDescription, c.underlyingError)
        case let .valueNotFound(type, c):
            return _codingProblem("DecodingError.valueNotFound: Expected value of type \\(type)", c.codingPath, c.debugDescription, c.underlyingError)
        case let .keyNotFound(key, c):
            return _codingProblem("DecodingError.keyNotFound: Key '\\(key.stringValue)' not found in keyed decoding container", c.codingPath, c.debugDescription, c.underlyingError)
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
            throw DecodingError.dataCorrupted(DecodingError.Context(codingPath: decoder.codingPath, debugDescription: "Cannot initialize \\(_typeName(Self.self, false)) from invalid \\(_typeName(RawValue.self, false)) value \\(raw)"))
        }
        self = made
    }
}
''' + each('''extension RawRepresentable where Self: Encodable, RawValue == @T { func encode(to encoder: any Encoder) throws { var c = encoder.singleValueContainer(); try c.encode(rawValue) } }
extension RawRepresentable where Self: Decodable, RawValue == @T { init(from decoder: any Decoder) throws { try self.init(_raw: decoder) } }''') + '''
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
            throw DecodingError.dataCorrupted(DecodingError.Context(codingPath: decoder.codingPath, debugDescription: "Cannot initialize \\(Range.self) with a lowerBound (\\(low)) greater than upperBound (\\(high))"))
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
            throw DecodingError.dataCorrupted(DecodingError.Context(codingPath: decoder.codingPath, debugDescription: "Cannot initialize \\(ClosedRange.self) with a lowerBound (\\(low)) greater than upperBound (\\(high))"))
        }
        self.init(uncheckedBounds: (lower: low, upper: high))
    }
    func encode(to encoder: any Encoder) throws {
        var c = encoder.unkeyedContainer()
        try c.encode(lowerBound)
        try c.encode(upperBound)
    }
}
'''

# A container that was written before there were integers of 128 bits says that it has none.
WRITES = 'throw EncodingError.invalidValue(value, EncodingError.Context(codingPath: %s, debugDescription: "Encoder has not implemented support for @T"))'
READS = 'throw DecodingError.typeMismatch(@T.self, DecodingError.Context(codingPath: %s, debugDescription: "Decoder has not implemented support for @T"))'
out += '\n// ---- integers of 128 bits, where a container has nothing for them ----\n\n'
for name, args, path in [('KeyedEncodingContainerProtocol', ', forKey key: Key', 'codingPath + [key]'), ('UnkeyedEncodingContainer', '', 'codingPath'), ('SingleValueEncodingContainer', '', 'codingPath')]:
    out += 'extension ' + name + ' {\n' + left_out('    mutating func encode(_ value: @T' + args + ') throws { ' + WRITES % path + ' }') + '\n}\n'
for name, change, args, path in [('KeyedDecodingContainerProtocol', '', ', forKey key: Key', 'codingPath + [key]'), ('UnkeyedDecodingContainer', 'mutating ', '', 'codingPath'), ('SingleValueDecodingContainer', '', '', 'codingPath')]:
    out += 'extension ' + name + ' {\n' + left_out('    ' + change + 'func decode(_ type: @T.Type' + args + ') throws -> @T { ' + READS % path + ' }') + '\n}\n'
open(os.path.join(HERE, 'Codable.swift'), 'w').write(out)
