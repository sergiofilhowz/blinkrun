import Foundation
import Security

// Networks without a wire: a simulator is in none, and joins none.

public let NEHotspotConfigurationErrorDomain = "NEHotspotConfigurationErrorDomain", kNEHotspotHelperOptionDisplayName = "kNEHotspotHelperOptionDisplayName"
@_foreign public enum NEHotspotConfigurationError: Int, Sendable { case invalid, invalidSSID, invalidWPAPassphrase, invalidWEPPassphrase, invalidEAPSettings, invalidHS20Settings, invalidHS20DomainName, userDenied, `internal`, pending, systemConfiguration, unknown, joinOnceNotSupported, alreadyAssociated, applicationIsNotInForeground, invalidSSIDPrefix, userUnauthorized, systemDenied }
@_foreign public enum NEHotspotNetworkSecurityType: Int, Sendable { case open, WEP, personal, enterprise, unknown }
@_foreign public enum NEHotspotHelperCommandType: Int, Sendable { case none, filterScanList, evaluate, authenticate, presentUI, maintain, logoff }
@_foreign public enum NEHotspotHelperResult: Int, Sendable { case success, failure, uiRequired, commandNotRecognized, authenticationRequired, unsupportedNetwork, temporaryFailure }
@_foreign public enum NEHotspotHelperConfidence: Int, Sendable { case none, low, high }

open class NEHotspotNetwork: NSObject, @unchecked Sendable {
    public let ssid = "", bssid = "", signalStrength = 0.0, isSecure = false, didAutoJoin = false, didJustJoin = false, isChosenHelper = false, securityType = NEHotspotNetworkSecurityType.unknown
    override init() {}
    open func setConfidence(_ c: NEHotspotHelperConfidence) {}
    open func setPassword(_ p: String) {}
    open class func fetchCurrent(completionHandler f: @escaping @Sendable (NEHotspotNetwork?) -> Void) { DispatchQueue.main.async { f(nil) } }
    open class func fetchCurrent() async -> NEHotspotNetwork? { nil }
}
open class NEHotspotEAPSettings: _Parts, @unchecked Sendable {
    public enum EAPType: Int, Sendable { case EAPTLS = 13, EAPTTLS = 21, EAPPEAP = 25, EAPFAST = 43 }
    public enum TLSVersion: Int, Sendable { case _1_0, _1_1, _1_2 }
    public enum TTLSInnerAuthenticationType: Int, Sendable { case eapttlsInnerAuthenticationPAP, eapttlsInnerAuthenticationCHAP, eapttlsInnerAuthenticationMSCHAP, eapttlsInnerAuthenticationMSCHAPv2, eapttlsInnerAuthenticationEAP }
    open var supportedEAPTypes: [NSNumber] { get { self["supportedEAPTypes", []] } set { self["supportedEAPTypes"] = newValue } }
    open var trustedServerNames: [String] { get { self["trustedServerNames", []] } set { self["trustedServerNames"] = newValue } }
    open var username: String { get { self["username", ""] } set { self["username"] = newValue } }
    open var password: String { get { self["password", ""] } set { self["password"] = newValue } }
    open var outerIdentity: String { get { self["outerIdentity", ""] } set { self["outerIdentity"] = newValue } }
    open var isTLSClientCertificateRequired: Bool { get { self["isTLSClientCertificateRequired", false] } set { self["isTLSClientCertificateRequired"] = newValue } }
    open var preferredTLSVersion: TLSVersion { get { TLSVersion(rawValue: self["preferredTLSVersion", TLSVersion._1_0.rawValue])! } set { self["preferredTLSVersion"] = newValue.rawValue } }
    open var ttlsInnerAuthenticationType: TTLSInnerAuthenticationType { get { TTLSInnerAuthenticationType(rawValue: self["ttlsInnerAuthenticationType", TTLSInnerAuthenticationType.eapttlsInnerAuthenticationPAP.rawValue])! } set { self["ttlsInnerAuthenticationType"] = newValue.rawValue } }
    /// Both take only what lies in the keychain for a group that the system's own process reads.
    open func setIdentity(_ i: SecIdentity) -> Bool { false }
    open func setTrustedServerCertificates(_ c: [Any]) -> Bool { false }
}
open class NEHotspotHS20Settings: _Parts, @unchecked Sendable {
    public init(domainName d: String, roamingEnabled r: Bool) { super.init(["domainName": d, "isRoamingEnabled": r]) }
    public required init(_parts p: [String: Any]) { super.init(p) }
    public required init?(coder c: NSCoder) { super.init(coder: c) }
    open var domainName: String { self["domainName", ""] }
    open var isRoamingEnabled: Bool { get { self["isRoamingEnabled", false] } set { self["isRoamingEnabled"] = newValue } }
    open var roamingConsortiumOIs: [String] { get { self["roamingConsortiumOIs", []] } set { self["roamingConsortiumOIs"] = newValue } }
    open var naiRealmNames: [String] { get { self["naiRealmNames", []] } set { self["naiRealmNames"] = newValue } }
    open var mccAndMNCs: [String] { get { self["mccAndMNCs", []] } set { self["mccAndMNCs"] = newValue } }
}
open class NEHotspotConfiguration: _Parts, @unchecked Sendable {
    public init(ssid s: String) { super.init(["ssid": s]) }
    public init(ssid s: String, passphrase p: String, isWEP w: Bool) { super.init(["ssid": s, "passphrase": p, "isWEP": w]) }
    public init(ssid s: String, eapSettings e: NEHotspotEAPSettings) { super.init(["ssid": s, "eap": e.copy()]) }
    public init(hs20Settings h: NEHotspotHS20Settings, eapSettings e: NEHotspotEAPSettings) { super.init(["hs20": h.copy(), "eap": e.copy()]) }
    public init(ssidPrefix s: String) { super.init(["ssidPrefix": s]) }
    public init(ssidPrefix s: String, passphrase p: String, isWEP w: Bool) { super.init(["ssidPrefix": s, "passphrase": p, "isWEP": w]) }
    public required init(_parts p: [String: Any]) { super.init(p) }
    public required init?(coder c: NSCoder) { super.init(coder: c) }
    open var ssid: String { self["ssid", ""] }
    open var ssidPrefix: String { self["ssidPrefix", ""] }
    open var joinOnce: Bool { get { self["joinOnce", false] } set { self["joinOnce"] = newValue } }
    open var hidden: Bool { get { self["hidden", false] } set { self["hidden"] = newValue } }
    /// (Nothing is there before it is set, and what says so says nothing.)
    open var lifeTimeInDays: NSNumber { get { let d: NSNumber? = self["lifeTimeInDays"]; return d ?? Nothing(value: 0) } set { self["lifeTimeInDays"] = newValue } }
    private final class Nothing: NSNumber, @unchecked Sendable { override var description: String { "" } }
    open override var description: String {
        let days = (self["lifeTimeInDays"] as NSNumber?).map { "\($0)" } ?? "(null)", pass: String? = self["passphrase"], isWEP = self["isWEP", false]
        let name = (self["hs20"] as NEHotspotHS20Settings?).map { "Domain Name = \($0.domainName)" } ?? (ssidPrefix.isEmpty ? "SSID = \(ssid)" : "SSID Prefix = \(ssidPrefix)")
        let kind = pass != nil ? isWEP ? "WEP" : "WPA/WPA2 Personal" : self["eap"] as NEHotspotEAPSettings? != nil ? "WPA/WPA2 Enterprise" : "Open"
        return "\n    \(name)\tLife Time : \(days) Days\n\n    Security Type = \(kind)" + (pass.map { "\n    \(isWEP ? "WEP" : "WPA/WPA2 Personal") Passphrase = <\($0.count)-char-str>" } ?? "")
    }
    /// Why it can't be: its number and the words
    var problem: (NEHotspotConfigurationError, String)? {
        if let h = self["hs20"] as NEHotspotHS20Settings? { if h.domainName.isEmpty { return (.invalidHS20DomainName, "invalid HS2.0 domain name.") } } else if parts["ssidPrefix"] != nil { if !(3...32).contains(ssidPrefix.utf8.count) { return (.invalidSSIDPrefix, "invalid SSID Prefix.") } } else if !(1...32).contains(ssid.utf8.count) { return (.invalidSSID, "invalid SSID.") }
        if let p = self["passphrase"] as String? {
            let isHex = p.utf8.allSatisfy { UInt8(ascii: "0")...UInt8(ascii: "9") ~= $0 || UInt8(ascii: "a")...UInt8(ascii: "f") ~= $0 | 32 }
            if self["isWEP", false] { if ![5, 13].contains(p.utf8.count), !isHex || ![10, 26].contains(p.utf8.count) { return (.invalidWEPPassphrase, "invalid WEP Passphrase.") } }
            else if !(8...63).contains(p.utf8.count), !isHex || p.utf8.count != 64 { return (.invalidWPAPassphrase, "invalid WPA/WPA2 Passphrase.") }
        }
        if let e = self["eap"] as NEHotspotEAPSettings?, e.supportedEAPTypes.isEmpty { return (.invalidEAPSettings, "invalid EAP settings.") }
        return nil
    }
}
open class NEHotspotConfigurationManager: NSObject, @unchecked Sendable {
    public static let shared = NEHotspotConfigurationManager()
    private override init() {}
    private func refuses(_ c: NEHotspotConfiguration) -> NSError { let (n, w) = c.problem ?? (.internal, "internal error."); return said(NEHotspotConfigurationErrorDomain, n.rawValue, w) }
    open func apply(_ c: NEHotspotConfiguration, completionHandler f: (@Sendable ((any Error)?) -> Void)? = nil) { later(f, refuses(c)) }
    open func apply(_ c: NEHotspotConfiguration) async throws { throw refuses(c) }
    open func removeConfiguration(forSSID s: String) {}
    open func removeConfiguration(forHS20DomainName d: String) {}
    open func getConfiguredSSIDs(completionHandler f: @escaping @Sendable ([String]) -> Void) { DispatchQueue.main.async { f([]) } }
    open func configuredSSIDs() async -> [String] { [] }
}
public typealias NEHotspotHelperHandler = (NEHotspotHelperCommand) -> Void
open class NEHotspotHelper: NSObject, @unchecked Sendable {
    /// Only for who has Apple's permission
    open class func register(options: [String: NSObject]? = nil, queue: DispatchQueue, handler: @escaping NEHotspotHelperHandler) -> Bool { false }
    open class func logoff(_ n: NEHotspotNetwork) -> Bool { false }
    open class func supportedNetworkInterfaces() -> [Any]? { nil }
}
open class NEHotspotHelperCommand: NSObject, @unchecked Sendable {
    public let commandType = NEHotspotHelperCommandType.none, network: NEHotspotNetwork? = nil, networkList: [NEHotspotNetwork]? = nil
    override init() {}
    open func createResponse(_ r: NEHotspotHelperResult) -> NEHotspotHelperResponse { NEHotspotHelperResponse() }
}
open class NEHotspotHelperResponse: NSObject, @unchecked Sendable {
    override init() {}
    open func setNetwork(_ n: NEHotspotNetwork) {}
    open func setNetworkList(_ n: [NEHotspotNetwork]) {}
    open func deliver() {}
}
