import Foundation

// Who keeps what an app has set up. All of them load, and find nothing; what isn't whole is refused with a reason, and what is can't be saved: a simulator has nobody who does that.

let configurationDomain = "NEConfigurationErrorDomain"
func said(_ domain: String, _ code: Int, _ words: String? = nil) -> NSError { NSError(domain: domain, code: code, userInfo: words.map { [NSLocalizedDescriptionKey: $0] }) }
func later(_ f: (((any Error)?) -> Void)?, _ e: (any Error)?) { if let f { DispatchQueue.main.async { f(e) } } }
/// What a thing is called that was given no name
var nameOfApp: String { Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String ?? Bundle.main.object(forInfoDictionaryKey: "CFBundleName") as? String ?? ProcessInfo.processInfo.processName }
var bundleOfApp: String { Bundle.main.bundleIdentifier ?? "" }

// MARK: Tunnels

open class NEVPNConnection: NSObject, @unchecked Sendable {
    unowned let owner: NEVPNManager
    init(_ m: NEVPNManager) { owner = m }
    open var status: NEVPNStatus { .invalid }
    open var connectedDate: Date? { nil }
    open var manager: NEVPNManager { owner }
    open func startVPNTunnel() throws { throw said(NEVPNErrorDomain, 1) }
    open func startVPNTunnel(options: [String: NSObject]? = nil) throws { throw said(NEVPNErrorDomain, 1) }
    open func stopVPNTunnel() {}
    open func fetchLastDisconnectError(completionHandler f: @escaping @Sendable ((any Error)?) -> Void) { DispatchQueue.global().async { f(nil) } }
    open func fetchLastDisconnectError() async throws {}
}
open class NETunnelProviderSession: NEVPNConnection, @unchecked Sendable {
    open func startTunnel(options: [String: Any]? = nil) throws { throw said(NEVPNErrorDomain, 1) }
    open func stopTunnel() {}
    open func sendProviderMessage(_ d: Data, responseHandler: ((Data?) -> Void)? = nil) throws { throw said(NEVPNErrorDomain, 1) }
}
open class NEVPNManager: NSObject, @unchecked Sendable {
    private static let only = NEVPNManager()
    override init() {}
    open class func shared() -> NEVPNManager { only }
    open var onDemandRules: [NEOnDemandRule]?, isOnDemandEnabled = false, localizedDescription: String? = nameOfApp, protocolConfiguration: NEVPNProtocol?, isEnabled = false
    open var `protocol`: NEVPNProtocol? { get { protocolConfiguration } set { protocolConfiguration = newValue } }
    private lazy var own = NEVPNConnection(self)
    open var connection: NEVPNConnection { own }
    /// What is missing before it can be kept
    var problem: String? {
        guard let p = protocolConfiguration as? NEVPNProtocolIPSec else { return "Missing protocol or protocol has invalid type" }
        let all = [localizedDescription == nil ? "Missing name" : nil, p.authenticationMethod == .none ? "Unsupported authenticationMethod" : nil].compactMap { $0 }
        return all.isEmpty ? nil : all.joined(separator: "\n")
    }
    private var unsaved: NSError { said(NEVPNErrorDomain, problem == nil ? 5 : 1, problem ?? "IPC failed") }
    private func load() { (isEnabled, isOnDemandEnabled) = (false, false) }
    open func loadFromPreferences(completionHandler f: @escaping @Sendable ((any Error)?) -> Void) { load(); later(f, nil) }
    open func loadFromPreferences() async throws { load() }
    open func saveToPreferences(completionHandler f: (@Sendable ((any Error)?) -> Void)? = nil) { later(f, unsaved) }
    open func saveToPreferences() async throws { throw unsaved }
    open func removeFromPreferences(completionHandler f: (@Sendable ((any Error)?) -> Void)? = nil) { later(f, said(NEVPNErrorDomain, 5, "IPC failed")) }
    open func removeFromPreferences() async throws { throw said(NEVPNErrorDomain, 5, "IPC failed") }
    open override var description: String {
        told(_Lines([("localizedDescription", localizedDescription), ("enabled", isEnabled), ("onDemandEnabled", isOnDemandEnabled), ("protocolConfiguration", protocolConfiguration), ("onDemandRules", onDemandRules)]), 0)
    }
}
/// Lines of somebody who isn't made of parts
final class _Lines: _Parts, @unchecked Sendable {
    private var all: [(String, Any?)] = []
    convenience init(_ a: [(String, Any?)]) { self.init(); all = a }
    override var lines: [(String, Any?)] { all }
}
open class NETunnelProviderManager: NEVPNManager, @unchecked Sendable {
    public override init() { super.init() }
    private lazy var session = NETunnelProviderSession(self)
    open override var connection: NEVPNConnection { session }
    open var routingMethod: NETunnelProviderRoutingMethod { .destinationIP }
    open func copyAppRules() -> [NEAppRule]? { nil }
    override var problem: String? { protocolConfiguration is NETunnelProviderProtocol ? localizedDescription == nil ? "Missing name" : nil : "Missing protocol or protocol has invalid type" }
    /// Whose the extension is stands in it from then on.
    private func marks() { if let p = protocolConfiguration as? NETunnelProviderProtocol { p["pluginType"] = bundleOfApp } }
    open override func saveToPreferences(completionHandler f: (@Sendable ((any Error)?) -> Void)? = nil) { marks(); super.saveToPreferences(completionHandler: f) }
    open override func saveToPreferences() async throws { marks(); try await super.saveToPreferences() }
    open class func loadAllFromPreferences(completionHandler f: @escaping @Sendable ([NETunnelProviderManager]?, (any Error)?) -> Void) { DispatchQueue.main.async { f([], nil) } }
    open class func loadAllFromPreferences() async throws -> [NETunnelProviderManager] { [] }
}
open class NEAppRule: _Parts, @unchecked Sendable {
    public init(signingIdentifier s: String) { super.init(["signingIdentifier": s]) }
    public required init(_parts p: [String: Any]) { super.init(p) }
    public required init?(coder c: NSCoder) { super.init(coder: c) }
    open var matchSigningIdentifier: String { self["signingIdentifier", ""] }
    open var matchPath: String? { get { self["matchPath"] } set { self["matchPath"] = newValue } }
    open var matchDomains: [Any]? { get { self["matchDomains"] } set { self["matchDomains"] = newValue } }
}

// MARK: Names

public let NEDNSSettingsErrorDomain = "NEDNSSettingsErrorDomain", NEDNSProxyErrorDomain = "NEDNSProxyErrorDomain"
@_foreign public enum NEDNSSettingsManagerError: Int, Sendable { case configurationInvalid = 1, configurationDisabled, configurationStale, configurationCannotBeRemoved }
@_foreign public enum NEDNSProxyManagerError: Int, Sendable { case configurationInvalid = 1, configurationDisabled, configurationStale, configurationCannotBeRemoved }
extension Notification.Name { public static let NEDNSSettingsConfigurationDidChange = Self("com.apple.networkextension.dns-settings-configuration-changed"), NEDNSProxyConfigurationDidChange = Self("com.apple.networkextension.dns-proxy-configuration-changed") }

/// What all that is kept in one way does: nothing is saved or taken away before it was loaded.
private struct Kept {
    let domain: String
    var isLoaded = false
    func refuses(_ problem: String? = nil) -> NSError { !isLoaded ? said(domain, 3) : problem.map { said(configurationDomain, 2, "configuration is invalid: " + $0) } ?? said(configurationDomain, 11, "IPC failed") }
}
open class NEDNSSettingsManager: NSObject, @unchecked Sendable {
    private static let only = NEDNSSettingsManager()
    private override init() {}
    private var kept = Kept(domain: NEDNSSettingsErrorDomain)
    open class func shared() -> NEDNSSettingsManager { only }
    open var localizedDescription: String? = nameOfApp, dnsSettings: NEDNSSettings?, onDemandRules: [NEOnDemandRule]?
    open var isEnabled: Bool { false }
    private func load() { kept.isLoaded = true; dnsSettings = nil }
    private var unsaved: NSError { kept.refuses(dnsSettings == nil ? "Missing settings" : nil) }
    open func loadFromPreferences(completionHandler f: @escaping @Sendable ((any Error)?) -> Void) { load(); later(f, nil) }
    open func loadFromPreferences() async throws { load() }
    open func saveToPreferences(completionHandler f: @escaping @Sendable ((any Error)?) -> Void) { later(f, unsaved) }
    open func saveToPreferences() async throws { throw unsaved }
    open func removeFromPreferences(completionHandler f: @escaping @Sendable ((any Error)?) -> Void) { later(f, kept.refuses()) }
    open func removeFromPreferences() async throws { throw kept.refuses() }
}
open class NEDNSProxyManager: NSObject, @unchecked Sendable {
    private static let only = NEDNSProxyManager()
    private override init() { super.init(); providerProtocol!["pluginType"] = bundleOfApp }
    private var kept = Kept(domain: NEDNSProxyErrorDomain)
    open class func shared() -> NEDNSProxyManager { only }
    open var localizedDescription: String? = bundleOfApp, providerProtocol: NEDNSProxyProviderProtocol? = NEDNSProxyProviderProtocol(), isEnabled = false
    private func load() { (kept.isLoaded, isEnabled) = (true, false) }
    open func loadFromPreferences(completionHandler f: @escaping @Sendable ((any Error)?) -> Void) { load(); later(f, nil) }
    open func loadFromPreferences() async throws { load() }
    open func saveToPreferences(completionHandler f: @escaping @Sendable ((any Error)?) -> Void) { later(f, kept.refuses()) }
    open func saveToPreferences() async throws { throw kept.refuses() }
    open func removeFromPreferences(completionHandler f: @escaping @Sendable ((any Error)?) -> Void) { later(f, kept.refuses()) }
    open func removeFromPreferences() async throws { throw kept.refuses() }
}
