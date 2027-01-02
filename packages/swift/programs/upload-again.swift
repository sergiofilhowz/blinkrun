// An upload that was cut off goes on where the server has it, by itself or later; what the server hears of it, and what becomes of streams that somebody has
import Foundation
import Network
nonisolated(unsafe) var only = ""
nonisolated(unsafe) var held: [Any] = []
let lock = NSRecursiveLock()
@Sendable func tell(_ s: String) { lock.withLock { print(s) } }
func part(_ n: String, _ body: () async throws -> Void) async { if only.isEmpty || only == n { do { try await body() } catch { tell("thrown \(error)") } } }

final class Log: @unchecked Sendable {
    let l = NSLock(); var all: [String] = []
    func add(_ s: String) { l.withLock { all.append(s) } }
    /// What the server says comes after the rest: which of two is first is anybody's.
    func forget() { l.withLock { for s in all.filter({ $0.hasPrefix("hears") }) + all.filter({ !$0.hasPrefix("server") && !$0.hasPrefix("hears") }) + all.filter({ $0.hasPrefix("server") && $0 != "server's connection ends" }) { print("  " + s) }; all = [] } }
    /// What each of two streams says: when the server's bytes come, the other one may have room again or not yet.
    func byStream() { l.withLock { for s in all.filter({ $0.hasPrefix("in ") }) + all.filter({ !$0.hasPrefix("in ") }) { print("  " + s) }; all = [] } }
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
final class Ears: NSObject, URLSessionDataDelegate, @unchecked Sendable {
    let log: Log; var last = -1, kept: Data?
    init(_ l: Log) { log = l }
    func urlSession(_ s: URLSession, task: URLSessionTask, didSendBodyData n: Int64, totalBytesSent t: Int64, totalBytesExpectedToSend all: Int64) { if last < 0 || t == all || t < last { log.add("sent first or last or again: \(t == n ? "from the start" : t > n ? "further on" : "odd") \(t == all) of \(all)") }; last = Int(t) }
    func urlSession(_ s: URLSession, task: URLSessionTask, didReceiveInformationalResponse r: HTTPURLResponse) { log.add("hears \(r.statusCode) \(r.allHeaderFields.keys.map { "\($0)" }.sorted())") }
    func urlSession(_ s: URLSession, dataTask: URLSessionDataTask, didReceive r: URLResponse, completionHandler h: @escaping (URLSession.ResponseDisposition) -> Void) { log.add("response \((r as? HTTPURLResponse)?.statusCode ?? 0) of \(r.url?.path ?? "nil")"); h(.allow) }
    func urlSession(_ s: URLSession, dataTask: URLSessionDataTask, didReceive d: Data) { log.add("data \(short(d))") }
    func urlSession(_ s: URLSession, task: URLSessionTask, didFinishCollecting m: URLSessionTaskMetrics) { log.add("metrics \(m.transactionMetrics.map { "\($0.request.httpMethod ?? "nil") \($0.request.url?.path ?? "nil") \(($0.response as? HTTPURLResponse)?.statusCode ?? 0)" })") }
    func urlSession(_ s: URLSession, task t: URLSessionTask, didCompleteWithError e: (any Error)?) { kept = (e as? URLError)?.uploadTaskResumeData; log.add("completed \(err(e)) resume data \(kept != nil) sent \(e == nil ? "\(t.countOfBytesSent) of \(t.countOfBytesExpectedToSend)" : "some") request \(t.currentRequest?.httpMethod ?? "nil") \(t.currentRequest?.url?.path ?? "nil") state \(t.state.rawValue)"); log.add("over") }
}
struct Way: Sendable {
    var size = 3_000_000, stops = 300_000, offset = 100_000, place = "/rest", head = "HTTP/1.1 204 No Content\r\nUpload-Complete: ?0\r\nUpload-Offset: OFFSET\r\n\r\n", patch = "HTTP/1.1 200 OK\r\nContent-Length: 2\r\n\r\nok", patchStops: Int?, method = "POST", first = "104 Upload Resumption Supported", limit = ""
}
func run(_ what: String, _ way: Way = Way(), cancels: Bool, starts: @escaping @Sendable (URLSession, URLRequest, Data) -> URLSessionUploadTask = { $0.uploadTask(with: $1, from: $2) }, again: Bool = true) async throws {
    tell("== \(what)")
    let log = Log(), patches = Count(), posts = Count(), s = try await Server(log) { s, c, h, rest in
        let isFirst = !h.contains(way.place)
        if h.hasPrefix("HEAD") { s.say(c, way.head.replacingOccurrences(of: "OFFSET", with: "\(way.offset)").replacingOccurrences(of: "\r\n\r\n", with: "\r\nUpload-Draft-Interop-Version: 6\r\nCache-Control: no-store\r\n\r\n")); s.head(c, Data()); return }
        if h.hasPrefix("DELETE") { s.say(c, "HTTP/1.1 204 No Content\r\n\r\n"); s.head(c, Data()); return }
        if isFirst { s.say(c, "HTTP/1.1 \(way.first)\r\nLocation: \(way.place.hasPrefix("/") ? "http://127.0.0.1:\(s.port)" : "")\(way.place)\r\nUpload-Draft-Interop-Version: 6\r\n\(way.limit)\r\n") }
        let n = isFirst ? posts.next() : patches.next(), want = isFirst ? way.size : way.size - way.offset, stops = isFirst ? n == 1 ? way.stops : .max : n == 1 ? way.patchStops ?? .max : .max
        @Sendable func take(_ had: Int) {
            if had >= stops { log.add("server has enough"); if !isFirst || !cancels { c.forceCancel() }; return }
            if had >= want { log.add("server has \(min(had, want))"); s.say(c, isFirst ? "HTTP/1.1 200 OK\r\nContent-Length: 3\r\n\r\nall" : way.patch); s.head(c, Data()); return }
            c.receive(minimumIncompleteLength: 1, maximumLength: 1 << 16) { d, _, end, e in if let d { take(had + d.count) } else { log.add("server's connection ends early: \(had < want)") } }
        }
        take(rest.count)
    }
    let ears = Ears(log), session = URLSession(configuration: .ephemeral, delegate: ears, delegateQueue: nil)
    var r = URLRequest(url: URL(string: "http://127.0.0.1:\(s.port)/up")!); r.httpMethod = way.method; r.setValue("text/plain", forHTTPHeaderField: "Content-Type"); r.setValue("own", forHTTPHeaderField: "X-Own")
    let t = starts(session, r, Data(repeating: 97, count: way.size)); t.resume()
    if cancels { await log.wait("server has enough"); try? await Task.sleep(for: .milliseconds(100)); let d = await t.cancelByProducingResumeData(); await log.wait("over"); log.add("cancelled with \(d != nil)") }
    await log.wait("over", 6000)
    if let d = ears.kept, again {
        log.forget(); ears.last = -1; let n = session.uploadTask(withResumeData: d); n.resume(); await log.wait("over", 6000)
        if let d = ears.kept { log.add("once more"); log.forget(); let n = session.uploadTask(withResumeData: d); n.resume(); await log.wait("over", 6000) }
    }
    session.invalidateAndCancel(); s.stop(); log.forget()
}
final class Count: @unchecked Sendable { let l = NSLock(); var n = 0; func next() -> Int { l.withLock { n += 1; return n } } }
func small(_ what: String, _ starts: @escaping @Sendable (URLSession, URLRequest) async throws -> Void, method: String = "POST") async throws {
    tell("== \(what)")
    let log = Log(), s = try await Server(log) { s, c, h, rest in s.q.asyncAfter(deadline: .now() + 0.1) { s.say(c, "HTTP/1.1 200 OK\r\nContent-Length: 2\r\n\r\nok") } }, session = URLSession(configuration: .ephemeral)
    var r = URLRequest(url: URL(string: "http://127.0.0.1:\(s.port)/up")!); r.httpMethod = method
    do { try await starts(session, r) } catch { log.add("thrown \(err(error))") }
    try? await Task.sleep(for: .milliseconds(100)); session.invalidateAndCancel(); s.stop(); log.forget()
}
/// What becomes of a stream task's two streams, each line said as it comes
final class Streams: NSObject, URLSessionStreamDelegate, StreamDelegate, @unchecked Sendable {
    let log: Log, then: @Sendable (InputStream, OutputStream, Streams) -> Void; init(_ l: Log, _ t: @escaping @Sendable (InputStream, OutputStream, Streams) -> Void) { log = l; then = t }
    func urlSession(_ s: URLSession, streamTask t: URLSessionStreamTask, didBecome i: InputStream, outputStream o: OutputStream) { log.add("became streams"); held += [i, o]; then(i, o, self) }
    func stream(_ s: Stream, handle e: Stream.Event) {
        let n = s is InputStream ? "in" : "out", what = [1: "opened", 2: "has bytes", 4: "has room", 8: "error", 16: "end"][Int(e.rawValue)] ?? "?"
        if e == .hasBytesAvailable, let i = s as? InputStream { var b = [UInt8](repeating: 0, count: 100); let k = i.read(&b, maxLength: 100); log.add("\(n) \(what) \(k) \(k > 0 ? String(decoding: b[..<k], as: UTF8.self) : "")") } else { log.add("\(n) \(what) \(s.streamStatus.rawValue) \(err(s.streamError))") }
        if e == .hasSpaceAvailable, let o = s as? OutputStream, !wrote { wrote = true; log.add("wrote \(o.write([104, 105], maxLength: 2))") }
    }
    var wrote = false
}
func captures(_ what: String, _ then: @escaping @Sendable (InputStream, OutputStream, Streams) -> Void) async throws {
    tell("== \(what)")
    let log = Log(), s = try await Server(log) { _, _, _, _ in }
    s.l.newConnectionHandler = { c in s.all.append(c); c.start(queue: s.q); s.listen(c); s.say(c, "welcome"); s.q.asyncAfter(deadline: .now() + 0.4) { s.say(c, "later", true) } }
    let ears = Streams(log, then), session = URLSession(configuration: .ephemeral, delegate: ears, delegateQueue: nil), t = session.streamTask(withHostName: "127.0.0.1", port: s.port)
    t.resume(); t.captureStreams(); try? await Task.sleep(for: .milliseconds(1000)); log.add("task \(t.state.rawValue)"); log.byStream()
}
func asks() async throws {
    await part("lost") {
        try await run("the server has lost it", Way(head: "HTTP/1.1 404 Not Found\r\nContent-Length: 0\r\n\r\n"), cancels: true)
        try await run("the server has all of it", Way(offset: 3_000_000, head: "HTTP/1.1 204 No Content\r\nUpload-Complete: ?1\r\nUpload-Offset: OFFSET\r\n\r\n"), cancels: true)
        try await run("no offset", Way(head: "HTTP/1.1 204 No Content\r\nUpload-Complete: ?0\r\n\r\n"), cancels: true)
        try await run("the rest is refused", Way(patch: "HTTP/1.1 409 Conflict\r\nContent-Length: 2\r\n\r\nno"), cancels: true)
    }
    await part("others") {
        try await run("PUT, a path", Way(place: "/only/path", method: "PUT"), cancels: true)
        try await run("the head has a length and 200", Way(head: "HTTP/1.1 200 OK\r\nContent-Length: 0\r\nUpload-Complete: ?0\r\nUpload-Offset: OFFSET\r\n\r\n"), cancels: true)
        try await run("out of a file", cancels: true, starts: { s, r, d in let u = URL(fileURLWithPath: NSTemporaryDirectory() + "up \(ProcessInfo.processInfo.processIdentifier).txt"); try! d.write(to: u); return s.uploadTask(with: r, fromFile: u) })
        try await run("with a limit", Way(limit: "Upload-Limit: max-size=5000000, max-append-size=1000000\r\n"), cancels: true)
    }
    await part("kinds") {
        try await small("upload(for:from:)") { s, r in _ = try await s.upload(for: r, from: Data("x".utf8)) }
        try await small("nothing to upload") { s, r in _ = try await s.upload(for: r, from: Data()) }
        try await small("PUT", { s, r in _ = try await s.upload(for: r, from: Data("x".utf8)) }, method: "PUT")
        try await small("PATCH", { s, r in _ = try await s.upload(for: r, from: Data("x".utf8)) }, method: "PATCH")
        try await small("a data task with a body") { s, r in var r = r; r.httpBody = Data("x".utf8); _ = try await s.data(for: r) }
        try await small("own fields") { s, r in var r = r; r.setValue("?0", forHTTPHeaderField: "Upload-Complete"); r.setValue("9", forHTTPHeaderField: "Upload-Draft-Interop-Version"); _ = try await s.upload(for: r, from: Data("x".utf8)) }
        for d in [Data(), Data("nothing".utf8)] { let log = Log(), e = Ears(log), s = URLSession(configuration: .ephemeral, delegate: e, delegateQueue: nil), t = s.uploadTask(withResumeData: d); log.add("out of \(d.count) bytes: state \(t.state.rawValue) request \(t.originalRequest?.url?.absoluteString ?? "nil") \(t.error.map { err($0) } ?? "no error")"); t.resume(); await log.wait("over", 2000); s.invalidateAndCancel(); log.forget() }
        let log = Log(), e = Ears(log), s = URLSession(configuration: .ephemeral, delegate: e, delegateQueue: nil), t = s.uploadTask(with: URLRequest(url: URL(string: "http://127.0.0.1:9/up")!), from: Data("x".utf8)); log.add("not begun: \(await t.cancelByProducingResumeData() != nil)"); await log.wait("over", 2000); s.invalidateAndCancel(); log.forget()
    }
    await part("captures") {
        try await captures("by a queue") { i, o, e in for s in [i, o] as [Stream] { s.delegate = e }; CFReadStreamSetDispatchQueue(i, .global()); CFWriteStreamSetDispatchQueue(o, .global()); i.open(); o.open() }
        try await captures("by the main run loop") { i, o, e in nonisolated(unsafe) let (i, o) = (i, o); DispatchQueue.main.async { for s in [i, o] as [Stream] { s.delegate = e; s.schedule(in: .main, forMode: .common) }; i.open(); o.open() } }
    }
}
func question() async throws { try await asks() }
try await question()
