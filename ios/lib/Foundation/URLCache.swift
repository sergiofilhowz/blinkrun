// What came once and may be given again: in memory, and in files when there is to be room on the disk.

open class CachedURLResponse: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    public let response: URLResponse, data: Data, userInfo: [AnyHashable: Any]?, storagePolicy: URLCache.StoragePolicy
    public init(response: URLResponse, data: Data) { (self.response, self.data, userInfo, storagePolicy) = (response, data, nil, .allowed) }
    public init(response: URLResponse, data: Data, userInfo: [AnyHashable: Any]? = nil, storagePolicy: URLCache.StoragePolicy) { (self.response, self.data, self.userInfo, self.storagePolicy) = (response, data, userInfo, storagePolicy) }
    open func copy(with zone: NSZone? = nil) -> Any { self }
    open override func isEqual(_ o: Any?) -> Bool { (o as? CachedURLResponse).map { $0 === self || $0.response.isEqual(response) && $0.data == data && $0.storagePolicy == storagePolicy } ?? false }
    open override var hash: Int { response.hash }
    open class var supportsSecureCoding: Bool { true }
    open func encode(with c: NSCoder) {
        c.encode(response, forKey: "response"); c.encode(data, forKey: "data"); c.encode(Int(storagePolicy.rawValue), forKey: "policy")
        if let userInfo { c.encode(userInfo, forKey: "info") }
    }
    public required init?(coder c: NSCoder) {
        guard let r = c.decodeObject(of: [URLResponse.self, HTTPURLResponse.self], forKey: "response") as? URLResponse, let d = c.decodeObject(of: NSData.self, forKey: "data") else { return nil }
        (response, data, storagePolicy) = (r, d as Data, URLCache.StoragePolicy(rawValue: UInt(c.decodeInteger(forKey: "policy"))) ?? .allowed)
        userInfo = c.containsValue(forKey: "info") ? c.decodeObject(of: [NSDictionary.self, NSString.self, NSNumber.self, NSData.self, NSDate.self, NSURL.self], forKey: "info") as? [AnyHashable: Any] : nil
    }
}

open class URLCache: NSObject, @unchecked Sendable {
    @_foreign("NSURLCacheStoragePolicy") public enum StoragePolicy: UInt, Sendable { case allowed, allowedInMemoryOnly, notAllowed }
    /// An answer, when it came, and what of the request it depends on.
    struct Entry { var held: CachedURLResponse, came: Double, varies: [String: String], used = 0 }

    nonisolated(unsafe) public static var shared = URLCache(memoryCapacity: 512_000, diskCapacity: 20_000_000)
    open var memoryCapacity: Int { didSet { shrink() } }
    open var diskCapacity: Int { didSet { shrinkDisk() } }
    private var all: [String: Entry] = [:], size = 0, clock = 0
    private let folder: String?
    /// How much there is on the disk; nobody has looked before the first time that something is written.
    private var onDisk: Int?
    public init(memoryCapacity m: Int, diskCapacity d: Int, diskPath: String? = nil) { (memoryCapacity, diskCapacity, folder) = (m, d, diskPath.map { $0.hasPrefix("/") ? $0 : URLCache.home + "/" + $0 }); super.init() }
    public convenience init(memoryCapacity m: Int = 512_000, diskCapacity d: Int = 20_000_000, directory: URL? = nil) { self.init(memoryCapacity: m, diskCapacity: d, diskPath: directory?.path) }
    private static let home: String = { let f = NSSearchPathForDirectoriesInDomains(.cachesDirectory, .userDomainMask, true).first ?? NSTemporaryDirectory(); return f + "/" + (Bundle.main.bundleIdentifier ?? ProcessInfo.processInfo.processName) }()
    private var path: String { (folder ?? URLCache.home) + "/fsCachedData" }

    open var currentMemoryUsage: Int { size }
    open var currentDiskUsage: Int { diskCapacity > 0 ? files().reduce(0) { $0 + $1.1 } : 0 }

    /// The names of scheme and host are the same in any letters; all else counts.
    private static func key(_ r: URLRequest) -> String { (r.url?.scheme?.lowercased() ?? "") + "://" + (r.url?.host()?.lowercased() ?? "") + (r.url?.port.map { ":\($0)" } ?? "") + (r.url.map { let t = $0.absoluteString; return t.range(of: "://").map { String(t[$0.upperBound...].drop { $0 != "/" && $0 != "?" && $0 != "#" }) } ?? t } ?? "") }
    open func cachedResponse(for r: URLRequest) -> CachedURLResponse? { entry(r)?.held }
    func entry(_ r: URLRequest) -> Entry? {
        let k = URLCache.key(r)
        clock += 1
        if all[k] != nil { all[k]!.used = clock; return all[k] }
        guard diskCapacity > 0, let e = read(k) else { return nil }
        hold(k, e)
        return e
    }
    open func storeCachedResponse(_ c: CachedURLResponse, for r: URLRequest) { store(c, r) }
    func store(_ c: CachedURLResponse, _ r: URLRequest) {
        guard c.storagePolicy != .notAllowed else { return }
        var varies: [String: String] = [:]
        for name in ((c.response as? HTTPURLResponse)?.value(forHTTPHeaderField: "Vary") ?? "").split(separator: ",") { let n = name.trimmingCharacters(in: .whitespaces).lowercased(); varies[n] = r.value(forHTTPHeaderField: n) ?? "" }
        let e = Entry(held: c, came: Date().timeIntervalSinceReferenceDate, varies: varies), k = URLCache.key(r)
        remove(k)
        hold(k, e)
        if c.storagePolicy == .allowed, diskCapacity > 0, c.data.count + 512 <= diskCapacity / 20 { write(k, e) }
    }
    /// None may take more than a twentieth of the room.
    private func hold(_ k: String, _ e: Entry) {
        guard e.held.data.count + 512 <= memoryCapacity / 20 else { return }
        clock += 1
        size += e.held.data.count
        all[k] = e
        all[k]!.used = clock
        shrink()
    }
    private func shrink() { while size > memoryCapacity, let old = all.min(by: { $0.value.used < $1.value.used }) { size -= old.value.held.data.count; all[old.key] = nil } }
    private func remove(_ k: String) {
        if let e = all.removeValue(forKey: k) { size -= e.held.data.count }
        if diskCapacity > 0 { let f = file(k), s = _native_stat(f, true); if !s.isEmpty { _ = _native_unlink(f); if onDisk != nil { onDisk! -= s[1] } } }
    }
    open func removeCachedResponse(for r: URLRequest) { remove(URLCache.key(r)) }
    open func removeAllCachedResponses() { (all, size) = ([:], 0); if diskCapacity > 0 { for f in files() { _ = _native_unlink(path + "/" + f.0) }; onDisk = 0 } }
    open func removeCachedResponses(since d: Date) {
        for (k, e) in all where e.came >= d.timeIntervalSinceReferenceDate { remove(k) }
        if diskCapacity > 0 { for f in files() where Double(f.2) / 1e9 - Date.timeIntervalBetween1970AndReferenceDate >= d.timeIntervalSinceReferenceDate { _ = _native_unlink(path + "/" + f.0) }; onDisk = nil }
    }
    open func storeCachedResponse(_ c: CachedURLResponse, for t: URLSessionDataTask) { if let r = t.currentRequest { storeCachedResponse(c, for: r) } }
    open func getCachedResponse(for t: URLSessionDataTask, completionHandler h: @escaping (CachedURLResponse?) -> Void) { h(t.currentRequest.flatMap { cachedResponse(for: $0) }) }
    open func removeCachedResponse(for t: URLSessionDataTask) { if let r = t.currentRequest { removeCachedResponse(for: r) } }

    // MARK: On the disk: a file for each, a line that says what it is before its bytes

    private func file(_ k: String) -> String { path + "/" + _digest(3, Array(k.utf8)).prefix(16).map { String($0 >> 4, radix: 16) + String($0 & 15, radix: 16) }.joined() }
    /// Their names, sizes and when they were written
    private func files() -> [(String, Int, Int)] { _native_list(path).compactMap { n in let s = _native_stat(path + "/" + n, true); return s.isEmpty ? nil : (n, s[1], s[12] * 1_000_000_000 + s[13]) } }
    private func write(_ k: String, _ e: Entry) {
        let r = e.held.response, h = r as? HTTPURLResponse
        let head: [String: Any] = ["key": k, "url": r.url?.absoluteString ?? "", "came": e.came, "varies": e.varies, "type": r.mimeType ?? "", "encoding": r.textEncodingName ?? "", "length": r.expectedContentLength, "code": h?.statusCode ?? 0, "version": h?.version ?? "", "fields": h?.fields.map { [$0.0, $0.1] } ?? []]
        guard let line = try? JSONSerialization.data(withJSONObject: head) else { return }
        if _native_stat(path, true).isEmpty { try? FileManager.default.createDirectory(atPath: path, withIntermediateDirectories: true) }
        if onDisk == nil { onDisk = files().reduce(0) { $0 + $1.1 } }
        let all = line + [10] + e.held.data
        if (try? all.write(to: URL(fileURLWithPath: file(k)))) != nil { onDisk! += all.count; shrinkDisk() }
    }
    private func read(_ k: String) -> Entry? {
        let f = file(k)
        guard _native_access(f, 0) == 0, let d = try? Data(contentsOf: URL(fileURLWithPath: f)), let end = d.firstIndex(of: 10), let h = (try? JSONSerialization.jsonObject(with: d[..<end])) as? [String: Any], h["key"] as? String == k, let url = URL(string: h["url"] as? String ?? "") else { return nil }
        let code = h["code"] as? Int ?? 0, type = h["type"] as? String ?? "", encoding = h["encoding"] as? String ?? "", length = h["length"] as? Int ?? -1
        let r = code == 0 ? URLResponse(url: url, mimeType: type, expectedContentLength: length, textEncodingName: nil) : HTTPURLResponse(url, code, h["version"] as? String ?? "", ((h["fields"] as? [[String]]) ?? []).map { ($0[0], $0[1]) })
        (r.mimeType, r.textEncodingName, r.expectedContentLength) = (type.isEmpty ? nil : type, encoding.isEmpty ? nil : encoding, Int64(length))
        return Entry(held: CachedURLResponse(response: r, data: d.subdata(in: end + 1..<d.endIndex)), came: h["came"] as? Double ?? 0, varies: h["varies"] as? [String: String] ?? [:])
    }
    /// The oldest go first.
    private func shrinkDisk() {
        guard let n = onDisk, n > diskCapacity else { return }
        var left = n
        for f in files().sorted(by: { $0.2 < $1.2 }) { if left <= diskCapacity * 3 / 4 { break }; _ = _native_unlink(path + "/" + f.0); left -= f.1 }
        onDisk = left
    }
}

// MARK: What may be given again (RFC 9111, and what Apple's makes of it)

extension HTTPURLResponse {
    private func told(_ name: String) -> [String: String] {
        var out: [String: String] = [:]
        for p in (value(forHTTPHeaderField: name) ?? "").split(separator: ",") { let kv = p.split(separator: "=", maxSplits: 1).map { $0.trimmingCharacters(in: CharacterSet(charactersIn: " \"\t")) }; if let k = kv.first { out[k.lowercased()] = kv.count > 1 ? kv[1] : "" } }
        return out
    }
    private func date(_ name: String) -> Double? { value(forHTTPHeaderField: name).flatMap(HTTPCookie.date)?.timeIntervalSinceReferenceDate }
    /// Whether it is kept at all
    func mayBeKept(_ method: String) -> Bool { [200, 203, 301, 308, 404, 410].contains(statusCode) && (statusCode / 100 != 3 || value(forHTTPHeaderField: "Location") != nil) && method != "HEAD" && method != "PUT" && told("Cache-Control")["no-store"] == nil }
    /// Whether it is as good as new, for a request that says nothing against it
    func isFresh(_ came: Double) -> Bool {
        let c = told("Cache-Control")
        if c["no-cache"] != nil || value(forHTTPHeaderField: "Vary")?.trimmingCharacters(in: .whitespaces) == "*" || c.isEmpty && (value(forHTTPHeaderField: "Pragma")?.lowercased().contains("no-cache") ?? false) { return false }
        let now = Date().timeIntervalSinceReferenceDate, said = date("Date") ?? came
        let age = max(max(0, came - said), Double(value(forHTTPHeaderField: "Age") ?? "") ?? 0) + now - came
        if let m = c["max-age"].flatMap({ Double($0) }) { return age < m }
        if value(forHTTPHeaderField: "Expires") != nil { return (date("Expires") ?? 0) - said > age }
        return date("Last-Modified").map { age < (said - $0) / 10 } ?? false
    }
    /// What the server is asked with, whether it has something newer
    var questions: [(String, String)] {
        if let e = value(forHTTPHeaderField: "Etag") { return [("If-None-Match", e)] + (value(forHTTPHeaderField: "Last-Modified").map { [("If-Modified-Since", $0)] } ?? []) }
        return value(forHTTPHeaderField: "Last-Modified").map { [("If-Modified-Since", $0)] } ?? []
    }
    /// With what a 304 says newly
    func renewed(_ by: HTTPURLResponse) -> HTTPURLResponse {
        var all = fields
        for (k, v) in by.fields where !["content-length", "content-encoding", "transfer-encoding", "content-range"].contains(k.lowercased()) { let l = k.lowercased(); all.removeAll { $0.0.lowercased() == l }; all.append((k, v)) }
        let r = HTTPURLResponse(url!, statusCode, version ?? "HTTP/1.1", all)
        (r.mimeType, r.textEncodingName, r.expectedContentLength) = (mimeType, textEncodingName, expectedContentLength)
        return r
    }
}
