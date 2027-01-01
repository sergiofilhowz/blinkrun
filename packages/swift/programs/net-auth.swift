// with Server
// Who is asked for a name and a password, with what, and what goes to the server.
let server = Server { peer, k in
    while let r = peer.request() {
        let path = String(r.head.split(separator: " ")[1]), auth = r.head.components(separatedBy: "\r\n").first { $0.lowercased().hasPrefix("authorization: ") }.map { String($0.dropFirst(15)) }
        if path.hasPrefix("/basic") {
            if auth == "Basic dTpw" { peer.answer("200 OK", "", "in") } else { peer.answer("401 Unauthorized", "WWW-Authenticate: Basic realm=\"\(path.dropFirst(6))\"\r\n", "out \(auth ?? "nothing")") }
        } else if path == "/digest" {
            guard let auth, auth.hasPrefix("Digest ") else { peer.answer("401 Unauthorized", "WWW-Authenticate: Digest realm=\"me@here\", qop=\"auth\", nonce=\"abc\", opaque=\"xyz\", algorithm=MD5\r\n", "out"); continue }
            peer.answer("200 OK", "", auth.replacingOccurrences(of: "cnonce=\"[^\"]*\"", with: "cnonce=\"-\"", options: .regularExpression).replacingOccurrences(of: "response=\"[0-9a-f]{32}\"", with: "response=\"-\"", options: .regularExpression).dropFirst(7).components(separatedBy: ", ").sorted().joined(separator: ", "))
        } else if path == "/both" {
            if auth?.hasPrefix("Digest") ?? false { peer.answer("200 OK", "", "digest") } else { peer.answer("401 Unauthorized", "WWW-Authenticate: Basic realm=\"b\"\r\nWWW-Authenticate: Digest realm=\"d\", nonce=\"n\"\r\n", "out") }
        } else if path == "/bearer" { peer.answer("401 Unauthorized", "WWW-Authenticate: Bearer realm=\"x\"\r\n", "token please")
        } else if path == "/none" { peer.answer("401 Unauthorized", "", "no way")
        } else if path == "/echo" { peer.answer("200 OK", "", auth ?? "nothing") }
    }
}
let done = DispatchSemaphore(value: 0)
final class D: NSObject, URLSessionDataDelegate, @unchecked Sendable {
    var what: [(URLSession.AuthChallengeDisposition, URLCredential?)] = [], said = ""
    func urlSession(_ s: URLSession, task t: URLSessionTask, didReceive c: URLAuthenticationChallenge, completionHandler h: @escaping (URLSession.AuthChallengeDisposition, URLCredential?) -> Void) {
        let p = c.protectionSpace
        print("  asked", p.authenticationMethod, p.realm ?? "nil", p.host, p.protocol ?? "nil", p.isProxy(), p.receivesCredentialSecurely, p.proxyType ?? "nil", p.distinguishedNames == nil, p.serverTrust == nil, c.previousFailureCount, c.proposedCredential.map { "\($0.user ?? "nil") \($0.password ?? "nil") \($0.hasPassword) \($0.persistence.rawValue)" } ?? "nil", (c.failureResponse as? HTTPURLResponse)?.statusCode ?? -1)
        let (a, b) = what.isEmpty ? (.performDefaultHandling, nil) : what.removeFirst()
        h(a, b)
    }
    func urlSession(_ s: URLSession, dataTask t: URLSessionDataTask, didReceive d: Data) { said += String(decoding: d, as: UTF8.self) }
    func urlSession(_ s: URLSession, task t: URLSessionTask, didCompleteWithError e: (any Error)?) { print("  ", (t.response as? HTTPURLResponse)?.statusCode ?? -1, said, (e as NSError?).map { "\($0.code) \($0.localizedDescription)" } ?? "fine"); said = ""; done.signal() }
}
let good = URLCredential(user: "u", password: "p", persistence: .none), bad = URLCredential(user: "u", password: "wrong", persistence: .none)
func fresh(_ d: D?) -> URLSession { let c = URLSessionConfiguration.ephemeral; return URLSession(configuration: c, delegate: d, delegateQueue: nil) }
func go(_ name: String, _ path: String, _ what: [(URLSession.AuthChallengeDisposition, URLCredential?)]) { print(name); let d = D(); d.what = what; fresh(d).dataTask(with: server.url(path)).resume(); done.wait() }
go("good", "/basic1", [(.useCredential, good)])
go("bad then good", "/basic2", [(.useCredential, bad), (.useCredential, good)])
go("bad then nothing", "/basic3", [(.useCredential, bad), (.performDefaultHandling, nil)])
go("cancel", "/basic4", [(.cancelAuthenticationChallenge, nil)])
go("reject", "/basic5", [(.rejectProtectionSpace, nil)])
go("default", "/basic6", [])
go("use nothing", "/basic7", [(.useCredential, nil)])
go("digest", "/digest", [(.useCredential, URLCredential(user: "Mufasa", password: "Circle", persistence: .none))])
go("both", "/both", [(.useCredential, good), (.useCredential, good)])
go("both, first refused", "/both", [(.rejectProtectionSpace, nil), (.useCredential, good)])
go("bearer", "/bearer", [(.useCredential, good)])
go("none", "/none", [(.useCredential, good)])
print("in the address")
let d = D(), s = fresh(d)
for p in ["/basicA", "/echo", "/digest"] { s.dataTask(with: URL(string: "http://u:p@127.0.0.1:\(server.port)\(p)")!).resume(); done.wait() }
print("again in the same session")
for persistence in [URLCredential.Persistence.none, .forSession] {
    let d = D(), s = fresh(d)
    d.what = [(.useCredential, URLCredential(user: "u", password: "p", persistence: persistence)), (.useCredential, good)]
    for p in ["/basicB", "/basicB", "/echo"] { s.dataTask(with: server.url(p)).resume(); done.wait() }
}
print("from the storage")
let c = URLSessionConfiguration.ephemeral, d2 = D()
let space = URLProtectionSpace(host: "127.0.0.1", port: Int(server.port), protocol: "http", realm: "C", authenticationMethod: NSURLAuthenticationMethodHTTPBasic)
print(c.urlCredentialStorage != nil, c.urlCredentialStorage === URLCredentialStorage.shared)
c.urlCredentialStorage!.setDefaultCredential(good, for: space); print(c.urlCredentialStorage!.defaultCredential(for: space) == nil)
c.urlCredentialStorage!.setDefaultCredential(URLCredential(user: "u", password: "p", persistence: .forSession), for: space)
print(c.urlCredentialStorage!.defaultCredential(for: space)?.user ?? "nil", c.urlCredentialStorage!.credentials(for: space)?.keys.sorted() ?? [])
let s2 = URLSession(configuration: c, delegate: d2, delegateQueue: nil)
for p in ["/basicC", "/basicC", "/basicC/x"] { s2.dataTask(with: server.url(p)).resume(); done.wait() }
print("with no delegate")
wait { done in s2.dataTask(with: server.url("/basicC")) { d, r, e in print("  ", (r as! HTTPURLResponse).statusCode, String(decoding: d!, as: UTF8.self)); done() }.resume() }
wait { done in fresh(nil).dataTask(with: server.url("/basicE")) { d, r, e in print("  ", (r as! HTTPURLResponse).statusCode, String(decoding: d!, as: UTF8.self)); done() }.resume() }
