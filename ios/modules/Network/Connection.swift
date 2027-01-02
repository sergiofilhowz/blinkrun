import Foundation
import Native

// Connections and listeners: TCP and UDP, TLS for who calls, and WebSocket on them. Each has a stack of its own, on which all that it does
// is written one after the other; while it has nothing to do nothing runs.

func posix(_ e: Int) -> NWError { .posix(POSIXErrorCode(rawValue: Int32(e)) ?? .EIO) }

/// What goes to the other end and comes from it, however it gets there
final class Wire {
    let datagrams: Bool
    /// None once it is closed: its number may be another's by then.
    private(set) var file: Int32
    var secure: _Secure?
    /// One of many that a socket for datagrams serves, and what came from it
    let hub: Hub?, other: _Address?
    var inbox: [[UInt8]] = []
    init(_ f: Int32, datagrams d: Bool = false) { (file, datagrams, hub, other) = (f, d, nil, _peerAddress(f)) }
    init(_ h: Hub, _ a: _Address) { (file, datagrams, hub, other) = (h.file, true, h, a) }
    deinit { close() }
    func close() { if file >= 0 { secure?.close(); secure?.leave(); if let hub { hub.peers[other!] = nil } else { _ = _native_close(file) }; file = -1 } }
    /// The other end hears that it was thrown out.
    func cut() { if hub == nil, !datagrams { var l: (Int32, Int32) = (1, 0); _ = withUnsafePointer(to: &l) { _setOption(file, 1, 13, UnsafeRawPointer($0), 8) } }; close() }
    var metadata: NWProtocolTCP.Metadata { .init { [weak self] in self?.file ?? -1 } }
    /// What has gone over it, above TLS, and in how many goes
    private(set) var took = (bytes: 0, times: 0), gave = (bytes: 0, times: 0)
    func take(_ at: UnsafeMutableRawPointer, _ n: Int) -> Int {
        let r = secure != nil ? secure!.read(at, n) : _receive(file, at, n)
        if r > 0 { took.bytes += r; took.times += 1 }
        return r
    }
    func give(_ at: UnsafeRawPointer, _ n: Int) -> Int {
        let r = secure != nil ? secure!.write(at, n) : hub != nil ? _send(file, at, n, to: other!) : _send(file, at, n)
        if r > 0 { gave.bytes += r; gave.times += 1 }
        return r
    }
    func heard(_ b: [UInt8]) { if inbox.count < 1024 { inbox.append(b); took.bytes += b.count; took.times += 1 } }
    var owes: Bool { secure?.owes ?? false }
    /// What goes now is the last: it waits for the end, and both go as one, so that who reads hears of both at once.
    func holdLast() { if !datagrams { _ = _setOption(file, 6, 3, 1) } }
    /// Nothing more goes.
    func finish() { secure?.close(); _ = _shutdown(file, 1) }
}
/// A socket for datagrams that many write to
final class Hub {
    let file: Int32
    var peers: [_Address: NWConnection] = [:]
    init(_ f: Int32) { file = f }
    deinit { _ = _native_close(file) }
}
func endpoint(_ a: _Address) -> NWEndpoint {
    let port = NWEndpoint.Port(integerLiteral: a.port), h = Data(a.host)
    if !a.isV6 { return .hostPort(host: .ipv4(IPv4Address(h)!), port: port) }
    let six = IPv6Address(h)!
    return .hostPort(host: six.asIPv4.map { .ipv4($0) } ?? .ipv6(six), port: port)
}

public final class NWConnection: CustomDebugStringConvertible, @unchecked Sendable {
    public enum State: Equatable, Sendable { case setup, waiting(NWError), preparing, ready, failed(NWError), cancelled }
    public class ContentContext: @unchecked Sendable {
        public let identifier: String, expirationMilliseconds: UInt64, relativePriority: Double, antecedent: ContentContext?, isFinal: Bool, protocolMetadata: [NWProtocolMetadata]
        /// A whole message of it has gone.
        fileprivate var isOver = false
        /// (The system's own say 0 and go before those of an app that say so.)
        fileprivate var rank: Double { self === NWConnection.ContentContext.defaultMessage || self === NWConnection.ContentContext.finalMessage || self === NWConnection.ContentContext.defaultStream ? 0.5 : relativePriority }
        public init(identifier: String, expiration: UInt64 = 0, priority: Double = 0.5, isFinal: Bool = false, antecedent: ContentContext? = nil, metadata: [NWProtocolMetadata]? = nil) { (self.identifier, expirationMilliseconds, relativePriority, self.isFinal, self.antecedent, protocolMetadata) = (identifier, expiration, priority, isFinal, antecedent, metadata ?? []) }
        public static let defaultMessage = ContentContext(identifier: "Default Message", priority: 0), finalMessage = ContentContext(identifier: "Final Message", priority: 0, isFinal: true), defaultStream = ContentContext(identifier: "Default Stream", priority: 0, isFinal: true)
        public func protocolMetadata(definition d: NWProtocolDefinition) -> NWProtocolMetadata? { protocolMetadata.first { m in d == NWProtocolWebSocket.definition ? m is NWProtocolWebSocket.Metadata : d == NWProtocolTLS.definition ? m is NWProtocolTLS.Metadata : d == NWProtocolTCP.definition ? m is NWProtocolTCP.Metadata : d == NWProtocolUDP.definition ? m is NWProtocolUDP.Metadata : (m as? NWProtocolFramer.Message)?.definition == d } }
    }
    public enum SendCompletion { case contentProcessed(@Sendable (NWError?) -> Void), idempotent }
    public typealias Received = @Sendable (Data?, ContentContext?, Bool, NWError?) -> Void

    public let endpoint: NWEndpoint, parameters: NWParameters
    public var stateUpdateHandler: (@Sendable (State) -> Void)?, pathUpdateHandler: (@Sendable (NWPath) -> Void)?, viabilityUpdateHandler: (@Sendable (Bool) -> Void)?, betterPathUpdateHandler: (@Sendable (Bool) -> Void)?
    public private(set) var state = State.setup, queue: DispatchQueue?
    private static var made = 0
    private let number: Int
    private var given: Wire?, wire: Wire?, stack = 0, cancels = false, thrown = false, left = false, restarts = false
    private let listened: Bool
    /// Those that wait for the network to come back
    private static var waiting: [ObjectIdentifier: NWConnection] = [:]
    static func networkIsBack() { for c in waiting.values { c.restart() } }

    public init(to e: NWEndpoint, using p: NWParameters) { (endpoint, parameters, listened) = (e.plain, p, false); NWConnection.made += 1; number = NWConnection.made }
    public convenience init(host: NWEndpoint.Host, port: NWEndpoint.Port, using p: NWParameters) { self.init(to: .hostPort(host: host, port: port), using: p) }
    init(_ w: Wire, _ p: NWParameters) { (endpoint, parameters, given, listened) = (Network.endpoint(w.other!), p, w, true); NWConnection.made += 1; number = NWConnection.made }

    var isNear: Bool { (wire?.other).map { $0.family == 1 || $0.isLoopback || $0.isV6 && $0.host.starts(with: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 255, 255, 127]) } ?? host?.isNear ?? false }
    private var host: NWEndpoint.Host? { switch endpoint { case .hostPort(let h, _): h; case .url(let u): u.host.map { .init($0) }; default: nil } }
    public var currentPath: NWPath? {
        guard queue != nil else { return nil }
        var p = isNear ? .loopback : NWPathMonitor.network
        if p.status == .satisfied, parameters.refuses(p) { p = p.refused }
        // Who goes by way of another speaks with that one.
        p.remoteEndpoint = wire == nil ? endpoint : steps.between.at ?? endpoint
        if let w = wire, w.hub == nil { p.localEndpoint = _ownAddress(w.file).map { Network.endpoint($0) } }
        return p
    }
    public var debugDescription: String {
        let s = switch state { case .setup: ""; case .waiting: "waiting "; case .preparing: "preparing "; case .ready: "connected "; case .failed: "failed "; case .cancelled: "cancelled " }
        return "[C\(number) \(s)\(endpoint) \(parameters)\(state == .ready ? ", path \("\(currentPath!)".replacingOccurrences(of: "satisfied),", with: "satisfied), viable,"))" : "")]"
    }
    /// The largest that goes as one: what a frame of the net holds
    public var maximumDatagramSize: Int { queue == nil ? 1500 : isNear ? 16356 : 1472 }
    public func metadata(definition d: NWProtocolDefinition) -> NWProtocolMetadata? { d == NWProtocolTLS.definition ? tls : d == NWProtocolWebSocket.definition ? socket : d == NWProtocolTCP.definition && !parameters.udp ? wire.map { $0.metadata } : nil }
    private var tls: NWProtocolTLS.Metadata?, socket: NWProtocolWebSocket.Metadata?

    /// When it was started, when this try began, how many there were before it, and what each step of it took
    private var times = (start: UInt64(0), attempt: UInt64(0), before: 0), steps: (found: [EstablishmentReport.Resolution], hands: [EstablishmentReport.Handshake], between: (at: NWEndpoint?, is: Bool)) = ([], [], (nil, false))
    private(set) var report: EstablishmentReport?
    var counts: Counts {
        guard let w = wire else { return Counts() }
        var c = Counts(took: UInt64(w.took.bytes), gave: UInt64(w.gave.bytes), isOpen: state == .ready)
        if w.datagrams { (c.net.came, c.net.sent, c.net.packetsIn, c.net.packetsOut) = (c.took, c.gave, UInt64(w.took.times), UInt64(w.gave.times)) } else { c.net = _traffic(w.file) ?? _Traffic() }
        return c
    }
    private func since(_ t: UInt64) -> TimeInterval { Double(_now(0) - t) / 1e9 }

    private func become(_ s: State) { state = s; queue!.async { self.stateUpdateHandler?(s) } }
    func wake() { if stack != 0 { _wake(stack) } }
    public func start(queue q: DispatchQueue) { guard queue == nil else { return }; if parameters.quic { unready("QUIC") }; queue = q; times.start = _now(0); prepare(); stack = _spawn { [self] in run(); stack = 0 } }
    private func prepare() {
        let p = currentPath!
        (times.attempt, steps) = (_now(0), ([], [], (nil, false)))
        // Without a way there it says so first.
        if p.status != .satisfied { become(.waiting(posix(50))) }
        if !listened { queue!.async { self.pathUpdateHandler?(p) } }
        become(.preparing)
    }
    public func cancel() { guard queue != nil else { return }; cancels = true; wake() }
    public func forceCancel() { thrown = true; cancel() }
    public func restart() { if case .waiting = state { restarts = true; wake() } }
    public func cancelCurrentEndpoint() { restart() }

    // MARK: From beginning to end

    private func run() {
        while !cancels {
            do { try open() } catch {
                if cancels { break }
                if listened { return fail(error as! NWError) }
                wire?.close()
                wire = nil
                // What was asked for before hears that this try failed; what is asked for from now on waits for the next.
                if currentPath?.status == .satisfied {
                    let (who, what) = (asked, outs)
                    (asked, outs) = ([], [])
                    for a in who { answer(a, nil, nil, true, error as! NWError) }
                    for o in what { tell(o.done, error as! NWError) }
                }
                become(.waiting(error as! NWError))
                NWConnection.waiting[ObjectIdentifier(self)] = self
                while !cancels, !restarts { _park() }
                NWConnection.waiting[ObjectIdentifier(self)] = nil
                restarts = false
                times.before += 1
                if !cancels { prepare() }
                continue
            }
            if cancels { break }
            report = EstablishmentReport(duration: since(times.attempt), attemptStartedAfterInterval: times.before == 0 ? 0 : Double(times.attempt - times.start) / 1e9, previousAttemptCount: times.before, resolutions: steps.found, handshakes: steps.hands)
            (report!.usedProxy, report!.proxyConfigured, report!.proxyEndpoint) = (steps.between.at != nil, steps.between.is, steps.between.at)
            become(.ready)
            queue!.async { self.viabilityUpdateHandler?(true) }
            return talk()
        }
        end()
    }
    private func check() throws { if cancels { throw posix(89) } }
    private var until: UInt64 = .max
    private func wait(_ events: UInt16) throws {
        try check()
        if _waitFiles([(wire!.file, events)], until: until)[0] == 0, _now(0) >= until { throw posix(60) }
        try check()
    }
    private func open() throws {
        let seconds = parameters.tcp?.connectionTimeout ?? 0
        until = seconds > 0 && !listened ? _now(0) + UInt64(seconds) * 1_000_000_000 : .max
        defer { until = .max }
        var name = "", port: UInt16 = 0, path = "/"
        if let g = given { (wire, given) = (g, nil) } else {
            switch endpoint {
            case .hostPort(let h, let p): (name, port) = ("\(h)", p.rawValue)
            case .url(let u):
                (name, port) = (u.host() ?? "", UInt16(u.port ?? (["wss", "https"].contains(u.scheme?.lowercased()) ? 443 : 80)))
                path = (u.path(percentEncoded: true).isEmpty ? "/" : u.path(percentEncoded: true)) + (u.query(percentEncoded: true).map { "?" + $0 } ?? "")
            case .unix(let p): path = p
            case .service(let n, let t, _, _):
                guard let o = _Nearby.find(n, t, until: until, stopped: { self.cancels }) else { try check(); throw posix(60) }
                (name, port) = ("127.0.0.1", o.port)
            case .opaque: break
            }
            if try !through(name, port) { try straight(name, port, path) }
        }
        if let o = parameters.tcp, o.enableKeepalive { for (l, n, v) in [(1, 9, 1), (6, 4, o.keepaliveIdle), (6, 5, o.keepaliveInterval), (6, 6, o.keepaliveCount)] where v > 0 { _ = _setOption(wire!.file, l, n, Int32(v)) } }
        if let o = parameters.tls {
            if parameters.udp { unready("TLS for datagrams") }
            let begins = _now(0)
            try secure(o.securityProtocolOptions, name)
            steps.hands.append(.init(definition: NWProtocolTLS.definition, handshakeDuration: whole(since(begins), .down), handshakeRTT: whole(_traffic(wire!.file)?.trip ?? 0, .down)))
        }
        let own = parameters.defaultProtocolStack.applicationProtocols.compactMap { $0 as? NWProtocolFramer.Options }
        if !own.isEmpty {
            if parameters.webSocket != nil { unready("WebSocket together with an NWProtocolFramer") }
            if parameters.udp { unready("an NWProtocolFramer for datagrams") }
            return try frame(own)
        }
        guard let o = parameters.webSocket else { return }
        frames = Frames(client: !listened)
        if o.skipHandshake { return }
        if listened { try welcome(o) } else {
            // Apple's only greets who is known by a URL.
            guard case .url(let u) = endpoint else { throw posix(53) }
            try greet(o, name + (u.port.map { ":\($0)" } ?? ""), path)
        }
    }
    private func straight(_ name: String, _ port: UInt16, _ path: String) throws {
        var took: TimeInterval?
        var all = [_Address(raw: [1, 0] + Array(path.utf8) + [0])]
        if case .unix = endpoint {} else {
            if currentPath!.status != .satisfied, parameters.refuses(.loopback) || !isNear && name != "127.0.0.1" { throw posix(50) }
            let asks = _now(0)
            switch _addresses(of: name, v4: ip != .v6, v6: ip != .v4, until: until, stopped: { self.cancels }) {
            case .failure(let e): try check(); throw _now(0) >= until ? posix(60) : NWError.dns(e == .tryAgain ? -65568 : -65554)
            case .success(let found): 
                all = found.map { var a = $0; a.port = port; return a }
                took = since(asks)
            }
        }
        let begins = _now(0)
        if parameters.udp {
            let f = _socket(all[0].family, 2)
            if f < 0 { throw posix(Int(-f)) }
            let own = from(f, all[0]), r = own < 0 ? own : _beginConnect(f, all[0])
            wire = Wire(f, datagrams: true)
            if r < 0 { throw posix(Int(-r)) }
        } else {
            switch _dial(all, from: from, until: until, stopped: { self.cancels }) {
            case .success(let f): wire = Wire(f)
            case .failure(.late): throw posix(60)
            case .failure(.system(let e)): throw posix(Int(e))
            case .failure: throw posix(89)
            }
            steps.hands = [.init(definition: NWProtocolTCP.definition, handshakeDuration: whole(since(begins), .down), handshakeRTT: whole(_traffic(wire!.file)?.trip ?? 0, .down))]
        }
        if let took, isName, let to = wire!.other { steps.found = [.init(source: isNear ? .cache : .query, duration: whole(took, .down), endpointCount: all.count, successfulEndpoint: Network.endpoint(to), preferredEndpoint: Network.endpoint(all[0]))] }
    }
    /// Goes by way of one that stands between, where the app says so. False: none is for this one, or it may do without.
    private func through(_ name: String, _ port: UInt16) throws -> Bool {
        switch endpoint { case .unix, .service: return false; default: break }
        let all = parameters.preferNoProxies ? [] : parameters.privacy.proxyConfigurations.filter { $0._way(to: name.lowercased()) != nil }
        guard !all.isEmpty else { return false }
        if parameters.udp { unready("datagrams by way of a proxy") }
        steps.between = (nil, true)
        var wrong: any Error = posix(61)
        for one in all {
            let way = one._way(to: name.lowercased())!, tunnel = _Tunnel(way, name, Int(port))
            do {
                while true {
                    guard case .success(let found) = _addresses(of: way.host, until: until, stopped: { self.cancels }) else { try check(); throw NWError.dns(-65554) }
                    let begins = _now(0)
                    switch _dial(found.map { var a = $0; a.port = UInt16(truncatingIfNeeded: way.port); return a }, until: until, stopped: { self.cancels }) {
                    case .success(let f): wire = Wire(f)
                    case .failure(.late): throw posix(60)
                    case .failure(.system(let e)): throw posix(Int(e))
                    case .failure: throw posix(89)
                    }
                    steps.hands = [.init(definition: NWProtocolTCP.definition, handshakeDuration: whole(since(begins), .down), handshakeRTT: whole(_traffic(wire!.file)?.trip ?? 0, .down))]
                    if try tunnel.opens(wire!.file, wait) { steps.between = (one.endpoint, true); return true }
                    wire!.close()
                }
            } catch let e {
                try check()
                wire?.close()
                wire = nil
                wrong = e is _BetweenError ? posix(54) : e
            }
        }
        if all.contains(where: \.allowFailover) { return false }
        throw wrong
    }
    /// Where a socket of its own begins, if the app wants that
    private func from(_ f: Int32, _ to: _Address) -> Int32 {
        guard case .hostPort(let h, let p)? = parameters.requiredLocalEndpoint, to.family != 1 else { return 0 }
        if parameters.allowLocalEndpointReuse { _ = _setOption(f, 1, 2, 1) }
        var b = [UInt8](repeating: 0, count: to.isV6 ? 16 : 4)
        switch h {
        case .ipv4(let i) where !to.isV6: b = Array(i.rawValue)
        case .ipv6(let i) where to.isV6: b = Array(i.rawValue)
        default: break
        }
        func bind() -> Int32 { _bind(f, to.isV6 ? _Address(v6: b, port: p.rawValue) : _Address(v4: b, port: p.rawValue)) }
        let r = bind()
        if r != -49 { return r }
        // An address that isn't here, or of the other family, is passed over.
        b = [UInt8](repeating: 0, count: b.count)
        return bind()
    }
    /// Whether somebody has to be asked where it is
    private var isName: Bool { switch endpoint { case .hostPort(.name, _): true; case .url(let u): IPv4Address(u.host() ?? "") == nil && IPv6Address(u.host() ?? "") == nil; default: false } }
    private var ip: NWProtocolIP.Options.Version { (parameters.defaultProtocolStack.internetProtocol as! NWProtocolIP.Options).version }

    private func secure(_ o: sec_protocol_options_t, _ host: String) throws {
        let w = wire!, name = o.name ?? host
        // A key that both have is for TLS 1.2 and for one suite, whatever else was said.
        let shares = !o.known.isEmpty
        if shares && !listened && o.least == .TLSv13 || o.least.rawValue > o.most.rawValue { throw NWError.tls(-9858) }
        let s = _Secure(w.file, name, o.protocols, suites: shares ? [0xa8] : o.suites, old: shares || o.least.rawValue < 0x304, new: o.most == .TLSv13 && !shares, serves: listened, asks: o.asks ?? false, needs: o.needs)
        if let i = o.identity { i.identity._show(s, i.others) }
        for k in o.known { s.share(k.name, k.key) }
        w.secure = s
        /// What was agreed on, as far as it is known
        func agreed() -> [SecCertificate] {
            let chain = s.certificates.compactMap { SecCertificateCreateWithData(nil, Data($0) as CFData) }, name = listened ? s.host : name
            tls = NWProtocolTLS.Metadata(.init(tls_protocol_version_t(rawValue: s.version)!, tls_ciphersuite_t(rawValue: s.suite)!, chain, s.protocol, name.isEmpty ? nil : name, s, shares ? o.known : []))
            return chain
        }
        /// Waits for the app's word.
        func asked<T>(_ q: DispatchQueue, _ ask: @escaping (@escaping (T) -> Void) -> Void) throws -> T {
            var said: T?
            let me = stack
            q.async { ask { if said == nil { said = $0; _wake(me) } } }
            while said == nil { try check(); _park() }
            try check()
            return said!
        }
        while true {
            let (p, n) = s.shake()
            switch p {
            case .shaking, .signing:
                if n != -35 { throw NWError.tls(OSStatus(s.problem)) }
                try wait(s.owes ? 5 : 1)
            case .judging:
                let chain = agreed(), m = tls!.securityProtocolMetadata
                var t: SecTrust?
                guard !chain.isEmpty, SecTrustCreateWithCertificates(chain as CFArray, SecPolicyCreateSSL(!listened, listened ? nil : name as CFString), &t) == errSecSuccess else { throw NWError.tls(-9808) }
                var problem: OSStatus = 0
                if let (judge, on) = o.judge { if try !asked(on, { judge(m, OS_sec_trust(t!), $0) }) { problem = -9808 } } else if o.asks ?? true, !SecTrustEvaluateWithError(t!, nil) { problem = -9808 }
                // Who has shown one isn't asked, who hasn't is so twice.
                if problem == 0, !listened, s.isAsked, o.identity == nil, let (choose, on) = o.choose {
                    _ = try asked(on, { choose(m, $0) })
                    if let i = try asked(on, { choose(m, $0) }) { i.identity._show(s, i.others) }
                }
                s.trust(problem == 0, asked: listened || o.judge != nil)
                if problem != 0 { _ = s.flush(); throw NWError.tls(problem) }
            case .open:
                while s.owes { let n = s.flush(); if n < 0 { if n != -35 { throw posix(-n) }; try wait(4) } }
                if tls == nil { _ = agreed() }
                return
            case .over, .failed: throw NWError.tls(OSStatus(s.problem))
            }
        }
    }

    /// Why no more goes or comes: what the system says, or what the other end had against this one once hands were shaken
    private func wrong(_ n: Int) -> NWError { n == -_Secure.broken ? .tls(OSStatus(wire!.secure!.problem)) : posix(-n) }

    // MARK: What is sent

    private struct Out { var bytes: [UInt8], at = 0, framed = false; var number: Int; let context: ContentContext, whole: Bool, done: SendCompletion }
    private var outs: [Out] = [], count = 0, sent: [(Int, SendCompletion, NWError?)] = [], begun: ContentContext?, shut = false, parts: [UInt8] = [], batch: [Out]?
    /// Something was sent after the last of it, which whoever reads the end is told too.
    private var broken: NWError?
    private func tell(_ c: SendCompletion, _ e: NWError?) { if case .contentProcessed(let f) = c { (queue ?? .global()).async { f(e) } } }
    public func send<Content: DataProtocol>(content: Content?, contentContext x: ContentContext = .defaultMessage, isComplete: Bool = true, completion: SendCompletion) { send(content: content.map { Data($0) }, contentContext: x, isComplete: isComplete, completion: completion) }
    public func send(content: Data?, contentContext: ContentContext = .defaultMessage, isComplete: Bool = true, completion: SendCompletion) {
        switch state {
        case .cancelled: tell(completion, posix(89))
        case .failed: tell(completion, posix(57))
        default:
            let o = Out(bytes: content.map { [UInt8]($0) } ?? [], number: count, context: contentContext, whole: isComplete, done: completion)
            if batch != nil { batch!.append(o) } else { put([o]) }
        }
    }
    private func put(_ all: [Out]) {
        for var o in all { count += 1; o.number = count; outs.append(o) }
        if state == .ready { wake() }
    }
    /// What is sent within it goes at once, the most important first.
    public func batch(_ body: () -> Void) {
        if batch != nil { return body() }
        batch = []
        body()
        let all = batch!.enumerated().sorted { ($1.element.context.rank, $0.offset) < ($0.element.context.rank, $1.offset) }
        batch = nil
        put(all.map { $0.element })
    }
    /// The one that goes next. A message that isn't complete holds up those of other contexts, but for an end without anything before it; and nothing goes before what its context comes after.
    private func next() -> Int? {
        guard let begun else { return outs.firstIndex { $0.context.antecedent?.isOver ?? true } }
        if let i = outs.firstIndex(where: { $0.context === begun }) { return i }
        return framers != nil ? nil : outs.firstIndex { $0.whole && $0.context.isFinal && $0.bytes.isEmpty && $0.at == 0 }
    }
    /// Sends what goes, each message whole before the next.
    private func push() -> NWError? {
        if framers != nil { return give() }
        // Who sent them hears in the order that they were given in, not in the one that they went in.
        defer { for s in sent.sorted(by: { $0.0 < $1.0 }) { self.tell(s.1, s.2) }; sent = [] }
        func tell(_ o: Out, _ e: NWError?) { sent.append((o.number, o.done, e)) }
        let w = wire!
        if w.owes { let n = w.secure!.flush(); if n < 0, n != -35 { return wrong(n) } }
        while !w.owes, let i = next() {
            let o = outs[i], words = o.context.protocolMetadata.lazy.compactMap({ $0 as? NWProtocolWebSocket.Metadata }).first
            if shut { outs.remove(at: i); broken = posix(32); tell(o, broken); begun = o.whole ? nil : o.context; continue }
            if w.datagrams, !o.whole { outs.remove(at: i); tell(o, posix(45)); continue }
            var last = o.whole && o.context.isFinal && !w.datagrams
            if frames != nil, last {
                last = words == nil && o.bytes.isEmpty
                // What is there of a message goes as all of it.
                if last, !o.framed, let begun, let m = begun.protocolMetadata.lazy.compactMap({ $0 as? NWProtocolWebSocket.Metadata }).first { (outs[i].bytes, outs[i].framed, parts) = (frames!.frame(m.opcode.rawValue, parts), true, []) }
            }
            if frames != nil && !last || w.datagrams, !o.framed {
                // A message goes as one, when all of it is there.
                parts += o.bytes
                outs[i].framed = true
                outs[i].bytes = []
                if o.whole {
                    if frames != nil {
                        guard let m = words else { outs.remove(at: i); tell(o, posix(5)); return posix(5) }
                        if m.opcode == .ping { pings.append(m) }
                        if m.opcode == .close { said = true; if m.closeCode != .protocolCode(.noStatusReceived) { let n = m.closeCode.number; parts = [UInt8(n >> 8), UInt8(n & 255)] + parts } }
                        outs[i].bytes = frames!.frame(m.opcode.rawValue, parts)
                    } else { outs[i].bytes = parts }
                    parts = []
                }
                if w.datagrams, o.whole {
                    let b = outs.remove(at: i).bytes, n = refused != 0 ? -refused : b.withUnsafeBytes { w.give($0.baseAddress ?? UnsafeRawPointer(bitPattern: 1)!, b.count) }
                    refused = 0
                    (begun, parts) = (nil, [])
                    tell(o, n < 0 ? wrong(n) : nil)
                    continue
                }
            }
            if last, o.at == 0, !outs[i].bytes.isEmpty { w.holdLast() }
            while outs[i].at < outs[i].bytes.count {
                let n = outs[i].bytes.withUnsafeBytes { w.give($0.baseAddress! + outs[i].at, $0.count - outs[i].at) }
                if n == -35 { return nil }
                if n < 0 { outs.remove(at: i); tell(o, wrong(n)); return wrong(n) }
                outs[i].at += n
            }
            outs.remove(at: i)
            tell(o, nil)
            went(o)
            if last { shut = true; w.finish() }
        }
        return nil
    }

    private func went(_ o: Out) { if o.whole { (begun, o.context.isOver) = (nil, true) } else { begun = o.context } }

    // MARK: What is received

    private struct Asked { let least: Int, most: Int, whole: Bool, done: Received }
    private struct Message { var bytes: [UInt8], context: ContentContext; var whole = true }
    private var asked: [Asked] = [], got: [UInt8] = [], messages: [Message] = [], held = 0, ended = false, told = false, refused = 0, waited = false
    private var frames: Frames?, said = false, closing: NWError?, pings: [NWProtocolWebSocket.Metadata] = []
    private func answer(_ a: Asked, _ b: [UInt8]?, _ c: ContentContext?, _ whole: Bool, _ e: NWError?) { let d = b.map { Data($0) }; queue!.async { a.done(d, c, whole, e) } }
    public func receive(minimumIncompleteLength least: Int, maximumLength most: Int, completion: @escaping Received) { ask(Asked(least: max(1, min(least, most)), most: most, whole: false, done: completion)) }
    public func receiveDiscontiguous(minimumIncompleteLength least: Int, maximumLength most: Int, completion: @escaping @Sendable (DispatchData?, ContentContext?, Bool, NWError?) -> Void) { receive(minimumIncompleteLength: least, maximumLength: most) { completion($0.map(NWConnection.pieces), $1, $2, $3) } }
    public func receiveMessageDiscontiguous(completion: @escaping @Sendable (DispatchData?, ContentContext?, Bool, NWError?) -> Void) { receiveMessage { completion($0.map(NWConnection.pieces), $1, $2, $3) } }
    private static func pieces(_ d: Data) -> DispatchData { d.withUnsafeBytes { DispatchData(bytes: $0) } }
    public func receiveMessage(completion: @escaping Received) { ask(Asked(least: .max, most: .max, whole: true, done: completion)) }
    private func ask(_ a: Asked) {
        switch state {
        case .cancelled: if queue != nil { answer(a, nil, nil, false, posix(89)) }
        case .failed(let e):
            if !messages.isEmpty { hand(a, messages.count == 1 ? closing ?? e : nil) } else if !told { told = true; answer(a, nil, .finalMessage, true, e) } else { answer(a, nil, broken != nil ? .finalMessage : nil, false, posix(57)); broken = nil }
        default: asked.append(a); if state == .ready { wake() }
        }
    }
    private var byMessage: Bool { frames != nil || framers != nil || wire!.datagrams }
    /// A message, or as much of it as is wanted
    private func hand(_ a: Asked, _ e: NWError? = nil) {
        let m = messages[0], n = min(a.most, m.bytes.count), whole = n == m.bytes.count && m.whole
        held -= n
        if whole || n == m.bytes.count && ended { messages.removeFirst() } else { messages[0].bytes.removeFirst(n) }
        answer(a, n == 0 && !wire!.datagrams ? nil : whole ? m.bytes : Array(m.bytes[..<n]), m.context, whole, e)
    }
    private lazy var context = tls != nil ? ContentContext(identifier: "tls", priority: 0, isFinal: true, metadata: [tls!]) : ContentContext(identifier: "socket", priority: 0, isFinal: true, metadata: [wire!.metadata])
    private static let datagram = ContentContext(identifier: "socket", priority: 0, metadata: [NWProtocolUDP.Metadata()])
    private static let size = 1 << 16
    /// Takes what has come: how much, 0 at the end, or why not
    private func fill() -> Int {
        let w = wire!
        var n = 0
        let b = [UInt8](unsafeUninitializedCapacity: NWConnection.size) { room, count in n = w.take(room.baseAddress!, NWConnection.size); count = max(0, n) }
        if n > 0 { if frames != nil { if frames!.got.isEmpty { frames!.got = b } else { frames!.got += b } } else if got.isEmpty { got = b } else { got += b } }
        if n == 0 { ended = true }
        return n
    }
    /// Hands out what is wanted and there; the reason why it can't go on, if it can't.
    private func pull() -> NWError? {
        if wire!.datagrams { datagrams(); return nil }
        if frames != nil { return words() }
        if framers != nil { return pieces() }
        if told, asked.isEmpty, let broken { return broken }
        while let a = asked.first {
            if ended || got.count >= a.least {
                let n = min(a.most, got.count), last = ended && n == got.count
                asked.removeFirst()
                if last, n == 0, told { answer(a, nil, nil, false, posix(96)); continue }
                answer(a, n == 0 ? nil : Array(got[..<n]), context, last, last ? broken : nil)
                if n == got.count { got = [] } else { got.removeFirst(n) }
                if last { told = true; if let broken { return broken } }
                continue
            }
            var n = fill(), last = false
            let waited = waited
            self.waited = n == -35
            if n == -35 { return nil }
            // All that is there, up to what is wanted. The end may have come with it: who asks when it is there is told that it is the last.
            while n > 0, got.count < a.most {
                if n < NWConnection.size { if last || waited || _look([(wire!.file, 0x2000)])[0] & 0x2000 == 0 { break }; last = true }
                n = fill()
            }
            if n < 0, n != -35 { return wrong(n) }
        }
        return nil
    }
    private func datagrams() {
        let w = wire!
        while let a = asked.first {
            if !messages.isEmpty { asked.removeFirst(); hand(a); continue }
            if w.hub != nil { if w.inbox.isEmpty { return }; messages.append(Message(bytes: w.inbox.removeFirst(), context: NWConnection.datagram)); continue }
            var n = 0
            let b = [UInt8](unsafeUninitializedCapacity: NWConnection.size) { room, count in n = w.take(room.baseAddress!, NWConnection.size); count = max(0, n) }
            if n == -35 { return }
            // Nobody was there for the last one: who sends the next hears of it.
            if n < 0 { refused = -n; return }
            messages.append(Message(bytes: b, context: NWConnection.datagram))
        }
    }
    /// WebSocket's messages come whether somebody waits for them or not, as long as there aren't too many.
    private func words() -> NWError? {
        let o = parameters.webSocket!
        while true {
            if let closing, said { return closing }
            while let a = asked.first, !messages.isEmpty { asked.removeFirst(); hand(a) }
            if let closing, messages.isEmpty { return closing }
            if ended { while let a = asked.first { asked.removeFirst(); if told { answer(a, nil, nil, false, posix(96)) } else { told = true; answer(a, nil, .finalMessage, true, nil) } } }
            if closing != nil || ended || held > 1 << 20 { return nil }
            do {
                if let (code, b) = try frames!.next(o.maximumMessageSize) {
                    let m = NWProtocolWebSocket.Metadata(opcode: .init(rawValue: code)!)
                    var b = b
                    switch m.opcode {
                    case .close:
                        if b.count > 1 { m.closeCode = .init(UInt16(b[0]) << 8 | UInt16(b[1])); b.removeFirst(2) }
                        closing = m.closeCode == .protocolCode(.messageTooBig) ? posix(40) : posix(57)
                        if !said { _ = now(frames!.frame(8, m.closeCode == .protocolCode(.noStatusReceived) ? [] : [UInt8(m.closeCode.number >> 8), UInt8(m.closeCode.number & 255)] + b)) }
                    case .ping: if o.autoReplyPing { _ = now(frames!.frame(10, b)) }
                    case .pong: if !pings.isEmpty { pings.removeFirst().answered() }
                    default: break
                    }
                    held += b.count
                    messages.append(Message(bytes: b, context: ContentContext(identifier: "WebSocket", priority: 0, metadata: [m])))
                    continue
                }
            } catch {
                let long = error as! Frames.Wrong == .tooLong, code = long ? 1009 : 1002
                _ = now(frames!.frame(8, [UInt8(code >> 8), UInt8(code & 255)]))
                return posix(long ? 40 : 100)
            }
            let n = fill()
            if n == -35 { return nil }
            if n < 0 { return wrong(n) }
        }
    }
    /// Sends something between messages: what there is no room for doesn't go.
    private func now(_ b: [UInt8]) -> Bool { b.withUnsafeBytes { wire!.give($0.baseAddress!, b.count) } == b.count }

    private func talk() {
        let w = wire!
        var deaf = false
        while !cancels {
            if let e = push() ?? pull() { return fail(e) }
            if cancels { break }
            let waits = next() != nil, reads = !ended && (framers != nil ? held <= 1 << 20 : frames != nil ? closing == nil && held <= 1 << 20 : !asked.isEmpty)
            if w.hub != nil { if waits { _ = _waitFiles([(w.file, 4)]) } else { _park() }; continue }
            let events: UInt16 = (reads ? 1 : 0) | (waits || w.owes || framers?.owes ?? false ? 4 : 0)
            if events == 0, deaf { _park(); continue }
            let came = _waitFiles([(w.file, events)])[0]
            // Who reads finds out by reading what was wrong.
            if came & 8 != 0, w.datagrams || !reads {
                let e = Int(_problem(w.file))
                if w.datagrams { refused = e } else if e != 0 { return fail(posix(e)) }
            }
            if came & 24 != 0, events == 0 { deaf = true }
        }
        end()
    }

    // MARK: How it ends

    /// One that failed stays as it is until it is cancelled: the other end sees nothing before.
    private func fail(_ e: NWError) {
        // What came before it still goes to who waits, and then they know already.
        let early = !messages.isEmpty && !asked.isEmpty
        if early { become(.failed(e)); while !asked.isEmpty, !messages.isEmpty { hand(asked.removeFirst(), messages.count == 1 ? e : nil) } }
        if let f = framers, f.problem == nil { _ = f.stop() }
        for a in asked { answer(a, nil, told ? nil : .finalMessage, !told, e); told = true }
        framers?.fail(e)
        framers?.over(queue!)
        framers = nil
        for o in outs { tell(o.done, e) }
        (asked, outs, got) = ([], [], [])
        // Who was answered may ask again before the state says so.
        if !early { state = .failed(e); queue!.async { self.queue!.async { self.stateUpdateHandler?(.failed(e)) } } }
        while !cancels { _park() }
        end()
    }
    private func end() {
        let was = state == .ready || left
        if let f = framers {
            if !thrown, wire != nil, !f.stop() { while !thrown, f.problem == nil { f.work(); if give() != nil { break }; if f.owes { _ = _waitFile(wire!.file, 4) } else { _park() } } } else if wire != nil { _ = give() }
            f.fail(posix(89))
        }
        // Who waits for more than came has that.
        if was, !told, !thrown, !asked.isEmpty { let a = asked.removeFirst(), b = Array(got.prefix(a.most)); told = true; got = []; answer(a, b.isEmpty ? nil : b, b.isEmpty ? .finalMessage : context, true, nil) }
        let gone = posix(was || state == .preparing ? 57 : 89)
        if !was { for a in asked { answer(a, nil, nil, false, posix(89)) } }
        // One that waits for another to be whole hears that there is no connection; one that hadn't begun, that it was cancelled.
        for o in outs { tell(o.done, state == .ready && begun == nil && o.at == 0 ? posix(89) : gone) }
        if was { for a in asked { answer(a, nil, nil, false, posix(89)) } }
        // As the system does for what it holds: who goes without having read all of it ends it at once.
        for w in [wire, given] { if thrown || !messages.isEmpty || !got.isEmpty { w?.cut() } else { w?.close() } }
        (asked, outs, got, pings, messages) = ([], [], [], [], [])
        (wire, given) = (nil, nil)
        become(.cancelled)
        framers?.over(queue!)
        framers = nil
    }
    func came(_ b: [UInt8]) { if let w = wire ?? given { w.heard(b); wake() } }

    // MARK: Framers of the app

    private var framers: Framers?, finished = false
    private func frame(_ own: [NWProtocolFramer.Options]) throws {
        let f = Framers(own, self, endpoint, _ownAddress(wire!.file).map { Network.endpoint($0) } ?? endpoint) { [unowned self] b, m, whole, last in
            held += b.count
            // With the last of what has come is what the layer below says of it.
            func said() -> ContentContext { ContentContext(identifier: own[0].definition.name, metadata: [m] + (last ? context.protocolMetadata : [])) }
            if let i = messages.indices.last, !messages[i].whole {
                messages[i].bytes += b
                messages[i].whole = whole
                if last, messages[i].context.protocolMetadata.count == 1 { messages[i].context = said() }
                return
            }
            messages.append(Message(bytes: b, context: said(), whole: whole))
        }
        framers = f
        while !f.begin() {
            f.work()
            if let e = f.problem ?? give() { throw e }
            let n = fill()
            if n > 0 { f.take(got, end: false); got = [] } else if n == 0 { throw posix(54) } else if n != -35 { throw wrong(n) } else { try wait(f.owes ? 5 : 1) }
        }
    }
    /// What goes is what the framers make of it: messages go to them as long as the net takes what they give.
    private func give() -> NWError? {
        let w = wire!, f = framers!
        if w.owes { let n = w.secure!.flush(); if n < 0, n != -35 { return wrong(n) } }
        while !w.owes {
            while f.owed < 1 << 16, let i = next() {
                let o = outs.remove(at: i)
                let m = o.context.protocolMetadata.lazy.compactMap { $0 as? NWProtocolFramer.Message }.first { $0.definition == f.all[0].options.definition }
                if shut { f.lose(o.bytes, m, o.whole); broken = posix(32); tell(o.done, broken); continue }
                let last = o.whole && o.context.isFinal
                f.send(last && o.bytes.isEmpty && m == nil ? nil : o.bytes, m, o.whole) { self.tell(o.done, $0) }
                went(o)
                if last { shut = true }
            }
            if let e = f.problem { return e }
            if !f.owes { break }
            if shut, f.sent == 0 { w.holdLast() }
            let n = f.out.withUnsafeBytes { w.give($0.baseAddress! + f.sent, $0.count - f.sent) }
            if n == -35 { return nil }
            if n < 0 { return wrong(n) }
            f.went(n)
        }
        if shut, !finished, !f.owes, !w.owes { finished = true; w.finish() }
        return nil
    }
    private func pieces() -> NWError? {
        let f = framers!
        while true {
            f.work()
            while let a = asked.first, let m = messages.first, m.whole || ended || m.bytes.count >= a.least { asked.removeFirst(); hand(a, broken) }
            if let e = f.problem { return e }
            if ended, messages.isEmpty, let broken { return broken }
            if ended { while let a = asked.first { asked.removeFirst(); if told { answer(a, nil, nil, false, posix(96)) } else { told = true; answer(a, nil, .finalMessage, true, nil) } } }
            if ended || held > 1 << 20 { return nil }
            let n = fill()
            if n == -35 { return nil }
            if n < 0 { return wrong(n) }
            f.take(got, end: n == 0)
            got = []
        }
    }

    // MARK: WebSocket's greeting

    private func sendAll(_ text: String) throws { var b = Array(text.utf8); while !b.isEmpty { let n = b.withUnsafeBytes { wire!.give($0.baseAddress!, b.count) }; if n > 0 { b.removeFirst(n) } else if n == -35 { try wait(4) } else { throw wrong(n) } }; while wire!.owes { let n = wire!.secure!.flush(); if n < 0 { if n != -35 { throw wrong(n) }; try wait(4) } } }
    private func head() throws -> (String, [(name: String, value: String)]) {
        while true {
            if let h = frames!.greeting() { return h }
            let n = fill()
            if n == 0 {
                ended = false
                if !listened { throw posix(53) }
                // Who called went without a word, which nobody hears of before it is cancelled.
                left = true
                while true { try check(); _park() }
            }
            if n == -35 { try wait(1) } else if n < 0 { throw wrong(n) }
        }
    }
    private func greet(_ o: NWProtocolWebSocket.Options, _ host: String, _ path: String) throws {
        let key = Data(_chance(16)).base64EncodedString()
        try sendAll("GET \(path) HTTP/1.1\r\nHost: \(host)\r\nSec-WebSocket-Version: 13\r\nUpgrade: WebSocket\r\nSec-WebSocket-Key: \(key)\r\nConnection: Upgrade\r\n" + (o.protocols.isEmpty ? "" : "Sec-WebSocket-Protocol: \(o.protocols.joined(separator: ", "))\r\n") + o.headers.map { "\($0.name): \($0.value)\r\n" }.joined() + "\r\n")
        let (line, said) = try head()
        func one(_ n: String) -> String? { said.first { $0.name.lowercased() == n }?.value }
        guard line.split(separator: " ").dropFirst().first == "101", one("sec-websocket-accept") == Frames.word(key) else { throw posix(53) }
        socket = NWProtocolWebSocket.Metadata(opcode: .text)
        (socket!.selectedSubprotocol, socket!.additionalServerHeaders) = (one("sec-websocket-protocol"), Frames.others(said))
    }
    private func welcome(_ o: NWProtocolWebSocket.Options) throws {
        let (_, asked) = try head()
        func one(_ n: String) -> String? { asked.first { $0.name.lowercased() == n }?.value }
        guard let key = one("sec-websocket-key") else { try sendAll("HTTP/1.1 400 Bad Request\r\nContent-Length: 0\r\nConnection: close\r\n\r\n"); throw posix(53) }
        var answer = NWProtocolWebSocket.Response(status: .accept, subprotocol: nil)
        if let (q, judge) = o.judge {
            var said: NWProtocolWebSocket.Response?
            let me = stack, offers = (one("sec-websocket-protocol") ?? "").split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }
            q.async { said = judge(offers, Frames.others(asked)); _wake(me) }
            while said == nil { try check(); _park() }
            answer = said!
        }
        socket = NWProtocolWebSocket.Metadata(opcode: .text)
        socket!.selectedSubprotocol = answer.subprotocol
        if answer.status == .reject { return try sendAll("HTTP/1.1 400 Bad Request\r\nContent-Length: 0\r\nConnection: close\r\n\r\n") }
        try sendAll("HTTP/1.1 101 Switching Protocols\r\nUpgrade: websocket\r\nConnection: Upgrade\r\nSec-WebSocket-Accept: \(Frames.word(key))\r\n" + (answer.subprotocol.map { "Sec-WebSocket-Protocol: \($0)\r\n" } ?? "") + (answer.additionalHeaders ?? []).map { "\($0.name): \($0.value)\r\n" }.joined() + "\r\n")
    }
}

public final class NWListener: CustomDebugStringConvertible, @unchecked Sendable {
    public enum State: Equatable, Sendable { case setup, waiting(NWError), ready, failed(NWError), cancelled }
    public struct Service: Equatable, Sendable, CustomDebugStringConvertible {
        public let name: String?, type: String, domain: String?
        /// What is said of it, as bytes or as a record: each is only what was given as such.
        public var txtRecord: Data?, txtRecordObject: NWTXTRecord?, noAutoRename = false
        fileprivate var text: [UInt8] { [UInt8](txtRecordObject?.data ?? txtRecord ?? Data([0])) }
        public init(name: String? = nil, type: String, domain: String? = nil, txtRecord: Data? = nil) { (self.name, self.type, self.domain, self.txtRecord) = (name, type, domain, txtRecord) }
        public init(applicationService n: String) { self.init(type: n); isOfApps = true }
        fileprivate var isOfApps = false
        public init(name: String? = nil, type: String, domain: String? = nil, txtRecord: NWTXTRecord) { self.init(name: name, type: type, domain: domain); txtRecordObject = txtRecord }
        public var debugDescription: String { "\(name ?? "*").\(type).\(domain ?? "*")" }
    }
    public enum ServiceRegistrationChange: Equatable, Sendable { case add(NWEndpoint), remove(NWEndpoint) }
    public static let InfiniteConnectionLimit = Int.max
    public let parameters: NWParameters
    public var service: Service? { didSet { if offered != nil { offer(oldValue) } } }
    public var serviceRegistrationUpdateHandler: (@Sendable (ServiceRegistrationChange) -> Void)?, stateUpdateHandler: (@Sendable (State) -> Void)?, newConnectionHandler: (@Sendable (NWConnection) -> Void)?
    /// Only one for QUIC makes groups, which isn't ready.
    public var newConnectionGroupHandler: (@Sendable (NWConnectionGroup) -> Void)?
    /// How many more are taken: the others wait.
    public var newConnectionLimit = NWListener.InfiniteConnectionLimit { didSet { if stack != 0 { _wake(stack) } } }
    public private(set) var state = State.setup, port: NWEndpoint.Port?, queue: DispatchQueue?
    private static var made = 0
    private let number: Int
    private var stack = 0, cancels = false, offered: UInt64? = 0, known: NWEndpoint?
    /// Lets others find it, under the name that it gets for that.
    private func offer(_ was: Service? = nil) {
        if let was, let service, offered != 0, (was.name, was.type, was.domain) == (service.name, service.type, service.domain) { return _Nearby.change(offered!, text: service.text) }
        if offered != 0 { _Nearby.withdraw(offered!) }
        if let known { queue!.async { self.serviceRegistrationUpdateHandler?(.remove(known)) } }
        (offered, known) = (0, nil)
        guard let service, state == .ready, _Offer.isNear(service.domain) else { return }
        guard _Offer.isType(service.type) else { return become(.failed(.dns(-65540))) }
        offered = _Nearby.offer(_Offer(name: service.name ?? _Offer.called, type: service.type, port: port!.rawValue, text: service.text), renames: !service.noAutoRename) { [weak self] o in
            guard let self else { return }
            guard let o else { return become(.failed(.dns(-65548))) }
            let e = NWEndpoint.service(name: o.name, type: o.type, domain: "local.", interface: nil)
            known = e
            queue!.async { self.serviceRegistrationUpdateHandler?(.add(e)) }
        }
    }
    public init(using p: NWParameters, on port: NWEndpoint.Port = .any) throws {
        NWListener.made += 1
        (parameters, self.port, number) = (p, port, NWListener.made)
        if case .hostPort(_, let p)? = p.requiredLocalEndpoint { self.port = p }
    }
    public convenience init(service s: Service, using p: NWParameters) throws { try self.init(using: p); service = s }
    public convenience init(applicationService n: String, using p: NWParameters = .applicationService) throws { try self.init(service: .init(applicationService: n), using: p) }
    public var debugDescription: String { "[L\(number) \(state == .ready ? "ready" : "invalid"), local endpoint: <NULL>, parameters: \(parameters.udp ? "udp" : "tcp"), local: ::.0, server, definite, attribution: \(parameters.attribution), port: \(port!), path \("\(NWPathMonitor.network)".replacingOccurrences(of: "satisfied),", with: "satisfied), viable,")), service: <NULL>]" }
    private func become(_ s: State) { state = s; queue!.async { self.stateUpdateHandler?(s) } }
    public func cancel() {
        guard queue != nil, !cancels else { return }
        cancels = true
        if offered != nil, offered != 0 { _Nearby.withdraw(offered!) }
        offered = nil
        if stack != 0 { _wake(stack) } else { become(.cancelled) }
    }
    public func start(queue q: DispatchQueue) {
        guard queue == nil else { return }
        queue = q
        if parameters.quic { unready("QUIC") }
        if parameters.isOfApps || service?.isOfApps ?? false { unready("a listener for an application service") }
        if parameters.tls != nil, parameters.udp { unready("TLS for datagrams") }
        guard newConnectionHandler != nil else { return become(.failed(posix(22))) }
        let (f, e) = bound()
        if e != 0 { return become(.failed(posix(e))) }
        port = NWEndpoint.Port(integerLiteral: _ownAddress(f)!.port)
        become(.ready)
        offer()
        stack = _spawn { [self] in
            if parameters.udp { hear(Hub(f)) } else { serve(f) }
            stack = 0
            become(.cancelled)
        }
    }
    /// A socket for both families where the system has both
    private func bound() -> (Int32, Int) {
        let kind = parameters.udp ? 2 : 1, number = port!.rawValue
        var a = _Address(v6: [UInt8](repeating: 0, count: 16), port: number)
        if case .hostPort(let h, _)? = parameters.requiredLocalEndpoint { switch h { case .ipv4(let i): a = _Address(v4: Array(i.rawValue), port: number); case .ipv6(let i): a = _Address(v6: Array(i.rawValue), port: number); case .name: break } }
        var f = _socket(a.family, kind)
        if f < 0, a.isV6 { a = _Address(v4: [0, 0, 0, 0], port: number); f = _socket(2, kind) }
        if f < 0 { return (f, Int(-f)) }
        if a.isV6 { _ = _setOption(f, 41, 26, 0) }
        if kind == 1 || parameters.allowLocalEndpointReuse { _ = _setOption(f, 1, 2, 1) }
        var r = _bind(f, a)
        if r == 0, kind == 1 { r = _listen(f, 128) }
        if r < 0 { _ = _native_close(f) }
        return (f, Int(-r))
    }
    private func refuses(_ a: _Address) -> Bool { (parameters.acceptLocalOnly || parameters.requiredInterfaceType == .loopback) && !a.isLoopback && !a.host.starts(with: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 255, 255, 127]) }
    private func take(_ c: NWConnection) { if newConnectionLimit != .max { newConnectionLimit -= 1 }; queue!.async { if let h = self.newConnectionHandler { h(c) } else { c.cancel() } } }
    private func serve(_ f: Int32) {
        while !cancels {
            if newConnectionLimit <= 0 { _park(); continue }
            if _waitFiles([(f, 1)])[0] == 0 { continue }
            while !cancels, newConnectionLimit > 0 {
                let (one, from) = _accept(f)
                if one < 0 { break }
                if refuses(from) { _ = _native_close(one); continue }
                _ = _setOption(one, 6, 1, 1)
                take(NWConnection(Wire(one), parameters))
            }
        }
        _ = _native_close(f)
    }
    /// Who writes for the first time is a new connection; those that there are go on when nobody new is taken.
    private func hear(_ h: Hub) {
        var room = [UInt8](repeating: 0, count: 1 << 16)
        while !cancels || !h.peers.isEmpty {
            if cancels, state != .cancelled { become(.cancelled) }
            if _waitFiles([(h.file, 1)], until: cancels ? _now(0) + 1_000_000_000 : .max)[0] == 0 { continue }
            while true {
                let (n, from) = room.withUnsafeMutableBytes { _receiveFrom(h.file, $0.baseAddress!, 1 << 16) }
                if n < 0 { break }
                if let c = h.peers[from] { c.came(Array(room[..<n])); continue }
                if cancels || newConnectionLimit <= 0 || refuses(from) { continue }
                let c = NWConnection(Wire(h, from), parameters)
                h.peers[from] = c
                c.came(Array(room[..<n]))
                take(c)
            }
        }
    }
}
