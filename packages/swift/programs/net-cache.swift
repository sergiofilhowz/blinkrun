// with Server
// What is kept of what came, for how long, and what each policy makes of it.
let now = Date()
func date(_ from: Double) -> String { let f = DateFormatter(); f.locale = Locale(identifier: "en_US_POSIX"); f.timeZone = TimeZone(identifier: "GMT"); f.dateFormat = "EEE, dd MMM yyyy HH:mm:ss 'GMT'"; return f.string(from: now + from) }
let modified = date(-1000)
let kinds: [String: String] = [
    "fresh": "Cache-Control: max-age=100\r\n", "stale": "Cache-Control: max-age=0\r\n", "nothing": "", "nostore": "Cache-Control: no-store\r\n", "nocache": "Cache-Control: no-cache, max-age=100\r\nETag: \"n\"\r\n", "private": "Cache-Control: private, max-age=100\r\n",
    "etag": "ETag: \"e\"\r\nCache-Control: max-age=0\r\n", "modified": "Last-Modified: \(modified)\r\nCache-Control: max-age=0\r\n", "expires": "Expires: \(date(100))\r\n", "expired": "Expires: \(date(-100))\r\n", "heuristic": "Last-Modified: \(date(-1_000_000))\r\n", "vary": "Vary: X-A\r\nCache-Control: max-age=100\r\n", "varyall": "Vary: *\r\nCache-Control: max-age=100\r\n", "age": "Age: 200\r\nCache-Control: max-age=100\r\n", "must": "Cache-Control: max-age=0, must-revalidate\r\nETag: \"m\"\r\n", "etagonly": "ETag: \"o\"\r\n", "pragma": "Pragma: no-cache\r\nETag: \"p\"\r\n",
]
let server = Server { peer, k in
    var n = 0
    while let r = peer.request() {
        n += 1
        let line = r.head.split(separator: "\r\n")[0].split(separator: " "), path = String(line[1]), name = String(path.split(separator: "/")[0].split(separator: "?")[0]), code = path.split(separator: "/").count > 1 ? String(path.split(separator: "/")[1]) : "200"
        let asked = r.head.components(separatedBy: "\r\n").filter { let l = $0.lowercased(); return l.hasPrefix("if-") || l.hasPrefix("cache-") || l.hasPrefix("pragma") }.map { $0.hasPrefix("If-Modified-Since") && $0.hasSuffix(modified) ? "If-Modified-Since: as said" : $0 }.sorted()
        let same = asked.contains { $0.hasPrefix("If-") }
        if name != "count" { print("    server:", line[0], path, asked) }
        if same { peer.send("HTTP/1.1 304 Not Modified\r\nDate: \(date(0))\r\nX-New: 1\r\n\(kinds[name]!)\r\n") } else { peer.answer(code + " Fine", "Date: \(date(0))\r\nContent-Type: text/plain\r\n\(kinds[name]!)", "\(name) \(n)") }
    }
}
let c = URLSessionConfiguration.default
let cache = URLCache(memoryCapacity: 1 << 20, diskCapacity: 0)
c.urlCache = cache
let s = URLSession(configuration: c)
func get(_ path: String, _ policy: URLRequest.CachePolicy = .useProtocolCachePolicy, _ method: String = "GET", _ fields: [String: String] = [:], in s: URLSession = s) {
    var r = URLRequest(url: server.url(path), cachePolicy: policy); r.httpMethod = method
    for (k, v) in fields { r.setValue(v, forHTTPHeaderField: k) }
    wait { done in s.dataTask(with: r) { d, h, e in
        print("  ", (h as? HTTPURLResponse).map { "\($0.statusCode) X-New=\($0.value(forHTTPHeaderField: "X-New") ?? "nil")" } ?? "nil", d.map { String(decoding: $0, as: UTF8.self) } ?? "nil", (e as NSError?).map { "\($0.code) \($0.localizedDescription)" } ?? "")
        done() }.resume() }
    Thread.sleep(forTimeInterval: 0.03)
}
for name in kinds.keys.sorted() { print(name); get("/" + name); print("   kept", cache.cachedResponse(for: URLRequest(url: server.url("/" + name))) != nil); get("/" + name) }
print("policies")
for (i, p) in [URLRequest.CachePolicy.reloadIgnoringLocalCacheData, .returnCacheDataElseLoad, .returnCacheDataDontLoad, .reloadIgnoringLocalAndRemoteCacheData, .reloadRevalidatingCacheData].enumerated() { for n in ["fresh", "etag", "stale"] { print(i, n); get("/" + n, p) } }
print("not there"); get("/fresh?2", .returnCacheDataDontLoad); get("/fresh?2", .returnCacheDataElseLoad); get("/fresh?2", .returnCacheDataDontLoad)
print("other methods"); get("/fresh?3", .useProtocolCachePolicy, "HEAD"); get("/fresh?3"); get("/fresh?3", .useProtocolCachePolicy, "HEAD"); get("/fresh?3", .useProtocolCachePolicy, "POST"); get("/fresh?3"); get("/fresh?3", .useProtocolCachePolicy, "DELETE"); get("/fresh?3")
print("codes"); for k in [203, 204, 206, 300, 301, 404, 410, 500, 503] { print(k); get("/fresh/\(k)"); get("/fresh/\(k)") }
print("own headers"); get("/fresh", .useProtocolCachePolicy, "GET", ["Range": "bytes=0-1"]); get("/fresh", .useProtocolCachePolicy, "GET", ["If-None-Match": "\"z\""]); get("/fresh", .useProtocolCachePolicy, "GET", ["Cache-Control": "no-cache"]); get("/vary", .useProtocolCachePolicy, "GET", ["X-A": "1"]); get("/vary", .useProtocolCachePolicy, "GET", ["X-A": "1"]); get("/vary", .useProtocolCachePolicy, "GET", ["Authorization": "x"])
print("by hand")
let r = URLRequest(url: URL(string: "http://127.0.0.1/hand")!), answer = HTTPURLResponse(url: r.url!, statusCode: 200, httpVersion: "HTTP/1.1", headerFields: ["Cache-Control": "max-age=60"])!
let own = URLCache(memoryCapacity: 100_000, diskCapacity: 0)
print(own.cachedResponse(for: r) == nil, own.currentMemoryUsage, own.memoryCapacity, own.diskCapacity, own.currentDiskUsage)
own.storeCachedResponse(CachedURLResponse(response: answer, data: Data("hand".utf8), userInfo: ["a": 1], storagePolicy: .allowedInMemoryOnly), for: r)
let k = own.cachedResponse(for: r); print(k.map { "\($0.data.count) \($0.userInfo ?? [:]) \($0.storagePolicy.rawValue) \(($0.response as! HTTPURLResponse).statusCode)" } ?? "nil")
own.removeCachedResponse(for: r); print(own.cachedResponse(for: r) == nil)
own.storeCachedResponse(CachedURLResponse(response: answer, data: Data(count: 90_000)), for: r); print("too large", own.cachedResponse(for: r) == nil)
own.storeCachedResponse(CachedURLResponse(response: answer, data: Data(count: 3000)), for: r); print("small", own.cachedResponse(for: r) == nil)
own.removeAllCachedResponses(); print(own.cachedResponse(for: r) == nil)
let shared = URLCache.shared; print(shared.memoryCapacity, shared.diskCapacity)
print(URLSessionConfiguration.default.urlCache === URLCache.shared, URLSessionConfiguration.ephemeral.urlCache.map { "\($0.memoryCapacity) \($0.diskCapacity)" } ?? "nil", URLSessionConfiguration.background(withIdentifier: "x").urlCache == nil)
print("without a cache"); let c2 = URLSessionConfiguration.default; c2.urlCache = nil; let s2 = URLSession(configuration: c2); get("/fresh", in: s2); get("/fresh", in: s2)
