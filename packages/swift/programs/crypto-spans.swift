// CryptoKit with spans: what was sealed where it stands is what the other way gives
import CryptoKit
import Foundation

func hex<S: Sequence>(_ b: S) -> String where S.Element == UInt8 { b.map { String(format: "%02x", $0) }.joined() }
let words = Array("The quick brown fox jumps over the lazy dog".utf8), also = Array("head".utf8)

print(hex(SHA256.hash(bytes: words.span.bytes)), SHA256.hash(bytes: words.span.bytes) == SHA256.hash(data: words))
var h = SHA512(); h.update(bytes: words.span.bytes); print(h.finalize() == SHA512.hash(data: words))

let key = SymmetricKey(copying: [UInt8](repeating: 7, count: 32).span.bytes)
print(key == SymmetricKey(data: [UInt8](repeating: 7, count: 32)), key.bitCount)
var secret = [UInt8](repeating: 7, count: 32)
do { var m = secret.mutableSpan; var r = m.mutableBytes; print(SymmetricKey(copyingWithZeroing: &r) == key) }
print(secret.allSatisfy { $0 == 0 })
let counted = SymmetricKey(size: .bits128) { out in for i in 0..<16 { out.append(UInt8(i)) } }
counted.withUnsafeBytes { print(hex($0)) }
struct No: Error {}
do { _ = try SymmetricKey(size: .bits256) { (_: inout OutputRawSpan) throws(No) in throw No() } } catch { print(error) }

var mac = HMAC<SHA256>(key: key); mac.update(bytes: words.span.bytes)
print(mac.finalize() == HMAC<SHA256>.authenticationCode(for: words, using: key))

func room(_ n: Int, _ body: (inout OutputRawSpan) throws -> Void) rethrows -> [UInt8] {
    let b = UnsafeMutableRawBufferPointer.allocate(byteCount: n, alignment: 1)
    defer { b.deallocate() }
    var out = OutputRawSpan(buffer: b, initializedCount: 0)
    try body(&out)
    return Array(b[..<out.byteCount])
}
let long = room(50) { HKDF<SHA256>.deriveKey(inputKeyMaterial: key, salt: also.span.bytes, info: words.span.bytes, output: &$0) }
HKDF<SHA256>.deriveKey(inputKeyMaterial: key, salt: also, info: words, outputByteCount: 50).withUnsafeBytes { print(hex(long) == hex($0), long.count) }
let prk = HKDF<SHA256>.extract(inputKeyMaterial: key, salt: also).withUnsafeBytes { Array($0) }
print(room(50) { HKDF<SHA256>.expand(pseudoRandomKey: prk.span.bytes, info: words.span.bytes, into: &$0) } == long)
print(hex(room(8) { HKDF<SHA256>.deriveKey(inputKeyMaterial: key, output: &$0) }))

let n = [UInt8](repeating: 3, count: 12)
var text = words, tag: [UInt8] = []
do {
    let nonce = try AES.GCM.Nonce(copying: n.span.bytes)
    tag = try room(16) { t in var m = text.mutableSpan; var r = m.mutableBytes; try AES.GCM.seal(inPlace: &r, using: key, nonce: nonce, authenticating: also.span.bytes, tag: &t) }
    let box = try AES.GCM.seal(words, using: key, nonce: nonce, authenticating: also)
    print(Array(box.ciphertext) == text, Array(box.tag) == tag)
    do { var m = text.mutableSpan; var r = m.mutableBytes; try AES.GCM.open(inPlace: &r, using: key, nonce: nonce, tag: tag.span.bytes) } catch { print(error) }
    print(Array(box.ciphertext) == text)
    do { var m = text.mutableSpan; var r = m.mutableBytes; try AES.GCM.open(inPlace: &r, using: key, nonce: nonce, authenticating: also.span.bytes, tag: tag.span.bytes) }
    print(text == words)
}
do {
    let nonce = try ChaChaPoly.Nonce(copying: n.span.bytes)
    tag = try room(16) { t in var m = text.mutableSpan; var r = m.mutableBytes; try ChaChaPoly.seal(inPlace: &r, using: key, nonce: nonce, tag: &t) }
    let box = try ChaChaPoly.seal(words, using: key, nonce: nonce)
    print(Array(box.ciphertext) == text, Array(box.tag) == tag)
    do { var m = text.mutableSpan; var r = m.mutableBytes; try ChaChaPoly.open(inPlace: &r, using: key, nonce: nonce, tag: tag.span.bytes) }
    print(text == words)
}
do { _ = try ChaChaPoly.Nonce(copying: also.span.bytes) } catch { print(error) }
