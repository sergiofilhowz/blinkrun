@_exported import BlinkrunFoundation
import Crypto
import _CryptoExtras

nonisolated(unsafe) public let kSecClass = "class" as CFString, kSecClassGenericPassword = "genp" as CFString, kSecClassInternetPassword = "inet" as CFString, kSecClassKey = "keys" as CFString
nonisolated(unsafe) public let kSecAttrService = "svce" as CFString, kSecAttrAccount = "acct" as CFString, kSecAttrAccessGroup = "agrp" as CFString, kSecAttrLabel = "labl" as CFString, kSecAttrSynchronizable = "sync" as CFString
nonisolated(unsafe) public let kSecValueData = "v_Data" as CFString, kSecReturnData = "r_Data" as CFString, kSecReturnAttributes = "r_Attributes" as CFString
nonisolated(unsafe) public let kSecMatchLimit = "m_Limit" as CFString, kSecMatchLimitOne = "m_LimitOne" as CFString, kSecMatchLimitAll = "m_LimitAll" as CFString
nonisolated(unsafe) public let kSecUseDataProtectionKeychain = "nleg" as CFString, kSecAttrAccessible = "pdmn" as CFString
nonisolated(unsafe) public let kSecAttrAccessibleAfterFirstUnlock = "ck" as CFString, kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly = "cku" as CFString, kSecAttrAccessibleWhenUnlocked = "ak" as CFString, kSecAttrAccessibleWhenUnlockedThisDeviceOnly = "aku" as CFString
nonisolated(unsafe) public let kSecAttrKeyType = "type" as CFString, kSecAttrKeyTypeRSA = "42" as CFString, kSecAttrKeySizeInBits = "bsiz" as CFString
nonisolated(unsafe) public let kSecAttrKeyClass = "kcls" as CFString, kSecAttrKeyClassPublic = "0" as CFString, kSecAttrKeyClassPrivate = "1" as CFString

public let errSecSuccess: OSStatus = 0, errSecParam: OSStatus = -50, errSecItemNotFound: OSStatus = -25300, errSecDuplicateItem: OSStatus = -25299
public let errSecMissingEntitlement: OSStatus = -34018, errSecInteractionNotAllowed: OSStatus = -25308, errSecAuthFailed: OSStatus = -25293, errSecUserCanceled: OSStatus = -128

public func SecCopyErrorMessageString(_ status: OSStatus, _ reserved: UnsafeMutableRawPointer?) -> CFString? {
    switch status {
    case errSecSuccess: "No error." as CFString
    case errSecParam: "One or more parameters passed to a function were not valid." as CFString
    case errSecItemNotFound: "The specified item could not be found in the keychain." as CFString
    case errSecDuplicateItem: "The specified item already exists in the keychain." as CFString
    case errSecMissingEntitlement: "A required entitlement isn't present." as CFString
    case errSecInteractionNotAllowed: "User interaction is not allowed." as CFString
    default: nil
    }
}

// MARK: The keychain, as long as the process

private enum Keychain {
    static let lock = NSLock()
    nonisolated(unsafe) static var items: [[NSString: Any]] = []
    static let asked: Set<NSString> = [kSecReturnData, kSecReturnAttributes, kSecMatchLimit, kSecValueData, kSecUseDataProtectionKeychain, kSecAttrAccessible]

    static func parts(_ query: CFDictionary) -> [NSString: Any] {
        var out: [NSString: Any] = [:]
        for (key, value) in query { out[(key as? NSString) ?? (key as! String) as NSString] = value }
        return out
    }
    static func matches(_ item: [NSString: Any], _ query: [NSString: Any]) -> Bool {
        query.allSatisfy { key, value in asked.contains(key) || (item[key] as? AnyHashable) == (value as? AnyHashable) }
    }
}
@discardableResult public func SecItemAdd(_ attributes: CFDictionary, _ result: UnsafeMutablePointer<CFTypeRef?>?) -> OSStatus {
    let item = Keychain.parts(attributes)
    return Keychain.lock.withLock {
        guard !Keychain.items.contains(where: { Keychain.matches($0, item) }) else { return errSecDuplicateItem }
        Keychain.items.append(item)
        return errSecSuccess
    }
}
@discardableResult public func SecItemUpdate(_ query: CFDictionary, _ changes: CFDictionary) -> OSStatus {
    let query = Keychain.parts(query), changes = Keychain.parts(changes)
    return Keychain.lock.withLock {
        let at = Keychain.items.indices.filter { Keychain.matches(Keychain.items[$0], query) }
        for i in at { Keychain.items[i].merge(changes) { $1 } }
        return at.isEmpty ? errSecItemNotFound : errSecSuccess
    }
}
@discardableResult public func SecItemDelete(_ query: CFDictionary) -> OSStatus {
    let query = Keychain.parts(query)
    return Keychain.lock.withLock {
        let count = Keychain.items.count
        Keychain.items.removeAll { Keychain.matches($0, query) }
        return Keychain.items.count == count ? errSecItemNotFound : errSecSuccess
    }
}
@discardableResult public func SecItemCopyMatching(_ query: CFDictionary, _ result: UnsafeMutablePointer<CFTypeRef?>?) -> OSStatus {
    let query = Keychain.parts(query), all = Keychain.lock.withLock { Keychain.items.filter { Keychain.matches($0, query) } }
    guard !all.isEmpty else { return errSecItemNotFound }
    func given(_ item: [NSString: Any]) -> AnyObject? {
        guard query[kSecReturnAttributes] as? Bool == true else { return query[kSecReturnData] as? Bool == true ? item[kSecValueData].map { $0 as AnyObject } : nil }
        return item.filter { $0.key != kSecValueData || query[kSecReturnData] as? Bool == true } as NSDictionary
    }
    if query[kSecMatchLimit] as? NSString == kSecMatchLimitAll { result?.pointee = all.compactMap(given) as NSArray } else { result?.pointee = given(all[0]) }
    return errSecSuccess
}

public func SecRandomCopyBytes(_ from: OpaquePointer?, _ count: Int, _ to: UnsafeMutableRawPointer) -> Int32 {
    for i in 0..<count { to.storeBytes(of: UInt8.random(in: 0...255), toByteOffset: i, as: UInt8.self) }
    return errSecSuccess
}
public let kSecRandomDefault: OpaquePointer? = nil

// MARK: RSA keys

public final class SecKey: @unchecked Sendable {
    fileprivate enum Own { case secret(_RSA.Encryption.PrivateKey), open(_RSA.Encryption.PublicKey) }
    fileprivate let own: Own
    fileprivate init(_ own: Own) { self.own = own }
}
public struct SecKeyAlgorithm: Hashable, Sendable {
    public let rawValue: String
    public static let rsaEncryptionOAEPSHA256 = Self(rawValue: "algid:encrypt:RSA:OAEP:SHA256"), rsaEncryptionOAEPSHA1 = Self(rawValue: "algid:encrypt:RSA:OAEP:SHA1")
    fileprivate var padding: _RSA.Encryption.Padding { self == .rsaEncryptionOAEPSHA256 ? .PKCS1_OAEP_SHA256 : .PKCS1_OAEP }
}
public typealias SecError = UnsafeMutablePointer<Unmanaged<CFError>?>

private func answered<T>(_ error: SecError?, _ body: () throws -> T) -> T? {
    do { return try body() } catch let why {
        error?.pointee = .passRetained(NSError(domain: NSOSStatusErrorDomain, code: Int(errSecParam), userInfo: [NSLocalizedDescriptionKey: "\(why)"]))
        return nil
    }
}
public func SecKeyCreateRandomKey(_ parameters: CFDictionary, _ error: SecError?) -> SecKey? {
    let parts = Keychain.parts(parameters), bits = (parts[kSecAttrKeySizeInBits] as? NSNumber)?.intValue ?? 2048
    guard parts[kSecAttrKeyType] as? NSString == kSecAttrKeyTypeRSA else { unready("SecKeyCreateRandomKey of a kind other than RSA") }
    return answered(error) { SecKey(.secret(try .init(keySize: .init(bitCount: bits)))) }
}
public func SecKeyCreateWithData(_ data: CFData, _ attributes: CFDictionary, _ error: SecError?) -> SecKey? {
    let parts = Keychain.parts(attributes), data = data as Data
    guard parts[kSecAttrKeyType] as? NSString == kSecAttrKeyTypeRSA else { unready("SecKeyCreateWithData of a kind other than RSA") }
    return answered(error) { SecKey(parts[kSecAttrKeyClass] as? NSString == kSecAttrKeyClassPrivate ? .secret(try .init(derRepresentation: data)) : .open(try .init(derRepresentation: data))) }
}
public func SecKeyCopyPublicKey(_ key: SecKey) -> SecKey? {
    switch key.own { case .secret(let k): SecKey(.open(k.publicKey)); case .open: key }
}
/// PKCS #1, as Security gives it.
public func SecKeyCopyExternalRepresentation(_ key: SecKey, _ error: SecError?) -> CFData? {
    switch key.own { case .secret(let k): k.derRepresentation as CFData; case .open(let k): k.pkcs1DERRepresentation as CFData }
}
public func SecKeyCreateEncryptedData(_ key: SecKey, _ algorithm: SecKeyAlgorithm, _ plain: CFData, _ error: SecError?) -> CFData? {
    guard case .open(let k) = key.own else { return nil }
    return answered(error) { try k.encrypt(plain as Data, padding: algorithm.padding) as CFData }
}
public func SecKeyCreateDecryptedData(_ key: SecKey, _ algorithm: SecKeyAlgorithm, _ sealed: CFData, _ error: SecError?) -> CFData? {
    guard case .secret(let k) = key.own else { return nil }
    return answered(error) { try k.decrypt(sealed as Data, padding: algorithm.padding) as CFData }
}
