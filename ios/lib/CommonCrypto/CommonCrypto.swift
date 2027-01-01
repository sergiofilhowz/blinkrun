// CommonCrypto, as Swift sees it: hashes, codes that prove a message, keys made of passwords, and ciphers. What is counted is the runtime's.

@_exported import Darwin
import Native

public typealias CC_LONG = UInt32
public typealias CC_LONG64 = UInt64
public typealias CCStatus = Int32
public typealias CCCryptorStatus = CCStatus
public let kCCSuccess = 0, kCCParamError = -4300, kCCBufferTooSmall = -4301, kCCMemoryFailure = -4302, kCCAlignmentError = -4303, kCCDecodeError = -4304, kCCUnimplemented = -4305
public let kCCOverflow = -4306, kCCRNGFailure = -4307, kCCUnspecifiedError = -4308, kCCCallSequenceError = -4309, kCCKeySizeError = -4310, kCCInvalidKey = -4311

// MARK: Hashes

public let CC_MD2_DIGEST_LENGTH: Int32 = 16, CC_MD4_DIGEST_LENGTH: Int32 = 16, CC_MD5_DIGEST_LENGTH: Int32 = 16, CC_SHA1_DIGEST_LENGTH: Int32 = 20
public let CC_SHA224_DIGEST_LENGTH: Int32 = 28, CC_SHA256_DIGEST_LENGTH: Int32 = 32, CC_SHA384_DIGEST_LENGTH: Int32 = 48, CC_SHA512_DIGEST_LENGTH: Int32 = 64
public let CC_MD2_BLOCK_BYTES: Int32 = 64, CC_MD4_BLOCK_BYTES: Int32 = 64, CC_MD5_BLOCK_BYTES: Int32 = 64, CC_SHA1_BLOCK_BYTES: Int32 = 64
public let CC_SHA224_BLOCK_BYTES: Int32 = 64, CC_SHA256_BLOCK_BYTES: Int32 = 64, CC_SHA384_BLOCK_BYTES: Int32 = 128, CC_SHA512_BLOCK_BYTES: Int32 = 128

public typealias _Eight = (CC_LONG, CC_LONG, CC_LONG, CC_LONG, CC_LONG, CC_LONG, CC_LONG, CC_LONG)
public typealias _Sixteen = (CC_LONG, CC_LONG, CC_LONG, CC_LONG, CC_LONG, CC_LONG, CC_LONG, CC_LONG, CC_LONG, CC_LONG, CC_LONG, CC_LONG, CC_LONG, CC_LONG, CC_LONG, CC_LONG)
public typealias _Bytes = (UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8)
public typealias _EightLong = (CC_LONG64, CC_LONG64, CC_LONG64, CC_LONG64, CC_LONG64, CC_LONG64, CC_LONG64, CC_LONG64)
public typealias _SixteenLong = (CC_LONG64, CC_LONG64, CC_LONG64, CC_LONG64, CC_LONG64, CC_LONG64, CC_LONG64, CC_LONG64, CC_LONG64, CC_LONG64, CC_LONG64, CC_LONG64, CC_LONG64, CC_LONG64, CC_LONG64, CC_LONG64)
private let none: _Sixteen = (0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)

// What one that goes on keeps in these is its own affair; how large each is isn't.
public struct CC_MD2state_st {
    public var num: Int32, data: _Bytes, cksm: _Sixteen, state: _Sixteen
    public init() { (num, data, cksm, state) = (0, (0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0), none, none) }
    public init(num: Int32, data: _Bytes, cksm: _Sixteen, state: _Sixteen) { (self.num, self.data, self.cksm, self.state) = (num, data, cksm, state) }
}
public struct CC_MD4state_st {
    public var A: CC_LONG, B: CC_LONG, C: CC_LONG, D: CC_LONG, Nl: CC_LONG, Nh: CC_LONG, data: _Sixteen, num: UInt32
    public init() { self.init(A: 0, B: 0, C: 0, D: 0, Nl: 0, Nh: 0, data: none, num: 0) }
    public init(A: CC_LONG, B: CC_LONG, C: CC_LONG, D: CC_LONG, Nl: CC_LONG, Nh: CC_LONG, data: _Sixteen, num: UInt32) { (self.A, self.B, self.C, self.D, self.Nl, self.Nh, self.data, self.num) = (A, B, C, D, Nl, Nh, data, num) }
}
public struct CC_MD5state_st {
    public var A: CC_LONG, B: CC_LONG, C: CC_LONG, D: CC_LONG, Nl: CC_LONG, Nh: CC_LONG, data: _Sixteen, num: Int32
    public init() { self.init(A: 0, B: 0, C: 0, D: 0, Nl: 0, Nh: 0, data: none, num: 0) }
    public init(A: CC_LONG, B: CC_LONG, C: CC_LONG, D: CC_LONG, Nl: CC_LONG, Nh: CC_LONG, data: _Sixteen, num: Int32) { (self.A, self.B, self.C, self.D, self.Nl, self.Nh, self.data, self.num) = (A, B, C, D, Nl, Nh, data, num) }
}
public struct CC_SHA1state_st {
    public var h0: CC_LONG, h1: CC_LONG, h2: CC_LONG, h3: CC_LONG, h4: CC_LONG, Nl: CC_LONG, Nh: CC_LONG, data: _Sixteen, num: Int32
    public init() { self.init(h0: 0, h1: 0, h2: 0, h3: 0, h4: 0, Nl: 0, Nh: 0, data: none, num: 0) }
    public init(h0: CC_LONG, h1: CC_LONG, h2: CC_LONG, h3: CC_LONG, h4: CC_LONG, Nl: CC_LONG, Nh: CC_LONG, data: _Sixteen, num: Int32) { (self.h0, self.h1, self.h2, self.h3, self.h4, self.Nl, self.Nh, self.data, self.num) = (h0, h1, h2, h3, h4, Nl, Nh, data, num) }
}
public struct CC_SHA256state_st {
    public var count: (CC_LONG, CC_LONG), hash: _Eight, wbuf: _Sixteen
    public init() { self.init(count: (0, 0), hash: (0, 0, 0, 0, 0, 0, 0, 0), wbuf: none) }
    public init(count: (CC_LONG, CC_LONG), hash: _Eight, wbuf: _Sixteen) { (self.count, self.hash, self.wbuf) = (count, hash, wbuf) }
}
public struct CC_SHA512state_st {
    public var count: (CC_LONG64, CC_LONG64), hash: _EightLong, wbuf: _SixteenLong
    public init() { self.init(count: (0, 0), hash: (0, 0, 0, 0, 0, 0, 0, 0), wbuf: (0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)) }
    public init(count: (CC_LONG64, CC_LONG64), hash: _EightLong, wbuf: _SixteenLong) { (self.count, self.hash, self.wbuf) = (count, hash, wbuf) }
}
public typealias CC_MD2_CTX = CC_MD2state_st
public typealias CC_MD4_CTX = CC_MD4state_st
public typealias CC_MD5_CTX = CC_MD5state_st
public typealias CC_SHA1_CTX = CC_SHA1state_st
public typealias CC_SHA256_CTX = CC_SHA256state_st
public typealias CC_SHA512_CTX = CC_SHA512state_st

@inline(__always) private func begin(_ kind: Int, _ c: UnsafeMutableRawPointer?) -> Int32 { guard let c else { return 0 }; _digestAt(kind, 0, c); return 1 }
@inline(__always) private func go(_ kind: Int, _ c: UnsafeMutableRawPointer?, _ data: UnsafeRawPointer?, _ n: CC_LONG) -> Int32 { if n > 0, let c { _digestAt(kind, 1, c, from: data, Int(n)) }; return 1 }
@inline(__always) private func end(_ kind: Int, _ c: UnsafeMutableRawPointer?, _ to: UnsafeMutablePointer<UInt8>?) -> Int32 { guard let c, let to else { return 0 }; _digestAt(kind, 2, c, to: to); return 1 }
private func all(_ kind: Int, _ data: UnsafeRawPointer?, _ n: CC_LONG, _ to: UnsafeMutablePointer<UInt8>?) -> UnsafeMutablePointer<UInt8>? {
    guard let to else { return nil }
    withUnsafeTemporaryAllocation(byteCount: 208, alignment: 16) {
        let c = $0.baseAddress!
        _digestAt(kind, 0, c)
        if n > 0 { _digestAt(kind, 1, c, from: data, Int(n)) }
        _digestAt(kind, 2, c, to: to)
    }
    return to
}
@discardableResult public func CC_MD2_Init(_ c: UnsafeMutablePointer<CC_MD2_CTX>!) -> Int32 { return begin(7, c) }
@discardableResult public func CC_MD2_Update(_ c: UnsafeMutablePointer<CC_MD2_CTX>!, _ data: UnsafeRawPointer!, _ len: CC_LONG) -> Int32 { return go(7, c, data, len) }
@discardableResult public func CC_MD2_Final(_ md: UnsafeMutablePointer<UInt8>!, _ c: UnsafeMutablePointer<CC_MD2_CTX>!) -> Int32 { return end(7, c, md) }
@discardableResult public func CC_MD2(_ data: UnsafeRawPointer!, _ len: CC_LONG, _ md: UnsafeMutablePointer<UInt8>!) -> UnsafeMutablePointer<UInt8>! { return all(7, data, len, md) }
@discardableResult public func CC_MD4_Init(_ c: UnsafeMutablePointer<CC_MD4_CTX>!) -> Int32 { return begin(6, c) }
@discardableResult public func CC_MD4_Update(_ c: UnsafeMutablePointer<CC_MD4_CTX>!, _ data: UnsafeRawPointer!, _ len: CC_LONG) -> Int32 { return go(6, c, data, len) }
@discardableResult public func CC_MD4_Final(_ md: UnsafeMutablePointer<UInt8>!, _ c: UnsafeMutablePointer<CC_MD4_CTX>!) -> Int32 { return end(6, c, md) }
@discardableResult public func CC_MD4(_ data: UnsafeRawPointer!, _ len: CC_LONG, _ md: UnsafeMutablePointer<UInt8>!) -> UnsafeMutablePointer<UInt8>! { return all(6, data, len, md) }
@discardableResult public func CC_MD5_Init(_ c: UnsafeMutablePointer<CC_MD5_CTX>!) -> Int32 { return begin(0, c) }
@discardableResult public func CC_MD5_Update(_ c: UnsafeMutablePointer<CC_MD5_CTX>!, _ data: UnsafeRawPointer!, _ len: CC_LONG) -> Int32 { return go(0, c, data, len) }
@discardableResult public func CC_MD5_Final(_ md: UnsafeMutablePointer<UInt8>!, _ c: UnsafeMutablePointer<CC_MD5_CTX>!) -> Int32 { return end(0, c, md) }
@discardableResult public func CC_MD5(_ data: UnsafeRawPointer!, _ len: CC_LONG, _ md: UnsafeMutablePointer<UInt8>!) -> UnsafeMutablePointer<UInt8>! { return all(0, data, len, md) }
@discardableResult public func CC_SHA1_Init(_ c: UnsafeMutablePointer<CC_SHA1_CTX>!) -> Int32 { return begin(1, c) }
@discardableResult public func CC_SHA1_Update(_ c: UnsafeMutablePointer<CC_SHA1_CTX>!, _ data: UnsafeRawPointer!, _ len: CC_LONG) -> Int32 { return go(1, c, data, len) }
@discardableResult public func CC_SHA1_Final(_ md: UnsafeMutablePointer<UInt8>!, _ c: UnsafeMutablePointer<CC_SHA1_CTX>!) -> Int32 { return end(1, c, md) }
@discardableResult public func CC_SHA1(_ data: UnsafeRawPointer!, _ len: CC_LONG, _ md: UnsafeMutablePointer<UInt8>!) -> UnsafeMutablePointer<UInt8>! { return all(1, data, len, md) }
@discardableResult public func CC_SHA224_Init(_ c: UnsafeMutablePointer<CC_SHA256_CTX>!) -> Int32 { return begin(2, c) }
@discardableResult public func CC_SHA224_Update(_ c: UnsafeMutablePointer<CC_SHA256_CTX>!, _ data: UnsafeRawPointer!, _ len: CC_LONG) -> Int32 { return go(2, c, data, len) }
@discardableResult public func CC_SHA224_Final(_ md: UnsafeMutablePointer<UInt8>!, _ c: UnsafeMutablePointer<CC_SHA256_CTX>!) -> Int32 { return end(2, c, md) }
@discardableResult public func CC_SHA224(_ data: UnsafeRawPointer!, _ len: CC_LONG, _ md: UnsafeMutablePointer<UInt8>!) -> UnsafeMutablePointer<UInt8>! { return all(2, data, len, md) }
@discardableResult public func CC_SHA256_Init(_ c: UnsafeMutablePointer<CC_SHA256_CTX>!) -> Int32 { return begin(3, c) }
@discardableResult public func CC_SHA256_Update(_ c: UnsafeMutablePointer<CC_SHA256_CTX>!, _ data: UnsafeRawPointer!, _ len: CC_LONG) -> Int32 { return go(3, c, data, len) }
@discardableResult public func CC_SHA256_Final(_ md: UnsafeMutablePointer<UInt8>!, _ c: UnsafeMutablePointer<CC_SHA256_CTX>!) -> Int32 { return end(3, c, md) }
@discardableResult public func CC_SHA256(_ data: UnsafeRawPointer!, _ len: CC_LONG, _ md: UnsafeMutablePointer<UInt8>!) -> UnsafeMutablePointer<UInt8>! { return all(3, data, len, md) }
@discardableResult public func CC_SHA384_Init(_ c: UnsafeMutablePointer<CC_SHA512_CTX>!) -> Int32 { return begin(4, c) }
@discardableResult public func CC_SHA384_Update(_ c: UnsafeMutablePointer<CC_SHA512_CTX>!, _ data: UnsafeRawPointer!, _ len: CC_LONG) -> Int32 { return go(4, c, data, len) }
@discardableResult public func CC_SHA384_Final(_ md: UnsafeMutablePointer<UInt8>!, _ c: UnsafeMutablePointer<CC_SHA512_CTX>!) -> Int32 { return end(4, c, md) }
@discardableResult public func CC_SHA384(_ data: UnsafeRawPointer!, _ len: CC_LONG, _ md: UnsafeMutablePointer<UInt8>!) -> UnsafeMutablePointer<UInt8>! { return all(4, data, len, md) }
@discardableResult public func CC_SHA512_Init(_ c: UnsafeMutablePointer<CC_SHA512_CTX>!) -> Int32 { return begin(5, c) }
@discardableResult public func CC_SHA512_Update(_ c: UnsafeMutablePointer<CC_SHA512_CTX>!, _ data: UnsafeRawPointer!, _ len: CC_LONG) -> Int32 { return go(5, c, data, len) }
@discardableResult public func CC_SHA512_Final(_ md: UnsafeMutablePointer<UInt8>!, _ c: UnsafeMutablePointer<CC_SHA512_CTX>!) -> Int32 { return end(5, c, md) }
@discardableResult public func CC_SHA512(_ data: UnsafeRawPointer!, _ len: CC_LONG, _ md: UnsafeMutablePointer<UInt8>!) -> UnsafeMutablePointer<UInt8>! { return all(5, data, len, md) }

// MARK: Codes that prove a message

public typealias CCHmacAlgorithm = UInt32
public let kCCHmacAlgSHA1 = 0, kCCHmacAlgMD5 = 1, kCCHmacAlgSHA256 = 2, kCCHmacAlgSHA384 = 3, kCCHmacAlgSHA512 = 4, kCCHmacAlgSHA224 = 5
public let CC_HMAC_CONTEXT_SIZE: Int32 = 96
/// 96 words. Which hash it is is in the last of them.
public struct CCHmacContext {
    public var ctx: (_Sixteen, _Sixteen, _Sixteen, _Sixteen, _Sixteen, _Sixteen)
    public init() { ctx = (none, none, none, none, none, none) }
}
private func kind(_ a: CCHmacAlgorithm) -> Int {
    guard a < 6 else { unready("CCHmac with the algorithm \(a)") }
    return [1, 0, 3, 4, 5, 2][Int(a)]
}
public func CCHmacInit(_ ctx: UnsafeMutablePointer<CCHmacContext>!, _ algorithm: CCHmacAlgorithm, _ key: UnsafeRawPointer!, _ keyLength: Int) {
    let k = kind(algorithm)
    _macAt(k, 0, ctx, from: key, keyLength)
    ctx.pointee.ctx.5.15 = UInt32(k)
}
public func CCHmacUpdate(_ ctx: UnsafeMutablePointer<CCHmacContext>!, _ data: UnsafeRawPointer!, _ dataLength: Int) { _macAt(Int(ctx.pointee.ctx.5.15), 1, ctx, from: data, dataLength) }
public func CCHmacFinal(_ ctx: UnsafeMutablePointer<CCHmacContext>!, _ macOut: UnsafeMutableRawPointer!) { _macAt(Int(ctx.pointee.ctx.5.15), 2, ctx, to: macOut) }
public func CCHmac(_ algorithm: CCHmacAlgorithm, _ key: UnsafeRawPointer!, _ keyLength: Int, _ data: UnsafeRawPointer!, _ dataLength: Int, _ macOut: UnsafeMutableRawPointer!) {
    var c = CCHmacContext()
    CCHmacInit(&c, algorithm, key, keyLength)
    CCHmacUpdate(&c, data, dataLength)
    CCHmacFinal(&c, macOut)
}

// MARK: Keys

public typealias CCPBKDFAlgorithm = UInt32
public typealias CCPseudoRandomAlgorithm = UInt32
public let kCCPBKDF2 = 2, kCCPRFHmacAlgSHA1 = 1, kCCPRFHmacAlgSHA224 = 2, kCCPRFHmacAlgSHA256 = 3, kCCPRFHmacAlgSHA384 = 4, kCCPRFHmacAlgSHA512 = 5
@discardableResult public func CCKeyDerivationPBKDF(_ algorithm: CCPBKDFAlgorithm, _ password: UnsafePointer<CChar>!, _ passwordLen: Int, _ salt: UnsafePointer<UInt8>!, _ saltLen: Int, _ prf: CCPseudoRandomAlgorithm, _ rounds: UInt32, _ derivedKey: UnsafeMutablePointer<UInt8>!, _ derivedKeyLen: Int) -> Int32 {
    guard algorithm == 2, password != nil, salt != nil || saltLen == 0, (1...5).contains(prf), rounds > 0, let derivedKey, derivedKeyLen > 0 else { return Int32(kCCParamError) }
    _deriveAt(Int(prf), password, passwordLen, salt, saltLen, rounds: Int(rounds), derivedKey, derivedKeyLen)
    return 0
}
/// How many rounds take so many milliseconds here
public func CCCalibratePBKDF(_ algorithm: CCPBKDFAlgorithm, _ passwordLen: Int, _ saltLen: Int, _ prf: CCPseudoRandomAlgorithm, _ derivedKeyLen: Int, _ msec: UInt32) -> UInt32 {
    guard algorithm == 2, (1...5).contains(prf), derivedKeyLen > 0 else { return UInt32(bitPattern: Int32(kCCParamError)) }
    let word = [UInt8](repeating: 97, count: max(passwordLen, saltLen, 1)), rounds = 10_000
    var key = [UInt8](repeating: 0, count: derivedKeyLen)
    let begun = _now(0)
    _deriveAt(Int(prf), word, passwordLen, word, saltLen, rounds: rounds, &key, derivedKeyLen)
    return UInt32(clamping: UInt64(rounds) * UInt64(msec) * 1_000_000 / max(_now(0) - begun, 1))
}

public typealias CCWrappingAlgorithm = UInt32
public let kCCWRAPAES = 1, CCrfc3394_ivLen = 8
public let CCrfc3394_iv: UnsafePointer<UInt8>! = { let at = UnsafeMutablePointer<UInt8>.allocate(capacity: 8); at.initialize(repeating: 0xA6, count: 8); return UnsafePointer(at) }()
public func CCSymmetricWrappedSize(_ algorithm: CCWrappingAlgorithm, _ rawKeyLen: Int) -> Int { return rawKeyLen + 8 }
public func CCSymmetricUnwrappedSize(_ algorithm: CCWrappingAlgorithm, _ wrappedKeyLen: Int) -> Int { return wrappedKeyLen - 8 }
private func wrap(_ bytes: inout [UInt8], _ key: UnsafeRawPointer, _ size: Int, back: Bool) -> Bool {
    let n = bytes.count / 8 - 1
    return withUnsafeTemporaryAllocation(byteCount: _cryptorBytes + 16, alignment: 16) { room in
        let c = room.baseAddress!, block = c + _cryptorBytes
        guard _cryptorAt(0, c, (back ? 1 : 0) | 1 << 8, Int(bitPattern: key), size) == 0 else { return false }
        return bytes.withUnsafeMutableBytes { all in
            let first = all.baseAddress!
            for step in 0..<(6 * n) {
                let t = back ? 6 * n - step : step + 1, one = first + 8 * ((t - 1) % n + 1)
                block.copyMemory(from: first, byteCount: 8)
                if back { block.storeBytes(of: block.load(as: UInt64.self) ^ UInt64(t).bigEndian, as: UInt64.self) }
                (block + 8).copyMemory(from: one, byteCount: 8)
                _ = _cryptorAt(1, c, Int(bitPattern: block), 16, Int(bitPattern: block), 16)
                if !back { block.storeBytes(of: block.load(as: UInt64.self) ^ UInt64(t).bigEndian, as: UInt64.self) }
                first.copyMemory(from: block, byteCount: 8)
                one.copyMemory(from: block + 8, byteCount: 8)
            }
            return true
        }
    }
}
@discardableResult public func CCSymmetricKeyWrap(_ algorithm: CCWrappingAlgorithm, _ iv: UnsafePointer<UInt8>!, _ ivLen: Int, _ kek: UnsafePointer<UInt8>!, _ kekLen: Int, _ rawKey: UnsafePointer<UInt8>!, _ rawKeyLen: Int, _ wrappedKey: UnsafeMutablePointer<UInt8>!, _ wrappedKeyLen: UnsafeMutablePointer<Int>!) -> Int32 {
    let room = wrappedKeyLen.pointee
    wrappedKeyLen.pointee = 0
    guard algorithm == 1, ivLen == 8, rawKeyLen >= 16, rawKeyLen % 8 == 0 else { return Int32(kCCParamError) }
    guard room >= rawKeyLen + 8 else { wrappedKeyLen.pointee = rawKeyLen + 8; return Int32(kCCBufferTooSmall) }
    var all = Array(UnsafeBufferPointer(start: iv, count: 8)) + UnsafeBufferPointer(start: rawKey, count: rawKeyLen)
    guard wrap(&all, kek, kekLen, back: false) else { return Int32(kCCParamError) }
    wrappedKey.update(from: all, count: all.count)
    wrappedKeyLen.pointee = all.count
    return 0
}
@discardableResult public func CCSymmetricKeyUnwrap(_ algorithm: CCWrappingAlgorithm, _ iv: UnsafePointer<UInt8>!, _ ivLen: Int, _ kek: UnsafePointer<UInt8>!, _ kekLen: Int, _ wrappedKey: UnsafePointer<UInt8>!, _ wrappedKeyLen: Int, _ rawKey: UnsafeMutablePointer<UInt8>!, _ rawKeyLen: UnsafeMutablePointer<Int>!) -> Int32 {
    let room = rawKeyLen.pointee
    rawKeyLen.pointee = 0
    guard algorithm == 1, ivLen == 8 else { return Int32(kCCParamError) }
    guard wrappedKeyLen >= 24, wrappedKeyLen % 8 == 0 else { return Int32(kCCDecodeError) }
    guard room >= wrappedKeyLen - 8 else { rawKeyLen.pointee = wrappedKeyLen - 8; return Int32(kCCBufferTooSmall) }
    var all = Array(UnsafeBufferPointer(start: wrappedKey, count: wrappedKeyLen)), wrong: UInt8 = 0
    guard wrap(&all, kek, kekLen, back: true) else { return Int32(kCCParamError) }
    for i in 0..<8 { wrong |= all[i] ^ iv[i] }
    if wrong != 0 { return Int32(kCCDecodeError) }
    all.withUnsafeBufferPointer { rawKey.update(from: $0.baseAddress! + 8, count: wrappedKeyLen - 8) }
    rawKeyLen.pointee = wrappedKeyLen - 8
    return 0
}

@discardableResult public func CCRandomGenerateBytes(_ bytes: UnsafeMutableRawPointer!, _ count: Int) -> CCStatus {
    if count == 0 { return 0 }
    guard let bytes else { return CCStatus(kCCParamError) }
    arc4random_buf(bytes, count)
    return 0
}

// MARK: Ciphers

public typealias CCCryptorRef = OpaquePointer
public typealias CCOperation = UInt32
public typealias CCAlgorithm = UInt32
public typealias CCOptions = UInt32
public typealias CCMode = UInt32
public typealias CCPadding = UInt32
public typealias CCModeOptions = UInt32
public let kCCEncrypt = 0, kCCDecrypt = 1
public let kCCAlgorithmAES128 = 0, kCCAlgorithmAES = 0, kCCAlgorithmDES = 1, kCCAlgorithm3DES = 2, kCCAlgorithmCAST = 3, kCCAlgorithmRC4 = 4, kCCAlgorithmRC2 = 5, kCCAlgorithmBlowfish = 6
public let kCCOptionPKCS7Padding = 1, kCCOptionECBMode = 2
public let kCCKeySizeAES128 = 16, kCCKeySizeAES192 = 24, kCCKeySizeAES256 = 32, kCCKeySizeDES = 8, kCCKeySize3DES = 24, kCCKeySizeMinCAST = 5, kCCKeySizeMaxCAST = 16
public let kCCKeySizeMinRC4 = 1, kCCKeySizeMaxRC4 = 512, kCCKeySizeMinRC2 = 1, kCCKeySizeMaxRC2 = 128, kCCKeySizeMinBlowfish = 8, kCCKeySizeMaxBlowfish = 56
public let kCCBlockSizeAES128 = 16, kCCBlockSizeDES = 8, kCCBlockSize3DES = 8, kCCBlockSizeCAST = 8, kCCBlockSizeRC2 = 8, kCCBlockSizeBlowfish = 8
public let kCCContextSizeAES128 = 404, kCCContextSizeDES = 240, kCCContextSize3DES = 496, kCCContextSizeCAST = 240, kCCContextSizeRC4 = 1072
public let kCCModeECB = 1, kCCModeCBC = 2, kCCModeCFB = 3, kCCModeCTR = 4, kCCModeOFB = 7, kCCModeRC4 = 9, kCCModeCFB8 = 10, kCCModeOptionCTR_BE = 2
public let ccNoPadding = 0, ccPKCS7Padding = 1

private func begin(_ c: UnsafeMutableRawPointer, _ op: CCOperation, _ mode: CCMode, _ alg: CCAlgorithm, _ padded: Bool, _ key: UnsafeRawPointer?, _ keyLength: Int, _ iv: UnsafeRawPointer?) -> CCCryptorStatus {
    guard op < 2 else { unready("a CCCryptor with the operation \(op)") }
    let s = _cryptorAt(0, c, Int(op) | (padded ? 2 : 0) | Int(mode & 255) << 8 | Int(alg & 0xFFFF) << 16, Int(bitPattern: key), keyLength, Int(bitPattern: iv))
    if s == 1 { unready("a CCCryptor with the algorithm \(alg) in the mode \(mode)") }
    return CCCryptorStatus(s)
}
private func mode(_ o: CCOptions) -> CCMode { return CCMode(o & 2 != 0 ? kCCModeECB : kCCModeCBC) }
private func give(_ to: UnsafeMutablePointer<CCCryptorRef?>!, _ body: (UnsafeMutableRawPointer) -> CCCryptorStatus) -> CCCryptorStatus {
    guard let to else { return CCCryptorStatus(kCCParamError) }
    let c = UnsafeMutableRawPointer.allocate(byteCount: _cryptorBytes, alignment: 16), s = body(c)
    if s == 0 { to.pointee = CCCryptorRef(c) } else { c.deallocate() }
    return s
}
@discardableResult public func CCCryptorCreate(_ op: CCOperation, _ alg: CCAlgorithm, _ options: CCOptions, _ key: UnsafeRawPointer!, _ keyLength: Int, _ iv: UnsafeRawPointer!, _ cryptorRef: UnsafeMutablePointer<CCCryptorRef?>!) -> CCCryptorStatus {
    return give(cryptorRef) { begin($0, op, mode(options), alg, options & 1 != 0, key, keyLength, iv) }
}
/// In memory that the caller has: it is one of ours all the same, and how much of it was used is said to be all that is asked for.
@discardableResult public func CCCryptorCreateFromData(_ op: CCOperation, _ alg: CCAlgorithm, _ options: CCOptions, _ key: UnsafeRawPointer!, _ keyLength: Int, _ iv: UnsafeRawPointer!, _ data: UnsafeRawPointer!, _ dataLength: Int, _ cryptorRef: UnsafeMutablePointer<CCCryptorRef?>!, _ dataUsed: UnsafeMutablePointer<Int>!) -> CCCryptorStatus { unready("CCCryptorCreateFromData") }
@discardableResult public func CCCryptorCreateWithMode(_ op: CCOperation, _ mode: CCMode, _ alg: CCAlgorithm, _ padding: CCPadding, _ iv: UnsafeRawPointer!, _ key: UnsafeRawPointer!, _ keyLength: Int, _ tweak: UnsafeRawPointer!, _ tweakLength: Int, _ numRounds: Int32, _ options: CCModeOptions, _ cryptorRef: UnsafeMutablePointer<CCCryptorRef?>!) -> CCCryptorStatus {
    return give(cryptorRef) { begin($0, op, mode, alg, padding == 1, key, keyLength, iv) }
}
private func at(_ c: CCCryptorRef?) -> UnsafeMutableRawPointer? { return c.map { UnsafeMutableRawPointer($0) } }
private let wrong = CCCryptorStatus(kCCParamError)
@discardableResult public func CCCryptorRelease(_ cryptorRef: CCCryptorRef!) -> CCCryptorStatus {
    guard let c = at(cryptorRef) else { return 0 }
    memset_s(c, _cryptorBytes, 0, _cryptorBytes)
    c.deallocate()
    return 0
}
@discardableResult public func CCCryptorUpdate(_ cryptorRef: CCCryptorRef!, _ dataIn: UnsafeRawPointer!, _ dataInLength: Int, _ dataOut: UnsafeMutableRawPointer!, _ dataOutAvailable: Int, _ dataOutMoved: UnsafeMutablePointer<Int>!) -> CCCryptorStatus {
    guard let c = at(cryptorRef) else { return wrong }
    return CCCryptorStatus(_cryptorAt(1, c, Int(bitPattern: dataIn), dataInLength, Int(bitPattern: dataOut), dataOutAvailable, Int(bitPattern: dataOutMoved)))
}
@discardableResult public func CCCryptorFinal(_ cryptorRef: CCCryptorRef!, _ dataOut: UnsafeMutableRawPointer!, _ dataOutAvailable: Int, _ dataOutMoved: UnsafeMutablePointer<Int>!) -> CCCryptorStatus {
    guard let c = at(cryptorRef) else { return wrong }
    return CCCryptorStatus(_cryptorAt(2, c, Int(bitPattern: dataOut), dataOutAvailable, Int(bitPattern: dataOutMoved)))
}
public func CCCryptorGetOutputLength(_ cryptorRef: CCCryptorRef!, _ inputLength: Int, _ final: Bool) -> Int { return at(cryptorRef).map { _cryptorAt(3, $0, inputLength, final ? 1 : 0) } ?? 0 }
@discardableResult public func CCCryptorReset(_ cryptorRef: CCCryptorRef!, _ iv: UnsafeRawPointer!) -> CCCryptorStatus { return at(cryptorRef).map { CCCryptorStatus(_cryptorAt(4, $0, Int(bitPattern: iv))) } ?? wrong }
@discardableResult public func CCCrypt(_ op: CCOperation, _ alg: CCAlgorithm, _ options: CCOptions, _ key: UnsafeRawPointer!, _ keyLength: Int, _ iv: UnsafeRawPointer!, _ dataIn: UnsafeRawPointer!, _ dataInLength: Int, _ dataOut: UnsafeMutableRawPointer!, _ dataOutAvailable: Int, _ dataOutMoved: UnsafeMutablePointer<Int>!) -> CCCryptorStatus {
    return withUnsafeTemporaryAllocation(byteCount: _cryptorBytes, alignment: 16) {
        let c = $0.baseAddress!, s = begin(c, op, mode(options), alg, options & 1 != 0, key, keyLength, iv)
        defer { memset_s(c, _cryptorBytes, 0, _cryptorBytes) }
        return s != 0 ? s : CCCryptorStatus(_cryptorAt(5, c, Int(bitPattern: dataIn), dataInLength, Int(bitPattern: dataOut), dataOutAvailable, Int(bitPattern: dataOutMoved)))
    }
}
