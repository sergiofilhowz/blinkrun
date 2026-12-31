@_spi(Modules) import BlinkrunFoundation

// Connections and listeners, over the computer's own sockets: TCP, and WebSocket on it. TLS and UDP say that they aren't ready.

private func number(_ e: Int32) -> NWError { .posix(POSIXErrorCode(rawValue: e) ?? .EIO) }

public final class NWConnection: @unchecked Sendable {
    public enum State: Equatable, Sendable { case setup, waiting(NWError), preparing, ready, failed(NWError), cancelled }
    public final class ContentContext: @unchecked Sendable {
        public let identifier: String, isFinal: Bool, protocolMetadata: [NWProtocolMetadata]
        public init(identifier: String, expiration: UInt64 = 0, priority: Double = 0.5, isFinal: Bool = false, antecedent: ContentContext? = nil, metadata: [NWProtocolMetadata]? = nil) { (self.identifier, self.isFinal, protocolMetadata) = (identifier, isFinal, metadata ?? []) }
        public static let defaultMessage = ContentContext(identifier: "Default message"), finalMessage = ContentContext(identifier: "Final message", isFinal: true), defaultStream = ContentContext(identifier: "Default stream")
        public func protocolMetadata(definition d: NWProtocolDefinition) -> NWProtocolMetadata? { d === NWProtocolWebSocket.definition ? protocolMetadata.first { $0 is NWProtocolWebSocket.Metadata } : nil }
    }
    public enum SendCompletion { case contentProcessed(@Sendable (NWError?) -> Void), idempotent }
    public typealias Received = @Sendable (Data?, ContentContext?, Bool, NWError?) -> Void

    public let endpoint: NWEndpoint, parameters: NWParameters
    public var stateUpdateHandler: (@Sendable (State) -> Void)?, pathUpdateHandler: (@Sendable (NWPath) -> Void)?, viabilityUpdateHandler: (@Sendable (Bool) -> Void)?, betterPathUpdateHandler: (@Sendable (Bool) -> Void)?
    private let work = DispatchQueue(label: "blinkrun.network"), lock = NSLock()
    private var now = State.setup, wire: Wire?, to: DispatchQueue?, taken: Int32?
    public var state: State { lock.withLock { now } }
    public private(set) var queue: DispatchQueue?
    public var currentPath: NWPath? { NWPathMonitor.network }
    public init(to e: NWEndpoint, using p: NWParameters) { (endpoint, parameters) = (e, p) }
    public convenience init(host: NWEndpoint.Host, port: NWEndpoint.Port, using p: NWParameters) { self.init(to: .hostPort(host: host, port: port), using: p) }
    init(_ fd: Int32, _ from: NWEndpoint, _ p: NWParameters) { (endpoint, parameters, taken) = (from, p, fd) }
    deinit { if let t = taken { close(t) }; if let w = wire { work.async { w.end() } } }

    private func become(_ s: State) { lock.withLock { now = s }; if let q = to { q.async { [weak self] in self?.stateUpdateHandler?(s) } } }
    private var over: Bool { switch state { case .cancelled, .failed: true; default: false } }
    /// One that has started lives until it ends, whether or not anybody else keeps it.
    private var alive: NWConnection?
    public func start(queue q: DispatchQueue) {
        queue = q
        work.async { [self] in
            to = q
            guard case .setup = state else { return }
            alive = self
            if parameters.tls { unready("a connection with TLS") as Void }
            if parameters.udp { unready("a connection by UDP") as Void }
            become(.preparing)
            if let fd = taken { taken = nil; return begin(Wire(fd, work), false) }
            let (host, port): (String, UInt16)
            switch endpoint {
            case .hostPort(let h, let p): (host, port) = ("\(h)", p.rawValue)
            case .url(let u): if u.scheme == "wss" || u.scheme == "https" { unready("a connection with TLS") as Void }; (host, port) = (u.host ?? "", UInt16(u.port ?? 80))
            default: unready("a connection to \(endpoint)")
            }
            dial(host, port, on: work) { [weak self] found in
                guard let self, !over else { if case .success(let w) = found { w.end() }; return }
                switch found {
                case .success(let w): wire = w; begin(w, true)
                // When none answers it waits, as a phone's does, until it is cancelled.
                case .failure(.name(let e)): become(.waiting(.dns(e == 0 ? -2 : e)))
                case .failure(.socket(let e)): become(.waiting(number(e)))
                }
            }
        }
    }
    private func begin(_ w: Wire, _ dialled: Bool) {
        if !dialled { var one: Int32 = 1; setsockopt(w.fd, IPPROTO_TCP, Int32(TCP_NODELAY), &one, 4) }
        w.heard = { [weak self] d in guard let self else { return }; heard(d) }
        came = WebSocketFrames(client: dialled)
        shaking = parameters.webSocket != nil
        if !dialled { wire = w; w.start() }
        if shaking { if dialled { hello(w) } } else { become(.ready); feed() }
    }
    public func cancel() { work.async { [self] in guard !over else { return }; end(.cancelled, .posix(.ECANCELED)) } }
    public func forceCancel() { cancel() }
    public func restart() {}
    private func end(_ s: State, _ e: NWError) {
        if s == .cancelled, socket != nil, !shaking, !saidBye { wire?.finish() }
        wire?.end(); wire = nil
        become(s)
        let all = asked, unsent = early
        (asked, early) = ([], [])
        for a in all { answer(a, nil, nil, false, e) }
        for one in unsent { one.1(e) }
        if let t = taken { close(t); taken = nil }
        alive = nil
    }

    // MARK: What comes

    private struct Asked { let least: Int, most: Int, whole: Bool, done: Received }
    private var got: Data { get { came.got } set { came.got = newValue } }
    private var asked: [Asked] = [], ended = false, shaking = false, saidBye = false
    private var came = WebSocketFrames(client: false), messages: [(NWProtocolWebSocket.Opcode, Data)] = []
    private var socket: NWProtocolWebSocket.Options? { parameters.webSocket }
    private func answer(_ a: Asked, _ d: Data?, _ c: ContentContext?, _ whole: Bool, _ e: NWError?) { to?.async { a.done(d, c, whole, e) } }
    public func receive(minimumIncompleteLength least: Int, maximumLength most: Int, completion: @escaping Received) { ask(Asked(least: least, most: most, whole: false, done: completion)) }
    public func receiveMessage(completion: @escaping Received) { ask(Asked(least: 1, most: .max, whole: true, done: completion)) }
    private func ask(_ a: Asked) { work.async { [self] in if over { return answer(a, nil, nil, false, .posix(.ECANCELED)) }; asked.append(a); feed() } }
    private func heard(_ d: Data?) {
        if let d { came.got += d } else { ended = true; alive = nil }
        if shaking { shake() }
        if socket != nil, !shaking { frames() }
        feed()
    }
    private func feed() {
        while let a = asked.first {
            if socket != nil {
                guard !messages.isEmpty else { if ended { asked.removeFirst(); answer(a, nil, .finalMessage, true, .posix(.ENOTCONN)); continue }; return }
                let (o, d) = messages.removeFirst()
                asked.removeFirst()
                answer(a, d, ContentContext(identifier: "WebSocket", metadata: [NWProtocolWebSocket.Metadata(opcode: o)]), true, nil)
            } else if ended && (a.whole || got.count < max(1, a.least)) {
                asked.removeFirst(); answer(a, got.isEmpty ? nil : got, .finalMessage, true, nil); got = Data()
            } else if !a.whole, got.count >= max(1, a.least) {
                asked.removeFirst(); let d = Data(got.prefix(a.most)); got = Data(got.dropFirst(a.most)); answer(a, d, .defaultStream, false, nil)
            } else { return }
        }
    }

    // MARK: What goes

    public func send(content: Data?, contentContext: ContentContext = .defaultMessage, isComplete: Bool = true, completion: SendCompletion) {
        work.async { [self] in
            let done: (NWError?) -> Void = { [weak self] e in if case .contentProcessed(let f) = completion { (self?.to ?? .global()).async { f(e) } } }
            guard !over, let w = wire else { return done(.posix(.ECANCELED)) }
            guard socket != nil else { w.send(content ?? Data()) { e in if contentContext.isFinal { w.finish() }; done(e.map(number)) }; return }
            let m = contentContext.protocolMetadata(definition: NWProtocolWebSocket.definition) as? NWProtocolWebSocket.Metadata
            var d = content ?? Data()
            if m?.opcode == .close { saidBye = true; let c: UInt16 = switch m!.closeCode { case .protocolCode(let k): k.rawValue; case .applicationCode(let k), .privateCode(let k): k }; d = Data([UInt8(c >> 8), UInt8(c & 255)]) + d }
            let f = frame(m?.opcode ?? .binary, d)
            // What is sent before the greeting is over goes after it.
            if shaking { early.append((f, done)) } else { w.send(f) { done($0.map(number)) } }
        }
    }
    private var early: [(Data, (NWError?) -> Void)] = []
    private func frame(_ o: NWProtocolWebSocket.Opcode, _ d: Data) -> Data { came.frame(o.rawValue, d) }
    private func frames() {
        do {
            while let (code, d) = try came.next() {
                let o = NWProtocolWebSocket.Opcode(rawValue: code)!
                switch o {
                case .ping where socket?.autoReplyPing == true: wire?.send(frame(.pong, d)) { _ in }
                case .close: messages.append((o, Data(d.dropFirst(2)))); if !saidBye { saidBye = true; wire?.send(frame(.close, Data(d.prefix(2)))) { _ in } }
                default: messages.append((o, d))
                }
            }
        } catch { end(.failed(.posix(.EPROTO)), .posix(.EPROTO)) }
    }

    // MARK: The WebSocket's greeting

    private var key = ""
    private func hello(_ w: Wire) {
        key = WebSocketFrames.key()
        var (host, path) = ("\(endpoint)", "/")
        if case .url(let u) = endpoint { host = (u.host ?? "") + (u.port.map { ":\($0)" } ?? ""); path = (u.path.isEmpty ? "/" : u.path) + (u.query.map { "?\($0)" } ?? "") }
        w.send(WebSocketFrames.hello(host, path, key)) { _ in }
    }
    private func shake() {
        guard let (line, said) = came.greeting() else { if ended { end(.failed(.posix(.ECONNABORTED)), .posix(.ECONNABORTED)) }; return }
        if came.client { guard line.contains(" 101"), said["sec-websocket-accept"] == WebSocketFrames.word(key) else { return end(.failed(.posix(.EPROTO)), .posix(.EPROTO)) } }
        else {
            guard let k = said["sec-websocket-key"] else { wire?.send(Data("HTTP/1.1 400 Bad Request\r\nContent-Length: 0\r\nConnection: close\r\n\r\n".utf8)) { [weak self] _ in self?.end(.failed(.posix(.EPROTO)), .posix(.EPROTO)) }; return }
            wire?.send(Data("HTTP/1.1 101 Switching Protocols\r\nUpgrade: websocket\r\nConnection: Upgrade\r\nSec-WebSocket-Accept: \(WebSocketFrames.word(k))\r\n\r\n".utf8)) { _ in }
        }
        shaking = false
        for (f, done) in early { wire?.send(f) { done($0.map(number)) } }
        early = []
        become(.ready)
    }
}
public final class NWListener: @unchecked Sendable {
    public enum State: Equatable, Sendable { case setup, waiting(NWError), ready, failed(NWError), cancelled }
    public struct Service: Sendable { public let name: String?, type: String; public init(name: String? = nil, type: String) { (self.name, self.type) = (name, type) } }
    public let parameters: NWParameters
    public var service: Service?, stateUpdateHandler: (@Sendable (State) -> Void)?, newConnectionHandler: (@Sendable (NWConnection) -> Void)?, newConnectionLimit = -1
    private let fd: Int32, bound: UInt16, lock = NSLock()
    private var source: DispatchSourceRead?, now = State.setup, done = false
    public var state: State { lock.withLock { now } }
    public var port: NWEndpoint.Port? { state == .ready ? NWEndpoint.Port(rawValue: bound) : nil }
    public init(using p: NWParameters, on port: NWEndpoint.Port = .any) throws {
        if p.tls { unready("a listener with TLS") as Void }
        if p.udp { unready("a listener for UDP") as Void }
        parameters = p
        var v6 = AF_INET6, s = socket(v6, Int32(SOCK_STREAM.rawValue) | Int32(SOCK_CLOEXEC.rawValue), 0), on: Int32 = 1, off: Int32 = 0
        if s < 0 { v6 = AF_INET; s = socket(v6, Int32(SOCK_STREAM.rawValue) | Int32(SOCK_CLOEXEC.rawValue), 0) }
        fd = s
        setsockopt(s, SOL_SOCKET, Int32(SO_REUSEADDR), &on, 4)
        var a = sockaddr_storage(), n = socklen_t(v6 == AF_INET6 ? MemoryLayout<sockaddr_in6>.size : MemoryLayout<sockaddr_in>.size)
        withUnsafeMutableBytes(of: &a) { b in
            let local = if case .hostPort(let h, _)? = p.requiredLocalEndpoint { "\(h)" } else { "" }
            if v6 == AF_INET6 { setsockopt(s, IPPROTO_IPV6, Int32(IPV6_V6ONLY), &off, 4); let i = b.baseAddress!.assumingMemoryBound(to: sockaddr_in6.self); i.pointee.sin6_family = sa_family_t(AF_INET6); i.pointee.sin6_port = port.rawValue.bigEndian; if !local.isEmpty { inet_pton(AF_INET6, local.contains(":") ? local : "::ffff:" + local, &i.pointee.sin6_addr) } }
            else { let i = b.baseAddress!.assumingMemoryBound(to: sockaddr_in.self); i.pointee.sin_family = sa_family_t(AF_INET); i.pointee.sin_port = port.rawValue.bigEndian; if !local.isEmpty { inet_pton(AF_INET, local, &i.pointee.sin_addr) } }
        }
        let r = withUnsafeMutablePointer(to: &a) { $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { p in bind(s, p, n) == 0 && listen(s, 128) == 0 && getsockname(s, p, &n) == 0 } }
        guard r else { let e = errno; close(s); throw NWError.posix(POSIXErrorCode(rawValue: e) ?? .EIO) }
        bound = withUnsafeBytes(of: &a) { UInt16($0[2]) << 8 | UInt16($0[3]) }
        _ = fcntl(s, F_SETFL, fcntl(s, F_GETFL) | O_NONBLOCK)
    }
    deinit { if source == nil, !done { close(fd) } else { source?.cancel() } }
    private func become(_ s: State, _ q: DispatchQueue) { lock.withLock { now = s }; q.async { self.stateUpdateHandler?(s) } }
    private var queue: DispatchQueue?
    public func start(queue q: DispatchQueue) {
        guard source == nil, !done else { return }
        queue = q
        let s = DispatchSource.makeReadSource(fileDescriptor: fd, queue: q), fd = fd
        s.setEventHandler { [weak self] in
            while let self, !done {
                var a = sockaddr_storage(), n = socklen_t(MemoryLayout<sockaddr_storage>.size)
                let c = withUnsafeMutablePointer(to: &a) { $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { accept(fd, $0, &n) } }
                guard c >= 0 else { return }
                _ = fcntl(c, F_SETFD, FD_CLOEXEC)
                let b = withUnsafeBytes(of: &a) { Data($0) }, port = NWEndpoint.Port(integerLiteral: UInt16(b[2]) << 8 | UInt16(b[3]))
                let host: NWEndpoint.Host = a.ss_family == sa_family_t(AF_INET) ? .ipv4(IPv4Address(Data(b[4..<8]))!) : { let six = IPv6Address(Data(b[8..<24]))!; return six.asIPv4.map { .ipv4($0) } ?? .ipv6(six) }()
                let made = NWConnection(c, .hostPort(host: host, port: port), parameters)
                if let f = newConnectionHandler { f(made) }
            }
        }
        s.setCancelHandler { close(fd) }
        source = s
        s.resume()
        become(.ready, q)
    }
    public func cancel() { guard !done else { return }; done = true; if let s = source { s.cancel(); source = nil } else { close(fd) }; become(.cancelled, queue ?? .global()) }
}
