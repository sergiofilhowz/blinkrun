import Foundation

// What an app sets up of tunnels: who is at the other end, when they open, and where they are kept. A simulator keeps none: what is valid isn't saved, as measured (ios-net-extension-3 and -4).

public let NEVPNErrorDomain = "NEVPNErrorDomain", NEVPNConnectionErrorDomain = "NEVPNConnectionErrorDomain", NEVPNConnectionStartOptionUsername = "AuthName", NEVPNConnectionStartOptionPassword = "AuthPassword"
extension Notification.Name { public static let NEVPNStatusDidChange = Self("com.apple.networkextension.statuschanged"), NEVPNConfigurationChange = Self("com.apple.networkextension.app-configuration-changed") }
public struct NEVPNError: _BridgedStoredNSError, @unchecked Sendable {
    public let _nsError: NSError
    public init(_nsError e: NSError) { _nsError = e }
    public static var errorDomain: String { NEVPNErrorDomain }
    @_foreign("NEVPNError") public enum Code: Int, Sendable, _ErrorCodeProtocol { public typealias _ErrorType = NEVPNError; case configurationInvalid = 1, configurationDisabled, connectionFailed, configurationStale, configurationReadWriteFailed, configurationUnknown }
    public static var configurationInvalid: Code { .configurationInvalid }
    public static var configurationDisabled: Code { .configurationDisabled }
    public static var connectionFailed: Code { .connectionFailed }
    public static var configurationStale: Code { .configurationStale }
    public static var configurationReadWriteFailed: Code { .configurationReadWriteFailed }
    public static var configurationUnknown: Code { .configurationUnknown }
}
@_foreign public enum NEVPNConnectionError: Int, Sendable { case overslept = 1, noNetworkAvailable, unrecoverableNetworkChange, configurationFailed, serverAddressResolutionFailed, serverNotResponding, serverDead, authenticationFailed, clientCertificateInvalid, clientCertificateNotYetValid, clientCertificateExpired, pluginFailed, configurationNotFound, pluginDisabled, negotiationFailed, serverDisconnected, serverCertificateInvalid, serverCertificateNotYetValid, serverCertificateExpired }
@_foreign public enum NEVPNStatus: Int, Sendable { case invalid, disconnected, connecting, connected, reasserting, disconnecting }
@_foreign public enum NEVPNIKEAuthenticationMethod: Int, Sendable { case none, certificate, sharedSecret }
@_foreign public enum NEVPNIKEv2EncryptionAlgorithm: Int, Sendable { case algorithmAES128 = 3, algorithmAES256, algorithmAES128GCM, algorithmAES256GCM, algorithmChaCha20Poly1305 }
@_foreign public enum NEVPNIKEv2IntegrityAlgorithm: Int, Sendable { case SHA256 = 3, SHA384, SHA512 }
@_foreign public enum NEVPNIKEv2DiffieHellmanGroup: Int, Sendable { case groupInvalid, group14 = 14, group15, group16, group17, group18, group19, group20, group21, group31 = 31, group32 }
@_foreign public enum NEVPNIKEv2PostQuantumKeyExchangeMethod: Int, Sendable { case methodNone, method36 = 36, method37 }
@_foreign public enum NEVPNIKEv2CertificateType: Int, Sendable { case RSA = 1, ECDSA256, ECDSA384, ECDSA521, ed25519, RSAPSS }
@_foreign public enum NEVPNIKEv2TLSVersion: Int, Sendable { case versionDefault, version1_0, version1_1, version1_2; @available(iOS 27.0, *) case version1_3 }
@_foreign public enum NEVPNIKEv2DeadPeerDetectionRate: Int, Sendable { case none, low, medium, high }
@_foreign public enum NEOnDemandRuleAction: Int, Sendable { case connect = 1, disconnect, evaluateConnection, ignore }
@_foreign public enum NEOnDemandRuleInterfaceType: Int, Sendable { case any, wiFi = 2, cellular }
@_foreign public enum NEEvaluateConnectionRuleAction: Int, Sendable { case connectIfNeeded = 1, neverConnect }

// MARK: Proxies

open class NEProxyServer: _Parts, @unchecked Sendable {
    public init(address a: String, port n: Int) { super.init(["address": a, "port": n]) }
    public required init(_parts p: [String: Any]) { super.init(p) }
    public required init?(coder c: NSCoder) { super.init(coder: c) }
    open var address: String { self["address", ""] }
    open var port: Int { self["port", 0] }
    open var authenticationRequired: Bool { get { self["authenticationRequired", false] } set { self["authenticationRequired"] = newValue } }
    open var username: String? { get { self["username"] } set { self["username"] = newValue } }
    open var password: String? { get { self["password"] } set { self["password"] = newValue } }
}
open class NEProxySettings: _Parts, @unchecked Sendable {
    open var autoProxyConfigurationEnabled: Bool { get { self["autoProxyConfigurationEnabled", false] } set { self["autoProxyConfigurationEnabled"] = newValue } }
    open var httpEnabled: Bool { get { self["httpEnabled", false] } set { self["httpEnabled"] = newValue } }
    open var httpsEnabled: Bool { get { self["httpsEnabled", false] } set { self["httpsEnabled"] = newValue } }
    open var excludeSimpleHostnames: Bool { get { self["excludeSimpleHostnames", false] } set { self["excludeSimpleHostnames"] = newValue } }
    open var proxyAutoConfigurationURL: URL? { get { self["proxyAutoConfigurationURL"] } set { self["proxyAutoConfigurationURL"] = newValue } }
    open var proxyAutoConfigurationJavaScript: String? { get { self["proxyAutoConfigurationJavaScript"] } set { self["proxyAutoConfigurationJavaScript"] = newValue } }
    open var httpServer: NEProxyServer? { get { self["httpServer"] } set { self["httpServer"] = newValue } }
    open var httpsServer: NEProxyServer? { get { self["httpsServer"] } set { self["httpsServer"] = newValue } }
    open var exceptionList: [String]? { get { self["exceptionList"] } set { self["exceptionList"] = newValue } }
    open var matchDomains: [String]? { get { self["matchDomains"] } set { self["matchDomains"] = newValue } }
}

// MARK: Who is at the other end

open class NEVPNProtocol: _Parts, @unchecked Sendable {
    public override init() { super.init(["identifier": UUID().uuidString]) }
    override init(_ more: [String: Any]) { super.init(more.merging(["identifier": UUID().uuidString]) { a, _ in a }) }
    public required init(_parts p: [String: Any]) { super.init(p) }
    public required init?(coder c: NSCoder) { super.init(coder: c) }
    open var serverAddress: String? { get { self["serverAddress"] } set { self["serverAddress"] = newValue } }
    open var username: String? { get { self["username"] } set { self["username"] = newValue } }
    open var identityDataPassword: String? { get { self["identityDataPassword"] } set { self["identityDataPassword"] = newValue } }
    open var sliceUUID: String? { get { self["sliceUUID"] } set { self["sliceUUID"] = newValue } }
    open var passwordReference: Data? { get { self["passwordReference"] } set { self["passwordReference"] = newValue } }
    open var identityReference: Data? { get { self["identityReference"] } set { self["identityReference"] = newValue } }
    open var identityData: Data? { get { self["identityData"] } set { self["identityData"] = newValue } }
    open var proxySettings: NEProxySettings? { get { self["proxySettings"] } set { self["proxySettings"] = newValue } }
    open var disconnectOnSleep: Bool { get { self["disconnectOnSleep", false] } set { self["disconnectOnSleep"] = newValue } }
    open var includeAllNetworks: Bool { get { self["includeAllNetworks", false] } set { self["includeAllNetworks"] = newValue } }
    open var enforceRoutes: Bool { get { self["enforceRoutes", false] } set { self["enforceRoutes"] = newValue } }
    open var excludeLocalNetworks: Bool { get { self["excludeLocalNetworks", true] } set { self["excludeLocalNetworks"] = newValue } }
    open var excludeCellularServices: Bool { get { self["excludeCellularServices", true] } set { self["excludeCellularServices"] = newValue } }
    open var excludeAPNs: Bool { get { self["excludeAPNs", true] } set { self["excludeAPNs"] = newValue } }
    open var excludeDeviceCommunication: Bool { get { self["excludeDeviceCommunication", true] } set { self["excludeDeviceCommunication"] = newValue } }
    var kind: String { "vpn" }
    var wakes: Bool { false }
    override var speaks: Bool { true }
    override var lines: [(String, Any?)] {
        [("type", kind), ("identifier", self["identifier", ""]), ("serverAddress", serverAddress), ("username", username), ("passwordReference", passwordReference), ("identityReference", identityReference), ("identityDataImported", identityData != nil),
         ("disconnectOnSleep", disconnectOnSleep), ("disconnectOnIdle", false), ("disconnectOnIdleTimeout", 0), ("disconnectOnWake", wakes), ("disconnectOnWakeTimeout", 0), ("proxySettings", proxySettings),
         ("includeAllNetworks", includeAllNetworks), ("excludeLocalNetworks", excludeLocalNetworks), ("excludeCellularServices", excludeCellularServices), ("excludeAPNs", excludeAPNs), ("excludeDeviceCommunication", excludeDeviceCommunication), ("enforceRoutes", enforceRoutes)]
    }
}
open class NETunnelProviderProtocol: NEVPNProtocol, @unchecked Sendable {
    open var providerConfiguration: [String: Any]? { get { self["providerConfiguration"] } set { self["providerConfiguration"] = newValue } }
    open var providerBundleIdentifier: String? { get { self["providerBundleIdentifier"] } set { self["providerBundleIdentifier"] = newValue } }
    override var kind: String { "plugin" }
    override var lines: [(String, Any?)] { super.lines + [("pluginType", self["pluginType"] as String?), ("authenticationMethod", 0), ("providerConfiguration", providerConfiguration), ("providerBundleIdentifier", providerBundleIdentifier)] }
}
open class NEDNSProxyProviderProtocol: NEVPNProtocol, @unchecked Sendable {
    open var providerConfiguration: [String: Any]? { get { self["providerConfiguration"] } set { self["providerConfiguration"] = newValue } }
    open var providerBundleIdentifier: String? { get { self["providerBundleIdentifier"] } set { self["providerBundleIdentifier"] = newValue } }
    override var kind: String { "dnsProxy" }
    override var lines: [(String, Any?)] { super.lines + [("pluginType", self["pluginType"] as String?), ("providerConfiguration", providerConfiguration), ("providerBundleIdentifier", providerBundleIdentifier)] }
}
open class NEVPNProtocolIPSec: NEVPNProtocol, @unchecked Sendable {
    open var authenticationMethod: NEVPNIKEAuthenticationMethod { get { NEVPNIKEAuthenticationMethod(rawValue: self["authenticationMethod", NEVPNIKEAuthenticationMethod.none.rawValue])! } set { self["authenticationMethod"] = newValue.rawValue } }
    open var useExtendedAuthentication: Bool { get { self["useExtendedAuthentication", !isSecond] } set { self["useExtendedAuthentication"] = newValue } }
    open var sharedSecretReference: Data? { get { self["sharedSecretReference"] } set { self["sharedSecretReference"] = newValue } }
    open var localIdentifier: String? { get { self["localIdentifier"] } set { self["localIdentifier"] = newValue } }
    open var remoteIdentifier: String? { get { self["remoteIdentifier"] } set { self["remoteIdentifier"] = newValue } }
    /// It is IKEv2's.
    var isSecond: Bool { false }
    override var kind: String { "ikev1" }
    override var wakes: Bool { true }
    override var lines: [(String, Any?)] {
        super.lines + [("authenticationMethod", ["none", "certificate", "shared-secret"][authenticationMethod.rawValue]), ("useExtendedAuthentication", useExtendedAuthentication), ("extendedAuthPasswordPrompt", false),
                       ("sharedSecretReference", sharedSecretReference), ("localIdentifier", localIdentifier), ("remoteIdentifier", remoteIdentifier)]
    }
}
open class NEVPNIKEv2SecurityAssociationParameters: _Parts, @unchecked Sendable {
    open var encryptionAlgorithm: NEVPNIKEv2EncryptionAlgorithm { get { NEVPNIKEv2EncryptionAlgorithm(rawValue: self["encryptionAlgorithm", NEVPNIKEv2EncryptionAlgorithm.algorithmAES256.rawValue])! } set { self["encryptionAlgorithm"] = newValue.rawValue } }
    open var integrityAlgorithm: NEVPNIKEv2IntegrityAlgorithm { get { NEVPNIKEv2IntegrityAlgorithm(rawValue: self["integrityAlgorithm", NEVPNIKEv2IntegrityAlgorithm.SHA256.rawValue])! } set { self["integrityAlgorithm"] = newValue.rawValue } }
    open var diffieHellmanGroup: NEVPNIKEv2DiffieHellmanGroup { get { NEVPNIKEv2DiffieHellmanGroup(rawValue: self["diffieHellmanGroup", NEVPNIKEv2DiffieHellmanGroup.group14.rawValue])! } set { self["diffieHellmanGroup"] = newValue.rawValue } }
    open var postQuantumKeyExchangeMethods: [NEVPNIKEv2PostQuantumKeyExchangeMethod] { get { self["postQuantumKeyExchangeMethods", [Int]()].map { .init(rawValue: $0)! } } set { self["postQuantumKeyExchangeMethods"] = newValue.map(\.rawValue) } }
    open var lifetimeMinutes: Int32 { get { Int32(self["lifetimeMinutes", 60]) } set { self["lifetimeMinutes"] = Int(newValue) } }
    override var lines: [(String, Any?)] {
        [("encryptionAlgorithm", ["AES-128", "AES-256", "AES-128GCM", "AES-256GCM", "ChaCha20Poly1305"][encryptionAlgorithm.rawValue - 3]), ("integrityAlgorithm", ["SHA2-256", "SHA2-384", "SHA2-512"][integrityAlgorithm.rawValue - 3]),
         ("diffieHellmanGroup", diffieHellmanGroup.rawValue), ("postQuantumKeyExchangeMethods", postQuantumKeyExchangeMethods.map(\.rawValue)), ("lifetimeMinutes", lifetimeMinutes)]
    }
}
open class NEVPNIKEv2PPKConfiguration: _Parts, @unchecked Sendable {
    public init(identifier i: String, keychainReference k: Data) { super.init(["identifier": i, "keychainReference": k]) }
    public required init(_parts p: [String: Any]) { super.init(p) }
    public required init?(coder c: NSCoder) { super.init(coder: c) }
    open var identifier: String { self["identifier", ""] }
    open var keychainReference: Data { self["keychainReference", Data()] }
    open var isMandatory: Bool { get { self["isMandatory", true] } set { self["isMandatory"] = newValue } }
}
open class NEVPNProtocolIKEv2: NEVPNProtocolIPSec, @unchecked Sendable {
    public override init() { super.init(["ike": NEVPNIKEv2SecurityAssociationParameters(), "child": NEVPNIKEv2SecurityAssociationParameters(["lifetimeMinutes": 30])]) }
    public required init(_parts p: [String: Any]) { super.init(_parts: p) }
    public required init?(coder c: NSCoder) { super.init(coder: c) }
    open var ikeSecurityAssociationParameters: NEVPNIKEv2SecurityAssociationParameters { self["ike", .init()] }
    open var childSecurityAssociationParameters: NEVPNIKEv2SecurityAssociationParameters { self["child", .init()] }
    open var serverCertificateIssuerCommonName: String? { get { self["serverCertificateIssuerCommonName"] } set { self["serverCertificateIssuerCommonName"] = newValue } }
    open var serverCertificateCommonName: String? { get { self["serverCertificateCommonName"] } set { self["serverCertificateCommonName"] = newValue } }
    open var certificateType: NEVPNIKEv2CertificateType { get { NEVPNIKEv2CertificateType(rawValue: self["certificateType", NEVPNIKEv2CertificateType.RSA.rawValue])! } set { self["certificateType"] = newValue.rawValue } }
    open var minimumTLSVersion: NEVPNIKEv2TLSVersion { get { NEVPNIKEv2TLSVersion(rawValue: self["minimumTLSVersion", NEVPNIKEv2TLSVersion.versionDefault.rawValue])! } set { self["minimumTLSVersion"] = newValue.rawValue } }
    open var maximumTLSVersion: NEVPNIKEv2TLSVersion { get { NEVPNIKEv2TLSVersion(rawValue: self["maximumTLSVersion", NEVPNIKEv2TLSVersion.versionDefault.rawValue])! } set { self["maximumTLSVersion"] = newValue.rawValue } }
    open var deadPeerDetectionRate: NEVPNIKEv2DeadPeerDetectionRate { get { NEVPNIKEv2DeadPeerDetectionRate(rawValue: self["deadPeerDetectionRate", NEVPNIKEv2DeadPeerDetectionRate.medium.rawValue])! } set { self["deadPeerDetectionRate"] = newValue.rawValue } }
    open var useConfigurationAttributeInternalIPSubnet: Bool { get { self["useConfigurationAttributeInternalIPSubnet", false] } set { self["useConfigurationAttributeInternalIPSubnet"] = newValue } }
    open var disableMOBIKE: Bool { get { self["disableMOBIKE", false] } set { self["disableMOBIKE"] = newValue } }
    open var disableRedirect: Bool { get { self["disableRedirect", false] } set { self["disableRedirect"] = newValue } }
    open var enablePFS: Bool { get { self["enablePFS", false] } set { self["enablePFS"] = newValue } }
    open var enableRevocationCheck: Bool { get { self["enableRevocationCheck", false] } set { self["enableRevocationCheck"] = newValue } }
    open var strictRevocationCheck: Bool { get { self["strictRevocationCheck", false] } set { self["strictRevocationCheck"] = newValue } }
    open var enableFallback: Bool { get { self["enableFallback", false] } set { self["enableFallback"] = newValue } }
    open var allowPostQuantumKeyExchangeFallback: Bool { get { self["allowPostQuantumKeyExchangeFallback", false] } set { self["allowPostQuantumKeyExchangeFallback"] = newValue } }
    open var mtu: Int { get { self["mtu", 0] } set { self["mtu"] = newValue } }
    open var ppkConfiguration: NEVPNIKEv2PPKConfiguration? { get { self["ppkConfiguration"] } set { self["ppkConfiguration"] = newValue } }
    override var isSecond: Bool { true }
    override var kind: String { "ikev2" }
    override var wakes: Bool { false }
    override var lines: [(String, Any?)] {
        super.lines + [("deadPeerDetectionRate", ["none", "low", "medium", "high"][deadPeerDetectionRate.rawValue]), ("IKESAParameters", ikeSecurityAssociationParameters), ("childSAParameters", childSecurityAssociationParameters), ("strictAlgorithmSelection", false), ("wakeForRekey", false),
                       ("serverCertificateIssuerCommonName", serverCertificateIssuerCommonName), ("serverCertificateCommonName", serverCertificateCommonName), ("certificateType", ["RSA", "ECDSA256", "ECDSA384", "ECDSA521", "Ed25519", "RSA-PSS"][certificateType.rawValue - 1]),
                       ("useConfigurationAttributeInternalIPSubnet", useConfigurationAttributeInternalIPSubnet), ("disableMOBIKE", disableMOBIKE), ("disableRedirect", disableRedirect), ("enabledPFS", enablePFS), ("opportunisticPFS", false), ("allowPostQuantumKeyExchangeFallback", allowPostQuantumKeyExchangeFallback),
                       ("natKeepAliveOffloadEnable", 0), ("DisableMOBIKERetryOnWake", 0), ("natKeepAliveOffloadInterval", 0), ("enableRevocationCheck", enableRevocationCheck), ("strictRevocationCheck", strictRevocationCheck), ("enableFallback", enableFallback), ("tunnelKind", 1), ("disableInitialContact", false), ("MTU", mtu)]
    }
}

// MARK: When they open

open class NEOnDemandRule: _Parts, @unchecked Sendable {
    init(_ a: NEOnDemandRuleAction) { super.init(["action": a.rawValue]) }
    public required init(_parts p: [String: Any]) { super.init(p) }
    public required init?(coder c: NSCoder) { super.init(coder: c) }
    open var action: NEOnDemandRuleAction { .init(rawValue: self["action", 1])! }
    open var dnsSearchDomainMatch: [String]? { get { self["dnsSearchDomainMatch"] } set { self["dnsSearchDomainMatch"] = newValue } }
    open var dnsServerAddressMatch: [String]? { get { self["dnsServerAddressMatch"] } set { self["dnsServerAddressMatch"] = newValue } }
    open var ssidMatch: [String]? { get { self["ssidMatch"] } set { self["ssidMatch"] = newValue } }
    open var interfaceTypeMatch: NEOnDemandRuleInterfaceType { get { NEOnDemandRuleInterfaceType(rawValue: self["interfaceTypeMatch", NEOnDemandRuleInterfaceType.any.rawValue])! } set { self["interfaceTypeMatch"] = newValue.rawValue } }
    open var probeURL: URL? { get { self["probeURL"] } set { self["probeURL"] = newValue } }
    override var speaks: Bool { true }
    override var lines: [(String, Any?)] {
        [("action", ["connect", "disconnect", "evaluate-connection", "ignore"][action.rawValue - 1]), ("DNSSearchDomainMatch", dnsSearchDomainMatch), ("DNSServerAddressMatch", dnsServerAddressMatch),
         ("interfaceTypeMatch", ["any", "", "WiFi", "Cellular"][interfaceTypeMatch.rawValue]), ("SSIDMatch", ssidMatch), ("probeURL", probeURL)]
    }
}
open class NEOnDemandRuleConnect: NEOnDemandRule, @unchecked Sendable {
    public init() { super.init(.connect) }
    public required init(_parts p: [String: Any]) { super.init(_parts: p) }
    public required init?(coder c: NSCoder) { super.init(coder: c) }
}
open class NEOnDemandRuleDisconnect: NEOnDemandRule, @unchecked Sendable {
    public init() { super.init(.disconnect) }
    public required init(_parts p: [String: Any]) { super.init(_parts: p) }
    public required init?(coder c: NSCoder) { super.init(coder: c) }
}
open class NEOnDemandRuleIgnore: NEOnDemandRule, @unchecked Sendable {
    public init() { super.init(.ignore) }
    public required init(_parts p: [String: Any]) { super.init(_parts: p) }
    public required init?(coder c: NSCoder) { super.init(coder: c) }
}
open class NEOnDemandRuleEvaluateConnection: NEOnDemandRule, @unchecked Sendable {
    public init() { super.init(.evaluateConnection) }
    public required init(_parts p: [String: Any]) { super.init(_parts: p) }
    public required init?(coder c: NSCoder) { super.init(coder: c) }
    open var connectionRules: [NEEvaluateConnectionRule]? { get { self["connectionRules"] } set { self["connectionRules"] = newValue } }
    override var lines: [(String, Any?)] { super.lines + [("connectionRules", connectionRules)] }
}
open class NEEvaluateConnectionRule: _Parts, @unchecked Sendable {
    public init(matchDomains d: [String], andAction a: NEEvaluateConnectionRuleAction) { super.init(["matchDomains": d, "action": a.rawValue]) }
    public required init(_parts p: [String: Any]) { super.init(p) }
    public required init?(coder c: NSCoder) { super.init(coder: c) }
    open var matchDomains: [String] { self["matchDomains", []] }
    open var action: NEEvaluateConnectionRuleAction { .init(rawValue: self["action", 1])! }
    open var useDNSServers: [String]? { get { self["useDNSServers"] } set { self["useDNSServers"] = newValue } }
    open var probeURL: URL? { get { self["probeURL"] } set { self["probeURL"] = newValue } }
    override var lines: [(String, Any?)] { [("action", ["connect-if-needed", "never-connect"][action.rawValue - 1]), ("matchDomains", matchDomains), ("useDNSServers", useDNSServers), ("probeURL", probeURL)] }
}
