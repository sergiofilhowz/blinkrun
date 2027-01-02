import Native

// Core Foundation's messages of HTTP: built by hand, or read out of bytes as they come; and how one says who is there. All of it as
// Apple's answers, what it takes for a message included. Only the order of the fields isn't the same: there it is one of hashes.

public final class CFHTTPMessage: _CFKind, _CFAlone, @unchecked Sendable {
    public var _cfType: CFTypeID { CFHTTPMessageGetTypeID() }
    fileprivate let isRequest: Bool
    fileprivate var version: String?, method: String?, target: String?, url: URL?, code = 200, line = ""
    fileprivate var fields: [(name: String, value: String)] = [], body: [UInt8]?
    /// The beginning of a line whose end hasn't come
    private var rest: [UInt8] = []
    /// Whether the first line is there, and whether the head is, after which all is the body's
    private var begun: Bool, fed = false
    fileprivate var isWhole = false
    fileprivate init(_ isRequest: Bool, begun: Bool) { (self.isRequest, self.begun) = (isRequest, begun) }
    fileprivate init(_ m: CFHTTPMessage) {
        (isRequest, version, method, target, url, code, line) = (m.isRequest, m.version, m.method, m.target, m.url, m.code, m.line)
        (fields, body, rest, begun, fed, isWhole) = (m.fields, m.body, m.rest, m.begun, m.fed, m.isWhole)
    }
    private func place(_ name: String) -> Int? { let n = name.lowercased(); return fields.firstIndex { $0.name.lowercased() == n } }
    fileprivate func field(_ name: String) -> String? { place(name).map { fields[$0].value } }

    fileprivate func add(_ b: UnsafeBufferPointer<UInt8>) {
        if isWhole { body = (body ?? []) + b; return }
        fed = true
        var from = rest.count, at = 0
        rest += b
        while !isWhole, let n = rest[from...].firstIndex(of: 10) { read(at, n, n + 1); (from, at) = (n + 1, n + 1) }
        rest.removeFirst(min(at, rest.count))
        if isWhole, !rest.isEmpty { (body, rest) = ((body ?? []) + rest, []) }
    }
    /// The head ends here, whatever there is of it: who asks for the message or its body has that done.
    fileprivate func end() {
        if isWhole { return }
        if fed {
            rest.append(10)
            read(0, rest.count - 1, rest.count)
            if !isWhole || body == nil { body = body ?? [] } else { body!.removeLast() }
            rest = []
        }
        isWhole = true
    }
    /// One line of the head
    private func read(_ from: Int, _ to: Int, _ next: Int) {
        let l = rest[from..<(to > from && rest[to - 1] == 13 ? to - 1 : to)]
        if begun {
            if l.isEmpty { isWhole = true } else { take(l) }
            return
        }
        begun = true
        if isRequest {
            if l.isEmpty { isWhole = true; return }
            guard let a = l.firstIndex(of: 32), let z = l.lastIndex(of: 32), a < z else { return }
            (method, target, version) = (text(l[..<a]), text(l[(a + 1)..<z]), text(l[(z + 1)...]))
        } else {
            // `HTTP/1.1 200 OK`. What begins otherwise is none of it, but all body.
            let t = Array(l)
            func digit(_ i: Int) -> Bool { i < t.count && t[i] >= 48 && t[i] <= 57 }
            var i = 8
            while i < t.count, t[i] == 32 { i += 1 }
            guard t.count > 8, text(t[..<5]).uppercased() == "HTTP/", digit(5), t[6] == 46, digit(7), t[8] == 32, digit(i), digit(i + 1), digit(i + 2), i + 3 == t.count || t[i + 3] == 32 else { (isWhole, body) = (true, Array(rest[from..<next])); return }
            code = Int(t[i] - 48) * 100 + Int(t[i + 1] - 48) * 10 + Int(t[i + 2] - 48)
            (version, line) = (text(t[..<8]).uppercased(), text(l[...(l.lastIndex { $0 != 32 })!]))
        }
    }
    private func text(_ b: ArraySlice<UInt8>) -> String { String(String.UnicodeScalarView(b.map { Unicode.Scalar($0) })) }
    private func take(_ l: ArraySlice<UInt8>) {
        func bare(_ s: ArraySlice<UInt8>) -> ArraySlice<UInt8> { var s = s.drop { $0 == 32 || $0 == 9 }; while let c = s.last, c == 32 || c == 9 { s.removeLast() }; return s }
        // A line that begins with a space goes on with the one before, with all its spaces.
        if l.first == 32 || l.first == 9 { if !fields.isEmpty { fields[fields.count - 1].value += text(l) }; return }
        guard let colon = l.firstIndex(of: 58) else { return }
        let name = known(text(bare(l[..<colon]))), value = text(bare(l[(colon + 1)...]))
        if name.isEmpty { return }
        if let i = place(name) { fields[i] = (name, fields[i].value + ", " + value) } else { fields.append((name, value)) }
    }
    fileprivate func set(_ name: String, _ value: String?) {
        guard let value else { if let i = place(name) { fields.remove(at: i) }; return }
        // A line may only end within a value where the next one begins with a space.
        var u = Array(value.utf8)[...]
        while let n = u.firstIndex(where: { $0 == 10 || $0 == 13 }) {
            guard u[n] == 13, n + 2 < u.endIndex, u[n + 1] == 10, u[n + 2] == 32 || u[n + 2] == 9 else { return }
            u = u[(n + 3)...]
        }
        if let i = place(name) { fields[i] = (known(name), value) } else { fields.append((known(name), value)) }
    }
    /// What the request is for, as its head and its server's name have it
    fileprivate var address: URL? {
        guard let target else { return url }
        if let u = URL(string: target), u.scheme != nil { return u }
        return URL(string: (field("Host").map { "http://" + $0 } ?? "fake://host") + (target.hasPrefix("/") ? "" : "/") + target)
    }
    fileprivate var whole: [UInt8]? {
        end()
        // Of what isn't a message only this is left.
        if !isRequest, version == nil { return [13, 10, 13, 10] }
        var first = line
        if isRequest {
            guard let method, let version else { return nil }
            var t = target ?? ""
            if let u = target == nil ? url : URL(string: t).flatMap({ $0.scheme == nil ? nil : $0 }) {
                let p = u.path(percentEncoded: true)
                t = !p.hasPrefix("/") && u.host() == nil ? u.absoluteString : (p.isEmpty ? "/" : p) + (u.query(percentEncoded: true).map { "?" + $0 } ?? "")
            } else if !t.hasPrefix("/") { t = "/" + t }
            first = "\(method) \(t) \(version)"
        }
        let host = fields.filter { $0.name == "Host" }, others = fields.filter { $0.name != "Host" }
        return (first + "\r\n" + (host + others).map { "\($0.name): \($0.value)\r\n" }.joined() + "\r\n").unicodeScalars.compactMap { UInt8(exactly: $0.value) } + (body ?? [])
    }
}
/// The names that are always written in one way; any other stays as it was given.
private let knownNames: [String: String] = Dictionary(uniqueKeysWithValues: """
    Accept Accept-Encoding Accept-Language Accept-Ranges Access-Control-Allow-Origin Age Alt-Svc Authorization Cache-Control Connection Content-Disposition Content-Encoding Content-Language Content-Length \
    Content-Location Content-Type Cookie Date Etag Expect Expires Host If-Modified-Since If-None-Match If-Range Keep-Alive Last-Modified Link Location Origin Pragma Priority Proxy-Authenticate \
    Proxy-Authorization Proxy-Connection Range Referer Sec-WebSocket-Accept Sec-WebSocket-Extensions Sec-WebSocket-Key Sec-WebSocket-Protocol Sec-WebSocket-Version Server Set-Cookie Set-Cookie2 Status \
    Strict-Transport-Security Transfer-Encoding Upgrade User-Agent Vary Via Www-Authenticate
    """.split(separator: " ").map { ($0.lowercased(), String($0)) })
private func known(_ name: String) -> String { knownNames[name.lowercased()] ?? name }

public func CFHTTPMessageGetTypeID() -> CFTypeID { 78 }
public func CFHTTPMessageCreateRequest(_ a: CFAllocator?, _ method: CFString, _ url: CFURL, _ version: CFString) -> Unmanaged<CFHTTPMessage> {
    let m = CFHTTPMessage(true, begun: true), name = method as String, big = name.uppercased()
    (m.method, m.url, m.version) = (["GET", "HEAD", "POST", "PUT", "DELETE", "OPTIONS", "TRACE", "CONNECT", "PATCH"].contains(big) ? big : name, url as URL, version as String)
    return .passRetained(m)
}
public func CFHTTPMessageCreateResponse(_ a: CFAllocator?, _ code: CFIndex, _ words: CFString?, _ version: CFString) -> Unmanaged<CFHTTPMessage> {
    let m = CFHTTPMessage(false, begun: true)
    // There are ten bits for the number, and three digits.
    (m.code, m.version) = (code & 1023, version as String)
    let d = String(m.code % 1000)
    m.line = "\(version as String) " + String(repeating: "0", count: 3 - d.count) + d + " " + (words as String? ?? said[m.code] ?? said[min(max(m.code / 100, 1), 5) * 100]!)
    return .passRetained(m)
}
/// A number without words of its own has those of its hundred; 418 is a bad request.
private let said: [Int: String] = [100: "Continue", 101: "Switching Protocols", 200: "OK", 201: "Created", 202: "Accepted", 203: "Non-Authoritative Information", 204: "No Content", 205: "Reset Content", 206: "Partial Content", 207: "Multi-Status", 300: "Multiple Choices", 301: "Moved Permanently", 302: "Found", 303: "See Other", 304: "Not Modified", 305: "Use Proxy", 307: "Temporary Redirect", 308: "Permanent Redirect", 400: "Bad Request", 401: "Unauthorized", 402: "Payment Required", 403: "Forbidden", 404: "Not Found", 405: "Method Not Allowed", 406: "Not Acceptable", 407: "Proxy Authentication Required", 408: "Request Time-out", 409: "Conflict", 410: "Gone", 411: "Length Required", 412: "Precondition Failed", 413: "Request Entity Too Large", 414: "Request-URI Too Large", 415: "Unsupported Media Type", 416: "Requested range not satisfiable", 417: "Expectation Failed", 500: "Internal Server Error", 501: "Not Implemented", 502: "Bad Gateway", 503: "Service Unavailable", 504: "Gateway Time-out", 505: "HTTP Version not supported"]
public func CFHTTPMessageCreateEmpty(_ a: CFAllocator?, _ isRequest: Bool) -> Unmanaged<CFHTTPMessage> { .passRetained(CFHTTPMessage(isRequest, begun: false)) }
public func CFHTTPMessageCreateCopy(_ a: CFAllocator?, _ m: CFHTTPMessage) -> Unmanaged<CFHTTPMessage> { .passRetained(CFHTTPMessage(m)) }
public func CFHTTPMessageIsRequest(_ m: CFHTTPMessage) -> Bool { m.isRequest }
public func CFHTTPMessageIsHeaderComplete(_ m: CFHTTPMessage) -> Bool { m.isWhole }
public func CFHTTPMessageAppendBytes(_ m: CFHTTPMessage, _ b: UnsafePointer<UInt8>, _ n: CFIndex) -> Bool { m.add(UnsafeBufferPointer(start: b, count: n)); return true }
public func CFHTTPMessageCopyVersion(_ m: CFHTTPMessage) -> Unmanaged<CFString>! { m.version.map { .passRetained($0 as CFString) } }
public func CFHTTPMessageCopyBody(_ m: CFHTTPMessage) -> Unmanaged<CFData>? { m.end(); return m.body.map { .passRetained(Data($0) as CFData) } }
public func CFHTTPMessageSetBody(_ m: CFHTTPMessage, _ d: CFData) { m.end(); m.body = (d as Data).array }
public func CFHTTPMessageCopyHeaderFieldValue(_ m: CFHTTPMessage, _ name: CFString) -> Unmanaged<CFString>? { m.field(name as String).map { .passRetained($0 as CFString) } }
public func CFHTTPMessageCopyAllHeaderFields(_ m: CFHTTPMessage) -> Unmanaged<CFDictionary>? { .passRetained(Dictionary(m.fields.map { ($0.name, $0.value) }) { a, _ in a } as CFDictionary) }
public func CFHTTPMessageSetHeaderFieldValue(_ m: CFHTTPMessage, _ name: CFString, _ value: CFString?) { m.set(name as String, value as String?) }
public func CFHTTPMessageCopySerializedMessage(_ m: CFHTTPMessage) -> Unmanaged<CFData>? { m.whole.map { .passRetained(Data($0) as CFData) } }
public func CFHTTPMessageCopyRequestURL(_ m: CFHTTPMessage) -> Unmanaged<CFURL>? { m.isRequest ? m.address.map { .passRetained($0 as CFURL) } : nil }
public func CFHTTPMessageCopyRequestMethod(_ m: CFHTTPMessage) -> Unmanaged<CFString>? { m.isRequest ? m.method.map { .passRetained($0 as CFString) } : nil }
public func CFHTTPMessageGetResponseStatusCode(_ m: CFHTTPMessage) -> CFIndex { m.code }
public func CFHTTPMessageCopyResponseStatusLine(_ m: CFHTTPMessage) -> Unmanaged<CFString>? { m.isRequest ? nil : .passRetained(m.line as CFString) }

// MARK: Who is there

public let kCFHTTPAuthenticationSchemeBasic = "Basic" as CFString, kCFHTTPAuthenticationSchemeDigest = "Digest" as CFString, kCFHTTPAuthenticationSchemeNTLM = "NTLM" as CFString, kCFHTTPAuthenticationSchemeKerberos = "Kerberos" as CFString
public let kCFHTTPAuthenticationSchemeNegotiate = "Negotiate" as CFString, kCFHTTPAuthenticationSchemeNegotiate2 = "Negotiate2" as CFString, kCFHTTPAuthenticationSchemeXMobileMeAuthToken = "X-MobileMe-AuthToken" as CFString
public let kCFHTTPAuthenticationUsername = "kCFHTTPAuthenticationUsername" as CFString, kCFHTTPAuthenticationPassword = "kCFHTTPAuthenticationPassword" as CFString, kCFHTTPAuthenticationAccountDomain = "kCFHTTPAuthenticationAccountDomain" as CFString
@_foreign public enum CFStreamErrorHTTPAuthentication: Int32, Sendable { case typeUnsupported = -1000, badUserName = -1001, badPassword = -1002 }

/// What a server that refused asks for. Apple's knows it only of an answer that it loaded itself, by streams that aren't here: one that was
/// read by hand has no address, and who is there can't be said to it.
public final class CFHTTPAuthentication: _CFKind, _CFAlone, @unchecked Sendable {
    public var _cfType: CFTypeID { CFHTTPAuthenticationGetTypeID() }
    fileprivate let isProxy: Bool, asks: Bool
    fileprivate init(_ m: CFHTTPMessage) { isProxy = m.code == 407; asks = m.field(isProxy ? "Proxy-Authenticate" : "WWW-Authenticate") != nil }
}
private func refuse(_ a: CFHTTPAuthentication, _ e: UnsafeMutablePointer<CFStreamError>?) -> Bool {
    e?.pointee = CFStreamError(domain: CFIndex(kCFStreamErrorDomainHTTP), error: a.asks ? CFStreamErrorHTTPAuthentication.typeUnsupported.rawValue : -1)
    return false
}
public func CFHTTPAuthenticationGetTypeID() -> CFTypeID { 79 }
public func CFHTTPAuthenticationCreateFromResponse(_ a: CFAllocator?, _ m: CFHTTPMessage) -> Unmanaged<CFHTTPAuthentication> { .passRetained(CFHTTPAuthentication(m)) }
public func CFHTTPAuthenticationIsValid(_ a: CFHTTPAuthentication, _ e: UnsafeMutablePointer<CFStreamError>?) -> Bool { refuse(a, e) }
public func CFHTTPAuthenticationAppliesToRequest(_ a: CFHTTPAuthentication, _ m: CFHTTPMessage) -> Bool { a.isProxy || !a.asks }
public func CFHTTPAuthenticationRequiresOrderedRequests(_ a: CFHTTPAuthentication) -> Bool { false }
public func CFHTTPAuthenticationRequiresUserNameAndPassword(_ a: CFHTTPAuthentication) -> Bool { true }
public func CFHTTPAuthenticationRequiresAccountDomain(_ a: CFHTTPAuthentication) -> Bool { false }
public func CFHTTPAuthenticationCopyRealm(_ a: CFHTTPAuthentication) -> Unmanaged<CFString> { unready("CFHTTPAuthenticationCopyRealm of one that isn't valid") }
public func CFHTTPAuthenticationCopyMethod(_ a: CFHTTPAuthentication) -> Unmanaged<CFString> { unready("CFHTTPAuthenticationCopyMethod of one that isn't valid") }
public func CFHTTPAuthenticationCopyDomains(_ a: CFHTTPAuthentication) -> Unmanaged<CFArray> { unready("CFHTTPAuthenticationCopyDomains of one that isn't valid") }
public func CFHTTPMessageApplyCredentials(_ m: CFHTTPMessage, _ a: CFHTTPAuthentication, _ user: CFString?, _ word: CFString?, _ e: UnsafeMutablePointer<CFStreamError>?) -> Bool { refuse(a, e) }
public func CFHTTPMessageApplyCredentialDictionary(_ m: CFHTTPMessage, _ a: CFHTTPAuthentication, _ d: CFDictionary, _ e: UnsafeMutablePointer<CFStreamError>?) -> Bool { refuse(a, e) }
public func CFHTTPMessageAddAuthentication(_ m: CFHTTPMessage, _ refusal: CFHTTPMessage?, _ user: CFString, _ word: CFString, _ scheme: CFString?, _ forProxy: Bool) -> Bool {
    // Without an answer to go by there is only what needs none.
    guard refusal == nil, (scheme as String?)?.lowercased() == "basic" else { return false }
    m.set(forProxy ? "Proxy-Authorization" : "Authorization", "Basic " + Data("\(user as String):\(word as String)".utf8).base64EncodedString())
    return true
}
