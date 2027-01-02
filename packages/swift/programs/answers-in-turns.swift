// Answers that come in parts, a task that becomes a stream, and a URLProtocol that asks for a login; as Apple's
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
    func say(_ c: NWConnection, _ s: String, _ end: Bool = false) { c.send(content: Data(s.utf8), contentContext: end ? .finalMessage : .defaultMessage, isComplete: end, completion: .contentProcessed { _ in }) }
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
final class Mine: URLProtocol, URLAuthenticationChallengeSender, @unchecked Sendable {
    nonisolated(unsafe) static var log: Log!
    override class func canInit(with r: URLRequest) -> Bool { r.url?.scheme == "mine" }
    override class func canonicalRequest(for r: URLRequest) -> URLRequest { r }
    override func startLoading() { Mine.log.add("starts \(client.map { _ in "with a client" } ?? "alone")"); ask(0) }
    func ask(_ n: Int) { client?.urlProtocol(self, didReceive: URLAuthenticationChallenge(protectionSpace: URLProtectionSpace(host: "h", port: 1, protocol: "mine", realm: "r", authenticationMethod: NSURLAuthenticationMethodHTTPBasic), proposedCredential: nil, previousFailureCount: n, failureResponse: nil, error: nil, sender: self)) }
    override func stopLoading() { Mine.log.add("stops") }
    func end(_ s: String) { Mine.log.add(s); client?.urlProtocol(self, didReceive: HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: "HTTP/1.1", headerFields: nil)!, cacheStoragePolicy: .notAllowed); client?.urlProtocol(self, didLoad: Data("in".utf8)); client?.urlProtocolDidFinishLoading(self) }
    func use(_ c: URLCredential, for a: URLAuthenticationChallenge) { if a.previousFailureCount == 0, request.url?.host == "twice" { Mine.log.add("not \(c.user ?? "nil")"); ask(1) } else { end("sender is told \(c.user ?? "nil") \(c.password ?? "nil")") } }
    func continueWithoutCredential(for a: URLAuthenticationChallenge) { end("sender is told to go on without") }
    func cancel(_ a: URLAuthenticationChallenge) { Mine.log.add("sender is told to cancel"); client?.urlProtocol(self, didFailWithError: URLError(.userCancelledAuthentication)) }
    func performDefaultHandling(for a: URLAuthenticationChallenge) { end("sender is told the default") }
    func rejectProtectionSpaceAndContinue(with a: URLAuthenticationChallenge) { end("sender is told to reject") }
}
final class Answers: NSObject, URLSessionTaskDelegate, @unchecked Sendable {
    let log: Log, how: URLSession.AuthChallengeDisposition, who: URLCredential?
    init(_ l: Log, _ h: URLSession.AuthChallengeDisposition, _ c: URLCredential?) { (log, how, who) = (l, h, c) }
    func urlSession(_ s: URLSession, task: URLSessionTask, didReceive c: URLAuthenticationChallenge, completionHandler h: @escaping (URLSession.AuthChallengeDisposition, URLCredential?) -> Void) { log.add("asked \(c.protectionSpace.host) \(c.protectionSpace.realm ?? "nil") failures \(c.previousFailureCount) sender is the protocol \(c.sender is Mine)"); h(how, who) }
}
func own(_ what: String, _ host: String, _ how: URLSession.AuthChallengeDisposition?, _ c: URLCredential? = nil) async {
    let log = Log(); Mine.log = log; let f = URLSessionConfiguration.ephemeral; f.protocolClasses = [Mine.self]
    let s = URLSession(configuration: f, delegate: how.map { Answers(log, $0, c) }, delegateQueue: nil)
    s.dataTask(with: URL(string: "mine://\(host)/")!) { d, r, e in log.add("answer \(short(d)) \((r as? HTTPURLResponse)?.statusCode ?? 0) \(err(e))"); log.add("done") }.resume()
    await log.wait("done", 1500); try? await Task.sleep(for: .milliseconds(100)); s.invalidateAndCancel(); tell("== \(what)"); show(log)
}
func asks() async throws {
    let two: @Sendable (URLSessionStreamTask, Log) -> Void = { t, log in t.resume(); read(t, log, "one"); read(t, log, "two"); write(t, log, "more"); DispatchQueue.global().asyncAfter(deadline: .now() + 0.5) { log.add("done") } }
    await part("become") { try await become("with a length", "HTTP/1.1 200 OK\r\nContent-Length: 5\r\n\r\nhello", later: " and on", two); try await become("without one", "HTTP/1.1 200 OK\r\nX: y\r\n\r\nhello", later: " and on", closes: true, two) }
    await part("chunked") { try await become("in chunks", "HTTP/1.1 200 OK\r\nTransfer-Encoding: chunked\r\n\r\n5\r\nhello\r\n", later: "0\r\n\r\n", two); try await become("101", "HTTP/1.1 101 Switching Protocols\r\nConnection: Upgrade\r\nUpgrade: mine\r\n\r\nhello", later: " and on", two) }
    await part("idle") { try await become("not resumed", "HTTP/1.1 200 OK\r\nContent-Length: 5\r\n\r\nhello") { t, log in read(t, log, "one"); DispatchQueue.global().asyncAfter(deadline: .now() + 0.5) { log.add("done") } }; try await become("captured", "HTTP/1.1 200 OK\r\nX: y\r\n\r\nhello", later: " and on") { t, log in t.captureStreams(); t.resume(); DispatchQueue.global().asyncAfter(deadline: .now() + 0.5) { log.add("done") } } }
    let talk: @Sendable (InputStream, OutputStream, Log) -> Void = { i, o, log in
        DispatchQueue.global().async { i.open(); o.open(); log.add("opened: \(status(i)) \(status(o))"); var b = [UInt8](repeating: 0, count: 100); let n = i.read(&b, maxLength: 100); log.add("in \(n) \(n > 0 ? String(decoding: b[..<n], as: UTF8.self) : "")"); log.add("out \(o.write([104, 105], maxLength: 2)) \(status(o))"); log.add("done") }
    }
    let me = URLCredential(user: "me", password: "pw", persistence: .none)
    await part("protocol") { await own("with a credential", "once", .useCredential, me); await own("without one", "once", .useCredential); await own("twice", "twice", .useCredential, me); await own("default", "once", .performDefaultHandling); await own("rejected", "once", .rejectProtectionSpace); await own("cancelled", "once", .cancelAuthenticationChallenge); await own("nobody answers", "once", nil) }
}
func question() async throws { try await asks() }
try await question()
