// Settings of requests, sessions and tasks that few hear: what makes requests equal, what is said of them, progress and pieces of data. As Apple's.
import Foundation
import Network
nonisolated(unsafe) var only = ""
let lock = NSRecursiveLock()
@Sendable func tell(_ s: String) { lock.withLock { Swift.print(s) } }
func part(_ n: String, _ body: () async throws -> Void) async { if ["equal", "words", "expects", "incremental", "handler", "copies", "later"].contains(n) { do { try await body() } catch { tell("thrown \(error)") } } }
/// Answers by the path: `/<pieces>/<bytes of each>/<milliseconds between>`, with a length unless `?chunked`
final class Server: @unchecked Sendable {
    let q = DispatchQueue(label: "server"), l: NWListener; var all: [NWConnection] = []
    init() async throws {
        let p = NWParameters.tcp; p.requiredLocalEndpoint = .hostPort(host: "127.0.0.1", port: .any)
        l = try NWListener(using: p)
        l.newConnectionHandler = { [self] c in all.append(c); c.start(queue: q); head(c, Data()) }
        await withCheckedContinuation { k in l.stateUpdateHandler = { if $0 == .ready { k.resume() } }; l.start(queue: q) }
    }
    var port: Int { Int(l.port!.rawValue) }
    func head(_ c: NWConnection, _ had: Data) {
        if let r = had.range(of: Data("\r\n\r\n".utf8)) {
            let h = String(decoding: had[..<r.lowerBound], as: UTF8.self), what = h.split(separator: " ")[1], parts = what.split(separator: "?")[0].split(separator: "/").compactMap { Int($0) }, chunked = what.hasSuffix("?chunked")
            let size = h.components(separatedBy: "\r\n").first { $0.lowercased().hasPrefix("content-length:") }.flatMap { Int($0.dropFirst(15).trimmingCharacters(in: .whitespaces)) } ?? 0
            let body = had[r.upperBound...]; func rest(_ n: Int) { if n <= 0 { return answer() }; c.receive(minimumIncompleteLength: 1, maximumLength: 1 << 16) { d, _, _, e in if let d { rest(n - d.count) } else { c.cancel() } } }
            func send(_ s: String) { c.send(content: Data(s.utf8), completion: .contentProcessed { _ in }) }
            func answer() {
                send("HTTP/1.1 200 OK\r\nContent-Type: application/octet-stream\r\n" + (chunked ? "Transfer-Encoding: chunked" : "Content-Length: \(parts[0] * parts[1])") + "\r\n\r\n")
                func piece(_ i: Int) {
                    if i == parts[0] { if chunked { send("0\r\n\r\n") }; return head(c, Data()) }
                    let s = String(repeating: "\(i % 10)", count: parts[1]); send(chunked ? String(parts[1], radix: 16) + "\r\n" + s + "\r\n" : s)
                    q.asyncAfter(deadline: .now() + .milliseconds(parts[2])) { piece(i + 1) }
                }
                piece(0)
            }
            return rest(size - body.count)
        }
        c.receive(minimumIncompleteLength: 1, maximumLength: 1 << 16) { [self] d, _, end, e in if let d { head(c, had + d) } else if end || e != nil { c.cancel() } }
    }
    func stop() { l.cancel(); q.sync { for c in all { c.cancel() } } }
}
final class Ears: NSObject, URLSessionDataDelegate, @unchecked Sendable {
    var done: CheckedContinuation<Void, Never>?, all: [String] = [], shows = true
    func urlSession(_ s: URLSession, dataTask t: URLSessionDataTask, didReceive r: URLResponse, completionHandler h: @escaping (URLSession.ResponseDisposition) -> Void) { all.append("response"); h(.allow) }
    func urlSession(_ s: URLSession, dataTask t: URLSessionDataTask, didReceive d: Data) { all.append("data \(d.count)") }
    func urlSession(_ s: URLSession, task t: URLSessionTask, didSendBodyData n: Int64, totalBytesSent a: Int64, totalBytesExpectedToSend b: Int64) { all.append("sent \(a) of \(b)") }
    func urlSession(_ s: URLSession, task t: URLSessionTask, didCompleteWithError e: (any Error)?) { all.append("completed \(e.map { "\(($0 as NSError).code)" } ?? "nil")"); done?.resume(); done = nil }
}
func asks() async throws {
    await part("equal") {
        let u = URL(string: "http://a.test/b")!, a = URLRequest(url: u)
        func one(_ n: String, _ f: (inout URLRequest) -> Void) { var b = URLRequest(url: u); f(&b); tell("\(n): \(a == b) hash \(a.hashValue == b.hashValue) ns \((a as NSURLRequest).isEqual(b as NSURLRequest)) ns hash \((a as NSURLRequest).hash == (b as NSURLRequest).hash) description \(b.description) debug \(b.debugDescription)") }
        one("same") { _ in }; one("http3") { $0.assumesHTTP3Capable = true }; one("dns") { $0.allowsPersistentDNS = true }; one("partition") { $0.cookiePartitionIdentifier = "p" }; one("dnssec") { $0.requiresDNSSECValidation = true }
        one("timeout") { $0.timeoutInterval = 5 }; one("policy") { $0.cachePolicy = .reloadIgnoringCacheData }; one("main") { $0.mainDocumentURL = u }; one("service") { $0.networkServiceType = .video }; one("cellular") { $0.allowsCellularAccess = false }; one("expensive") { $0.allowsExpensiveNetworkAccess = false }; one("constrained") { $0.allowsConstrainedNetworkAccess = false }
        one("cookies") { $0.httpShouldHandleCookies = false }; one("pipelining") { $0.httpShouldUsePipelining = true }; one("attribution") { $0.attribution = .user }; one("method") { $0.httpMethod = "POST" }; one("method in small letters") { $0.httpMethod = "get" }; one("field") { $0.setValue("1", forHTTPHeaderField: "A") }; one("body") { $0.httpBody = Data("x".utf8) }; one("stream") { $0.httpBodyStream = InputStream(data: Data()) }
        let d = URLRequest(url: u); tell("first values \(d.assumesHTTP3Capable) \(d.allowsPersistentDNS) \(String(describing: d.cookiePartitionIdentifier)) \(d.requiresDNSSECValidation) \(d.httpShouldUsePipelining) \(d.attribution.rawValue) \(d.networkServiceType.rawValue)")
    }
    await part("words") {
        let s = URLSession(configuration: .ephemeral), u = URL(string: "http://127.0.0.1:9/")!; s.sessionDescription = "my session"; let t = s.dataTask(with: u); tell("first \(String(describing: t.taskDescription)) \(t.countOfBytesClientExpectsToSend) \(t.countOfBytesClientExpectsToReceive) \(t.prefersIncrementalDelivery)"); t.taskDescription = "my task"
        func bare(_ s: String) -> String { s.replacingOccurrences(of: "0x[0-9a-f]+", with: "0x", options: .regularExpression).replacingOccurrences(of: "[0-9A-F]{8}-[0-9A-F-]+", with: "ID", options: .regularExpression) }
        tell("session \(bare(s.description)) debug \(bare(s.debugDescription)) says \(String(describing: s.sessionDescription))"); tell("task \(bare(t.description)) debug \(bare(t.debugDescription)) says \(String(describing: t.taskDescription))")
        let e = await withCheckedContinuation { (k: CheckedContinuation<NSError, Never>) in let t = s.dataTask(with: u) { _, _, e in k.resume(returning: e! as NSError) }; t.taskDescription = "another"; t.resume() }; tell("error \(e.userInfo["_NSURLErrorFailingURLSessionTaskErrorKey"].map { bare("\($0)") } ?? "nil")")
        t.countOfBytesClientExpectsToSend = -5; t.countOfBytesClientExpectsToReceive = -7; tell("below zero \(t.countOfBytesClientExpectsToSend) \(t.countOfBytesClientExpectsToReceive)")
    }
    await part("expects") {
        let s = try await Server(), c = URLSession(configuration: .ephemeral)
        for (n, chunked, get) in [("with a length", "", 1000), ("without one", "?chunked", 1000), ("without one or a guess", "?chunked", 0)] {
            let t: URLSessionDataTask = await withCheckedContinuation { k in nonisolated(unsafe) var t: URLSessionDataTask!; t = c.dataTask(with: URL(string: "http://127.0.0.1:\(s.port)/2/50/5\(chunked)")!) { _, _, _ in k.resume(returning: t) }; if get > 0 { t.countOfBytesClientExpectsToReceive = 1000; t.countOfBytesClientExpectsToSend = 200 }; tell("\(n): before \(t.progress.totalUnitCount) \(t.progress.completedUnitCount) \(t.progress.fractionCompleted) \(t.countOfBytesExpectedToReceive) \(t.countOfBytesExpectedToSend)"); t.resume() }
            tell("  after \(t.progress.totalUnitCount) \(t.progress.completedUnitCount) \(t.progress.fractionCompleted) \(t.countOfBytesExpectedToReceive) \(t.countOfBytesReceived) \(t.countOfBytesExpectedToSend) \(t.countOfBytesClientExpectsToReceive) \(t.countOfBytesClientExpectsToSend)")
        }
        let u: URLSessionUploadTask = await withCheckedContinuation { k in nonisolated(unsafe) var t: URLSessionUploadTask!; var r = URLRequest(url: URL(string: "http://127.0.0.1:\(s.port)/1/50/5")!); r.httpMethod = "POST"; t = c.uploadTask(with: r, from: Data(count: 300)) { _, _, _ in k.resume(returning: t) }; t.countOfBytesClientExpectsToSend = 900; tell("upload: before \(t.progress.totalUnitCount) \(t.countOfBytesExpectedToSend)"); t.resume() }; tell("  after \(u.progress.totalUnitCount) \(u.progress.completedUnitCount) \(u.countOfBytesExpectedToSend) \(u.countOfBytesSent)"); s.stop()
    }
    func goes(_ s: Server, _ path: String, _ n: String, _ whole: Bool, _ classic: Bool = true) async {
        let e = Ears(), f = URLSessionConfiguration.ephemeral; f.usesClassicLoadingMode = classic; let c = URLSession(configuration: f, delegate: e, delegateQueue: nil)
        await withCheckedContinuation { k in e.done = k; let t = c.dataTask(with: URL(string: "http://127.0.0.1:\(s.port)\(path)")!); t.prefersIncrementalDelivery = !whole; t.resume() }
        tell("\(n): \(e.all.joined(separator: ", "))"); c.invalidateAndCancel()
    }
    await part("incremental") {
        let s = try await Server()
        for classic in [true, false] { for whole in [false, true] { let n = "\(classic ? "classic" : "new") \(whole ? "whole" : "in parts")"
            await goes(s, "/4/10/40", n + ", small", whole, classic); await goes(s, "/4/10000/40", n + ", middling", whole, classic) } }
        s.stop()
    }
    await part("chunks") { let s = try await Server(); await goes(s, "/4/10/40?chunked", "in parts", false); await goes(s, "/4/10/40?chunked", "whole", true); await goes(s, "/0/0/1", "empty, whole", true); await goes(s, "/8/300000/20", "large, whole", true); s.stop() }
    await part("handler") {
        let s = try await Server(), c = URLSession(configuration: .ephemeral)
        let n: Int = await withCheckedContinuation { k in let t = c.dataTask(with: URL(string: "http://127.0.0.1:\(s.port)/4/10/40")!) { d, _, _ in k.resume(returning: d?.count ?? -1) }; t.prefersIncrementalDelivery = false; t.resume() }; tell("\(n)"); s.stop()
    }
    await part("copies") {
        let u = URL(string: "http://a.test/b")!; var r = URLRequest(url: u); r.assumesHTTP3Capable = true; r.allowsPersistentDNS = true; r.cookiePartitionIdentifier = "p"
        let m = (r as NSURLRequest).mutableCopy() as! NSMutableURLRequest, b = m as URLRequest, c = try NSKeyedUnarchiver.unarchivedObject(ofClass: NSURLRequest.self, from: NSKeyedArchiver.archivedData(withRootObject: r as NSURLRequest, requiringSecureCoding: true))! as URLRequest
        for (n, x) in [("copied", b), ("archived", c)] { tell("\(n) \(x.assumesHTTP3Capable) \(x.allowsPersistentDNS) \(String(describing: x.cookiePartitionIdentifier))") }
    }
    await part("later") {
        let s = try await Server(), e = Ears(), c = URLSession(configuration: .ephemeral, delegate: e, delegateQueue: nil)
        await withCheckedContinuation { k in e.done = k; let t = c.dataTask(with: URL(string: "http://127.0.0.1:\(s.port)/6/10/40")!); t.resume(); DispatchQueue.global().asyncAfter(deadline: .now() + .milliseconds(100)) { t.prefersIncrementalDelivery = false } }
        tell("\(e.all.joined(separator: ", "))"); s.stop()
    }
}
func question() async throws { try await asks() }
try await question()
