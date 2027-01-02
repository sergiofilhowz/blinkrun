// CryptoKit with spans, as Apple's: sealed where it stands, a key of what is written into it, and what a text that is too short says.
import Foundation
import CryptoKit
nonisolated(unsafe) var only = ""
func tell(_ s: String) { Swift.print(s) }
func part(_ n: String, _ body: () async throws -> Void) async { if ["hpke", "filled", "hkdf", "same"].contains(n) { do { try await body() } catch { tell("thrown \(error)") } } }
func tried(_ s: String, _ f: () throws -> Any) { do { tell("\(s) \(try f())") } catch { tell("\(s) thrown \(type(of: error)) \(error)") } }
func hex<S: Sequence>(_ b: S) -> String where S.Element == UInt8 { b.map { String(format: "%02x", $0) }.joined() }
@available(iOS 27, *) func room(_ n: Int, _ body: (inout OutputRawSpan) throws -> Void) rethrows -> [UInt8] {
    let b = UnsafeMutableRawBufferPointer.allocate(byteCount: n, alignment: 1)
    defer { b.deallocate() }
    b.initializeMemory(as: UInt8.self, repeating: 0xEE)
    var out = OutputRawSpan(buffer: b, initializedCount: 0)
    try body(&out)
    let c = out.byteCount
    _ = out.finalize(for: b)
    return Array(b[..<c])
}
func asks() async throws {
    await part("hpke") {
        let suite = HPKE.Ciphersuite.P256_SHA256_AES_GCM_256, key = P256.KeyAgreement.PrivateKey()
        func pair() throws -> (HPKE.Sender, HPKE.Recipient) { let s = try HPKE.Sender(recipientKey: key.publicKey, ciphersuite: suite, info: Data()); return (s, try HPKE.Recipient(privateKey: key, ciphersuite: suite, info: Data(), encapsulatedKey: s.encapsulatedKey)) }
        for n in [0, 1, 15, 16, 17] { var (_, r) = try pair(); tried("\(n)") { try r.open(Data(count: n)) } }
        var (s, r) = try pair(); let empty = try s.seal(Data()); tell("\(empty.count)"); tried("empty") { try r.open(empty) }
        for e in [HPKE.Errors.ciphertextTooShort, .expectedPSK, .exportOnlyMode, .inconsistentPSKInputs] { tell("\(e) \((e as NSError).code) \((e as NSError).domain) \(e.localizedDescription)") }
    }
    await part("filled") {
        guard #available(iOS 27, *) else { return tell("no") }
        tried("all") { SymmetricKey(size: .bits128) { o in for i in 0..<16 { o.append(UInt8(i)) } }.withUnsafeBytes { hex($0) } }
        struct No: Error {}
        tried("no") { try SymmetricKey(size: .bits128) { (o: inout OutputRawSpan) throws(No) in throw No() } }
        var b = [UInt8](repeating: 7, count: 32)
        do { var m = b.mutableSpan; var r = m.mutableBytes; tell("\(SymmetricKey(copyingWithZeroing: &r).bitCount)") }
        tell(hex(b))
        // May end the program: last
        tried("few") { SymmetricKey(size: .bits128) { o in o.append(1 as UInt8) }.withUnsafeBytes { hex($0) } }
    }
    await part("place") {
        guard #available(iOS 27, *) else { return tell("no") }
        let key = SymmetricKey(data: [UInt8](repeating: 7, count: 32)), n = [UInt8](repeating: 3, count: 12), also = Array("head".utf8)
        var text = Array("The quick brown fox".utf8)
        let nonce = try AES.GCM.Nonce(copying: n.span.bytes)
        let tag = try room(16) { t in var m = text.mutableSpan; var r = m.mutableBytes; try AES.GCM.seal(inPlace: &r, using: key, nonce: nonce, authenticating: also.span.bytes, tag: &t) }
        tell("\(hex(text)) \(hex(tag))")
        var other = text
        tried("wrong head") { var m = other.mutableSpan; var r = m.mutableBytes; try AES.GCM.open(inPlace: &r, using: key, nonce: nonce, tag: tag.span.bytes); return 0 }
        tell(hex(other))
        other = text
        tried("short tag") { var m = other.mutableSpan; var r = m.mutableBytes; try AES.GCM.open(inPlace: &r, using: key, nonce: nonce, authenticating: also.span.bytes, tag: [UInt8](tag[..<12]).span.bytes); return 0 }
        tell(hex(other))
        other = text
        tried("opens") { var m = other.mutableSpan; var r = m.mutableBytes; try AES.GCM.open(inPlace: &r, using: key, nonce: nonce, authenticating: also.span.bytes, tag: tag.span.bytes); return 0 }
        tell(String(decoding: other, as: UTF8.self))
        tried("nonce 4") { try AES.GCM.Nonce(copying: also.span.bytes) }
        tried("key") { var m = other.mutableSpan; var r = m.mutableBytes; try ChaChaPoly.open(inPlace: &r, using: SymmetricKey(size: .bits128), nonce: ChaChaPoly.Nonce(copying: n.span.bytes), tag: tag.span.bytes); return 0 }
        other = text
        tried("chacha wrong") { var m = other.mutableSpan; var r = m.mutableBytes; try ChaChaPoly.open(inPlace: &r, using: key, nonce: ChaChaPoly.Nonce(copying: n.span.bytes), tag: tag.span.bytes); return 0 }
        tell(hex(other))
        // A tag with more room, and with less: the last may end the program
        tell("\(try room(20) { t in var m = other.mutableSpan; var r = m.mutableBytes; try AES.GCM.seal(inPlace: &r, using: key, nonce: nonce, tag: &t) }.count)")
        tried("room 8") { try room(8) { t in var m = other.mutableSpan; var r = m.mutableBytes; try AES.GCM.seal(inPlace: &r, using: key, nonce: nonce, tag: &t) }.count }
    }
    await part("hkdf") {
        guard #available(iOS 27, *) else { return tell("no") }
        let key = SymmetricKey(data: [UInt8](repeating: 7, count: 32))
        tell(hex(room(8) { HKDF<SHA256>.deriveKey(inputKeyMaterial: key, output: &$0) }))
        tell(hex(room(40) { o in o.append(1 as UInt8); HKDF<SHA256>.deriveKey(inputKeyMaterial: key, output: &o) }))
        tell(hex(room(40) { HKDF<SHA256>.expand(pseudoRandomKey: [UInt8](repeating: 1, count: 32).span.bytes, info: nil, into: &$0) }))
    }
    await part("same") {
        let b = Array("The quick brown fox".utf8)
        tell("\(SHA256.hash(bytes: b.span.bytes))")
        var h = SHA256(); h.update(bytes: b.span.bytes); tell("\(h.finalize())")
        tell("\(SymmetricKey(copying: b.span.bytes).bitCount)")
    }
}
func question() async throws { try await asks() }
try await question()
