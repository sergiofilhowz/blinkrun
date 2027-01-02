@_exported import Foundation
import Native

// Endpoints, addresses, what a connection is to be like, and the state of the network. Connections and listeners are in Connection.swift.

public protocol IPAddress: Sendable { var rawValue: Data { get }; init?(_ data: Data, _ interface: NWInterface?); init?(_ string: String); var interface: NWInterface? { get }; var isLoopback: Bool { get }; var isLinkLocal: Bool { get }; var isMulticast: Bool { get } }
public struct IPv4Address: IPAddress, Hashable, CustomDebugStringConvertible {
    public let rawValue: Data, interface: NWInterface?
    /// As C reads one: `1.2.3` is `1.2.0.3`.
    public init?(_ s: String) { var a = in_addr(); let p = NWInterface.cut(s); guard p.0.first?.isNumber ?? false, inet_aton(p.0, &a) == 1 else { return nil }; (rawValue, interface) = (withUnsafeBytes(of: &a) { Data($0) }, p.1) }
    public init?(_ d: Data, _ i: NWInterface? = nil) { guard d.count == 4 else { return nil }; (rawValue, interface) = (d, i) }
    public static let any = Self("0.0.0.0")!, loopback = Self("127.0.0.1")!, broadcast = Self("255.255.255.255")!, allHostsGroup = Self("224.0.0.1")!, allRoutersGroup = Self("224.0.0.2")!, allReportsGroup = Self("224.0.0.22")!, mdnsGroup = Self("224.0.0.251")!
    public var isLoopback: Bool { rawValue.first == 127 }
    public var isLinkLocal: Bool { rawValue.prefix(2) == Data([169, 254]) }
    public var isMulticast: Bool { (224...239).contains(rawValue[rawValue.startIndex]) }
    public var debugDescription: String { rawValue.map(String.init).joined(separator: ".") + (interface.map { "%\($0)" } ?? "") }
}
public struct IPv6Address: IPAddress, Hashable, CustomDebugStringConvertible {
    public enum Scope: UInt8, Sendable { case nodeLocal = 1, linkLocal, siteLocal = 5, organizationLocal = 8, global = 14 }
    public let rawValue: Data, interface: NWInterface?
    public init?(_ s: String) { var a = in6_addr(); let p = NWInterface.cut(s); guard inet_pton(AF_INET6, p.0, &a) == 1 else { return nil }; (rawValue, interface) = (withUnsafeBytes(of: &a) { Data($0) }, p.1) }
    public init?(_ d: Data, _ i: NWInterface? = nil) { guard d.count == 16 else { return nil }; (rawValue, interface) = (d, i) }
    public static let any = Self("::")!, loopback = Self("::1")!, broadcast = Self("ff02::1")!, nodeLocalNodes = Self("ff01::1")!, linkLocalNodes = Self("ff02::1")!, linkLocalRouters = Self("ff02::2")!
    public var isLoopback: Bool { rawValue == Self.loopback.rawValue }
    public var isAny: Bool { rawValue == Self.any.rawValue }
    public var isLinkLocal: Bool { rawValue[rawValue.startIndex] == 0xFE && rawValue[rawValue.startIndex + 1] & 0xC0 == 0x80 }
    public var isUniqueLocal: Bool { rawValue[rawValue.startIndex] & 0xFE == 0xFC }
    public var isMulticast: Bool { rawValue.first == 0xFF }
    public var multicastScope: Scope? { isMulticast ? Scope(rawValue: rawValue[rawValue.startIndex + 1] & 15) : nil }
    public var is6to4: Bool { rawValue.prefix(2) == Data([0x20, 2]) }
    /// (So it is written.) `::` and `::1` aren't.
    public var isIPv4Compatabile: Bool { rawValue.prefix(12) == Data(repeating: 0, count: 12) && rawValue.suffix(4) != Data([0, 0, 0, 0]) && rawValue.suffix(4) != Data([0, 0, 0, 1]) }
    public var isIPv4Mapped: Bool { rawValue.prefix(12) == Data(repeating: 0, count: 10) + Data([0xFF, 0xFF]) }
    public var asIPv4: IPv4Address? { isIPv4Mapped ? IPv4Address(Data(rawValue.suffix(4)), interface) : nil }
    public var debugDescription: String { var b = [CChar](repeating: 0, count: Int(INET6_ADDRSTRLEN)); _ = rawValue.withUnsafeBytes { inet_ntop(AF_INET6, $0.baseAddress, &b, socklen_t(b.count)) }; return String(cString: b) + (interface.map { "%\($0)" } ?? "") }
}
public enum NWEndpoint: Hashable, Sendable, CustomDebugStringConvertible {
    public enum Host: Hashable, Sendable, ExpressibleByStringLiteral, CustomDebugStringConvertible {
        case name(String, NWInterface?), ipv4(IPv4Address), ipv6(IPv6Address)
        public init(_ s: String) { self = IPv4Address(s).map { .ipv4($0) } ?? IPv6Address(s).map { a in a.asIPv4.map { .ipv4($0) } ?? .ipv6(a) } ?? .name(s, nil) }
        public init(stringLiteral s: String) { self.init(s) }
        /// On this machine, whatever the network is like
        var isNear: Bool { switch self { case .name(let n, _): n == "localhost"; case .ipv4(let a): a.isLoopback; case .ipv6(let a): a.isLoopback } }
        public var interface: NWInterface? { switch self { case .name(_, let i): i; case .ipv4(let a): a.interface; case .ipv6(let a): a.interface } }
        public var debugDescription: String { switch self { case .name(let s, let i): s + (i.map { "%\($0)" } ?? ""); case .ipv4(let a): "\(a)"; case .ipv6(let a): "\(a)" } }
    }
    public struct Port: Hashable, Sendable, RawRepresentable, ExpressibleByIntegerLiteral, CustomDebugStringConvertible {
        public let rawValue: UInt16
        public init?(rawValue: UInt16) { self.rawValue = rawValue }
        public init(integerLiteral v: UInt16) { rawValue = v }
        public init?(_ s: String) { guard let n = UInt16(s) else { return nil }; rawValue = n }
        public static let any: Self = 0, ssh: Self = 22, smtp: Self = 25, http: Self = 80, pop: Self = 110, imap: Self = 143, https: Self = 443, imaps: Self = 993, socks: Self = 1080
        public var debugDescription: String { "\(rawValue)" }
    }
    case hostPort(host: Host, port: Port), service(name: String, type: String, domain: String, interface: NWInterface?), unix(path: String), url(URL), opaque(nw_endpoint_t)
    /// What an endpoint of C is
    var plain: NWEndpoint { if case .opaque(let e) = self { (e as! CEndpoint).v.plain } else { self } }
    public static func == (a: NWEndpoint, b: NWEndpoint) -> Bool {
        switch (a, b) {
        case (.hostPort(let h, let p), .hostPort(let k, let q)): h == k && p == q
        case (.service(let n, let t, let d, let i), .service(let m, let u, let e, let j)): n == m && t == u && d == e && i == j
        case (.unix(let p), .unix(let q)): p == q
        case (.url(let u), .url(let v)): u == v
        case (.opaque, .opaque): a.plain == b.plain
        default: false
        }
    }
    public func hash(into h: inout Hasher) {
        switch self {
        case .hostPort(let n, let p): h.combine(0); h.combine(n); h.combine(p)
        case .service(let n, let t, let d, let i): h.combine(1); h.combine(n); h.combine(t); h.combine(d); h.combine(i)
        case .unix(let p): h.combine(2); h.combine(p)
        case .url(let u): h.combine(3); h.combine(u)
        case .opaque: h.combine(4); h.combine(plain)
        }
    }
    /// The same place at another port; what hasn't one stays as it is.
    @available(iOS 26.4, *) public init?(copying e: NWEndpoint, newPort p: Port) {
        switch e.plain {
        case .hostPort(let h, _): self = .hostPort(host: h, port: p)
        case .url(let u) where u.host != nil: var c = URLComponents(url: u, resolvingAgainstBaseURL: true)!; c.port = Int(p.rawValue); self = .url(c.url!)
        default: self = e
        }
    }
    /// An endpoint only says where something is; what is said of a service comes with a browser's result.
    public var txtRecord: NWTXTRecord? { nil }
    public var interface: NWInterface? { switch plain { case .hostPort(let h, _): h.interface; case .service(_, _, _, let i): i; default: nil } }
    /// As names are written for the net: with a `\` before what isn't plain in the name of the service, and a dot at the end of a domain
    private static func named(_ n: String, _ t: String, _ d: String) -> String {
        let name = n.utf8.map { b in b == 46 || b == 92 ? "\\" + String(UnicodeScalar(b)) : b > 32 ? String(decoding: [b], as: UTF8.self) : "\\" + String(format: "%03d", b) }.joined()
        return name + "." + (t.hasSuffix(".") ? String(t.dropLast()) : t) + (d.isEmpty ? "" : "." + d + (d.hasSuffix(".") ? "" : "."))
    }
    public var debugDescription: String {
        switch self {
        case .hostPort(.ipv6(let a), let p): "\(a).\(p)"
        case .hostPort(let h, let p): "\(h):\(p)"
        case .service(let n, let t, let d, let i): NWEndpoint.named(n, t, d) + (i.map { "%\($0)" } ?? "")
        case .unix(let p): p
        case .url(let u): u.absoluteString
        case .opaque: plain.debugDescription
        }
    }
}
public struct NWInterface: Hashable, Sendable, CustomDebugStringConvertible {
    public enum InterfaceType: Sendable, Hashable { case other, wifi, cellular, wiredEthernet, loopback }
    public enum RadioType: Sendable {
        public enum WiFi: Sendable { case a, b, g, n, ac, ax }
        public enum Cellular: Sendable { public enum NewRadio5GVariant: Sendable { case sub6GHz, mmWave }; case lte, dualConnectivity5G(NewRadio5GVariant), standalone5G(NewRadio5GVariant), wcdma, gsm, cdma, evdo }
        case wifi(WiFi), cell(Cellular)
    }
    public let type: InterfaceType, name: String, index: Int
    public var debugDescription: String { name }
    static let loopback = NWInterface(type: .loopback, name: "lo0", index: 1)
    /// An address, and the interface after its `%`
    fileprivate static func cut(_ s: String) -> (String, NWInterface?) {
        guard let i = s.firstIndex(of: "%") else { return (s, nil) }
        let n = String(s[s.index(after: i)...])
        return (String(s[..<i]), ([loopback] + NWPathMonitor.network.availableInterfaces).first { $0.name == n } ?? NWInterface(type: .other, name: n, index: 0))
    }
}
public struct NWPath: Hashable, Sendable, CustomDebugStringConvertible {
    public enum Status: Sendable { case satisfied, unsatisfied, requiresConnection }
    public enum LinkQuality: Sendable { case unknown, minimal, moderate, good }
    public enum UnsatisfiedReason: Sendable { case notAvailable, cellularDenied, wifiDenied, localNetworkDenied, vpnInactive }
    public let status: Status, availableInterfaces: [NWInterface], isExpensive: Bool, isConstrained: Bool
    public internal(set) var localEndpoint: NWEndpoint?, remoteEndpoint: NWEndpoint?, unsatisfiedReason = UnsatisfiedReason.notAvailable
    /// Why it isn't satisfied, when that is for what was asked and not for the network
    var refusal: String?, isNone = false
    private var isReal: Bool { status == .satisfied && availableInterfaces.first?.type != .loopback }
    public var supportsIPv4: Bool { isReal }
    public var supportsIPv6: Bool { isReal }
    public var supportsDNS: Bool { isReal }
    public var gateways: [NWEndpoint] { [] }
    public var isUltraConstrained: Bool { false }
    public var linkQuality: LinkQuality { .unknown }
    public func usesInterfaceType(_ t: NWInterface.InterfaceType) -> Bool { availableInterfaces.first?.type == t }
    public init(status: Status, interfaces: [NWInterface.InterfaceType] = [.wifi], isExpensive: Bool = false, isConstrained: Bool = false) { (self.status, self.isExpensive, self.isConstrained) = (status, isExpensive, isConstrained); availableInterfaces = status == .satisfied ? interfaces.enumerated().map { $1 == .loopback ? .loopback : NWInterface(type: $1, name: [.wifi: "en0", .cellular: "pdp_ip0", .wiredEthernet: "en1"][$1] ?? "utun0", index: $0 + 2) } : [] }
    private init(_ p: NWPath, _ why: String) { (status, availableInterfaces, isExpensive, isConstrained, refusal) = (.unsatisfied, p.availableInterfaces, p.isExpensive, p.isConstrained, why) }
    func but(_ why: String) -> NWPath { NWPath(self, why) }
    var refused: NWPath { var p = but("No network route"); p.refusal = nil; return p }
    static let loopback = NWPath(status: .satisfied, interfaces: [.loopback])
    static let none: NWPath = { var p = NWPath(status: .unsatisfied); p.isNone = true; return p }()
    public var debugDescription: String {
        if isNone { return "none" }
        var all = [status == .satisfied ? "satisfied (Path is satisfied)" : status == .unsatisfied ? "unsatisfied (\(refusal ?? "No network route"))" : "requiresConnection"]
        if let i = availableInterfaces.first { all.append("interface: \(i)\(i.type == .wifi ? "[802.11]" : "")") }
        if isReal { all += ["ipv4", "ipv6", "dns"] }
        if isExpensive { all.append("expensive") }
        if isConstrained { all.append("constrained") }
        switch availableInterfaces.first?.type { case .wifi: all.append("uses wifi"); case .cellular: all.append("uses cell"); case .wiredEthernet: all.append("uses wired"); default: break }
        return all.joined(separator: ", ")
    }
    public static func == (a: NWPath, b: NWPath) -> Bool { a.status == b.status && a.availableInterfaces == b.availableInterfaces && a.isExpensive == b.isExpensive && a.isConstrained == b.isConstrained && a.localEndpoint == b.localEndpoint && a.remoteEndpoint == b.remoteEndpoint }
    public func hash(into h: inout Hasher) { h.combine(status); h.combine(availableInterfaces); h.combine(remoteEndpoint) }
}
public final class NWPathMonitor: AsyncSequence, CustomDebugStringConvertible, @unchecked Sendable {
    /// The network of the simulated phone: on Wi-Fi, until a test says otherwise; none where the program was begun without one.
    nonisolated(unsafe) private static var now = NWPath(status: _isOffline ? .unsatisfied : .satisfied), all: [ObjectIdentifier: NWPathMonitor] = [:]
    public static var network: NWPath {
        get { now }
        set { now = newValue; for m in all.values { m.tell() }; if newValue.status == .satisfied { NWConnection.networkIsBack(); NWConnectionGroup.networkIsBack() } }
    }
    public private(set) var queue: DispatchQueue?
    public var pathUpdateHandler: (@Sendable (NWPath) -> Void)?
    private var wanted: NWInterface.InterfaceType?
    private(set) var refused: [NWInterface.InterfaceType] = []
    public init() {}
    public init(requiredInterfaceType t: NWInterface.InterfaceType) { wanted = t }
    public init(prohibitedInterfaceTypes t: [NWInterface.InterfaceType]) { refused = t }
    public var debugDescription: String { "[NWPathMonitor \(currentPath)]" }
    private func seen(_ p: NWPath) -> NWPath {
        guard p.status == .satisfied, let t = p.availableInterfaces.first?.type else { return p }
        if let wanted, wanted != t { return p.but("Interface type \(wanted) is required by parameters") }
        return refused.contains(t) ? p.but("Interface type '\(t)' is prohibited by parameters") : p
    }
    public var currentPath: NWPath { queue == nil ? .none : seen(Self.network) }
    private func tell() { let p = seen(Self.network); queue?.async { if self.queue != nil { self.pathUpdateHandler?(p) } } }
    public func start(queue q: DispatchQueue) { guard queue == nil else { return }; queue = q; Self.all[ObjectIdentifier(self)] = self; tell() }
    public func cancel() { Self.all[ObjectIdentifier(self)] = nil; queue = nil }

    public struct Iterator: AsyncIteratorProtocol {
        var inner: AsyncStream<NWPath>.Iterator
        public mutating func next() async -> NWPath? { await inner.next() }
    }
    public func makeAsyncIterator() -> Iterator {
        Iterator(inner: AsyncStream { k in
            self.pathUpdateHandler = { k.yield($0) }
            k.onTermination = { _ in self.cancel() }
            self.start(queue: DispatchQueue(label: "NWPathMonitor"))
        }.makeAsyncIterator())
    }
}

// The errors of DNS, which apps compare with by these names
public typealias DNSServiceErrorType = Int32
public let kDNSServiceErr_NoError = 0
public let kDNSServiceErr_Unknown = -65537, kDNSServiceErr_NoSuchName = -65538, kDNSServiceErr_NoMemory = -65539, kDNSServiceErr_BadParam = -65540, kDNSServiceErr_BadReference = -65541
public let kDNSServiceErr_BadState = -65542, kDNSServiceErr_BadFlags = -65543, kDNSServiceErr_Unsupported = -65544, kDNSServiceErr_NotInitialized = -65545, kDNSServiceErr_AlreadyRegistered = -65547
public let kDNSServiceErr_NameConflict = -65548, kDNSServiceErr_Invalid = -65549, kDNSServiceErr_Firewall = -65550, kDNSServiceErr_Incompatible = -65551, kDNSServiceErr_BadInterfaceIndex = -65552
public let kDNSServiceErr_Refused = -65553, kDNSServiceErr_NoSuchRecord = -65554, kDNSServiceErr_NoAuth = -65555, kDNSServiceErr_NoSuchKey = -65556, kDNSServiceErr_NATTraversal = -65557
public let kDNSServiceErr_DoubleNAT = -65558, kDNSServiceErr_BadTime = -65559, kDNSServiceErr_BadSig = -65560, kDNSServiceErr_BadKey = -65561, kDNSServiceErr_Transient = -65562
public let kDNSServiceErr_ServiceNotRunning = -65563, kDNSServiceErr_NATPortMappingUnsupported = -65564, kDNSServiceErr_NATPortMappingDisabled = -65565, kDNSServiceErr_NoRouter = -65566, kDNSServiceErr_PollingMode = -65567
public let kDNSServiceErr_Timeout = -65568, kDNSServiceErr_DefunctConnection = -65569, kDNSServiceErr_PolicyDenied = -65570, kDNSServiceErr_NotPermitted = -65571

public enum NWError: Error, Equatable, Sendable { case posix(POSIXErrorCode), dns(DNSServiceErrorType), tls(OSStatus), wifiAware(Int32) }
extension NWError: CustomNSError, CustomDebugStringConvertible {
    private static let names: [Int32: String] = [-65571: "NotPermitted", -65570: "PolicyDenied", -65569: "DefunctConnection", -65568: "Timeout", -65567: "PollingMode", -65566: "NoRouter", -65565: "NATPortMappingDisabled", -65564: "NATPortMappingUnsupported", -65563: "ServiceNotRunning", -65562: "Transient", -65561: "BadKey", -65560: "BadSig", -65559: "BadTime", -65558: "DoubleNAT", -65557: "NATTraversal", -65556: "NoSuchKey", -65555: "NoAuth", -65554: "NoSuchRecord", -65553: "Refused", -65552: "BadInterfaceIndex", -65551: "Incompatible", -65550: "Firewall", -65549: "Invalid", -65548: "NameConflict", -65547: "AlreadyRegistered", -65545: "NotInitialized", -65544: "Unsupported", -65543: "BadFlags", -65542: "BadState", -65541: "BadReference", -65540: "BadParam", -65539: "NoMemory", -65538: "NoSuchName", -65537: "Unknown"]
    private var words: String {
        switch self {
        case .posix(let c): String(cString: strerror(c.rawValue))
        case .dns(let c): NWError.names[c] ?? "<INVALID ERROR CODE>"
        case .tls(let c): SecCopyErrorMessageString(c, nil)! as String
        case .wifiAware(let c): unready("an error of Wi-Fi Aware, \(c)")
        }
    }
    public static var errorDomain: String { "Network.NWError" }
    public var errorCode: Int { switch self { case .posix(let c): Int(c.rawValue); case .dns(let c): Int(c); case .tls(let c): Int(c); case .wifiAware(let c): Int(c) } }
    public var errorUserInfo: [String: Any] { ["NSDescription": words] }
    public var debugDescription: String { if case .posix(let c) = self { return "POSIXErrorCode(rawValue: \(c.rawValue)): \(words)" }; return "\(errorCode): \(words)" }
}

// MARK: Protocols

open class NWProtocolOptions: @unchecked Sendable { init() {} }
open class NWProtocolMetadata: @unchecked Sendable { init() {} }
public class NWProtocolDefinition: Equatable, CustomDebugStringConvertible, @unchecked Sendable { public let name: String; init(_ n: String) { name = n }; public static func == (a: NWProtocolDefinition, b: NWProtocolDefinition) -> Bool { a === b }; public var debugDescription: String { name } }
open class NWProtocol { init() {} }
public class NWProtocolTCP: NWProtocol {
    public static let definition = NWProtocolDefinition("tcp")
    public class Options: NWProtocolOptions, @unchecked Sendable {
        public enum MultipathForceVersion: Sendable { case unspecified, version0, version1 }
        public var noDelay = false, noPush = false, noOptions = false, enableKeepalive = false, keepaliveCount = 0, keepaliveIdle = 0, keepaliveInterval = 0, maximumSegmentSize = 0, connectionTimeout = 0, persistTimeout = 0, connectionDropTime = 0, retransmitFinDrop = false, disableAckStretching = false, enableFastOpen = false, disableECN = false, multipathForceVersion = MultipathForceVersion.unspecified
        public override init() {}
    }
    public class Metadata: NWProtocolMetadata, @unchecked Sendable { private let file: () -> Int32; init(_ f: @escaping () -> Int32) { file = f }
        public func setMaximumPacingRateBytesPerSecond(_ most: UInt64?) { var n = most ?? .max; _ = _setOption(file(), 1, 47, &n, 8) }
        public var availableReceiveBuffer: UInt32 { size(4) }; public var availableSendBuffer: UInt32 { size(7) }
        private func size(_ n: Int32) -> UInt32 { var v: Int32 = 0, k = socklen_t(4); return getsockopt(file(), SOL_SOCKET, n == 4 ? Int32(SO_RCVBUF) : Int32(SO_SNDBUF), &v, &k) == 0 ? UInt32(v) : 0 }
    }
}
public class NWProtocolUDP: NWProtocol {
    public static let definition = NWProtocolDefinition("udp")
    public class Options: NWProtocolOptions, @unchecked Sendable { public var preferNoChecksum = false; public override init() {} }
    public class Metadata: NWProtocolMetadata, @unchecked Sendable { public override init() {} }
}
public class NWProtocolIP: NWProtocol {
    public static let definition = NWProtocolDefinition("ip")
    public enum ECN: Sendable { case nonECT, ect0, ect1, ce }
    public class Options: NWProtocolOptions, @unchecked Sendable {
        public enum Version: Sendable { case any, v4, v6 }
        public enum AddressPreference: Sendable { case `default`, temporary, stable }
        public var version = Version.any, hopLimit: UInt8 = 0, useMinimumMTU = false, disableFragmentation = false, shouldCalculateReceiveTime = false, localAddressPreference = AddressPreference.default, disableMulticastLoopback = false
    }
    public class Metadata: NWProtocolMetadata, @unchecked Sendable { public var ecn = ECN.nonECT, serviceClass = NWParameters.ServiceClass.bestEffort, receiveTime: UInt64 = 0; public override init() {}
        public func ecn(_ e: ECN) -> Self { ecn = e; return self }
        public func serviceClass(_ c: NWParameters.ServiceClass) -> Self { serviceClass = c; return self }
    }
}
public class NWProtocolWebSocket: NWProtocol {
    public static let definition = NWProtocolDefinition("WebSocket")
    public enum Version: Sendable { case version13 }
    public enum Opcode: Int, Sendable { case cont, text, binary, close = 8, ping, pong }
    public enum CloseCode: Equatable, Sendable {
        public enum Defined: UInt16, Sendable { case normalClosure = 1000, goingAway, protocolError, unsupportedData, noStatusReceived = 1005, abnormalClosure, invalidFramePayloadData, policyViolation, messageTooBig, mandatoryExtension, internalServerError, tlsHandshake = 1015 }
        case protocolCode(Defined), applicationCode(UInt16), privateCode(UInt16)
        public init(rawValue n: UInt16) throws { self.init(n) }
        init(_ n: UInt16) { self = Defined(rawValue: n).map { .protocolCode($0) } ?? (n < 4000 ? .applicationCode(n) : .privateCode(n)) }
        var number: UInt16 { switch self { case .protocolCode(let k): k.rawValue; case .applicationCode(let k), .privateCode(let k): k } }
    }
    public struct Response: Sendable {
        public enum Status: Sendable { case accept, reject }
        public let status: Status, subprotocol: String?, additionalHeaders: [(name: String, value: String)]?
        public init(status: Status, subprotocol: String?, additionalHeaders: [(name: String, value: String)]? = nil) { (self.status, self.subprotocol, self.additionalHeaders) = (status, subprotocol, additionalHeaders) }
    }
    public class Options: NWProtocolOptions, @unchecked Sendable {
        public var autoReplyPing = false, maximumMessageSize = 0, skipHandshake = false
        var protocols: [String] = [], headers: [(name: String, value: String)] = [], judge: (DispatchQueue, @Sendable ([String], [(name: String, value: String)]) -> Response)?
        public init(_ v: Version = .version13) {}
        public func setSubprotocols(_ p: [String]) { protocols = p }
        public func setAdditionalHeaders(_ h: [(name: String, value: String)]) { headers = h }
        public func setClientRequestHandler(_ q: DispatchQueue, handler h: @escaping @Sendable (_ subprotocols: [String], _ additionalHeaders: [(name: String, value: String)]) -> Response) { judge = (q, h) }
    }
    public class Metadata: NWProtocolMetadata, @unchecked Sendable {
        public let opcode: Opcode
        public var closeCode = CloseCode.protocolCode(.noStatusReceived)
        public internal(set) var selectedSubprotocol: String?, additionalServerHeaders: [(String, String)]?
        /// Who waits for the answer to it: one that has none by the time this goes hears that none comes.
        fileprivate(set) var pong: (DispatchQueue, @Sendable (NWError?) -> Void)?
        public init(opcode: Opcode) { self.opcode = opcode }
        public func setPongHandler(_ q: DispatchQueue, handler h: @escaping @Sendable (NWError?) -> Void) { pong = (q, h) }
        func answered() { if let (q, h) = pong { pong = nil; q.async { h(nil) } } }
        deinit { if let (q, h) = pong { q.async { h(.posix(.ECANCELED)) } } }
    }
}
public class NWParameters: NWParametersProvider, CustomDebugStringConvertible, @unchecked Sendable {
    public class ProtocolStack: @unchecked Sendable { public var applicationProtocols: [NWProtocolOptions] = [], transportProtocol: NWProtocolOptions?, internetProtocol: NWProtocolOptions? = NWProtocolIP.Options() }
    public enum ServiceClass: Sendable { case bestEffort, background, interactiveVideo, interactiveVoice, responsiveData, signaling }
    public enum MultipathServiceType: Sendable { case disabled, handover, interactive, aggregate }
    public enum ExpiredDNSBehavior: Sendable { case systemDefault, allow, prohibit, persistent }
    public enum Attribution: Sendable { case developer, user }
    /// What belongs together for who watches: nothing of one connection is kept for another here, whichever this is.
    public class PrivacyContext: CustomDebugStringConvertible, @unchecked Sendable {
        public enum ResolverConfiguration: Sendable, CustomDebugStringConvertible {
            case https(URL, serverAddresses: [NWEndpoint]), tls(NWEndpoint, serverAddresses: [NWEndpoint])
            public var debugDescription: String { switch self { case .https(let u, let a): "https: \(u), \(a)"; case .tls(let e, let a): "tls: \(e), \(a)" } }
        }
        public static let `default` = PrivacyContext(description: "Default Context")
        public let debugDescription: String
        public init(description d: String) { debugDescription = d }
        public func disableLogging() {}
        public func flushCache() {}
        public var proxyConfigurations: [ProxyConfiguration] = []
        public func requireEncryptedNameResolution(_ must: Bool, fallbackResolver: ResolverConfiguration?) { if must { unready("encrypted name resolution") } }
    }
    private(set) var privacy = PrivacyContext.default
    public func setPrivacyContext(_ c: PrivacyContext) { privacy = c }
    /// For a service of an app on another phone nearby, which a simulator sees none of
    public class var applicationService: NWParameters { let p = NWParameters.tcp; (p.isOfApps, p.note) = (true, "don't always open listener socket"); return p }
    var isOfApps = false
    /// What it says of itself when it is written
    var note: String?
    public init(customIPProtocolNumber: UInt8) { unready("an IP protocol of one's own") }
    public private(set) var defaultProtocolStack = ProtocolStack()
    public var allowLocalEndpointReuse = false, requiredLocalEndpoint: NWEndpoint?, requiredInterfaceType = NWInterface.InterfaceType.other, requiredInterface: NWInterface?, includePeerToPeer = false, acceptLocalOnly = false, preferNoProxies = false, prohibitExpensivePaths = false, prohibitConstrainedPaths = false, prohibitedInterfaceTypes: [NWInterface.InterfaceType]?, prohibitedInterfaces: [NWInterface]?
    public var serviceClass = ServiceClass.bestEffort, multipathServiceType = MultipathServiceType.disabled, expiredDNSBehavior = ExpiredDNSBehavior.systemDefault, allowFastOpen = false, attribution = Attribution.developer, allowUltraConstrainedPaths = false, requiresDNSSECValidation = false
    public init() {}
    public convenience init(tls: NWProtocolTLS.Options?, tcp: NWProtocolTCP.Options = .init()) { self.init(); defaultProtocolStack.transportProtocol = tcp; if let tls { defaultProtocolStack.applicationProtocols = [tls] } }
    public convenience init(dtls: NWProtocolTLS.Options?, udp: NWProtocolUDP.Options = .init()) { self.init(); defaultProtocolStack.transportProtocol = udp; if let dtls { defaultProtocolStack.applicationProtocols = [dtls] } }
    public class var tcp: NWParameters { NWParameters(tls: nil) }
    public class var tls: NWParameters { NWParameters(tls: .init()) }
    public class var udp: NWParameters { NWParameters(dtls: nil) }
    public class var dtls: NWParameters { NWParameters(dtls: .init()) }
    public func copy() -> NWParameters {
        let p = NWParameters()
        (p.defaultProtocolStack.applicationProtocols, p.defaultProtocolStack.transportProtocol) = (defaultProtocolStack.applicationProtocols, defaultProtocolStack.transportProtocol)
        (p.allowLocalEndpointReuse, p.requiredLocalEndpoint, p.requiredInterfaceType, p.requiredInterface, p.includePeerToPeer, p.acceptLocalOnly, p.preferNoProxies) = (allowLocalEndpointReuse, requiredLocalEndpoint, requiredInterfaceType, requiredInterface, includePeerToPeer, acceptLocalOnly, preferNoProxies)
        (p.prohibitExpensivePaths, p.prohibitConstrainedPaths, p.prohibitedInterfaceTypes, p.prohibitedInterfaces) = (prohibitExpensivePaths, prohibitConstrainedPaths, prohibitedInterfaceTypes, prohibitedInterfaces)
        (p.serviceClass, p.multipathServiceType, p.expiredDNSBehavior, p.allowFastOpen, p.attribution, p.allowUltraConstrainedPaths, p.requiresDNSSECValidation, p.privacy) = (serviceClass, multipathServiceType, expiredDNSBehavior, allowFastOpen, attribution, allowUltraConstrainedPaths, requiresDNSSECValidation, privacy)
        (p.isOfApps, p.note) = (isOfApps, note)
        return p
    }
    public var debugDescription: String {
        var all = [defaultProtocolStack.transportProtocol == nil ? "generic" : quic ? "quic" : udp ? "udp" : "tcp"]
        if tls != nil { all.append("tls") }
        if let note { all.append(note) }
        if let e = requiredLocalEndpoint { all.append("local: \(e)") }
        switch serviceClass { case .bestEffort: break; case .background: all.append("traffic class: 200"); case .responsiveData: all.append("traffic class: 300"); case .interactiveVideo: all.append("traffic class: 700"); case .interactiveVoice: all.append("traffic class: 800"); case .signaling: all.append("traffic class: 900") }
        if multipathServiceType != .disabled { all.append("multipath service: \(multipathServiceType)") }
        if prohibitedInterfaceTypes?.contains(.cellular) ?? false { all.append("no cellular") }
        if prohibitExpensivePaths { all.append("no expensive") }
        if prohibitConstrainedPaths { all.append("no constrained") }
        if allowFastOpen { all.append("fast-open") }
        if preferNoProxies { all.append("prefer no proxy") }
        return (all + ["attribution: \(attribution == .user ? "website" : "developer")"]).joined(separator: ", ")
    }
    /// What is against going that way, if something is
    func refuses(_ p: NWPath) -> Bool {
        func has(_ t: NWInterface.InterfaceType) -> Bool { p.availableInterfaces.first?.type == t }
        return p.status != .satisfied || requiredInterfaceType != .other && !has(requiredInterfaceType) || requiredInterface.map { !p.availableInterfaces.contains($0) } ?? false
            || prohibitedInterfaceTypes?.contains(where: has) ?? false || prohibitedInterfaces?.contains { p.availableInterfaces.first == $0 } ?? false
            || prohibitExpensivePaths && p.isExpensive || prohibitConstrainedPaths && p.isConstrained
    }
    var tls: NWProtocolTLS.Options? { defaultProtocolStack.applicationProtocols.lazy.compactMap { $0 as? NWProtocolTLS.Options }.first }
    var tcp: NWProtocolTCP.Options? { defaultProtocolStack.transportProtocol as? NWProtocolTCP.Options }
    var udp: Bool { defaultProtocolStack.transportProtocol is NWProtocolUDP.Options }
    var webSocket: NWProtocolWebSocket.Options? { defaultProtocolStack.applicationProtocols.lazy.compactMap { $0 as? NWProtocolWebSocket.Options }.first }
}
