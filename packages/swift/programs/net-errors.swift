// with Server
let server = Server { peer, k in
    while let r = peer.request() {
        let path = r.head.split(separator: " ")[1]
        switch path {
        case "/never": Thread.sleep(forTimeInterval: 1.2)
        case "/hang": return
        case "/half": peer.send("HTTP/1.1 200 OK\r\nContent-Length: 100\r\n\r\nabc"); Thread.sleep(forTimeInterval: 0.05); return
        case "/halfchunk": peer.send("HTTP/1.1 200 OK\r\nTransfer-Encoding: chunked\r\n\r\n5\r\nhello\r\n"); Thread.sleep(forTimeInterval: 0.05); return
        case "/garbage": peer.send("what is this\r\n\r\n"); return
        case "/badchunk": peer.send("HTTP/1.1 200 OK\r\nTransfer-Encoding: chunked\r\n\r\nzz\r\nhello\r\n"); return
        case "/badgzip": peer.answer("200 OK", "Content-Encoding: gzip\r\n", "this is not gzip")
        case "/close": peer.send("HTTP/1.1 200 OK\r\n\r\nuntil the end"); return
        case "/http10": peer.send("HTTP/1.0 200 OK\r\nContent-Type: text/html; charset=UTF-8\r\n\r\nten"); return
        case "/reason": peer.send("HTTP/1.1 299 Whatever Else\r\nContent-Length: 0\r\nX-One: a\r\nX-One: b\r\nx-two:   c  \r\nETAG: \"q\"\r\n\r\n")
        case "/204": peer.send("HTTP/1.1 204 No Content\r\n\r\n")
        case "/304": peer.send("HTTP/1.1 304 Not Modified\r\n\r\n")
        case "/100": peer.send("HTTP/1.1 100 Continue\r\n\r\nHTTP/1.1 103 Early Hints\r\nLink: x\r\n\r\n"); peer.answer("200 OK", "", "after")
        case "/500": peer.answer("500 Internal Server Error", "Content-Type: application/json\r\n", "{}")
        case "/loop": peer.answer("302 Found", "Location: /loop\r\n")
        case "/noloc": peer.answer("302 Found", "", "no place")
        case "/trailer": peer.send("HTTP/1.1 200 OK\r\nTransfer-Encoding: chunked\r\n\r\n3;ext=1\r\nabc\r\n0\r\nX-T: 1\r\n\r\n")
        case "/lf": peer.send("HTTP/1.1 200 OK\nContent-Length: 2\n\nlf")
        case "/length2": peer.send("HTTP/1.1 200 OK\r\nContent-Length: 2\r\nContent-Length: 2\r\n\r\nll")
        default: peer.answer("200 OK", "", "x")
        }
    }
}
func show(_ e: any Error) {
    let n = e as NSError
    print("  ", n.domain, n.code, n.localizedDescription, "|", n.userInfo.keys.sorted().joined(separator: " "))
    for k in n.userInfo.keys.sorted() where k.hasPrefix("_k") { print("    ", k, n.userInfo[k]!) }
    if let u = n.userInfo[NSUnderlyingErrorKey] as? NSError { print("     under:", u.domain, u.code, u.userInfo.keys.filter { !$0.contains("ErrorNW") }.sorted(), u.localizedDescription); for k in u.userInfo.keys.sorted() where !k.contains("ErrorNW") { if let d = u.userInfo[k] as? Data { print("       ", k, d.count, Array(d.prefix(2)), Array(d[4...])) } else { print("       ", k, "\(u.userInfo[k]!)".prefix(60)) } } }
    print("     ", n.userInfo["NSErrorFailingURLKey"] is URL, n.userInfo["NSErrorFailingURLStringKey"] is String, "\(n.userInfo["_NSURLErrorFailingURLSessionTaskErrorKey"] ?? "nil")".hasPrefix("LocalDataTask <"), type(of: e), e is URLError)
}
let c = URLSessionConfiguration.ephemeral
c.timeoutIntervalForRequest = 1
let s = URLSession(configuration: c)
func go(_ u: URL, _ change: (inout URLRequest) -> Void = { _ in }) {
    var r = URLRequest(url: u); change(&r)
    print(u.isFileURL ? u.lastPathComponent.hasPrefix("blinkrun") ? "file " + u.lastPathComponent : "a folder" : u.path.isEmpty ? u.absoluteString : u.path)
    wait { done in s.dataTask(with: r) { d, r, e in
        print("  ", d.map { "\($0.count) " + String(decoding: $0, as: UTF8.self) } ?? "nil")
        if let h = r as? HTTPURLResponse { print("  ", h.statusCode, h.allHeaderFields.map { "\($0.key)=\("\($0.key)" == "Date" ? "" : $0.value)" }.sorted(), h.expectedContentLength, h.mimeType ?? "nil", h.textEncodingName ?? "nil", h.suggestedFilename ?? "nil") } else { print("  ", r.map { "\($0.expectedContentLength) \($0.mimeType ?? "nil") \($0.textEncodingName ?? "nil") \($0.suggestedFilename ?? "nil") \($0.url!.scheme == "file" ? "file" : $0.url!.absoluteString)" } ?? "nil") }
        if let e { show(e) }
        done() }.resume() }
}
for p in ["/ok", "/never", "/hang", "/half", "/halfchunk", "/garbage", "/badchunk", "/badgzip", "/close", "/http10", "/reason", "/204", "/304", "/100", "/500", "/loop", "/noloc", "/trailer", "/lf", "/length2"] { go(server.url(p)) }
go(server.url("/hang")) { $0.httpMethod = "POST"; $0.httpBody = Data("b".utf8) }
go(URL(string: "http://127.0.0.1:1/refused")!)
go(URL(string: "http://nothing.invalid/")!)
go(URL(string: "foo://bar/x")!)
go(URL(string: "relative")!)
go(URL(string: "http:///nohost")!)
go(URL(string: "about:blank")!)
go(URL(string: "data:text/plain;charset=utf-8;base64,aGVsbG8=")!)
go(URL(string: "data:,a%20b")!)
let f = NSTemporaryDirectory() + "blinkrun-net-a.json"
try! Data("{\"a\":1}".utf8).write(to: URL(fileURLWithPath: f))
go(URL(fileURLWithPath: f))
go(URL(fileURLWithPath: f + ".nothing"))
go(URL(fileURLWithPath: NSTemporaryDirectory()))
