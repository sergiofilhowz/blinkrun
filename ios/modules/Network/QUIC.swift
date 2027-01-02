import Foundation

// QUIC, for what an app says of it: all that is set is kept, and what goes over the network is `unready`.
// DTLS for stacks: as TLS below, over datagrams.

public class NWProtocolQUIC: NWProtocol, @unchecked Sendable {
    public static let definition = NWProtocolDefinition("quic")
    public class Options: NWProtocolOptions, @unchecked Sendable {
        public enum Direction: Sendable { case bidirectional, unidirectional }
        public var alpn: [String] { get { securityProtocolOptions.protocols } set { securityProtocolOptions.protocols = newValue } }
        /// As C has them: what nobody has limited is the largest of numbers, and no `Int`. To ask for one of those ends the program, as it does on a phone.
        var most = (data: UInt64.max, local: UInt64.max, remote: UInt64.max, one: UInt64.max, both: UInt64.max, single: UInt64.max)
        public var initialMaxData: Int { get { Int(most.data) } set { most.data = UInt64(newValue) } }
        public var initialMaxStreamDataBidirectionalLocal: Int { get { Int(most.local) } set { most.local = UInt64(newValue) } }
        public var initialMaxStreamDataBidirectionalRemote: Int { get { Int(most.remote) } set { most.remote = UInt64(newValue) } }
        public var initialMaxStreamDataUnidirectional: Int { get { Int(most.one) } set { most.one = UInt64(newValue) } }
        public var initialMaxStreamsBidirectional: Int { get { Int(most.both) } set { most.both = UInt64(newValue) } }
        public var initialMaxStreamsUnidirectional: Int { get { Int(most.single) } set { most.single = UInt64(newValue) } }
        public var idleTimeout = 30_000, maxDatagramFrameSize = 0, maxUDPPayloadSize = 65535
        public var direction = Direction.bidirectional, isDatagram = false
        public let securityProtocolOptions = sec_protocol_options_t()
        public override init() {}
        public convenience init(alpn: [String]) { self.init(); self.alpn = alpn }
    }
    public struct ApplicationError: ExpressibleByIntegerLiteral, Sendable {
        public let code: UInt64, reason: String?
        public init(code: UInt64, reason: String? = nil) { (self.code, self.reason) = (code, reason) }
        public init(integerLiteral n: UInt64) { self.init(code: n) }
    }
    /// What is known of a connection that is there: there is none.
    public class Metadata: NWProtocolMetadata, @unchecked Sendable {
        public enum KeepAliveBehavior: Equatable, Sendable { case on, off, seconds(Int) }
        public typealias ApplicationError = NWProtocolQUIC.ApplicationError
        override init() { unready("QUIC") }
        public var negotiatedALPN: String? { nil }
        public var localMaxStreamsBidirectional = 0, localMaxStreamsUnidirectional = 0
        public let remoteMaxStreamsBidirectional = 0, remoteMaxStreamsUnidirectional = 0, remoteIdleTimeout = 0, streamIdentifier: UInt64 = 0, usableDatagramFrameSize = 0
        public var securityProtocolMetadata: sec_protocol_metadata_t { unready("QUIC") }
        public var applicationError: ApplicationError = 0, streamApplicationErrorCode: UInt64 = 0, keepAlive = KeepAliveBehavior.off
    }
}
extension NWParameters {
    public convenience init(quic: NWProtocolQUIC.Options) { self.init(); defaultProtocolStack.transportProtocol = quic; note = "attach protocol listener" }
    public class func quic(alpn: [String]) -> NWParameters { NWParameters(quic: .init(alpn: alpn)) }
    public class func quicDatagram(alpn: [String]) -> NWParameters { let o = NWProtocolQUIC.Options(alpn: alpn); o.isDatagram = true; return NWParameters(quic: o) }
    var quic: Bool { defaultProtocolStack.transportProtocol is NWProtocolQUIC.Options }
}

public struct QUIC: MultiplexProtocol {
    public typealias BelowProtocol = UDP
    public struct Metadata: NetworkMetadataProtocol, Sendable {}
    public static func _metadata(_ m: _Came) -> Metadata { Metadata() }
    public var _stack: _Stack { var s = below; s.transport = made.fresh; return s }
    private var made: Made<NWProtocolQUIC.Options>, below = UDP()._stack
    public init(alpn: [String]) { made = Made { NWProtocolQUIC.Options(alpn: alpn) } }
    public init(alpn: [String], @ProtocolStackBuilder<UDP> _ b: () -> UDP) { self.init(alpn: alpn); below = b()._stack }
    private func but(_ change: @escaping (NWProtocolQUIC.Options) -> Void) -> QUIC { var n = self; n.made.changes.append(change); return n }
    public func idleTimeout(_ t: Int) -> QUIC { but { $0.idleTimeout = t } }
    public func initialMaxData(_ n: Int) -> QUIC { but { $0.initialMaxData = n } }
    public func initialMaxBidirectionalStreams(_ n: Int) -> QUIC { but { $0.initialMaxStreamsBidirectional = n } }
    public func initialMaxUnidirectionalStreams(_ n: Int) -> QUIC { but { $0.initialMaxStreamsUnidirectional = n } }
    public func initialMaxStreamDataBidirectionalLocal(_ n: Int) -> QUIC { but { $0.initialMaxStreamDataBidirectionalLocal = n } }
    public func initialMaxStreamDataBidirectionalRemote(_ n: Int) -> QUIC { but { $0.initialMaxStreamDataBidirectionalRemote = n } }
    public func initialMaxStreamDataUnidirectional(_ n: Int) -> QUIC { but { $0.initialMaxStreamDataUnidirectional = n } }
    public func maxDatagramFrameSize(_ n: Int) -> QUIC { but { $0.maxDatagramFrameSize = n } }
    public func maxUDPPayloadSize(_ n: Int) -> QUIC { but { $0.maxUDPPayloadSize = n } }

    public var tls: TLS { TLS(of: self) }
    public struct TLS {
        fileprivate let of: QUIC
        private func but(_ change: @escaping (sec_protocol_options_t) -> Void) -> QUIC { of.but { change($0.securityProtocolOptions) } }
        public func peerAuthentication(_ p: Network.TLS.PeerAuthentication) -> QUIC { but { $0.peer(p) } }
        public func certificateValidator(_ h: @escaping @isolated(any) @Sendable (sec_protocol_metadata_t, sec_trust_t) async -> Bool) -> QUIC { but { $0.judged(h) } }
        public func localIdentity(_ i: sec_identity_t) -> QUIC { but { sec_protocol_options_set_local_identity($0, i) } }
        public func cipherSuites(_ all: [tls_ciphersuite_t]) -> QUIC { but { $0.suites(all) } }
        public func ciphersuiteGroups(_ all: [tls_ciphersuite_group_t]) -> QUIC { but { $0.groups(all) } }
    }

    public final class Stream<ApplicationProtocol: NetworkProtocolOptions>: NetworkChannel<ApplicationProtocol>, @unchecked Sendable {
        public let parent: NetworkConnection<QUIC>
        init(_ p: NetworkConnection<QUIC>) { parent = p; unready("QUIC") }
        private var known: NWProtocolQUIC.Metadata { metadata(definition: NWProtocolQUIC.definition) as! NWProtocolQUIC.Metadata }
        public var streamID: UInt64 { known.streamIdentifier }
        /// The two lowest bits of its number tell.
        public var initiator: QUICStream.Initiator { streamID & 1 == 0 ? .client : .server }
        public var directionality: QUICStream.Directionality { streamID & 2 == 0 ? .bidirectional : .unidirectional }
        public var streamApplicationErrorCode: UInt64 { get { known.streamApplicationErrorCode } set { known.streamApplicationErrorCode = newValue } }
    }
    public final class Datagrams<ApplicationProtocol: NetworkProtocolOptions>: NetworkChannel<ApplicationProtocol>, @unchecked Sendable {
        public let parent: NetworkConnection<QUIC>
        init(_ p: NetworkConnection<QUIC>) { parent = p; unready("QUIC") }
    }
}
/// A stream within a connection, and what may be put over it
public struct QUICStream: StreamProtocol {
    public enum Directionality: Sendable { case bidirectional, unidirectional }
    public enum Initiator: Sendable { case client, server }
    public typealias BelowProtocol = QUIC
    public struct Metadata: NetworkMetadataProtocol, Sendable { public let endOfStream: Bool, other: [NWProtocolMetadata] }
    public static func _metadata(_ m: _Came) -> Metadata { Metadata(endOfStream: m.whole, other: m.protocols) }
    public var _stack: _Stack { _Stack() }
}
public struct QUICDatagram: DatagramProtocol {
    public typealias BelowProtocol = QUIC
    public typealias ContentType = Data
    public typealias LegacyMessage = NWConnection.ContentContext
    public struct Metadata: NetworkMetadataProtocol, Sendable { public let other: [NWProtocolMetadata] }
    public static func _metadata(_ m: _Came) -> Metadata { Metadata(other: m.protocols) }
    public var _stack: _Stack { _Stack() }
}
extension NetworkConnection where ApplicationProtocol == QUIC {
    private var known: NWProtocolQUIC.Metadata { metadata(definition: NWProtocolQUIC.definition) as? NWProtocolQUIC.Metadata ?? unready("QUIC") }
    public var negotiatedALPN: String? { known.negotiatedALPN }
    public var remoteIdleTimeout: Int { known.remoteIdleTimeout }
    public var remoteMaxStreamsBidirectional: Int { known.remoteMaxStreamsBidirectional }
    public var remoteMaxStreamsUnidirectional: Int { known.remoteMaxStreamsUnidirectional }
    public var usableDatagramFrameSize: Int { known.usableDatagramFrameSize }
    public var securityProtocolMetadata: sec_protocol_metadata_t { known.securityProtocolMetadata }
    public var applicationError: NWProtocolQUIC.ApplicationError { get { known.applicationError } set { known.applicationError = newValue } }
    public var keepalive: NWProtocolQUIC.Metadata.KeepAliveBehavior { get { known.keepAlive } set { known.keepAlive = newValue } }
    public var datagrams: QUIC.Datagrams<QUICDatagram> { get async throws { .init(self) } }
    public func openStream(directionality: QUICStream.Directionality = .bidirectional) async throws -> QUIC.Stream<QUICStream> { .init(self) }
    public func openStream<New: OneToOneProtocol>(directionality: QUICStream.Directionality = .bidirectional, @ProtocolStackBuilder<New> _ prepending: (QUICStream) -> New) async throws -> QUIC.Stream<New> { .init(self) }
    public func inboundStreams(_ handler: @escaping @isolated(any) @Sendable (QUIC.Stream<QUICStream>) async throws -> Void) async throws { try await handler(.init(self)) }
    public func inboundStreams<New: OneToOneProtocol>(@ProtocolStackBuilder<New> prepending: @escaping (QUICStream) -> New, _ handler: @escaping @isolated(any) @Sendable (QUIC.Stream<New>) async throws -> Void) async throws { try await handler(.init(self)) }
}

// MARK: DTLS

public struct DTLS: DatagramProtocol {
    public enum PeerAuthentication: Sendable { case none, optional, required }
    public typealias BelowProtocol = UDP
    public typealias ContentType = Data
    public typealias LegacyMessage = NWConnection.ContentContext
    public struct Metadata: NetworkMetadataProtocol, Sendable { public let other: [NWProtocolMetadata] }
    public static func _metadata(_ m: _Came) -> Metadata { Metadata(other: m.protocols) }
    public var _stack: _Stack { below.with(tells: true, made.fresh) }
    private var made = Made { NWProtocolTLS.Options() }, below = UDP()._stack
    public init() {}
    public init(@ProtocolStackBuilder<UDP> _ b: () -> UDP) { below = b()._stack }
    private func but(_ change: @escaping (sec_protocol_options_t) -> Void) -> DTLS { var n = self; n.made.changes.append { change($0.securityProtocolOptions) }; return n }
    public func version(min: tls_protocol_version_t? = nil, max: tls_protocol_version_t? = nil) -> DTLS { but { $0.versions(min, max) } }
    public func applicationProtocols(_ all: [String]) -> DTLS { but { $0.names(all) } }
    public func peerAuthentication(_ p: PeerAuthentication) -> DTLS { but { $0.peer(p == .required ? .required : p == .optional ? .optional : .none) } }
    public func certificateValidator(_ h: @escaping @isolated(any) @Sendable (sec_protocol_metadata_t, sec_trust_t) async -> Bool) -> DTLS { but { $0.judged(h) } }
    public func localIdentity(_ i: sec_identity_t) -> DTLS { but { sec_protocol_options_set_local_identity($0, i) } }
    public func cipherSuites(_ all: [tls_ciphersuite_t]) -> DTLS { but { $0.suites(all) } }
    public func cipherSuiteGroups(_ all: [tls_ciphersuite_group_t]) -> DTLS { but { $0.groups(all) } }
    public func ticketsEnabled(_ b: Bool) -> DTLS { but { sec_protocol_options_set_tls_tickets_enabled($0, b) } }
    public func earlyDataEnabled(_ b: Bool) -> DTLS { if b { unready("DTLS.earlyDataEnabled") }; return self }
}

/// What a stack says of a handshake, in TLS's words
extension sec_protocol_options_t {
    func versions(_ min: tls_protocol_version_t?, _ max: tls_protocol_version_t?) { if let min { sec_protocol_options_set_min_tls_protocol_version(self, min) }; if let max { sec_protocol_options_set_max_tls_protocol_version(self, max) } }
    func names(_ all: [String]) { for p in all { sec_protocol_options_add_tls_application_protocol(self, p) } }
    func peer(_ p: TLS.PeerAuthentication) { sec_protocol_options_set_peer_authentication_required(self, p == .required) }
    func judged(_ h: @escaping @isolated(any) @Sendable (sec_protocol_metadata_t, sec_trust_t) async -> Bool) { sec_protocol_options_set_verify_block(self, { m, t, done in Task { done(await h(m, t)) } }, .global()) }
    func suites(_ all: [tls_ciphersuite_t]) { for s in all { sec_protocol_options_append_tls_ciphersuite(self, s) } }
    func groups(_ all: [tls_ciphersuite_group_t]) { for g in all { sec_protocol_options_append_tls_ciphersuite_group(self, g) } }
}
