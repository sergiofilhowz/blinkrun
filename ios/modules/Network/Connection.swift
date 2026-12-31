import BlinkrunFoundation

// Connections and listeners, over the computer's own sockets: TCP, and WebSocket on it. TLS and UDP say that they aren't ready.

/// A socket's work, all on one queue: `out` waits to go, `got` has come and wasn't asked for yet.
private final class Wire: @unchecked Sendable {
    let fd: Int32, queue: DispatchQueue
    private var reads: DispatchSourceRead?, writes: DispatchSourceWrite?, writing = false, open = 2
    private var out: [(data: Data, done: (NWError?) -> Void)] = []
    var heard: (Data?) -> Void = { _ in }, connected: ((NWError?) -> Void)?
    init(_ fd: Int32, _ q: DispatchQueue) { (self.fd, queue) = (fd, q); _ = fcntl(fd, F_SETFL, fcntl(fd, F_GETFL) | O_NONBLOCK) }
    func start() {
        let r = DispatchSource.makeReadSource(fileDescriptor: fd, queue: queue), w = DispatchSource.makeWriteSource(fileDescriptor: fd, queue: queue)
        r.setEventHandler { [weak self] in self?.read() }
        w.setEventHandler { [weak self] in self?.write() }
        // The number is closed once both have let go of it: another socket may be given the same one.
        for s in [r, w] as [any DispatchSourceProtocol] { s.setCancelHandler { [self] in open -= 1; if open == 0 { close(fd) } } }
        (reads, writes) = (r, w)
        if connected == nil { r.resume() } else { writing = true; w.resume() }
    }
    private func read() {
        var b = [UInt8](repeating: 0, count: 65_536)
        while reads != nil {
            let n = recv(fd, &b, b.count, 0)
            if n > 0 { heard(Data(b[..<n])); continue }
            if n < 0, errno == EAGAIN || errno == EINTR { return }
            reads?.suspend(); eof = true
            return heard(nil)
        }
    }
    private var eof = false
    private func write() {
        if let c = connected {
            var e: Int32 = 0, n = socklen_t(4)
            getsockopt(fd, SOL_SOCKET, Int32(SO_ERROR), &e, &n)
            connected = nil
            if e == 0 { reads?.resume() } else { eof = true }
            c(e == 0 ? nil : .posix(POSIXErrorCode(rawValue: e) ?? .EIO))
        }
        while let first = out.first, writes != nil {
            if first.data.isEmpty { out.removeFirst(); first.done(nil); continue }
            let n = first.data.withUnsafeBytes { Glibc.send(fd, $0.baseAddress, $0.count, Int32(MSG_NOSIGNAL)) }
            if n < 0 { if errno == EAGAIN || errno == EINTR { return }; let e = NWError.posix(POSIXErrorCode(rawValue: errno) ?? .EIO), all = out; out = []; all.forEach { $0.done(e) }; break }
            if n == first.data.count { out.removeFirst(); first.done(nil) } else { out[0].data = Data(first.data.dropFirst(n)) }
        }
        if writing, writes != nil { writing = false; writes?.suspend() }
    }
    func send(_ d: Data, _ done: @escaping (NWError?) -> Void) { guard writes != nil else { return done(.posix(.ECANCELED)) }; out.append((d, done)); if !writing { writing = true; writes?.resume() } }
    func finish() { shutdown(fd, Int32(SHUT_WR)) }
    func end() {
        guard let r = reads, let w = writes else { return }
        (reads, writes) = (nil, nil)
        let all = out; out = []
        // A source that waits is woken to be let go.
        r.cancel(); if eof || connected != nil { r.resume() }
        w.cancel(); if !writing { w.resume() }
        all.forEach { $0.done(.posix(.ECANCELED)) }
    }
}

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
    public func start(queue q: DispatchQueue) {
        queue = q
        work.async { [self] in
            to = q
            guard case .setup = state else { return }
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
            DispatchQueue.global().async { [weak self] in
                var hints = addrinfo(), list: UnsafeMutablePointer<addrinfo>?
                hints.ai_socktype = Int32(SOCK_STREAM.rawValue)
                let e = getaddrinfo(host, "\(port)", &hints, &list)
                let found = sequence(first: list, next: { $0?.pointee.ai_next }).prefix { $0 != nil }.compactMap { p in p.map { (Int32($0.pointee.ai_family), Data(bytes: $0.pointee.ai_addr, count: Int($0.pointee.ai_addrlen))) } }
                if let list { freeaddrinfo(list) }
                self?.work.async { [weak self] in self?.dial(found[...], e == 0 ? nil : .dns(e)) }
            }
        }
    }
    /// Each address in its turn. When none answers it waits, as a phone's does, until it is cancelled.
    private func dial(_ all: ArraySlice<(Int32, Data)>, _ e: NWError?) {
        guard !over else { return }
        guard let (family, address) = all.first else { return become(.waiting(e ?? .dns(-2))) }
        let fd = Glibc.socket(family, Int32(SOCK_STREAM.rawValue) | Int32(SOCK_CLOEXEC.rawValue), 0), w = Wire(fd, work)
        let r = address.withUnsafeBytes { connect(fd, $0.baseAddress!.assumingMemoryBound(to: sockaddr.self), socklen_t($0.count)) }
        if r != 0, errno != EINPROGRESS { let e = NWError.posix(POSIXErrorCode(rawValue: errno) ?? .EIO); close(fd); return dial(all.dropFirst(), e) }
        wire = w
        w.connected = { [weak self] e in guard let self else { return }; if let e { wire?.end(); wire = nil; dial(all.dropFirst(), e) } else { begin(w, true) } }
        w.start()
    }
    private func begin(_ w: Wire, _ dialled: Bool) {
        var one: Int32 = 1
        setsockopt(w.fd, Int32(IPPROTO_TCP), Int32(TCP_NODELAY), &one, 4)
        w.heard = { [weak self] in self?.heard($0) }
        client = dialled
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
        let all = asked; asked = []
        for a in all { answer(a, nil, nil, false, e) }
        if let t = taken { close(t); taken = nil }
    }

    // MARK: What comes

    private struct Asked { let least: Int, most: Int, whole: Bool, done: Received }
    private var asked: [Asked] = [], got = Data(), ended = false, client = false, shaking = false, saidBye = false
    private var messages: [(NWProtocolWebSocket.Opcode, Data)] = [], part: (NWProtocolWebSocket.Opcode, Data)?
    private var socket: NWProtocolWebSocket.Options? { parameters.webSocket }
    private func answer(_ a: Asked, _ d: Data?, _ c: ContentContext?, _ whole: Bool, _ e: NWError?) { to?.async { a.done(d, c, whole, e) } }
    public func receive(minimumIncompleteLength least: Int, maximumLength most: Int, completion: @escaping Received) { ask(Asked(least: least, most: most, whole: false, done: completion)) }
    public func receiveMessage(completion: @escaping Received) { ask(Asked(least: 1, most: .max, whole: true, done: completion)) }
    private func ask(_ a: Asked) { work.async { [self] in if over { return answer(a, nil, nil, false, .posix(.ECANCELED)) }; asked.append(a); feed() } }
    private func heard(_ d: Data?) {
        if let d { got += d } else { ended = true }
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
            guard socket != nil else { w.send(content ?? Data()) { e in if contentContext.isFinal { w.finish() }; done(e) }; return }
            let m = contentContext.protocolMetadata(definition: NWProtocolWebSocket.definition) as? NWProtocolWebSocket.Metadata
            var d = content ?? Data()
            if m?.opcode == .close { saidBye = true; let c: UInt16 = switch m!.closeCode { case .protocolCode(let k): k.rawValue; case .applicationCode(let k), .privateCode(let k): k }; d = Data([UInt8(c >> 8), UInt8(c & 255)]) + d }
            w.send(frame(m?.opcode ?? .binary, d), done)
        }
    }
    private func frame(_ o: NWProtocolWebSocket.Opcode, _ d: Data) -> Data {
        var f = Data([0x80 | UInt8(o.rawValue)]), n = d.count, mask: UInt8 = client ? 0x80 : 0
        switch n { case ..<126: f.append(mask | UInt8(n)); case ..<65_536: f += [mask | 126, UInt8(n >> 8), UInt8(n & 255)]; default: f.append(mask | 127); for i in stride(from: 56, through: 0, by: -8) { f.append(UInt8(n >> i & 255)) } }
        guard client else { return f + d }
        let key = (0..<4).map { _ in UInt8.random(in: 0...255) }
        (n, mask) = (0, 0)
        return f + key + Data(d.enumerated().map { $1 ^ key[$0 & 3] })
    }
    private func frames() {
        while got.count >= 2 {
            let b = [UInt8](got.prefix(14)), masked = b[1] & 0x80 != 0
            var n = Int(b[1] & 0x7F), at = 2
            if n == 126 { guard b.count >= 4 else { return }; n = Int(b[2]) << 8 | Int(b[3]); at = 4 } else if n == 127 { guard b.count >= 10 else { return }; n = b[2..<10].reduce(0) { $0 << 8 | Int($1) }; at = 10 }
            guard n >= 0, got.count >= at + (masked ? 4 : 0) + n else { return }
            var d = Data(got.dropFirst(at + (masked ? 4 : 0)).prefix(n))
            if masked { let key = [UInt8](got.dropFirst(at).prefix(4)); d = Data(d.enumerated().map { $1 ^ key[$0 & 3] }) }
            got = Data(got.dropFirst(at + (masked ? 4 : 0) + n))
            guard let o = NWProtocolWebSocket.Opcode(rawValue: Int(b[0] & 0x0F)) else { return end(.failed(.posix(.EPROTO)), .posix(.EPROTO)) }
            switch o {
            case .ping: if socket?.autoReplyPing == true { wire?.send(frame(.pong, d)) { _ in } } else { messages.append((o, d)) }
            case .pong: messages.append((o, d))
            case .close: messages.append((o, Data(d.dropFirst(2)))); if !saidBye { saidBye = true; wire?.send(frame(.close, Data(d.prefix(2)))) { _ in } }
            default:
                let whole = part.map { ($0.0, $0.1 + d) } ?? (o, d)
                if b[0] & 0x80 != 0 { messages.append(whole); part = nil } else { part = whole }
            }
        }
    }

    // MARK: The WebSocket's greeting

    private var key = ""
    private func hello(_ w: Wire) {
        key = Data((0..<16).map { _ in UInt8.random(in: 0...255) }).base64EncodedString()
        var (host, path) = ("\(endpoint)", "/")
        if case .url(let u) = endpoint { host = (u.host ?? "") + (u.port.map { ":\($0)" } ?? ""); path = (u.path.isEmpty ? "/" : u.path) + (u.query.map { "?\($0)" } ?? "") }
        w.send(Data("GET \(path) HTTP/1.1\r\nHost: \(host)\r\nUpgrade: websocket\r\nConnection: Upgrade\r\nSec-WebSocket-Key: \(key)\r\nSec-WebSocket-Version: 13\r\n\r\n".utf8)) { _ in }
    }
    private func shake() {
        guard let r = got.range(of: Data("\r\n\r\n".utf8)) else { if ended { end(.failed(.posix(.ECONNABORTED)), .posix(.ECONNABORTED)) }; return }
        let lines = String(decoding: got[..<r.lowerBound], as: UTF8.self).components(separatedBy: "\r\n")
        got = Data(got[r.upperBound...])
        let said = Dictionary(lines.dropFirst().compactMap { l in l.firstIndex(of: ":").map { (l[..<$0].lowercased(), l[l.index(after: $0)...].trimmingCharacters(in: .whitespaces)) } }, uniquingKeysWith: { a, _ in a })
        func word(_ k: String) -> String { Data(sha1([UInt8]((k + "258EAFA5-E914-47DA-95CA-C5AB0DC85B11").utf8))).base64EncodedString() }
        if client { guard lines[0].contains(" 101"), said["sec-websocket-accept"] == word(key) else { return end(.failed(.posix(.EPROTO)), .posix(.EPROTO)) } }
        else {
            guard let k = said["sec-websocket-key"] else { wire?.send(Data("HTTP/1.1 400 Bad Request\r\nContent-Length: 0\r\nConnection: close\r\n\r\n".utf8)) { [weak self] _ in self?.end(.failed(.posix(.EPROTO)), .posix(.EPROTO)) }; return }
            wire?.send(Data("HTTP/1.1 101 Switching Protocols\r\nUpgrade: websocket\r\nConnection: Upgrade\r\nSec-WebSocket-Accept: \(word(k))\r\n\r\n".utf8)) { _ in }
        }
        shaking = false
        become(.ready)
    }
}
private func sha1(_ m: [UInt8]) -> [UInt8] {
    var h: [UInt32] = [0x67452301, 0xEFCDAB89, 0x98BADCFE, 0x10325476, 0xC3D2E1F0], b = m + [0x80]
    while b.count % 64 != 56 { b.append(0) }
    for i in stride(from: 56, through: 0, by: -8) { b.append(UInt8(m.count * 8 >> i & 255)) }
    func turn(_ x: UInt32, _ n: UInt32) -> UInt32 { x << n | x >> (32 - n) }
    for s in stride(from: 0, to: b.count, by: 64) {
        var w = (0..<16).map { i in (0..<4).reduce(UInt32(0)) { $0 << 8 | UInt32(b[s + i * 4 + $1]) } }
        for i in 16..<80 { w.append(turn(w[i - 3] ^ w[i - 8] ^ w[i - 14] ^ w[i - 16], 1)) }
        var (a, c1, c, d, e) = (h[0], h[1], h[2], h[3], h[4])
        for i in 0..<80 {
            let (f, k): (UInt32, UInt32) = i < 20 ? (c1 & c | ~c1 & d, 0x5A827999) : i < 40 ? (c1 ^ c ^ d, 0x6ED9EBA1) : i < 60 ? (c1 & c | c1 & d | c & d, 0x8F1BBCDC) : (c1 ^ c ^ d, 0xCA62C1D6)
            (a, c1, c, d, e) = (turn(a, 5) &+ f &+ e &+ k &+ w[i], a, turn(c1, 30), c, d)
        }
        h = zip(h, [a, c1, c, d, e]).map { $0 &+ $1 }
    }
    return h.flatMap { x in stride(from: UInt32(24), through: 0, by: -8).map { UInt8(x >> $0 & 255) } }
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
            if v6 == AF_INET6 { setsockopt(s, Int32(IPPROTO_IPV6), Int32(IPV6_V6ONLY), &off, 4); let i = b.baseAddress!.assumingMemoryBound(to: sockaddr_in6.self); i.pointee.sin6_family = sa_family_t(AF_INET6); i.pointee.sin6_port = port.rawValue.bigEndian; if !local.isEmpty { inet_pton(AF_INET6, local.contains(":") ? local : "::ffff:" + local, &i.pointee.sin6_addr) } }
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
