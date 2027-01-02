// Who somebody is for a server, where that is asked, and what is known already.

public let NSURLAuthenticationMethodDefault = "NSURLAuthenticationMethodDefault", NSURLAuthenticationMethodHTTPBasic = "NSURLAuthenticationMethodHTTPBasic", NSURLAuthenticationMethodHTTPDigest = "NSURLAuthenticationMethodHTTPDigest", NSURLAuthenticationMethodHTMLForm = "NSURLAuthenticationMethodHTMLForm"
public let NSURLAuthenticationMethodNTLM = "NSURLAuthenticationMethodNTLM", NSURLAuthenticationMethodNegotiate = "NSURLAuthenticationMethodNegotiate", NSURLAuthenticationMethodClientCertificate = "NSURLAuthenticationMethodClientCertificate", NSURLAuthenticationMethodServerTrust = "NSURLAuthenticationMethodServerTrust"
public let NSURLProtectionSpaceHTTP = "http", NSURLProtectionSpaceHTTPS = "https", NSURLProtectionSpaceFTP = "ftp", NSURLProtectionSpaceHTTPProxy = "http", NSURLProtectionSpaceHTTPSProxy = "https", NSURLProtectionSpaceFTPProxy = "ftp", NSURLProtectionSpaceSOCKSProxy = "SOCKS"

open class URLCredential: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    @_foreign("NSURLCredentialPersistence") public enum Persistence: UInt, Sendable { case none, forSession, permanent, synchronizable }
    open private(set) var user: String?, password: String?, persistence: Persistence
    /// A `SecTrust`, for a server that is to be believed.
    let trust: AnyObject?
    /// Who this side is, for a server that asks for a certificate, and the certificates between that and who is believed
    open private(set) var identity: SecIdentity?, certificates: [Any] = []
    public init(user: String, password: String, persistence: Persistence) { (self.user, self.password, self.persistence, trust) = (user, password, persistence, nil) }
    public init(identity i: SecIdentity, certificates c: [Any]?, persistence p: Persistence) { (user, password, persistence, trust, identity, certificates) = (nil, nil, p, nil, i, c ?? []) }
    public convenience init(forTrust t: SecTrust) { self.init(trust: t) }
    public init(trust: SecTrust) { (user, password, persistence, self.trust) = (nil, nil, .forSession, trust) }
    public required init?(coder c: NSCoder) { (user, password, persistence, trust) = (c.decodeObject(forKey: "user") as? String, c.decodeObject(forKey: "password") as? String, Persistence(rawValue: UInt(c.decodeInteger(forKey: "persistence"))) ?? .none, nil) }
    open func encode(with c: NSCoder) { c.encode(user, forKey: "user"); c.encode(password, forKey: "password"); c.encode(Int(persistence.rawValue), forKey: "persistence") }
    open class var supportsSecureCoding: Bool { true }
    open func copy(with zone: NSZone? = nil) -> Any { self }
    open var hasPassword: Bool { password != nil }
    open override func isEqual(_ o: Any?) -> Bool { (o as? URLCredential).map { $0 === self || $0.user == user && $0.password == password && $0.persistence == persistence && $0.trust === trust && $0.identity == identity } ?? false }
    open override var hash: Int { (user ?? "").hashValue }
    open override var description: String { "\(super.description): \(user ?? "(null)")" }
}

open class URLProtectionSpace: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    public let host: String, port: Int, realm: String?, authenticationMethod: String
    private let named: String?, proxy: Bool
    convenience init(met w: _Between, _ method: String) { self.init(w.host, w.port, NSURLProtectionSpaceHTTPSProxy, nil, method, proxy: true) }
    /// The server's certificates, for a space of `NSURLAuthenticationMethodServerTrust`
    let trust: SecTrust?
    /// Whom the server believes, where it would like a certificate and says so
    var believes: [Data]?
    init(_ host: String, _ port: Int, _ name: String?, _ realm: String?, _ method: String, proxy: Bool = false, trust: SecTrust? = nil) { (self.host, self.port, named, self.realm, authenticationMethod, self.proxy, self.trust) = (host, port, name, realm, method, proxy, trust); super.init() }
    public convenience init(host: String, port: Int, protocol p: String?, realm: String?, authenticationMethod m: String?) { self.init(host, port, Self.known(p, ["https", "ftp", "ftps"]), realm, m ?? NSURLAuthenticationMethodDefault) }
    /// What isn't known is http.
    private static func known(_ p: String?, _ all: [String]) -> String { all.first { $0.lowercased() == p?.lowercased() } ?? "http" }
    /// What realm it is isn't kept.
    public convenience init(proxyHost: String, port: Int, type: String?, realm: String?, authenticationMethod m: String?) { self.init(proxyHost, port, Self.known(type, ["https", "ftp", "SOCKS"]), nil, m ?? NSURLAuthenticationMethodDefault, proxy: true) }
    public required init?(coder c: NSCoder) {
        (host, port, named, realm) = (c.decodeObject(forKey: "host") as? String ?? "", c.decodeInteger(forKey: "port"), c.decodeObject(forKey: "protocol") as? String, c.decodeObject(forKey: "realm") as? String)
        (authenticationMethod, proxy, trust) = (c.decodeObject(forKey: "method") as? String ?? NSURLAuthenticationMethodDefault, c.decodeBool(forKey: "proxy"), nil)
    }
    open func encode(with c: NSCoder) { c.encode(host, forKey: "host"); c.encode(port, forKey: "port"); c.encode(named, forKey: "protocol"); c.encode(realm, forKey: "realm"); c.encode(authenticationMethod, forKey: "method"); c.encode(proxy, forKey: "proxy") }
    open class var supportsSecureCoding: Bool { true }
    open func copy(with zone: NSZone? = nil) -> Any { self }
    open var `protocol`: String? { named }
    open var proxyType: String? { proxy ? named : nil }
    open override func isProxy() -> Bool { proxy }
    open var receivesCredentialSecurely: Bool { named == "https" && !proxy || named == "ftps" || ![NSURLAuthenticationMethodDefault, NSURLAuthenticationMethodHTTPBasic, NSURLAuthenticationMethodHTMLForm].contains(authenticationMethod) }
    open var distinguishedNames: [Data]? { believes }
    open var serverTrust: SecTrust? { trust }
    /// Basic is what is meant where none is said.
    private var way: String { authenticationMethod == NSURLAuthenticationMethodDefault ? NSURLAuthenticationMethodHTTPBasic : authenticationMethod }
    open override var description: String { "\(super.description): Host:\(host), Server:\(named ?? "(null)"), Auth-Scheme:\(authenticationMethod), Realm:\(realm ?? "(null)"), Port:\(port), Proxy:\(proxy ? "YES" : "NO"), Proxy-Type:\(proxyType ?? "(null)")" }
    open override func isEqual(_ o: Any?) -> Bool { (o as? URLProtectionSpace).map { $0.host == host && $0.port == port && $0.named == named && ($0.realm ?? "") == (realm ?? "") && $0.way == way && $0.proxy == proxy } ?? false }
    open override var hash: Int { host.hashValue ^ port }
}

public protocol URLAuthenticationChallengeSender: NSObjectProtocol {
    func use(_ credential: URLCredential, for challenge: URLAuthenticationChallenge)
    func continueWithoutCredential(for challenge: URLAuthenticationChallenge)
    func cancel(_ challenge: URLAuthenticationChallenge)
    func performDefaultHandling(for challenge: URLAuthenticationChallenge)
    func rejectProtectionSpaceAndContinue(with challenge: URLAuthenticationChallenge)
}
extension URLAuthenticationChallengeSender {
    public func performDefaultHandling(for challenge: URLAuthenticationChallenge) { continueWithoutCredential(for: challenge) }
    public func rejectProtectionSpaceAndContinue(with challenge: URLAuthenticationChallenge) { continueWithoutCredential(for: challenge) }
}
open class URLAuthenticationChallenge: NSObject, NSSecureCoding, @unchecked Sendable {
    public let protectionSpace: URLProtectionSpace, proposedCredential: URLCredential?, previousFailureCount: Int, failureResponse: URLResponse?, error: (any Error)?
    open private(set) var sender: (any URLAuthenticationChallengeSender)?
    public init(protectionSpace s: URLProtectionSpace, proposedCredential c: URLCredential?, previousFailureCount n: Int, failureResponse r: URLResponse?, error e: (any Error)?, sender: any URLAuthenticationChallengeSender) { (protectionSpace, proposedCredential, previousFailureCount, failureResponse, error, self.sender) = (s, c, n, r, e, sender) }
    public init(authenticationChallenge c: URLAuthenticationChallenge, sender: any URLAuthenticationChallengeSender) { (protectionSpace, proposedCredential, previousFailureCount, failureResponse, error, self.sender) = (c.protectionSpace, c.proposedCredential, c.previousFailureCount, c.failureResponse, c.error, sender) }
    open class var supportsSecureCoding: Bool { true }
    public required init?(coder: NSCoder) { unready("a challenge in an archive") }
    public func encode(with coder: NSCoder) { unready("a challenge in an archive") }
    init(_ s: URLProtectionSpace, _ c: URLCredential?, _ n: Int, _ r: URLResponse?) { (protectionSpace, proposedCredential, previousFailureCount, failureResponse, error) = (s, c, n, r, nil); sender = SessionSender() }
}
/// A session hears what is to be done by what its delegate gives back, and not by this.
private final class SessionSender: NSObject, URLAuthenticationChallengeSender {
    private func none() -> Never { unready("the sender of a URLSession's challenge") }
    func use(_ credential: URLCredential, for challenge: URLAuthenticationChallenge) { none() }
    func continueWithoutCredential(for challenge: URLAuthenticationChallenge) { none() }
    func cancel(_ challenge: URLAuthenticationChallenge) { none() }
    func performDefaultHandling(for challenge: URLAuthenticationChallenge) { none() }
    func rejectProtectionSpaceAndContinue(with challenge: URLAuthenticationChallenge) { none() }
}

public let NSURLCredentialStorageRemoveSynchronizableCredentials = "NSURLCredentialStorageRemoveSynchronizableCredentials"
/// Kept in memory: what is to be permanent stays for as long as the program does, and isn't seen in the keychain.
/// One that an app makes itself keeps nothing. Nobody is told of a change, whatever the name of the notification promises.
open class URLCredentialStorage: NSObject, @unchecked Sendable {
    public static let shared = URLCredentialStorage(keeps: true)
    private var all: [URLProtectionSpace: [String: URLCredential]] = [:], defaults: [URLProtectionSpace: String] = [:]
    private let keeps: Bool
    init(keeps: Bool) { self.keeps = keeps }
    public override init() { keeps = false }
    open var allCredentials: [URLProtectionSpace: [String: URLCredential]] { all }
    open func credentials(for s: URLProtectionSpace) -> [String: URLCredential]? { all[s] }
    open func set(_ c: URLCredential, for s: URLProtectionSpace) {
        guard keeps, let u = c.user, c.persistence != .none else { return }
        // Where none is the one to take, the next one is.
        if defaults[s] == nil { defaults[s] = u }
        all[s, default: [:]][u] = c
    }
    open func remove(_ c: URLCredential, for s: URLProtectionSpace) { remove(c, for: s, options: nil) }
    open func remove(_ c: URLCredential, for s: URLProtectionSpace, options: [String: Any]?) {
        guard let u = c.user, let old = all[s]?[u], old.persistence != .synchronizable || options?[NSURLCredentialStorageRemoveSynchronizableCredentials] as? Bool ?? false else { return }
        all[s]?[u] = nil
        if all[s]?.isEmpty ?? false { all[s] = nil }
        if defaults[s] == u { defaults[s] = nil }
    }
    open func defaultCredential(for s: URLProtectionSpace) -> URLCredential? { defaults[s].flatMap { all[s]?[$0] } }
    open func setDefaultCredential(_ c: URLCredential, for s: URLProtectionSpace) { set(c, for: s); defaults[s] = c.persistence == .none ? nil : c.user }
    open func getCredentials(for s: URLProtectionSpace, task: URLSessionTask, completionHandler h: @escaping ([String: URLCredential]?) -> Void) { let c = credentials(for: s); DispatchQueue.global().async { h(c) } }
    open func set(_ c: URLCredential, for s: URLProtectionSpace, task: URLSessionTask) { set(c, for: s) }
    open func remove(_ c: URLCredential, for s: URLProtectionSpace, options: [String: Any]?, task: URLSessionTask) { remove(c, for: s, options: options) }
    open func getDefaultCredential(for s: URLProtectionSpace, task: URLSessionTask, completionHandler h: @escaping (URLCredential?) -> Void) { let c = defaultCredential(for: s); DispatchQueue.global().async { h(c) } }
    open func setDefaultCredential(_ c: URLCredential, for s: URLProtectionSpace, task: URLSessionTask) { setDefaultCredential(c, for: s) }
}
extension NSNotification.Name { public static let NSURLCredentialStorageChanged = Self("NSURLCredentialStorageChangedNotification"), NSHTTPCookieManagerCookiesChanged = Self("NSHTTPCookieManagerCookiesChangedNotification"), NSHTTPCookieManagerAcceptPolicyChanged = Self("NSHTTPCookieManagerAcceptPolicyChangedNotification") }

// MARK: What a server asks, and the answer

/// A scheme that a server offers: `Basic realm="x"`.
struct Offer {
    let scheme: String, parts: [String: String]
    /// Several may come in one field; each begins with a word that isn't followed by `=`.
    static func all(_ field: String) -> [Offer] {
        var out: [(String, [String: String])] = [], at = field.utf8.startIndex
        let b = field.utf8
        func skip() { while at < b.endIndex, b[at] == 32 || b[at] == 9 || b[at] == 44 { at = b.index(after: at) } }
        func word() -> String { let from = at; while at < b.endIndex, ![32, 9, 44, 61, 34].contains(b[at]) { at = b.index(after: at) }; return String(field[from..<at]) }
        while true {
            skip()
            if at >= b.endIndex { break }
            let name = word()
            if name.isEmpty { at = b.index(after: at); continue }
            var next = at
            while next < b.endIndex, b[next] == 32 { next = b.index(after: next) }
            guard next < b.endIndex, b[next] == 61, !out.isEmpty else { out.append((name.lowercased(), [:])); continue }
            at = b.index(after: next)
            while at < b.endIndex, b[at] == 32 { at = b.index(after: at) }
            var value = ""
            if at < b.endIndex, b[at] == 34 {
                at = b.index(after: at)
                var bytes: [UInt8] = []
                while at < b.endIndex, b[at] != 34 { if b[at] == 92, b.index(after: at) < b.endIndex { at = b.index(after: at) }; bytes.append(b[at]); at = b.index(after: at) }
                if at < b.endIndex { at = b.index(after: at) }
                value = String(decoding: bytes, as: UTF8.self)
            } else { value = word() }
            out[out.count - 1].1[name.lowercased()] = value
        }
        return out.map { Offer(scheme: $0.0, parts: $0.1) }
    }
}
/// What goes to a server that asked: as RFC 7617 and 7616 have it.
struct Login {
    let offer: Offer, user: String, password: String
    var count = 0
    init(_ o: Offer, _ c: URLCredential) { (offer, user, password) = (o, c.user ?? "", c.password ?? "") }
    mutating func field(_ method: String, _ uri: String) -> String {
        if offer.scheme == "basic" { return "Basic " + Data("\(user):\(password)".utf8).base64EncodedString() }
        count += 1
        let sha = (offer.parts["algorithm"] ?? "MD5").uppercased().hasPrefix("SHA-256"), session = (offer.parts["algorithm"] ?? "").lowercased().hasSuffix("-sess")
        func hash(_ s: String) -> String { _digest(sha ? 3 : 0, Array(s.utf8)).map { String($0 >> 4, radix: 16) + String($0 & 15, radix: 16) }.joined() }
        let realm = offer.parts["realm"] ?? "", nonce = offer.parts["nonce"] ?? ""
        var own = [UInt8](repeating: 0, count: 16)
        own.withUnsafeMutableBytes { _chance($0.baseAddress!, 16) }
        let client = own.map { String($0 >> 4, radix: 16) + String($0 & 15, radix: 16) }.joined(), digits = String(count, radix: 16), nc = String(repeating: "0", count: 8 - digits.count) + digits
        let qop = offer.parts["qop"]?.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }.contains("auth") ?? false
        var first = hash("\(user):\(realm):\(password)")
        if session { first = hash("\(first):\(nonce):\(client)") }
        let second = hash("\(method):\(uri)"), response = hash(qop ? "\(first):\(nonce):\(nc):\(client):auth:\(second)" : "\(first):\(nonce):\(second)")
        var all = ["username=\"\(user)\"", "realm=\"\(realm)\"", "nonce=\"\(nonce)\"", "uri=\"\(uri)\"", "response=\"\(response)\""]
        if let o = offer.parts["opaque"] { all.append("opaque=\"\(o)\"") }
        if let a = offer.parts["algorithm"] { all.append("algorithm=\"\(a)\"") }
        if qop { all += ["cnonce=\"\(client)\"", "nc=\(nc)", "qop=\"auth\""] }
        return "Digest " + all.joined(separator: ", ")
    }
}
