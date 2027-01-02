import Foundation
import Network

// What an extension of an app says of a tunnel's net, and the extension itself. (No extension runs in this simulator: what one would be called with never comes.)

public let NETunnelProviderErrorDomain = "NETunnelProviderErrorDomain"
public struct NETunnelProviderError: _BridgedStoredNSError, @unchecked Sendable {
    public let _nsError: NSError
    public init(_nsError e: NSError) { _nsError = e }
    public static var errorDomain: String { NETunnelProviderErrorDomain }
    @_foreign("NETunnelProviderError") public enum Code: Int, Sendable, _ErrorCodeProtocol { public typealias _ErrorType = NETunnelProviderError; case networkSettingsInvalid = 1, networkSettingsCanceled, networkSettingsFailed }
    public static var networkSettingsInvalid: Code { .networkSettingsInvalid }
    public static var networkSettingsCanceled: Code { .networkSettingsCanceled }
    public static var networkSettingsFailed: Code { .networkSettingsFailed }
}
@_foreign public enum NEProviderStopReason: Int, Sendable { case none, userInitiated, providerFailed, noNetworkAvailable, unrecoverableNetworkChange, providerDisabled, authenticationCanceled, configurationFailed, idleTimeout, configurationDisabled, configurationRemoved, superceded, userLogout, userSwitch, connectionFailed, sleep, appUpdate, internalError }
@_foreign public enum NETunnelProviderRoutingMethod: Int, Sendable { case destinationIP = 1, sourceApplication; @available(iOS, unavailable) case networkRule }
@_foreign public enum NETrafficDirection: Int, Sendable { case any, inbound, outbound }
@_foreign public enum NEDNSProtocol: Int, Sendable { case cleartext = 1, TLS, HTTPS }

// MARK: Names

open class NEDNSSettings: _Parts, @unchecked Sendable {
    public init(servers s: [String]) { super.init(["servers": s]) }
    public required init(_parts p: [String: Any]) { super.init(p) }
    public required init?(coder c: NSCoder) { super.init(coder: c) }
    open var servers: [String] { self["servers", []] }
    open var searchDomains: [String]? { get { self["searchDomains"] } set { self["searchDomains"] = newValue } }
    open var matchDomains: [String]? { get { self["matchDomains"] } set { self["matchDomains"] = newValue } }
    open var domainName: String? { get { self["domainName"] } set { self["domainName"] = newValue } }
    open var matchDomainsNoSearch: Bool { get { self["matchDomainsNoSearch", false] } set { self["matchDomainsNoSearch"] = newValue } }
    open var allowFailover: Bool { get { self["allowFailover", false] } set { self["allowFailover"] = newValue } }
    open var dnsProtocol: NEDNSProtocol { .cleartext }
    override var lines: [(String, Any?)] {
        [("protocol", ["cleartext", "TLS", "HTTPS"][dnsProtocol.rawValue - 1]), ("server", servers), ("searchDomains", searchDomains), ("domainName", domainName), ("matchDomains", matchDomains), ("matchDomainsNoSearch", matchDomainsNoSearch), ("allowFailover", allowFailover), ("noCNAMERecursion", false)]
    }
}
open class NEDNSOverHTTPSSettings: NEDNSSettings, @unchecked Sendable {
    open var serverURL: URL? { get { self["serverURL"] } set { self["serverURL"] = newValue } }
    open var identityReference: Data? { get { self["identityReference"] } set { self["identityReference"] = newValue } }
    open override var dnsProtocol: NEDNSProtocol { .HTTPS }
    override var lines: [(String, Any?)] { super.lines + [("serverURL", serverURL)] }
}
open class NEDNSOverTLSSettings: NEDNSSettings, @unchecked Sendable {
    open var serverName: String? { get { self["serverName"] } set { self["serverName"] = newValue } }
    open var identityReference: Data? { get { self["identityReference"] } set { self["identityReference"] = newValue } }
    open override var dnsProtocol: NEDNSProtocol { .TLS }
    override var lines: [(String, Any?)] { super.lines + [("serverName", serverName)] }
}

// MARK: Addresses

open class NEIPv4Route: _Parts, @unchecked Sendable {
    public init(destinationAddress a: String, subnetMask m: String) { super.init(["address": a, "mask": m]) }
    public required init(_parts p: [String: Any]) { super.init(p) }
    public required init?(coder c: NSCoder) { super.init(coder: c) }
    open class func `default`() -> NEIPv4Route { NEIPv4Route(destinationAddress: "0.0.0.0", subnetMask: "0.0.0.0") }
    open var destinationAddress: String { self["address", ""] }
    open var destinationSubnetMask: String { self["mask", ""] }
    open var gatewayAddress: String? { get { self["gatewayAddress"] } set { self["gatewayAddress"] = newValue } }
    override var lines: [(String, Any?)] { [("destinationAddress", destinationAddress), ("destinationSubnetMask", destinationSubnetMask), ("gatewayAddress", gatewayAddress)] }
}
open class NEIPv4Settings: _Parts, @unchecked Sendable {
    public init(addresses a: [String], subnetMasks m: [String]) { super.init(["addresses": a, "subnetMasks": m]) }
    public required init(_parts p: [String: Any]) { super.init(p) }
    public required init?(coder c: NSCoder) { super.init(coder: c) }
    open var addresses: [String] { self["addresses", []] }
    open var subnetMasks: [String] { self["subnetMasks", []] }
    open var includedRoutes: [NEIPv4Route]? { get { self["includedRoutes"] } set { self["includedRoutes"] = newValue } }
    open var excludedRoutes: [NEIPv4Route]? { get { self["excludedRoutes"] } set { self["excludedRoutes"] = newValue } }
    override var lines: [(String, Any?)] { [("configMethod", "manual"), ("addresses", addresses), ("subnetMasks", subnetMasks), ("includedRoutes", includedRoutes), ("excludedRoutes", excludedRoutes), ("overridePrimary", false)] }
}
open class NEIPv6Route: _Parts, @unchecked Sendable {
    public init(destinationAddress a: String, networkPrefixLength n: NSNumber) { super.init(["address": a, "length": n]) }
    public required init(_parts p: [String: Any]) { super.init(p) }
    public required init?(coder c: NSCoder) { super.init(coder: c) }
    open class func `default`() -> NEIPv6Route { NEIPv6Route(destinationAddress: "::", networkPrefixLength: 0) }
    open var destinationAddress: String { self["address", ""] }
    open var destinationNetworkPrefixLength: NSNumber { self["length", 0] }
    open var gatewayAddress: String? { get { self["gatewayAddress"] } set { self["gatewayAddress"] = newValue } }
    override var lines: [(String, Any?)] { [("destinationAddress", destinationAddress), ("destinationNetworkPrefixLength", destinationNetworkPrefixLength), ("gatewayAddress", gatewayAddress)] }
}
open class NEIPv6Settings: _Parts, @unchecked Sendable {
    public init(addresses a: [String], networkPrefixLengths n: [NSNumber]) { super.init(["addresses": a, "networkPrefixLengths": n]) }
    public required init(_parts p: [String: Any]) { super.init(p) }
    public required init?(coder c: NSCoder) { super.init(coder: c) }
    open var addresses: [String] { self["addresses", []] }
    open var networkPrefixLengths: [NSNumber] { self["networkPrefixLengths", []] }
    open var includedRoutes: [NEIPv6Route]? { get { self["includedRoutes"] } set { self["includedRoutes"] = newValue } }
    open var excludedRoutes: [NEIPv6Route]? { get { self["excludedRoutes"] } set { self["excludedRoutes"] = newValue } }
    override var lines: [(String, Any?)] { [("configMethod", "manual"), ("addresses", addresses), ("networkPrefixLengths", networkPrefixLengths), ("includedRoutes", includedRoutes), ("excludedRoutes", excludedRoutes), ("overridePrimary", false)] }
}
open class NETunnelNetworkSettings: _Parts, @unchecked Sendable {
    public init(tunnelRemoteAddress a: String) { super.init(["tunnelRemoteAddress": a]) }
    public required init(_parts p: [String: Any]) { super.init(p) }
    public required init?(coder c: NSCoder) { super.init(coder: c) }
    open var tunnelRemoteAddress: String { self["tunnelRemoteAddress", ""] }
    open var dnsSettings: NEDNSSettings? { get { self["dnsSettings"] } set { self["dnsSettings"] = newValue } }
    open var proxySettings: NEProxySettings? { get { self["proxySettings"] } set { self["proxySettings"] = newValue } }
    override var lines: [(String, Any?)] { [("tunnelRemoteAddress", tunnelRemoteAddress), ("DNSSettings", dnsSettings), ("proxySettings", proxySettings)] }
    open override var description: String { lines.isEmpty ? super.description : told(self, 0) }
}
open class NEPacketTunnelNetworkSettings: NETunnelNetworkSettings, @unchecked Sendable {
    open var ipv4Settings: NEIPv4Settings? { get { self["ipv4Settings"] } set { self["ipv4Settings"] = newValue } }
    open var ipv6Settings: NEIPv6Settings? { get { self["ipv6Settings"] } set { self["ipv6Settings"] = newValue } }
    open var tunnelOverheadBytes: NSNumber? { get { self["tunnelOverheadBytes"] } set { self["tunnelOverheadBytes"] = newValue } }
    open var mtu: NSNumber? { get { self["mtu"] } set { self["mtu"] = newValue } }
    override var lines: [(String, Any?)] {
        super.lines + [("IPv4Settings", ipv4Settings), ("IPv6Settings", ipv6Settings), ("tunnelOverheadBytes", tunnelOverheadBytes), ("MTU", mtu),
                       ("includeAllNetworks", 0), ("excludeLocalNetworks", 0), ("excludeCellularServices", false), ("excludeAPNs", false), ("excludeDeviceCommunication", false), ("enforceRoutes", false)]
    }
}
