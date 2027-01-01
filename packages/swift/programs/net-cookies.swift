// with Server
// Cookies that come and go, and what a redirect takes with it.
let other = Server { peer, k in
    while let r = peer.request() { peer.answer("200 OK", "Content-Type: text/plain\r\n", mine(r)) }
}
@Sendable func mine(_ r: (head: String, body: [UInt8])) -> String {
    let h = r.head.components(separatedBy: "\r\n")
    return h[0] + " | " + h.dropFirst().filter { let l = $0.lowercased(); return !["host:", "user-agent:", "accept", "connection:"].contains { l.hasPrefix($0) } }.sorted().joined(separator: " | ") + (r.body.isEmpty ? "" : " | " + String(decoding: r.body, as: UTF8.self))
}
let server = Server { peer, k in
    while let r = peer.request() {
        let path = String(r.head.split(separator: " ")[1])
        switch path {
        case "/set": peer.answer("200 OK", "Content-Type: text/plain\r\nSet-Cookie: a=1; Path=/\r\nSet-Cookie: b=2; Path=/deep; HttpOnly\r\nSet-Cookie: c=3; Path=/; Max-Age=100\r\nSet-Cookie: d=4; Secure\r\nSet-Cookie: e=5; Domain=elsewhere.com\r\n", "set")
        case "/unset": peer.answer("200 OK", "Content-Type: text/plain\r\nSet-Cookie: a=; Path=/; Max-Age=0\r\n", "unset")
        case "/setandgo": peer.answer("302 Found", "Set-Cookie: g=6; Path=/\r\nLocation: /echo\r\n")
        case "/away": peer.answer("302 Found", "Location: http://127.0.0.1:\(other.port)/away\r\n")
        case "/awayname": peer.answer("307 Temporary Redirect", "Location: http://localhost:\(other.port)/away\r\n")
        case "/relative/x": peer.answer("302 Found", "Location: ../echo?q=1#new\r\n")
        case "/fragment": peer.answer("302 Found", "Location: echo\r\n")
        case "/301", "/302", "/303", "/307", "/308": peer.answer("\(path.dropFirst()) Go", "Location: /echo\r\n")
        case "/300", "/304x", "/305": peer.answer("\(path.dropFirst().prefix(3)) Go", "Content-Type: text/plain\r\nLocation: /echo\r\n", "stay")
        case "/ftp": peer.answer("302 Found", "Location: ftp://127.0.0.1:1/x\r\n")
        case "/file": peer.answer("302 Found", "Location: file:///etc/hosts\r\n")
        case "/bad": peer.answer("302 Found", "Location: http://[bad\r\n")
        default: peer.answer("200 OK", "Content-Type: text/plain\r\n", mine(r))
        }
    }
}
final class D: NSObject, URLSessionTaskDelegate, @unchecked Sendable {
    func urlSession(_ s: URLSession, task t: URLSessionTask, willPerformHTTPRedirection r: HTTPURLResponse, newRequest q: URLRequest, completionHandler h: @escaping (URLRequest?) -> Void) {
        print("    to", q.httpMethod!, q.url!.absoluteString.replacingOccurrences(of: "\(server.port)", with: "PORT").replacingOccurrences(of: "\(other.port)", with: "OTHER"), (q.allHTTPHeaderFields ?? [:]).map { k, v in "\(k)=\(k == "User-Agent" || k == "Accept-Language" ? "" : v)" }.sorted(), q.httpBody.map { String(decoding: $0, as: UTF8.self) } ?? "nil", q.timeoutInterval, q.mainDocumentURL?.path ?? "nil")
        h(q)
    }
}
let c = URLSessionConfiguration.ephemeral, jar = c.httpCookieStorage!
let s = URLSession(configuration: c, delegate: D(), delegateQueue: nil)
func go(_ path: String, _ method: String = "GET", _ fields: [String: String] = [:], _ body: String? = nil, cookies: Bool = true, in s: URLSession = s) {
    var r = URLRequest(url: path.hasPrefix("h") ? URL(string: path)! : server.url(path)); r.httpMethod = method; r.httpBody = body.map { Data($0.utf8) }; r.httpShouldHandleCookies = cookies; r.timeoutInterval = 7
    for (k, v) in fields { r.setValue(v, forHTTPHeaderField: k) }
    print(method, path.replacingOccurrences(of: "\(server.port)", with: "PORT"))
    wait { done in s.dataTask(with: r) { d, h, e in print("  ", (h as? HTTPURLResponse)?.statusCode ?? -1, d.map { String(decoding: $0, as: UTF8.self) }?.replacingOccurrences(of: "\(server.port)", with: "PORT") ?? "nil", h?.url?.absoluteString.replacingOccurrences(of: "\(server.port)", with: "PORT").replacingOccurrences(of: "\(other.port)", with: "OTHER") ?? "nil", (e as NSError?).map { "\($0.domain) \($0.code) \($0.localizedDescription)" } ?? ""); done() }.resume() }
}
go("/echo"); go("/set")
print(jar.cookies!.map { "\($0.name)=\($0.value) \($0.domain) \($0.path) \($0.isHTTPOnly) \($0.isSessionOnly)" }.sorted())
go("/echo"); go("/deep/er"); go("/deeper"); go("/echo", "GET", ["Cookie": "own=1"]); go("/echo", cookies: false); go("/set", cookies: false)
go("/unset"); go("/echo"); go("/setandgo")
let c3 = URLSessionConfiguration.ephemeral; c3.httpShouldSetCookies = false; let s3 = URLSession(configuration: c3); go("/set", in: s3); print(c3.httpCookieStorage!.cookies!.count); go("/echo", in: s3)
let c4 = URLSessionConfiguration.ephemeral; c4.httpCookieAcceptPolicy = .never; let s4 = URLSession(configuration: c4); go("/set", in: s4); print(c4.httpCookieStorage!.cookies!.count)
let c5 = URLSessionConfiguration.ephemeral; c5.httpCookieStorage = nil; let s5 = URLSession(configuration: c5); go("/set", in: s5); go("/echo", in: s5)
print("redirects")
let secret = ["Authorization": "Bearer t", "X-Own": "1", "Cookie": "own=2", "Content-Type": "text/x", "Referer": "http://r/"]
go("/away", "GET", secret); go("/awayname", "POST", secret, "body"); go("/relative/x"); go("http://127.0.0.1:\(server.port)/fragment#old")
for k in ["301", "302", "303", "307", "308"] { for m in ["POST", "PUT", "DELETE", "HEAD", "PATCH"] { go("/" + k, m, [:], m == "POST" || m == "PUT" || m == "PATCH" ? "b" : nil) } }
for k in ["/300", "/304x", "/305", "/file"] { go(k) }
let c6 = URLSessionConfiguration.ephemeral; c6.httpAdditionalHeaders = ["Authorization": "Bearer all", "X-All": "1"]; let s6 = URLSession(configuration: c6, delegate: D(), delegateQueue: nil); go("/302", in: s6); go("/away", in: s6); go("/awayname", in: s6)
