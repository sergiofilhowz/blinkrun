@_exported import Foundation
@_exported import Network

// Tunnels, filters and networks without a wire that an app sets up. A simulator has none of it: an app is told that it may not, and the parts that only an extension uses can be made.

public let NEVPNErrorDomain = "NEVPNErrorDomain", NETunnelProviderErrorDomain = "NETunnelProviderErrorDomain", NEFilterErrorDomain = "NEFilterErrorDomain", NEHotspotConfigurationErrorDomain = "NEHotspotConfigurationErrorDomain", NEAppProxyErrorDomain = "NEAppProxyErrorDomain", NEDNSProxyErrorDomain = "NEDNSProxyErrorDomain", NEDNSSettingsErrorDomain = "NEDNSSettingsErrorDomain"
public struct NEVPNError: _BridgedStoredNSError, @unchecked Sendable { public let _nsError: NSError; public init(_nsError e: NSError) { _nsError = e }; public static var errorDomain: String { NEVPNErrorDomain }; @_foreign("NEVPNError") public enum Code: Int, Sendable, _ErrorCodeProtocol { public typealias _ErrorType = NEVPNError; case configurationInvalid = 1, configurationDisabled, connectionFailed, configurationStale, configurationReadWriteFailed, configurationUnknown } }
public struct NEHotspotConfigurationError: _BridgedStoredNSError, @unchecked Sendable { public let _nsError: NSError; public init(_nsError e: NSError) { _nsError = e }; public static var errorDomain: String { NEHotspotConfigurationErrorDomain }; @_foreign("NEHotspotConfigurationError") public enum Code: Int, Sendable, _ErrorCodeProtocol { public typealias _ErrorType = NEHotspotConfigurationError; case invalid, invalidSSID, invalidWPAPassphrase, invalidWEPPassphrase, invalidEAPSettings, invalidHS20Settings, invalidHS20DomainName, userDenied, `internal`, pending, systemConfiguration, unknown, joinOnceNotSupported, alreadyAssociated, applicationIsNotInForeground, invalidSSIDPrefix, userUnauthorized, systemDenied } }
private func denied() -> NEVPNError { NEVPNError(_nsError: NSError(domain: NEVPNErrorDomain, code: NEVPNError.Code.configurationReadWriteFailed.rawValue, userInfo: [NSLocalizedDescriptionKey: "permission denied"])) }

@_foreign public enum NEVPNStatus: Int, Sendable { case invalid, disconnected, connecting, connected, reasserting, disconnecting }
@_foreign public enum NEProviderStopReason: Int, Sendable { case none, userInitiated, providerFailed, noNetworkAvailable, unrecoverableNetworkChange, providerDisabled, authenticationCanceled, configurationFailed, idleTimeout, configurationDisabled, configurationRemoved, superceded, userLogout, userSwitch, connectionFailed, sleep, appUpdate, internalError }
@_foreign public enum NEVPNIKEAuthenticationMethod: Int, Sendable { case none, certificate, sharedSecret }
@_foreign public enum NEOnDemandRuleAction: Int, Sendable { case connect = 1, disconnect, evaluateConnection, ignore }
@_foreign public enum NEOnDemandRuleInterfaceType: Int, Sendable { case any, wiFi = 2, cellular = 3 }
extension Notification.Name { public static let NEVPNStatusDidChange = Self("com.apple.networkextension.statuschange"), NEVPNConfigurationChange = Self("com.apple.networkextension.changed") }
open class NEProxyServer: NSObject, NSCopying, @unchecked Sendable { public let address: String, port: Int; open var authenticationRequired = false, username: String?, password: String?; public init(address a: String, port p: Int) { (address, port) = (a, p) }; open func copy(with z: NSZone? = nil) -> Any { self } }
open class NEProxySettings: NSObject, NSCopying, @unchecked Sendable { public override init() {}; open var autoProxyConfigurationEnabled = false, proxyAutoConfigurationURL: URL?, proxyAutoConfigurationJavaScript: String?, httpEnabled = false, httpServer: NEProxyServer?, httpsEnabled = false, httpsServer: NEProxyServer?, excludeSimpleHostnames = false, exceptionList: [String]?, matchDomains: [String]?; open func copy(with z: NSZone? = nil) -> Any { self } }
open class NEVPNProtocol: NSObject, NSCopying, @unchecked Sendable { public override init() {}; open var serverAddress: String?, username: String?, passwordReference: Data?, identityReference: Data?, identityData: Data?, identityDataPassword: String?, disconnectOnSleep = false, proxySettings: NEProxySettings?, includeAllNetworks = false, excludeLocalNetworks = false, enforceRoutes = false; open func copy(with z: NSZone? = nil) -> Any { self } }
open class NETunnelProviderProtocol: NEVPNProtocol, @unchecked Sendable { open var providerConfiguration: [String: Any]?, providerBundleIdentifier: String? }
open class NEVPNProtocolIPSec: NEVPNProtocol, @unchecked Sendable { open var authenticationMethod = NEVPNIKEAuthenticationMethod.none, useExtendedAuthentication = false, sharedSecretReference: Data?, localIdentifier: String?, remoteIdentifier: String? }
open class NEVPNProtocolIKEv2: NEVPNProtocolIPSec, @unchecked Sendable { open var serverCertificateIssuerCommonName: String?, serverCertificateCommonName: String?, enablePFS = false, disableMOBIKE = false, disableRedirect = false, useConfigurationAttributeInternalIPSubnet = false }
open class NEOnDemandRule: NSObject, NSCopying, @unchecked Sendable { public let action: NEOnDemandRuleAction; open var dnsSearchDomainMatch: [String]?, dnsServerAddressMatch: [String]?, interfaceTypeMatch = NEOnDemandRuleInterfaceType.any, ssidMatch: [String]?, probeURL: URL?; init(_ a: NEOnDemandRuleAction) { action = a }; open func copy(with z: NSZone? = nil) -> Any { self } }
open class NEOnDemandRuleConnect: NEOnDemandRule, @unchecked Sendable { public init() { super.init(.connect) } }
open class NEOnDemandRuleDisconnect: NEOnDemandRule, @unchecked Sendable { public init() { super.init(.disconnect) } }
open class NEOnDemandRuleIgnore: NEOnDemandRule, @unchecked Sendable { public init() { super.init(.ignore) } }
open class NEVPNConnection: NSObject, @unchecked Sendable {
    unowned let owner: NEVPNManager
    init(_ m: NEVPNManager) { owner = m }
    open var status: NEVPNStatus { .invalid }
    open var connectedDate: Date? { nil }
    open var manager: NEVPNManager { owner }
    open func startVPNTunnel() throws { throw NEVPNError(.configurationInvalid) }
    open func startVPNTunnel(options: [String: NSObject]?) throws { throw NEVPNError(.configurationInvalid) }
    open func stopVPNTunnel() {}
    open func fetchLastDisconnectError(completionHandler f: @escaping ((any Error)?) -> Void) { f(nil) }
}
open class NETunnelProviderSession: NEVPNConnection, @unchecked Sendable { open func startTunnel(options: [String: Any]? = nil) throws { throw NEVPNError(.configurationInvalid) }; open func stopTunnel() {}; open func sendProviderMessage(_ d: Data, responseHandler: ((Data?) -> Void)? = nil) throws { throw NEVPNError(.configurationInvalid) } }
open class NEVPNManager: NSObject, @unchecked Sendable {
    private static let only = NEVPNManager()
    override init() {}
    open class func shared() -> NEVPNManager { only }
    open var onDemandRules: [NEOnDemandRule]?, isOnDemandEnabled = false, localizedDescription: String?, protocolConfiguration: NEVPNProtocol?, isEnabled = false
    fileprivate lazy var own = NEVPNConnection(self)
    open var connection: NEVPNConnection { own }
    open func loadFromPreferences(completionHandler f: @escaping ((any Error)?) -> Void) { DispatchQueue.main.async { f(denied()) } }
    open func loadFromPreferences() async throws { throw denied() }
    open func saveToPreferences(completionHandler f: (((any Error)?) -> Void)? = nil) { DispatchQueue.main.async { f?(denied()) } }
    open func saveToPreferences() async throws { throw denied() }
    open func removeFromPreferences(completionHandler f: (((any Error)?) -> Void)? = nil) { DispatchQueue.main.async { f?(denied()) } }
    open func removeFromPreferences() async throws { throw denied() }
}
open class NETunnelProviderManager: NEVPNManager, @unchecked Sendable {
    public override init() { super.init() }
    private lazy var session = NETunnelProviderSession(self)
    open override var connection: NEVPNConnection { session }
    open class func loadAllFromPreferences(completionHandler f: @escaping ([NETunnelProviderManager]?, (any Error)?) -> Void) { DispatchQueue.main.async { f(nil, denied()) } }
    open class func loadAllFromPreferences() async throws -> [NETunnelProviderManager] { throw denied() }
}
open class NEDNSSettings: NSObject, NSCopying, @unchecked Sendable { public let servers: [String]; open var searchDomains: [String]?, domainName: String?, matchDomains: [String]?, matchDomainsNoSearch = false; public init(servers s: [String]) { servers = s }; open func copy(with z: NSZone? = nil) -> Any { self } }
open class NEDNSOverHTTPSSettings: NEDNSSettings, @unchecked Sendable { open var serverURL: URL? }
open class NEDNSOverTLSSettings: NEDNSSettings, @unchecked Sendable { open var serverName: String? }
open class NEDNSSettingsManager: NSObject, @unchecked Sendable {
    private static let only = NEDNSSettingsManager()
    private override init() {}
    open class func shared() -> NEDNSSettingsManager { only }
    open var localizedDescription: String?, dnsSettings: NEDNSSettings?, onDemandRules: [NEOnDemandRule]?
    open var isEnabled: Bool { false }
    open func loadFromPreferences(completionHandler f: @escaping ((any Error)?) -> Void) { DispatchQueue.main.async { f(denied()) } }
    open func loadFromPreferences() async throws { throw denied() }
    open func saveToPreferences(completionHandler f: (((any Error)?) -> Void)? = nil) { DispatchQueue.main.async { f?(denied()) } }
    open func saveToPreferences() async throws { throw denied() }
}

// MARK: Inside of an extension

open class NEIPv4Route: NSObject, @unchecked Sendable { public let destinationAddress: String, destinationSubnetMask: String; open var gatewayAddress: String?; public init(destinationAddress d: String, subnetMask m: String) { (destinationAddress, destinationSubnetMask) = (d, m) }; open class func `default`() -> NEIPv4Route { NEIPv4Route(destinationAddress: "0.0.0.0", subnetMask: "0.0.0.0") } }
open class NEIPv4Settings: NSObject, @unchecked Sendable { public let addresses: [String], subnetMasks: [String]; open var includedRoutes: [NEIPv4Route]?, excludedRoutes: [NEIPv4Route]?; public init(addresses a: [String], subnetMasks m: [String]) { (addresses, subnetMasks) = (a, m) } }
open class NEIPv6Route: NSObject, @unchecked Sendable { public let destinationAddress: String, destinationNetworkPrefixLength: NSNumber; open var gatewayAddress: String?; public init(destinationAddress d: String, networkPrefixLength n: NSNumber) { (destinationAddress, destinationNetworkPrefixLength) = (d, n) }; open class func `default`() -> NEIPv6Route { NEIPv6Route(destinationAddress: "::", networkPrefixLength: 0) } }
open class NEIPv6Settings: NSObject, @unchecked Sendable { public let addresses: [String], networkPrefixLengths: [NSNumber]; open var includedRoutes: [NEIPv6Route]?, excludedRoutes: [NEIPv6Route]?; public init(addresses a: [String], networkPrefixLengths n: [NSNumber]) { (addresses, networkPrefixLengths) = (a, n) } }
open class NETunnelNetworkSettings: NSObject, @unchecked Sendable { public let tunnelRemoteAddress: String; open var dnsSettings: NEDNSSettings?, proxySettings: NEProxySettings?; public init(tunnelRemoteAddress a: String) { tunnelRemoteAddress = a } }
open class NEPacketTunnelNetworkSettings: NETunnelNetworkSettings, @unchecked Sendable { open var ipv4Settings: NEIPv4Settings?, ipv6Settings: NEIPv6Settings?, tunnelOverheadBytes: NSNumber?, mtu: NSNumber? }
open class NEPacketTunnelFlow: NSObject, @unchecked Sendable { override init() {}; open func readPackets(completionHandler f: @escaping ([Data], [NSNumber]) -> Void) {}; @discardableResult open func writePackets(_ p: [Data], withProtocols n: [NSNumber]) -> Bool { false } }
open class NEProvider: NSObject, @unchecked Sendable { public override init() {}; open func sleep(completionHandler f: @escaping () -> Void) { f() }; open func wake() {} }
open class NETunnelProvider: NEProvider, @unchecked Sendable {
    open var protocolConfiguration: NEVPNProtocol { NEVPNProtocol() }
    open var reasserting = false
    open func handleAppMessage(_ d: Data, completionHandler f: ((Data?) -> Void)? = nil) { f?(nil) }
    open func setTunnelNetworkSettings(_ s: NETunnelNetworkSettings?, completionHandler f: (((any Error)?) -> Void)? = nil) { f?(denied()) }
    open func setTunnelNetworkSettings(_ s: NETunnelNetworkSettings?) async throws { throw denied() }
}
open class NEPacketTunnelProvider: NETunnelProvider, @unchecked Sendable {
    public let packetFlow = NEPacketTunnelFlow()
    open func startTunnel(options: [String: NSObject]? = nil, completionHandler f: @escaping ((any Error)?) -> Void) { f(nil) }
    open func stopTunnel(with r: NEProviderStopReason, completionHandler f: @escaping () -> Void) { f() }
    open func cancelTunnelWithError(_ e: (any Error)?) {}
}

// MARK: Networks without a wire

@_foreign public enum NEHotspotNetworkSecurityType: Int, Sendable { case open, WEP, personal, enterprise, unknown }
open class NEHotspotNetwork: NSObject, @unchecked Sendable {
    public let ssid = "", bssid = "", signalStrength = 0.0, isSecure = false, didAutoJoin = false, didJustJoin = false, isChosenHelper = false, securityType = NEHotspotNetworkSecurityType.unknown
    override init() {}
    open class func fetchCurrent(completionHandler f: @escaping (NEHotspotNetwork?) -> Void) { DispatchQueue.main.async { f(nil) } }
    open class func fetchCurrent() async -> NEHotspotNetwork? { nil }
}
open class NEHotspotEAPSettings: NSObject, @unchecked Sendable { public override init() {}; open var username = "", password = "", supportedEAPTypes: [NSNumber] = [], trustedServerNames: [String] = [] }
open class NEHotspotConfiguration: NSObject, NSCopying, @unchecked Sendable {
    public let ssid: String, ssidPrefix: String
    open var joinOnce = false, lifeTimeInDays: NSNumber = 365, hidden = false
    public init(ssid s: String) { (ssid, ssidPrefix) = (s, "") }
    public init(ssid s: String, passphrase p: String, isWEP w: Bool) { (ssid, ssidPrefix) = (s, "") }
    public init(ssid s: String, eapSettings e: NEHotspotEAPSettings) { (ssid, ssidPrefix) = (s, "") }
    public init(ssidPrefix s: String) { (ssid, ssidPrefix) = ("", s) }
    public init(ssidPrefix s: String, passphrase p: String, isWEP w: Bool) { (ssid, ssidPrefix) = ("", s) }
    open func copy(with z: NSZone? = nil) -> Any { self }
}
open class NEHotspotConfigurationManager: NSObject, @unchecked Sendable {
    public static let shared = NEHotspotConfigurationManager()
    private override init() {}
    private var fails: NEHotspotConfigurationError { NEHotspotConfigurationError(_nsError: NSError(domain: NEHotspotConfigurationErrorDomain, code: NEHotspotConfigurationError.Code.internal.rawValue, userInfo: [NSLocalizedDescriptionKey: "internal error."])) }
    open func apply(_ c: NEHotspotConfiguration, completionHandler f: (((any Error)?) -> Void)? = nil) { let e = fails; DispatchQueue.main.async { f?(e) } }
    open func apply(_ c: NEHotspotConfiguration) async throws { throw fails }
    open func removeConfiguration(forSSID s: String) {}
    open func getConfiguredSSIDs(completionHandler f: @escaping ([String]) -> Void) { DispatchQueue.main.async { f([]) } }
    open func configuredSSIDs() async -> [String] { [] }
}
open class NEHotspotHelper: NSObject, @unchecked Sendable { open class func supportedNetworkInterfaces() -> [Any]? { nil } }

// MARK: Filters

open class NEFilterProviderConfiguration: NSObject, @unchecked Sendable { public override init() {}; open var filterBrowsers = false, filterSockets = false, vendorConfiguration: [String: Any]?, serverAddress: String?, username: String?, organization: String? }
open class NEFilterManager: NSObject, @unchecked Sendable {
    private static let only = NEFilterManager()
    private override init() {}
    open class func shared() -> NEFilterManager { only }
    open var localizedDescription: String?, providerConfiguration: NEFilterProviderConfiguration?, isEnabled = false
    open func loadFromPreferences(completionHandler f: @escaping ((any Error)?) -> Void) { DispatchQueue.main.async { f(denied()) } }
    open func saveToPreferences(completionHandler f: @escaping ((any Error)?) -> Void) { DispatchQueue.main.async { f(denied()) } }
}
