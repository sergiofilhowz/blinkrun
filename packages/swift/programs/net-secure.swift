// with Server Secure
let plain = Server { peer, k in
    while let r = peer.request() {
        let path = r.head.split(separator: " ")[1], low = r.head.lowercased()
        switch path {
        case "/head": peer.answer("200 OK", "", r.head.split(separator: "\r\n").filter { !$0.hasPrefix("User-Agent") && !$0.hasPrefix("Host") && !$0.hasPrefix("Accept-Language") }.joined(separator: "|"))
        case "/big": peer.send("HTTP/1.1 200 OK\r\nContent-Length: 3000000\r\n\r\n"); peer.send([UInt8](repeating: 65, count: 3_000_000))
        case "/chunks": peer.send("HTTP/1.1 200 OK\r\nTransfer-Encoding: chunked\r\n\r\n"); for i in 0..<5 { peer.send("5\r\npart\(i)\r\n"); Thread.sleep(forTimeInterval: 0.01) }; peer.send("0\r\n\r\n")
        case "/end": peer.send("HTTP/1.1 200 OK\r\n\r\nuntil the end"); return
        case "/half": peer.send("HTTP/1.1 200 OK\r\nContent-Length: 100\r\n\r\nabc"); Thread.sleep(forTimeInterval: 0.05); return
        case "/to": peer.answer("302 Found", "Location: /x\r\n")
        case "/slow": Thread.sleep(forTimeInterval: 0.2); peer.answer("200 OK", "", "slow")
        case "/post": peer.answer("200 OK", "", "\(r.body.count) \(r.body.reduce(0) { ($0 &* 31) &+ Int($1) })")
        default: peer.answer("200 OK", low.contains("connection: close") ? "Connection: close\r\n" : "", "x\(k)")
        }
    }
}
let new = Secured(plain.port), old = Secured(plain.port, .old), refuses = Secured(plain.port, .refuses), closes = Secured(plain.port, .closes), garbage = Secured(plain.port, .garbage), older = Secured(plain.port, .older), mute = Secured(plain.port, .new, says: false)
func show(_ e: (any Error)?) {
    guard let n = e as NSError? else { return }
    print("  ", n.domain, n.code, n.localizedDescription, "|", n.userInfo.keys.sorted().joined(separator: " "))
    for k in n.userInfo.keys.sorted() where k.hasPrefix("_k") || k == NSLocalizedRecoverySuggestionErrorKey || k.hasPrefix("NSErrorC") { print("    ", k, n.userInfo[k]!) }
    if let c = n.userInfo["NSErrorPeerCertificateChainKey"] as? [SecCertificate] { print("     chain", c.map { SecCertificateCopySubjectSummary($0)! }) }
    if let u = n.userInfo[NSUnderlyingErrorKey] as? NSError { print("     under:", u.domain, u.code); for k in u.userInfo.keys.sorted() where !k.contains("NWPath") && !k.contains("kCFStreamProp") { print("       ", k, u.userInfo[k] is Data ? "data" : "\(u.userInfo[k]!)") }; print("       ", u.userInfo.keys.filter { $0.contains("kCFStreamProp") }.sorted()) }
}
func tell(_ r: URLResponse?, _ d: Data?, _ e: (any Error)?) {
    if let r = r as? HTTPURLResponse { print("  ", r.statusCode, d!.count, d!.count < 400 ? String(decoding: d!, as: UTF8.self) : "") }
    show(e)
}
nonisolated(unsafe) let lock = NSLock()
nonisolated(unsafe) var notes: [String] = []
func note(_ s: String) { lock.withLock { notes.append(s) } }
func flushNotes() { lock.withLock { for n in notes { print("  ", n) }; notes = [] } }
typealias Answer = (URLSession.AuthChallengeDisposition, URLCredential?)
func judged(_ c: URLAuthenticationChallenge, _ who: String, _ how: String) -> Answer {
    let s = c.protectionSpace
    note("\(who) asked: \(s.authenticationMethod) \(s.host) \(s.protocol ?? "nil") \(s.realm ?? "nil") secure \(s.receivesCredentialSecurely) proxy \(s.isProxy()) fails \(c.previousFailureCount) nothing \(c.proposedCredential == nil && c.failureResponse == nil && c.error == nil) sender \(c.sender != nil) trust \(s.serverTrust.map { "\(SecTrustGetCertificateCount($0))" } ?? "nil")")
    switch how {
    case "use": return (.useCredential, URLCredential(trust: s.serverTrust!))
    case "anchors":
        let t = s.serverTrust!
        SecTrustSetAnchorCertificates(t, [SecCertificateCreateWithData(nil, rootDER as CFData)!] as CFArray)
        SecTrustSetVerifyDate(t, Date(timeIntervalSinceReferenceDate: 821_664_000) as CFDate)
        let good = SecTrustEvaluateWithError(t, nil)
        note("evaluated \(good)")
        return good ? (.useCredential, URLCredential(trust: t)) : (.cancelAuthenticationChallenge, nil)
    case "nil": return (.useCredential, nil)
    case "other": return (.useCredential, URLCredential(user: "a", password: "b", persistence: .none))
    case "cancel": return (.cancelAuthenticationChallenge, nil)
    case "reject": return (.rejectProtectionSpace, nil)
    default: return (.performDefaultHandling, nil)
    }
}
class Base: NSObject, URLSessionDataDelegate, @unchecked Sendable {
    let how: String, name: String
    init(_ h: String, _ n: String = "session") { (how, name) = (h, n) }
    func urlSession(_ session: URLSession, task: URLSessionTask, didFinishCollecting m: URLSessionTaskMetrics) {
        for t in m.transactionMetrics { note("\(name) metrics \(t.networkProtocolName ?? "nil") tls \(t.negotiatedTLSProtocolVersion.map { "\($0.rawValue)" } ?? "nil") suite \(t.negotiatedTLSCipherSuite.map { "\($0.rawValue)" } ?? "nil") dates \(t.secureConnectionStartDate != nil) \(t.secureConnectionEndDate != nil) reused \(t.isReusedConnection) order \(t.secureConnectionStartDate.map { $0 >= t.connectStartDate! && t.secureConnectionEndDate! <= t.connectEndDate! } ?? false) connect \(t.connectEndDate != nil)") }
    }
}
final class Whole: Base, @unchecked Sendable { func urlSession(_ session: URLSession, didReceive c: URLAuthenticationChallenge, completionHandler h: @escaping @Sendable (URLSession.AuthChallengeDisposition, URLCredential?) -> Void) { let a = judged(c, name, how); h(a.0, a.1) } }
final class Single: Base, @unchecked Sendable { func urlSession(_ session: URLSession, task: URLSessionTask, didReceive c: URLAuthenticationChallenge, completionHandler h: @escaping @Sendable (URLSession.AuthChallengeDisposition, URLCredential?) -> Void) { let a = judged(c, name + " task", how); h(a.0, a.1) } }
final class Both: Base, @unchecked Sendable {
    func urlSession(_ session: URLSession, didReceive c: URLAuthenticationChallenge, completionHandler h: @escaping @Sendable (URLSession.AuthChallengeDisposition, URLCredential?) -> Void) { let a = judged(c, name, how); h(a.0, a.1) }
    func urlSession(_ session: URLSession, task: URLSessionTask, didReceive c: URLAuthenticationChallenge, completionHandler h: @escaping @Sendable (URLSession.AuthChallengeDisposition, URLCredential?) -> Void) { let a = judged(c, name + " task", how); h(a.0, a.1) }
}
final class Later: Base, @unchecked Sendable { func urlSession(_ session: URLSession, didReceive c: URLAuthenticationChallenge) async -> Answer { judged(c, name + " async", how) } }
func get(_ s: URLSession, _ u: URL, _ own: (any URLSessionTaskDelegate)? = nil, _ change: (inout URLRequest) -> Void = { _ in }) {
    print("GET", u.scheme!, u.host()!, u.path)
    var r = URLRequest(url: u); change(&r)
    let q = r
    wait { done in let t = s.dataTask(with: q) { d, r, e in tell(r, d, e); done() }; t.delegate = own; t.resume() }
    Thread.sleep(forTimeInterval: 0.02)
    flushNotes()
}
func session(_ d: (any URLSessionDelegate)?, _ c: (URLSessionConfiguration) -> Void = { _ in }) -> URLSession { let k = URLSessionConfiguration.ephemeral; k.timeoutIntervalForRequest = 3; c(k); return URLSession(configuration: k, delegate: d, delegateQueue: nil) }
print("-- who is asked")
for (n, d) in [("whole", Whole("use")), ("single", Single("use")), ("both", Both("use")), ("later", Later("use")), ("anchors", Whole("anchors"))] as [(String, Base)] { print(n); let s = session(d); get(s, new.url("/")); get(s, new.url("/two")); get(s, old.url("/")) }
print("own"); get(session(nil), new.url("/"), Whole("use", "own")); get(session(nil), new.url("/"), Single("use", "own")); get(session(Whole("use")), new.url("/"), Whole("use", "own")); get(session(Single("use")), new.url("/"), Single("use", "own")); get(session(Whole("use")), new.url("/"), Single("use", "own"))
print("-- what is said")
for h in ["default", "nil", "other", "cancel", "reject"] { print(h); get(session(Whole(h)), new.url("/")); get(session(Both(h)), new.url("/")) }
get(session(nil), new.url("/")); get(session(nil), old.url("/"))
print("-- what goes wrong")
for (n, w) in [("refuses", refuses), ("closes", closes), ("garbage", garbage), ("older", older)] { print(n); get(session(Whole("use")), w.url("/")) }
get(session(Whole("use")), plain.url("/"), nil) { $0.url = URL(string: $0.url!.absoluteString.replacingOccurrences(of: "http:", with: "https:")) }
print("-- what is offered")
get(session(Whole("use")) { $0.tlsMaximumSupportedProtocolVersion = .TLSv12 }, new.url("/")); get(session(Whole("use")) { $0.tlsMinimumSupportedProtocolVersion = .TLSv13 }, new.url("/")); get(session(Whole("use")) { $0.tlsMinimumSupportedProtocolVersion = .TLSv13 }, old.url("/"))
get(session(Whole("use")), new.url("/", host: "127.0.0.1")); get(session(Whole("use")), new.url("/", host: "LOCALHOST"))
for s in [new, old] { print(Array(Set(s.seen)).sorted().filter { !$0.hasPrefix("hello") }.joined(separator: "\n")); s.seen = [] }
print("-- bodies")
for w in [new, old] {
    let s = session(Whole("use"))
    for p in ["/head", "/big", "/chunks", "/end", "/half", "/to"] { get(s, w.url(p)) }
    get(s, w.url("/post")) { $0.httpMethod = "POST"; $0.httpBody = Data((0..<1_500_000).map { UInt8(truncatingIfNeeded: $0 &* 7) }) }
    get(s, w.url("/")) { $0.setValue("close", forHTTPHeaderField: "Connection") }
}
print("mute"); let m = session(Whole("use")); for p in ["/end", "/half", "/"] { get(m, mute.url(p)) }
exit(0)
