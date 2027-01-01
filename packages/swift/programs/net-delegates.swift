// with Server
let server = Server { peer, k in
    while let r = peer.request() {
        let path = String(r.head.split(separator: " ")[1])
        switch path {
        case "/two": peer.send("HTTP/1.1 200 OK\r\nContent-Length: 6\r\n\r\nabc"); Thread.sleep(forTimeInterval: 0.1); peer.send("def")
        case "/half": peer.send("HTTP/1.1 200 OK\r\nContent-Length: 100\r\n\r\nabc"); Thread.sleep(forTimeInterval: 0.05); return
        case "/slow": peer.send("HTTP/1.1 200 OK\r\nContent-Length: 6\r\n\r\nabc"); Thread.sleep(forTimeInterval: 0.6); peer.send("def")
        case "/redirect": peer.answer("302 Found", "Location: /two\r\n", "gone")
        case "/redirect307": peer.answer("307 Temporary Redirect", "Location: /echo\r\n")
        case "/redirect303": peer.answer("303 See Other", "Location: /echo\r\n")
        case "/redirect301": peer.answer("301 Moved Permanently", "Location: /echo\r\n")
        case "/echo": peer.answer("200 OK", "Content-Type: text/plain\r\n", r.head.split(separator: "\r\n").filter { !$0.hasPrefix("User-Agent") && !$0.hasPrefix("Host") && !$0.hasPrefix("Accept") }.sorted().joined(separator: ";") + ";" + String(decoding: r.body.prefix(20), as: UTF8.self))
        case "/auth": if r.head.contains("Authorization: Basic dTpw") { peer.answer("200 OK", "", "in") } else { peer.answer("401 Unauthorized", "WWW-Authenticate: Basic realm=\"here\"\r\n", "out") }
        default: peer.answer("200 OK", "", "x")
        }
    }
}
nonisolated(unsafe) var done = DispatchSemaphore(value: 0)
final class D: NSObject, URLSessionDataDelegate, URLSessionDownloadDelegate, @unchecked Sendable {
    var answer = URLSession.ResponseDisposition.allow, follow = true
    let name: String
    init(_ n: String = "") { name = n }
    func say(_ s: String, _ t: URLSessionTask? = nil) {
        let q = OperationQueue.current
        print(" ", name + s, t.map { "\($0.state.rawValue) sent \($0.countOfBytesSent)/\($0.countOfBytesExpectedToSend) got \($0.countOfBytesReceived)/\($0.countOfBytesExpectedToReceive) \(($0.response as? HTTPURLResponse)?.statusCode ?? -1)" } ?? "", q === ownQueue ? "" : "other queue \(q?.name ?? "nil")")
    }
    func urlSession(_ s: URLSession, didBecomeInvalidWithError e: (any Error)?) { say("invalid \(e == nil)"); done.signal() }
    func urlSession(_ s: URLSession, didReceive c: URLAuthenticationChallenge, completionHandler h: @escaping (URLSession.AuthChallengeDisposition, URLCredential?) -> Void) { say("session challenge \(c.protectionSpace.authenticationMethod)"); h(.performDefaultHandling, nil) }
    func urlSession(_ s: URLSession, didCreateTask t: URLSessionTask) { say("created", t) }
    func urlSession(_ s: URLSession, task t: URLSessionTask, willBeginDelayedRequest r: URLRequest, completionHandler h: @escaping (URLSession.DelayedRequestDisposition, URLRequest?) -> Void) { say("delayed", t); h(.continueLoading, nil) }
    func urlSession(_ s: URLSession, taskIsWaitingForConnectivity t: URLSessionTask) { say("waiting", t) }
    func urlSession(_ s: URLSession, task t: URLSessionTask, willPerformHTTPRedirection r: HTTPURLResponse, newRequest q: URLRequest, completionHandler h: @escaping (URLRequest?) -> Void) { say("redirect \(r.statusCode) to \(q.httpMethod!) \(q.url!.path) \((q.allHTTPHeaderFields ?? [:]).filter { $0.key != "User-Agent" && !$0.key.hasPrefix("Accept") }.sorted { $0.key < $1.key }.map { "\($0.key)=\($0.value)" }) \(t.currentRequest!.url!.path)", t); h(follow ? q : nil) }
    func urlSession(_ s: URLSession, task t: URLSessionTask, didReceive c: URLAuthenticationChallenge, completionHandler h: @escaping (URLSession.AuthChallengeDisposition, URLCredential?) -> Void) {
        let p = c.protectionSpace
        say("challenge \(p.authenticationMethod) \(p.realm ?? "nil") \(p.host) \(p.protocol ?? "nil") \(p.port == Int(server.port)) \(p.isProxy()) \(p.receivesCredentialSecurely) \(c.previousFailureCount) \(String(describing: c.proposedCredential)) \((c.failureResponse as? HTTPURLResponse)?.statusCode ?? -1) \(c.error == nil)", t)
        if c.previousFailureCount > 1 { h(.cancelAuthenticationChallenge, nil) } else { h(.useCredential, URLCredential(user: "u", password: "p", persistence: .none)) }
    }
    func urlSession(_ s: URLSession, task t: URLSessionTask, needNewBodyStream h: @escaping (InputStream?) -> Void) { say("new body", t); h(InputStream(data: Data("again".utf8))) }
    func urlSession(_ s: URLSession, task t: URLSessionTask, didSendBodyData b: Int64, totalBytesSent n: Int64, totalBytesExpectedToSend m: Int64) { say("sent \(b) \(n) \(m)", t) }
    func urlSession(_ s: URLSession, task t: URLSessionTask, didReceiveInformationalResponse r: HTTPURLResponse) { say("informational \(r.statusCode)", t) }
    func urlSession(_ s: URLSession, task t: URLSessionTask, didFinishCollecting m: URLSessionTaskMetrics) {
        say("metrics \(m.redirectCount) \(m.transactionMetrics.map { "\($0.request.url!.path) \(($0.response as? HTTPURLResponse)?.statusCode ?? -1) \($0.resourceFetchType.rawValue) \($0.networkProtocolName ?? "nil")" })", t)
    }
    func urlSession(_ s: URLSession, task t: URLSessionTask, didCompleteWithError e: (any Error)?) { say("complete \((e as NSError?)?.code ?? 0) \(t.error == nil)", t); done.signal() }
    func urlSession(_ s: URLSession, dataTask t: URLSessionDataTask, didReceive r: URLResponse, completionHandler h: @escaping (URLSession.ResponseDisposition) -> Void) { say("response", t); h(answer) }
    func urlSession(_ s: URLSession, dataTask t: URLSessionDataTask, didBecome d: URLSessionDownloadTask) { say("became \(t.taskIdentifier == d.taskIdentifier)", t) }
    func urlSession(_ s: URLSession, dataTask t: URLSessionDataTask, didReceive d: Data) { say("data \(String(decoding: d, as: UTF8.self))", t) }
    func urlSession(_ s: URLSession, dataTask t: URLSessionDataTask, willCacheResponse c: CachedURLResponse, completionHandler h: @escaping (CachedURLResponse?) -> Void) { if answer == .allow { say("cache \(c.data.count) \(c.storagePolicy.rawValue)", t) }; h(c) }
    func urlSession(_ s: URLSession, downloadTask t: URLSessionDownloadTask, didFinishDownloadingTo u: URL) { say("file \((try? String(contentsOf: u, encoding: .utf8)) ?? "nil") \(u.pathExtension)", t) }
    func urlSession(_ s: URLSession, downloadTask t: URLSessionDownloadTask, didWriteData b: Int64, totalBytesWritten n: Int64, totalBytesExpectedToWrite m: Int64) { say("wrote \(b) \(n) \(m)", t) }
    func urlSession(_ s: URLSession, downloadTask t: URLSessionDownloadTask, didResumeAtOffset n: Int64, expectedTotalBytes m: Int64) { say("resumed", t) }
}
let ownQueue = OperationQueue(); ownQueue.maxConcurrentOperationCount = 1; ownQueue.name = "own"
let d = D(), c = URLSessionConfiguration.default
c.urlCache = URLCache(memoryCapacity: 1 << 20, diskCapacity: 0)
let s = URLSession(configuration: c, delegate: d, delegateQueue: ownQueue)
func go(_ what: String, _ t: URLSessionTask) { print(what, t.state.rawValue); t.resume(); done.wait(); Thread.sleep(forTimeInterval: 0.05); print("  after", t.state.rawValue, t.error.map { "\(($0 as NSError).code)" } ?? "nil") }
func req(_ p: String, _ m: String = "GET", _ b: String? = nil, _ f: [String: String] = [:]) -> URLRequest { var r = URLRequest(url: server.url(p)); r.httpMethod = m; r.httpBody = b.map { Data($0.utf8) }; for (k, v) in f { r.setValue(v, forHTTPHeaderField: k) }; return r }
go("data", s.dataTask(with: server.url("/two")))
go("post", s.dataTask(with: req("/echo", "POST", "body")))
go("upload", s.uploadTask(with: req("/echo", "POST"), from: Data("upped".utf8)))
go("uploadGET", s.uploadTask(with: req("/echo"), from: Data("upped".utf8)))
go("download", s.downloadTask(with: server.url("/two")))
go("redirect", s.dataTask(with: server.url("/redirect")))
d.follow = false
go("redirect refused", s.dataTask(with: server.url("/redirect")))
d.follow = true
for p in ["/redirect301", "/redirect303", "/redirect307"] { go("POST " + p, s.dataTask(with: req(p, "POST", "body", ["Authorization": "Bearer t", "X-Mine": "1", "Content-Type": "text/x"]))) }
go("PUT /redirect301", s.dataTask(with: req("/redirect301", "PUT", "body")))
go("auth", s.dataTask(with: server.url("/auth")))
go("half", s.dataTask(with: server.url("/half")))
go("refused", s.dataTask(with: URL(string: "http://127.0.0.1:1/")!))
d.answer = .cancel; go("cancelled by answer", s.dataTask(with: server.url("/two")))
d.answer = .becomeDownload; go("become", s.dataTask(with: server.url("/two")))
d.answer = .allow
go("handler", s.dataTask(with: server.url("/redirect")) { d, r, e in print("  handler", d?.count ?? -1, OperationQueue.current === ownQueue); done.signal() })
go("handler download", s.downloadTask(with: server.url("/two")) { u, r, e in print("  handler", (try? String(contentsOf: u!, encoding: .utf8)) ?? "nil", OperationQueue.current === ownQueue); done.signal() })
let own = D("task: ")
let t = s.dataTask(with: server.url("/two")); t.delegate = own; go("own delegate", t)
let u = s.dataTask(with: server.url("/slow")); print("cancel"); u.resume(); Thread.sleep(forTimeInterval: 0.2); u.cancel(); print(u.state.rawValue); done.wait(); print(u.state.rawValue)
let v = s.dataTask(with: server.url("/two")); print("cancel first"); v.cancel(); print(v.state.rawValue); done.wait(); print(v.state.rawValue)
let x = s.dataTask(with: server.url("/slow")); print("finish"); x.resume(); s.finishTasksAndInvalidate(); done.wait(); done.wait()
let s2 = URLSession(configuration: .ephemeral, delegate: D("2: "), delegateQueue: ownQueue); let y = s2.dataTask(with: server.url("/slow")); print("invalidate"); y.resume(); Thread.sleep(forTimeInterval: 0.1); s2.invalidateAndCancel(); done.wait(); done.wait()
let s3 = URLSession(configuration: .ephemeral, delegate: D("3: "), delegateQueue: nil); print("queue nil", s3.delegateQueue.maxConcurrentOperationCount); s3.dataTask(with: server.url("/")).resume(); done.wait()
