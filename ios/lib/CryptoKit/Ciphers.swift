// CryptoKit's ciphers: AES in GCM, ChaCha20-Poly1305, and keys wrapped in keys.

import Foundation
import Native

public enum AES {
    static func check(_ k: SymmetricKey) throws { if ![128, 192, 256].contains(k.bitCount) { throw CryptoKitError.incorrectKeySize } }

    /// SP 800-38D
    public enum GCM {
        public struct Nonce: ContiguousBytes, Sequence, Sendable {
            let own: [UInt8]
            /// Where they are for as long as the nonce is
            public var bytes: RawSpan { own.span.bytes }
            public var count: Int { own.count }
            public init() { own = _chance(12) }
            public init<D: DataProtocol>(data: D) throws { own = Array(data); if own.count < 12 { throw CryptoKitError.incorrectParameterSize } }
            public func withUnsafeBytes<R>(_ body: (UnsafeRawBufferPointer) throws -> R) rethrows -> R { return try own.withUnsafeBytes(body) }
            public func makeIterator() -> Array<UInt8>.Iterator { return own.makeIterator() }
        }
        public struct SealedBox: Sendable {
            let combinedRepresentation: Data, nonceByteCount: Int
            fileprivate init(_ n: [UInt8], _ rest: [UInt8]) { (combinedRepresentation, nonceByteCount) = (Data(n + rest), n.count) }
            public init<D: DataProtocol>(combined: D) throws { if combined.count < 28 { throw CryptoKitError.incorrectParameterSize }; (combinedRepresentation, nonceByteCount) = (Data(combined), 12) }
            public init<C: DataProtocol, T: DataProtocol>(nonce: Nonce, ciphertext: C, tag: T) throws { if tag.count != 16 { throw CryptoKitError.incorrectParameterSize }; self.init(nonce.own, Array(ciphertext) + Array(tag)) }
            public var nonce: Nonce { return try! Nonce(data: combinedRepresentation.prefix(nonceByteCount)) }
            /// Only with a nonce of the usual length: otherwise nobody would know where it ends.
            public var combined: Data? { return nonceByteCount == 12 ? combinedRepresentation : nil }
            public var ciphertext: Data { return combinedRepresentation.dropFirst(nonceByteCount).dropLast(16) }
            public var tag: Data { return combinedRepresentation.suffix(16) }
        }
        public static func seal<Plain: DataProtocol, Also: DataProtocol>(_ message: Plain, using key: SymmetricKey, nonce: Nonce? = nil, authenticating also: Also) throws -> SealedBox {
            try AES.check(key)
            let n = nonce ?? Nonce()
            return SealedBox(n.own, _Cipher.seal(Array(message), key: key.sb.bytes, nonce: n.own, also: Array(also), chacha: false))
        }
        public static func seal<Plain: DataProtocol>(_ message: Plain, using key: SymmetricKey, nonce: Nonce? = nil) throws -> SealedBox { return try seal(message, using: key, nonce: nonce, authenticating: [UInt8]()) }
        public static func open<Also: DataProtocol>(_ box: SealedBox, using key: SymmetricKey, authenticating also: Also) throws -> Data {
            try AES.check(key)
            guard let d = _Cipher.open(Array(box.combinedRepresentation.dropFirst(box.nonceByteCount)), key: key.sb.bytes, nonce: Array(box.combinedRepresentation.prefix(box.nonceByteCount)), also: Array(also), chacha: false) else { throw CryptoKitError.authenticationFailure }
            return Data(d)
        }
        public static func open(_ box: SealedBox, using key: SymmetricKey) throws -> Data { return try open(box, using: key, authenticating: [UInt8]()) }
    }

    /// RFC 3394
    public enum KeyWrap {
        private static let mark = [UInt8](repeating: 0xA6, count: 8)
        private static func count(_ a: inout [UInt8], _ t: Int) { for k in 0..<8 { a[7 - k] ^= UInt8(t >> (8 * k) & 255) } }
        public static func wrap(_ key: SymmetricKey, using wrapper: SymmetricKey) throws -> Data {
            if ![128, 192, 256].contains(wrapper.bitCount) { throw CryptoKitError.underlyingCoreCryptoError(error: -7) }
            var r = key.sb.bytes, a = mark
            guard r.count >= 16, r.count % 8 == 0 else { throw CryptoKitError.wrapFailure }
            let n = r.count / 8
            for j in 0..<6 {
                for i in 0..<n {
                    let b = _Cipher.blocks(a + r[(8 * i)..<(8 * i + 8)], key: wrapper.sb.bytes, back: false)
                    a = Array(b[..<8])
                    count(&a, n * j + i + 1)
                    r.replaceSubrange((8 * i)..<(8 * i + 8), with: b[8...])
                }
            }
            return Data(a + r)
        }
        public static func unwrap<D: DataProtocol>(_ wrapped: D, using wrapper: SymmetricKey) throws -> SymmetricKey {
            if ![128, 192, 256].contains(wrapper.bitCount) { throw CryptoKitError.underlyingCoreCryptoError(error: -7) }
            let all = Array(wrapped)
            guard all.count >= 24, all.count % 8 == 0 else { throw CryptoKitError.unwrapFailure }
            var a = Array(all[..<8]), r = Array(all[8...])
            let n = r.count / 8
            for j in (0..<6).reversed() {
                for i in (0..<n).reversed() {
                    count(&a, n * j + i + 1)
                    let b = _Cipher.blocks(a + r[(8 * i)..<(8 * i + 8)], key: wrapper.sb.bytes, back: true)
                    a = Array(b[..<8])
                    r.replaceSubrange((8 * i)..<(8 * i + 8), with: b[8...])
                }
            }
            guard same(a, mark) else { throw CryptoKitError.unwrapFailure }
            return SymmetricKey(r)
        }
    }
}

/// RFC 8439
public enum ChaChaPoly {
    static func check(_ k: SymmetricKey) throws { if k.bitCount != 256 { throw CryptoKitError.incorrectKeySize } }
    public struct Nonce: ContiguousBytes, Sequence, Sendable {
        let own: [UInt8]
        /// Where they are for as long as the nonce is
        public var bytes: RawSpan { own.span.bytes }
        public var count: Int { own.count }
        public init() { own = _chance(12) }
        public init<D: DataProtocol>(data: D) throws { own = Array(data); if own.count != 12 { throw CryptoKitError.incorrectParameterSize } }
        public func withUnsafeBytes<R>(_ body: (UnsafeRawBufferPointer) throws -> R) rethrows -> R { return try own.withUnsafeBytes(body) }
        public func makeIterator() -> Array<UInt8>.Iterator { return own.makeIterator() }
    }
    public struct SealedBox: Sendable {
        public let combined: Data
        public init<D: DataProtocol>(combined: D) throws { if combined.count < 28 { throw CryptoKitError.incorrectParameterSize }; self.combined = Data(combined) }
        public init<C: DataProtocol, T: DataProtocol>(nonce: Nonce, ciphertext: C, tag: T) throws { if tag.count != 16 { throw CryptoKitError.incorrectParameterSize }; combined = Data(nonce.own + Array(ciphertext) + Array(tag)) }
        public var nonce: Nonce { return try! Nonce(data: combined.prefix(12)) }
        public var ciphertext: Data { return combined.dropFirst(12).dropLast(16) }
        public var tag: Data { return combined.suffix(16) }
    }
    public static func seal<Plain: DataProtocol, Also: DataProtocol>(_ message: Plain, using key: SymmetricKey, nonce: Nonce? = nil, authenticating also: Also) throws -> SealedBox {
        try check(key)
        let n = nonce ?? Nonce()
        return try SealedBox(combined: n.own + _Cipher.seal(Array(message), key: key.sb.bytes, nonce: n.own, also: Array(also), chacha: true))
    }
    public static func seal<Plain: DataProtocol>(_ message: Plain, using key: SymmetricKey, nonce: Nonce? = nil) throws -> SealedBox { return try seal(message, using: key, nonce: nonce, authenticating: [UInt8]()) }
    public static func open<Also: DataProtocol>(_ box: SealedBox, using key: SymmetricKey, authenticating also: Also) throws -> Data {
        try check(key)
        guard let d = _Cipher.open(Array(box.combined.dropFirst(12)), key: key.sb.bytes, nonce: Array(box.combined.prefix(12)), also: Array(also), chacha: true) else { throw CryptoKitError.authenticationFailure }
        return Data(d)
    }
    public static func open(_ box: SealedBox, using key: SymmetricKey) throws -> Data { return try open(box, using: key, authenticating: [UInt8]()) }
}
