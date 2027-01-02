@_exported import ExtensionFoundation
import AccessorySetupKit
import Foundation
import Network

// What an app of iOS 26 sets up with parts of itself that the phone runs: what may be opened on the web, and who signs in on a network.
// Nothing of it is kept, as nothing of the older ones is, and nothing is ever asked.

/// What the phone would run is never run, so what it says of itself isn't read.
@MainActor @preconcurrency open class NEAppExtensionConfiguration: AppExtensionConfiguration, @unchecked Sendable { nonisolated init() {} }
private func lost(_ n: String) -> Never { unready("\(n): nothing of an app runs by itself here") }

// MARK: What may be opened

public struct NEURLFilterPrefilter {
    public enum PrefilterData { case smallFilter(Data), temporaryFilepath(URL) }
    public let data: PrefilterData, tag: String, bitCount: Int, hashCount: Int, murmurSeed: UInt32
    public init(data: PrefilterData, tag: String, bitCount: Int, hashCount: Int, murmurSeed: UInt32) { (self.data, self.tag, self.bitCount, self.hashCount, self.murmurSeed) = (data, tag, bitCount, hashCount, murmurSeed) }
}
public final class NEURLFilterControlProviderConfiguration: NEAppExtensionConfiguration, @unchecked Sendable { nonisolated init<P: NEURLFilterControlProvider>(_ p: P) { super.init() } }
public protocol NEURLFilterControlProvider: AppExtension where Configuration == NEURLFilterControlProviderConfiguration {
    func start() async throws
    func stop(reason: NEProviderStopReason) async throws
    func fetchPrefilter(existingPrefilterTag: String?) async throws -> NEURLFilterPrefilter?
}
extension NEURLFilterControlProvider { @MainActor @preconcurrency public var configuration: NEURLFilterControlProviderConfiguration { NEURLFilterControlProviderConfiguration(self) } }
open class NEURLFilter: NSObject {
    @_foreign public enum Verdict: Int, Sendable { case unknown, allow, deny }
    /// No filter is on, so nothing is kept from anybody.
    open class func verdict(for: URL) async -> Verdict { .allow }
}
/// The one that an app sets up. None was, and none can be kept.
public class NEURLFilterManager: @unchecked Sendable {
    public enum Status: Int, Sendable { case invalid, stopped, starting, running, stopping }
    public enum ReportFormat: Sendable { case json, protobuf }
    public enum Error: Int, LocalizedError { case configurationInvalid = 1, configurationUnchanged, configurationDisabled, configurationStale, configurationCannotBeRemoved, configurationPermissionDenied, configurationInternalError, serverSetupIncomplete, extensionCancelled, extensionNotFound, extensionFailedToLoad, unknown }
    public struct ParsingConfiguration: Sendable {
        public struct DomainOptions: Sendable { public var excluded: Bool, stripWWW: Bool, levels: UInt, enumerateHierarchy: Bool; public init(excluded: Bool = false, stripWWW: Bool = true, levels: UInt = 0, enumerateHierarchy: Bool = true) { (self.excluded, self.stripWWW, self.levels, self.enumerateHierarchy) = (excluded, stripWWW, levels, enumerateHierarchy) } }
        public struct PathOptions: Sendable { public var excluded: Bool, segments: UInt, enumerateHierarchy: Bool; public init(excluded: Bool = false, segments: UInt = 0, enumerateHierarchy: Bool = true) { (self.excluded, self.segments, self.enumerateHierarchy) = (excluded, segments, enumerateHierarchy) } }
        public struct QueryOptions: Sendable { public var excluded: Bool, parameters: [String]?; public init(excluded: Bool = false, parameters: [String]? = nil) { (self.excluded, self.parameters) = (excluded, parameters) } }
        public var excludeScheme: Bool, domain: DomainOptions, path: PathOptions, query: QueryOptions, excludeFragment: Bool, excludeIntermediates: Bool, caseSensitive: Bool
        public init(excludeScheme: Bool = true, domain: DomainOptions = DomainOptions(), path: PathOptions = PathOptions(), query: QueryOptions = QueryOptions(), excludeFragment: Bool = false, excludeIntermediates: Bool = false, caseSensitive: Bool = true) { (self.excludeScheme, self.domain, self.path, self.query) = (excludeScheme, domain, path, query); (self.excludeFragment, self.excludeIntermediates, self.caseSensitive) = (excludeFragment, excludeIntermediates, caseSensitive) }
    }
    public static let shared = NEURLFilterManager()
    private init() {}
    private var isLoaded = false
    public var localizedDescription: LocalizedStringResource?, isEnabled = false, shouldFailClosed = false, prefilterFetchInterval: TimeInterval = 86400
    public var urlParsingConfiguration = ParsingConfiguration(), reportEndpoint: String?, reportFormat = ReportFormat.json, reportInterval: TimeInterval = 86400
    public private(set) var urlParsingRegularExpression: String?, pirServerURL: URL?, pirPrivacyPassIssuerURL: URL?, pirAuthenticationToken: String?, controlProviderBundleIdentifier: String?
    public var appBundleIdentifier: String? { bundleOfApp }
    public func setURLParsingRegularExpression(_ p: String?) throws { if let p { _ = try NSRegularExpression(pattern: p) }; urlParsingRegularExpression = p }
    public func setConfiguration(pirServerURL: URL, pirPrivacyPassIssuerURL: URL?, pirAuthenticationToken: String, controlProviderBundleIdentifier: String) throws { (self.pirServerURL, self.pirPrivacyPassIssuerURL, self.pirAuthenticationToken, self.controlProviderBundleIdentifier) = (pirServerURL, pirPrivacyPassIssuerURL, pirAuthenticationToken, controlProviderBundleIdentifier) }
    public func loadFromPreferences() async throws { isLoaded = true }
    public func saveToPreferences() async throws { throw !isLoaded ? Error.configurationStale : pirServerURL == nil ? .configurationInvalid : .configurationInternalError }
    public func removeFromPreferences() async throws { throw !isLoaded ? Error.configurationStale : .configurationInternalError }
    public func refreshPIRParameters() async throws { throw Error.configurationInvalid }
    public func resetPIRCache() async throws { throw Error.configurationInvalid }
    public var status: Status { get async { .invalid } }
    public var lastDisconnectError: Error? { get async { nil } }
    /// Neither ever changes: nobody else sets it up, and nothing starts.
    public func handleStatusChange() -> any AsyncSequence<Status, Never> { AsyncStream<Status> { _ in } }
    public func handleConfigChange() -> any AsyncSequence<Bool, Never> { AsyncStream<Bool> { _ in } }
}

// MARK: Who signs in on a network

public final class NEHotspotEvaluationProviderConfiguration: NEAppExtensionConfiguration, @unchecked Sendable { nonisolated init<P: NEHotspotEvaluationProvider>(_ p: P) { super.init() } }
public final class NEHotspotAuthenticationProviderConfiguration: NEAppExtensionConfiguration, @unchecked Sendable { nonisolated init<P: NEHotspotAuthenticationProvider>(_ p: P) { super.init() } }
public protocol NEHotspotEvaluationProvider: AppExtension where Configuration == NEHotspotEvaluationProviderConfiguration {
    func start() async -> Bool
    func stop(reason: NEProviderStopReason) async
    func handleCommand(_ command: NEHotspotHelperCommand) async -> NEHotspotHelperResponse
    var localizedDisplayName: String { get }
}
public protocol NEHotspotAuthenticationProvider: AppExtension where Configuration == NEHotspotAuthenticationProviderConfiguration {
    func start() async -> Bool
    func stop(reason: NEProviderStopReason) async
    func handleCommand(_ command: NEHotspotHelperCommand) async -> NEHotspotHelperResponse
}
extension NEHotspotEvaluationProvider { @MainActor @preconcurrency public var configuration: NEHotspotEvaluationProviderConfiguration { NEHotspotEvaluationProviderConfiguration(self) } }
extension NEHotspotAuthenticationProvider { @MainActor @preconcurrency public var configuration: NEHotspotAuthenticationProviderConfiguration { NEHotspotAuthenticationProviderConfiguration(self) } }
public final class NEHotspotManager: @unchecked Sendable {
    public enum Error: Swift.Error { case configurationNotLoaded, configurationInvalid, internalError }
    public static let shared = NEHotspotManager()
    private init() {}
    private var isLoaded = false
    public var isEnabled = false, evaluationProviderBundleIdentifier: String?, authenticationProviderBundleIdentifier: String?, safariDomains: [String] = [], evaluatedSSIDs: [String] = []
    public func loadFromPreferences() async throws { isLoaded = true }
    public func saveToPreferences() async throws { throw !isLoaded ? Error.configurationNotLoaded : evaluationProviderBundleIdentifier == nil ? .configurationInvalid : .internalError }
    public func removeFromPreferences() async throws { throw !isLoaded ? Error.configurationNotLoaded : .internalError }
}
extension NEHotspotConfigurationManager {
    /// Nobody can hold an accessory here, so nobody can ask for its network.
    open func joinAccessoryHotspot(_ a: ASAccessory, passphrase: String, completionHandler: (@Sendable ((any Error)?) -> Void)? = nil) { lost("the network of an accessory") }
    open func joinAccessoryHotspotWithoutSecurity(_ a: ASAccessory, completionHandler: (@Sendable ((any Error)?) -> Void)? = nil) { lost("the network of an accessory") }
}

// MARK: The rest

public let NERelayClientErrorDomain = "NERelayClientErrorDomain"
@_foreign public enum NERelayManagerClientError: Int, Sendable { case none = 1, dnsFailed, serverUnreachable, serverDisconnected, certificateMissing, certificateInvalid, certificateExpired, serverCertificateInvalid, serverCertificateExpired, pvDConfigurationTruncated, other }
extension NERelayManager {
    /// No relay is in use, so none has failed.
    open func getLastClientErrors(_ seconds: TimeInterval, completionHandler f: @escaping @Sendable ([any Error]?) -> Void) { DispatchQueue.main.async { f([]) } }
    open func lastClientErrors(_ seconds: TimeInterval) async -> [any Error]? { [] }
}
/// Only ever made by a profile, and there is none.
open class NEAppProxyProviderManager: NETunnelProviderManager, @unchecked Sendable {
    override init() { super.init() }
    open class func loadAllFromPreferences(completionHandler f: @escaping @Sendable ([NEAppProxyProviderManager]?, (any Error)?) -> Void) { DispatchQueue.main.async { f([], nil) } }
}
/// The fields of a page that a filter shows in place of another
public let NEFilterProviderRemediationURLFlowURL = "NE_FLOW_URL", NEFilterProviderRemediationURLFlowURLHostname = "NE_FLOW_HOSTNAME", NEFilterProviderRemediationURLOrganization = "NE_ORGANIZATION", NEFilterProviderRemediationURLUsername = "NE_USERNAME"
extension NSMutableURLRequest {
    /// Over the network that the command speaks of: nobody is ever given one.
    public func bind(to: NEHotspotHelperCommand) { lost("a request over the network of a command") }
}
