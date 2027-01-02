// Loading by way of proxies: of the web, tunnels and SOCKS, by the dictionary of a session and by its ProxyConfigurations, for an NWConnection too, with
// servers in this same program. As Apple's, but for the order of what two do at once
import Foundation
import CFNetwork
import Network
import Security
nonisolated(unsafe) var only = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : ""
let lock = NSRecursiveLock()
func print(_ all: Any..., separator: String = " ") { lock.withLock { Swift.print(all.map { "\($0)" }.joined(separator: separator)) } }
let file = "MIIEtQIBAzCCBGsGCSqGSIb3DQEHAaCCBFwEggRYMIIEVDCCAuoGCSqGSIb3DQEHBqCCAtswggLXAgEAMIIC0AYJKoZIhvcNAQcBMF8GCSqGSIb3DQEFDTBSMDEGCSqGSIb3DQEFDDAkBBD0KMr39wFd7A5SOGUgmgzGAgIIADAMBggqhkiG9w0CCQUAMB0GCWCGSAFlAwQBKgQQUFvldj8uxXSqRXYiDEVaZYCCAmDEgY6mR0KUBCzrKA7XBHmIO8OdcIQVGguv5lSCgMYc7bMFiYtp/D5tj7v6dRF/UqR7kDMLoRJOjmg6B3rly7NVpVAGhfJtopKTpvKsVs+gLDVobGXN+5PsJreRTkBWTucqgYDFW829zzLZJHLl2NLCYoPTqrDR8W9HZnVPivyBqtfLomVCufwhuOjqW/30LMX86jsLHQUB+Umb9HR0t82xmGbN9R21w22p93HJU6gdxG9yW0qcRfW7ho6mJFBZsDyK+eVAY0K/b/CwxL6RzlynMdtyNYvQD6HMVFCjx2THgahl06W8F1qTooZhcV7dfRdlqefCEU1wfdF8i8yv3jEuvwUOwmrslEOZB+GlfmXlwY/h3R47/8leNj79rnGTPGoWmmn2Ox2leRZ4YqxQk2llM72wWpmvtEGT3n9yTFjA0GF5dXRK9hasc94lRTv5+4q9oxwZjZaH7TKBPRi7G4HI8DUtxVOMsy9m/SbPiDSId9S6YHixcNR99lJwG4A2OjwZs21vnbvpntApYT2ADKbABqy9ElsfD0zJY4ia4S2MMcqXJVDNRtVYR0hUNMKazvnq0mxAuSOVQ+W33IVQmYtHrpPmhaSKzyVTAn167FMnS1w7ftWT/yvPVKzAVtH2KRCIotcIADlD9yaGzkFybFWvA6YveBosXmec3i0Br2nwws72jf4qgGPwfBny1qd5DeQq2YOU0X1GdbqqUJ86nQP3d7X0OljwGe3u2ngHO+vEiCQEkOolaK+K1/ud8fpnfaWWwuAphq6iQ0kN6aqy+mzL41uIoRQDvsArZISuOt+DbjCCAWIGCSqGSIb3DQEHAaCCAVMEggFPMIIBSzCCAUcGCyqGSIb3DQEMCgECoIH3MIH0MF8GCSqGSIb3DQEFDTBSMDEGCSqGSIb3DQEFDDAkBBC9YBC4D4ct5k8yf/fM40dZAgIIADAMBggqhkiG9w0CCQUAMB0GCWCGSAFlAwQBKgQQP5dol3s7CieTvnfQhpIQhgSBkHRMwvJfi8ATOGx+kM87znxgk3l28PCJbpPVONXKLvFFlU+0o/HGaXWZ+97AyQuEFoiVsWwyFTh5d1DhKX/XQmW0CArLHcBju6BZiRaPDVmIjVcs8IGLKjzZTu6fOHjl3q4VFdJC/jXgWaKJRo3EA8Xuii7lLLTpDB1EqleT2UaTlDxxgPiVZxftZjVnP/MiIjE+MBcGCSqGSIb3DQEJFDEKHggATgBlAGEAcjAjBgkqhkiG9w0BCRUxFgQU9nc7p3Hv/iQi++GHMH2ug7gJmiIwQTAxMA0GCWCGSAFlAwQCAQUABCDA0V9vYgKUmNJut3AZ7ZB/kOVsLqQdk4O/+ZaiMExYLgQIWmj/SUbGhQ4CAggA"
func part(_ n: String, _ body: () async throws -> Void) async { if only.isEmpty || only == n { do { try await body() } catch { print("thrown", error) } } }
final class Log: @unchecked Sendable {
    let l = NSLock(); var all: [String] = []
    func add(_ s: String) { l.withLock { all.append(s) } }
}
func err(_ e: (any Error)?) -> String { guard let e = e as NSError? else { return "nil" }; let u = e.userInfo[NSUnderlyingErrorKey] as? NSError; return "\(e.domain) \(e.code) \(e.localizedDescription)" + (u.map { " below \($0.domain) \($0.code) \($0.userInfo.filter { "\($0.key)".contains("Stream") }.map { "\($0.key)=\($0.value)" }.sorted())" } ?? "") + " \(e.userInfo["_kCFStreamErrorDomainKey"] ?? "-") \(e.userInfo["_kCFStreamErrorCodeKey"] ?? "-")" }
func short(_ d: Data?) -> String { guard let d else { return "nil" }; return d.count > 80 ? "\(d.count) bytes" : String(decoding: d, as: UTF8.self).debugDescription }
func hex(_ d: Data) -> String { d.map { String(format: "%02x", $0) }.joined() }
/// Who listens on 127.0.0.1, by hand: each one that comes is given to a function of who started it
final class Server: @unchecked Sendable {
    let q = DispatchQueue(label: "server"), l: NWListener, log: Log, come: @Sendable (Server, NWConnection, Int) -> Void; var all: [NWConnection] = []
    init(_ log: Log, tls: NWProtocolTLS.Options? = nil, _ f: @escaping @Sendable (Server, NWConnection, Int) -> Void) async throws {
        let p = NWParameters(tls: tls); p.requiredLocalEndpoint = .hostPort(host: "127.0.0.1", port: .any)
        (l, self.log, come) = (try NWListener(using: p), log, f)
        l.newConnectionHandler = { [self] c in all.append(c); c.start(queue: q); come(self, c, all.count) }
        await withCheckedContinuation { k in l.stateUpdateHandler = { if $0 == .ready { k.resume() } }; l.start(queue: q) }
    }
    var port: Int { Int(l.port!.rawValue) }
    /// The head of a request, as it came but for what names this program and a port
    func head(_ c: NWConnection, _ had: Data = Data(), _ f: @escaping @Sendable (String, Data) -> Void) {
        if let r = had.range(of: Data("\r\n\r\n".utf8)) {
            let h = String(decoding: had[..<r.lowerBound], as: UTF8.self).components(separatedBy: "\r\n")
            log.add("heard " + h.map { one in ["User-Agent", "Sec-WebSocket-Key"].first { one.hasPrefix($0) } ?? one }.joined(separator: " | ").replacingOccurrences(of: ":\(port)", with: ":port")); f(h[0], had[r.upperBound...]); return
        }
        c.receive(minimumIncompleteLength: 1, maximumLength: 1 << 16) { [self] d, _, end, e in if let d { head(c, had + d, f) } else if end || e != nil { log.add("ends" + (had.isEmpty ? "" : " after \(had.count)")); c.cancel() } }
    }
    func say(_ c: NWConnection, _ s: String, end: Bool = false) { say(c, Data(s.utf8), end: end) }
    func say(_ c: NWConnection, _ d: Data, end: Bool = false) { c.send(content: d, contentContext: end ? .finalMessage : .defaultMessage, isComplete: end, completion: .contentProcessed { _ in }) }
    func take(_ c: NWConnection, _ n: Int, _ f: @escaping @Sendable (Data) -> Void) { c.receive(minimumIncompleteLength: n, maximumLength: n) { [self] d, _, _, _ in if let d, d.count == n { f(d) } else { log.add("ends within \(d.map(hex) ?? "-")") } } }
    /// Everything from one to the other and back
    func join(_ a: NWConnection, _ port: Int) { let b = NWConnection(host: "127.0.0.1", port: NWEndpoint.Port(rawValue: UInt16(port))!, using: .tcp); all.append(b); b.start(queue: q); pump(a, b); pump(b, a) }
    func pump(_ a: NWConnection, _ b: NWConnection) { a.receive(minimumIncompleteLength: 1, maximumLength: 1 << 16) { [self] d, _, end, e in if let d { say(b, d) }; if end || e != nil { b.send(content: nil, contentContext: .finalMessage, isComplete: true, completion: .contentProcessed { _ in }); return }; pump(a, b) } }
    func stop() { q.sync { for c in all { c.cancel() }; l.cancel() } }
}
let ok = "HTTP/1.1 200 OK\r\nContent-Type: text/plain\r\nContent-Length: 2\r\n\r\nhi"
/// A proxy of HTTP that answers itself, and lets through what asks for a way on
func web(_ log: Log, _ to: Int = 0, connect: String = "HTTP/1.1 200 Connection established\r\n\r\n", plain: String = ok, closes: Bool = false) async throws -> Server {
    try await Server(log) { s, c, n in
        log.add("connection \(n)")
        @Sendable func next() { s.head(c) { h, rest in if h.hasPrefix("CONNECT") { s.say(c, connect, end: closes); if connect.hasPrefix("HTTP/1.1 200"), to != 0 { s.join(c, to) } else if !closes { next() } } else { if !rest.isEmpty { log.add("body \(short(rest))") }; s.say(c, plain, end: closes); if !closes { next() } } } }
        next()
    }
}
/// A proxy of SOCKS: which way it chooses, what it answers
func socks(_ log: Log, _ to: Int = 0, way: UInt8 = 0, login: UInt8 = 0, answer: UInt8 = 0) async throws -> Server {
    try await Server(log) { s, c, n in
        log.add("connection \(n)")
        @Sendable func asked() {
            s.take(c, 4) { h in
                let n = h[3] == 1 ? 4 : h[3] == 4 ? 16 : 1
                s.take(c, n) { f in
                    @Sendable func rest(_ a: Data) { s.take(c, 2) { p in log.add("asks \(hex(h)) \(h[3] == 3 ? String(decoding: a, as: UTF8.self) : hex(a)) port \(Int(p[0]) << 8 | Int(p[1]))"); s.say(c, Data([5, answer, 0, 1, 127, 0, 0, 1, 0, 80])); if answer == 0 { if to != 0 { s.join(c, to) } else { s.head(c) { _, _ in s.say(c, ok) } } } else { c.send(content: nil, contentContext: .finalMessage, isComplete: true, completion: .contentProcessed { _ in }) } } }
                    if h[3] == 3 { s.take(c, Int(f[0]), rest) } else { rest(f) }
                }
            }
        }
        s.take(c, 2) { h in
            log.add("greets \(hex(h))"); guard h[0] == 5 else { return }
            s.take(c, Int(h[1])) { w in
                log.add("ways \(hex(w))"); s.say(c, Data([5, way]))
                if way == 2 { s.take(c, 2) { h in s.take(c, Int(h[1]) + 1) { u in s.take(c, Int(u.last!)) { p in log.add("login \(h[0]) \(String(decoding: u.dropLast(), as: UTF8.self)) \(String(decoding: p, as: UTF8.self))"); s.say(c, Data([1, login])); if login == 0 { asked() } } } } } else if way == 0 { asked() }
            }
        }
    }
}
final class Ears: NSObject, URLSessionDataDelegate, @unchecked Sendable {
    let log: Log, credential: URLCredential?; init(_ l: Log, _ c: URLCredential?) { (log, credential) = (l, c) }
    func asked(_ who: String, _ c: URLAuthenticationChallenge, _ h: (URLSession.AuthChallengeDisposition, URLCredential?) -> Void) {
        let p = c.protectionSpace
        log.add("\(who) is asked \(p.authenticationMethod) host \(p.host == "127.0.0.1" ? "proxy" : p.host) \(p.port < 1000 ? "\(p.port)" : "port") protocol \(p.protocol ?? "nil") realm \(p.realm ?? "nil") proxy \(p.isProxy()) \(p.proxyType ?? "nil") failures \(c.previousFailureCount) proposed \(c.proposedCredential?.user ?? "nil") response \((c.failureResponse as? HTTPURLResponse)?.statusCode ?? 0) error \(c.error == nil ? "nil" : "some")")
        if let t = p.serverTrust { h(.useCredential, URLCredential(trust: t)) } else if c.previousFailureCount > 1 { h(.cancelAuthenticationChallenge, nil) } else if let credential { h(.useCredential, credential) } else { h(.performDefaultHandling, nil) }
    }
    func urlSession(_ s: URLSession, didReceive c: URLAuthenticationChallenge, completionHandler h: @escaping (URLSession.AuthChallengeDisposition, URLCredential?) -> Void) { asked("session", c, h) }
    func urlSession(_ s: URLSession, task: URLSessionTask, didReceive c: URLAuthenticationChallenge, completionHandler h: @escaping (URLSession.AuthChallengeDisposition, URLCredential?) -> Void) { asked("task", c, h) }
    func urlSession(_ s: URLSession, dataTask t: URLSessionDataTask, didReceive r: URLResponse, completionHandler h: @escaping (URLSession.ResponseDisposition) -> Void) { log.add("response \((r as? HTTPURLResponse)?.statusCode ?? 0) \(r.url?.absoluteString ?? "nil")"); h(.allow) }
    func urlSession(_ s: URLSession, dataTask t: URLSessionDataTask, didReceive d: Data) { log.add("data \(short(d))") }
    func urlSession(_ s: URLSession, task: URLSessionTask, didFinishCollecting m: URLSessionTaskMetrics) { for t in m.transactionMetrics { log.add("way: proxy \(t.isProxyConnection) again \(t.isReusedConnection) \(t.networkProtocolName ?? "nil") to \(t.remoteAddress ?? "nil") names \(t.domainLookupStartDate != nil) connects \(t.connectStartDate != nil) secures \(t.secureConnectionStartDate != nil) status \((t.response as? HTTPURLResponse)?.statusCode ?? 0)") } }
    func urlSession(_ s: URLSession, task: URLSessionTask, didCompleteWithError e: (any Error)?) { log.add("completed \(err(e))"); done?.resume(); done = nil }
    var done: CheckedContinuation<Void, Never>?
}
func goes(_ what: String, _ log: Log, _ ports: [Int], _ dictionary: [AnyHashable: Any]? = nil, proxies: [ProxyConfiguration] = [], credential: URLCredential? = nil, _ requests: [URLRequest]) async {
    let c = URLSessionConfiguration.ephemeral; c.connectionProxyDictionary = dictionary; c.timeoutIntervalForRequest = 4; if !proxies.isEmpty { c.proxyConfigurations = proxies }
    let ears = Ears(log, credential), session = URLSession(configuration: c, delegate: ears, delegateQueue: nil)
    for r in requests { await withCheckedContinuation { k in ears.done = k; session.dataTask(with: r).resume() } }
    session.invalidateAndCancel()
    print("== \(what)"); for l in log.l.withLock({ log.all }) where !l.hasPrefix("ends") { var l = l; for (i, p) in ports.enumerated() { l = l.replacingOccurrences(of: "\(p)", with: "<\(i == 0 ? "proxy" : "server")>") }; print("  " + l) }
}
func get(_ u: String) -> URLRequest { URLRequest(url: URL(string: u)!) }
func post(_ u: String) -> URLRequest { var r = get(u); r.httpMethod = "POST"; r.httpBody = Data("body".utf8); return r }
func on(_ k: String, _ p: Int, _ more: [AnyHashable: Any] = [:]) -> [AnyHashable: Any] { ["\(k)Enable": 1, "\(k)Proxy": "127.0.0.1", "\(k)Port": p].merging(more.map { ($0.key as! String, $0.value) }) { $1 } }
func secure() -> NWProtocolTLS.Options { let t = NWProtocolTLS.Options(); var all: CFArray?; _ = SecPKCS12Import(Data(base64Encoded: file)! as CFData, [kSecImportExportPassphrase as String: "secret"] as CFDictionary, &all); let i = ((all as! [[String: Any]])[0][kSecImportItemIdentity as String] as! SecIdentity); sec_protocol_options_set_local_identity(t.securityProtocolOptions, sec_identity_create(i)!); return t }
func server(_ log: Log) async throws -> Server { try await Server(log, tls: secure()) { s, c, _ in s.head(c) { _, _ in s.say(c, ok) } } }
func endpoint(_ s: Server) -> NWEndpoint { .hostPort(host: "127.0.0.1", port: NWEndpoint.Port(rawValue: UInt16(s.port))!) }
func closed() async throws -> Int { let s = try await Server(Log()) { _, _, _ in }; let p = s.port; s.stop(); try? await Task.sleep(for: .milliseconds(50)); return p }
let joe = URLCredential(user: "joe", password: "pw", persistence: .forSession)

func asks() async {
    await part("http") {
        var l = Log(), s = try await web(l); await goes("http", l, [s.port], on("HTTP", s.port), [get("http://a.test/one?q=1#f"), get("http://a.test/two"), get("http://b.test:8080")]); s.stop()
        l = Log(); s = try await web(l); await goes("a body", l, [s.port], on("HTTP", s.port), [post("http://a.test/p")]); s.stop()
        l = Log(); s = try await web(l); await goes("one's own machine", l, [s.port], on("HTTP", s.port), [get("http://127.0.0.1:\(s.port)/direct"), get("http://localhost:\(s.port)/named")]); s.stop()
        l = Log(); s = try await web(l); await goes("exceptions", l, [s.port], on("HTTP", s.port, ["ExceptionsList": ["*.none.test", "b.test"]]), [get("http://a.test/a")]); s.stop()
        l = Log(); s = try await web(l, closes: true); await goes("who closes", l, [s.port], on("HTTP", s.port), [get("http://a.test/one"), get("http://a.test/two")]); s.stop()
        l = Log(); s = try await web(l, plain: "HTTP/1.1 502 Bad Gateway\r\nContent-Length: 3\r\n\r\nbad"); await goes("502", l, [s.port], on("HTTP", s.port), [get("http://a.test/one")]); s.stop()
        l = Log(); s = try await web(l); await goes("by the names of streams", l, [s.port], [kCFStreamPropertyHTTPProxyHost as String: "127.0.0.1", kCFStreamPropertyHTTPProxyPort as String: s.port], [get("http://a.test/one")]); s.stop()
        l = Log(); s = try await web(l); await goes("only enabled for http", l, [s.port], on("HTTP", s.port), [get("https://a.invalid/one")]); s.stop()
    }
    await part("connect") {
        var l = Log(), t = try await server(l), s = try await web(l, t.port); await goes("https", l, [s.port, t.port], on("HTTPS", s.port), [get("https://near.test/one"), post("https://near.test:\(t.port)/two")]); s.stop(); t.stop()
        for (n, a, c) in [("403", "HTTP/1.1 403 Forbidden\r\nContent-Length: 3\r\n\r\nno!", false), ("502", "HTTP/1.1 502 Bad Gateway\r\nContent-Length: 0\r\n\r\n", false), ("closes", "", true), ("nonsense", "hello\r\n\r\n", true), ("1.0", "HTTP/1.0 200 OK\r\n\r\n", true)] { l = Log(); s = try await web(l, connect: a, closes: c); await goes("connect \(n)", l, [s.port], on("HTTPS", s.port), [get("https://near.test/one")]); s.stop() }
        l = Log(); t = try await server(l); s = try await web(l, t.port); await goes("with http's own", l, [s.port, t.port], on("HTTP", s.port, on("HTTPS", s.port)), [get("https://near.test/one"), get("http://near.test/two")]); s.stop(); t.stop()
    }
    await part("login") {
        let no = "HTTP/1.1 407 Proxy Authentication Required\r\nProxy-Authenticate: Basic realm=\"here\"\r\nContent-Length: 3\r\n\r\nwho"
        for (n, c, more) in [("with a credential", joe, [:]), ("without", nil, [:]), ("in the dictionary", nil, ["kCFProxyUsernameKey": "ann", "kCFProxyPasswordKey": "key"])] as [(String, URLCredential?, [AnyHashable: Any])] {
            var l = Log(), s = try await Server(l) { s, c, _ in @Sendable func next(_ n: Int) { s.head(c) { _, _ in s.say(c, n == 0 ? no : ok); next(n + 1) } }; next(0) }
            await goes("407 \(n)", l, [s.port], on("HTTP", s.port, more), credential: c, [get("http://a.test/one"), get("http://a.test/two")]); s.stop()
            l = Log(); let t = try await server(l); s = try await Server(l) { s, c, k in @Sendable func next(_ n: Int) { s.head(c) { _, _ in if n == 0 { s.say(c, no); next(1) } else { s.say(c, "HTTP/1.1 200 OK\r\n\r\n"); s.join(c, t.port) } } }; next(k > 1 ? 1 : 0) }
            await goes("407 to connect \(n)", l, [s.port, t.port], on("HTTPS", s.port, more), credential: c, [get("https://near.test/one")]); s.stop(); t.stop()
        }
        let l = Log(), s = try await web(l, connect: no, plain: no); await goes("407 for ever", l, [s.port], on("HTTP", s.port, on("HTTPS", s.port)), credential: joe, [get("http://a.test/one"), get("https://a.test/one")]); s.stop()
    }
    await part("socks") {
        var l = Log(), s = try await socks(l); await goes("socks", l, [s.port], on("SOCKS", s.port), [get("http://a.test/one"), get("http://1.2.3.4/three")]); s.stop()
        l = Log(); let t = try await server(l); s = try await socks(l, t.port); await goes("socks https", l, [s.port, t.port], on("SOCKS", s.port), [get("https://near.test/one")]); s.stop(); t.stop()
        l = Log(); s = try await socks(l, way: 2); await goes("socks login", l, [s.port], on("SOCKS", s.port, ["SOCKSUser": "ann", "SOCKSPassword": "key", "kCFProxyUsernameKey": "ann", "kCFProxyPasswordKey": "key"]), [get("http://a.test/one")]); s.stop()
        l = Log(); s = try await socks(l, way: 2, login: 1); await goes("socks login refused", l, [s.port], on("SOCKS", s.port, ["SOCKSUser": "ann", "SOCKSPassword": "key"]), [get("http://a.test/one")]); s.stop()
        l = Log(); s = try await socks(l, way: 2); await goes("socks login without", l, [s.port], on("SOCKS", s.port), credential: joe, [get("http://a.test/one")]); s.stop()
        l = Log(); s = try await socks(l, way: 255); await goes("socks no way", l, [s.port], on("SOCKS", s.port), [get("http://a.test/one")]); s.stop()
        for a in [1, 2, 4, 5] as [UInt8] { l = Log(); s = try await socks(l, answer: a); await goes("socks answers \(a)", l, [s.port], on("SOCKS", s.port), [get("http://a.test/one")]); s.stop() }
        l = Log(); s = try await web(l); let u = try await socks(l); await goes("http before socks", l, [s.port, u.port], on("HTTP", s.port, on("SOCKS", u.port)), [get("http://a.test/one")]); s.stop(); u.stop()
    }
    await part("nobody") {
        let p = try await closed()
        for k in ["HTTP", "HTTPS", "SOCKS"] { await goes("nobody at \(k)", Log(), [p], on(k, p), [get(k == "HTTPS" ? "https://a.test/one" : "http://a.test/one")]) }
        await goes("no port", Log(), [], ["HTTPEnable": 1, "HTTPProxy": "127.0.0.1"], [get("http://a.test/one")])
    }
    await part("configurations") {
        var l = Log(), t = try await server(l), s = try await web(l, t.port); await goes("connect for https", l, [s.port, t.port], proxies: [ProxyConfiguration(httpCONNECTProxy: endpoint(s))], [get("https://near.test/one")]); s.stop(); t.stop()
        l = Log(); t = try await Server(l) { s, c, _ in s.head(c) { _, _ in s.say(c, ok) } }; s = try await web(l, t.port); await goes("connect for http", l, [s.port, t.port], proxies: [ProxyConfiguration(httpCONNECTProxy: endpoint(s))], [get("http://near.test/one")]); s.stop(); t.stop()
        l = Log(); s = try await socks(l); await goes("socks", l, [s.port], proxies: [ProxyConfiguration(socksv5Proxy: endpoint(s))], [get("http://a.test/one")]); s.stop()
        l = Log(); s = try await socks(l, way: 2); var p = ProxyConfiguration(socksv5Proxy: endpoint(s)); p.applyCredential(username: "ann", password: "key"); await goes("socks with a credential", l, [s.port], proxies: [p], [get("http://a.test/one")]); s.stop()
        l = Log(); s = try await web(l, 0, connect: "HTTP/1.1 407 Who\r\nProxy-Authenticate: Basic realm=\"here\"\r\nContent-Length: 0\r\n\r\n"); p = ProxyConfiguration(httpCONNECTProxy: endpoint(s)); await goes("407", l, [s.port], proxies: [p], credential: joe, [get("https://a.test/one")]); s.stop()
        l = Log(); s = try await web(l, 0, connect: "HTTP/1.1 407 Who\r\nProxy-Authenticate: Basic realm=\"here\"\r\nContent-Length: 0\r\n\r\n"); p = ProxyConfiguration(httpCONNECTProxy: endpoint(s)); p.applyCredential(username: "ann", password: "key"); await goes("407 with a credential", l, [s.port], proxies: [p], [get("https://a.test/one")]); s.stop()
        l = Log(); s = try await web(l); p = ProxyConfiguration(httpCONNECTProxy: endpoint(s)); p.excludedDomains = ["localhost"]; await goes("excluded", l, [s.port], proxies: [p], [get("http://localhost:\(s.port)/one")]); s.stop()
        l = Log(); s = try await web(l); p = ProxyConfiguration(httpCONNECTProxy: endpoint(s)); p.matchDomains = ["b.test"]; await goes("not matched", l, [s.port], proxies: [p], [get("http://localhost:\(s.port)/one")]); s.stop()
        l = Log(); s = try await web(l, 0, connect: "HTTP/1.1 403 No\r\nContent-Length: 0\r\n\r\n"); p = ProxyConfiguration(httpCONNECTProxy: endpoint(s)); p.matchDomains = ["test"]; await goes("matched, 403", l, [s.port], proxies: [p], [get("http://a.test/one")]); s.stop()
        let none = try await closed(), nobody = NWEndpoint.hostPort(host: "127.0.0.1", port: NWEndpoint.Port(rawValue: UInt16(none))!)
        l = Log(); s = try await web(l); p = ProxyConfiguration(httpCONNECTProxy: nobody); await goes("nobody there", l, [none, s.port], proxies: [p], [get("http://localhost:\(s.port)/one")]); p.allowFailover = true; await goes("nobody there, failover", l, [none, s.port], proxies: [p], [get("http://localhost:\(s.port)/one")]); s.stop()
        l = Log(); s = try await socks(l); await goes("two", l, [none, s.port], proxies: [ProxyConfiguration(httpCONNECTProxy: nobody), ProxyConfiguration(socksv5Proxy: endpoint(s))], [get("http://a.test/one")]); s.stop()
        print(ProxyConfiguration(socksv5Proxy: .hostPort(host: "a.test", port: 1)).debugDescription, "|", ProxyConfiguration(httpCONNECTProxy: .hostPort(host: "a.test", port: 1)).debugDescription, "|", p.allowFailover, p.matchDomains, ProxyConfiguration(socksv5Proxy: nobody).allowFailover)
    }
    await part("connections") {
        for (n, k) in [("connect", 0), ("socks", 1)] {
            let l = Log(), t = try await Server(l) { s, c, _ in s.say(c, "welcome") }, s = k == 0 ? try await web(l, t.port) : try await socks(l, t.port)
            let g = NWParameters.PrivacyContext(description: n); g.proxyConfigurations = [k == 0 ? ProxyConfiguration(httpCONNECTProxy: endpoint(s)) : ProxyConfiguration(socksv5Proxy: endpoint(s))]
            let p = NWParameters.tcp; p.setPrivacyContext(g); let c = NWConnection(host: "a.test", port: 7, using: p)
            c.stateUpdateHandler = { l.add("state \($0)") }
            await withCheckedContinuation { k in nonisolated(unsafe) var done = false; let end = { @Sendable (s: String) in if !done { done = true; l.add(s); k.resume() } }; c.start(queue: s.q); c.receive(minimumIncompleteLength: 1, maximumLength: 100) { d, _, _, e in end("got \(short(d)) \(opt(e))") }; s.q.asyncAfter(deadline: .now() + 4) { end("nothing") } }
            l.add("path \(c.currentPath.map { "\($0.remoteEndpoint.map { "\($0)" } ?? "nil")" } ?? "nil")"); let r: NWConnection.EstablishmentReport? = await withCheckedContinuation { k in c.requestEstablishmentReport(queue: s.q) { k.resume(returning: $0) } }
            l.add("report proxy \(r?.usedProxy ?? false) \(r?.proxyConfigured ?? false) \(opt(r?.proxyEndpoint))"); c.cancel(); try? await Task.sleep(for: .milliseconds(100)); print("== connection through \(n)")
            for x in l.l.withLock({ l.all }) { print("  " + x.replacingOccurrences(of: "\(s.port)", with: "<proxy>").replacingOccurrences(of: "\(t.port)", with: "<server>")) }; s.stop(); t.stop()
        }
    }
    await part("values") {
        for c in [URLSessionConfiguration.default, .ephemeral] { print(opt(c.connectionProxyDictionary), c.proxyConfigurations.count) }
        if #available(iOS 18.4, *) { print(URLSessionConfiguration.default.usesClassicLoadingMode, URLSessionConfiguration.ephemeral.usesClassicLoadingMode) }
        var r = URLRequest(url: URL(string: "http://a.test")!); print(r.allowsPersistentDNS, opt(r.cookiePartitionIdentifier)); r.allowsPersistentDNS = true; r.cookiePartitionIdentifier = "x"; print(r.allowsPersistentDNS, opt(r.cookiePartitionIdentifier), r == URLRequest(url: URL(string: "http://a.test")!), r.hashValue == URLRequest(url: URL(string: "http://a.test")!).hashValue, r.debugDescription)
    }
    await part("web sockets") {
        let l = Log(), s = try await web(l, connect: "HTTP/1.1 403 No\r\nContent-Length: 0\r\n\r\n"), c = URLSessionConfiguration.ephemeral; c.connectionProxyDictionary = on("HTTP", s.port, on("HTTPS", s.port))
        let ears = Ears(l, nil), session = URLSession(configuration: c, delegate: ears, delegateQueue: nil); await withCheckedContinuation { k in ears.done = k; session.webSocketTask(with: URL(string: "ws://a.test/chat")!).resume() }; await withCheckedContinuation { k in ears.done = k; session.webSocketTask(with: URL(string: "wss://a.test/chat")!).resume() }
        /* when the first one ends isn't in step with when the second begins */ print("== web sockets"); for x in l.l.withLock({ l.all }) where x != "ends" { print("  " + x.replacingOccurrences(of: "\(s.port)", with: "<proxy>")) }; session.invalidateAndCancel(); s.stop()
    }
}
func opt<T>(_ v: T?) -> String { v.map { "\($0)" } ?? "nil" }
await asks()
