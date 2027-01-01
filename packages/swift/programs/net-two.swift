// with Server Secure Two
// HTTP/2: what is asked and answered, how each way to go wrong is told, and that one connection serves all.
final class D: NSObject, URLSessionDataDelegate, @unchecked Sendable {
    var m: [URLSessionTaskMetrics] = []
    func urlSession(_ s: URLSession, didReceive c: URLAuthenticationChallenge, completionHandler: @escaping (URLSession.AuthChallengeDisposition, URLCredential?) -> Void) { completionHandler(.useCredential, URLCredential(trust: c.protectionSpace.serverTrust!)) }
    func urlSession(_ s: URLSession, task: URLSessionTask, didReceiveInformationalResponse r: HTTPURLResponse) { print("   informed", r.statusCode, r.allHeaderFields) }
    func urlSession(_ s: URLSession, task: URLSessionTask, didFinishCollecting x: URLSessionTaskMetrics) { m.append(x) }
}
extension D { func urlSession(_ s: URLSession, task: URLSessionTask, didSendBodyData n: Int64, totalBytesSent t: Int64, totalBytesExpectedToSend e: Int64) { if t == e { print("   sent", t) } } }
func nap(_ t: Double) { Thread.sleep(forTimeInterval: t) }
nonisolated(unsafe) var tries = 0
let two: Two = Two { a in
    switch a.path {
    case "/ok": a.answer(200, [], "ok \(a["x-n"] ?? "")")
    case "/slow": nap(0.15); a.answer(200, [], "slow \(a.k)")
    case "/big": a.start(200); a.send([UInt8](repeating: 65, count: 3_000_000), end: true)
    case "/long": a.start(200, [("content-length", "3000000")]); a.send([UInt8](repeating: 65, count: 3_000_000), end: true)
        case "/reset7": tries += 1; if tries % 2 == 1 { a.reset(7) } else { a.answer(200, [], "second try") }
    case let p where p.hasPrefix("/reset"): a.reset(Int(a.path.dropFirst(6))!)
    case "/half0", "/half1", "/half5", "/half7", "/half8", "/half11": a.start(200, [("content-type", "text/plain; charset=utf-8")]); a.send([UInt8](repeating: 65, count: 600)); nap(0.05); a.reset(Int(a.path.dropFirst(5))!)
    case "/halfclose": a.start(200); a.send([UInt8](repeating: 65, count: 600)); nap(0.05); a.line.peer.end()
    case "/close": a.line.peer.end()
    case "/away": a.line.away(a.id, 0); nap(0.05); a.answer(200, [], "after away \(a.k)")
    case "/away0": tries += 1; if tries % 2 == 1 { a.line.away(a.id - 2, 0); nap(0.05); a.line.peer.end() } else { a.answer(200, [], "again") }
    case "/away11": a.line.away(a.id, 11, "calm"); nap(0.05); a.line.peer.end()
    case "/short": a.start(200, [("content-length", "10")]); a.send(Array("short".utf8), end: true)
    case "/over": a.start(200, [("content-length", "3")]); a.send(Array("longer".utf8), end: true)
    case "/headbody": a.start(200); a.send([65], end: true)
    case "/none": a.start(204, [], end: true)
    case "/empty": a.start(200, [], end: true)
    case "/hints": a.start(103, [("link", "</a>")]); a.start(200); a.send(Array("with hints".utf8), end: true)
    case "/trailers": a.start(200, [("trailer", "x-t")]); a.send(Array("body".utf8)); a.line.frame(1, 5, a.id, Two.pack([("x-t", "1")]))
    case "/upper": a.start(200, [("X-Upper", "1")]); a.send(Array("upper".utf8), end: true)
    case "/nostatus": a.line.frame(1, 5, a.id, Two.pack([("x-a", "1")]))
    case "/connection": a.start(200, [("connection", "close"), ("keep-alive", "x"), ("transfer-encoding", "chunked")]); a.send(Array("c".utf8), end: true)
    case "/badpack": a.line.frame(1, 5, a.id, [255, 255, 255, 255, 255, 255, 255, 255])
    case "/unknown": a.line.frame(99, 0, a.id, [1, 2, 3]); a.answer(200, [], "unknown frame")
    case "/push": a.line.frame(5, 4, a.id, Two.four(2) + Two.pack([(":method", "GET"), (":path", "/")])); a.answer(200, [], "pushed")
    case "/padded": a.line.frame(1, 4 | 8 | 32, a.id, [3] + Two.four(0) + [7] + Two.pack([(":status", "200")]) + [0, 0, 0]); a.line.frame(0, 8 | 1, a.id, [2] + Array("padded".utf8) + [0, 0])
    case "/parts": let b = Two.pack([(":status", "200"), ("x-long", String(repeating: "y", count: 500))]); a.line.frame(1, 0, a.id, Array(b[..<100])); a.line.frame(9, 0, a.id, Array(b[100..<300])); a.line.frame(9, 4, a.id, Array(b[300...])); a.send(Array("in parts".utf8), end: true)
    case "/known": a.line.frame(1, 4, a.id, [0x88, 0x5C, 2, 0x31, 0x32] + [0x40, 3, 0x78, 0x2D, 0x6B, 0x81, 0x1F]); a.send(Array("with a table".utf8), end: true)
    case "/known2": a.line.frame(1, 4, a.id, [0x88, 0xBE]); a.send(Array("from the table".utf8), end: true)
    case "/many": a.start(200, [("set-cookie", "a=1"), ("set-cookie", "b=2"), ("x-two", "1"), ("x-two", "2")]); a.send(Array("m".utf8), end: true)
    case "/to": a.start(302, [("location", "/ok")], end: true)
    case "/post": a.answer(200, [], "\(a.body.count) \(a.body.reduce(0) { ($0 &* 31) &+ Int($1) })")
    case "/ping": a.line.frame(6, 0, 0, [1, 2, 3, 4, 5, 6, 7, 8]); nap(0.05); a.answer(200, [], "pinged \(two.notes.contains("pong"))")
    case "/head": a.answer(200, [], a.head.prefix(3).map(\.0).joined(separator: " ") + "\n" + a.head.filter { ![":authority", "user-agent", "accept-language"].contains($0.0) }.map { "\($0.0): \($0.1)" }.sorted().joined(separator: "\n"))
    case "/401": if a["authorization"] != nil { a.answer(200, [], a["authorization"]!) } else { a.answer(401, [("www-authenticate", "Basic realm=\"r\"")], "no") }
    default: a.answer(404)
    }
}
let s = Secured(two.server.port)
s.protocols = ["h2", "http/1.1"]
let d = D(), conf = URLSessionConfiguration.ephemeral
let session = URLSession(configuration: conf, delegate: d, delegateQueue: nil)
func show(_ e: any Error) { let n = e as NSError; print("  ", n.domain, n.code, n.localizedDescription, "|", n.userInfo.filter { $0.key.hasPrefix("_k") }.map { "\($0.key)=\($0.value)" }.sorted().joined(separator: " ")); if let u = n.userInfo[NSUnderlyingErrorKey] as? NSError { print("     under:", u.domain, u.code, u.userInfo.filter { $0.key.hasPrefix("_k") }.map { "\($0.key)=\($0.value)" }.sorted().joined(separator: " ")) } }
func go(_ path: String, _ priority: Float = 0.5, _ change: (inout URLRequest) -> Void = { _ in }) {
    print(path)
    var r = URLRequest(url: s.url(path)); r.timeoutInterval = 5; change(&r)
    let before = two.server.connections
    wait { done in let t = session.dataTask(with: r) { data, r, e in
        if let r = r as? HTTPURLResponse { print("  ", r.statusCode, r.expectedContentLength, r.allHeaderFields.map { "\($0.key): \($0.value)" }.sorted().joined(separator: ", ").prefix(200)) }
        if let data { print("  ", data.count, data.count < 200 ? String(decoding: data, as: UTF8.self) : "") }
        if let e { show(e) }
        done() }; t.priority = priority; t.resume() }
    nap(0.02)
    var news: [String] = []; for n in two.notes where !n.hasPrefix("settings") && !n.hasPrefix("window") && !news.contains(n) { news.append(n) }; two.forget()
    if !news.isEmpty, path != "/reset13" { print("  ", news) }
    if two.server.connections != before, !["/away0", "/away11", "/badpack", "/short", "/reset13"].contains(path) { print("   new connections:", two.server.connections - before) }
}
go("/head"); print(two.notes)
for p in [0, 0.1, 0.25, 0.4, 0.6, 0.75, 0.9, 1] as [Float] { go("/head", p) }
go("/head") { $0.setValue("u=1", forHTTPHeaderField: "Priority"); $0.setValue("V", forHTTPHeaderField: "X-Own"); $0.setValue("a=b; c=d", forHTTPHeaderField: "Cookie"); $0.setValue("close", forHTTPHeaderField: "Connection"); $0.setValue("trailers", forHTTPHeaderField: "TE") }
go("/head") { $0.cachePolicy = .reloadIgnoringLocalAndRemoteCacheData; $0.setValue("bytes=0-1", forHTTPHeaderField: "Range"); $0.setValue("Basic x", forHTTPHeaderField: "Authorization"); $0.httpMethod = "PUT"; $0.httpBody = Data("abc".utf8) }
go("/ok"); go("/big"); go("/long"); go("/none"); go("/empty"); go("/hints"); go("/trailers"); go("/upper"); go("/connection"); go("/unknown"); go("/padded"); go("/parts"); go("/known"); go("/known2"); go("/many"); go("/to"); go("/ping")
go("/ok") { $0.httpMethod = "HEAD" }
go("/post") { $0.httpMethod = "POST"; $0.httpBody = Data((0..<3_000_000).map { UInt8(truncatingIfNeeded: $0) }) }
go("/post") { $0.httpMethod = "POST"; $0.httpBodyStream = InputStream(data: Data((0..<100_000).map { UInt8(truncatingIfNeeded: $0) })) }
go("/post") { $0.httpMethod = "POST"; $0.httpBody = Data("x".utf8); $0.setValue("100-continue", forHTTPHeaderField: "Expect") }
for n in [0, 1, 2, 3, 4, 5, 6, 8, 9, 10, 11, 12, 14, 99, 7] { go("/reset\(n)") }
go("/half0"); go("/half1"); go("/half5"); go("/half7"); go("/half8"); go("/half11"); go("/halfclose"); go("/ok"); go("/close"); go("/ok"); go("/away"); go("/ok"); go("/away0"); go("/ok"); go("/away11"); go("/ok"); go("/short"); go("/over"); go("/ok"); go("/nostatus"); go("/ok"); go("/badpack"); go("/ok"); go("/push"); go("/ok")
go("/headbody") { $0.httpMethod = "HEAD" }; go("/401")
print("cancel")
let c = session.dataTask(with: s.url("/slow")) { _, _, e in print("  ", (e! as NSError).code) }; c.resume(); nap(0.05); c.cancel(); nap(0.05); print("  ", two.notes.filter { !$0.hasPrefix("settings") && !$0.hasPrefix("window") }); two.forget()
func all(_ n: URLSession, _ k: Int, _ path: String = "/slow") { let g = DispatchGroup(), before = two.server.connections, t = Date(); for _ in 0..<k { g.enter(); n.dataTask(with: s.url(path)) { b, _, e in if let e { show(e) }; g.leave() }.resume() }; g.wait(); print("   \(two.server.connections - before)" + (path == "/slow" ? " \(Int(Date().timeIntervalSince(t) / 0.15))" : "")) }
print("one at a time")
two.settings = [(3, 1)]
let n = URLSession(configuration: .ephemeral, delegate: d, delegateQueue: nil); all(n, 1); all(n, 4)
two.settings = [(3, 0)]
let z = URLSession(configuration: .ephemeral, delegate: d, delegateQueue: nil); all(z, 1)
two.settings = [(4, 100), (1, 0)]
let small = URLSession(configuration: .ephemeral, delegate: d, delegateQueue: nil); all(small, 1, "/big"); all(small, 4, "/big")
wait { done in var r = URLRequest(url: s.url("/post")); r.httpMethod = "POST"; r.httpBody = Data(count: 5000); small.dataTask(with: r) { b, _, e in print("  ", b.map { String(decoding: $0, as: UTF8.self) } ?? "\(e!)"); done() }.resume() }
two.settings = []
print("many"); all(small, 200, "/ok"); all(small, 8, "/big")
print("the old way"); go("/reset13"); go("/ok")
let t = d.m[0].transactionMetrics[0]
print(t.networkProtocolName!, t.isReusedConnection, t.negotiatedTLSProtocolVersion == .TLSv13, t.countOfResponseHeaderBytesReceived > 9, t.countOfResponseBodyBytesReceived - t.countOfResponseBodyBytesAfterDecoding)
print(Set(s.seen).sorted())
