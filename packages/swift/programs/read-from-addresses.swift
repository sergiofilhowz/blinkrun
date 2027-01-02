// Data, String, NSString, arrays, dictionaries and XMLParser of what is at an address of http, with a server in this same program: what comes, which errors, what is kept; as Apple's
import Foundation
import Network
let lock = NSRecursiveLock()
func tell(_ s: String) { lock.withLock { print(s) } }
func part(_ n: String, _ body: () async throws -> Void) async { tell("-- \(n)"); do { try await body() } catch { tell("thrown \(error)") } }
final class Server: @unchecked Sendable {
    let q = DispatchQueue(label: "server"), l: NWListener; var all: [NWConnection] = [], heard: [String] = []
    init() async throws {
        let p = NWParameters.tcp; p.requiredLocalEndpoint = .hostPort(host: "127.0.0.1", port: .any)
        l = try NWListener(using: p)
        l.newConnectionHandler = { [self] c in all.append(c); c.start(queue: q); head(c, Data()) }
        await withCheckedContinuation { k in l.stateUpdateHandler = { if $0 == .ready { k.resume() } }; l.start(queue: q) }
    }
    var port: Int { Int(l.port!.rawValue) }
    func head(_ c: NWConnection, _ had: Data) {
        if let r = had.range(of: Data("\r\n\r\n".utf8)) {
            let h = String(decoding: had[..<r.lowerBound], as: UTF8.self).components(separatedBy: "\r\n")
            heard.append(h.filter { !$0.hasPrefix("User-Agent") && !$0.hasPrefix("Host") }.sorted().joined(separator: " | "))
            let what = h[0].split(separator: " ")[1].dropFirst().split(separator: "?")[0]
            func say(_ code: String, _ more: String, _ body: [UInt8]) { c.send(content: Data("HTTP/1.1 \(code)\r\nContent-Length: \(body.count)\r\n\(more)\r\n".utf8) + Data(body), completion: .contentProcessed { _ in }) }
            switch what {
            case "text": say("200 OK", "Content-Type: text/plain\r\n", Array("hello".utf8))
            case "latin": say("200 OK", "Content-Type: text/plain; charset=iso-8859-1\r\n", [0x63, 0x61, 0x66, 0xe9])
            case "utf16": say("200 OK", "Content-Type: text/plain; charset=utf-16\r\n", [0xfe, 0xff, 0, 0x68, 0, 0x69])
            case "nothing": say("200 OK", "", [])
            case "none": say("404 Not Found", "Content-Type: text/plain\r\n", Array("gone".utf8))
            case "broken": say("500 Internal Server Error", "", Array("oh".utf8))
            case "created": say("201 Created", "", Array("new".utf8))
            case "empty": say("204 No Content", "", [])
            case "login": say("401 Unauthorized", "Www-Authenticate: Basic realm=\"x\"\r\n", Array("who".utf8))
            case "other": say("302 Found", "Location: /text\r\n", Array("there".utf8))
            case "kept": say("200 OK", "Content-Type: text/plain\r\nCache-Control: max-age=1000\r\n", Array("kept \(heard.count)".utf8))
            case "cookie": say("200 OK", "Set-Cookie: a=b\r\n", Array("c".utf8))
            case "json": say("200 OK", "Content-Type: application/json\r\n", Array("{\"a\": 1}".utf8))
            case "plist": say("200 OK", "", Array(try! PropertyListSerialization.data(fromPropertyList: ["a": 1], format: .xml, options: 0)))
            case "lines": say("200 OK", "Content-Type: text/plain\r\n", Array("one\ntwo\r\n\nthree".utf8))
            case "short": c.send(content: Data("HTTP/1.1 200 OK\r\nContent-Length: 100\r\n\r\nshort".utf8), contentContext: .finalMessage, isComplete: true, completion: .contentProcessed { _ in c.cancel() }); return
            case "closes": c.cancel(); return
            default: say("200 OK", "", Array(what.utf8))
            }
            head(c, had[r.upperBound...]); return
        }
        c.receive(minimumIncompleteLength: 1, maximumLength: 1 << 16) { [self] d, _, end, e in if let d { head(c, had + d) } else if end || e != nil { c.cancel() } }
    }
    func stop() { q.sync { for c in all { c.cancel() }; l.cancel() } }
}
func err(_ e: any Error) -> String {
    let n = e as NSError
    func info(_ n: NSError) -> String { n.userInfo.map { k, v in "\(k)=\(v is NSError ? "error" : "\(v)")" }.sorted().joined(separator: ", ") }
    return "\(type(of: e)) \(n.domain) \(n.code) \(n.localizedDescription) [\(info(n))]" + ((n.userInfo[NSUnderlyingErrorKey] as? NSError).map { " below \($0.domain) \($0.code) [\(info($0))]" } ?? "")
}
func tries(_ what: String, _ s: Server?, _ body: () throws -> Any?) { var r = ""; do { r = try body().map { "\($0)" } ?? "nil" } catch { r = err(error) }; tell("\(what): \(r)".replacingOccurrences(of: ":\(s?.port ?? 0)", with: ":port")) }
func asks() async throws {
    let s = try await Server(); func u(_ p: String) -> URL { URL(string: "http://127.0.0.1:\(s.port)/\(p)")! }
    defer { for h in s.q.sync(execute: { s.heard }) { tell("heard \(h)".replacingOccurrences(of: ":\(s.port)", with: ":port")) }; s.stop() }
    await part("data") { for p in ["text", "nothing", "created", "empty", "other", "a%20b?q=1#f"] { tries(p, s) { String(decoding: try Data(contentsOf: u(p)), as: UTF8.self).debugDescription } }; tries("mapped", s) { try Data(contentsOf: u("text"), options: [.alwaysMapped, .uncached]).count } }
    await part("wrong") {
        for p in ["none", "broken", "login", "short", "closes", "none/name.txt"] { tries(p, s) { String(decoding: try Data(contentsOf: u(p)), as: UTF8.self).debugDescription } }
        for a in ["http://127.0.0.1:9/one.txt", "https://127.0.0.1:9/", "nothing:a", "one", "about:blank", "http:///a", "file:///none/there.txt", "data:,a"] { tries(a, nil) { String(decoding: try Data(contentsOf: URL(string: a)!), as: UTF8.self).debugDescription } }
    }
    await part("strings") {
        for p in ["text", "latin", "utf16", "none"] { tries("\(p) as UTF-8", s) { try String(contentsOf: u(p), encoding: .utf8).debugDescription }; tries("\(p) guessed", s) { var e = String.Encoding.ascii; let t = try String(contentsOf: u(p), usedEncoding: &e); return "\(t.debugDescription) \(e.rawValue)" } }
        tries("nobody", nil) { try String(contentsOf: URL(string: "http://127.0.0.1:9/one.txt")!, encoding: .utf8) }
        tries("NSString", s) { try NSString(contentsOf: u("latin"), usedEncoding: nil) }
    }
    await part("old") {
        tries("NSData", s) { NSData(contentsOf: u("text"))?.length }; tries("NSData none", s) { NSData(contentsOf: u("none"))?.length }; tries("NSData throws", s) { try NSData(contentsOf: u("none"), options: []).length }
        tries("NSDictionary", s) { NSDictionary(contentsOf: u("plist")) }; tries("NSArray", s) { NSArray(contentsOf: u("plist")) }; tries("NSDictionary throws", s) { try NSDictionary(contentsOf: u("none"), error: ()) }
        tries("XMLParser", s) { XMLParser(contentsOf: u("text")) != nil }; tries("XMLParser none", s) { XMLParser(contentsOf: u("none")) != nil }
        tries("write", s) { try Data("a".utf8).write(to: u("text")); return "written" }
        tries("FileHandle", s) { try FileHandle(forReadingFrom: u("text")) }; tries("InputStream", s) { InputStream(url: u("text")) != nil }; tries("reachable", s) { try u("text").checkResourceIsReachable() }; tries("exists", s) { FileManager.default.fileExists(atPath: u("text").path) }
    }
    await part("kept") { for _ in 0..<2 { tries("kept", s) { String(decoding: try Data(contentsOf: u("kept")), as: UTF8.self) } }; for _ in 0..<2 { tries("cookie", s) { String(decoding: try Data(contentsOf: u("cookie")), as: UTF8.self) } }; tell("jar \(HTTPCookieStorage.shared.cookies(for: u("cookie"))?.count ?? -1) cache \(URLCache.shared.cachedResponse(for: URLRequest(url: u("kept"))) != nil)") }
    await part("main") { await MainActor.run { tries("on the main thread", s) { String(decoding: try Data(contentsOf: u("text")), as: UTF8.self) } } }
    await part("lines") {
        do { for try await l in u("lines").lines { tell("line \(l.debugDescription)") } } catch { tell("lines threw \(err(error))") }
        do { for try await l in u("none").lines { tell("of 404 \(l.debugDescription)") } } catch { tell("lines threw \(err(error))") }
        do { var n = 0; for try await _ in u("text").resourceBytes { n += 1 }; tell("bytes \(n)") } catch { tell("bytes threw \(err(error))") }
        do { for try await l in URL(string: "http://127.0.0.1:9/a")!.lines { tell(l) } } catch { tell("nobody threw \((error as NSError).domain) \((error as NSError).code)") }
    }
}
func question() async throws { try await asks() }
try await question()
