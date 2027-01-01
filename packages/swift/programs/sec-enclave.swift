// Who may use a key, and the keys of the enclave: which there are, and which stay. What is beside it was written by an iPhone simulator.
import Foundation
import Security
for c in [kSecClassKey] { _ = SecItemDelete([kSecClass: c, kSecAttrSynchronizable: kSecAttrSynchronizableAny] as CFDictionary) }
for f in [.privateKeyUsage, [.privateKeyUsage, .userPresence], [.privateKeyUsage, .biometryAny], [.privateKeyUsage, .devicePasscode], [.privateKeyUsage, .applicationPassword], .applicationPassword, [.applicationPassword, .userPresence], [.applicationPassword, .biometryCurrentSet], [.applicationPassword, .userPresence, .privateKeyUsage], [.applicationPassword, .devicePasscode, .privateKeyUsage]] as [SecAccessControlCreateFlags] {
    for w in [kSecAttrAccessibleWhenUnlocked, kSecAttrAccessibleWhenUnlockedThisDeviceOnly, kSecAttrAccessibleAfterFirstUnlock] { print(f.rawValue, SecAccessControlCreateWithFlags(nil, w, f, nil) as Any) }
}
func n() -> Int { var r: CFTypeRef?; let s = SecItemCopyMatching([kSecClass: kSecClassKey, kSecReturnAttributes: true, kSecMatchLimit: kSecMatchLimitAll] as CFDictionary, &r); return s == 0 ? (r as! [Any]).count : Int(s) }
for bits in [0, 192, 224, 256, 384, 521] { for p in [nil, false, true] as [Bool?] {
    var q: [CFString: Any] = [kSecAttrKeyType: kSecAttrKeyTypeECSECPrimeRandom, kSecAttrKeySizeInBits: bits, kSecAttrTokenID: kSecAttrTokenIDSecureEnclave]
    if let p { q[kSecPrivateKeyAttrs] = [kSecAttrIsPermanent: p] as [CFString: Any] }
    var e: Unmanaged<CFError>?; let k = SecKeyCreateRandomKey(q as CFDictionary, &e)
    print(bits, p as Any, k.map { SecKeyGetBlockSize($0) } as Any, e.map { ($0.takeRetainedValue() as Error as NSError).code } as Any, n())
} }
var q: [CFString: Any] = [kSecAttrKeyType: kSecAttrKeyTypeECSECPrimeRandom, kSecAttrKeySizeInBits: 256]
_ = SecKeyCreateRandomKey(q as CFDictionary, nil); print(n())
q[kSecAttrIsPermanent] = true; _ = SecKeyCreateRandomKey(q as CFDictionary, nil); print(n())
q[kSecPublicKeyAttrs] = [kSecAttrIsPermanent: false] as [CFString: Any]; _ = SecKeyCreateRandomKey(q as CFDictionary, nil); print(n())
