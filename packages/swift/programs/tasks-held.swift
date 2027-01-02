// with Server
// A session has its tasks from when they are made, also those that nobody resumes: a `weak` variable is enough for them, and they are cancelled with it.
let server = Server { peer, _ in while peer.request() != nil { peer.answer("200 OK", "", "hi") } }
final class Hears: NSObject, URLSessionDataDelegate, @unchecked Sendable {
    let over = DispatchSemaphore(value: 0)
    func urlSession(_ s: URLSession, task t: URLSessionTask, didCompleteWithError e: (any Error)?) { print("ended", t.taskIdentifier, (e as? URLError)?.code.rawValue ?? 0) }
    func urlSession(_ s: URLSession, didBecomeInvalidWithError e: (any Error)?) { print("invalid"); over.signal() }
}
let h = Hears(), s = URLSession(configuration: .ephemeral, delegate: h, delegateQueue: nil)
weak var a: URLSessionTask?, b: URLSessionTask?
autoreleasepool { a = s.dataTask(with: server.url("/a")); b = s.downloadTask(with: server.url("/b")) }
print(a?.state == .suspended, b?.state == .suspended)
let c = s.dataTask(with: server.url("/c"))
s.invalidateAndCancel()
print([.canceling, .completed].contains(a?.state), [.canceling, .completed].contains(c.state))
h.over.wait()
print(c.state == .completed, (c.error as? URLError)?.code == .cancelled)

/// What asks another session for the same, and holds its task by nothing but a `weak` variable
final class Forward: URLProtocol, URLSessionDataDelegate {
    lazy var inner = URLSession(configuration: .ephemeral, delegate: self, delegateQueue: nil)
    weak var active: URLSessionTask?
    override class func canInit(with r: URLRequest) -> Bool { URLProtocol.property(forKey: "x", in: r) == nil }
    override class func canonicalRequest(for r: URLRequest) -> URLRequest { r }
    override func startLoading() {
        let r = (request as NSURLRequest).mutableCopy() as! NSMutableURLRequest
        URLProtocol.setProperty(true, forKey: "x", in: r)
        active = inner.dataTask(with: r as URLRequest)
        active?.resume()
    }
    override func stopLoading() { active?.cancel() }
    func urlSession(_ s: URLSession, dataTask: URLSessionDataTask, didReceive r: URLResponse) async -> URLSession.ResponseDisposition { client?.urlProtocol(self, didReceive: r, cacheStoragePolicy: .notAllowed); return .allow }
    func urlSession(_ s: URLSession, dataTask: URLSessionDataTask, didReceive d: Data) { client?.urlProtocol(self, didLoad: d) }
    func urlSession(_ s: URLSession, task: URLSessionTask, didCompleteWithError e: (any Error)?) { client?.urlProtocolDidFinishLoading(self) }
}
let own = URLSessionConfiguration.ephemeral
own.protocolClasses = [Forward.self]
wait { done in URLSession(configuration: own).dataTask(with: server.url("/d")) { d, r, e in print(d?.count ?? -1, (r as? HTTPURLResponse)?.statusCode ?? 0, e == nil); done() }.resume() }
