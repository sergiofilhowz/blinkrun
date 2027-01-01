// The keychain, and the keys that may be in it. What needs none (certificates, trust, what is done with a key) is in Foundation, where
// an app finds it that imports only that.
@_exported import Foundation

nonisolated(unsafe) public let kSecClass = "class" as CFString, kSecClassGenericPassword = "genp" as CFString, kSecClassInternetPassword = "inet" as CFString, kSecClassKey = "keys" as CFString
nonisolated(unsafe) public let kSecAttrService = "svce" as CFString, kSecAttrAccount = "acct" as CFString, kSecAttrAccessGroup = "agrp" as CFString, kSecAttrLabel = "labl" as CFString, kSecAttrSynchronizable = "sync" as CFString
nonisolated(unsafe) public let kSecValueData = "v_Data" as CFString, kSecReturnData = "r_Data" as CFString, kSecReturnAttributes = "r_Attributes" as CFString
nonisolated(unsafe) public let kSecMatchLimit = "m_Limit" as CFString, kSecMatchLimitOne = "m_LimitOne" as CFString, kSecMatchLimitAll = "m_LimitAll" as CFString
nonisolated(unsafe) public let kSecUseDataProtectionKeychain = "nleg" as CFString, kSecAttrAccessible = "pdmn" as CFString
nonisolated(unsafe) public let kSecAttrAccessibleAfterFirstUnlock = "ck" as CFString, kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly = "cku" as CFString, kSecAttrAccessibleWhenUnlocked = "ak" as CFString, kSecAttrAccessibleWhenUnlockedThisDeviceOnly = "aku" as CFString

public let errSecItemNotFound: OSStatus = -25300, errSecDuplicateItem: OSStatus = -25299
public let errSecMissingEntitlement: OSStatus = -34018, errSecInteractionNotAllowed: OSStatus = -25308, errSecAuthFailed: OSStatus = -25293, errSecUserCanceled: OSStatus = -128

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

// MARK: New keys

public func SecKeyCreateRandomKey(_ parameters: CFDictionary, _ error: SecKeyError?) -> SecKey? {
    let parts = Keychain.parts(parameters), kind = parts[kSecAttrKeyType].map { "\($0)" }
    let bits = (parts[kSecAttrKeySizeInBits] as? NSNumber)?.intValue ?? 0
    // An iPhone says nothing of why it makes none of another kind.
    guard let kind, kind == "42" || kind == "73" else { return nil }
    guard let key = kind == "42" ? SecKey(_rsa: bits) : SecKey(_curve: bits) else {
        if kind == "73" ? bits == 192 || bits == 224 : bits >= 512 { unready("SecKeyCreateRandomKey with \(bits) bits") }
        error?.pointee = .passRetained(NSError(domain: NSOSStatusErrorDomain, code: Int(errSecParam), userInfo: ["NSDescription": "failed to generate key" as CFString, "numberOfErrorsDeep": 0]))
        return nil
    }
    return key
}
