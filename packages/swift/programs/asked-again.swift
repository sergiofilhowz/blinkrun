// How often a request goes again when the connection is lost, and what an address without a path loses when it has been an NSURL; as Apple's
import Foundation
import Network
func parts(_ u: URL) -> String { "\([u.path, u.relativePath, u.path(percentEncoded: false), u.lastPathComponent, "\(u.pathComponents)", u.pathExtension, u.absoluteString, u.host ?? "nil", u.query ?? "nil", u.deletingLastPathComponent().absoluteString, u.appendingPathComponent("x").absoluteString, "\(u.hasDirectoryPath)"])" }
func opt<T>(_ v: T?) -> String { v.map { "\($0)" } ?? "nil" }
final class Server: @unchecked Sendable {
    let q = DispatchQueue(label: "server"), l: NWListener; var all: [NWConnection] = [], heard: [String] = []
    init() async throws {
        let p = NWParameters.tcp; p.requiredLocalEndpoint = .hostPort(host: "127.0.0.1", port: .any); l = try NWListener(using: p)
        l.newConnectionHandler = { [self] c in all.append(c); c.start(queue: q); head(c, Data()) }
        await withCheckedContinuation { k in l.stateUpdateHandler = { if $0 == .ready { k.resume() } }; l.start(queue: q) }
    }
    func head(_ c: NWConnection, _ had: Data) { c.receive(minimumIncompleteLength: 1, maximumLength: 1 << 16) { [self] d, _, end, e in
        let had = had + (d ?? Data()); guard let r = had.range(of: Data("\r\n\r\n".utf8)) else { if end || e != nil { c.cancel() } else { head(c, had) }; return }
        let line = String(decoding: had, as: UTF8.self).components(separatedBy: "\r\n")[0]; heard.append(line)
        if line.contains("/once"), heard.filter({ $0 == line }).count > 1 || line.contains("/kept") { c.send(content: Data("HTTP/1.1 200 OK\r\nContent-Length: 2\r\n\r\nhi".utf8), completion: .contentProcessed { _ in }); head(c, Data(had[r.upperBound...])) } else if line.contains("/half") { c.send(content: Data("HTTP/1.1 200 OK\r\nContent-Length: 20\r\n\r\nhi".utf8), completion: .contentProcessed { _ in c.cancel() }) } else if line.contains("/part") { c.send(content: Data("HTTP/1.1 20".utf8), completion: .contentProcessed { _ in c.cancel() }) } else { c.cancel() } } }
    func take() -> [String] { q.sync { defer { heard = [] }; return heard } }
}
func question() async throws {
    do {
        for s in ["nothing:a", "mailto:joe@a.test?subject=b", "data:text/plain,abc", "about:blank", "tel:123", "nothing:/a", "a:b/c", "a:b/c.d/"] {
            let u = URL(string: s)!; print("\(s) \(parts(u))"); let n = NSURL(string: s)!; print("  as NSURL \([opt(n.path), opt(n.relativePath), opt(n.lastPathComponent), opt(n.pathComponents), opt(n.pathExtension), opt(n.resourceSpecifier), opt(n.host)])")
            print("  from NSURL \(parts(n as URL))"); print("  request \(parts(URLRequest(url: u).url!)) \(parts((URLRequest(url: u) as NSURLRequest).url!))"); let r = NSMutableURLRequest(url: u); print("  mutable \(r.url!.path) \((r as URLRequest).url!.path) \((r.copy() as! NSURLRequest).url!.path)")
        }
    }
    let s = try await Server(), base = "http://127.0.0.1:\(s.l.port!.rawValue)", session = URLSession(configuration: .ephemeral)
    for (m, p) in [("GET", "/drop"), ("HEAD", "/drop"), ("PUT", "/drop"), ("POST", "/drop"), ("DELETE", "/drop"), ("GET", "/once"), ("POST", "/once"), ("GET", "/part"), ("GET", "/half")] {
        var r = URLRequest(url: URL(string: base + p + "/" + m)!, timeoutInterval: 5); r.httpMethod = m; if m == "POST" || m == "PUT" { r.httpBody = Data("b".utf8) }
        func said(_ f: () async throws -> String) async -> String { do { return try await f() } catch { return "\((error as NSError).code)" } }
        let a = await said { let (d, a) = try await session.data(for: r); return "\((a as! HTTPURLResponse).statusCode) \(d.count)" }; print("session \(m) \(p) \(a) \(s.take().count)")
        let q = OperationQueue(); let b = await said { let (d, a): (Data, URLResponse) = try await withCheckedThrowingContinuation { k in NSURLConnection.sendAsynchronousRequest(r, queue: q) { a, d, e in if let e { k.resume(throwing: e) } else { k.resume(returning: (d!, a!)) } } }; return "\((a as! HTTPURLResponse).statusCode) \(d.count)" }; print("connection \(m) \(p) \(b) \(s.take().count)")
        let c = URLSessionConfiguration.ephemeral; if #available(iOS 18.4, *) { c.usesClassicLoadingMode = true }; let old = URLSession(configuration: c)
        let d = await said { let (d, a) = try await old.data(for: r); return "\((a as! HTTPURLResponse).statusCode) \(d.count)" }; print("classic \(m) \(p) \(d) \(s.take().count)")
    }
    for w in ["session", "connection"] { // a kept connection that is gone when the next request comes
        let r = URLRequest(url: URL(string: base + "/once/kept/" + w)!); for _ in 0..<2 { if w == "session" { _ = try? await session.data(for: r) } else { await withCheckedContinuation { k in NSURLConnection.sendAsynchronousRequest(r, queue: OperationQueue()) { _, _, _ in k.resume() } } }; s.q.sync { s.all.forEach { $0.cancel() } } }; print("kept \(w) \(s.take().count)")
    }
}
try await question()
