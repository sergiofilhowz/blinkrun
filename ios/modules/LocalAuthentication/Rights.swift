import Foundation

// What is done only after its owner was asked for: a right, and those that the phone keeps with a key and a secret of their own.
// In a simulator nobody can be asked: rights are kept and found, and their keys work, but none of them is ever authorized.

/// What is called back is called back from elsewhere, never at once.
private func later(_ f: @escaping () -> Void) { nonisolated(unsafe) let f = f; DispatchQueue.global().async { f() } }
private func answer<T>(_ ask: (@escaping (T?, (any Error)?) -> Void) -> Void) async throws -> T {
    try await withCheckedThrowingContinuation { k in ask { if let v = $0 { k.resume(returning: v) } else { k.resume(throwing: $1!) } } }
}
private func done(_ ask: (@escaping ((any Error)?) -> Void) -> Void) async throws {
    try await withCheckedThrowingContinuation { (k: CheckedContinuation<Void, any Error>) in ask { if let e = $0 { k.resume(throwing: e) } else { k.resume() } } }
}

open class LABiometryFallbackRequirement: NSObject, @unchecked Sendable {
    fileprivate override init() {}
    open class var `default`: LABiometryFallbackRequirement { .init() }
    open class var devicePasscode: LABiometryFallbackRequirement { .init() }
}
open class LAAuthenticationRequirement: NSObject, @unchecked Sendable {
    fileprivate override init() {}
    open class var `default`: LAAuthenticationRequirement { .init() }
    open class var biometry: LAAuthenticationRequirement { .init() }
    open class var biometryCurrentSet: LAAuthenticationRequirement { .init() }
    open class func biometry(fallback f: LABiometryFallbackRequirement) -> LAAuthenticationRequirement { .init() }
}
/// What a question may stand in front of: a window
public typealias LAPresentationContext = NSObject

open class LARight: NSObject, @unchecked Sendable {
    @_foreign public enum State: Int, Sendable { case unknown, authorizing, authorized, notAuthorized }
    @objc open private(set) dynamic var state = State.unknown
    open var tag = 0
    public override init() {}
    public init(requirement r: LAAuthenticationRequirement) {}
    open func checkCanAuthorize(completion f: @escaping ((any Error)?) -> Void) { later { f(_nobodyToAsk()) } }
    open func checkCanAuthorize() async throws { try await done { checkCanAuthorize(completion: $0) } }
    open func authorize(localizedReason r: String, completion f: @escaping ((any Error)?) -> Void) { later { [self] in state = .authorizing; state = .notAuthorized; f(_nobodyToAsk()) } }
    open func authorize(localizedReason r: String) async throws { try await done { authorize(localizedReason: r, completion: $0) } }
    open func authorize(localizedReason r: String, in w: LAPresentationContext, completion f: @escaping ((any Error)?) -> Void) { authorize(localizedReason: r, completion: f) }
    open func authorize(localizedReason r: String, in w: LAPresentationContext) async throws { try await authorize(localizedReason: r) }
    open func deauthorize(completion f: @escaping () -> Void) { later { [self] in if state != .notAuthorized { state = .notAuthorized }; f() } }
    open func deauthorize() async { await withCheckedContinuation { k in deauthorize { k.resume() } } }
}
public final class LAPersistedRight: LARight, @unchecked Sendable {
    public let key: LAPrivateKey, secret: LASecret
    fileprivate let name: String
    fileprivate init(_ n: String, _ k: SecKey, _ s: Data?) { (name, key, secret) = (n, LAPrivateKey(k), LASecret(s)) }
}
public final class LASecret: NSObject, @unchecked Sendable {
    private let data: Data?
    fileprivate init(_ d: Data?) { data = d }
    /// UNMEASURED: what a right without a secret says
    public func loadData(completion f: @escaping (Data?, (any Error)?) -> Void) { later { [data] in data == nil ? f(nil, missing("nobody knows a secret")) : f(data, nil) } }
    public func loadData() async throws -> Data { try await answer { loadData(completion: $0) } }
}
private func missing(_ why: String) -> NSError {
    NSError(domain: LAErrorDomain, code: -1019, userInfo: [NSLocalizedDescriptionKey: "Biometric accessory is not connected.", NSUnderlyingErrorKey: NSError(domain: LAErrorDomain, code: -1019, userInfo: [NSLocalizedDescriptionKey: "Biometric accessory is not connected.", NSDebugDescriptionErrorKey: why])])
}
private func made(_ f: (inout Unmanaged<CFError>?) -> CFData?, _ done: @escaping (Data?, (any Error)?) -> Void) {
    var e: Unmanaged<CFError>?
    let d = f(&e) as Data?, wrong = e?.takeRetainedValue() as (any Error)?
    later { done(d, wrong) }
}
public final class LAPublicKey: NSObject, @unchecked Sendable {
    private let key: SecKey
    fileprivate init(_ k: SecKey) { key = k }
    public func canEncrypt(using a: SecKeyAlgorithm) -> Bool { SecKeyIsAlgorithmSupported(key, .encrypt, a) }
    public func canVerify(using a: SecKeyAlgorithm) -> Bool { SecKeyIsAlgorithmSupported(key, .verify, a) }
    public func exportBytes(completion f: @escaping (Data?, (any Error)?) -> Void) { made({ SecKeyCopyExternalRepresentation(key, &$0) }, f) }
    public func exportBytes() async throws -> Data { try await answer { exportBytes(completion: $0) } }
    public func encrypt(_ d: Data, algorithm a: SecKeyAlgorithm, completion f: @escaping (Data?, (any Error)?) -> Void) { made({ SecKeyCreateEncryptedData(key, a, d as CFData, &$0) }, f) }
    public func encrypt(_ d: Data, algorithm a: SecKeyAlgorithm) async throws -> Data { try await answer { encrypt(d, algorithm: a, completion: $0) } }
    public func verify(_ d: Data, signature s: Data, algorithm a: SecKeyAlgorithm, completion f: @escaping ((any Error)?) -> Void) {
        made({ SecKeyVerifySignature(key, a, d as CFData, s as CFData, &$0) ? d as CFData : nil }) { f($0 == nil ? $1 : nil) }
    }
    public func verify(_ d: Data, signature s: Data, algorithm a: SecKeyAlgorithm) async throws { try await done { verify(d, signature: s, algorithm: a, completion: $0) } }
}
public final class LAPrivateKey: NSObject, @unchecked Sendable {
    private let key: SecKey
    public let publicKey: LAPublicKey
    fileprivate init(_ k: SecKey) { (key, publicKey) = (k, LAPublicKey(SecKeyCopyPublicKey(k)!)) }
    public func canDecrypt(using a: SecKeyAlgorithm) -> Bool { SecKeyIsAlgorithmSupported(key, .decrypt, a) }
    public func canExchangeKeys(using a: SecKeyAlgorithm) -> Bool { SecKeyIsAlgorithmSupported(key, .keyExchange, a) }
    public func canSign(using a: SecKeyAlgorithm) -> Bool { SecKeyIsAlgorithmSupported(key, .sign, a) }
    public func sign(_ d: Data, algorithm a: SecKeyAlgorithm, completion f: @escaping (Data?, (any Error)?) -> Void) { made({ SecKeyCreateSignature(key, a, d as CFData, &$0) }, f) }
    public func sign(_ d: Data, algorithm a: SecKeyAlgorithm) async throws -> Data { try await answer { sign(d, algorithm: a, completion: $0) } }
    public func decrypt(_ d: Data, algorithm a: SecKeyAlgorithm, completion f: @escaping (Data?, (any Error)?) -> Void) { made({ SecKeyCreateDecryptedData(key, a, d as CFData, &$0) }, f) }
    public func decrypt(_ d: Data, algorithm a: SecKeyAlgorithm) async throws -> Data { try await answer { decrypt(d, algorithm: a, completion: $0) } }
    public func exchangeKeys(publicKey p: Data, algorithm a: SecKeyAlgorithm, parameters: [AnyHashable: Any], completion f: @escaping (Data?, (any Error)?) -> Void) {
        made({
            guard let other = SecKeyCreateWithData(p as CFData, [kSecAttrKeyType: kSecAttrKeyTypeECSECPrimeRandom, kSecAttrKeyClass: kSecAttrKeyClassPublic] as CFDictionary, &$0) else { return nil }
            return SecKeyCopyKeyExchangeResult(key, a, other, parameters as CFDictionary, &$0)
        }, f)
    }
    public func exchangeKeys(publicKey p: Data, algorithm a: SecKeyAlgorithm, parameters: [AnyHashable: Any]) async throws -> Data { try await answer { exchangeKeys(publicKey: p, algorithm: a, parameters: parameters, completion: $0) } }
}

/// Keeps them in the keychain: a key of the enclave, and the secret beside it.
public final class LARightStore: NSObject, @unchecked Sendable {
    public static let shared = LARightStore()
    private override init() {}
    private static let begin = "com.apple.LocalAuthentication:Authorization:"
    private func tag(_ id: String) -> Data { Data((LARightStore.begin + id).utf8) }
    private func key(_ id: String) -> [CFString: Any] { [kSecClass: kSecClassKey, kSecAttrApplicationTag: tag(id), kSecAttrKeyClass: kSecAttrKeyClassPrivate] }
    private func secret(_ id: String) -> [CFString: Any] { [kSecClass: kSecClassGenericPassword, kSecAttrService: "com.apple.LocalAuthentication", kSecAttrAccount: LARightStore.begin + id] }
    private func drop(_ id: String) { SecItemDelete(key(id) as CFDictionary); SecItemDelete(secret(id) as CFDictionary) }

    public func right(forIdentifier id: String, completion f: @escaping (LAPersistedRight?, (any Error)?) -> Void) {
        var k: CFTypeRef?, s: CFTypeRef?
        guard SecItemCopyMatching(key(id).merging([kSecReturnRef: true]) { $1 } as CFDictionary, &k) == errSecSuccess else {
            let t = tag(id), atag = "{length = \(t.count), bytes = 0x\(words(t)) }"
            let e = missing("No results for query {\n    atag = \(atag);\n    class = keys;\n    crtr = APLA;\n    kcls = 1;\n    labl = \"\(LARightStore.begin)\(id):akey\";\n    \"m_Limit\" = \"m_LimitOne\";\n    nleg = 1;\n    \"r_Attributes\" = 1;\n    \"r_Ref\" = 1;\n    tkid = \"com.apple.setoken:aks\";\n}")
            return later { f(nil, e) }
        }
        SecItemCopyMatching(secret(id).merging([kSecReturnData: true]) { $1 } as CFDictionary, &s)
        let r = LAPersistedRight(id, k as! SecKey, s as? Data)
        later { f(r, nil) }
    }
    /// Bytes as a phone writes them: some of the first, and the last of many
    private func words(_ d: Data) -> String {
        func four(_ d: Data) -> String { stride(from: d.startIndex, to: d.endIndex, by: 4).map { i in d[i..<min(i + 4, d.endIndex)].map { String($0 >> 4, radix: 16) + String($0 & 15, radix: 16) }.joined() }.joined(separator: " ") }
        return d.count <= 24 ? four(d) : four(d.prefix(16)) + " ... " + four(d.suffix(8))
    }
    public func right(forIdentifier id: String) async throws -> LAPersistedRight { try await answer { right(forIdentifier: id, completion: $0) } }
    public func saveRight(_ r: LARight, identifier id: String, completion f: @escaping (LAPersistedRight?, (any Error)?) -> Void) { save(id, nil, f) }
    public func saveRight(_ r: LARight, identifier id: String) async throws -> LAPersistedRight { try await answer { saveRight(r, identifier: id, completion: $0) } }
    public func saveRight(_ r: LARight, identifier id: String, secret s: Data, completion f: @escaping (LAPersistedRight?, (any Error)?) -> Void) { save(id, s, f) }
    public func saveRight(_ r: LARight, identifier id: String, secret s: Data) async throws -> LAPersistedRight { try await answer { saveRight(r, identifier: id, secret: s, completion: $0) } }
    private func save(_ id: String, _ s: Data?, _ f: @escaping (LAPersistedRight?, (any Error)?) -> Void) {
        drop(id)
        let kept: [CFString: Any] = [kSecAttrIsPermanent: true, kSecAttrApplicationTag: tag(id), kSecAttrLabel: LARightStore.begin + id + ":akey"]
        var e: Unmanaged<CFError>?
        guard let k = SecKeyCreateRandomKey([kSecAttrKeyType: kSecAttrKeyTypeECSECPrimeRandom, kSecAttrKeySizeInBits: 256, kSecAttrTokenID: kSecAttrTokenIDSecureEnclave, kSecPrivateKeyAttrs: kept] as CFDictionary, &e) else {
            let e = e!.takeRetainedValue() as any Error
            return later { f(nil, e) }
        }
        if let s { SecItemAdd(secret(id).merging([kSecValueData: s]) { $1 } as CFDictionary, nil) }
        let r = LAPersistedRight(id, k, s)
        later { f(r, nil) }
    }
    public func removeRight(_ r: LAPersistedRight, completion f: @escaping ((any Error)?) -> Void) { removeRight(forIdentifier: r.name, completion: f) }
    public func removeRight(_ r: LAPersistedRight) async throws { try await removeRight(forIdentifier: r.name) }
    /// One that isn't there is gone too.
    public func removeRight(forIdentifier id: String, completion f: @escaping ((any Error)?) -> Void) { drop(id); later { f(nil) } }
    public func removeRight(forIdentifier id: String) async throws { try await done { removeRight(forIdentifier: id, completion: $0) } }
    public func removeAllRights(completion f: @escaping ((any Error)?) -> Void) {
        var all: CFTypeRef?
        SecItemCopyMatching([kSecClass: kSecClassKey, kSecReturnAttributes: true, kSecMatchLimit: kSecMatchLimitAll] as CFDictionary, &all)
        for one in all as? [[String: Any]] ?? [] {
            if let t = one[kSecAttrApplicationTag as String] as? Data, let n = String(data: t, encoding: .utf8), n.hasPrefix(LARightStore.begin) { drop(String(n.dropFirst(LARightStore.begin.count))) }
        }
        later { f(nil) }
    }
    public func removeAllRights() async throws { try await done { removeAllRights(completion: $0) } }
}
