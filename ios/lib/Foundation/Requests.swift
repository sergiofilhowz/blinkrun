// What is asked of a server and what it answers, as values. What sends them is with the runtime.

open class NSURLRequest: NSObject, NSCopying, NSMutableCopying, NSSecureCoding, @unchecked Sendable {
    @_foreign("NSURLRequestCachePolicy") public enum CachePolicy: UInt, Sendable { case useProtocolCachePolicy, reloadIgnoringLocalCacheData, returnCacheDataElseLoad, returnCacheDataDontLoad, reloadIgnoringLocalAndRemoteCacheData, reloadRevalidatingCacheData; public static let reloadIgnoringCacheData = Self.reloadIgnoringLocalCacheData }
    @_foreign("NSURLRequestNetworkServiceType") public enum NetworkServiceType: UInt, Sendable { case `default` = 0, voip, video, background, voice, responsiveData = 6, avStreaming = 8, responsiveAV, callSignaling = 11 }
    @_foreign("NSURLRequestAttribution") public enum Attribution: UInt, Sendable { case developer, user }
    var held: URLRequest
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
    open var httpBodyStream: InputStream? { held.httpBodyStream }
    open var mainDocumentURL: URL? { held.mainDocumentURL }
    open var networkServiceType: NetworkServiceType { held.networkServiceType }
    open var attribution: Attribution { held.attribution }
    open var allowsCellularAccess: Bool { held.allowsCellularAccess }
    open var allowsExpensiveNetworkAccess: Bool { held.allowsExpensiveNetworkAccess }
    open var allowsConstrainedNetworkAccess: Bool { held.allowsConstrainedNetworkAccess }
    open var allowsUltraConstrainedNetworkAccess: Bool { held.allowsUltraConstrainedNetworkAccess }
    open var assumesHTTP3Capable: Bool { held.assumesHTTP3Capable }
    open var requiresDNSSECValidation: Bool { held.requiresDNSSECValidation }
    open var allowsPersistentDNS: Bool { held.allowsPersistentDNS }
    open var cookiePartitionIdentifier: String? { held.cookiePartitionIdentifier }
    open var httpShouldHandleCookies: Bool { held.httpShouldHandleCookies }
    open var httpShouldUsePipelining: Bool { held.httpShouldUsePipelining }
    open func value(forHTTPHeaderField f: String) -> String? { held.value(forHTTPHeaderField: f) }

    open class var supportsSecureCoding: Bool { true }
    /// A body that is a stream is lost on the way.
    open func encode(with c: NSCoder) {
        let r = held, flags = NSURLRequest.flags.enumerated().reduce(0) { $0 | (r[keyPath: $1.element] ? 1 << $1.offset : 0) }
        for (n, o) in [("url", r.url as Any?), ("main", r.mainDocumentURL), ("method", r.httpMethod), ("fields", r.allHTTPHeaderFields), ("body", r.httpBody), ("partition", r.cookiePartitionIdentifier)] where o != nil { c.encode(o, forKey: n) }
        for (n, i) in [("policy", r.cachePolicy.rawValue), ("service", r.networkServiceType.rawValue), ("attribution", r.attribution.rawValue), ("flags", UInt(flags))] { c.encode(Int(i), forKey: n) }
        c.encode(r.timeoutInterval, forKey: "timeout")
    }
    public required init?(coder c: NSCoder) {
        func object<T: NSObject & NSSecureCoding>(_ t: T.Type, _ n: String) -> T? { c.decodeObject(of: t, forKey: n) }
        guard let p = CachePolicy(rawValue: UInt(c.decodeInteger(forKey: "policy"))), let s = NetworkServiceType(rawValue: UInt(c.decodeInteger(forKey: "service"))) else { return nil }
        var r = URLRequest(url: URL(fileURLWithPath: "/"), cachePolicy: p, timeoutInterval: c.decodeDouble(forKey: "timeout"))
        (r.url, r.mainDocumentURL, r.networkServiceType) = (object(NSURL.self, "url") as URL?, object(NSURL.self, "main") as URL?, s)
        (r.httpMethod, r.cookiePartitionIdentifier) = (object(NSString.self, "method") as String?, object(NSString.self, "partition") as String?)
        r.allHTTPHeaderFields = c.decodeObject(of: [NSDictionary.self, NSString.self], forKey: "fields") as? [String: String]
        if let b = object(NSData.self, "body") { r.httpBody = b as Data }
        r.attribution = Attribution(rawValue: UInt(c.decodeInteger(forKey: "attribution"))) ?? .developer
        let all = c.decodeInteger(forKey: "flags")
        for (i, f) in NSURLRequest.flags.enumerated() { r[keyPath: f] = all >> i & 1 == 1 }
        held = r
        super.init()
    }
    static let flags: [WritableKeyPath<URLRequest, Bool>] = [
        \.allowsCellularAccess, \.allowsExpensiveNetworkAccess, \.allowsConstrainedNetworkAccess, \.assumesHTTP3Capable, \.requiresDNSSECValidation, \.allowsPersistentDNS, \.httpShouldHandleCookies, \.httpShouldUsePipelining, \.allowsUltraConstrainedNetworkAccess,
    ]
}
open class NSMutableURLRequest: NSURLRequest, @unchecked Sendable {
    open override var url: URL? { get { held.url } set { held.url = newValue } }
    open override var cachePolicy: CachePolicy { get { held.cachePolicy } set { held.cachePolicy = newValue } }
    open override var timeoutInterval: TimeInterval { get { held.timeoutInterval } set { held.timeoutInterval = newValue } }
    open override var httpMethod: String? { get { held.httpMethod } set { held.httpMethod = newValue } }
    open override var allHTTPHeaderFields: [String: String]? { get { held.allHTTPHeaderFields } set { held.allHTTPHeaderFields = newValue } }
    open override var httpBody: Data? { get { held.httpBody } set { held.httpBody = newValue } }
    open override var httpBodyStream: InputStream? { get { held.httpBodyStream } set { held.httpBodyStream = newValue } }
    open override var mainDocumentURL: URL? { get { held.mainDocumentURL } set { held.mainDocumentURL = newValue } }
    open override var networkServiceType: NetworkServiceType { get { held.networkServiceType } set { held.networkServiceType = newValue } }
    open override var attribution: Attribution { get { held.attribution } set { held.attribution = newValue } }
    open override var allowsCellularAccess: Bool { get { held.allowsCellularAccess } set { held.allowsCellularAccess = newValue } }
    open override var allowsExpensiveNetworkAccess: Bool { get { held.allowsExpensiveNetworkAccess } set { held.allowsExpensiveNetworkAccess = newValue } }
    open override var allowsConstrainedNetworkAccess: Bool { get { held.allowsConstrainedNetworkAccess } set { held.allowsConstrainedNetworkAccess = newValue } }
    open override var allowsUltraConstrainedNetworkAccess: Bool { get { held.allowsUltraConstrainedNetworkAccess } set { held.allowsUltraConstrainedNetworkAccess = newValue } }
    open override var assumesHTTP3Capable: Bool { get { held.assumesHTTP3Capable } set { held.assumesHTTP3Capable = newValue } }
    open override var requiresDNSSECValidation: Bool { get { held.requiresDNSSECValidation } set { held.requiresDNSSECValidation = newValue } }
    open override var allowsPersistentDNS: Bool { get { held.allowsPersistentDNS } set { held.allowsPersistentDNS = newValue } }
    open override var cookiePartitionIdentifier: String? { get { held.cookiePartitionIdentifier } set { held.cookiePartitionIdentifier = newValue } }
    open override var httpShouldHandleCookies: Bool { get { held.httpShouldHandleCookies } set { held.httpShouldHandleCookies = newValue } }
    open override var httpShouldUsePipelining: Bool { get { held.httpShouldUsePipelining } set { held.httpShouldUsePipelining = newValue } }
    open func setValue(_ v: String?, forHTTPHeaderField f: String) { held.setValue(v, forHTTPHeaderField: f) }
    open func addValue(_ v: String, forHTTPHeaderField f: String) { held.addValue(v, forHTTPHeaderField: f) }
}
/// The names that are always written in one way, `Content-Type`, whoever wrote them; any other stays as it came.
enum HeaderName {
    private static let known = Set("accept accept-encoding accept-language accept-ranges access-control-allow-origin age alt-svc authorization cache-control connection content-disposition content-encoding content-language content-length content-location content-type cookie date etag expect expires host if-modified-since if-none-match if-range keep-alive last-modified link location origin pragma priority proxy-authenticate proxy-authorization proxy-connection range referer server set-cookie set-cookie2 strict-transport-security transfer-encoding upgrade user-agent vary via www-authenticate".split(separator: " ").map(String.init))
    static func plain(_ s: String) -> String { let l = s.lowercased(); return known.contains(l) ? l.split(separator: "-").map { $0.prefix(1).uppercased() + $0.dropFirst() }.joined(separator: "-") : s }
}
extension URLRequest: ObjectBridged {
    public func _bridgeToObjectiveC() -> NSURLRequest { NSURLRequest(self) }
    public static func from(_ o: NSURLRequest) -> URLRequest? { o.held }
}
public struct URLRequest: Hashable, Sendable, CustomStringConvertible, CustomDebugStringConvertible {
    public typealias CachePolicy = NSURLRequest.CachePolicy
    public typealias NetworkServiceType = NSURLRequest.NetworkServiceType
    public typealias Attribution = NSURLRequest.Attribution
    public var url: URL? { didSet { url = url?.old } }
    public var cachePolicy: CachePolicy, timeoutInterval: TimeInterval
    public var mainDocumentURL: URL?, networkServiceType = NetworkServiceType.default, attribution = Attribution.developer
    public var allowsCellularAccess = true, allowsExpensiveNetworkAccess = true, allowsConstrainedNetworkAccess = true, allowsUltraConstrainedNetworkAccess = false, assumesHTTP3Capable = false, requiresDNSSECValidation = false, httpShouldHandleCookies = true, httpShouldUsePipelining = false
    /// Names are looked up each time anew here, and cookies aren't kept apart by who stands around a page.
    public var allowsPersistentDNS = false, cookiePartitionIdentifier: String?
    private var method = "GET", fields: [String: String]?
    public var httpBody: Data? { didSet { if fields == nil { fields = [:] }; if httpBody != nil { httpBodyStream = nil } } }
    /// It is read once; a body that is known whole takes its place.
    public var httpBodyStream: InputStream? { didSet { if fields == nil { fields = [:] }; if httpBodyStream != nil, httpBody != nil { httpBody = nil } } }
    /// What `URLProtocol` keeps with it, by names
    var kept: [String: Any] = [:]

    public init(url: URL, cachePolicy: CachePolicy = .useProtocolCachePolicy, timeoutInterval: TimeInterval = 60) { (self.url, self.cachePolicy, self.timeoutInterval) = (url.old, cachePolicy, timeoutInterval) }
    /// The known ones are said in capitals, however they are written.
    public var httpMethod: String? { get { method } set { let m = newValue ?? "GET", u = m.uppercased(); method = ["GET", "HEAD", "POST", "PUT", "DELETE", "CONNECT", "OPTIONS"].contains(u) ? u : m } }
    /// What is set is added to what there is, as Apple's does.
    public var allHTTPHeaderFields: [String: String]? { get { fields } set { if newValue == nil { return }; if fields == nil { fields = [:] }; for (k, v) in newValue!.sorted(by: { $0.key < $1.key }) { setValue(v, forHTTPHeaderField: k) } } }
    private func key(_ f: String) -> String { let l = f.lowercased(); return fields?.keys.first { $0.lowercased() == l } ?? f }
    public func value(forHTTPHeaderField f: String) -> String? { fields?[key(f)] }
    public mutating func setValue(_ v: String?, forHTTPHeaderField f: String) { if v == nil, fields == nil { return }; if fields == nil { fields = [:] }; fields![key(f)] = nil; if let v { fields![HeaderName.plain(f)] = v } }
    public mutating func addValue(_ v: String, forHTTPHeaderField f: String) { setValue(value(forHTTPHeaderField: f).map { $0 + "," + v } ?? v, forHTTPHeaderField: f) }
    /// Neither a body that is known whole nor the time that it may take is looked at, nor the kind of service, nor whose the cookies are.
    public static func == (a: Self, b: Self) -> Bool {
        func names(_ r: Self) -> [String: String] { Dictionary((r.fields ?? [:]).map { ($0.key.lowercased(), $0.value) }) { $1 } }
        for f in NSURLRequest.flags where f != \.httpShouldUsePipelining && a[keyPath: f] != b[keyPath: f] { return false }
        return a.url == b.url && a.method == b.method && a.cachePolicy == b.cachePolicy && a.mainDocumentURL == b.mainDocumentURL && a.attribution == b.attribution && a.httpBodyStream === b.httpBodyStream && (a.fields == b.fields || names(a) == names(b))
    }
    public func hash(into h: inout Hasher) { h.combine(url); h.combine(cachePolicy) }
    public var description: String { url?.description ?? "url: nil" }
    public var debugDescription: String { description }
}

open class URLResponse: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    open internal(set) var url: URL?, mimeType: String?, expectedContentLength: Int64, textEncodingName: String?
    /// One of nothing, which tests make.
    public override init() { (url, mimeType, expectedContentLength, textEncodingName) = (nil, "application/octet-stream", -1, nil) }
    public init(url: URL, mimeType: String?, expectedContentLength n: Int, textEncodingName e: String?) { (self.url, self.mimeType, expectedContentLength, textEncodingName) = (url, mimeType ?? "application/octet-stream", Int64(n), e) }
    public required init?(coder c: NSCoder) { (url, mimeType, expectedContentLength, textEncodingName) = ((c.decodeObject(forKey: "NS.url") as? URL), c.decodeObject(forKey: "NS.mimeType") as? String, c.decodeInt64(forKey: "NS.expectedContentLength"), c.decodeObject(forKey: "NS.textEncodingName") as? String) }
    open func encode(with c: NSCoder) { c.encode(url, forKey: "NS.url"); c.encode(mimeType, forKey: "NS.mimeType"); c.encode(expectedContentLength, forKey: "NS.expectedContentLength"); c.encode(textEncodingName, forKey: "NS.textEncodingName") }
    open class var supportsSecureCoding: Bool { true }
    open func copy(with zone: NSZone? = nil) -> Any { self }
    open override func isEqual(_ o: Any?) -> Bool { (o as? URLResponse).map { $0 === self || $0.url == url && $0.mimeType == mimeType && $0.expectedContentLength == expectedContentLength && $0.textEncodingName == textEncodingName } ?? false }
    open override var hash: Int { url.hashValue }
    /// What the files of each kind end with; the first one is added to a name with none of them.
    private static let endings = "text/plain txt text text/html html htm text/css css text/csv csv text/javascript js mjs application/json json application/pdf pdf application/zip zip application/gzip gz application/x-gzip gz application/xml xml text/xml xml image/png png image/jpeg jpeg jpg image/gif gif image/webp webp image/svg+xml svg image/heic heic image/tiff tiff tif audio/mpeg mp3 audio/mp4 mp4 m4a audio/wav wav audio/x-wav wav audio/aac aac video/mp4 mp4 m4v video/quicktime mov qt video/webm webm application/x-tar tar text/markdown md markdown application/msword doc application/vnd.openxmlformats-officedocument.wordprocessingml.document docx font/ttf ttf text/calendar ics text/vcard vcf application/x-yaml yml yaml application/postscript ps image/bmp bmp image/vnd.microsoft.icon ico audio/aiff aiff aif audio/vnd.wave wav"
    private static func ends(_ type: String) -> [String] {
        let all = endings.split(separator: " ")
        guard let i = all.firstIndex(where: { $0 == type }) else { return [] }
        return all[(i + 1)...].prefix { !$0.contains("/") }.map(String.init)
    }
    /// A name that a file can have.
    fileprivate static func safe(_ s: String, _ slash: String) -> String { String(s.replacingOccurrences(of: "/", with: slash).replacingOccurrences(of: ":", with: slash).replacingOccurrences(of: "\0", with: "").replacingOccurrences(of: "\\", with: "").drop { $0 == "." }) }
    fileprivate static func name(_ url: URL?, _ type: String?) -> String {
        // What has no path, as `data:`, has no name.
        let flat = url.map { $0.host() == nil && !$0.absoluteString.contains(":/") && $0.scheme != nil } ?? true, last = flat ? "" : url!.lastPathComponent, n = safe(last == "/" ? (url?.absoluteString.hasSuffix("//") ?? true ? "" : url?.host() ?? "") : last, "-")
        let known = ends((type ?? "").lowercased()), name = n.isEmpty ? "Unknown" : n
        return n.isEmpty && !flat && url?.host() == nil || known.isEmpty || known.contains(Paths.ext(name).lowercased()) ? name : name + "." + known[0]
    }
    open var suggestedFilename: String? { URLResponse.name(url, mimeType) }
    open override var description: String { "\(super.description) { URL: \(url?.absoluteString ?? "(null)") }" }
}
open class HTTPURLResponse: URLResponse, @unchecked Sendable {
    public let statusCode: Int
    let fields: [(String, String)], version: String?
    /// It is a server's, not one that an app made
    private let isHeard: Bool
    /// As it came: a name that comes again has its values one after the other.
    init(_ url: URL, _ code: Int, _ version: String, _ came: [(String, String)]) {
        var all: [(String, String)] = []
        for (k, v) in came { let k = HeaderName.plain(k), l = k.lowercased(); if let i = all.firstIndex(where: { $0.0.lowercased() == l }) { all[i].1 += ", " + v } else { all.append((k, v)) } }
        (statusCode, self.version, fields, isHeard) = (code, version, all, true)
        super.init(url: url, mimeType: nil, expectedContentLength: -1, textEncodingName: nil)
        let type = value(forHTTPHeaderField: "Content-Type")
        mimeType = type.map { $0.prefix { $0 != ";" }.trimmingCharacters(in: .whitespaces).lowercased() }
        textEncodingName = type.flatMap(HTTPURLResponse.charset)
    }
    private static func charset(_ t: String) -> String? { t.range(of: "charset=", options: .caseInsensitive).map { t[$0.upperBound...].prefix { $0 != ";" }.trimmingCharacters(in: .whitespaces).lowercased() } }
    /// A header's parts, as `attachment; filename="x"` has them.
    private static func part(_ s: String, _ name: String) -> String? {
        for p in s.split(separator: ";").dropFirst() { let kv = p.split(separator: "=", maxSplits: 1).map { $0.trimmingCharacters(in: .whitespaces) }; if kv.count == 2, kv[0] == name { return kv[1] } }
        return nil
    }
    public init?(url: URL, statusCode: Int, httpVersion: String?, headerFields: [String: String]?) {
        self.statusCode = statusCode; version = httpVersion; isHeard = false
        var fields: [(String, String)] = []
        for (k, v) in (headerFields ?? [:]).sorted(by: { $0.key < $1.key }) { let k = HeaderName.plain(k); fields.removeAll { $0.0.lowercased() == k.lowercased() }; fields.append((k, v)) }
        self.fields = fields
        func has(_ n: String) -> String? { headerFields?.first { $0.key.lowercased() == n }?.value }
        let type = has("content-type")
        super.init(url: url, mimeType: type.map { $0.prefix { $0 != ";" }.trimmingCharacters(in: .whitespaces).lowercased() }, expectedContentLength: has("content-length").map { NSString(holding: $0).integerValue }.map { $0 < 0 ? -1 : $0 } ?? -1, textEncodingName: type.flatMap(HTTPURLResponse.charset))
        if type == nil { mimeType = nil }
    }
    /// What it has from being a response at all: no header, and that all went well.
    public override init() { statusCode = 200; version = nil; isHeard = false; fields = []; super.init() }
    public override init(url: URL, mimeType: String?, expectedContentLength: Int, textEncodingName: String?) {
        statusCode = 200; version = nil; isHeard = false; fields = []
        super.init(url: url, mimeType: mimeType, expectedContentLength: expectedContentLength, textEncodingName: textEncodingName)
    }
    public required init?(coder c: NSCoder) { statusCode = c.decodeInteger(forKey: "NS.statusCode"); version = nil; isHeard = false; fields = ((c.decodeObject(forKey: "NS.allHeaderFields") as? [String: String]) ?? [:]).map { ($0.key, $0.value) }; super.init(coder: c) }
    open override func encode(with c: NSCoder) { super.encode(with: c); c.encode(statusCode, forKey: "NS.statusCode"); c.encode(Dictionary(fields, uniquingKeysWith: { $1 }), forKey: "NS.allHeaderFields") }
    open var allHeaderFields: [AnyHashable: Any] { Dictionary(fields.map { (AnyHashable($0.0), $0.1 as NSString as Any) }) { $1 } }
    open func value(forHTTPHeaderField f: String) -> String? { let l = f.lowercased(); return fields.first { $0.0.lowercased() == l }?.1 }
    open override func isEqual(_ o: Any?) -> Bool { (o as AnyObject?) === self }
    open override var suggestedFilename: String? {
        // Nobody may guess at what a server says not to.
        if isHeard, mimeType == nil { return "Unknown" }
        if let all = value(forHTTPHeaderField: "Content-Disposition") {
            // `filename*=UTF-8''name` says how it is written.
            if let s = HTTPURLResponse.part(all, "filename*") { let p = s.split(separator: "'", maxSplits: 2, omittingEmptySubsequences: false); if p.count == 3, let n = String(p[2]).removingPercentEncoding, !n.isEmpty { return URLResponse.safe(n, "_") } }
            if let s = HTTPURLResponse.part(all, "filename").map({ URLResponse.safe($0.trimmingCharacters(in: CharacterSet(charactersIn: "\"")), "_") }), !s.isEmpty { return s }
        }
        return super.suggestedFilename
    }
    open override var description: String { "<NSHTTPURLResponse: \(ObjectBox.at(self))> { URL: \(url?.absoluteString ?? "(null)") } { Status Code: \(statusCode), Headers {\n\(fields.map { "    \"\($0.0)\" =     (\n        \"\($0.1)\"\n    );\n" }.joined())} }" }
    open class func localizedString(forStatusCode n: Int) -> String {
        [100: "continue", 101: "switching protocols", 200: "no error", 201: "created", 202: "accepted", 203: "non-authoritative information", 204: "no content", 205: "reset content", 206: "partial content", 300: "multiple choices", 301: "moved permanently", 302: "found", 303: "see other", 304: "not modified", 305: "needs proxy", 307: "temporarily redirected", 308: "redirected", 400: "bad request", 401: "unauthorized", 402: "payment required", 403: "forbidden", 404: "not found", 405: "method not allowed", 406: "unacceptable", 407: "proxy authentication required", 408: "request timed out", 409: "conflict", 410: "no longer exists", 411: "length required", 412: "precondition failed", 413: "request too large", 414: "requested URL too long", 415: "unsupported media type", 416: "requested range not satisfiable", 417: "expectation failed", 500: "internal server error", 501: "unimplemented", 502: "bad gateway", 503: "service unavailable", 504: "gateway timed out", 505: "unsupported version", 600: ""][n] ?? (n < 100 ? "server error" : n < 200 ? "informational" : n < 300 ? "success" : n < 400 ? "redirected" : n < 500 ? "client error" : "server error")
    }
}

// MARK: Cookies

@_foreign("NSHTTPCookiePropertyKey") public struct HTTPCookiePropertyKey: RawRepresentable, Hashable, Sendable {
    public let rawValue: String
    public init(_ s: String) { rawValue = s }
    public init(rawValue s: String) { rawValue = s }
    public static let name = Self("Name"), value = Self("Value"), originURL = Self("OriginURL"), version = Self("Version"), domain = Self("Domain"), path = Self("Path"), secure = Self("Secure"), expires = Self("Expires"), comment = Self("Comment"), commentURL = Self("CommentURL"), discard = Self("Discard"), maximumAge = Self("Max-Age"), port = Self("Port"), sameSitePolicy = Self("SameSite"), setByJavaScript = Self("SetByJavaScript")
}
public struct HTTPCookieStringPolicy: RawRepresentable, Hashable, Sendable { public let rawValue: String; public init(rawValue s: String) { rawValue = s }; public static let sameSiteLax = Self(rawValue: "lax"), sameSiteStrict = Self(rawValue: "strict") }
open class HTTPCookie: NSObject, @unchecked Sendable {
    @_foreign("NSHTTPCookieAcceptPolicy") public enum AcceptPolicy: UInt, Sendable { case always, never, onlyFromMainDocumentDomain }
    public let name: String, value: String, domain: String, path: String, version: Int, expiresDate: Date?, isSecure: Bool, isHTTPOnly: Bool, isSessionOnly: Bool, comment: String?, commentURL: URL?, portList: [NSNumber]?, sameSitePolicy: HTTPCookieStringPolicy?
    private let all: [HTTPCookiePropertyKey: Any]
    public init?(properties p: [HTTPCookiePropertyKey: Any]) {
        func text(_ k: HTTPCookiePropertyKey) -> String? { (p[k] as? String) ?? (p[k] as? NSString).map { String($0) } }
        func yes(_ k: HTTPCookiePropertyKey) -> Bool { if let b = p[k] as? Bool { return b }; return text(k).map { $0.uppercased() == "TRUE" || $0.uppercased() == "YES" } ?? false }
        guard let name = text(.name), let value = text(.value), let path = text(.path), let host = text(.domain) ?? ((p[.originURL] as? URL) ?? text(.originURL).flatMap { URL(string: $0) })?.host() else { return nil }
        (self.name, self.value, self.path, domain) = (name, value, path, host.lowercased())
        version = text(.version).flatMap { Int($0) } ?? (p[.version] as? Int) ?? 0
        let age = text(.maximumAge).flatMap { Double($0) }
        let until = yes(.discard) ? nil : age.map { Date() + $0 } ?? (p[.expires] as? Date) ?? text(.expires).flatMap(HTTPCookie.date)
        // None is kept for more than 400 days.
        expiresDate = until.map { Swift.min($0, Date() + 400 * 86400) }; isSessionOnly = until == nil
        isSecure = yes(.secure); isHTTPOnly = p[HTTPCookiePropertyKey("HttpOnly")].map { !("\($0)".uppercased() == "FALSE") } ?? false
        comment = text(.comment); commentURL = (p[.commentURL] as? URL) ?? text(.commentURL).flatMap { URL(string: $0) }
        portList = (text(.port) ?? "").split(separator: ",").compactMap { Int($0) }.map { NSNumber(value: $0) }
        sameSitePolicy = text(.sameSitePolicy).map { $0.lowercased() }.flatMap { $0 == "lax" || $0 == "strict" || $0 == "none" ? HTTPCookieStringPolicy(rawValue: $0) : nil }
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
        guard let all = h["Set-Cookie"] else { return [] }
        // Several come with commas between them, which a date has too: one starts only before a name and its `=`.
        var parts: [String] = []
        for p in all.split(separator: ",", omittingEmptySubsequences: false) {
            let name = p.prefix { $0 != "=" && $0 != ";" }
            if !parts.isEmpty, name.count == p.count || !p.dropFirst(name.count).hasPrefix("=") || name.trimmingCharacters(in: .whitespaces).contains(" ") { parts[parts.count - 1] += "," + p } else { parts.append(String(p)) }
        }
        return parts.compactMap { one($0[...], url) }
    }
    /// One of them, as a line of an answer's head has it.
    static func one(_ one: Substring, _ url: URL) -> HTTPCookie? {
        // Without a path, it is for the folder that it came from.
        let from = url.path.lastIndex(of: "/").map { String(url.path[..<$0]) } ?? ""
        var d: [HTTPCookiePropertyKey: Any] = [.originURL: url, .path: from.isEmpty ? "/" : from]
        var quoted = false
        for (i, s) in one.split(whereSeparator: { if $0 == "\"" { quoted.toggle() }; return $0 == ";" && !quoted }).enumerated() {
            let kv = s.split(separator: "=", maxSplits: 1, omittingEmptySubsequences: false).map { $0.trimmingCharacters(in: .whitespaces) }, v = kv.count > 1 ? kv[1] : "TRUE"
            if i == 0 { guard kv.count > 1, !kv[0].isEmpty else { return nil }; d[.name] = kv[0]; d[.value] = v; continue }
            switch kv[0].lowercased() {
            case "domain": d[.domain] = v.hasPrefix(".") ? v : "." + v
            case "path": d[.path] = v
            case "expires": d[.expires] = HTTPCookie.date(v)
            case "max-age": d[.maximumAge] = v
            case "secure":
                // Only this machine is believed without it.
                if url.scheme?.lowercased() == "http", let h = url.host()?.lowercased(), h != "localhost", h != "::1", !h.hasPrefix("127.") { return nil }
                d[.secure] = "TRUE"
            case "comment": d[.comment] = v
            case "httponly": d[HTTPCookiePropertyKey("HttpOnly")] = "TRUE"
            case "samesite": d[.sameSitePolicy] = v
            case "version": d[.version] = v
            default: break
            }
        }
        return HTTPCookie(properties: d)
    }
    open class func requestHeaderFields(with all: [HTTPCookie]) -> [String: String] { all.isEmpty ? [:] : ["Cookie": all.map { $0.name + "=" + $0.value }.joined(separator: "; ")] }
    open override func isEqual(_ o: Any?) -> Bool { (o as? HTTPCookie).map { $0.name == name && $0.value == value && $0.domain == domain && $0.path == path && $0.isSecure == isSecure && $0.expiresDate == expiresDate } ?? false }
    open override var hash: Int { name.hashValue ^ domain.hashValue }
    open override var description: String { "<NSHTTPCookie\n\tversion:\(version)\n\tname:\(name)\n\tvalue:\(value)\n\texpiresDate:'\(expiresDate.map { "\($0)" } ?? "(null)")'\n\tcreated:'(null)'\n\tsessionOnly:\(isSessionOnly ? "TRUE" : "FALSE")\n\tdomain:\(domain)\n\tpartition:none\n\tsameSite:\(sameSitePolicy?.rawValue ?? "none")\n\tpath:\(path)\n\tisSecure:\(isSecure ? "TRUE" : "FALSE")\n isHTTPOnly: \(isHTTPOnly ? "YES" : "NO")\n path:\"\(path)\" isSecure:\(isSecure ? "TRUE" : "FALSE")>" }
}
/// An app's own, `shared`, is there again the next time that it runs; any other lives in memory.
open class HTTPCookieStorage: NSObject, @unchecked Sendable {
    public static let shared = HTTPCookieStorage(Bundle.main.bundleIdentifier.flatMap { id in FileManager.default.urls(for: .libraryDirectory, in: .userDomainMask).first.map { $0.appendingPathComponent("Cookies/\(id).cookies").path } })
    private nonisolated(unsafe) static var groups: [String: HTTPCookieStorage] = [:]
    /// What the apps of a group share
    open class func sharedCookieStorage(forGroupContainerIdentifier id: String) -> HTTPCookieStorage {
        if let s = groups[id] { return s }
        let s = HTTPCookieStorage(FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: id)?.appendingPathComponent("Library/Cookies/\(id).cookies").path)
        groups[id] = s
        return s
    }
    private var all: [HTTPCookie] = [], writes: _Due?
    private let file: String?
    public override convenience init() { self.init(nil) }
    private init(_ f: String?) {
        file = f
        super.init()
        guard let f, let d = FileManager.default.contents(atPath: f), let kept = (try? PropertyListSerialization.propertyList(from: d, format: nil)) as? [[String: Any]] else { return }
        all = kept.compactMap { one in HTTPCookie(properties: Dictionary(uniqueKeysWithValues: one.map { (HTTPCookiePropertyKey($0.key), $0.value) })) }
    }
    /// What a session leaves behind isn't kept. Written a little after the last change, not with each.
    private func changed() {
        if self === HTTPCookieStorage.shared { NotificationCenter.default.post(name: .NSHTTPCookieManagerCookiesChanged, object: self) }
        if file != nil, writes == nil { writes = _Clock.at(_now(0) + 200_000_000) { [self] in writes = nil; write() } }
    }
    private func write() {
        let kept: [[String: Any]] = (cookies ?? []).filter { !$0.isSessionOnly }.map { c in
            var d: [String: Any] = ["Name": c.name, "Value": c.value, "Domain": c.domain, "Path": c.path, "Expires": c.expiresDate!, "Version": "\(c.version)"]
            if c.isSecure { d["Secure"] = "TRUE" }
            if c.isHTTPOnly { d["HttpOnly"] = "TRUE" }
            d["SameSite"] = c.sameSitePolicy?.rawValue
            return d
        }
        guard let d = try? PropertyListSerialization.data(fromPropertyList: kept, format: .binary, options: 0) else { return }
        try? FileManager.default.createDirectory(atPath: (file! as NSString).deletingLastPathComponent, withIntermediateDirectories: true)
        try? d.write(to: URL(fileURLWithPath: file!), options: .atomic)
    }
    open var cookieAcceptPolicy = HTTPCookie.AcceptPolicy.onlyFromMainDocumentDomain { didSet { if cookieAcceptPolicy != oldValue { NotificationCenter.default.post(name: .NSHTTPCookieManagerAcceptPolicyChanged, object: self) } } }
    open var cookies: [HTTPCookie]? { let now = Date(); if all.contains(where: { $0.expiresDate.map { $0 < now } ?? false }) { all.removeAll { $0.expiresDate.map { $0 < now } ?? false } }; return all }
    private func put(_ c: HTTPCookie) { all.removeAll { $0.name == c.name && $0.domain == c.domain && $0.path == c.path }; if c.expiresDate.map({ $0 > Date() }) ?? true { all.append(c) }; changed() }
    open func setCookie(_ c: HTTPCookie) { if cookieAcceptPolicy != .never { put(c) } }
    open func deleteCookie(_ c: HTTPCookie) { let n = all.count; all.removeAll { $0.name == c.name && $0.domain == c.domain && $0.path == c.path }; if all.count != n { changed() } }
    open func removeCookies(since d: Date) { if !all.isEmpty { all.removeAll(); changed() } }
    open func setCookies(_ cs: [HTTPCookie], for url: URL?, mainDocumentURL: URL?) { for c in cs { setCookie(c) } }
    open func storeCookies(_ cs: [HTTPCookie], for task: URLSessionTask) { for c in cs { setCookie(c) } }
    open func getCookiesFor(_ task: URLSessionTask, completionHandler h: @escaping @Sendable ([HTTPCookie]?) -> Void) { h(task.currentRequest?.url.flatMap { cookies(for: $0) }) }
    open func sortedCookies(using by: [NSSortDescriptor]) -> [HTTPCookie] { ((cookies ?? []) as NSArray).sortedArray(using: by) as! [HTTPCookie] }
    /// One that an answer of a server's has. It may set them for its own name and for those that it is under, but not for all of a country.
    func take(_ s: String, _ url: URL) {
        guard cookieAcceptPolicy != .never, let c = HTTPCookie.one(s[...], url), let host = url.host()?.lowercased() else { return }
        if c.domain.hasPrefix(".") { let d = c.domain.dropFirst(); guard host == d || d.contains(".") && host.hasSuffix(c.domain) && _Address(host) == nil else { return } }
        put(c)
    }
    open func cookies(for url: URL) -> [HTTPCookie]? {
        guard !all.isEmpty, let host = url.host()?.lowercased() else { return [] }
        let path = url.path.isEmpty ? "/" : url.path, secure = url.scheme?.lowercased() == "https"
        return (cookies ?? []).filter { c in
            (c.domain.hasPrefix(".") ? host == c.domain.dropFirst() || host.hasSuffix(c.domain) : host == c.domain) && (path == c.path || path.hasPrefix(c.path.hasSuffix("/") ? c.path : c.path + "/")) && (secure || !c.isSecure)
        }.sorted { $0.path.utf8.count > $1.path.utf8.count }
    }
}
extension HTTPCookieStorage {
    /// That what it holds isn't what it was
    public struct CookiesChangedMessage: NotificationCenter.AsyncMessage {
        public typealias Subject = HTTPCookieStorage
        public static var name: Notification.Name { .NSHTTPCookieManagerCookiesChanged }
        public init() {}
        public static func makeMessage(_ n: Notification) -> Self? { Self() }
    }
}
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<HTTPCookieStorage.CookiesChangedMessage> {
    public static var cookiesChanged: Self { .init() }
}
