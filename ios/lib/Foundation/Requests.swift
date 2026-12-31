// What is asked of a server and what it answers, as values. What sends them is with the runtime.

open class NSURLRequest: NSObject, NSCopying, NSMutableCopying, @unchecked Sendable {
    public enum CachePolicy: UInt, Sendable { case useProtocolCachePolicy, reloadIgnoringLocalCacheData, returnCacheDataElseLoad, returnCacheDataDontLoad, reloadIgnoringLocalAndRemoteCacheData, reloadRevalidatingCacheData; public static let reloadIgnoringCacheData = Self.reloadIgnoringLocalCacheData }
    public enum NetworkServiceType: UInt, Sendable { case `default` = 0, voip, video, background, voice, responsiveData = 6, avStreaming = 8, responsiveAV, callSignaling = 11 }
    public enum Attribution: UInt, Sendable { case developer, user }
    fileprivate(set) var held: URLRequest
    init(_ r: URLRequest) { held = r; super.init() }
    public convenience init(url: URL, cachePolicy: CachePolicy = .useProtocolCachePolicy, timeoutInterval: TimeInterval = 60) { self.init(URLRequest(url: url, cachePolicy: cachePolicy, timeoutInterval: timeoutInterval)) }
    open func copy(with zone: NSZone? = nil) -> Any { NSURLRequest(held) }
    open func mutableCopy(with zone: NSZone? = nil) -> Any { NSMutableURLRequest(held) }
    open override func isEqual(_ o: Any?) -> Bool { (o as? NSURLRequest).map { $0.held == held } ?? false }
    open override var hash: Int { held.hashValue }
    open var url: URL? { held.url }
    open var cachePolicy: CachePolicy { held.cachePolicy }
    open var timeoutInterval: TimeInterval { held.timeoutInterval }
    open var httpMethod: String? { held.httpMethod }
    open var allHTTPHeaderFields: [String: String]? { held.allHTTPHeaderFields }
    open var httpBody: Data? { held.httpBody }
    open func value(forHTTPHeaderField f: String) -> String? { held.value(forHTTPHeaderField: f) }
}
open class NSMutableURLRequest: NSURLRequest, @unchecked Sendable {
    open override var url: URL? { get { held.url } set { held.url = newValue } }
    open override var cachePolicy: CachePolicy { get { held.cachePolicy } set { held.cachePolicy = newValue } }
    open override var timeoutInterval: TimeInterval { get { held.timeoutInterval } set { held.timeoutInterval = newValue } }
    open override var httpMethod: String? { get { held.httpMethod } set { held.httpMethod = newValue } }
    open override var allHTTPHeaderFields: [String: String]? { get { held.allHTTPHeaderFields } set { held.allHTTPHeaderFields = newValue } }
    open override var httpBody: Data? { get { held.httpBody } set { held.httpBody = newValue } }
    open func setValue(_ v: String?, forHTTPHeaderField f: String) { held.setValue(v, forHTTPHeaderField: f) }
    open func addValue(_ v: String, forHTTPHeaderField f: String) { held.addValue(v, forHTTPHeaderField: f) }
}
public struct URLRequest: Hashable, Sendable, CustomStringConvertible, CustomDebugStringConvertible {
    public typealias CachePolicy = NSURLRequest.CachePolicy
    public typealias NetworkServiceType = NSURLRequest.NetworkServiceType
    public typealias Attribution = NSURLRequest.Attribution
    public var url: URL?, cachePolicy: CachePolicy, timeoutInterval: TimeInterval
    public var mainDocumentURL: URL?, httpBody: Data?, networkServiceType = NetworkServiceType.default, attribution = Attribution.developer
    public var allowsCellularAccess = true, allowsExpensiveNetworkAccess = true, allowsConstrainedNetworkAccess = true, assumesHTTP3Capable = false, requiresDNSSECValidation = false, httpShouldHandleCookies = true, httpShouldUsePipelining = false
    private var method = "GET", fields: [String: String]?

    public init(url: URL, cachePolicy: CachePolicy = .useProtocolCachePolicy, timeoutInterval: TimeInterval = 60) { (self.url, self.cachePolicy, self.timeoutInterval) = (url, cachePolicy, timeoutInterval) }
    /// The known ones are said in capitals, however they are written.
    public var httpMethod: String? { get { method } set { let m = newValue ?? "GET", u = m.uppercased(); method = ["GET", "HEAD", "POST", "PUT", "DELETE", "CONNECT", "OPTIONS", "TRACE", "PATCH"].contains(u) ? u : m } }
    public var allHTTPHeaderFields: [String: String]? { get { fields } set { fields = nil; for (k, v) in (newValue ?? [:]).sorted(by: { $0.key < $1.key }) { setValue(v, forHTTPHeaderField: k) } } }
    private func key(_ f: String) -> String { let l = f.lowercased(); return fields?.keys.first { $0.lowercased() == l } ?? f }
    public func value(forHTTPHeaderField f: String) -> String? { fields?[key(f)] }
    public mutating func setValue(_ v: String?, forHTTPHeaderField f: String) { if v == nil, fields == nil { return }; if fields == nil { fields = [:] }; fields![key(f)] = nil; if let v { fields![f] = v } }
    public mutating func addValue(_ v: String, forHTTPHeaderField f: String) { setValue(value(forHTTPHeaderField: f).map { $0 + "," + v } ?? v, forHTTPHeaderField: f) }
    public static func == (a: Self, b: Self) -> Bool { a.url == b.url && a.method == b.method && a.fields == b.fields && a.httpBody == b.httpBody && a.cachePolicy == b.cachePolicy && a.timeoutInterval == b.timeoutInterval && a.mainDocumentURL == b.mainDocumentURL && a.httpShouldHandleCookies == b.httpShouldHandleCookies && a.networkServiceType == b.networkServiceType }
    public func hash(into h: inout Hasher) { h.combine(url); h.combine(method) }
    public var description: String { url?.description ?? "url: nil" }
    public var debugDescription: String { description }
}

open class URLResponse: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    open private(set) var url: URL?, mimeType: String?, expectedContentLength: Int64, textEncodingName: String?
    public init(url: URL, mimeType: String?, expectedContentLength n: Int, textEncodingName e: String?) { (self.url, self.mimeType, expectedContentLength, textEncodingName) = (url, mimeType, Int64(n), e) }
    public required init?(coder c: NSCoder) { (url, mimeType, expectedContentLength, textEncodingName) = ((c.decodeObject(forKey: "NS.url") as? URL), c.decodeObject(forKey: "NS.mimeType") as? String, c.decodeInt64(forKey: "NS.expectedContentLength"), c.decodeObject(forKey: "NS.textEncodingName") as? String) }
    open func encode(with c: NSCoder) { c.encode(url, forKey: "NS.url"); c.encode(mimeType, forKey: "NS.mimeType"); c.encode(expectedContentLength, forKey: "NS.expectedContentLength"); c.encode(textEncodingName, forKey: "NS.textEncodingName") }
    open class var supportsSecureCoding: Bool { true }
    open func copy(with zone: NSZone? = nil) -> Any { self }
    open override func isEqual(_ o: Any?) -> Bool { (o as? URLResponse).map { $0 === self || $0.url == url && $0.mimeType == mimeType && $0.expectedContentLength == expectedContentLength && $0.textEncodingName == textEncodingName } ?? false }
    open override var hash: Int { url.hashValue }
    fileprivate static func name(_ url: URL?, _ type: String?) -> String {
        let last = url?.lastPathComponent ?? "", ext = ["text/html": "html", "text/plain": "txt", "application/json": "json", "image/png": "png", "image/jpeg": "jpg", "image/gif": "gif", "application/pdf": "pdf", "application/zip": "zip", "text/css": "css", "text/xml": "xml"][type ?? ""]
        let n = last.isEmpty || last == "/" ? url?.host() ?? "unknown" : last
        return n.contains(".") && !last.isEmpty && last != "/" || ext == nil ? n : n + "." + ext!
    }
    open var suggestedFilename: String? { URLResponse.name(url, mimeType) }
    open override var description: String { "\(super.description) { URL: \(url?.absoluteString ?? "(null)") }" }
}
open class HTTPURLResponse: URLResponse, @unchecked Sendable {
    public let statusCode: Int
    private let fields: [(String, String)], version: String?
    /// A header's parts, as `attachment; filename="x"` has them.
    private static func part(_ s: String, _ name: String) -> String? {
        for p in s.split(separator: ";").dropFirst() { let kv = p.split(separator: "=", maxSplits: 1).map { $0.trimmingCharacters(in: .whitespaces) }; if kv.count == 2, kv[0].lowercased() == name { return kv[1].trimmingCharacters(in: CharacterSet(charactersIn: "\"")) } }
        return nil
    }
    public init?(url: URL, statusCode: Int, httpVersion: String?, headerFields: [String: String]?) {
        self.statusCode = statusCode; version = httpVersion
        fields = (headerFields ?? [:]).sorted { $0.key < $1.key }.map { ($0.key, $0.value) }
        func has(_ n: String) -> String? { headerFields?.first { $0.key.lowercased() == n }?.value }
        let type = has("content-type"), encoded = has("content-encoding").map { $0 != "identity" } ?? false
        super.init(url: url, mimeType: type.map { $0.prefix { $0 != ";" }.trimmingCharacters(in: .whitespaces).lowercased() }, expectedContentLength: encoded ? -1 : has("content-length").flatMap { Int($0) } ?? -1, textEncodingName: type.flatMap { HTTPURLResponse.part($0, "charset") })
    }
    public required init?(coder c: NSCoder) { statusCode = c.decodeInteger(forKey: "NS.statusCode"); version = nil; fields = ((c.decodeObject(forKey: "NS.allHeaderFields") as? [String: String]) ?? [:]).map { ($0.key, $0.value) }; super.init(coder: c) }
    open override func encode(with c: NSCoder) { super.encode(with: c); c.encode(statusCode, forKey: "NS.statusCode"); c.encode(Dictionary(fields, uniquingKeysWith: { $1 }), forKey: "NS.allHeaderFields") }
    /// Names as they are most often written: `content-type` is `Content-Type`.
    open var allHeaderFields: [AnyHashable: Any] {
        let known: Set = ["content-type", "content-length", "content-encoding", "content-disposition", "content-language", "content-location", "content-range", "cache-control", "etag", "last-modified", "location", "set-cookie", "server", "date", "expires", "age", "accept-ranges", "transfer-encoding", "connection", "vary", "www-authenticate", "retry-after", "keep-alive", "pragma", "via"]
        return Dictionary(fields.map { k, v in (AnyHashable(known.contains(k.lowercased()) ? k.lowercased() == "etag" ? "Etag" : k.lowercased() == "www-authenticate" ? "Www-Authenticate" : k.split(separator: "-").map { $0.prefix(1).uppercased() + $0.dropFirst().lowercased() }.joined(separator: "-") : k), v as Any) }, uniquingKeysWith: { $1 })
    }
    open func value(forHTTPHeaderField f: String) -> String? { let l = f.lowercased(); return fields.first { $0.0.lowercased() == l }?.1 }
    open override var suggestedFilename: String? { value(forHTTPHeaderField: "Content-Disposition").flatMap { HTTPURLResponse.part($0, "filename") }.map { Paths.last($0) } ?? super.suggestedFilename }
    open override var description: String { "<NSHTTPURLResponse: \(ObjectBox.at(self))> { URL: \(url?.absoluteString ?? "(null)") } { Status Code: \(statusCode), Headers {\n\(fields.map { "    \"\($0.0)\" =     (\n        \"\($0.1)\"\n    );\n" }.joined())} }" }
    open class func localizedString(forStatusCode n: Int) -> String {
        [100: "continue", 101: "switching protocols", 200: "no error", 201: "created", 202: "accepted", 203: "non-authoritative information", 204: "no content", 205: "reset content", 206: "partial content", 300: "multiple choices", 301: "moved permanently", 302: "found", 303: "see other", 304: "not modified", 305: "needs proxy", 307: "temporarily redirected", 308: "redirected", 400: "bad request", 401: "unauthorized", 402: "payment required", 403: "forbidden", 404: "not found", 405: "method not allowed", 406: "unacceptable", 407: "proxy authentication required", 408: "request timed out", 409: "conflict", 410: "no longer exists", 411: "length required", 412: "precondition failed", 413: "request too large", 414: "requested URL too long", 415: "unsupported media type", 416: "requested range not satisfiable", 417: "expectation failed", 500: "internal server error", 501: "unimplemented", 502: "bad gateway", 503: "service unavailable", 504: "gateway timed out", 505: "unsupported version"][n] ?? (n < 200 ? "informational" : n < 300 ? "success" : n < 400 ? "redirected" : n < 500 ? "client error" : "server error")
    }
}

// MARK: Cookies

public struct HTTPCookiePropertyKey: RawRepresentable, Hashable, Sendable {
    public let rawValue: String
    public init(_ s: String) { rawValue = s }
    public init(rawValue s: String) { rawValue = s }
    public static let name = Self("Name"), value = Self("Value"), originURL = Self("OriginURL"), version = Self("Version"), domain = Self("Domain"), path = Self("Path"), secure = Self("Secure"), expires = Self("Expires"), comment = Self("Comment"), commentURL = Self("CommentURL"), discard = Self("Discard"), maximumAge = Self("Max-Age"), port = Self("Port"), sameSitePolicy = Self("SameSite"), setByJavaScript = Self("SetByJavaScript")
}
public struct HTTPCookieStringPolicy: RawRepresentable, Hashable, Sendable { public let rawValue: String; public init(rawValue s: String) { rawValue = s }; public static let sameSiteLax = Self(rawValue: "lax"), sameSiteStrict = Self(rawValue: "strict") }
open class HTTPCookie: NSObject, @unchecked Sendable {
    public enum AcceptPolicy: UInt, Sendable { case always, never, onlyFromMainDocumentDomain }
    public let name: String, value: String, domain: String, path: String, version: Int, expiresDate: Date?, isSecure: Bool, isHTTPOnly: Bool, isSessionOnly: Bool, comment: String?, commentURL: URL?, portList: [NSNumber]?, sameSitePolicy: HTTPCookieStringPolicy?
    private let all: [HTTPCookiePropertyKey: Any]
    public init?(properties p: [HTTPCookiePropertyKey: Any]) {
        func text(_ k: HTTPCookiePropertyKey) -> String? { (p[k] as? String) ?? (p[k] as? NSString).map { String($0) } }
        func yes(_ k: HTTPCookiePropertyKey) -> Bool { if let b = p[k] as? Bool { return b }; return text(k).map { $0.uppercased() == "TRUE" || $0.uppercased() == "YES" } ?? false }
        guard let name = text(.name), let value = text(.value), let path = text(.path), let host = text(.domain) ?? ((p[.originURL] as? URL) ?? text(.originURL).flatMap { URL(string: $0) })?.host() else { return nil }
        (self.name, self.value, self.path, domain) = (name, value, path, host.lowercased())
        version = text(.version).flatMap { Int($0) } ?? (p[.version] as? Int) ?? 0
        let age = text(.maximumAge).flatMap { Double($0) }
        let until = age.map { Date() + $0 } ?? (p[.expires] as? Date) ?? text(.expires).flatMap(HTTPCookie.date)
        expiresDate = until; isSessionOnly = until == nil || yes(.discard)
        isSecure = yes(.secure); isHTTPOnly = p[HTTPCookiePropertyKey("HttpOnly")].map { !("\($0)".uppercased() == "FALSE") } ?? false
        comment = text(.comment); commentURL = (p[.commentURL] as? URL) ?? text(.commentURL).flatMap { URL(string: $0) }
        portList = text(.port).map { $0.split(separator: ",").compactMap { Int($0) }.map { NSNumber(value: $0) } }
        sameSitePolicy = text(.sameSitePolicy).map { HTTPCookieStringPolicy(rawValue: $0.lowercased()) }
        all = p
    }
    open var properties: [HTTPCookiePropertyKey: Any]? { all }
    static func date(_ s: String) -> Date? {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = .gmt
        for f in ["EEE, dd MMM yyyy HH:mm:ss z", "EEE, dd-MMM-yyyy HH:mm:ss z", "EEEE, dd-MMM-yy HH:mm:ss z", "EEE MMM d HH:mm:ss yyyy"] { if let d = DatePattern.held(f).read(s, c, Locale(identifier: "en_US_POSIX")) { return d } }
        return nil
    }
    open class func cookies(withResponseHeaderFields h: [String: String], for url: URL) -> [HTTPCookie] {
        guard let all = h.first(where: { $0.key.lowercased() == "set-cookie" })?.value else { return [] }
        // Several come with commas between them, which a date has too: one starts only before a name and its `=`.
        var parts: [String] = []
        for p in all.split(separator: ",", omittingEmptySubsequences: false) {
            let name = p.prefix { $0 != "=" && $0 != ";" }
            if !parts.isEmpty, name.count == p.count || !p.dropFirst(name.count).hasPrefix("=") || name.trimmingCharacters(in: .whitespaces).contains(" ") { parts[parts.count - 1] += "," + p } else { parts.append(String(p)) }
        }
        return parts.compactMap { one in
            var d: [HTTPCookiePropertyKey: Any] = [.originURL: url, .path: "/"]
            for (i, s) in one.split(separator: ";").enumerated() {
                let kv = s.split(separator: "=", maxSplits: 1, omittingEmptySubsequences: false).map { $0.trimmingCharacters(in: .whitespaces) }, v = kv.count > 1 ? kv[1] : "TRUE"
                if i == 0 { guard kv.count > 1, !kv[0].isEmpty else { return nil }; d[.name] = kv[0]; d[.value] = v; continue }
                switch kv[0].lowercased() {
                case "domain": d[.domain] = v.hasPrefix(".") ? v : "." + v
                case "path": d[.path] = v.hasPrefix("/") ? v : "/"
                case "expires": d[.expires] = HTTPCookie.date(v)
                case "max-age": d[.maximumAge] = v
                case "secure": d[.secure] = "TRUE"
                case "httponly": d[HTTPCookiePropertyKey("HttpOnly")] = "TRUE"
                case "samesite": d[.sameSitePolicy] = v
                case "version": d[.version] = v
                default: break
                }
            }
            return HTTPCookie(properties: d)
        }
    }
    open class func requestHeaderFields(with all: [HTTPCookie]) -> [String: String] { all.isEmpty ? [:] : ["Cookie": all.map { $0.name + "=" + $0.value }.joined(separator: "; ")] }
    open override func isEqual(_ o: Any?) -> Bool { (o as? HTTPCookie).map { $0.name == name && $0.value == value && $0.domain == domain && $0.path == path && $0.isSecure == isSecure && $0.expiresDate == expiresDate } ?? false }
    open override var hash: Int { name.hashValue ^ domain.hashValue }
    open override var description: String { "<NSHTTPCookie\n\tversion:\(version)\n\tname:\(name)\n\tvalue:\(value)\n\texpiresDate:'\(expiresDate.map { "\($0)" } ?? "(null)")'\n\tcreated:'(null)'\n\tsessionOnly:\(isSessionOnly ? "TRUE" : "FALSE")\n\tdomain:\(domain)\n\tpartition:none\n\tsameSite:\(sameSitePolicy?.rawValue ?? "none")\n\tpath:\(path)\n\tisSecure:\(isSecure ? "TRUE" : "FALSE")\n isHTTPOnly: \(isHTTPOnly ? "YES" : "NO")\n path:\"\(path)\" isSecure:\(isSecure ? "TRUE" : "FALSE")>" }
}
/// Kept in memory only.
open class HTTPCookieStorage: NSObject, @unchecked Sendable {
    public static let shared = HTTPCookieStorage()
    private var all: [HTTPCookie] = []
    open var cookieAcceptPolicy = HTTPCookie.AcceptPolicy.onlyFromMainDocumentDomain
    open var cookies: [HTTPCookie]? { all.removeAll { $0.expiresDate.map { $0 < Date() } ?? false }; return all }
    open func setCookie(_ c: HTTPCookie) { guard cookieAcceptPolicy != .never else { return }; deleteCookie(c); if c.expiresDate.map({ $0 > Date() }) ?? true { all.append(c) } }
    open func deleteCookie(_ c: HTTPCookie) { all.removeAll { $0.name == c.name && $0.domain == c.domain && $0.path == c.path } }
    open func removeCookies(since d: Date) { all.removeAll() }
    open func setCookies(_ cs: [HTTPCookie], for url: URL?, mainDocumentURL: URL?) { for c in cs { setCookie(c) } }
    open func cookies(for url: URL) -> [HTTPCookie]? {
        guard let host = url.host()?.lowercased() else { return [] }
        let path = url.path.isEmpty ? "/" : url.path, secure = url.scheme == "https"
        return (cookies ?? []).filter { c in
            (c.domain.hasPrefix(".") ? host == c.domain.dropFirst() || host.hasSuffix(c.domain) : host == c.domain) && (path == c.path || path.hasPrefix(c.path.hasSuffix("/") ? c.path : c.path + "/")) && (secure || !c.isSecure)
        }.sorted { $0.path.utf8.count > $1.path.utf8.count }
    }
}
