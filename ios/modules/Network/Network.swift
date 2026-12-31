@_exported import BlinkrunFoundation

// Endpoints, addresses and the state of the network. Connections and listeners are in Connection.swift.

public struct IPv4Address: Hashable, Sendable, CustomDebugStringConvertible {
    public let rawValue: Data
    public init?(_ s: String) { var a = in_addr(); guard inet_pton(AF_INET, s, &a) == 1 else { return nil }; rawValue = withUnsafeBytes(of: &a) { Data($0) } }
    public init?(_ d: Data) { guard d.count == 4 else { return nil }; rawValue = d }
    public static let any = Self("0.0.0.0")!, loopback = Self("127.0.0.1")!, broadcast = Self("255.255.255.255")!
    public var isLoopback: Bool { rawValue.first == 127 }
    public var isLinkLocal: Bool { rawValue.prefix(2) == Data([169, 254]) }
    public var isMulticast: Bool { (224...239).contains(rawValue[rawValue.startIndex]) }
    public var debugDescription: String { rawValue.map(String.init).joined(separator: ".") }
}
public struct IPv6Address: Hashable, Sendable, CustomDebugStringConvertible {
    public let rawValue: Data
    public init?(_ s: String) { var a = in6_addr(); guard inet_pton(AF_INET6, s.split(separator: "%").first.map(String.init) ?? "", &a) == 1 else { return nil }; rawValue = withUnsafeBytes(of: &a) { Data($0) } }
    public init?(_ d: Data) { guard d.count == 16 else { return nil }; rawValue = d }
    public static let any = Self("::")!, loopback = Self("::1")!
    public var isLoopback: Bool { self == .loopback }
    public var isAny: Bool { self == .any }
    public var isLinkLocal: Bool { rawValue[rawValue.startIndex] == 0xFE && rawValue[rawValue.startIndex + 1] & 0xC0 == 0x80 }
    public var isIPv4Mapped: Bool { rawValue.prefix(12) == Data(repeating: 0, count: 10) + Data([0xFF, 0xFF]) }
    public var asIPv4: IPv4Address? { isIPv4Mapped ? IPv4Address(Data(rawValue.suffix(4))) : nil }
    public var debugDescription: String { var b = [CChar](repeating: 0, count: Int(INET6_ADDRSTRLEN)); _ = rawValue.withUnsafeBytes { inet_ntop(AF_INET6, $0.baseAddress, &b, socklen_t(b.count)) }; return String(cString: b) }
}
public enum NWEndpoint: Hashable, Sendable, CustomDebugStringConvertible {
    public enum Host: Hashable, Sendable, ExpressibleByStringLiteral, CustomDebugStringConvertible {
        case name(String, NWInterface?), ipv4(IPv4Address), ipv6(IPv6Address)
        public init(_ s: String) { self = IPv4Address(s).map { .ipv4($0) } ?? IPv6Address(s).map { .ipv6($0) } ?? .name(s, nil) }
        public init(stringLiteral s: String) { self.init(s) }
        public var debugDescription: String { switch self { case .name(let s, _): s; case .ipv4(let a): "\(a)"; case .ipv6(let a): "\(a)" } }
    }
    public struct Port: Hashable, Sendable, RawRepresentable, ExpressibleByIntegerLiteral, CustomDebugStringConvertible {
        public let rawValue: UInt16
        public init?(rawValue: UInt16) { self.rawValue = rawValue }
        public init(integerLiteral v: UInt16) { rawValue = v }
        public init?(_ s: String) { guard let n = UInt16(s) else { return nil }; rawValue = n }
        public static let any = Self(integerLiteral: 0), http = Self(integerLiteral: 80), https = Self(integerLiteral: 443), ssh = Self(integerLiteral: 22)
        public var debugDescription: String { "\(rawValue)" }
    }
    case hostPort(host: Host, port: Port), service(name: String, type: String, domain: String, interface: NWInterface?), unix(path: String), url(URL)
    public var debugDescription: String { switch self { case .hostPort(let h, let p): "\(h):\(p)"; case .service(let n, let t, let d, _): "\(n).\(t).\(d)"; case .unix(let p): p; case .url(let u): u.absoluteString } }
}
public struct NWInterface: Hashable, Sendable { public enum InterfaceType: Sendable, Hashable { case other, wifi, cellular, wiredEthernet, loopback }; public let type: InterfaceType, name: String, index: Int }
public struct NWPath: Equatable, Sendable {
    public enum Status: Sendable { case satisfied, unsatisfied, requiresConnection }
    public let status: Status, availableInterfaces: [NWInterface], isExpensive: Bool, isConstrained: Bool
    public var supportsIPv4: Bool { status == .satisfied }
    public var supportsIPv6: Bool { status == .satisfied }
    public var supportsDNS: Bool { status == .satisfied }
    public var gateways: [NWEndpoint] { [] }
    public func usesInterfaceType(_ t: NWInterface.InterfaceType) -> Bool { availableInterfaces.first?.type == t }
    public init(status: Status, interfaces: [NWInterface.InterfaceType] = [.wifi], isExpensive: Bool = false, isConstrained: Bool = false) { (self.status, self.isExpensive, self.isConstrained) = (status, isExpensive, isConstrained); availableInterfaces = status == .satisfied ? interfaces.enumerated().map { NWInterface(type: $1, name: [.wifi: "en0", .cellular: "pdp_ip0", .wiredEthernet: "en1", .loopback: "lo0"][$1] ?? "utun0", index: $0 + 1) } : [] }
}
public final class NWPathMonitor: @unchecked Sendable {
    /// The network of the simulated phone: on Wi-Fi, until a test says otherwise.
    private static let lock = NSLock()
    nonisolated(unsafe) private static var now = NWPath(status: .satisfied), all: [ObjectIdentifier: NWPathMonitor] = [:]
    public static var network: NWPath { get { lock.withLock { now } } set { let to = lock.withLock { now = newValue; return Array(all.values) }; for m in to { m.queue?.async { m.pathUpdateHandler?(newValue) } } } }
    private var queue: DispatchQueue?
    public var pathUpdateHandler: (@Sendable (NWPath) -> Void)?
    public init() {}
    public init(requiredInterfaceType: NWInterface.InterfaceType) {}
    public var currentPath: NWPath { Self.network }
    public func start(queue q: DispatchQueue) { queue = q; Self.lock.withLock { Self.all[ObjectIdentifier(self)] = self }; q.async { self.pathUpdateHandler?(Self.network) } }
    public func cancel() { _ = Self.lock.withLock { Self.all.removeValue(forKey: ObjectIdentifier(self)) } }
}
public enum NWError: Error, Equatable, Sendable { case posix(POSIXErrorCode), dns(Int32), tls(OSStatus) }
extension NWError: LocalizedError, CustomNSError { public var errorDescription: String? { switch self { case .posix(let c): String(cString: strerror(c.rawValue)); case .dns: "The name could not be looked up"; case .tls(let s): "TLS error \(s)" } }; public static var errorDomain: String { "Network.NWError" }; public var errorCode: Int { switch self { case .posix(let c): Int(c.rawValue); case .dns(let c): Int(c); case .tls(let c): Int(c) } } }
public struct ProxyConfiguration: Sendable { public let endpoint: NWEndpoint; public var matchDomains: [String] = [], excludedDomains: [String] = [], allowFailover = false; public init(httpCONNECTProxy e: NWEndpoint, tlsOptions: NWProtocolTLS.Options? = nil) { endpoint = e }; public init(socksv5Proxy e: NWEndpoint) { endpoint = e } }

open class NWProtocolOptions: @unchecked Sendable {}
open class NWProtocolMetadata: @unchecked Sendable {}
open class NWProtocolDefinition: @unchecked Sendable { public let name: String; init(_ n: String) { name = n } }
public enum NWProtocolTCP { public static let definition = NWProtocolDefinition("tcp"); public final class Options: NWProtocolOptions, @unchecked Sendable { public var noDelay = false, enableKeepalive = false, keepaliveIdle = 0, connectionTimeout = 0; public override init() {} } }
public enum NWProtocolUDP { public static let definition = NWProtocolDefinition("udp"); public final class Options: NWProtocolOptions, @unchecked Sendable { public override init() {} } }
public enum NWProtocolTLS { public static let definition = NWProtocolDefinition("tls"); public final class Options: NWProtocolOptions, @unchecked Sendable { public override init() {} } }
public enum NWProtocolWebSocket {
    public static let definition = NWProtocolDefinition("websocket")
    public enum Version: Sendable { case v13 }
    public enum Opcode: Int, Sendable { case cont, text, binary, close = 8, ping, pong }
    public enum CloseCode: Equatable, Sendable { public enum Defined: UInt16, Sendable { case normalClosure = 1000, goingAway, protocolError, unsupportedData, noStatusReceived = 1005, abnormalClosure, invalidFramePayloadData, policyViolation, messageTooBig, mandatoryExtension, internalServerError }; case protocolCode(Defined), applicationCode(UInt16), privateCode(UInt16) }
    public final class Options: NWProtocolOptions, @unchecked Sendable { public var autoReplyPing = false, maximumMessageSize = 0; public init(_ v: Version = .v13) {} }
    public final class Metadata: NWProtocolMetadata, @unchecked Sendable { public let opcode: Opcode; public var closeCode = CloseCode.protocolCode(.normalClosure); public init(opcode: Opcode) { self.opcode = opcode } }
}
public final class NWParameters: @unchecked Sendable {
    public final class ProtocolStack: @unchecked Sendable { public var applicationProtocols: [NWProtocolOptions] = [], transportProtocol: NWProtocolOptions? }
    public let defaultProtocolStack = ProtocolStack()
    public var allowLocalEndpointReuse = false, requiredLocalEndpoint: NWEndpoint?, requiredInterfaceType = NWInterface.InterfaceType.other, includePeerToPeer = false, acceptLocalOnly = false, preferNoProxies = false, prohibitExpensivePaths = false
    let tls: Bool, udp: Bool
    public init(tls: NWProtocolTLS.Options?, tcp: NWProtocolTCP.Options = .init()) { (self.tls, udp) = (tls != nil, false); defaultProtocolStack.transportProtocol = tcp }
    init(_ o: NWProtocolUDP.Options) { (tls, udp) = (false, true); defaultProtocolStack.transportProtocol = o }
    public static var tcp: NWParameters { NWParameters(tls: nil) }
    public static var tls: NWParameters { NWParameters(tls: .init()) }
    public static var udp: NWParameters { NWParameters(NWProtocolUDP.Options()) }
    var webSocket: NWProtocolWebSocket.Options? { defaultProtocolStack.applicationProtocols.lazy.compactMap { $0 as? NWProtocolWebSocket.Options }.first }
}
