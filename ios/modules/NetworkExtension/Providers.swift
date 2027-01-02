import Foundation
import Native
import Network

// The parts of an extension that the system starts: a tunnel, a filter, a proxy. None is started here; they are there so that an app's own can be made from them, and say `unready` for what only somebody outside of the app could do.

open class NEProvider: NSObject, @unchecked Sendable {
    public override init() {}
    open var defaultPath: NWPath? { nil }
    open func sleep(completionHandler f: @escaping @Sendable () -> Void) { f() }
    open func wake() {}
}

// MARK: Tunnels

/// What the system says of a flow. Nobody here ever gets one, and so none is written down either.
open class _OfFlow: NSObject, NSSecureCoding, NSCopying, @unchecked Sendable {
    override init() {}
    public required init?(coder c: NSCoder) { unready("\(type(of: self)) out of an archive") }
    open class var supportsSecureCoding: Bool { true }
    open func encode(with c: NSCoder) { unready("\(type(of: self)) in an archive") }
    open func copy(with z: NSZone? = nil) -> Any { self }
}
open class NEFlowMetaData: _OfFlow, @unchecked Sendable { open var sourceAppUniqueIdentifier: Data { Data() }; open var sourceAppSigningIdentifier: String { "" } }
open class NEPacket: NSObject, NSSecureCoding, NSCopying, @unchecked Sendable {
    public let data: Data, protocolFamily: sa_family_t
    public init(data d: Data, protocolFamily f: sa_family_t) { (data, protocolFamily) = (d, f) }
    open var metadata: NEFlowMetaData? { nil }
    public required init?(coder c: NSCoder) { (data, protocolFamily) = (c.decodeObject(of: NSData.self, forKey: "data") as Data? ?? Data(), sa_family_t(truncatingIfNeeded: c.decodeInteger(forKey: "protocolFamily"))) }
    open class var supportsSecureCoding: Bool { true }
    open func encode(with c: NSCoder) { c.encode(data as NSData, forKey: "data"); c.encode(Int(protocolFamily), forKey: "protocolFamily") }
    open func copy(with z: NSZone? = nil) -> Any { self }
}
open class NEPacketTunnelFlow: NSObject, @unchecked Sendable {
    override init() {}
    open func readPackets(completionHandler f: @escaping @Sendable ([Data], [NSNumber]) -> Void) { unready("packets of a tunnel") }
    open func readPacketObjects(completionHandler f: @escaping @Sendable ([NEPacket]) -> Void) { unready("packets of a tunnel") }
    @discardableResult open func writePackets(_ p: [Data], withProtocols n: [NSNumber]) -> Bool { unready("packets of a tunnel") }
    @discardableResult open func writePacketObjects(_ p: [NEPacket]) -> Bool { unready("packets of a tunnel") }
}
open class NETunnelProvider: NEProvider, @unchecked Sendable {
    open var protocolConfiguration: NEVPNProtocol { NEVPNProtocol() }
    open var routingMethod: NETunnelProviderRoutingMethod { .destinationIP }
    open var appRules: [NEAppRule]? { nil }
    open var reasserting = false
    open func handleAppMessage(_ d: Data, completionHandler f: (@Sendable (Data?) -> Void)? = nil) { f?(nil) }
    open func setTunnelNetworkSettings(_ s: NETunnelNetworkSettings?, completionHandler f: (@Sendable ((any Error)?) -> Void)? = nil) { unready("a tunnel's net") }
    open func setTunnelNetworkSettings(_ s: NETunnelNetworkSettings?) async throws { unready("a tunnel's net") }
}
open class NEPacketTunnelProvider: NETunnelProvider, @unchecked Sendable {
    public let packetFlow = NEPacketTunnelFlow()
    open var virtualInterface: NWInterface? { nil }
    open func startTunnel(options: [String: NSObject]? = nil, completionHandler f: @escaping @Sendable ((any Error)?) -> Void) { f(nil) }
    open func stopTunnel(with r: NEProviderStopReason, completionHandler f: @escaping @Sendable () -> Void) { f() }
    open func cancelTunnelWithError(_ e: (any Error)?) { unready("a tunnel that ends itself") }
}

// MARK: Proxies

public let NEAppProxyErrorDomain = "NEAppProxyErrorDomain"
public struct NEAppProxyFlowError: _BridgedStoredNSError, @unchecked Sendable {
    public let _nsError: NSError
    public init(_nsError e: NSError) { _nsError = e }
    public static var errorDomain: String { NEAppProxyErrorDomain }
    @_foreign("NEAppProxyFlowError") public enum Code: Int, Sendable, _ErrorCodeProtocol { public typealias _ErrorType = NEAppProxyFlowError; case notConnected = 1, peerReset, hostUnreachable, invalidArgument, aborted, refused, timedOut, `internal`, datagramTooLarge, readAlreadyPending }
}
open class NEAppProxyFlow: NSObject, @unchecked Sendable {
    override init() {}
    open var metaData: NEFlowMetaData { NEFlowMetaData() }
    open var remoteHostname: String? { nil }
    open var isBound: Bool { false }
    open func open(withLocalFlowEndpoint e: NWEndpoint?, completionHandler f: @escaping ((any Error)?) -> Void) { unready("flows of a proxy") }
    open func open(withLocalFlowEndpoint e: NWEndpoint?) async throws { unready("flows of a proxy") }
    open func closeReadWithError(_ e: (any Error)?) {}
    open func closeWriteWithError(_ e: (any Error)?) {}
    open func setMetadata(on: NWParameters) { unready("flows of a proxy") }
    open var networkInterface: nw_interface_t?
}
open class NEAppProxyTCPFlow: NEAppProxyFlow, @unchecked Sendable {
    open var remoteFlowEndpoint: NWEndpoint { unready("flows of a proxy") }
    open func readData(completionHandler f: @escaping (Data?, (any Error)?) -> Void) { unready("flows of a proxy") }
    open func write(_ d: Data, withCompletionHandler f: @escaping @Sendable ((any Error)?) -> Void) { unready("flows of a proxy") }
}
open class NEAppProxyUDPFlow: NEAppProxyFlow, @unchecked Sendable {
    open var localFlowEndpoint: NWEndpoint? { nil }
    open func readDatagrams(completionHandler f: @escaping ([(Data, NWEndpoint)]?, (any Error)?) -> Void) { unready("flows of a proxy") }
    open func readDatagrams() async -> ([(Data, NWEndpoint)]?, (any Error)?) { unready("flows of a proxy") }
    open func writeDatagrams(_ d: [(Data, NWEndpoint)]) async throws { unready("flows of a proxy") }
    open func writeDatagrams(_ d: [(Data, NWEndpoint)], completionHandler f: @escaping ((any Error)?) -> Void) { unready("flows of a proxy") }
}
public protocol NEAppProxyUDPFlowHandling { func handleNewUDPFlow(_ flow: NEAppProxyUDPFlow, initialRemoteFlowEndpoint remoteEndpoint: NWEndpoint) -> Bool }
open class NEAppProxyProvider: NETunnelProvider, @unchecked Sendable {
    open func startProxy(options: [String: Any]? = nil, completionHandler f: @escaping @Sendable ((any Error)?) -> Void) { f(nil) }
    open func stopProxy(with r: NEProviderStopReason, completionHandler f: @escaping @Sendable () -> Void) { f() }
    open func cancelProxyWithError(_ e: (any Error)?) { unready("a proxy that ends itself") }
    open func handleNewFlow(_ flow: NEAppProxyFlow) -> Bool { false }
}
open class NEDNSProxyProvider: NEProvider, @unchecked Sendable {
    open var systemDNSSettings: [NEDNSSettings]? { nil }
    open func startProxy(options: [String: Any]? = nil, completionHandler f: @escaping @Sendable ((any Error)?) -> Void) { f(nil) }
    open func stopProxy(with r: NEProviderStopReason, completionHandler f: @escaping @Sendable () -> Void) { f() }
    open func cancelProxyWithError(_ e: (any Error)?) { unready("a proxy that ends itself") }
    open func handleNewFlow(_ flow: NEAppProxyFlow) -> Bool { false }
}

// MARK: Filters

open class NEFilterFlow: _OfFlow, @unchecked Sendable {
    public let identifier = UUID()
    open var url: URL? { nil }
    open var direction: NETrafficDirection { .any }
    open var sourceAppUniqueIdentifier: Data? { nil }
    open var sourceAppIdentifier: String? { nil }
    open var sourceAppVersion: String? { nil }
}
open class NEFilterBrowserFlow: NEFilterFlow, @unchecked Sendable { open var request: URLRequest? { nil }; open var response: URLResponse? { nil }; open var parentURL: URL? { nil } }
open class NEFilterSocketFlow: NEFilterFlow, @unchecked Sendable {
    open var remoteFlowEndpoint: NWEndpoint? { nil }
    open var localFlowEndpoint: NWEndpoint? { nil }
    open var remoteHostname: String? { nil }
    open var socketFamily: Int32 { 0 }
    open var socketType: Int32 { 0 }
    open var socketProtocol: Int32 { 0 }
}
/// What is done with a flow: a word and what goes with it
open class NEFilterVerdict: _Parts, @unchecked Sendable { open var shouldReport: Bool { get { self["shouldReport", false] } set { self["shouldReport"] = newValue } } }
open class NEFilterNewFlowVerdict: NEFilterVerdict, @unchecked Sendable {
    open class func allow() -> NEFilterNewFlowVerdict { .init(["verdict": "allow"]) }
    open class func drop() -> NEFilterNewFlowVerdict { .init(["verdict": "drop"]) }
    open class func needRules() -> NEFilterNewFlowVerdict { .init(["verdict": "rules"]) }
    open class func filterDataVerdict(withFilterInbound i: Bool, peekInboundBytes a: Int, filterOutbound o: Bool, peekOutboundBytes b: Int) -> NEFilterNewFlowVerdict { .init(["verdict": "data", "in": i, "peekIn": a, "out": o, "peekOut": b]) }
    open class func remediateVerdict(withRemediationURLMapKey u: String, remediationButtonTextMapKey t: String) -> NEFilterNewFlowVerdict { .init(["verdict": "remediate", "url": u, "text": t]) }
    open class func urlAppendStringVerdict(withMapKey k: String) -> NEFilterNewFlowVerdict { .init(["verdict": "append", "key": k]) }
}
open class NEFilterDataVerdict: NEFilterVerdict, @unchecked Sendable {
    public init(passBytes p: Int, peekBytes k: Int) { super.init(["verdict": "pass", "pass": p, "peek": k]) }
    override init(_ p: [String: Any]) { super.init(p) }
    public required init(_parts p: [String: Any]) { super.init(p) }
    public required init?(coder c: NSCoder) { super.init(coder: c) }
    open class func allow() -> NEFilterDataVerdict { .init(["verdict": "allow"]) }
    open class func drop() -> NEFilterDataVerdict { .init(["verdict": "drop"]) }
    open class func needRules() -> NEFilterDataVerdict { .init(["verdict": "rules"]) }
    open class func remediateVerdict(withRemediationURLMapKey u: String?, remediationButtonTextMapKey t: String?) -> NEFilterDataVerdict { .init(["verdict": "remediate", "url": u ?? "", "text": t ?? ""]) }
}
open class NEFilterRemediationVerdict: NEFilterVerdict, @unchecked Sendable {
    open class func allow() -> NEFilterRemediationVerdict { .init(["verdict": "allow"]) }
    open class func drop() -> NEFilterRemediationVerdict { .init(["verdict": "drop"]) }
    open class func needRules() -> NEFilterRemediationVerdict { .init(["verdict": "rules"]) }
}
open class NEFilterControlVerdict: NEFilterNewFlowVerdict, @unchecked Sendable {
    open class func allow(withUpdateRules u: Bool) -> NEFilterControlVerdict { .init(["verdict": "allow", "update": u]) }
    open class func drop(withUpdateRules u: Bool) -> NEFilterControlVerdict { .init(["verdict": "drop", "update": u]) }
    open class func updateRules() -> NEFilterControlVerdict { .init(["verdict": "update"]) }
}
open class NEFilterReport: _OfFlow, @unchecked Sendable {
    @_foreign("NEFilterReportEvent") public enum Event: Int, Sendable { case newFlow = 1, dataDecision, flowClosed; @available(iOS, unavailable) case statistics }
    open var flow: NEFilterFlow? { nil }
    open var action: NEFilterAction { .invalid }
    open var event: Event { .newFlow }
    open var bytesInboundCount: Int { 0 }
    open var bytesOutboundCount: Int { 0 }
}
open class NEFilterProvider: NEProvider, @unchecked Sendable {
    open var filterConfiguration: NEFilterProviderConfiguration { NEFilterProviderConfiguration() }
    open func startFilter(completionHandler f: @escaping @Sendable ((any Error)?) -> Void) { f(nil) }
    open func stopFilter(with r: NEProviderStopReason, completionHandler f: @escaping @Sendable () -> Void) { f() }
    open func handle(_ r: NEFilterReport) {}
}
open class NEFilterDataProvider: NEFilterProvider, @unchecked Sendable {
    open func handleNewFlow(_ f: NEFilterFlow) -> NEFilterNewFlowVerdict { .drop() }
    open func handleInboundData(from f: NEFilterFlow, readBytesStartOffset o: Int, readBytes b: Data) -> NEFilterDataVerdict { .drop() }
    open func handleOutboundData(from f: NEFilterFlow, readBytesStartOffset o: Int, readBytes b: Data) -> NEFilterDataVerdict { .drop() }
    open func handleInboundDataComplete(for f: NEFilterFlow) -> NEFilterDataVerdict { .drop() }
    open func handleOutboundDataComplete(for f: NEFilterFlow) -> NEFilterDataVerdict { .drop() }
    open func handleRemediation(for f: NEFilterFlow) -> NEFilterRemediationVerdict { .drop() }
    open func handleRulesChanged() {}
}
open class NEFilterControlProvider: NEFilterProvider, @unchecked Sendable {
    open var remediationMap: [String: [String: NSObject]]?, urlAppendStringMap: [String: String]?
    open func handleNewFlow(_ f: NEFilterFlow, completionHandler g: @escaping @Sendable (NEFilterControlVerdict) -> Void) { g(.drop(withUpdateRules: false)) }
    open func handleRemediation(for f: NEFilterFlow, completionHandler g: @escaping @Sendable (NEFilterControlVerdict) -> Void) { g(.drop(withUpdateRules: false)) }
    open func notifyRulesChanged() { unready("rules of a filter that changed") }
}

// MARK: Calls

open class NEAppPushProvider: NEProvider, @unchecked Sendable {
    open var providerConfiguration: [String: Any]? { nil }
    open func start() {}
    open func stop(with r: NEProviderStopReason, completionHandler f: @escaping @Sendable () -> Void) { f() }
    open func handleTimerEvent() {}
    open func unmatchEthernet() {}
    open func reportIncomingCall(userInfo: [AnyHashable: Any] = [:]) { unready("calls of a network without the internet") }
    open func reportPushToTalkMessage(userInfo: [AnyHashable: Any] = [:]) { unready("calls of a network without the internet") }
}
