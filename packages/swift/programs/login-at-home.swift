// A user and a password that one server was given aren't told to the next one, to which it sends on; headers of the program's own are. UNMEASURED
import Foundation
import Network

final class Server: @unchecked Sendable {
    let q = DispatchQueue(label: "server"), l: NWListener, name: String; var next = "", all: [NWConnection] = []
    init(_ n: String) async throws {
        let p = NWParameters.tcp; p.requiredLocalEndpoint = .hostPort(host: "127.0.0.1", port: .any)
        (l, name) = (try NWListener(using: p), n)
        l.newConnectionHandler = { [self] c in all.append(c); c.start(queue: q); head(c, Data()) }
        await withCheckedContinuation { k in l.stateUpdateHandler = { if $0 == .ready { k.resume() } }; l.start(queue: q) }
    }
    func head(_ c: NWConnection, _ had: Data) {
        guard let r = had.range(of: Data("\r\n\r\n".utf8)) else { return c.receive(minimumIncompleteLength: 1, maximumLength: 9999) { [self] d, _, _, _ in if let d { head(c, had + d) } } }
        let lines = String(decoding: had[..<r.lowerBound], as: UTF8.self).components(separatedBy: "\r\n"), path = lines[0].split(separator: " ")[1], login = lines.first { $0.hasPrefix("Authorization") }
        print(" ", name, path, login ?? "no login", lines.first { $0.hasPrefix("X-Own") } ?? "")
        let a = path == "/in" && login == nil ? "401 No\r\nWWW-Authenticate: Basic realm=\"here\"" : path == "/in" ? "302 Found\r\nLocation: \(next)" : "200 OK"
        c.send(content: Data("HTTP/1.1 \(a)\r\nContent-Length: 0\r\n\r\n".utf8), completion: .contentProcessed { _ in })
        head(c, Data(had[r.upperBound...]))
    }
    var port: Int { Int(l.port!.rawValue) }
}
final class Ear: NSObject, URLSessionTaskDelegate, @unchecked Sendable {
    func urlSession(_: URLSession, task: URLSessionTask, didReceive c: URLAuthenticationChallenge) async -> (URLSession.AuthChallengeDisposition, URLCredential?) {
        print("  asked", c.protectionSpace.realm!, c.previousFailureCount)
        return (.useCredential, URLCredential(user: "joe", password: "pw", persistence: .forSession))
    }
}
let one = try await Server("one"), two = try await Server("two")
let s = URLSession(configuration: .ephemeral, delegate: Ear(), delegateQueue: nil)
for (what, next) in [("to another server", "http://127.0.0.1:\(two.port)/end"), ("to itself", "/end"), ("to the other and its own login", "http://127.0.0.1:\(two.port)/in")] {
    print(what)
    (one.next, two.next) = (next, "/end")
    var r = URLRequest(url: URL(string: "http://127.0.0.1:\(one.port)/in")!)
    r.setValue("yes", forHTTPHeaderField: "X-Own")
    let (_, a) = try await s.data(for: r)
    print("  \((a as! HTTPURLResponse).statusCode)", a.url!.path)
}
