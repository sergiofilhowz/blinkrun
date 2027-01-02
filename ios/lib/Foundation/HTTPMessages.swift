import Native

// Core Foundation's messages of HTTP: built by hand, or read out of bytes as they come; and how one says who is there.
// UNMEASURED: the order of fields, the words of an answer that has none, what is refused.


public final class CFHTTPMessage: _CFKind, @unchecked Sendable {
    public var _cfType: CFTypeID { CFHTTPMessageGetTypeID() }
    fileprivate var isRequest: Bool, version = "HTTP/1.1", method: String?, url: URL?, code = 0, words = ""
    fileprivate var fields: [(name: String, value: String)] = [], body: [UInt8]?
    /// What came of a head that isn't whole yet
    fileprivate var head: [UInt8] = [], isWhole: Bool, isWrong = false
    fileprivate init(_ isRequest: Bool, _ isWhole: Bool) { (self.isRequest, self.isWhole) = (isRequest, isWhole) }
    fileprivate init(_ m: CFHTTPMessage) {
        (isRequest, version, method, url, code, words) = (m.isRequest, m.version, m.method, m.url, m.code, m.words)
        (fields, body, head, isWhole, isWrong) = (m.fields, m.body, m.head, m.isWhole, m.isWrong)
    }
    fileprivate func place(_ name: String) -> Int? { let n = name.lowercased(); return fields.firstIndex { $0.name.lowercased() == n } }
    fileprivate func field(_ name: String) -> String? { place(name).map { fields[$0].value } }
    /// How what is asked for is written in the first line
    fileprivate var target: String {
        guard let url else { return "/" }
        if url.host() == nil { return url.absoluteString }
        let p = url.path(percentEncoded: true)
        return (p.isEmpty ? "/" : p) + (url.query(percentEncoded: true).map { "?" + $0 } ?? "")
    }
    fileprivate var line: String { isRequest ? "\(method ?? "GET") \(target) \(version)" : "\(version) \(code) \(words)" }

    fileprivate func add(_ b: UnsafeBufferPointer<UInt8>) -> Bool {
        if isWrong { return false }
        if isWhole { body = (body ?? []) + b; return true }
        var from = max(0, head.count - 3)
        head += b
        // The head ends with an empty line.
        while let n = head[from...].firstIndex(of: 10) {
            let next = n + 1 < head.count && head[n + 1] == 13 ? n + 2 : n + 1
            if next < head.count, head[next] == 10 {
                let all = Array(head[..<n]), rest = Array(head[(next + 1)...])
                head = []
                guard read(all) else { isWrong = true; return false }
                isWhole = true
                if !rest.isEmpty { body = rest }
                return true
            }
            from = n + 1
        }
        return true
    }
    private func read(_ all: [UInt8]) -> Bool {
        func text(_ b: ArraySlice<UInt8>) -> String { String(validating: b, as: UTF8.self) ?? String(String.UnicodeScalarView(b.map { Unicode.Scalar($0) })) }
        var lines = all.split(separator: 10, omittingEmptySubsequences: false).map { $0.last == 13 ? $0.dropLast() : $0 }
        let first = text(lines.removeFirst())
        if isRequest {
            let parts = first.split(separator: " ", omittingEmptySubsequences: true).map(String.init)
            guard parts.count == 3, parts[2].hasPrefix("HTTP/") else { return false }
            (method, version) = (parts[0], parts[2])
            for l in lines { take(l, text) }
            let host = field("Host")
            url = parts[1].hasPrefix("/") ? URL(string: (host.map { "http://" + $0 } ?? "") + parts[1]) : URL(string: parts[1])
            return true
        }
        let parts = first.split(separator: " ", maxSplits: 2, omittingEmptySubsequences: true).map(String.init)
        guard parts.count > 1, parts[0].hasPrefix("HTTP/"), let n = Int(parts[1]) else { return false }
        (version, code, words) = (parts[0], n, parts.count > 2 ? parts[2] : "")
        for l in lines { take(l, text) }
        return true
    }
    private func take(_ l: ArraySlice<UInt8>, _ text: (ArraySlice<UInt8>) -> String) {
        func bare(_ s: ArraySlice<UInt8>) -> ArraySlice<UInt8> { var s = s.drop { $0 == 32 || $0 == 9 }; while let c = s.last, c == 32 || c == 9 { s.removeLast() }; return s }
        // A line that begins with a space goes on with the one before.
        if let c = l.first, c == 32 || c == 9 { if !fields.isEmpty { fields[fields.count - 1].value += " " + text(bare(l)) }; return }
        guard let colon = l.firstIndex(of: 58) else { return }
        let name = text(bare(l[..<colon])), value = text(bare(l[(colon + 1)...]))
        if let i = place(name) { fields[i].value += ", " + value } else { fields.append((name, value)) }
    }
    fileprivate var whole: [UInt8] {
        if !isWhole { return head }
        return Array((line + "\r\n" + fields.map { "\($0.name): \($0.value)\r\n" }.joined() + "\r\n").utf8) + (body ?? [])
    }
    fileprivate func set(_ name: String, _ value: String?) {
        if let i = place(name) { if let value { fields[i].value = value } else { fields.remove(at: i) } } else if let value { fields.append((name, value)) }
    }
}
public func CFHTTPMessageGetTypeID() -> CFTypeID { 78 }
public func CFHTTPMessageCreateRequest(_ a: CFAllocator?, _ method: CFString, _ url: CFURL, _ version: CFString) -> Unmanaged<CFHTTPMessage> {
    let m = CFHTTPMessage(true, true)
    (m.method, m.url, m.version) = (method as String, url as URL, version as String)
    return .passRetained(m)
}
public func CFHTTPMessageCreateResponse(_ a: CFAllocator?, _ code: CFIndex, _ words: CFString?, _ version: CFString) -> Unmanaged<CFHTTPMessage> {
    let m = CFHTTPMessage(false, true)
    (m.code, m.words, m.version) = (code, words as String? ?? said[code] ?? "", version as String)
    return .passRetained(m)
}
/// A number without words of its own has those of its hundred; 418 is a bad request.
private let said: [Int: String] = [100: "Continue", 101: "Switching Protocols", 200: "OK", 201: "Created", 202: "Accepted", 203: "Non-Authoritative Information", 204: "No Content", 205: "Reset Content", 206: "Partial Content", 207: "Multi-Status", 300: "Multiple Choices", 301: "Moved Permanently", 302: "Found", 303: "See Other", 304: "Not Modified", 305: "Use Proxy", 307: "Temporary Redirect", 308: "Permanent Redirect", 400: "Bad Request", 401: "Unauthorized", 402: "Payment Required", 403: "Forbidden", 404: "Not Found", 405: "Method Not Allowed", 406: "Not Acceptable", 407: "Proxy Authentication Required", 408: "Request Time-out", 409: "Conflict", 410: "Gone", 411: "Length Required", 412: "Precondition Failed", 413: "Request Entity Too Large", 414: "Request-URI Too Large", 415: "Unsupported Media Type", 416: "Requested range not satisfiable", 417: "Expectation Failed", 500: "Internal Server Error", 501: "Not Implemented", 502: "Bad Gateway", 503: "Service Unavailable", 504: "Gateway Time-out", 505: "HTTP Version not supported"]
public func CFHTTPMessageCreateEmpty(_ a: CFAllocator?, _ isRequest: Bool) -> Unmanaged<CFHTTPMessage> { .passRetained(CFHTTPMessage(isRequest, false)) }
public func CFHTTPMessageCreateCopy(_ a: CFAllocator?, _ m: CFHTTPMessage) -> Unmanaged<CFHTTPMessage> { .passRetained(CFHTTPMessage(m)) }
public func CFHTTPMessageIsRequest(_ m: CFHTTPMessage) -> Bool { m.isRequest }
public func CFHTTPMessageIsHeaderComplete(_ m: CFHTTPMessage) -> Bool { m.isWhole }
public func CFHTTPMessageAppendBytes(_ m: CFHTTPMessage, _ b: UnsafePointer<UInt8>, _ n: CFIndex) -> Bool { m.add(UnsafeBufferPointer(start: b, count: n)) }
public func CFHTTPMessageCopyVersion(_ m: CFHTTPMessage) -> Unmanaged<CFString> { .passRetained(m.version as CFString) }
public func CFHTTPMessageCopyBody(_ m: CFHTTPMessage) -> Unmanaged<CFData>? { m.body.map { .passRetained(Data($0) as CFData) } }
public func CFHTTPMessageSetBody(_ m: CFHTTPMessage, _ d: CFData) { m.body = (d as Data).array }
public func CFHTTPMessageCopyHeaderFieldValue(_ m: CFHTTPMessage, _ name: CFString) -> Unmanaged<CFString>? { m.field(name as String).map { .passRetained($0 as CFString) } }
public func CFHTTPMessageCopyAllHeaderFields(_ m: CFHTTPMessage) -> Unmanaged<CFDictionary>? { .passRetained(Dictionary(m.fields.map { ($0.name, $0.value) }) { a, _ in a } as CFDictionary) }
public func CFHTTPMessageSetHeaderFieldValue(_ m: CFHTTPMessage, _ name: CFString, _ value: CFString?) { m.set(name as String, value as String?) }
public func CFHTTPMessageCopySerializedMessage(_ m: CFHTTPMessage) -> Unmanaged<CFData>? { .passRetained(Data(m.whole) as CFData) }
public func CFHTTPMessageCopyRequestURL(_ m: CFHTTPMessage) -> Unmanaged<CFURL>? { m.isRequest ? m.url.map { .passRetained($0 as CFURL) } : nil }
public func CFHTTPMessageCopyRequestMethod(_ m: CFHTTPMessage) -> Unmanaged<CFString>? { m.isRequest ? m.method.map { .passRetained($0 as CFString) } : nil }
public func CFHTTPMessageGetResponseStatusCode(_ m: CFHTTPMessage) -> CFIndex { m.code }
public func CFHTTPMessageCopyResponseStatusLine(_ m: CFHTTPMessage) -> Unmanaged<CFString>? { !m.isRequest && m.isWhole ? .passRetained(m.line as CFString) : nil }

// MARK: Who is there

public let kCFHTTPAuthenticationSchemeBasic = "Basic" as CFString, kCFHTTPAuthenticationSchemeDigest = "Digest" as CFString, kCFHTTPAuthenticationSchemeNTLM = "NTLM" as CFString, kCFHTTPAuthenticationSchemeKerberos = "Kerberos" as CFString
public let kCFHTTPAuthenticationSchemeNegotiate = "Negotiate" as CFString, kCFHTTPAuthenticationSchemeNegotiate2 = "Negotiate2" as CFString, kCFHTTPAuthenticationSchemeXMobileMeAuthToken = "X-MobileMe-AuthToken" as CFString
public let kCFHTTPAuthenticationUsername = "kCFHTTPAuthenticationUsername" as CFString, kCFHTTPAuthenticationPassword = "kCFHTTPAuthenticationPassword" as CFString, kCFHTTPAuthenticationAccountDomain = "kCFHTTPAuthenticationAccountDomain" as CFString
@_foreign public enum CFStreamErrorHTTPAuthentication: Int32, Sendable { case typeUnsupported = -1000, badUserName = -1001, badPassword = -1002 }

/// What a server that refused asks for
public final class CFHTTPAuthentication: _CFKind, @unchecked Sendable {
    public var _cfType: CFTypeID { CFHTTPAuthenticationGetTypeID() }
    fileprivate let offer: Offer?, isProxy: Bool, domains: [URL]
    fileprivate var login: Login?
    fileprivate init(_ m: CFHTTPMessage) {
        isProxy = m.code == 407
        // The strongest of what is offered
        let all = m.field(isProxy ? "Proxy-Authenticate" : "WWW-Authenticate").map { Offer.all($0) } ?? []
        offer = ["negotiate", "ntlm", "digest", "basic"].lazy.compactMap { n in all.first { $0.scheme == n } }.first
        domains = offer?.parts["domain"]?.split(separator: " ").compactMap { URL(string: String($0)) } ?? []
    }
    fileprivate var method: String { offer.map { ["basic": "Basic", "digest": "Digest", "ntlm": "NTLM", "negotiate": "Negotiate"][$0.scheme]! } ?? "" }
    fileprivate func apply(_ m: CFHTTPMessage, _ user: String?, _ word: String?) -> CFStreamErrorHTTPAuthentication? {
        guard let offer else { return .typeUnsupported }
        if offer.scheme == "ntlm" || offer.scheme == "negotiate" { unready("CFHTTPMessageApplyCredentials with \(method)") }
        guard let user else { return .badUserName }
        guard let word else { return .badPassword }
        if login == nil || login!.user != user || login!.password != word { login = Login(offer, URLCredential(user: user, password: word, persistence: .none)) }
        m.set(isProxy ? "Proxy-Authorization" : "Authorization", login!.field(m.method ?? "GET", m.target))
        return nil
    }
}
private func wrong(_ e: UnsafeMutablePointer<CFStreamError>?, _ n: CFStreamErrorHTTPAuthentication?) -> Bool {
    if let n { e?.pointee = CFStreamError(domain: kCFStreamErrorDomainHTTP, error: n.rawValue) }
    return n == nil
}
public func CFHTTPAuthenticationGetTypeID() -> CFTypeID { 79 }
public func CFHTTPAuthenticationCreateFromResponse(_ a: CFAllocator?, _ m: CFHTTPMessage) -> Unmanaged<CFHTTPAuthentication> { .passRetained(CFHTTPAuthentication(m)) }
public func CFHTTPAuthenticationIsValid(_ a: CFHTTPAuthentication, _ e: UnsafeMutablePointer<CFStreamError>?) -> Bool { wrong(e, a.offer == nil ? .typeUnsupported : nil) }
public func CFHTTPAuthenticationAppliesToRequest(_ a: CFHTTPAuthentication, _ m: CFHTTPMessage) -> Bool { a.offer != nil }
public func CFHTTPAuthenticationRequiresOrderedRequests(_ a: CFHTTPAuthentication) -> Bool { ["ntlm", "negotiate"].contains(a.offer?.scheme) }
public func CFHTTPAuthenticationRequiresUserNameAndPassword(_ a: CFHTTPAuthentication) -> Bool { a.offer != nil && a.offer!.scheme != "negotiate" }
public func CFHTTPAuthenticationRequiresAccountDomain(_ a: CFHTTPAuthentication) -> Bool { a.offer?.scheme == "ntlm" }
public func CFHTTPAuthenticationCopyRealm(_ a: CFHTTPAuthentication) -> Unmanaged<CFString> { .passRetained((a.offer?.parts["realm"] ?? "") as CFString) }
public func CFHTTPAuthenticationCopyMethod(_ a: CFHTTPAuthentication) -> Unmanaged<CFString> { .passRetained(a.method as CFString) }
public func CFHTTPAuthenticationCopyDomains(_ a: CFHTTPAuthentication) -> Unmanaged<CFArray> { .passRetained(a.domains as CFArray) }
public func CFHTTPMessageApplyCredentials(_ m: CFHTTPMessage, _ a: CFHTTPAuthentication, _ user: CFString?, _ word: CFString?, _ e: UnsafeMutablePointer<CFStreamError>?) -> Bool { wrong(e, a.apply(m, user as String?, word as String?)) }
public func CFHTTPMessageApplyCredentialDictionary(_ m: CFHTTPMessage, _ a: CFHTTPAuthentication, _ d: CFDictionary, _ e: UnsafeMutablePointer<CFStreamError>?) -> Bool {
    let d = d as? [String: Any]
    return wrong(e, a.apply(m, d?[kCFHTTPAuthenticationUsername as String] as? String, d?[kCFHTTPAuthenticationPassword as String] as? String))
}
public func CFHTTPMessageAddAuthentication(_ m: CFHTTPMessage, _ refusal: CFHTTPMessage?, _ user: CFString, _ word: CFString, _ scheme: CFString?, _ forProxy: Bool) -> Bool {
    if let refusal {
        let a = CFHTTPAuthentication(refusal)
        if let scheme, a.method.lowercased() != (scheme as String).lowercased() { return false }
        return a.apply(m, user as String, word as String) == nil
    }
    // Without an answer to go by there is only what needs none.
    guard (scheme as String? ?? "Basic").lowercased() == "basic" else { return false }
    m.set(forProxy ? "Proxy-Authorization" : "Authorization", "Basic " + Data("\(user as String):\(word as String)".utf8).base64EncodedString())
    return true
}
