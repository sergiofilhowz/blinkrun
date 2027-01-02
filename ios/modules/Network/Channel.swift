import Foundation

// Connections for `async` code (iOS 26): NetworkConnection, NetworkListener and NetworkBrowser, over NWConnection, NWListener and NWBrowser.
// A connection starts with the first thing that is asked of it, and is cancelled when nobody holds it any more, or when a task that waits for it is.
//
// From Apple's public pages, and streams, messages, listeners and who is told of what beside Apple's.

extension NWConnection.ContentContext { fileprivate var _isClose: Bool { protocolMetadata.contains { ($0 as? NWProtocolWebSocket.Metadata)?.opcode == .close } } }
private let channels = DispatchQueue(label: "com.apple.network.channels")

/// Handlers, which may belong to an actor, one after the other in the order of what they are told. Nothing runs before the first of them.
private final class News: @unchecked Sendable {
    private var out: AsyncStream<@Sendable () async -> Void>.Continuation?
    func tell(_ f: @escaping @Sendable () async -> Void) {
        if out == nil { let (s, k) = AsyncStream<@Sendable () async -> Void>.makeStream(); out = k; Task { for await f in s { await f() } } }
        out!.yield(f)
    }
    deinit { out?.finish() }
}

public class NetworkChannel<ApplicationProtocol: NetworkProtocolOptions>: Hashable, Identifiable, CustomDebugStringConvertible, @unchecked Sendable {
    public enum State: Equatable, Sendable {
        case setup, waiting(NWError), preparing, ready, failed(NWError), cancelled
        init(_ s: NWConnection.State) { self = switch s { case .setup: .setup; case .waiting(let e): .waiting(e); case .preparing: .preparing; case .ready: .ready; case .failed(let e): .failed(e); case .cancelled: .cancelled } }
    }
    let inner: NWConnection
    fileprivate let news = News()
    fileprivate var heard: (@Sendable (State) -> Void)?
    /// Those that wait for it to be there
    private var waits: [CheckedContinuation<Void, any Error>] = []
    init(_ c: NWConnection) {
        inner = c
        c.stateUpdateHandler = { [weak self] s in
            guard let self else { return }
            heard?(State(s))
            let all = waits
            switch s {
            case .ready: waits = []; for k in all { k.resume() }
            case .failed(let e): waits = []; for k in all { k.resume(throwing: e) }
            case .cancelled: waits = []; for k in all { k.resume(throwing: NWError.posix(.ECANCELED)) }
            default: break
            }
        }
    }
    /// Returns when it is there. What it waits with is looked at where the connection tells of its states.
    private func ready() async throws {
        begin()
        try await withCheckedThrowingContinuation { (k: CheckedContinuation<Void, any Error>) in
            channels.async { [self] in
                switch inner.state { case .ready: k.resume(); case .failed(let e): k.resume(throwing: e); case .cancelled: k.resume(throwing: NWError.posix(.ECANCELED)); default: waits.append(k) }
            }
        }
    }
    deinit { inner.cancel() }
    public static func == (a: NetworkChannel, b: NetworkChannel) -> Bool { a === b }
    public func hash(into h: inout Hasher) { h.combine(ObjectIdentifier(self)) }
    /// The number that it goes by in what is written of it
    public var id: String { inner.debugDescription.split(separator: " ").first.map { String($0.dropFirst(2)) } ?? "" }
    public var debugDescription: String { inner.debugDescription }
    public var maximumDatagramSize: Int { inner.maximumDatagramSize }
    public var parameters: NWParameters { inner.parameters }
    public var state: State { State(inner.state) }
    public func metadata(definition d: NWProtocolDefinition) -> NWProtocolMetadata? { inner.metadata(definition: d) }
    public func establishmentReport() async throws -> NWConnection.EstablishmentReport {
        try await ready()
        let c = inner
        return try await withCheckedThrowingContinuation { (k: CheckedContinuation<NWConnection.EstablishmentReport, any Error>) in
            c.requestEstablishmentReport(queue: channels) { if let r = $0 { k.resume(returning: r) } else { k.resume(throwing: NWError.posix(.ENOTCONN)) } }
        }
    }
    /// It begins where it is asked for, and so nothing has gone yet.
    public func dataTransferReport() async throws -> NWConnection.DataTransferReport {
        try await ready()
        let r = inner.startDataTransferReport()
        return await withCheckedContinuation { k in r.collect(queue: channels) { k.resume(returning: $0) } }
    }

    func begin() { inner.start(queue: channels) }
    private typealias Piece = (bytes: Data?, came: _Came)
    /// The end of the stream, where what came before it was given
    private var end: _Came?
    private func took(_ ask: @escaping @Sendable (NWConnection, @escaping NWConnection.Received) -> Void) async throws -> Piece {
        begin()
        let c = inner
        return try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { (k: CheckedContinuation<Piece, any Error>) in
                ask(c) { d, x, whole, e in
                    guard let e, d == nil, x?._isClose != true else { return k.resume(returning: (d, _Came(context: x, whole: whole))) }
                    // Who hears of the states hears first of the one that it fails with, and last of the end.
                    if e == .posix(.ECANCELED) { k.resume(throwing: e) } else { channels.async { k.resume(throwing: e) } }
                }
            }
        } onCancel: { c.cancel() }
    }
    fileprivate func piece(_ least: Int, _ most: Int) async throws -> ApplicationProtocol.Message<Data> {
        if let e = end { end = nil; return (Data(), ApplicationProtocol._metadata(e)) }
        var p = try await took { $0.receive(minimumIncompleteLength: least, maximumLength: most, completion: $1) }
        // That the stream ends with what came is said by itself, after it.
        if p.came.whole, let n = p.bytes?.count, n >= least, n > 0 { end = p.came; p.came = _Came(context: .init(identifier: "Stream", metadata: p.came.protocols), whole: false) }
        return (p.bytes ?? Data(), ApplicationProtocol._metadata(p.came))
    }
    /// A whole message; nil after the last one
    fileprivate func message(counted: Bool) async throws -> ApplicationProtocol.Message<Data>? {
        while true {
            var p: Piece
            do { p = try await took { $0.receiveMessage(completion: $1) } } catch NWError.posix(.ENODATA) { throw NWError.posix(.EINVAL) }
            guard p.bytes != nil || p.came.message != nil || !p.came.protocols.isEmpty else { return nil }
            if p.bytes == nil, p.came.context?._isClose == true { if counted { continue }; return nil }
            if counted { p.came.size = p.bytes?.count ?? 0 }
            return (p.bytes ?? Data(), ApplicationProtocol._metadata(p.came))
        }
    }
    fileprivate func one() async throws -> ApplicationProtocol.Message<Data> { if let m = try await message(counted: false) { return m }; throw NWError.posix(.EINVAL) }
    fileprivate func put(_ d: Data?, _ m: [NWProtocolMetadata], last: Bool = false, whole: Bool = true, in given: NWConnection.ContentContext? = nil) async throws {
        begin()
        let c = inner, x = given ?? .init(identifier: "Message", isFinal: last, metadata: m)
        try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { (k: CheckedContinuation<Void, any Error>) in
                c.send(content: d, contentContext: x, isComplete: whole, completion: .contentProcessed { e in if let e { k.resume(throwing: e) } else { k.resume() } })
            }
        } onCancel: { c.cancel() }
    }
    fileprivate func drop(_ d: Data?, _ m: [NWProtocolMetadata], last: Bool = false) { begin(); inner.send(content: d, contentContext: .init(identifier: "Message", isFinal: last, metadata: m), isComplete: true, completion: .idempotent) }
}

// MARK: Streams

private func bytes<V: NetworkFixedWidthInteger>(_ v: V) -> Data { withUnsafeBytes(of: v.bigEndian) { Data($0) } }
extension NetworkChannel where ApplicationProtocol: StreamProtocol {
    public func send<Content: DataProtocol>(_ content: Content, endOfStream: Bool = false, @ProtocolMetadataBuilder metadata builder: () -> [NWProtocolMetadata] = { [] }) async throws { try await put(Data(content), builder(), last: endOfStream) }
    public func send<Value: NetworkFixedWidthInteger>(_ value: Value, endOfStream: Bool = false, @ProtocolMetadataBuilder metadata builder: () -> [NWProtocolMetadata] = { [] }) async throws { try await put(bytes(value), builder(), last: endOfStream) }
    public func sendIdempotent<Content: DataProtocol>(_ content: Content, endOfStream: Bool = false, @ProtocolMetadataBuilder metadata builder: () -> [NWProtocolMetadata] = { [] }) { drop(Data(content), builder(), last: endOfStream) }
    public func sendIdempotent<Value: NetworkFixedWidthInteger>(_ value: Value, endOfStream: Bool = false, @ProtocolMetadataBuilder metadata builder: () -> [NWProtocolMetadata] = { [] }) { drop(bytes(value), builder(), last: endOfStream) }
    public func receive(atLeast: Int = 1, atMost: Int) async throws -> ApplicationProtocol.Message<Data> { try await piece(atLeast, atMost) }
    /// At the end of the stream it is what there was.
    public func receive(exactly n: Int) async throws -> ApplicationProtocol.Message<Data> { try await piece(n, n) }
    public func receive<Value: NetworkFixedWidthInteger>(as type: Value.Type) async throws -> ApplicationProtocol.Message<Value> {
        let m = try await receive(exactly: MemoryLayout<Value>.size)
        // (Where the stream ends within it the program ends, as Apple's does.)
        return (m.content.withUnsafeBytes { Value(bigEndian: $0.loadUnaligned(as: Value.self)) }, m.metadata)
    }
}

// MARK: Messages

extension NetworkChannel where ApplicationProtocol: MessageProtocol {
    public var messages: AsyncThrowingStream<ApplicationProtocol.Message<ApplicationProtocol.ContentType>, any Error> {
        AsyncThrowingStream { [self] in
            do {
                // (Coder's and those of datagrams end; the others throw where they do.)
                guard let m = try await message(counted: true) else { if ApplicationProtocol._endsQuietly { return nil }; throw NWError.posix(.EINVAL) }
                return (try ApplicationProtocol._content(m.content), m.metadata)
            } catch { if case .waiting = state { return nil }; throw error }
        }
    }
}
extension NetworkChannel where ApplicationProtocol: DatagramProtocol {
    public func send<Content: DataProtocol>(_ content: Content, @ProtocolMetadataBuilder metadata builder: () -> [NWProtocolMetadata] = { [] }) async throws { try await put(Data(content), builder()) }
    public func receive() async throws -> ApplicationProtocol.Message<Data> { try await one() }
}
extension NetworkChannel where ApplicationProtocol == TLV {
    private func kind(_ n: Int) -> NWProtocolFramer.Message { let m = NWProtocolFramer.Message(definition: Heads.definition); m["type"] = n; return m }
    public func send<Content: DataProtocol>(_ content: Content, type: Int, lastMessage: Bool = false, @ProtocolMetadataBuilder metadata builder: () -> [NWProtocolMetadata] = { [] }) async throws { try await put(Data(content), [kind(type)] + builder(), last: lastMessage) }
    public func sendIdempotent<Content: DataProtocol>(_ content: Content, type: Int, lastMessage: Bool = false, @ProtocolMetadataBuilder metadata builder: () -> [NWProtocolMetadata] = { [] }) { drop(Data(content), [kind(type)] + builder(), last: lastMessage) }
    public func receive() async throws -> ApplicationProtocol.Message<Data> { try await one() }
}
extension NetworkChannel {
    public func send<Sending: Encodable, Receiving: Decodable, CoderType: NetworkCoder>(_ content: Sending, @ProtocolMetadataBuilder metadata builder: () -> [NWProtocolMetadata] = { [] }) async throws where ApplicationProtocol == Coder<Sending, Receiving, CoderType> {
        try await put(CoderType().makeEncoder().encode(content), builder())
    }
    public func receive<Sending: Encodable, Receiving: Decodable, CoderType: NetworkCoder>() async throws -> ApplicationProtocol.Message<Receiving> where ApplicationProtocol == Coder<Sending, Receiving, CoderType> {
        let m = try await one()
        return (try ApplicationProtocol._content(m.content), m.metadata)
    }
    public func send<T: FramerProtocol>(_ content: Data, lastMessage: Bool = false, metadata: NWProtocolFramer.Message? = nil, @ProtocolMetadataBuilder other builder: () -> [NWProtocolMetadata] = { [] }) async throws where ApplicationProtocol == Framer<T> {
        try await put(content, (metadata.map { [$0] } ?? []) + builder(), last: lastMessage)
    }
    public func receive<T: FramerProtocol>() async throws -> ApplicationProtocol.Message<Data> where ApplicationProtocol == Framer<T> { try await one() }
}
extension NetworkChannel where ApplicationProtocol == WebSocket {
    private func word(_ o: NWProtocolWebSocket.Opcode) -> NWProtocolMetadata { NWProtocolWebSocket.Metadata(opcode: o) }
    public func send<Content: DataProtocol>(_ content: Content, @ProtocolMetadataBuilder metadata builder: () -> [NWProtocolMetadata] = { [] }) async throws { try await put(Data(content), [word(.binary)] + builder()) }
    public func send(_ content: String, @ProtocolMetadataBuilder metadata builder: () -> [NWProtocolMetadata] = { [] }) async throws { try await put(Data(content.utf8), [word(.text)] + builder()) }
    public func sendIdempotent<Content: DataProtocol>(_ content: Content, @ProtocolMetadataBuilder metadata builder: () -> [NWProtocolMetadata] = { [] }) { drop(Data(content), [word(.binary)] + builder()) }
    public func sendIdempotent(_ content: String, @ProtocolMetadataBuilder metadata builder: () -> [NWProtocolMetadata] = { [] }) { drop(Data(content.utf8), [word(.text)] + builder()) }
    public func ping<Content: DataProtocol>(_ content: Content? = nil, @ProtocolMetadataBuilder metadata builder: () -> [NWProtocolMetadata] = { [] }) async throws { try await put(content.map { Data($0) }, [word(.ping)] + builder()) }
    public func pong<Content: DataProtocol>(_ content: Content? = nil, @ProtocolMetadataBuilder metadata builder: () -> [NWProtocolMetadata] = { [] }) async throws { try await put(content.map { Data($0) }, [word(.pong)] + builder()) }
    public func close(code: NWProtocolWebSocket.CloseCode = .protocolCode(.normalClosure), reason: String? = nil, @ProtocolMetadataBuilder metadata builder: () -> [NWProtocolMetadata] = { [] }) async throws {
        let m = NWProtocolWebSocket.Metadata(opcode: .close)
        m.closeCode = code
        try await put(reason.map { Data($0.utf8) }, [m] + builder())
    }
    public func receive() async throws -> ApplicationProtocol.Message<Data> { try await one() }
    public func startReceive(_ handler: ((Int, Int) async throws -> ApplicationProtocol.Message<Data>) async throws -> Void) async throws { try await handler { try await self.piece($0, $1) } }
    public func startSend<Content: DataProtocol>(_ content: Content, @ProtocolMetadataBuilder metadata builder: () -> [NWProtocolMetadata] = { [] }, handler: ((Content, Bool) async throws -> Void) async throws -> Void) async throws {
        let x = NWConnection.ContentContext(identifier: "Message", metadata: [word(.binary)] + builder())
        try await put(Data(content), [], whole: false, in: x)
        try await handler { try await self.put(Data($0), [], whole: $1, in: x) }
    }
    public func startSend(_ content: String, @ProtocolMetadataBuilder metadata builder: () -> [NWProtocolMetadata] = { [] }, handler: ((String, Bool) async throws -> Void) async throws -> Void) async throws {
        let x = NWConnection.ContentContext(identifier: "Message", metadata: [word(.text)] + builder())
        try await put(Data(content.utf8), [], whole: false, in: x)
        try await handler { try await self.put(Data($0.utf8), [], whole: $1, in: x) }
    }
}

// MARK: A connection

extension NetworkChannel {
    fileprivate func onPath(_ f: @escaping @Sendable (NWPath) async -> Void) { inner.pathUpdateHandler = { [weak self] p in self?.news.tell { await f(p) } } }
    fileprivate func onViability(_ f: @escaping @Sendable (Bool) async -> Void) {
        // That it is when it begins is no news.
        nonisolated(unsafe) var was = true
        inner.viabilityUpdateHandler = { [weak self] b in guard let self, b != was else { return }; was = b; news.tell { await f(b) } }
    }
    fileprivate func onBetterPath(_ f: @escaping @Sendable (Bool) async -> Void) { inner.betterPathUpdateHandler = { [weak self] b in self?.news.tell { await f(b) } } }
}
/// For a stream of one that has many, which is a channel and no connection
extension NetworkChannel where ApplicationProtocol == QUICStream {
    @available(iOS 27.0, *) @discardableResult public func onPathUpdate(_ handler: @escaping @isolated(any) @Sendable (NetworkChannel, NWPath) -> Void) -> Self { onPath { [weak self] p in if let self { await handler(self, p) } }; return self }
    @available(iOS 27.0, *) @discardableResult public func onViabilityUpdate(_ handler: @escaping @isolated(any) @Sendable (NetworkChannel, Bool) -> Void) -> Self { onViability { [weak self] b in if let self { await handler(self, b) } }; return self }
    @available(iOS 27.0, *) @discardableResult public func onBetterPathUpdate(_ handler: @escaping @isolated(any) @Sendable (NetworkChannel, Bool) -> Void) -> Self { onBetterPath { [weak self] b in if let self { await handler(self, b) } }; return self }
}

/// What a connection can be made to
public protocol Connectable { var _endpoint: NWEndpoint { get } }
public struct UnexpectedEndpointType: Error { public let endpoint: NWEndpoint; public init(endpoint e: NWEndpoint) { endpoint = e } }

public final class NetworkConnection<ApplicationProtocol: NetworkProtocolOptions>: NetworkChannel<ApplicationProtocol>, @unchecked Sendable {
    fileprivate convenience init(_ e: NWEndpoint, _ s: _Stack) { let p = NWParameters(); s.put(on: p); self.init(NWConnection(to: e, using: p)) }
    public var currentPath: NWPath? { inner.currentPath }
    public var localEndpoint: NWEndpoint? { currentPath?.localEndpoint }
    public var remoteEndpoint: NWEndpoint? { currentPath?.remoteEndpoint ?? inner.endpoint }
    /// Whoever asks something of it starts it as well; once it runs, this does nothing.
    @discardableResult public func start() -> Self { begin(); return self }
    public func tryNextEndpoint() { inner.cancelCurrentEndpoint() }
    @discardableResult public func onStateUpdate(_ handler: @escaping @isolated(any) @Sendable (NetworkConnection<ApplicationProtocol>, NetworkChannel<ApplicationProtocol>.State) -> Void) -> Self {
        heard = { [weak self] s in guard let self else { return }; news.tell { await handler(self, s) } }
        return self
    }
}
extension NetworkConnection where ApplicationProtocol: OneToOneProtocol {
    public convenience init(to endpoint: NWEndpoint, @ProtocolStackBuilder<ApplicationProtocol> using builder: () -> ApplicationProtocol) { self.init(endpoint, builder()._stack) }
    public convenience init(to endpoint: NWEndpoint, using builder: NWParametersBuilder<ApplicationProtocol>) { self.init(NWConnection(to: endpoint, using: builder.whole)) }
    public convenience init(to provider: any Connectable, @ProtocolStackBuilder<ApplicationProtocol> using builder: () -> ApplicationProtocol) { self.init(provider._endpoint, builder()._stack) }
    public convenience init(to provider: any Connectable, using builder: NWParametersBuilder<ApplicationProtocol>) { self.init(NWConnection(to: provider._endpoint, using: builder.whole)) }
}
/// The same for one that has many streams
extension NetworkConnection where ApplicationProtocol: MultiplexProtocol {
    public convenience init(to endpoint: NWEndpoint, @ProtocolStackBuilder<ApplicationProtocol> using builder: () -> ApplicationProtocol) { self.init(endpoint, builder()._stack) }
    public convenience init(to endpoint: NWEndpoint, using builder: NWParametersBuilder<ApplicationProtocol>) { self.init(NWConnection(to: endpoint, using: builder.whole)) }
    public convenience init(to provider: any Connectable, @ProtocolStackBuilder<ApplicationProtocol> using builder: () -> ApplicationProtocol) { self.init(provider._endpoint, builder()._stack) }
    public convenience init(to provider: any Connectable, using builder: NWParametersBuilder<ApplicationProtocol>) { self.init(NWConnection(to: provider._endpoint, using: builder.whole)) }
}
extension NetworkConnection {
    @discardableResult public func onPathUpdate(_ handler: @escaping @isolated(any) @Sendable (NetworkConnection<ApplicationProtocol>, NWPath) -> Void) -> Self {
        onPath { [weak self] p in if let self { await handler(self, p) } }
        return self
    }
    @discardableResult public func onViabilityUpdate(_ handler: @escaping @isolated(any) @Sendable (NetworkConnection<ApplicationProtocol>, Bool) -> Void) -> Self {
        onViability { [weak self] b in if let self { await handler(self, b) } }
        return self
    }
    @discardableResult public func onBetterPathUpdate(_ handler: @escaping @isolated(any) @Sendable (NetworkConnection<ApplicationProtocol>, Bool) -> Void) -> Self {
        onBetterPath { [weak self] b in if let self { await handler(self, b) } }
        return self
    }
}
private func during<P>(_ c: NetworkConnection<P>, _ handler: (NetworkConnection<P>) async throws -> Void) async throws { defer { c.inner.cancel() }; try await handler(c) }
public nonisolated(nonsending) func withNetworkConnection<ApplicationProtocol: OneToOneProtocol>(to endpoint: NWEndpoint, @ProtocolStackBuilder<ApplicationProtocol> using builder: () -> ApplicationProtocol, _ handler: (NetworkConnection<ApplicationProtocol>) async throws -> Void) async throws { try await during(NetworkConnection(to: endpoint, using: builder), handler) }
public nonisolated(nonsending) func withNetworkConnection<ApplicationProtocol: OneToOneProtocol>(to endpoint: NWEndpoint, using builder: NWParametersBuilder<ApplicationProtocol>, _ handler: (NetworkConnection<ApplicationProtocol>) async throws -> Void) async throws { try await during(NetworkConnection(to: endpoint, using: builder), handler) }
public nonisolated(nonsending) func withNetworkConnection<ApplicationProtocol: MultiplexProtocol>(to endpoint: NWEndpoint, @ProtocolStackBuilder<ApplicationProtocol> using builder: () -> ApplicationProtocol, _ handler: (NetworkConnection<ApplicationProtocol>) async throws -> Void) async throws { try await during(NetworkConnection(to: endpoint, using: builder), handler) }
public nonisolated(nonsending) func withNetworkConnection<ApplicationProtocol: MultiplexProtocol>(to endpoint: NWEndpoint, using builder: NWParametersBuilder<ApplicationProtocol>, _ handler: (NetworkConnection<ApplicationProtocol>) async throws -> Void) async throws { try await during(NetworkConnection(to: endpoint, using: builder), handler) }

// MARK: A listener

public protocol ListenerProvider { var service: NWListener.Service { get } }
public struct BonjourListenerProvider: ListenerProvider {
    public let service: NWListener.Service
    public init(name: String? = nil, type: String, domain: String? = nil, txtRecord: NWTXTRecord? = nil) { var s = NWListener.Service(name: name, type: type, domain: domain); s.txtRecordObject = txtRecord; service = s }
}
extension ListenerProvider where Self == BonjourListenerProvider { public static func bonjour(name: String? = nil, type: String, domain: String? = nil, txtRecord: NWTXTRecord? = nil) -> BonjourListenerProvider { .init(name: name, type: type, domain: domain, txtRecord: txtRecord) } }

public final class NetworkListener<ApplicationProtocol: NetworkProtocolOptions>: CustomDebugStringConvertible, @unchecked Sendable {
    public enum State: Equatable, Sendable { case setup, waiting(NWError), ready, failed(NWError), cancelled }
    public enum ServiceRegistrationChange: Sendable { case add(NWEndpoint), remove(NWEndpoint) }
    public typealias StateUpdateHandler = @isolated(any) @Sendable (NetworkListener<ApplicationProtocol>, NetworkListener<ApplicationProtocol>.State) -> Void
    public typealias ServiceRegistrationUpdateHandler = @isolated(any) @Sendable (NetworkListener<ApplicationProtocol>, NetworkListener<ApplicationProtocol>.ServiceRegistrationChange) -> Void
    private let inner: NWListener, news = News()
    private var heard: StateUpdateHandler?, runs: [AsyncThrowingStream<NWConnection, any Error>.Continuation] = []
    private init(_ p: NWParameters, _ s: (any ListenerProvider)?) throws { inner = try NWListener(using: p); inner.service = s?.service }
    public convenience init(for provider: (any ListenerProvider)? = nil, @ProtocolStackBuilder<ApplicationProtocol> using builder: () -> ApplicationProtocol) throws { let p = NWParameters(); builder()._stack.put(on: p); try self.init(p, provider) }
    public convenience init(for provider: (any ListenerProvider)? = nil, using builder: NWParametersBuilder<ApplicationProtocol>) throws { try self.init(builder.whole, provider) }
    deinit { inner.cancel() }
    public var debugDescription: String { inner.debugDescription }
    /// There is one when it is known.
    public var port: NWEndpoint.Port? { inner.port == .any ? nil : inner.port }
    public var service: NWListener.Service? { get { inner.service } set { inner.service = newValue } }
    public var newConnectionLimit: Int { get { inner.newConnectionLimit } set { inner.newConnectionLimit = newValue } }
    public func newConnectionLimit(_ n: Int) -> Self { newConnectionLimit = n; return self }
    @discardableResult public func onStateUpdate(_ handler: @escaping @isolated(any) @Sendable (NetworkListener<ApplicationProtocol>, NetworkListener<ApplicationProtocol>.State) -> Void) -> Self { heard = handler; return self }
    @discardableResult public func onServiceRegistrationUpdate(_ handler: @escaping @isolated(any) @Sendable (NetworkListener<ApplicationProtocol>, NetworkListener<ApplicationProtocol>.ServiceRegistrationChange) -> Void) -> Self {
        inner.serviceRegistrationUpdateHandler = { [weak self] c in guard let self else { return }; let one: ServiceRegistrationChange = switch c { case .add(let e): .add(e); case .remove(let e): .remove(e) }; news.tell { await handler(self, one) } }
        return self
    }
    public func run(_ handler: @escaping @isolated(any) @Sendable (NetworkConnection<ApplicationProtocol>) async throws -> Void) async throws {
        // Who runs it last has the connections; the others wait until they are cancelled.
        let (all, k) = AsyncThrowingStream<NWConnection, any Error>.makeStream(), isFirst = runs.isEmpty
        runs.append(k)
        inner.newConnectionHandler = { k.yield($0) }
        inner.stateUpdateHandler = { [weak self] s in
            guard let self else { return }
            let now: State = switch s { case .setup: .setup; case .waiting(let e): .waiting(e); case .ready: .ready; case .failed(let e): .failed(e); case .cancelled: .cancelled }
            if let heard { news.tell { await heard(self, now) } }
            switch s { case .failed(let e): for k in runs { k.finish(throwing: e) }; case .cancelled: for k in runs { k.finish() }; default: break }
        }
        inner.start(queue: channels)
        let l = inner
        try await withTaskCancellationHandler {
            try await withThrowingDiscardingTaskGroup { g in
                for try await c in all { let n = NetworkConnection<ApplicationProtocol>(c); g.addTask { defer { n.inner.cancel() }; try? await handler(n) } }
                g.cancelAll()
            }
        } onCancel: { if isFirst { l.cancel() } else { k.finish() } }
    }
}

// MARK: A browser

public protocol BrowserProvider: Sendable {
    associatedtype Endpoint: Connectable
    var _descriptor: NWBrowser.Descriptor { get }
    func _endpoint(_ r: NWBrowser.Result) -> Endpoint?
}
public struct Bonjour: BrowserProvider {
    public struct Endpoint: Connectable, CustomStringConvertible, Hashable, Identifiable, Sendable {
        public let name: String, type: String, domain: String, txtRecord: NWTXTRecord, result: NWBrowser.Result
        public var nwEndpoint: NWEndpoint { result.endpoint }
        public var _endpoint: NWEndpoint { nwEndpoint }
        public var id: String { description }
        public var description: String { "\(nwEndpoint)" }
        public static func == (a: Endpoint, b: Endpoint) -> Bool { a.result == b.result }
        public func hash(into h: inout Hasher) { h.combine(result) }
    }
    let type: String, domain: String?, tells: Bool
    public var _descriptor: NWBrowser.Descriptor { tells ? .bonjourWithTXTRecord(type: type, domain: domain) : .bonjour(type: type, domain: domain) }
    public func _endpoint(_ r: NWBrowser.Result) -> Endpoint? {
        guard case .service(let n, let t, let d, _) = r.endpoint else { return nil }
        var text = NWTXTRecord()
        if case .bonjour(let x) = r.metadata { text = x }
        return Endpoint(name: n, type: t, domain: d, txtRecord: text, result: r)
    }
}
extension BrowserProvider where Self == Bonjour { public static func bonjour(_ type: String, domain: String? = nil, includeTxtRecord: Bool = false) -> Bonjour { Bonjour(type: type, domain: domain, tells: includeTxtRecord) } }

public final class NetworkBrowser<Provider: BrowserProvider>: CustomDebugStringConvertible, @unchecked Sendable {
    public enum State: Equatable, Sendable { case setup, waiting(NWError), ready, failed(NWError), cancelled }
    public enum RunResult<T> { case `continue`, finish(T) }
    public typealias StateUpdateHandler = @isolated(any) @Sendable (NetworkBrowser<Provider>, NetworkBrowser<Provider>.State) -> Void
    private let inner: NWBrowser, provider: Provider, news = News()
    private var ran = false, heard: StateUpdateHandler?
    public init(for p: Provider, using parameters: NWParameters? = nil) { (provider, inner) = (p, NWBrowser(for: p._descriptor, using: parameters ?? NWParameters())) }
    deinit { inner.cancel() }
    public var debugDescription: String { inner.debugDescription }
    @discardableResult public func onStateUpdate(_ handler: @escaping @isolated(any) @Sendable (NetworkBrowser<Provider>, NetworkBrowser<Provider>.State) -> Void) -> Self { heard = handler; return self }
    public func run<Return>(_ handler: @escaping @isolated(any) @Sendable ([Provider.Endpoint]) async throws -> NetworkBrowser<Provider>.RunResult<Return>) async throws -> Return {
        if ran { throw NWError.posix(.EINVAL) }
        ran = true
        let (all, k) = AsyncThrowingStream<[Provider.Endpoint], any Error>.makeStream(), p = provider, b = inner
        b.browseResultsChangedHandler = { now, _ in k.yield(now.compactMap { p._endpoint($0) }) }
        b.stateUpdateHandler = { [weak self] s in
            guard let self else { return }
            let now: State = switch s { case .setup: .setup; case .waiting(let e): .waiting(e); case .ready: .ready; case .failed(let e): .failed(e); case .cancelled: .cancelled }
            if let heard { news.tell { await heard(self, now) } }
            switch s { case .failed(let e): k.finish(throwing: e); case .cancelled: k.finish(); default: break }
        }
        b.start(queue: channels)
        defer { b.cancel() }
        return try await withTaskCancellationHandler {
            for try await one in all { if case .finish(let r) = try await handler(one) { return r } }
            throw CancellationError()
        } onCancel: { b.cancel() }
    }
    public func run(_ handler: @escaping @isolated(any) @Sendable ([Provider.Endpoint]) async throws -> Void) async throws {
        let _: Never = try await run { all in try await handler(all); return .continue }
    }
}
