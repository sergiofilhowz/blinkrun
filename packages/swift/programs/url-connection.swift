// NSURLConnection: what its delegate hears, where and in which order, logins, when it begins and ends, and the methods of the class, with a server in this
// same program. UNMEASURED
import Foundation
import Network
nonisolated(unsafe) var only = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : ""
let lock = NSRecursiveLock()
func print(_ all: Any..., separator: String = " ") { lock.withLock { Swift.print(all.map { "\($0)" }.joined(separator: separator)) } }
func part(_ n: String, _ body: () async throws -> Void) async { if only.isEmpty || only == n { do { try await body() } catch { print("thrown", error) } } }
final class Log: @unchecked Sendable { let l = NSLock(); var all: [String] = []; func add(_ s: String) { l.withLock { all.append(s) } }; func has(_ s: String) -> Bool { l.withLock { all.contains { $0.hasPrefix(s) } } } }
func err(_ e: (any Error)?) -> String { guard let e = e as NSError? else { return "nil" }; return "\(type(of: e)) \(e.domain) \(e.code) \(e.userInfo.keys.sorted())" }
func short(_ d: Data?) -> String { guard let d else { return "nil" }; return d.count > 60 ? "\(d.count) bytes" : String(decoding: d, as: UTF8.self).debugDescription }
/// A server of HTTP by hand, on 127.0.0.1
final class Server: @unchecked Sendable {
    let q = DispatchQueue(label: "server"), l: NWListener, log: Log; var all: [NWConnection] = [], seen = 0
    init(_ log: Log) async throws {
        let p = NWParameters.tcp; p.requiredLocalEndpoint = .hostPort(host: "127.0.0.1", port: .any)
        (l, self.log) = (try NWListener(using: p), log)
        l.newConnectionHandler = { [self] c in all.append(c); c.start(queue: q); head(c, Data()) }
        await withCheckedContinuation { k in l.stateUpdateHandler = { if $0 == .ready { k.resume() } }; l.start(queue: q) }
    }
    var port: Int { Int(l.port!.rawValue) }
    func head(_ c: NWConnection, _ had: Data) {
        if let r = had.range(of: Data("\r\n\r\n".utf8)) {
            let h = String(decoding: had[..<r.lowerBound], as: UTF8.self).components(separatedBy: "\r\n"), path = h[0].split(separator: " ")[1], login = h.first { $0.hasPrefix("Authorization") }
            log.add("server \(h[0]) \(login ?? "")"); seen += 1
            func say(_ s: String, _ more: String = "", _ body: String = "") { c.send(content: Data("HTTP/1.1 \(s)\r\n\(more)Content-Length: \(body.utf8.count)\r\nContent-Type: text/plain\r\n\r\n\(body)".utf8), completion: .contentProcessed { _ in }) }
            switch path {
            case "/to": say("302 Found", "Location: /end\r\n")
            case "/login": if login != nil { say("200 OK", "", "in") } else { say("401 No", "WWW-Authenticate: Basic realm=\"here\"\r\n", "who") }
            case "/never": break
            case "/drop": c.cancel(); return
            case "/404": say("404 No", "", "none")
            default: say("200 OK", "Cache-Control: max-age=60\r\n", "hello \(path)")
            }
            if h[0].hasPrefix("POST") { q.asyncAfter(deadline: .now() + 0.1) { [self] in c.receive(minimumIncompleteLength: 1, maximumLength: 1 << 16) { d, _, _, _ in self.head(c, Data()) } } } else { head(c, Data(had[r.upperBound...])) }
            return
        }
        c.receive(minimumIncompleteLength: 1, maximumLength: 1 << 16) { [self] d, _, end, e in if let d { head(c, had + d) } else if end || e != nil { c.cancel() } }
    }
    func stop() { q.sync { for c in all { c.cancel() }; l.cancel() } }
}
class Least: NSObject, NSURLConnectionDelegate, NSURLConnectionDataDelegate {
    let log: Log; init(_ l: Log) { log = l }
    var at: String { "\(Thread.isMainThread ? "main" : "other") \(OperationQueue.current?.name == "mine" ? "mine" : "")\(RunLoop.current.currentMode?.rawValue ?? "no mode")" }
    func connectionDidFinishLoading(_ c: NSURLConnection) { log.add("finished \(at)"); log.add("over") }
    func connection(_ c: NSURLConnection, didFailWithError e: any Error) { log.add("failed \(err(e)) \(at)"); log.add("over") }
}
final class Most: Least {
    var sends: (URLRequest, URLResponse?) -> URLRequest? = { r, _ in r }, answers: (URLAuthenticationChallenge) -> Void = { $0.sender!.use(URLCredential(user: "joe", password: "pw", persistence: .none), for: $0) }, heard: (NSURLConnection) -> Void = { _ in }
    func connection(_ c: NSURLConnection, willSend r: URLRequest, redirectResponse a: URLResponse?) -> URLRequest? { let n = sends(r, a); log.add("will send \(r.url!.path) after \((a as? HTTPURLResponse)?.statusCode ?? 0) now \(c.currentRequest.url?.path ?? "-") -> \(n?.url?.path ?? "nil") \(at)"); return n }
    func connection(_ c: NSURLConnection, didReceive r: URLResponse) { log.add("response \((r as? HTTPURLResponse)?.statusCode ?? 0) \(r.url!.path) now \(c.currentRequest.url!.path) first \(c.originalRequest.url!.path)"); heard(c) }
    func connection(_ c: NSURLConnection, didReceive d: Data) { log.add("data \(short(d))") }
    func connection(_ c: NSURLConnection, didSendBodyData n: Int, totalBytesWritten a: Int, totalBytesExpectedToWrite m: Int) { log.add("sent \(n) \(a) \(m)") }
    func connection(_ c: NSURLConnection, willCacheResponse r: CachedURLResponse) -> CachedURLResponse? { log.add("will cache \(r.data.count) \(r.storagePolicy.rawValue)"); return nil }
    func connection(_ c: NSURLConnection, willSendRequestFor h: URLAuthenticationChallenge) { log.add("asked \(h.protectionSpace.authenticationMethod) \(h.protectionSpace.realm ?? "-") \(h.previousFailureCount) \(h.sender != nil)"); answers(h) }
    func connectionShouldUseCredentialStorage(_ c: NSURLConnection) -> Bool { log.add("may use the storage"); return false }
}
final class Old: Least {
    func connection(_ c: NSURLConnection, canAuthenticateAgainstProtectionSpace p: URLProtectionSpace) -> Bool { log.add("can it \(p.authenticationMethod)"); return true }
    func connection(_ c: NSURLConnection, didReceive h: URLAuthenticationChallenge) { log.add("received \(h.protectionSpace.authenticationMethod)"); h.sender!.use(URLCredential(user: "ann", password: "pw", persistence: .none), for: h) }
    func connection(_ c: NSURLConnection, didReceive d: Data) { log.add("data \(short(d))") }
}
@MainActor func goes(_ what: String, _ path: String, _ kind: (Log) -> Least = { Most($0) }, _ change: (inout URLRequest) -> Void = { _ in }, _ then: (NSURLConnection) -> Void = { _ in }, begins: Bool = true, quiet: Bool = false) async throws {
    let log = Log(), s = try await Server(log); var r = URLRequest(url: URL(string: "http://127.0.0.1:\(s.port)\(path)")!, timeoutInterval: path == "/never" ? 0.5 : 60); change(&r)
    let c = NSURLConnection(request: r, delegate: kind(log), startImmediately: begins); if c == nil { log.add("nil") } else { then(c!) }
    for _ in 0..<(quiet ? 40 : 2000) where !log.has("over") { try await Task.sleep(for: .milliseconds(5)) }
    try await Task.sleep(for: .milliseconds(20)); s.stop(); print("== \(what)"); for l in log.l.withLock({ log.all }) { print("  " + l.replacingOccurrences(of: ":\(s.port)", with: ":port")) }; _ = c
}
@MainActor func asks() async {
    await part("delegate") {
        try await goes("plain", "/a"); try await goes("only the end", "/a", { Least($0) }); try await goes("sent elsewhere", "/to"); try await goes("404", "/404"); try await goes("dropped", "/drop"); try await goes("too slow", "/never")
        try await goes("turned down at once", "/a", { let m = Most($0); m.sends = { _, _ in nil }; return m }); try await goes("turned down elsewhere", "/to", { let m = Most($0); m.sends = { r, a in a == nil ? r : nil }; return m })
        try await goes("changed", "/to", { let m = Most($0); m.sends = { r, a in var r = r; if a != nil { r.url = URL(string: "other", relativeTo: r.url)!.absoluteURL }; return r }; return m })
        try await goes("with a body", "/p", { Most($0) }, { $0.httpMethod = "POST"; $0.httpBody = Data("body".utf8) })
        try await goes("no such scheme", "/a", { Most($0) }, { $0.url = URL(string: "nothing:a") })
    }
    await part("login") {
        try await goes("willSendRequestFor", "/login"); try await goes("the old two", "/login", { Old($0) }); try await goes("nobody answers", "/login", { Least($0) })
        for (n, f) in [("without", { $0.sender!.continueWithoutCredential(for: $0) }), ("cancels", { $0.sender!.cancel($0) }), ("as ever", { $0.sender!.performDefaultHandling?(for: $0) }), ("rejects", { $0.sender!.rejectProtectionSpaceAndContinue?(with: $0) })] as [(String, (URLAuthenticationChallenge) -> Void)] { try await goes(n, "/login", { let m = Most($0); m.answers = f; return m }) }
    }
    await part("when") {
        try await goes("not begun", "/a", begins: false, quiet: true); try await goes("begun later", "/a", { Most($0) }, { _ in }, { $0.start() }, begins: false); try await goes("begun twice", "/a", { Most($0) }, { _ in }, { $0.start(); $0.start() })
        try await goes("cancelled", "/a", { Most($0) }, { _ in }, { $0.cancel() }, quiet: true); try await goes("cancelled when heard", "/a", { let m = Most($0); m.heard = { $0.cancel() }; return m }, quiet: true); try await goes("cancelled, then begun", "/a", { Most($0) }, { _ in }, { $0.cancel(); $0.start() }, begins: false, quiet: true)
        let q = OperationQueue(); q.name = "mine"; try await goes("on a queue", "/a", { Most($0) }, { _ in }, { $0.setDelegateQueue(q); $0.start() }, begins: false)
        try await goes("in another mode", "/a", { Most($0) }, { _ in }, { c in c.schedule(in: .main, forMode: RunLoop.Mode("own")); c.start(); for _ in 0..<20 { RunLoop.main.run(mode: RunLoop.Mode("own"), before: Date(timeIntervalSinceNow: 0.02)) } }, begins: false)
        try await goes("in none", "/a", { Most($0) }, { _ in }, { c in c.schedule(in: .main, forMode: .default); c.unschedule(from: .main, forMode: .default); c.start() }, begins: false)
    }
    await part("class") {
        for u in ["http://a", "https://a", "ftp://a", "file:///a", "data:,a", "about:blank", "nothing:a", "a"] { print(u, NSURLConnection.canHandle(URLRequest(url: URL(string: u)!))) }
        let log = Log(), s = try await Server(log), base = "http://127.0.0.1:\(s.port)"
        func sync(_ p: String) async { await withCheckedContinuation { k in Thread.detachNewThread { var a: URLResponse?; do { let d = try NSURLConnection.sendSynchronousRequest(URLRequest(url: URL(string: p.hasPrefix("/") ? base + p : p)!, timeoutInterval: p == "/never" ? 0.5 : 60), returning: &a); print("sync", p, short(d), (a as? HTTPURLResponse)?.statusCode ?? 0) } catch { print("sync", p, "threw", err(error), (a as? HTTPURLResponse)?.statusCode ?? 0) }; k.resume() } } }
        for p in ["/a", "/to", "/404", "/login", "/drop", "/never", "nothing:a", "data:text/plain,abc"] { await sync(p) }
        let q = OperationQueue(); q.name = "mine"
        for p in ["/a", "/404", "/drop"] { await withCheckedContinuation { k in NSURLConnection.sendAsynchronousRequest(URLRequest(url: URL(string: base + p)!), queue: q) { r, d, e in print("async", p, (r as? HTTPURLResponse)?.statusCode ?? 0, short(d), err(e), OperationQueue.current === q); k.resume() } } }
        s.stop()
    }
}
await asks()
