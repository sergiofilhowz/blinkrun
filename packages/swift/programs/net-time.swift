// with Server
// Times that run out, transfers that go on where they stopped, how far one is.
let whole = [UInt8]((0..<300_000).map { UInt8(truncatingIfNeeded: $0 &* 7 >> 3) })
/// The rest of a file isn't sent before whoever asked goes away.
nonisolated(unsafe) var waits = true
let server = Server { peer, k in
    while let r = peer.request() {
        let path = String(r.head.split(separator: " ")[1]), fields = r.head.components(separatedBy: "\r\n").filter { let l = $0.lowercased(); return l.hasPrefix("range") || l.hasPrefix("if-") || l.hasPrefix("expect") || l.hasPrefix("transfer") || l.hasPrefix("content-l") || l.hasPrefix("upload") }.sorted()
        switch path {
        case "/never": Thread.sleep(forTimeInterval: 2)
        case "/drip": peer.send("HTTP/1.1 200 OK\r\nContent-Type: application/json\r\nContent-Length: 1000\r\n\r\n"); for _ in 0..<40 { Thread.sleep(forTimeInterval: 0.05); peer.send("0123456789") }; return
        case "/file", "/noranges", "/changed", "/ignored":
            print("  server:", path, fields)
            var from = 0
            if path != "/ignored", let f = r.head.components(separatedBy: "\r\n").first(where: { $0.hasPrefix("Range: ") }) { from = Int(f.dropFirst(13).split(separator: "-")[0])! }
            let v = path == "/noranges" ? "" : "Accept-Ranges: bytes\r\nETag: \"v\"\r\nLast-Modified: Wed, 21 Oct 2015 07:28:00 GMT\r\n"
            peer.send("HTTP/1.1 \(from > 0 ? "206 Partial" : "200 OK")\r\n\(v)Content-Type: application/octet-stream\r\n\(from > 0 ? "Content-Range: bytes \(from)-\(whole.count - 1)/\(whole.count)\r\n" : "")Content-Length: \(whole.count - from)\r\n\r\n")
            if from == 0, !fields.contains(where: { $0.hasPrefix("Range") }) { peer.send(Array(whole[..<100_000])); if waits { _ = peer.more() } else { peer.send(Array(whole[100_000...])) } } else { peer.send(Array(whole[from...])) }
        default: Thread.sleep(forTimeInterval: 0.05); print("  server:", path, r.body.count, fields); peer.answer("200 OK", "Content-Type: text/plain\r\n", "ok")
        }
    }
}
let done = DispatchSemaphore(value: 0)
nonisolated(unsafe) var pieces = 0, last: Int64 = 0
final class D: NSObject, URLSessionDownloadDelegate, URLSessionDataDelegate, @unchecked Sendable {
    func urlSession(_ s: URLSession, downloadTask t: URLSessionDownloadTask, didFinishDownloadingTo u: URL) { let d = try! Data(contentsOf: u); print("  file", d.count, [UInt8](d) == whole) }
    func urlSession(_ s: URLSession, downloadTask t: URLSessionDownloadTask, didWriteData b: Int64, totalBytesWritten n: Int64, totalBytesExpectedToWrite m: Int64) { pieces += 1; last = n; if n == m { print("  wrote all", n, m) } }
    func urlSession(_ s: URLSession, downloadTask t: URLSessionDownloadTask, didResumeAtOffset n: Int64, expectedTotalBytes m: Int64) { print("  resumed", n > 0, m) }
    func urlSession(_ s: URLSession, task t: URLSessionTask, didCompleteWithError e: (any Error)?) { print("  complete", (e as NSError?).map { "\($0.code) \($0.localizedDescription) \($0.userInfo.keys.sorted())" } ?? "nil", (t.response as? HTTPURLResponse)?.statusCode ?? -1); done.signal() }
    func urlSession(_ s: URLSession, task t: URLSessionTask, didSendBodyData b: Int64, totalBytesSent n: Int64, totalBytesExpectedToSend m: Int64) { if n == m || m < 0 { print("  sent", n, m) } }
}
/// Whether as much time has gone as was to; how much more may be the machine's doing.
func took(_ from: Date, _ least: Double) -> String { Date().timeIntervalSince(from) < least - 0.01 ? "too soon" : least < 1 ? "\(least)" : "long" }
print("request timeout"); let c = URLSessionConfiguration.ephemeral; c.timeoutIntervalForRequest = 0.3; let s = URLSession(configuration: c, delegate: D(), delegateQueue: nil)
var from = Date(); s.dataTask(with: server.url("/never")).resume(); done.wait(); print("  ", took(from, 0.3))
from = Date(); s.dataTask(with: URLRequest(url: server.url("/never"), timeoutInterval: 0.6)).resume(); done.wait(); print("  ", took(from, 0.6))
print("resource timeout"); let c2 = URLSessionConfiguration.ephemeral; c2.timeoutIntervalForResource = 1; let s2 = URLSession(configuration: c2, delegate: D(), delegateQueue: nil)
from = Date(); s2.dataTask(with: server.url("/drip")).resume(); done.wait(); print("  ", took(from, 1))
print("resuming"); let r = URLSession(configuration: .ephemeral, delegate: D(), delegateQueue: nil)
for p in ["/file", "/noranges", "/ignored"] {
    print(p); let t = r.downloadTask(with: server.url(p)); last = 0; t.resume(); while last < 100_000 { Thread.sleep(forTimeInterval: 0.01) }
    nonisolated(unsafe) var data: Data?
    wait { d in t.cancel { data = $0; d() } }; done.wait()
    print("  ", data == nil, (t.error as NSError?)?.userInfo[NSURLSessionDownloadTaskResumeData] == nil)
    if let data { let u = r.downloadTask(withResumeData: data); print("  ", u.originalRequest?.url?.path ?? "nil"); u.resume(); done.wait() }
}
waits = false
print("progress"); let t = r.dataTask(with: server.url("/file")); print(t.progress.totalUnitCount, t.progress.completedUnitCount, t.progress.fractionCompleted, t.progress.isIndeterminate); t.resume(); done.wait(); print(t.progress.totalUnitCount, t.progress.completedUnitCount, t.progress.fractionCompleted, t.progress.isFinished, t.progress.kind?.rawValue ?? "nil")
let g = r.dataTask(with: server.url("/never")); g.resume(); Thread.sleep(forTimeInterval: 0.05); g.progress.cancel(); done.wait()
print("a stream as body"); var q = URLRequest(url: server.url("/in")); q.httpMethod = "POST"; q.httpBodyStream = InputStream(data: Data(count: 70_000)); print(q.httpBody == nil); r.dataTask(with: q).resume(); done.wait()
q.setValue("70000", forHTTPHeaderField: "Content-Length"); q.httpBodyStream = InputStream(data: Data(count: 70_000)); r.dataTask(with: q).resume(); done.wait()
print("a large body"); var p = URLRequest(url: server.url("/in")); p.httpMethod = "PUT"; r.uploadTask(with: p, from: Data(count: 2_000_000)).resume(); done.wait()
p.setValue("100-continue", forHTTPHeaderField: "Expect"); r.uploadTask(with: p, from: Data(count: 10)).resume(); done.wait()
print("a task"); let a = r.dataTask(with: server.url("/x")); print(a.priority, a.taskDescription ?? "nil", a.earliestBeginDate == nil, a.countOfBytesClientExpectsToSend, a.countOfBytesClientExpectsToReceive, a.prefersIncrementalDelivery, NSURLSessionTransferSizeUnknown, a.originalRequest!.url!.path, a.response == nil, URLSessionTask.highPriority, URLSessionTask.lowPriority); a.taskDescription = "mine"; a.earliestBeginDate = Date() + 5; from = Date(); a.resume(); done.wait(); print(Date().timeIntervalSince(from) < 5 ? "soon" : "waited", a.taskDescription!)
