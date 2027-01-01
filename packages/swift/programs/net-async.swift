// with Server
// The functions that are waited for.
let server = Server { peer, k in
    while let r = peer.request() {
        let path = String(r.head.split(separator: " ")[1])
        switch path {
        case "/lines": peer.send("HTTP/1.1 200 OK\r\nTransfer-Encoding: chunked\r\nContent-Type: text/event-stream\r\n\r\n"); for p in ["one\n", "tw", "o\r\n\r\n", "three\rfour\u{2028}fi", "ve"] { peer.send(String(p.utf8.count, radix: 16) + "\r\n" + p + "\r\n"); Thread.sleep(forTimeInterval: 0.01) }; peer.send("0\r\n\r\n")
        case "/slow": Thread.sleep(forTimeInterval: 0.5); peer.answer("200 OK", "Content-Type: text/plain\r\n", "slow")
        case "/half": peer.send("HTTP/1.1 200 OK\r\nContent-Type: application/json\r\nContent-Length: 100\r\n\r\nabc"); Thread.sleep(forTimeInterval: 0.05); return
        case "/redirect": peer.answer("302 Found", "Location: /x\r\n")
        case "/auth": peer.answer("401 Unauthorized", "WWW-Authenticate: Basic realm=\"r\"\r\n", "out")
        default: peer.answer("200 OK", "Content-Type: text/plain\r\n", "\(r.head.split(separator: " ")[0]) \(path) \(r.body.count)")
        }
    }
}
final class D: NSObject, URLSessionDataDelegate, URLSessionDownloadDelegate, @unchecked Sendable {
    let name: String; init(_ n: String) { name = n }
    func say(_ s: String) { print("   ", name, s) }
    func urlSession(_ s: URLSession, didCreateTask t: URLSessionTask) { say("created") }
    func urlSession(_ s: URLSession, task t: URLSessionTask, willPerformHTTPRedirection r: HTTPURLResponse, newRequest q: URLRequest) async -> URLRequest? { say("redirect"); return q }
    func urlSession(_ s: URLSession, task t: URLSessionTask, didReceive c: URLAuthenticationChallenge) async -> (URLSession.AuthChallengeDisposition, URLCredential?) { say("challenge"); return (.performDefaultHandling, nil) }
    func urlSession(_ s: URLSession, task t: URLSessionTask, didSendBodyData b: Int64, totalBytesSent n: Int64, totalBytesExpectedToSend m: Int64) { say("sent \(b) \(n) \(m)") }
    func urlSession(_ s: URLSession, dataTask t: URLSessionDataTask, didReceive r: URLResponse) async -> URLSession.ResponseDisposition { say("response"); return .allow }
    func urlSession(_ s: URLSession, dataTask t: URLSessionDataTask, didReceive d: Data) { say("data \(d.count)") }
    func urlSession(_ s: URLSession, task t: URLSessionTask, didFinishCollecting m: URLSessionTaskMetrics) { say("metrics \(m.redirectCount)") }
    func urlSession(_ s: URLSession, task t: URLSessionTask, didCompleteWithError e: (any Error)?) { say("complete \(e == nil)") }
    func urlSession(_ s: URLSession, downloadTask t: URLSessionDownloadTask, didFinishDownloadingTo u: URL) { say("file") }
}
func text(_ d: Data) -> String { String(decoding: d, as: UTF8.self) }
func code(_ r: URLResponse) -> Int { (r as! HTTPURLResponse).statusCode }
func tell(_ e: any Error) { let n = e as NSError; print("  threw", type(of: e), n.domain, n.code, e.localizedDescription, e is CancellationError) }
let plain = URLSession(configuration: .ephemeral), told = URLSession(configuration: .ephemeral, delegate: D("session"), delegateQueue: nil)
func breathe() async { try? await Task.sleep(nanoseconds: 60_000_000) }
do {
    let (d, r) = try await plain.data(from: server.url("/a")); print(text(d), code(r))
    var q = URLRequest(url: server.url("/b")); q.httpMethod = "POST"; q.httpBody = Data("body".utf8)
    let (d2, r2) = try await plain.data(for: q); print(text(d2), code(r2))
    q.httpBody = nil
    let (d3, r3) = try await plain.upload(for: q, from: Data("upload".utf8)); print(text(d3), code(r3))
    let f = URL(fileURLWithPath: NSTemporaryDirectory() + "blinkrun-net-up"); try Data("from a file".utf8).write(to: f)
    let (d4, r4) = try await plain.upload(for: q, fromFile: f); print(text(d4), code(r4)); try FileManager.default.removeItem(at: f)
    let (u, r5) = try await plain.download(from: server.url("/c")); print(try String(contentsOf: u, encoding: .utf8), code(r5), u.pathExtension); try FileManager.default.removeItem(at: u)
    print("with a delegate of the session")
    _ = try await told.data(from: server.url("/redirect")); await breathe()
    _ = try await told.upload(for: q, from: Data("x".utf8)); await breathe()
    _ = try await told.download(from: server.url("/a")); await breathe()
    let (_, r7) = try await told.data(from: server.url("/auth")); print(code(r7)); await breathe()
    print("with one of the task")
    let (_, r6) = try await told.data(from: server.url("/redirect"), delegate: D("task")); print(code(r6)); await breathe()
    print("bytes")
    let (b, r8) = try await plain.bytes(from: server.url("/lines")); print(code(r8))
    for try await l in b.lines { print("  line", l) }
    print(b.task.state.rawValue)
    var n = 0
    for try await x in try await plain.bytes(from: server.url("/a")).0 { n += Int(x) }
    print(n)
    let (c, _) = try await plain.bytes(from: server.url("/lines")); var s = ""
    for try await x in c.characters { s.append(x) }
    print(s.unicodeScalars.map { $0.value })
    print("bytes with a delegate"); let (e, _) = try await told.bytes(from: server.url("/a")); for try await _ in e {}; await breathe()
} catch { tell(error) }
print("errors")
do { _ = try await plain.data(from: URL(string: "http://127.0.0.1:1/")!) } catch { tell(error) }
do { _ = try await plain.data(from: server.url("/half")) } catch { tell(error) }
do { let (b, r) = try await plain.bytes(from: server.url("/half")); print(code(r)); for try await _ in b {} } catch { tell(error) }
do { _ = try await plain.download(from: server.url("/half")) } catch { tell(error) }
do { _ = try await plain.bytes(from: URL(string: "http://127.0.0.1:1/")!) } catch { tell(error) }
print("cancelling")
let t = Task { try await plain.data(from: server.url("/slow")) }
try await Task.sleep(nanoseconds: 100_000_000); t.cancel()
do { _ = try await t.value } catch { tell(error) }
let t2 = Task { withUnsafeCurrentTask { $0!.cancel() }; return try await plain.data(from: server.url("/a")) }
do { _ = try await t2.value } catch { tell(error) }
let t3 = Task { let (b, _) = try await plain.bytes(from: server.url("/lines")); for try await l in b.lines { print("  line", l); withUnsafeCurrentTask { $0!.cancel() } } }
do { _ = try await t3.value } catch { tell(error) }
print("all the tasks")
while await !plain.allTasks.isEmpty { await breathe() }
let x = plain.dataTask(with: server.url("/slow")), y = plain.downloadTask(with: server.url("/slow")), z = plain.uploadTask(with: URLRequest(url: server.url("/slow")), from: Data()); x.resume(); y.resume()
try await Task.sleep(nanoseconds: 50_000_000)
print(await plain.allTasks.count, await plain.tasks.0.count, await plain.tasks.1.count, await plain.tasks.2.count, x.taskIdentifier + 1 == y.taskIdentifier, y.taskIdentifier + 1 == z.taskIdentifier)
x.cancel(); y.cancel(); z.cancel(); await breathe()
print(await plain.allTasks.count)
await plain.reset(); await plain.flush()
async let one = plain.data(from: server.url("/1")), two = plain.data(from: server.url("/2")), three = plain.data(from: server.url("/3"))
print(try await [one, two, three].map { text($0.0) })
