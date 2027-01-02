// The same with spans, which copy nothing that an app has: a message is sealed where it stands. (iOS 27; hashes and keys since 13)

import Foundation
import Native

@inline(__always) private func array(_ s: RawSpan?) -> [UInt8] { return s?.withUnsafeBytes { Array($0) } ?? [] }
extension OutputRawSpan { fileprivate mutating func add(_ b: [UInt8]) { for x in b { append(x) } } }

extension HashFunction {
    public mutating func update(bytes: RawSpan) { bytes.withUnsafeBytes { update(bufferPointer: $0) } }
    public static func hash(bytes: RawSpan) -> Digest { var h = Self(); h.update(bytes: bytes); return h.finalize() }
}
extension HMAC {
    public mutating func update(bytes: RawSpan) { bytes.withUnsafeBytes { update(data: $0) } }
    public static func authenticationCode(for data: RawSpan, using key: SymmetricKey) -> MAC { var h = HMAC(key: key); h.update(bytes: data); return h.finalize() }
}
extension HKDF {
    public static func extract(inputKeyMaterial: SymmetricKey, salt: RawSpan?) -> HashedAuthenticationCode<H> { return .init(bytes: extract(inputKeyMaterial.sb.bytes, array(salt))) }
    /// As much as there is room for
    public static func deriveKey(inputKeyMaterial: SymmetricKey, salt: RawSpan? = nil, info: RawSpan? = nil, output: inout OutputRawSpan) { output.add(expand(extract(inputKeyMaterial.sb.bytes, array(salt)), array(info), output.freeCapacity)) }
    public static func expand(pseudoRandomKey: RawSpan, info: RawSpan?, into output: inout OutputRawSpan) { output.add(expand(array(pseudoRandomKey), array(info), output.freeCapacity)) }
}
extension SymmetricKey {
    public var bytes: RawSpan { sb.bytes.span.bytes }
    public init(copying bytes: RawSpan) { self.init(array(bytes)) }
    public init(copyingWithZeroing bytes: inout MutableRawSpan) {
        self.init(array(bytes.bytes))
        bytes.withUnsafeMutableBytes { for i in $0.indices { $0[i] = 0 } }
    }
    public init<E: Error>(size: SymmetricKeySize, initializingWith body: (inout OutputRawSpan) throws(E) -> Void) throws(E) {
        let n = size.bitCount / 8, room = UnsafeMutableRawBufferPointer.allocate(byteCount: n, alignment: 16)
        defer { for i in 0..<n { room[i] = 0 }; room.deallocate() }
        var out = OutputRawSpan(buffer: room, initializedCount: 0)
        try body(&out)
        self.init(Array([UInt8](room)[..<out.byteCount]))
    }
}
extension _Cipher {
    /// In its place; what follows it is for the tag.
    fileprivate static func seal(_ m: inout MutableRawSpan, _ key: SymmetricKey, _ nonce: [UInt8], _ also: RawSpan?, _ tag: inout OutputRawSpan, chacha: Bool) {
        let n = m.byteCount, all = seal(array(m.bytes), key: key.sb.bytes, nonce: nonce, also: array(also), chacha: chacha)
        m.withUnsafeMutableBytes { to in all.withUnsafeBytes { to.copyMemory(from: UnsafeRawBufferPointer(rebasing: $0[..<n])) } }
        tag.add(Array(all[n...]))
    }
    fileprivate static func open(_ m: inout MutableRawSpan, _ key: SymmetricKey, _ nonce: [UInt8], _ also: RawSpan?, _ tag: RawSpan, chacha: Bool) throws {
        let text = array(m.bytes), d = tag.byteCount == 16 ? open(text + array(tag), key: key.sb.bytes, nonce: nonce, also: array(also), chacha: chacha) : nil
        if let d { m.withUnsafeMutableBytes { to in d.withUnsafeBytes { to.copyMemory(from: $0) } }; return }
        // What doesn't belong to its tag stands there opened all the same.
        if !text.isEmpty { let all = seal(text, key: key.sb.bytes, nonce: nonce, also: [], chacha: chacha); m.withUnsafeMutableBytes { to in all.withUnsafeBytes { to.copyMemory(from: UnsafeRawBufferPointer(rebasing: $0[..<text.count])) } } }
        throw CryptoKitError.authenticationFailure
    }
}
extension AES.GCM.Nonce { public init(copying bytes: RawSpan) throws { try self.init(data: array(bytes)) } }
extension AES.GCM {
    public static func seal(inPlace m: inout MutableRawSpan, using key: SymmetricKey, nonce: Nonce, authenticating also: RawSpan? = nil, tag: inout OutputRawSpan) throws { try AES.check(key); _Cipher.seal(&m, key, nonce.own, also, &tag, chacha: false) }
    public static func open(inPlace m: inout MutableRawSpan, using key: SymmetricKey, nonce: Nonce, authenticating also: RawSpan? = nil, tag: RawSpan) throws { try AES.check(key); try _Cipher.open(&m, key, nonce.own, also, tag, chacha: false) }
}
extension ChaChaPoly.Nonce { public init(copying bytes: RawSpan) throws { try self.init(data: array(bytes)) } }
extension ChaChaPoly {
    public static func seal(inPlace m: inout MutableRawSpan, using key: SymmetricKey, nonce: Nonce, authenticating also: RawSpan? = nil, tag: inout OutputRawSpan) throws { try ChaChaPoly.check(key); _Cipher.seal(&m, key, nonce.own, also, &tag, chacha: true) }
    public static func open(inPlace m: inout MutableRawSpan, using key: SymmetricKey, nonce: Nonce, authenticating also: RawSpan? = nil, tag: RawSpan) throws { try ChaChaPoly.check(key); try _Cipher.open(&m, key, nonce.own, also, tag, chacha: true) }
}

public typealias CryptoKitMetaError = any Error
/// What says which curve it is to Apple's own library beneath: nothing that an app can use
public struct CorecryptoCurveType {}
