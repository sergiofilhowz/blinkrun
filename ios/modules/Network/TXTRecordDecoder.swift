import Foundation

/// Makes a value of one's own of what a text record says: of texts, numbers and answers to yes or no, each under its key. As measured;
/// what a key that stands without a value gives, and numbers that don't fit, are guesses.
public struct TXTRecordDecoder: Sendable {
    public init() {}
    public func decode<T: Decodable>(_ type: T.Type, from r: NWTXTRecord) throws -> T { try T(from: Reader(record: r)) }

    struct MissingRequiredKey: Error { let key: String }
    struct FailedConvertion: Error { let key: String }
    struct InvalidValue: Error { let key: String, value: String }
    struct NotSupported: Error {
        let function: String, file: String, line: Int
        init(_ f: String = #function, _ l: Int = #line) { (function, file, line) = (f, "Network/TXTRecordDecoder.swift", l) }
    }

    private struct Reader: Decoder {
        let record: NWTXTRecord
        var codingPath: [any CodingKey] { [] }
        var userInfo: [CodingUserInfoKey: Any] { [:] }
        func container<K: CodingKey>(keyedBy: K.Type) throws -> KeyedDecodingContainer<K> { KeyedDecodingContainer(Entries(record: record)) }
        func unkeyedContainer() throws -> any UnkeyedDecodingContainer { throw NotSupported() }
        func singleValueContainer() throws -> any SingleValueDecodingContainer { throw NotSupported() }
    }
    private struct Entries<Key: CodingKey>: KeyedDecodingContainerProtocol {
        let record: NWTXTRecord
        var codingPath: [any CodingKey] { [] }
        /// It doesn't say which ones it has: a dictionary made of it is empty.
        var allKeys: [Key] { [] }
        func contains(_ k: Key) -> Bool { record.getEntry(for: k.stringValue) != nil }
        private func text(_ k: Key) throws -> String {
            switch record.getEntry(for: k.stringValue) {
            case .string(let s): return s
            case nil: throw MissingRequiredKey(key: k.stringValue)
            case .empty?: return ""
            default: throw FailedConvertion(key: k.stringValue)
            }
        }
        private func number<T: LosslessStringConvertible>(_ k: Key) throws -> T { guard let n = T(try text(k)) else { throw FailedConvertion(key: k.stringValue) }; return n }
        func decodeNil(forKey k: Key) throws -> Bool { switch record.getEntry(for: k.stringValue) { case nil, .some(.none): true; default: false } }
        func decode(_: Bool.Type, forKey k: Key) throws -> Bool {
            let s = try text(k)
            switch s.lowercased() {
            case "1", "true", "yes": return true
            case "0", "false", "no": return false
            default: throw InvalidValue(key: k.stringValue, value: s)
            }
        }
        func decode(_: String.Type, forKey k: Key) throws -> String { try text(k) }
        func decode(_: Double.Type, forKey k: Key) throws -> Double { try number(k) }
        func decode(_: Float.Type, forKey k: Key) throws -> Float { try number(k) }
        func decode(_: Int.Type, forKey k: Key) throws -> Int { try number(k) }
        func decode(_: Int8.Type, forKey k: Key) throws -> Int8 { try number(k) }
        func decode(_: Int16.Type, forKey k: Key) throws -> Int16 { try number(k) }
        func decode(_: Int32.Type, forKey k: Key) throws -> Int32 { try number(k) }
        func decode(_: Int64.Type, forKey k: Key) throws -> Int64 { try number(k) }
        func decode(_: UInt.Type, forKey k: Key) throws -> UInt { try number(k) }
        func decode(_: UInt8.Type, forKey k: Key) throws -> UInt8 { try number(k) }
        func decode(_: UInt16.Type, forKey k: Key) throws -> UInt16 { try number(k) }
        func decode(_: UInt32.Type, forKey k: Key) throws -> UInt32 { try number(k) }
        func decode(_: UInt64.Type, forKey k: Key) throws -> UInt64 { try number(k) }
        func decode<T: Decodable>(_: T.Type, forKey: Key) throws -> T { throw NotSupported() }
        func nestedContainer<N: CodingKey>(keyedBy: N.Type, forKey: Key) throws -> KeyedDecodingContainer<N> { throw NotSupported() }
        func nestedUnkeyedContainer(forKey: Key) throws -> any UnkeyedDecodingContainer { throw NotSupported() }
        func superDecoder() throws -> any Decoder { throw NotSupported() }
        func superDecoder(forKey: Key) throws -> any Decoder { throw NotSupported() }
    }
}
