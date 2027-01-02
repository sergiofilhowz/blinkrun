@_exported import Foundation

// The network as C has it: the words of a request or an answer one by one, and which proxies there are (none).

public let kCFHTTPVersion1_0 = "HTTP/1.0" as CFString, kCFHTTPVersion1_1 = "HTTP/1.1" as CFString, kCFHTTPVersion2_0 = "HTTP/2.0" as CFString, kCFHTTPVersion3_0 = "HTTP/3.0" as CFString
public let kCFHTTPAuthenticationSchemeBasic = "Basic" as CFString, kCFHTTPAuthenticationSchemeDigest = "Digest" as CFString, kCFHTTPAuthenticationSchemeNTLM = "NTLM" as CFString
public let kCFProxyTypeKey = "kCFProxyTypeKey" as CFString, kCFProxyTypeNone = "kCFProxyTypeNone" as CFString, kCFProxyTypeHTTP = "kCFProxyTypeHTTP" as CFString, kCFProxyTypeHTTPS = "kCFProxyTypeHTTPS" as CFString, kCFProxyTypeSOCKS = "kCFProxyTypeSOCKS" as CFString, kCFProxyTypeAutoConfigurationURL = "kCFProxyTypeAutoConfigurationURL" as CFString, kCFProxyTypeAutoConfigurationJavaScript = "kCFProxyTypeAutoConfigurationJavaScript" as CFString
public let kCFProxyHostNameKey = "kCFProxyHostNameKey" as CFString, kCFProxyPortNumberKey = "kCFProxyPortNumberKey" as CFString, kCFProxyAutoConfigurationURLKey = "kCFProxyAutoConfigurationURLKey" as CFString, kCFProxyUsernameKey = "kCFProxyUsernameKey" as CFString, kCFProxyPasswordKey = "kCFProxyPasswordKey" as CFString
public let kCFNetworkProxiesHTTPEnable = "HTTPEnable" as CFString, kCFNetworkProxiesHTTPProxy = "HTTPProxy" as CFString, kCFNetworkProxiesHTTPPort = "HTTPPort" as CFString, kCFNetworkProxiesProxyAutoConfigEnable = "ProxyAutoConfigEnable" as CFString, kCFNetworkProxiesProxyAutoConfigURLString = "ProxyAutoConfigURLString" as CFString, kCFNetworkProxiesProxyAutoConfigJavaScript = "ProxyAutoConfigJavaScript" as CFString
public func CFNetworkCopySystemProxySettings() -> Unmanaged<CFDictionary>? { .passRetained([:] as CFDictionary) }
public func CFNetworkCopyProxiesForURL(_ u: CFURL, _ s: CFDictionary) -> Unmanaged<CFArray> { .passRetained([[kCFProxyTypeKey as String: kCFProxyTypeNone as String]] as CFArray) }

/// A request or an answer that is put together word by word
public final class CFHTTPMessage: Hashable, @unchecked Sendable {
    let isRequest: Bool
    var method = "GET", url: URL?, code = 200, status = "", version = "HTTP/1.1", fields: [(String, String)] = [], body = Data(), raw = Data(), isWhole = true
    init(_ r: Bool) { isRequest = r }
    public static func == (a: CFHTTPMessage, b: CFHTTPMessage) -> Bool { a === b }
    public func hash(into h: inout Hasher) { h.combine(ObjectIdentifier(self)) }
    var head: String {
        let path = url.map { u in (u.path(percentEncoded: true).isEmpty ? "/" : u.path(percentEncoded: true)) + (u.query(percentEncoded: true).map { "?" + $0 } ?? "") } ?? "/"
        return (isRequest ? "\(method) \(path) \(version)\r\n" : "\(version) \(code) \(status)\r\n") + fields.map { "\($0.0): \($0.1)\r\n" }.joined() + "\r\n"
    }
    /// Reads what came so far; the head ends with an empty line.
    func read() -> Bool {
        guard let end = raw.range(of: Data("\r\n\r\n".utf8)) else { return true }
        let lines = String(decoding: raw[raw.startIndex..<end.lowerBound], as: UTF8.self).components(separatedBy: "\r\n"), first = lines[0].split(separator: " ", maxSplits: 2).map(String.init)
        guard first.count >= 2 else { return false }
        if isRequest { (method, url, version) = (first[0], URL(string: first[1]), first.count > 2 ? first[2] : "HTTP/1.0") } else { guard let c = Int(first[1]) else { return false }; (version, code, status) = (first[0], c, first.count > 2 ? first[2] : "") }
        fields = lines.dropFirst().compactMap { l in l.firstIndex(of: ":").map { (String(l[..<$0]), l[l.index(after: $0)...].trimmingCharacters(in: .whitespaces)) } }
        (body, isWhole) = (Data(raw[end.upperBound...]), true)
        return true
    }
}
public func CFHTTPMessageCreateRequest(_ a: CFAllocator?, _ method: CFString, _ u: CFURL, _ v: CFString) -> Unmanaged<CFHTTPMessage> { let m = CFHTTPMessage(true); (m.method, m.url, m.version) = (method as String, u as URL, v as String); return .passRetained(m) }
public func CFHTTPMessageCreateResponse(_ a: CFAllocator?, _ code: CFIndex, _ s: CFString?, _ v: CFString) -> Unmanaged<CFHTTPMessage> { let m = CFHTTPMessage(false); (m.code, m.status, m.version) = (code, s as String? ?? HTTPURLResponse.localizedString(forStatusCode: code), v as String); return .passRetained(m) }
public func CFHTTPMessageCreateEmpty(_ a: CFAllocator?, _ isRequest: Bool) -> Unmanaged<CFHTTPMessage> { let m = CFHTTPMessage(isRequest); m.isWhole = false; return .passRetained(m) }
public func CFHTTPMessageAppendBytes(_ m: CFHTTPMessage, _ p: UnsafePointer<UInt8>, _ n: CFIndex) -> Bool { if m.isWhole { m.body.append(p, count: n); return true }; m.raw.append(p, count: n); return m.read() }
public func CFHTTPMessageIsHeaderComplete(_ m: CFHTTPMessage) -> Bool { m.isWhole }
public func CFHTTPMessageIsRequest(_ m: CFHTTPMessage) -> Bool { m.isRequest }
public func CFHTTPMessageSetHeaderFieldValue(_ m: CFHTTPMessage, _ k: CFString, _ v: CFString?) { let k = k as String; let i = m.fields.firstIndex { $0.0.lowercased() == k.lowercased() }; if let v = v as String? { if let i { m.fields[i].1 = v } else { m.fields.append((k, v)) } } else if let i { m.fields.remove(at: i) } }
public func CFHTTPMessageCopyHeaderFieldValue(_ m: CFHTTPMessage, _ k: CFString) -> Unmanaged<CFString>? { let k = (k as String).lowercased(); return m.fields.first { $0.0.lowercased() == k }.map { .passRetained($0.1 as CFString) } }
public func CFHTTPMessageCopyAllHeaderFields(_ m: CFHTTPMessage) -> Unmanaged<CFDictionary>? { .passRetained(Dictionary(m.fields, uniquingKeysWith: { $0 + ", " + $1 }) as CFDictionary) }
public func CFHTTPMessageSetBody(_ m: CFHTTPMessage, _ d: CFData) { m.body = d as Data }
public func CFHTTPMessageCopyBody(_ m: CFHTTPMessage) -> Unmanaged<CFData>? { m.body.isEmpty ? nil : .passRetained(m.body as CFData) }
public func CFHTTPMessageCopyRequestURL(_ m: CFHTTPMessage) -> Unmanaged<CFURL>? { m.url.map { .passRetained($0 as CFURL) } }
public func CFHTTPMessageCopyRequestMethod(_ m: CFHTTPMessage) -> Unmanaged<CFString>? { m.isRequest ? .passRetained(m.method as CFString) : nil }
public func CFHTTPMessageCopyVersion(_ m: CFHTTPMessage) -> Unmanaged<CFString> { .passRetained(m.version as CFString) }
public func CFHTTPMessageGetResponseStatusCode(_ m: CFHTTPMessage) -> CFIndex { m.isRequest ? 0 : m.code }
public func CFHTTPMessageCopyResponseStatusLine(_ m: CFHTTPMessage) -> Unmanaged<CFString>? { m.isRequest ? nil : .passRetained("\(m.version) \(m.code) \(m.status)" as CFString) }
public func CFHTTPMessageCopySerializedMessage(_ m: CFHTTPMessage) -> Unmanaged<CFData>? { m.isWhole ? .passRetained((Data(m.head.utf8) + m.body) as CFData) : nil }
public func CFHTTPMessageAddAuthentication(_ m: CFHTTPMessage, _ failed: CFHTTPMessage?, _ user: CFString, _ word: CFString, _ scheme: CFString?, _ forProxy: Bool) -> Bool {
    guard scheme == nil || scheme! as String == "Basic" else { unready("CFHTTPMessageAddAuthentication with \(scheme! as String)") }
    CFHTTPMessageSetHeaderFieldValue(m, (forProxy ? "Proxy-Authorization" : "Authorization") as CFString, "Basic \(Data("\(user as String):\(word as String)".utf8).base64EncodedString())" as CFString)
    return true
}
