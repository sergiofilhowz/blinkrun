// Who may use something that a phone keeps, and what it asks for before.

public struct SecAccessControlCreateFlags: OptionSet, Sendable {
    public let rawValue: CFOptionFlags
    public init(rawValue: CFOptionFlags) { self.rawValue = rawValue }
    public static let userPresence = Self(rawValue: 1), biometryAny = Self(rawValue: 2), touchIDAny = Self(rawValue: 2), biometryCurrentSet = Self(rawValue: 8), touchIDCurrentSet = Self(rawValue: 8), devicePasscode = Self(rawValue: 16), companion = Self(rawValue: 32), watch = Self(rawValue: 32)
    public static let or = Self(rawValue: 1 << 14), and = Self(rawValue: 1 << 15), privateKeyUsage = Self(rawValue: 1 << 30), applicationPassword = Self(rawValue: 1 << 31)
}
public final class SecAccessControl: NSObject, @unchecked Sendable {
    /// When the phone lets go of it, by the keychain's short names
    public let _when: String
    private let words: [String]
    /// Whether somebody has to answer for a use: that of a key, or else of a thing of the keychain, which one for keys doesn't let at all.
    public func _asks(key: Bool) -> Bool { !words.contains("dacl(true)") && !(key && words.contains("osgn(true)")) }
    public init(_when w: String) { (_when, words) = (w, ["dacl(true)"]) }
    fileprivate init(_ w: String, _ f: SecAccessControlCreateFlags) throws {
        func no(_ s: String) -> any Error { NSError(domain: NSOSStatusErrorDomain, code: Int(errSecParam), userInfo: ["NSDescription": s as CFString, "numberOfErrorsDeep": 0]) }
        if !["ak", "aku", "ck", "cku", "akpu", "dk", "dku"].contains(w) { throw no("SecAccessControl: invalid protection: \(w)") }
        _when = w
        var asks: [String] = []
        if f.contains(.userPresence) {
            if !f.isDisjoint(with: [.or, .and, .biometryAny, .biometryCurrentSet, .devicePasscode, .companion]) { throw no("kSecAccessControlUserPresence can be combined only with kSecAccessControlApplicationPassword and kSecAccessControlPrivateKeyUsage") }
            asks.append("cpo(DeviceOwnerAuthentication)")
        }
        if f.contains(.devicePasscode) { asks.append("cup(true)") }
        if f.isSuperset(of: [.biometryAny, .biometryCurrentSet]) { throw no("only one bio constraint can be set") }
        if f.contains(.biometryAny) { asks.append("cbio(pbioc())") }
        if f.contains(.biometryCurrentSet) { asks.append("cbio(pbioc()pbioh())") }
        if f.contains(.companion) { asks.append("cwtch(true)") }
        let all = asks.isEmpty ? "true" : asks.count == 1 ? asks[0] : "pkofn(\(f.contains(.or) ? 1 : asks.count))" + asks.joined(), secret = f.contains(.applicationPassword)
        // In the order in which a phone says them, which isn't the same with a secret
        if f.contains(.privateKeyUsage) { words = secret ? ["prp(true)", "osgn(\(all))", "ock(\(all))", "okd(\(all))", "oa(true)", "odel(true)"] : ["ock(\(all))", "osgn(\(all))", "odel(true)", "okd(\(all))", "oa(true)"] }
        else if asks.isEmpty { words = secret ? ["prp(true)", "dacl(true)"] : ["dacl(true)"] }
        else { words = secret ? ["prp(true)", "odel(true)", "oe(true)", "od(\(all))"] : ["od(\(all))", "odel(true)", "oe(true)"] }
    }
    public override var description: String { "<SecAccessControlRef: \(_when)\(words == ["dacl(true)"] && !said ? "" : ";" + words.joined(separator: ";"))>" }
    /// One that somebody made; those of things that say no more than when show only that.
    private var said = false
    fileprivate func made() -> SecAccessControl { said = true; return self }
    public override func isEqual(_ o: Any?) -> Bool { (o as? SecAccessControl).map { $0._when == _when && $0.words == words } ?? false }
    public override var hash: Int { _when.hashValue }
}
public func SecAccessControlGetTypeID() -> CFTypeID { 76 }
public func SecAccessControlCreateWithFlags(_ allocator: CFAllocator?, _ protection: CFTypeRef, _ flags: SecAccessControlCreateFlags, _ error: SecKeyError?) -> SecAccessControl? {
    do { return try SecAccessControl("\(protection)", flags).made() } catch let e { error?.pointee = .passRetained(e as NSError); return nil }
}
/// An iPhone simulator has nobody who could say who holds the phone: what would ask for that fails.
public func _nobodyToAsk() -> NSError { NSError(domain: "com.apple.LocalAuthentication", code: -1020, userInfo: [NSDebugDescriptionErrorKey: "This call is not supported on iOS Simulator.", NSLocalizedDescriptionKey: "Authentication failure."]) }
/// What an app has asked its user with, which LocalAuthentication has: what stands below it takes one all the same.
public protocol _AuthenticationContext: AnyObject {}
