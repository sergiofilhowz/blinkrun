import Foundation
import Native

// The protocols that a NetworkConnection is made of, one within the other, and what each of them is told to be: `TLS { TCP { IP() } }`.
//
// From Apple's public pages, and the bytes and metadata beside Apple's: TLV and Coder write the head of a message with the high byte
// first, four bytes for the kind (0 for Coder) and four for the length, and Coder none over datagrams.

public protocol NetworkMetadataProtocol {}
public protocol ConnectionStorage { init() }
public struct DefaultProtocolStorage: ConnectionStorage, Sendable { public init() {} }
public protocol NetworkProtocolOptions {
    associatedtype BelowProtocol
    associatedtype Metadata: NetworkMetadataProtocol
    associatedtype ProtocolStorage: ConnectionStorage = DefaultProtocolStorage
    typealias Message<T> = (content: T, metadata: Metadata)
    var _stack: _Stack { get }
    static func _metadata(_ m: _Came) -> Metadata
}
public protocol OneToOneProtocol: NetworkProtocolOptions {}
public protocol MultiplexProtocol: NetworkProtocolOptions {}
public protocol StreamProtocol: OneToOneProtocol {}
public protocol MessageProtocol: OneToOneProtocol {
    associatedtype ContentType
    associatedtype LegacyMessage
    static func _content(_ d: Data) throws -> ContentType
    /// Whether who goes through its messages comes to an end with the last, and not to an error
    static var _endsQuietly: Bool { get }
}
extension MessageProtocol { public static var _endsQuietly: Bool { self is any DatagramProtocol.Type } }
extension MessageProtocol where ContentType == Data { public static func _content(_ d: Data) throws -> Data { d } }
public protocol DatagramProtocol: MessageProtocol {}

public protocol NetworkFixedWidthInteger: FixedWidthInteger { init(bigEndian: Self); var bigEndian: Self { get } }
extension Int: NetworkFixedWidthInteger {}
extension Int8: NetworkFixedWidthInteger {}
extension Int16: NetworkFixedWidthInteger {}
extension Int32: NetworkFixedWidthInteger {}
extension Int64: NetworkFixedWidthInteger {}
extension Int128: NetworkFixedWidthInteger {}
extension UInt: NetworkFixedWidthInteger {}
extension UInt8: NetworkFixedWidthInteger {}
extension UInt16: NetworkFixedWidthInteger {}
extension UInt32: NetworkFixedWidthInteger {}
extension UInt64: NetworkFixedWidthInteger {}
extension UInt128: NetworkFixedWidthInteger {}

@resultBuilder public struct ProtocolStackBuilder<ApplicationProtocol: NetworkProtocolOptions, each P: NetworkProtocolOptions> {
    public static func buildBlock(_ a: ApplicationProtocol, _ below: repeat each P) -> (ApplicationProtocol, repeat each P) { (a, repeat each below) }
}
@resultBuilder public struct ProtocolMetadataBuilder { public static func buildBlock(_ m: NWProtocolMetadata...) -> [NWProtocolMetadata] { m } }

/// What a stack comes to. Options are objects, so each use of it makes them anew.
public struct _Stack: @unchecked Sendable {
    var application: [() -> NWProtocolOptions] = [], transport: (() -> NWProtocolOptions)?, internet: [(NWProtocolIP.Options) -> Void] = []
    /// Whether what is there so far tells messages apart
    var tells = false
    func put(on p: NWParameters) {
        (p.defaultProtocolStack.applicationProtocols, p.defaultProtocolStack.transportProtocol) = (application.map { $0() }, transport?())
        for c in internet { c(p.defaultProtocolStack.internetProtocol as! NWProtocolIP.Options) }
    }
    func with(tells t: Bool, _ o: @escaping () -> NWProtocolOptions) -> _Stack { var s = self; s.application.insert(o, at: 0); s.tells = t; return s }
    func heads(type t: Int, length n: Int) -> _Stack { with(tells: true) { let o = NWProtocolFramer.Options(definition: Heads.definition); (o["type"], o["length"]) = (t, n); return o } }
}
/// What is known of a piece that came
public struct _Came {
    let context: NWConnection.ContentContext?, whole: Bool
    /// How long it is, known only to who goes through all of them
    var size = 0
    var last: Bool { context?.isFinal ?? false }
    var protocols: [NWProtocolMetadata] { context?.protocolMetadata ?? [] }
    var message: NWProtocolFramer.Message? { context?.protocolMetadata.lazy.compactMap { $0 as? NWProtocolFramer.Message }.first }
}

/// Puts the kind and the length of a message before it.
final class Heads: NWProtocolFramerImplementation {
    static let label = "TLV", definition = NWProtocolFramer.Definition(implementation: Heads.self)
    private let type: Int, length: Int
    init(framer f: NWProtocolFramer.Instance) { (type, length) = (f.options["type"] as! Int, f.options["length"] as! Int) }
    func start(framer: NWProtocolFramer.Instance) -> NWProtocolFramer.StartResult { .ready }
    func wakeup(framer: NWProtocolFramer.Instance) {}
    func stop(framer: NWProtocolFramer.Instance) -> Bool { true }
    func cleanup(framer: NWProtocolFramer.Instance) {}
    func handleInput(framer f: NWProtocolFramer.Instance) -> Int {
        let size = type + length
        while true {
            let m = NWProtocolFramer.Message(definition: Heads.definition)
            var n = 0
            guard f.parseInput(minimumIncompleteLength: size, maximumLength: size, parse: { b, _ in
                guard let b, b.count == size else { return 0 }
                func number(_ r: Range<Int>) -> Int { r.reduce(0) { $0 << 8 | Int(b[$1]) } }
                (m["type"], n) = (number(0..<type), number(type..<size))
                return size
            }) else { return size }
            if !f.deliverInputNoCopy(length: n, message: m, isComplete: true) { return 0 }
        }
    }
    func handleOutput(framer f: NWProtocolFramer.Instance, message m: NWProtocolFramer.Message, messageLength n: Int, isComplete: Bool) {
        func bytes(_ v: Int, _ k: Int) -> [UInt8] { (0..<k).map { let by = 8 * (k - 1 - $0); return by > 63 ? 0 : UInt8(truncatingIfNeeded: v >> by) } }
        f.writeOutput(data: bytes(m["type"] as? Int ?? 0, type) + bytes(n, length))
        try! f.writeOutputNoCopy(length: n)
    }
}

/// Options of one kind, and what is changed in each that is made
struct Made<O: NWProtocolOptions>: @unchecked Sendable {
    let make: () -> O
    var changes: [(O) -> Void] = []
    init(_ m: @escaping () -> O) { make = m }
    func fresh() -> O { let o = make(); for c in changes { c(o) }; return o }
}

// MARK: IP, TCP and UDP

public struct IP: NetworkProtocolOptions {
    public typealias BelowProtocol = Never
    public struct Metadata: NetworkMetadataProtocol, Sendable {}
    public static func _metadata(_ m: _Came) -> Metadata { Metadata() }
    public var _stack: _Stack { _Stack(internet: changes) }
    private var changes: [(NWProtocolIP.Options) -> Void] = []
    public init() {}
    private func but(_ change: @escaping (NWProtocolIP.Options) -> Void) -> IP { var n = self; n.changes.append(change); return n }
    public func version(_ v: NWProtocolIP.Options.Version) -> IP { but { $0.version = v } }
    public func hopLimit(_ n: UInt8) -> IP { but { $0.hopLimit = n } }
    public func minimumMTU(_ b: Bool) -> IP { but { $0.useMinimumMTU = b } }
    public func fragmentationDisabled(_ b: Bool) -> IP { but { $0.disableFragmentation = b } }
    public func receiveTimeCalculated(_ b: Bool) -> IP { but { $0.shouldCalculateReceiveTime = b } }
    public func localAddressPreference(_ p: NWProtocolIP.Options.AddressPreference) -> IP { but { $0.localAddressPreference = p } }
    public func multicastLoopbackDisabled(_ b: Bool) -> IP { but { $0.disableMulticastLoopback = b } }
}
public struct TCP: StreamProtocol {
    public typealias BelowProtocol = IP
    /// Whether nothing comes after it, and what else is known of it
    public struct Metadata: NetworkMetadataProtocol, Sendable { public let endOfStream: Bool, other: [NWProtocolMetadata] }
    public static func _metadata(_ m: _Came) -> Metadata { Metadata(endOfStream: m.whole, other: m.protocols) }
    public var _stack: _Stack { var s = below; s.transport = made.fresh; return s }
    private var made = Made { NWProtocolTCP.Options() }, below = IP()._stack
    public init() {}
    public init(@ProtocolStackBuilder<IP> _ b: () -> IP) { below = b()._stack }
    private func but(_ change: @escaping (NWProtocolTCP.Options) -> Void) -> TCP { var n = self; n.made.changes.append(change); return n }
    public func noDelay(_ b: Bool) -> TCP { but { $0.noDelay = b } }
    public func noPush(_ b: Bool) -> TCP { but { $0.noPush = b } }
    public func noOptions(_ b: Bool) -> TCP { but { $0.noOptions = b } }
    public func keepalive(idleTimeInSeconds i: UInt32, count: UInt32, intervalInSeconds t: UInt32) -> TCP { but { ($0.enableKeepalive, $0.keepaliveIdle, $0.keepaliveCount, $0.keepaliveInterval) = (true, Int(i), Int(count), Int(t)) } }
    public func maximumSegmentSize(_ n: UInt32) -> TCP { but { $0.maximumSegmentSize = Int(n) } }
    public func connectionTimeout(_ n: UInt32) -> TCP { but { $0.connectionTimeout = Int(n) } }
    public func persistTimeout(_ n: UInt32) -> TCP { but { $0.persistTimeout = Int(n) } }
    public func retransmitConnectionDropTime(_ n: UInt32) -> TCP { but { $0.connectionDropTime = Int(n) } }
    public func retransmitFinDrop(_ b: Bool) -> TCP { but { $0.retransmitFinDrop = b } }
    public func ackStretchingDisabled(_ b: Bool) -> TCP { but { $0.disableAckStretching = b } }
    public func fastOpenAllowed(_ b: Bool) -> TCP { but { $0.enableFastOpen = b } }
    public func ecnDisabled(_ b: Bool) -> TCP { but { $0.disableECN = b } }
}
public struct UDP: DatagramProtocol {
    public typealias BelowProtocol = IP
    public typealias ContentType = Data
    public typealias LegacyMessage = NWConnection.ContentContext
    public struct Metadata: NetworkMetadataProtocol, Sendable { public let other: [NWProtocolMetadata] }
    public static func _metadata(_ m: _Came) -> Metadata { Metadata(other: m.protocols) }
    public var _stack: _Stack { var s = below; (s.transport, s.tells) = (made.fresh, true); return s }
    private var made = Made { NWProtocolUDP.Options() }, below = IP()._stack
    public init() {}
    public init(@ProtocolStackBuilder<IP> _ b: () -> IP) { below = b()._stack }
    public func noChecksumPreferred(_ b: Bool) -> UDP { var n = self; n.made.changes.append { $0.preferNoChecksum = b }; return n }
}

// MARK: TLS

public struct TLS: StreamProtocol {
    public enum PeerAuthentication: Sendable { case none, optional, required }
    public typealias BelowProtocol = TCP
    /// Whether nothing comes after it, and what else is known of it
    public struct Metadata: NetworkMetadataProtocol, Sendable { public let endOfStream: Bool, other: [NWProtocolMetadata] }
    public static func _metadata(_ m: _Came) -> Metadata { Metadata(endOfStream: m.whole, other: m.protocols) }
    public var _stack: _Stack { below.with(tells: false, made.fresh) }
    private var made = Made { NWProtocolTLS.Options() }, below = TCP()._stack
    public init() {}
    public init(@ProtocolStackBuilder<TCP> _ b: () -> TCP) { below = b()._stack }
    private func but(_ change: @escaping (sec_protocol_options_t) -> Void) -> TLS { var n = self; n.made.changes.append { change($0.securityProtocolOptions) }; return n }
    public func version(min: tls_protocol_version_t? = nil, max: tls_protocol_version_t? = nil) -> TLS { but { o in if let min { sec_protocol_options_set_min_tls_protocol_version(o, min) }; if let max { sec_protocol_options_set_max_tls_protocol_version(o, max) } } }
    public func applicationProtocols(_ all: [String]) -> TLS { but { o in for p in all { sec_protocol_options_add_tls_application_protocol(o, p) } } }
    public func peerAuthentication(_ p: PeerAuthentication) -> TLS { but { sec_protocol_options_set_peer_authentication_required($0, p == .required) } }
    public func certificateValidator(_ h: @escaping @isolated(any) @Sendable (sec_protocol_metadata_t, sec_trust_t) async -> Bool) -> TLS {
        but { sec_protocol_options_set_verify_block($0, { m, t, done in Task { done(await h(m, t)) } }, .global()) }
    }
    public func localIdentity(_ i: sec_identity_t) -> TLS { but { sec_protocol_options_set_local_identity($0, i) } }
    public func cipherSuites(_ all: [tls_ciphersuite_t]) -> TLS { but { o in for s in all { sec_protocol_options_append_tls_ciphersuite(o, s) } } }
    public func ticketsEnabled(_ b: Bool) -> TLS { but { sec_protocol_options_set_tls_tickets_enabled($0, b) } }
    public func earlyDataEnabled(_ b: Bool) -> TLS { if b { unready("TLS.earlyDataEnabled") }; return self }
}

// MARK: Messages

public struct WebSocket: MessageProtocol {
    public typealias BelowProtocol = any NetworkProtocolOptions
    public typealias ContentType = Data
    public typealias LegacyMessage = NWProtocolWebSocket.Metadata
    public struct Metadata: NetworkMetadataProtocol, Sendable { public let opcode: NWProtocolWebSocket.Opcode, closeCode: NWProtocolWebSocket.CloseCode?, isComplete: Bool, lastMessage: Bool, other: [NWProtocolMetadata] }
    public static func _metadata(_ m: _Came) -> Metadata {
        let w = m.protocols.lazy.compactMap { $0 as? NWProtocolWebSocket.Metadata }.first
        return Metadata(opcode: w?.opcode ?? .cont, closeCode: w?.closeCode, isComplete: m.whole, lastMessage: m.last, other: m.protocols)
    }
    public var _stack: _Stack { below.with(tells: true, made.fresh) }
    private var made = Made { NWProtocolWebSocket.Options() }, below: _Stack
    public init<Below: StreamProtocol>(@ProtocolStackBuilder<Below> _ b: () -> Below) { below = b()._stack }
    public init<Below: MessageProtocol>(@ProtocolStackBuilder<Below> _ b: () -> Below) { unready("WebSocket over messages") }
    private func but(_ change: @escaping (NWProtocolWebSocket.Options) -> Void) -> WebSocket { var n = self; n.made.changes.append(change); return n }
    public func autoReplyPing(_ b: Bool) -> WebSocket { but { $0.autoReplyPing = b } }
    public func maximumMessageSize(_ n: Int) -> WebSocket { but { $0.maximumMessageSize = n } }
    public func skipHandshake(_ b: Bool) -> WebSocket { but { $0.skipHandshake = b } }
    public func subprotocols(_ all: [String]) -> WebSocket { but { $0.setSubprotocols(all) } }
    public func additionalHeaders(_ all: [(name: String, value: String)]) -> WebSocket { but { $0.setAdditionalHeaders(all) } }
}
public struct TLV: MessageProtocol {
    public typealias BelowProtocol = any NetworkProtocolOptions
    public typealias ContentType = Data
    public typealias LegacyMessage = NWConnection.ContentContext
    public struct Metadata: NetworkMetadataProtocol, Sendable { public let type: Int, length: Int, isComplete: Bool, lastMessage: Bool, other: [NWProtocolMetadata] }
    public static func _metadata(_ m: _Came) -> Metadata { Metadata(type: m.message?["type"] as? Int ?? 0, length: m.size, isComplete: m.whole, lastMessage: m.last, other: m.protocols) }
    public let _stack: _Stack
    public init<Below: StreamProtocol>(@ProtocolStackBuilder<Below> _ b: () -> Below) { _stack = b()._stack.heads(type: 4, length: 4) }
    public init<Below: MessageProtocol>(@ProtocolStackBuilder<Below> _ b: () -> Below) { _stack = b()._stack.heads(type: 4, length: 4) }
    public init<T: UnsignedInteger & Sendable, L: UnsignedInteger & Sendable, Below: StreamProtocol>(type: T.Type, length: L.Type, @ProtocolStackBuilder<Below> _ b: () -> Below) { _stack = b()._stack.heads(type: MemoryLayout<T>.size, length: MemoryLayout<L>.size) }
    public init<T: UnsignedInteger & Sendable, L: UnsignedInteger & Sendable, Below: MessageProtocol>(type: T.Type, length: L.Type, @ProtocolStackBuilder<Below> _ b: () -> Below) { _stack = b()._stack.heads(type: MemoryLayout<T>.size, length: MemoryLayout<L>.size) }
}

public protocol NetworkEncoder { func encode<T: Encodable>(_ value: T) throws -> Data }
public protocol NetworkDecoder { func decode<T: Decodable>(_ type: T.Type, from data: Data) throws -> T }
public protocol NetworkCoder: Sendable {
    associatedtype Encoder: NetworkEncoder
    associatedtype Decoder: NetworkDecoder
    init()
    func makeEncoder() -> Encoder
    func makeDecoder() -> Decoder
}
extension JSONEncoder: NetworkEncoder {}
extension JSONDecoder: NetworkDecoder {}
extension PropertyListEncoder: NetworkEncoder {}
extension PropertyListDecoder: NetworkDecoder {}
public struct NetworkJSONCoder: NetworkCoder { public init() {}; public func makeEncoder() -> JSONEncoder { JSONEncoder() }; public func makeDecoder() -> JSONDecoder { JSONDecoder() } }
public struct NetworkPropertyListCoder: NetworkCoder { public init() {}; public func makeEncoder() -> PropertyListEncoder { PropertyListEncoder() }; public func makeDecoder() -> PropertyListDecoder { PropertyListDecoder() } }
extension NetworkCoder where Self == NetworkJSONCoder { public static var json: NetworkJSONCoder { .init() } }
extension NetworkCoder where Self == NetworkPropertyListCoder { public static var propertyList: NetworkPropertyListCoder { .init() } }

public struct Coder<Sending: Encodable, Receiving: Decodable, CoderType: NetworkCoder>: MessageProtocol {
    public typealias BelowProtocol = any NetworkProtocolOptions
    public typealias ContentType = Receiving
    public typealias LegacyMessage = NWConnection.ContentContext
    public struct Metadata: NetworkMetadataProtocol, Sendable { public let isComplete: Bool, lastMessage: Bool, other: [NWProtocolMetadata] }
    public static func _metadata(_ m: _Came) -> Metadata { Metadata(isComplete: m.whole, lastMessage: m.last, other: m.protocols) }
    public static var _endsQuietly: Bool { true }
    public static func _content(_ d: Data) throws -> Receiving { try CoderType().makeDecoder().decode(Receiving.self, from: d) }
    public let _stack: _Stack
    /// Messages keep theirs; of a stream each thing has a kind, which is 0, and its length before it.
    private init(_ s: _Stack) { _stack = s.tells ? s : s.heads(type: 4, length: 4) }
    public init<Below: DatagramProtocol>(_ type: Sending.Type, using: CoderType, @ProtocolStackBuilder<Below> _ b: () -> Below) where Sending == Receiving { self.init(b()._stack) }
    public init<Below: StreamProtocol>(_ type: Sending.Type, using: CoderType, @ProtocolStackBuilder<Below> _ b: () -> Below) where Sending == Receiving { self.init(b()._stack) }
    public init<Below: DatagramProtocol>(sending: Sending.Type, receiving: Receiving.Type, using: CoderType, @ProtocolStackBuilder<Below> _ b: () -> Below) { self.init(b()._stack) }
    public init<Below: StreamProtocol>(sending: Sending.Type, receiving: Receiving.Type, using: CoderType, @ProtocolStackBuilder<Below> _ b: () -> Below) { self.init(b()._stack) }
    public init<Below: DatagramProtocol>(receiving: Receiving.Type, sending: Sending.Type, using: CoderType, @ProtocolStackBuilder<Below> _ b: () -> Below) { self.init(b()._stack) }
    public init<Below: StreamProtocol>(receiving: Receiving.Type, sending: Sending.Type, using: CoderType, @ProtocolStackBuilder<Below> _ b: () -> Below) { self.init(b()._stack) }
}

public protocol FramerProtocol { static var definition: NWProtocolFramer.Definition { get } }
public struct Framer<T: FramerProtocol>: MessageProtocol {
    public typealias BelowProtocol = any NetworkProtocolOptions
    public typealias ContentType = Data
    public typealias LegacyMessage = NWProtocolFramer.Message
    public struct Metadata: NetworkMetadataProtocol, Sendable { public let framer: NWProtocolFramer.Message, isComplete: Bool, lastMessage: Bool, other: [NWProtocolMetadata] }
    public static func _metadata(_ m: _Came) -> Metadata { Metadata(framer: m.message ?? NWProtocolFramer.Message(definition: T.definition), isComplete: m.whole, lastMessage: m.last, other: m.protocols) }
    public var _stack: _Stack { let o = options; return below.with(tells: true) { o } }
    public var options = NWProtocolFramer.Options(definition: T.definition)
    private let below: _Stack
    public init<Below: StreamProtocol>(@ProtocolStackBuilder<Below> _ b: () -> Below) { below = b()._stack }
    public init<Below: MessageProtocol>(@ProtocolStackBuilder<Below> _ b: () -> Below) { below = b()._stack }
    public init<Below: StreamProtocol>(using: T.Type, @ProtocolStackBuilder<Below> _ b: () -> Below) { below = b()._stack }
    public init<Below: MessageProtocol>(using: T.Type, @ProtocolStackBuilder<Below> _ b: () -> Below) { below = b()._stack }
}

// MARK: What a connection is to be like

public protocol NWParametersProvider { var parameters: NWParameters { get } }
extension NWParametersProvider {
    private func but(_ change: (NWParameters) -> Void) -> Self { change(parameters); return self }
    public func constrainedPathsProhibited(_ b: Bool) -> Self { but { $0.prohibitConstrainedPaths = b } }
    public func expensivePathsProhibited(_ b: Bool) -> Self { but { $0.prohibitExpensivePaths = b } }
    public func ultraConstrainedPathsAllowed(_ b: Bool) -> Self { but { $0.allowUltraConstrainedPaths = b } }
    public func dnssecValidationRequired(_ b: Bool) -> Self { but { $0.requiresDNSSECValidation = b } }
    public func expiredDNSBehavior(_ e: NWParameters.ExpiredDNSBehavior) -> Self { but { $0.expiredDNSBehavior = e } }
    public func fastOpenAllowed(_ b: Bool) -> Self { but { $0.allowFastOpen = b } }
    public func localEndpoint(_ e: NWEndpoint?) -> Self { but { $0.requiredLocalEndpoint = e } }
    public func localPort(_ p: NWEndpoint.Port) -> Self { but { $0.requiredLocalEndpoint = .hostPort(host: .ipv6(.any), port: p) } }
    public func localEndpointReuseAllowed(_ b: Bool) -> Self { but { $0.allowLocalEndpointReuse = b } }
    public func localOnly(_ b: Bool) -> Self { but { $0.acceptLocalOnly = b } }
    public func multipathServiceType(_ t: NWParameters.MultipathServiceType) -> Self { but { $0.multipathServiceType = t } }
    public func noProxiesPreferred(_ b: Bool) -> Self { but { $0.preferNoProxies = b } }
    public func peerToPeerIncluded(_ b: Bool) -> Self { but { $0.includePeerToPeer = b } }
    public func prohibitedInterfaceTypes(_ t: [NWInterface.InterfaceType]) -> Self { but { $0.prohibitedInterfaceTypes = t } }
    public func prohibitedInterfaces(_ i: [NWInterface]) -> Self { but { $0.prohibitedInterfaces = i } }
    public func requiredInterface(_ i: NWInterface) -> Self { but { $0.requiredInterface = i } }
    public func requiredInterfaceType(_ t: NWInterface.InterfaceType) -> Self { but { $0.requiredInterfaceType = t } }
    public func serviceClass(_ c: NWParameters.ServiceClass) -> Self { but { $0.serviceClass = c } }
}
public struct NWParametersBuilder<Top: NetworkProtocolOptions, each P: NetworkProtocolOptions>: NWParametersProvider {
    /// Without the protocols, which are put on when a connection is made of it. Those that were given to begin with are changed, not a copy.
    public let parameters: NWParameters
    let protocols: [any NetworkProtocolOptions]
    let legacyParameters = false
    var whole: NWParameters { let p = parameters.copy(); protocols[0]._stack.put(on: p); return p }
    private init(_ all: (Top, repeat each P), _ p: NWParameters) { parameters = p; var l: [any NetworkProtocolOptions] = [all.0]; for one in repeat each all.1 { l.append(one) }; protocols = l }
    public init(@ProtocolStackBuilder<Top, repeat each P> _ b: () -> (Top, repeat each P)) { self.init(b(), NWParameters()) }
    public init(auto b: () -> (Top, repeat each P)) { self.init(b(), NWParameters()) }
    public static func parameters(@ProtocolStackBuilder<Top, repeat each P> _ b: () -> (Top, repeat each P)) -> NWParametersBuilder<Top, repeat each P> { .init(b(), NWParameters()) }
    public static func parameters(initialParameters p: NWParameters, @ProtocolStackBuilder<Top, repeat each P> _ b: () -> (Top, repeat each P)) -> NWParametersBuilder<Top, repeat each P> { .init(b(), p) }
}
