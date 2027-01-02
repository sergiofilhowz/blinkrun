import Foundation
import Network

// Filters of what goes over the net, relays, and who brings calls where there is no internet

public let NEFilterErrorDomain = "NEFilterErrorDomain", NERelayErrorDomain = "NERelayErrorDomain", NEAppPushErrorDomain = "NEAppPushErrorDomain"
public let NEFilterFlowBytesMax = UInt64.max, NEFilterProviderRemediationMapRemediationURLs = "RemediationURLs", NEFilterProviderRemediationMapRemediationButtonTexts = "RemediationButtonTexts"
@_foreign public enum NEFilterManagerError: Int, Sendable { case configurationInvalid = 1, configurationDisabled, configurationStale, configurationCannotBeRemoved, configurationPermissionDenied, configurationInternalError }
@_foreign public enum NERelayManagerError: Int, Sendable { case configurationInvalid = 1, configurationDisabled, configurationStale, configurationCannotBeRemoved }
public struct NEAppPushManagerError: _BridgedStoredNSError, @unchecked Sendable {
    public let _nsError: NSError
    public init(_nsError e: NSError) { _nsError = e }
    public static var errorDomain: String { NEAppPushErrorDomain }
    @_foreign("NEAppPushManagerError") public enum Code: Int, Sendable, _ErrorCodeProtocol { public typealias _ErrorType = NEAppPushManagerError; case configurationInvalid = 1, configurationNotLoaded, internalError, inactiveSession }
    public static var configurationInvalid: Code { .configurationInvalid }
    public static var configurationNotLoaded: Code { .configurationNotLoaded }
    public static var internalError: Code { .internalError }
    public static var inactiveSession: Code { .inactiveSession }
}
@_foreign public enum NEFilterAction: Int, Sendable { case invalid, allow, drop, remediate, filterData }
extension Notification.Name { public static let NEFilterConfigurationDidChange = Self("com.apple.networkextension.filter-configuration-changed"), NERelayConfigurationDidChange = Self("com.apple.networkextension.relay-configuration-changed") }

open class NEFilterProviderConfiguration: _Parts, @unchecked Sendable {
    open var filterBrowsers: Bool { get { self["filterBrowsers", false] } set { self["filterBrowsers"] = newValue } }
    open var filterSockets: Bool { get { self["filterSockets", false] } set { self["filterSockets"] = newValue } }
    open var vendorConfiguration: [String: Any]? { get { self["vendorConfiguration"] } set { self["vendorConfiguration"] = newValue } }
    open var serverAddress: String? { get { self["serverAddress"] } set { self["serverAddress"] = newValue } }
    open var username: String? { get { self["username"] } set { self["username"] = newValue } }
    open var organization: String? { get { self["organization"] } set { self["organization"] = newValue } }
    open var passwordReference: Data? { get { self["passwordReference"] } set { self["passwordReference"] = newValue } }
    open var identityReference: Data? { get { self["identityReference"] } set { self["identityReference"] = newValue } }
}
open class NEFilterManager: NSObject, @unchecked Sendable {
    private static let only = NEFilterManager()
    private override init() {}
    private var isLoaded = false
    open class func shared() -> NEFilterManager { only }
    open var localizedDescription: String? = bundleOfApp, providerConfiguration: NEFilterProviderConfiguration?, isEnabled = false
    private func load() { (isLoaded, isEnabled) = (true, false) }
    private var refusal: NSError { isLoaded ? said(configurationDomain, 11, "IPC failed") : said(NEFilterErrorDomain, 3) }
    open func loadFromPreferences(completionHandler f: @escaping @Sendable ((any Error)?) -> Void) { load(); later(f, nil) }
    open func loadFromPreferences() async throws { load() }
    open func saveToPreferences(completionHandler f: @escaping @Sendable ((any Error)?) -> Void) { later(f, refusal) }
    open func saveToPreferences() async throws { throw refusal }
    open func removeFromPreferences(completionHandler f: @escaping @Sendable ((any Error)?) -> Void) { later(f, refusal) }
    open func removeFromPreferences() async throws { throw refusal }
}
open class NERelay: _Parts, @unchecked Sendable {
    open var http3RelayURL: URL? { get { self["http3RelayURL"] } set { self["http3RelayURL"] = newValue } }
    open var http2RelayURL: URL? { get { self["http2RelayURL"] } set { self["http2RelayURL"] = newValue } }
    open var dnsOverHTTPSURL: URL? { get { self["dnsOverHTTPSURL"] } set { self["dnsOverHTTPSURL"] = newValue } }
    open var rawPublicKeys: [Data]? { get { self["rawPublicKeys"] } set { self["rawPublicKeys"] = newValue } }
    open var additionalHTTPHeaderFields: [String: String] { get { self["additionalHTTPHeaderFields", [:]] } set { self["additionalHTTPHeaderFields"] = newValue } }
    open var identityData: Data? { get { self["identityData"] } set { self["identityData"] = newValue } }
    open var identityDataPassword: String? { get { self["identityDataPassword"] } set { self["identityDataPassword"] = newValue } }
    open var syntheticDNSAnswerIPv4Prefix: String? { get { self["syntheticDNSAnswerIPv4Prefix"] } set { self["syntheticDNSAnswerIPv4Prefix"] = newValue } }
    open var syntheticDNSAnswerIPv6Prefix: String? { get { self["syntheticDNSAnswerIPv6Prefix"] } set { self["syntheticDNSAnswerIPv6Prefix"] = newValue } }
}
open class NERelayManager: NSObject, @unchecked Sendable {
    private static let only = NERelayManager()
    private override init() {}
    private var isLoaded = false
    open class func shared() -> NERelayManager { only }
    open var localizedDescription: String? = nameOfApp, relays: [NERelay]?, matchDomains: [String]?, excludedDomains: [String]?, matchFQDNs: [String]?, excludedFQDNs: [String]?, onDemandRules: [NEOnDemandRule]?, isEnabled = false, isDNSFailoverAllowed = false, isUIToggleEnabled = false
    private func load() { (isLoaded, isEnabled) = (true, false) }
    private var refusal: NSError { isLoaded ? said(configurationDomain, 11, "IPC failed") : said(NERelayErrorDomain, 3) }
    open func loadFromPreferences(completionHandler f: @escaping @Sendable ((any Error)?) -> Void) { load(); later(f, nil) }
    open func loadFromPreferences() async throws { load() }
    open func saveToPreferences(completionHandler f: @escaping @Sendable ((any Error)?) -> Void) { later(f, refusal) }
    open func saveToPreferences() async throws { throw refusal }
    open func removeFromPreferences(completionHandler f: @escaping @Sendable ((any Error)?) -> Void) { later(f, refusal) }
    open func removeFromPreferences() async throws { throw refusal }
    open class func loadAllManagersFromPreferences(completionHandler f: @escaping @Sendable ([NERelayManager], (any Error)?) -> Void) { DispatchQueue.main.async { f([], nil) } }
    open class func loadAllManagersFromPreferences() async throws -> [NERelayManager] { [] }
}

// MARK: Calls where there is no internet

open class NEPrivateLTENetwork: _Parts, @unchecked Sendable {
    open var mobileCountryCode: String { get { self["mobileCountryCode", ""] } set { self["mobileCountryCode"] = newValue } }
    open var mobileNetworkCode: String { get { self["mobileNetworkCode", ""] } set { self["mobileNetworkCode"] = newValue } }
    open var trackingAreaCode: String? { get { self["trackingAreaCode"] } set { self["trackingAreaCode"] = newValue } }
}
public protocol NEAppPushDelegate: NSObjectProtocol { func appPushManager(_ manager: NEAppPushManager, didReceiveIncomingCallWithUserInfo userInfo: [AnyHashable: Any]) }
open class NEAppPushManager: NSObject, @unchecked Sendable {
    public override init() {}
    open var matchSSIDs: [String] = [], matchMissionCriticalService = false, matchPrivateLTENetworks: [NEPrivateLTENetwork] = [], matchEthernet = false, isEnabled = false, localizedDescription: String?, providerConfiguration: [String: Any] = [:], providerBundleIdentifier: String?
    open weak var delegate: (any NEAppPushDelegate)?
    open var isActive: Bool { false }
    private var isLoaded = false
    private var refusal: NSError { isLoaded ? said(configurationDomain, 11, "IPC failed") : said(NEAppPushErrorDomain, 2) }
    open func loadFromPreferences(completionHandler f: @escaping @Sendable ((any Error)?) -> Void) { isLoaded = true; later(f, nil) }
    open func loadFromPreferences() async throws { isLoaded = true }
    open func saveToPreferences(completionHandler f: @escaping @Sendable ((any Error)?) -> Void) { later(f, refusal) }
    open func saveToPreferences() async throws { throw refusal }
    open func removeFromPreferences(completionHandler f: @escaping @Sendable ((any Error)?) -> Void) { later(f, refusal) }
    open func removeFromPreferences() async throws { throw refusal }
    open class func loadAllFromPreferences(completionHandler f: @escaping @Sendable ([NEAppPushManager]?, (any Error)?) -> Void) { DispatchQueue.main.async { f([], nil) } }
    open class func loadAllFromPreferences() async throws -> [NEAppPushManager] { [] }
}
