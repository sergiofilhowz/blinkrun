// A task of the web that becomes a stream, streams that are captured, and what holds up what is sent in another context; as Apple's
import Foundation
import Network
import Security
nonisolated(unsafe) var only = ""
nonisolated(unsafe) var held: [Any] = []
let lock = NSRecursiveLock()
@Sendable func tell(_ all: Any..., separator: String = " ") { lock.withLock { print(all.map { "\($0)" }.joined(separator: separator)) } }
func part(_ n: String, _ body: () async throws -> Void) async { if only.isEmpty || only == n { do { try await body() } catch { tell("thrown", error) } } }

final class Log: @unchecked Sendable {
    let l = NSLock(); var all: [String] = []
    func add(_ s: String) { l.withLock { all.append(s) } }
    func has(_ s: String) -> Bool { l.withLock { all.contains { $0.hasPrefix(s) } } }
    func wait(_ s: String, _ ms: Int = 3000) async { for _ in 0..<(ms / 5) where !has(s) { try? await Task.sleep(for: .milliseconds(5)) } }
}
func err(_ e: (any Error)?) -> String { guard let e = e as NSError? else { return "nil" }; return "\(e.domain) \(e.code)" }
func short(_ d: Data?) -> String { guard let d else { return "nil" }; return d.count > 60 ? "\(d.count) bytes" : String(decoding: d, as: UTF8.self).debugDescription }
/// A server of HTTP by hand: what comes is written down, what it answers is said by who starts it
final class Server: @unchecked Sendable {
    let q = DispatchQueue(label: "server"), l: NWListener, log: Log, answer: @Sendable (Server, NWConnection, String, Data) -> Void
    var all: [NWConnection] = [], count = 0
    init(_ log: Log, _ tls: NWProtocolTLS.Options? = nil, _ a: @escaping @Sendable (Server, NWConnection, String, Data) -> Void) async throws {
        let p = NWParameters(tls: tls); p.requiredLocalEndpoint = .hostPort(host: "127.0.0.1", port: .any)
        (l, self.log, answer) = (try NWListener(using: p), log, a)
        l.newConnectionHandler = { [self] c in all.append(c); count += 1; c.start(queue: q); head(c, Data()) }
        await withCheckedContinuation { k in l.stateUpdateHandler = { if $0 == .ready { k.resume() } }; l.start(queue: q) }
    }
    var port: Int { Int(l.port!.rawValue) }
    func head(_ c: NWConnection, _ had: Data) {
        if let r = had.range(of: Data("\r\n\r\n".utf8)) {
            let h = String(decoding: had[..<r.lowerBound], as: UTF8.self).components(separatedBy: "\r\n")
            log.add("server hears \(h[0]) | " + h.dropFirst().filter { !$0.hasPrefix("User-Agent") && !$0.hasPrefix("Accept") && !$0.hasPrefix("Host") }.sorted().joined(separator: " | ").replacingOccurrences(of: ":\(port)", with: ":port"))
            answer(self, c, h[0], had[r.upperBound...]); return
        }
        c.receive(minimumIncompleteLength: 1, maximumLength: 1 << 16) { [self] d, _, end, e in if let d { head(c, had + d) } else if end || e != nil { log.add("server's connection ends"); c.cancel() } }
    }
    func say(_ c: NWConnection, _ s: String, _ end: Bool = false) { c.send(content: Data(s.utf8), contentContext: end ? .finalMessage : .defaultMessage, isComplete: true, completion: .contentProcessed { _ in }) }
    func listen(_ c: NWConnection, _ name: String = "server got") { c.receive(minimumIncompleteLength: 1, maximumLength: 1 << 16) { [self] d, _, end, e in if let d { log.add("\(name) \(short(d))") }; if end || e != nil { log.add("\(name) end"); return }; listen(c, name) } }
    func stop() { q.sync { for c in all { c.cancel() }; l.cancel() } }
}
func status(_ s: Stream) -> String { ["not open", "opening", "open", "reading", "writing", "at end", "closed", "error"][Int(s.streamStatus.rawValue)] + (s.streamError == nil ? "" : " " + err(s.streamError)) }
final class Ears: NSObject, URLSessionDataDelegate, URLSessionStreamDelegate, StreamDelegate, @unchecked Sendable {
    let log: Log, how: URLSession.ResponseDisposition; var now: (@Sendable (URLSessionStreamTask) -> Void)?, ends: (InputStream, OutputStream)?, challenge = false
    init(_ l: Log, _ h: URLSession.ResponseDisposition = .becomeStream) { log = l; how = h }
    func urlSession(_ s: URLSession, dataTask t: URLSessionDataTask, didReceive r: URLResponse, completionHandler h: @escaping (URLSession.ResponseDisposition) -> Void) { log.add("response \((r as? HTTPURLResponse)?.statusCode ?? 0) state \(t.state.rawValue)"); h(how) }
    func urlSession(_ s: URLSession, dataTask t: URLSessionDataTask, didBecome n: URLSessionStreamTask) {
        log.add("became a stream: old \(t.state.rawValue) new \(n.state.rawValue) same id \(t.taskIdentifier == n.taskIdentifier) request \(n.originalRequest?.url?.path ?? "nil") \(n.currentRequest?.url?.path ?? "nil") response \((n.response as? HTTPURLResponse)?.statusCode ?? -1) counts \(n.countOfBytesReceived) \(n.countOfBytesExpectedToReceive)"); now?(n)
    }
    func urlSession(_ s: URLSession, dataTask t: URLSessionDataTask, didReceive d: Data) { log.add("data \(short(d))") }
    func urlSession(_ s: URLSession, task t: URLSessionTask, didCompleteWithError e: (any Error)?) { log.add("completed \(type(of: t) is URLSessionStreamTask.Type || t is URLSessionStreamTask ? "stream" : "data") task \(err(e)) state \(t.state.rawValue)") }
    func urlSession(_ s: URLSession, readClosedFor t: URLSessionStreamTask) { log.add("read closed") }
    func urlSession(_ s: URLSession, writeClosedFor t: URLSessionStreamTask) { log.add("write closed") }
    func urlSession(_ s: URLSession, streamTask t: URLSessionStreamTask, didBecome i: InputStream, outputStream o: OutputStream) { log.add("became streams: \(status(i)) \(status(o)) task \(t.state.rawValue) counts \(t.countOfBytesReceived) \(t.countOfBytesSent)"); ends = (i, o); then?(i, o) }
    var then: ((InputStream, OutputStream) -> Void)?
    func urlSession(_ s: URLSession, didReceive c: URLAuthenticationChallenge, completionHandler h: @escaping (URLSession.AuthChallengeDisposition, URLCredential?) -> Void) { log.add("session is asked \(c.protectionSpace.authenticationMethod)"); if let t = c.protectionSpace.serverTrust { h(.useCredential, URLCredential(trust: t)) } else { h(.performDefaultHandling, nil) } }
    func urlSession(_ s: URLSession, task: URLSessionTask, didReceive c: URLAuthenticationChallenge, completionHandler h: @escaping (URLSession.AuthChallengeDisposition, URLCredential?) -> Void) { log.add("task is asked \(c.protectionSpace.authenticationMethod) \(c.protectionSpace.realm ?? "nil") failures \(c.previousFailureCount) proposed \(c.proposedCredential?.user ?? "nil") sender \(c.sender != nil)"); if let t = c.protectionSpace.serverTrust { h(.useCredential, URLCredential(trust: t)) } else if c.previousFailureCount > 1 { h(.cancelAuthenticationChallenge, nil) } else { h(.useCredential, URLCredential(user: "me", password: "pw", persistence: .none)) } }
    func stream(_ s: Stream, handle e: Stream.Event) {
        let n = s is InputStream ? "in" : "out", what = [1: "opened", 2: "has bytes", 4: "has room", 8: "error", 16: "end"][Int(e.rawValue)] ?? "?"
        if e == .hasBytesAvailable, let i = s as? InputStream { var b = [UInt8](repeating: 0, count: 100); let k = i.read(&b, maxLength: 100); log.add("\(n) \(what) \(k) \(k > 0 ? String(decoding: b[..<k], as: UTF8.self) : "")") } else { log.add("\(n) \(what) \(status(s))") }
    }
}
func read(_ t: URLSessionStreamTask, _ log: Log, _ n: String, _ a: Int = 1, _ b: Int = 1000) { t.readData(ofMinLength: a, maxLength: b, timeout: 2) { d, end, e in log.add("read \(n): \(short(d)) end \(end) \(err(e))") } }
func write(_ t: URLSessionStreamTask, _ log: Log, _ s: String) { t.write(Data(s.utf8), timeout: 2) { log.add("wrote \(s): \(err($0))") } }
func show(_ log: Log) { for l in log.all { tell("  " + l) } }
func become(_ what: String, _ said: String, later: String? = nil, closes: Bool = false, _ then: @escaping @Sendable (URLSessionStreamTask, Log) -> Void) async throws {
    let log = Log(), s = try await Server(log) { s, c, h, rest in s.say(c, said); s.listen(c); if let later { s.q.asyncAfter(deadline: .now() + 0.2) { s.say(c, later, closes) } } }
    let ears = Ears(log), session = URLSession(configuration: .ephemeral, delegate: ears, delegateQueue: nil)
    ears.now = { t in then(t, log) }
    session.dataTask(with: URL(string: "http://127.0.0.1:\(s.port)/a")!).resume()
    await log.wait("done"); try? await Task.sleep(for: .milliseconds(300)); session.invalidateAndCancel(); try? await Task.sleep(for: .milliseconds(150)); s.stop()
    tell("== \(what)"); show(log)
}
func capture(_ what: String, tls: NWProtocolTLS.Options? = nil, _ then: @escaping @Sendable (URLSessionStreamTask, Log) -> Void, streams: @escaping @Sendable (InputStream, OutputStream, Log) -> Void) async throws {
    let log = Log(), s = try await Server(log, tls) { _, _, _, _ in }
    s.l.newConnectionHandler = { c in s.all.append(c); c.start(queue: s.q); s.listen(c); s.say(c, "welcome") }
    let ears = Ears(log), session = URLSession(configuration: .ephemeral, delegate: ears, delegateQueue: nil)
    ears.then = { i, o in streams(i, o, log) }
    let t = session.streamTask(withHostName: "127.0.0.1", port: s.port); then(t, log)
    await log.wait("done", 1500); try? await Task.sleep(for: .milliseconds(300)); log.add("task state \(t.state.rawValue) error \(err(t.error))"); session.invalidateAndCancel(); try? await Task.sleep(for: .milliseconds(150))
    if let (i, o) = ears.ends { log.add("streams after the session: \(status(i)) \(status(o))"); i.close(); o.close() }
    try? await Task.sleep(for: .milliseconds(100)); s.stop()
    tell("== \(what)"); show(log)
}
/// What is sent in parts, in one context and in others
func holds(_ what: String, _ send: @escaping @Sendable (NWConnection, Log) -> Void) async throws {
    let log = Log(), s = try await Server(log) { _, _, _, _ in }
    s.l.newConnectionHandler = { c in s.all.append(c); c.start(queue: s.q); s.listen(c) }
    let c = NWConnection(host: "127.0.0.1", port: s.l.port!, using: .tcp); c.start(queue: s.q); send(c, log)
    try? await Task.sleep(for: .milliseconds(500)); c.cancel(); try? await Task.sleep(for: .milliseconds(100)); s.stop(); tell("== \(what)"); show(log)
}
func put(_ c: NWConnection, _ log: Log, _ s: String, _ whole: Bool, _ x: NWConnection.ContentContext = .defaultMessage) { c.send(content: Data(s.utf8), contentContext: x, isComplete: whole, completion: .contentProcessed { log.add("sent \(s) \($0.map { "\($0)" } ?? "nil")") }) }
func asks() async throws {
    let two: @Sendable (URLSessionStreamTask, Log) -> Void = { t, log in t.resume(); read(t, log, "one"); read(t, log, "two"); write(t, log, "more"); DispatchQueue.global().asyncAfter(deadline: .now() + 0.5) { log.add("done") } }
    await part("become") { try await become("with a length", "HTTP/1.1 200 OK\r\nContent-Type: a/b\r\nContent-Length: 5\r\n\r\nhello", later: " and on", two); try await become("without one", "HTTP/1.1 200 OK\r\nX: y\r\n\r\nhello", later: " and on", closes: true, two); try await become("without one, a kind said", "HTTP/1.1 200 OK\r\nContent-Type: a/b\r\n\r\nhello", later: " and on", closes: true, two) }
    await part("captured") { try await become("captured", "HTTP/1.1 200 OK\r\nContent-Type: a/b\r\n\r\nhello", later: " and on") { t, log in t.captureStreams(); t.resume(); DispatchQueue.global().asyncAfter(deadline: .now() + 0.5) { log.add("done") } }; try await become("in chunks", "HTTP/1.1 200 OK\r\nContent-Type: a/b\r\nTransfer-Encoding: chunked\r\n\r\n5\r\nhello\r\n", later: "0\r\n\r\n", two) }
    await part("holds") {
        try await holds("a part, then the end") { c, log in put(c, log, "a", false); put(c, log, "b", true, .finalMessage) }
        try await holds("a part, then another context") { c, log in let x = NWConnection.ContentContext(identifier: "x"); put(c, log, "a", false); put(c, log, "b", true, x); put(c, log, "c", true) }
        try await holds("a part, then the rest") { c, log in put(c, log, "a", false); put(c, log, "b", false); put(c, log, "c", true); put(c, log, "d", true, .finalMessage) }
        try await holds("a part, then the default stream") { c, log in put(c, log, "a", false); put(c, log, "b", true, .defaultStream); put(c, log, "c", false, .defaultStream) }
        try await holds("with another before it") { c, log in let x = NWConnection.ContentContext(identifier: "x", antecedent: .defaultMessage); put(c, log, "a", false); put(c, log, "b", true, x); put(c, log, "c", true) }
    }
}
func question() async throws { try await asks() }
try await question()
