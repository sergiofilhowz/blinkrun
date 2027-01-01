// with Server
// A protocol of the program's own answers in the place of the net, as tests have it.
final class Fake: URLProtocol, @unchecked Sendable {
    nonisolated(unsafe) static var handler: ((URLRequest) throws -> (HTTPURLResponse, [Data]))?
    nonisolated(unsafe) static var log: [String] = []
    override class func canInit(with request: URLRequest) -> Bool { log.append("canInit(request) \(request.url!.path)"); return request.url!.host == "fake" }
    override class func canInit(with task: URLSessionTask) -> Bool { log.append("canInit(task)"); return super.canInit(with: task) }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { log.append("canonical"); return request }
    override class func requestIsCacheEquivalent(_ a: URLRequest, to b: URLRequest) -> Bool { log.append("equivalent"); return super.requestIsCacheEquivalent(a, to: b) }
    override init(request: URLRequest, cachedResponse: CachedURLResponse?, client: (any URLProtocolClient)?) { Fake.log.append("init \(cachedResponse == nil) \(client != nil)"); super.init(request: request, cachedResponse: cachedResponse, client: client) }
    override func startLoading() {
        Fake.log.append("start \(Thread.isMainThread) \(task != nil)")
        let path = request.url!.path
        if path == "/redirect" {
            let r = HTTPURLResponse(url: request.url!, statusCode: 302, httpVersion: nil, headerFields: ["Location": "http://fake/a"])!
            client?.urlProtocol(self, wasRedirectedTo: URLRequest(url: URL(string: "http://fake/a")!), redirectResponse: r); return
        }
        if path == "/hang" { return }
        do {
            let (r, d) = try Fake.handler!(request)
            client?.urlProtocol(self, didReceive: r, cacheStoragePolicy: .notAllowed)
            for x in d { client?.urlProtocol(self, didLoad: x) }
            client?.urlProtocolDidFinishLoading(self)
        } catch { client?.urlProtocol(self, didFailWithError: error) }
    }
    override func stopLoading() { Fake.log.append("stop") }
}
struct Mine: Error, LocalizedError { var errorDescription: String? { "mine" } }
let c = URLSessionConfiguration.ephemeral
print(c.protocolClasses?.count ?? -1)
c.protocolClasses = [Fake.self]
let s = URLSession(configuration: c)
func bodyOf(_ r: URLRequest) -> String {
    guard let i = r.httpBodyStream else { return "no stream \(r.httpBody?.count ?? -1)" }
    i.open(); defer { i.close() }
    var d = Data(), room = [UInt8](repeating: 0, count: 4)
    while i.hasBytesAvailable { let n = i.read(&room, maxLength: 4); if n <= 0 { break }; d.append(contentsOf: room[..<n]) }
    return "stream " + String(decoding: d, as: UTF8.self)
}
nonisolated(unsafe) var seen = ""
Fake.handler = { r in
    seen = "\(r.httpMethod!) \((r.allHTTPHeaderFields ?? [:]).sorted { $0.key < $1.key }.map { "\($0.key)=\($0.value)" }) \(bodyOf(r))"
    if r.url!.path == "/fail" { throw URLError(.notConnectedToInternet) }
    if r.url!.path == "/mine" { throw Mine() }
    return (HTTPURLResponse(url: r.url!, statusCode: 201, httpVersion: "HTTP/1.1", headerFields: ["Content-Type": "application/json", "X-A": "1"])!, [Data("{\"a\":".utf8), Data("1}".utf8)])
}
func report() { print("  ", seen); print("  ", Fake.log); seen = ""; Fake.log = [] }
func tell(_ e: any Error) { let n = e as NSError; print("  threw", n.domain, n.code, e.localizedDescription, n.userInfo.keys.sorted()) }
func get(_ r: URLRequest, _ s: URLSession = s) async {
    print(r.httpMethod!, r.url!.path)
    do { let (d, h) = try await s.data(for: r); print("  ", String(decoding: d, as: UTF8.self), (h as! HTTPURLResponse).statusCode, (h as! HTTPURLResponse).allHeaderFields.count, h.url!) } catch { tell(error) }
    try? await Task.sleep(nanoseconds: 20_000_000)
    report()
}
let base = URL(string: "http://fake")!
await get(URLRequest(url: base.appendingPathComponent("a")))
var post = URLRequest(url: base.appendingPathComponent("b")); post.httpMethod = "POST"; post.httpBody = Data("the body".utf8); post.setValue("application/json", forHTTPHeaderField: "Content-Type"); await get(post)
await get(URLRequest(url: base.appendingPathComponent("fail"))); await get(URLRequest(url: base.appendingPathComponent("mine"))); await get(URLRequest(url: base.appendingPathComponent("redirect")))
print("upload"); do { var r = post; r.httpBody = nil; let (d, _) = try await s.upload(for: r, from: Data("upped".utf8)); print("  ", d.count) } catch { tell(error) }; report()
print("download"); do { let (u, r) = try await s.download(from: URL(string: "http://fake/d")!); print("  ", try String(contentsOf: u, encoding: .utf8), (r as! HTTPURLResponse).statusCode) } catch { tell(error) }; report()
print("bytes"); do { let (b, r) = try await s.bytes(from: URL(string: "http://fake/d")!); var t = ""; for try await l in b.lines { t += l }; print("  ", t, (r as! HTTPURLResponse).statusCode) } catch { tell(error) }; report()
print("cancel"); let t = Task { try await s.data(from: URL(string: "http://fake/hang")!) }; try await Task.sleep(nanoseconds: 50_000_000); t.cancel(); do { _ = try await t.value } catch { tell(error) }; try await Task.sleep(nanoseconds: 20_000_000); report()
print("late"); var late = URLRequest(url: URL(string: "http://fake/hang")!); late.timeoutInterval = 0.2; await get(late)
print("not ours"); do { _ = try await s.data(from: URL(string: "http://127.0.0.1:1/x")!) } catch { tell(error) }; report()
print("another scheme"); Fake.handler = { r in (HTTPURLResponse(url: r.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!, []) }; await get(URLRequest(url: URL(string: "mine://fake/z")!))
print("registered for all"); print(URLProtocol.registerClass(Fake.self)); await get(URLRequest(url: base.appendingPathComponent("shared")), .shared); URLProtocol.unregisterClass(Fake.self)
var m = URLRequest(url: base); print(URLProtocol.property(forKey: "k", in: m) == nil)
let mm = NSMutableURLRequest(url: base); URLProtocol.setProperty("v", forKey: "k", in: mm); m = mm as URLRequest; print(URLProtocol.property(forKey: "k", in: m) ?? "nil"); URLProtocol.removeProperty(forKey: "k", in: mm); print(URLProtocol.property(forKey: "k", in: mm as URLRequest) == nil)
