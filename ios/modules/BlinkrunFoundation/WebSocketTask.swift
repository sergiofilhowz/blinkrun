import Dispatch
import Foundation
import FoundationNetworking

// URLSession's WebSocket, on a socket of Blinkrun's own: Linux's asks libcurl for it, which distributions build without.

/// It is one of Linux's by its kind alone; nothing of it reaches libcurl.
final class OwnWebSocketTask: URLSessionWebSocketTask, @unchecked Sendable {
    private static let lock = NSLock()
    nonisolated(unsafe) private static var last = 1_000_000, open: [ObjectIdentifier: [OwnWebSocketTask]] = [:]
    private let number: Int, asked: URLRequest, within: URLSession, work = DispatchQueue(label: "blinkrun.websocket"), lock = NSLock()
    private var wire: Wire?, frames = WebSocketFrames(client: true), key = "", greeted = false, begun = false, over: (any Error)?, bye = false
    private var messages: [Message] = [], waiting: [@Sendable (Result<Message, any Error>) -> Void] = [], pings: [@Sendable ((any Error)?) -> Void] = []
    private var early: [(Int, Data, @Sendable ((any Error)?) -> Void)] = []
    private var most = 1 << 20, code = CloseCode.invalid, said: Data?, answered: URLResponse?

    init(_ r: URLRequest, _ s: URLSession) {
        (asked, within) = (r, s)
        number = Self.lock.withLock { Self.last += 1; return Self.last }
        super.init()
    }
    override var taskIdentifier: Int { number }
    override var originalRequest: URLRequest? { asked }
    override var currentRequest: URLRequest? { asked }
    override var response: URLResponse? { lock.withLock { answered } }
    override var maximumMessageSize: Int { get { lock.withLock { most } } set { lock.withLock { most = newValue } } }
    override var closeCode: CloseCode { lock.withLock { code } }
    override var closeReason: Data? { lock.withLock { said } }

    private var ear: (any URLSessionWebSocketDelegate)? { within.delegate as? any URLSessionWebSocketDelegate }
    private func tell(_ f: @escaping @Sendable () -> Void) { within.delegateQueue.addOperation(f) }
    private static func wrong(_ code: Int, _ words: String, _ url: URL?) -> NSError {
        NSError(domain: NSURLErrorDomain, code: code, userInfo: [NSLocalizedDescriptionKey: words].merging(url.map { [NSURLErrorFailingURLStringErrorKey: $0.absoluteString] } ?? [:]) { a, _ in a })
    }
    private static func posix(_ e: Int32) -> NSError { NSError(domain: NSPOSIXErrorDomain, code: Int(e), userInfo: [NSLocalizedDescriptionKey: String(cString: strerror(e))]) }

    override func resume() { work.async { [self] in guard !begun, over == nil else { return }; begun = true; Self.lock.withLock { Self.open[ObjectIdentifier(within), default: []].append(self) }; begin() } }
    private func begin() {
        guard let url = asked.url, let host = url.host else { return end(Self.wrong(NSURLErrorBadURL, "bad URL", asked.url)) }
        if url.scheme == "wss" || url.scheme == "https" { unready("a WebSocket with TLS") as Void }
        work.asyncAfter(deadline: .now() + asked.timeoutInterval) { [weak self] in if let self, !greeted { end(Self.wrong(NSURLErrorTimedOut, "The request timed out.", url)) } }
        dial(host.trimmingCharacters(in: ["[", "]"]), UInt16(url.port ?? 80), on: work) { [self] found in
            guard over == nil else { if case .success(let w) = found { w.end() }; return }
            switch found {
            case .failure(.name): end(Self.wrong(NSURLErrorCannotFindHost, "A server with the specified hostname could not be found.", url))
            case .failure(.socket): end(Self.wrong(NSURLErrorCannotConnectToHost, "Could not connect to the server.", url))
            case .success(let w):
                wire = w
                w.heard = { [weak self] in self?.heard($0) }
                key = WebSocketFrames.key()
                let more = (within.configuration.httpAdditionalHeaders ?? [:]).reduce(into: [String: String]()) { $0["\($1.key)"] = "\($1.value)" }.merging(asked.allHTTPHeaderFields ?? [:]) { $1 }
                w.send(WebSocketFrames.hello(host + (url.port.map { ":\($0)" } ?? ""), (url.path.isEmpty ? "/" : url.path(percentEncoded: true)) + (url.query(percentEncoded: true).map { "?\($0)" } ?? ""), key, more)) { _ in }
            }
        }
    }
    private func heard(_ d: Data?) {
        guard let d else {
            // The other side is gone: after its goodbye that is the end, and before it a fault.
            return end(bye ? nil : greeted ? Self.posix(ENOTCONN) : Self.wrong(NSURLErrorNetworkConnectionLost, "The network connection was lost.", asked.url))
        }
        frames.got += d
        if !greeted {
            guard let (line, headers) = frames.greeting() else { return }
            let status = Int(line.split(separator: " ").dropFirst().first ?? "") ?? 0
            lock.withLock { answered = HTTPURLResponse(url: asked.url!, statusCode: status, httpVersion: "HTTP/1.1", headerFields: headers) }
            guard status == 101, headers["sec-websocket-accept"] == WebSocketFrames.word(key) else { return end(Self.wrong(NSURLErrorBadServerResponse, "There was a bad response from the server.", asked.url)) }
            greeted = true
            let chosen = headers["sec-websocket-protocol"]
            tell { [self] in ear?.urlSession(within, webSocketTask: self, didOpenWithProtocol: chosen) }
            for (o, d, f) in early { put(o, d, f) }
            early = []
        }
        do {
            while over == nil, let (o, d) = try frames.next(most: maximumMessageSize) {
                switch o {
                case 1: guard let s = String(data: d, encoding: .utf8) else { throw WebSocketFrames.Wrong() }; messages.append(.string(s))
                case 2: messages.append(.data(d))
                case 9: wire?.send(frames.frame(10, d)) { _ in }
                case 10: if !pings.isEmpty { let f = pings.removeFirst(); tell { f(nil) } }
                default:
                    let c = d.count >= 2 ? CloseCode(rawValue: Int(d[d.startIndex]) << 8 | Int(d[d.startIndex + 1])) ?? .invalid : .noStatusReceived, why = d.count > 2 ? Data(d.dropFirst(2)) : nil
                    lock.withLock { (code, said) = (c, why) }
                    if !bye { wire?.send(frames.frame(8, Data(d.prefix(2)))) { _ in } }
                    bye = true
                    give()
                    tell { [self] in ear?.urlSession(within, webSocketTask: self, didCloseWith: c, reason: why) }
                    wire?.finish()
                    return end(nil)
                }
            }
        } catch { return end(Self.posix(frames.got.count > maximumMessageSize ? EMSGSIZE : EPROTO)) }
        give()
    }
    private func give() { while !waiting.isEmpty, !messages.isEmpty { let (f, m) = (waiting.removeFirst(), messages.removeFirst()); tell { f(.success(m)) } } }
    /// Nothing more comes or goes. Who waits is told `e`, or that it isn't connected.
    private func end(_ e: (any Error)?) {
        guard over == nil else { return }
        over = e ?? Self.posix(ENOTCONN)
        let (all, sent, own) = (waiting, pings.map { $0 } + early.map { $0.2 }, over!)
        (waiting, pings, early) = ([], [], [])
        for f in all { tell { f(.failure(own)) } }
        for f in sent { tell { f(own) } }
        if let w = wire { wire = nil; work.async { w.end() } }
        tell { [self] in (within.delegate as? any URLSessionTaskDelegate)?.urlSession(within, task: self, didCompleteWithError: e) }
        Self.lock.withLock { Self.open[ObjectIdentifier(within)]?.removeAll { $0 === self } }
    }

    private func put(_ o: Int, _ d: Data, _ done: @escaping @Sendable ((any Error)?) -> Void) {
        guard over == nil else { let e = over; return tell { done(e) } }
        guard greeted, let wire else { return early.append((o, d, done)) }
        wire.send(frames.frame(o, d)) { [self] e in tell { done(e.map(Self.posix)) } }
    }
    func put(_ m: Message, _ done: @escaping @Sendable ((any Error)?) -> Void) {
        work.async { [self] in
            switch m {
            case .string(let s): put(1, Data(s.utf8), done)
            case .data(let d): put(2, d, done)
            @unknown default: unready("a message of a new kind")
            }
        }
    }
    func take(_ done: @escaping @Sendable (Result<Message, any Error>) -> Void) {
        work.async { [self] in
            if !messages.isEmpty { let m = messages.removeFirst(); return tell { done(.success(m)) } }
            if let over { return tell { done(.failure(over)) } }
            waiting.append(done)
        }
    }
    func ping(_ done: @escaping @Sendable ((any Error)?) -> Void) {
        work.async { [self] in
            if let over { return tell { done(over) } }
            put(9, Data()) { [self] e in work.async { [self] in if e == nil, over == nil { return }; if !pings.isEmpty { let f = pings.removeFirst(); tell { f(e ?? self.over) } } } }
            pings.append(done)
        }
    }
    override func cancel() { work.async { [self] in end(Self.wrong(NSURLErrorCancelled, "cancelled", asked.url)) } }
    override func cancel(with c: CloseCode, reason: Data?) {
        work.async { [self] in
            guard over == nil, !bye else { return }
            guard greeted, let wire else { return end(Self.wrong(NSURLErrorCancelled, "cancelled", asked.url)) }
            bye = true
            lock.withLock { (code, said) = (c, reason) }
            wire.send(frames.frame(8, Data([UInt8(c.rawValue >> 8 & 255), UInt8(c.rawValue & 255)]) + (reason ?? Data()))) { _ in }
            // It ends as the other side says goodbye too, or without it a while later.
            work.asyncAfter(deadline: .now() + 5) { [weak self] in self?.end(nil) }
        }
    }
    static func cancelAll(of s: URLSession) { for one in lock.withLock({ open.removeValue(forKey: ObjectIdentifier(s)) ?? [] }) { one.cancel() } }
}

/// These can't be overridden: so what an app calls is here, in the place of Linux's.
extension URLSessionWebSocketTask {
    public func send(_ m: Message, completionHandler done: @escaping @Sendable ((any Error)?) -> Void) { (self as! OwnWebSocketTask).put(m, done) }
    public func receive(completionHandler done: @escaping @Sendable (Result<Message, any Error>) -> Void) { (self as! OwnWebSocketTask).take(done) }
    public func sendPing(pongReceiveHandler done: @escaping @Sendable ((any Error)?) -> Void) { (self as! OwnWebSocketTask).ping(done) }
    public func send(_ m: Message) async throws { try await withCheckedThrowingContinuation { (c: CheckedContinuation<Void, any Error>) in send(m) { $0.map { c.resume(throwing: $0) } ?? c.resume() } } }
    public func receive() async throws -> Message { try await withCheckedThrowingContinuation { c in receive { c.resume(with: $0) } } }
}
extension URLSession {
    public func webSocketTask(with url: URL) -> URLSessionWebSocketTask { OwnWebSocketTask(URLRequest(url: url), self) }
    public func webSocketTask(with r: URLRequest) -> URLSessionWebSocketTask { OwnWebSocketTask(r, self) }
    public func webSocketTask(with url: URL, protocols: [String]) -> URLSessionWebSocketTask {
        var r = URLRequest(url: url)
        r.setValue(protocols.joined(separator: ", "), forHTTPHeaderField: "Sec-WebSocket-Protocol")
        return OwnWebSocketTask(r, self)
    }
    public func invalidateAndCancel() { OwnWebSocketTask.cancelAll(of: self); self.FoundationNetworking::invalidateAndCancel() }
}
