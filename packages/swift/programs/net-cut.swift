// with Server
// Answers that are cut off: what the delegates and the closures hear of them.
let plain = Server { peer, k in
    while let r = peer.request() {
        let p = r.head.split(separator: " ")[1].split(separator: "/").map(String.init)
        peer.send("HTTP/1.1 200 OK\r\nContent-Length: 1000\r\nContent-Type: \(p[1] == "b" ? "application/octet-stream" : p[1] == "t" ? "text/plain" : "text/html; charset=utf-8")\r\n\r\n")
        if Int(p[2])! > 0 { peer.send([UInt8](repeating: 65, count: Int(p[2])!)) }
        Thread.sleep(forTimeInterval: p[0] == "cut" ? 0.05 : 1); peer.end(); return
    }
}
final class D: NSObject, URLSessionDataDelegate, URLSessionDownloadDelegate, @unchecked Sendable {
    let s = DispatchSemaphore(value: 0)
    func urlSession(_ s: URLSession, dataTask: URLSessionDataTask, didReceive r: URLResponse, completionHandler h: @escaping (URLSession.ResponseDisposition) -> Void) { print("  response", r.mimeType ?? "none", r.expectedContentLength); h(.allow) }
    func urlSession(_ s: URLSession, dataTask: URLSessionDataTask, didReceive d: Data) { print("  data", d.count) }
    func urlSession(_ s: URLSession, downloadTask: URLSessionDownloadTask, didFinishDownloadingTo l: URL) { print("  file") }
    func urlSession(_ s: URLSession, downloadTask: URLSessionDownloadTask, didWriteData b: Int64, totalBytesWritten t: Int64, totalBytesExpectedToWrite e: Int64) { print("  wrote", b, t, e) }
    func urlSession(_ s: URLSession, task: URLSessionTask, didCompleteWithError e: (any Error)?) { print("  end", (e as NSError?)?.code as Any, task.response != nil); self.s.signal() }
}
let d = D(), c = URLSessionConfiguration.ephemeral
c.timeoutIntervalForRequest = 0.4
let session = URLSession(configuration: c, delegate: d, delegateQueue: nil)
for path in ["/cut/b/0", "/cut/b/6", "/cut/t/0", "/cut/t/6", "/cut/t/600", "/cut/h/0", "/cut/h/6", "/hang/b/0", "/hang/t/6"] {
    print(path); session.dataTask(with: plain.url(path)).resume(); d.s.wait()
    session.downloadTask(with: plain.url(path)).resume(); d.s.wait()
}
print("closures")
let second = Server { peer, k in
    while let r = peer.request() {
        switch r.head.split(separator: " ")[1] {
        case "/cut": peer.send("HTTP/1.1 200 OK\r\nContent-Type: text/plain; charset=utf-8\r\nContent-Length: 1000\r\n\r\n"); peer.send([UInt8](repeating: 65, count: 600)); Thread.sleep(forTimeInterval: 0.05); peer.end(); return
        case "/cutbinary": peer.send("HTTP/1.1 200 OK\r\nContent-Length: 1000\r\nContent-Type: application/octet-stream\r\n\r\n"); peer.send([UInt8](repeating: 65, count: 6)); Thread.sleep(forTimeInterval: 0.05); peer.end(); return
        case "/cutnone": peer.send("HTTP/1.1 200 OK\r\nContent-Length: 1000\r\nContent-Type: application/octet-stream\r\n\r\n"); Thread.sleep(forTimeInterval: 0.05); peer.end(); return
        case "/hang": peer.send("HTTP/1.1 200 OK\r\nContent-Type: application/octet-stream\r\nContent-Length: 1000\r\n\r\n"); peer.send([UInt8](repeating: 65, count: 600)); Thread.sleep(forTimeInterval: 1.5); return
        default: peer.answer("200 OK", "ETag: \"a\"\r\nX-Number: 5\r\n", "x")
        }
    }
}
let other = URLSession(configuration: .ephemeral)
func go(_ path: String, cancel: Bool = false) {
    var r = URLRequest(url: second.url(path)); r.timeoutInterval = 0.5
    wait { done in
        let t = other.dataTask(with: r) { d, r, e in print(path, d?.count as Any, (r as? HTTPURLResponse)?.statusCode as Any, (e as NSError?)?.code as Any); done() }
        t.resume()
        if cancel { Thread.sleep(forTimeInterval: 0.2); print(t.response != nil); t.cancel() }
    }
    wait { done in other.downloadTask(with: r) { d, r, e in print("  download", d != nil, (r as? HTTPURLResponse)?.statusCode as Any, (e as NSError?)?.code as Any); done() }.resume() }
}
go("/cut"); go("/cutbinary"); go("/cutnone"); go("/hang"); go("/hang", cancel: true)
wait { done in other.dataTask(with: second.url("/x")) { _, r, _ in
    let h = (r as! HTTPURLResponse).allHeaderFields
    print(h.count, h["ETag"] as Any, h["Etag"] as? String as Any, h["X-Number"] as? String ?? "none", h["X-Number"]!, type(of: h["X-Number"]!) == String.self, h["X-Number"] is NSString, (h as? [String: String])?.count as Any, h["X-Number"] as? Int as Any)
    print(h.filter { "\($0.key)" == "X-Number" }, h.map { "\($0.value)" }.sorted())
    for (k, v) in h where "\(k)" == "X-Number" { print(k, v); debugPrint(k, v) }
    done() }.resume() }
