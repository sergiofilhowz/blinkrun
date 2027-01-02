import Native

// The servers that stand between: what the phone's settings say of them, and which of them are for an address. What a
// session does with them was compared with Apple's in `proxies` and `proxies-2`.

public let kCFProxyTypeKey = "kCFProxyTypeKey" as CFString, kCFProxyHostNameKey = "kCFProxyHostNameKey" as CFString, kCFProxyPortNumberKey = "kCFProxyPortNumberKey" as CFString
public let kCFProxyAutoConfigurationURLKey = "kCFProxyAutoConfigurationURLKey" as CFString, kCFProxyAutoConfigurationJavaScriptKey = "kCFProxyAutoConfigurationJavaScriptKey" as CFString, kCFProxyAutoConfigurationHTTPResponseKey = "kCFProxyAutoConfigurationHTTPResponseKey" as CFString
public let kCFProxyUsernameKey = "kCFProxyUsernameKey" as CFString, kCFProxyPasswordKey = "kCFProxyPasswordKey" as CFString
public let kCFProxyTypeNone = "kCFProxyTypeNone" as CFString, kCFProxyTypeHTTP = "kCFProxyTypeHTTP" as CFString, kCFProxyTypeHTTPS = "kCFProxyTypeHTTPS" as CFString, kCFProxyTypeSOCKS = "kCFProxyTypeSOCKS" as CFString, kCFProxyTypeFTP = "kCFProxyTypeFTP" as CFString
public let kCFProxyTypeAutoConfigurationURL = "kCFProxyTypeAutoConfigurationURL" as CFString, kCFProxyTypeAutoConfigurationJavaScript = "kCFProxyTypeAutoConfigurationJavaScript" as CFString
public let kCFNetworkProxiesHTTPEnable = "HTTPEnable" as CFString, kCFNetworkProxiesHTTPPort = "HTTPPort" as CFString, kCFNetworkProxiesHTTPProxy = "HTTPProxy" as CFString
public let kCFNetworkProxiesProxyAutoConfigEnable = "ProxyAutoConfigEnable" as CFString, kCFNetworkProxiesProxyAutoConfigURLString = "ProxyAutoConfigURLString" as CFString, kCFNetworkProxiesProxyAutoConfigJavaScript = "ProxyAutoConfigJavaScript" as CFString

public let kCFStreamPropertyHTTPProxyHost = "HTTPProxy" as CFString, kCFStreamPropertyHTTPProxyPort = "HTTPPort" as CFString, kCFStreamPropertyHTTPSProxyHost = "HTTPSProxy" as CFString, kCFStreamPropertyHTTPSProxyPort = "HTTPSPort" as CFString

/// This phone has none, on the one way that it goes out by.
public func CFNetworkCopySystemProxySettings() -> Unmanaged<CFDictionary>? {
    let plain: [String: Any] = ["ExceptionsList": ["*.local", "169.254/16"], "FTPPassive": 1]
    return .passRetained(plain.merging(["__SCOPED__": ["en0": plain]]) { a, _ in a } as CFDictionary)
}
public func CFNetworkCopyProxiesForURL(_ url: CFURL, _ settings: CFDictionary) -> Unmanaged<CFArray> { .passRetained(between(url as URL, settings as? [String: Any] ?? [:]) as CFArray) }
private func between(_ url: URL, _ d: [String: Any]) -> [[String: Any]] {
    let scheme = url.scheme?.lowercased() ?? "", host = (url.host() ?? "").lowercased(), none: [String: Any] = [kCFProxyTypeKey as String: kCFProxyTypeNone]
    func on(_ k: String) -> Bool { (d[k + "Enable"] as? NSNumber)?.boolValue ?? false }
    func one(_ k: String, _ kind: CFString) -> [String: Any]? {
        guard on(k), let h = d[k + "Proxy"] as? String else { return nil }
        var all: [String: Any] = [kCFProxyTypeKey as String: kind, kCFProxyHostNameKey as String: h, kCFProxyPortNumberKey as String: d[k + "Port"] as? NSNumber ?? NSNumber(value: k == "HTTP" ? 80 : k == "HTTPS" ? 443 : 1080)]
        for (own, other) in [(kCFProxyUsernameKey as String, "User"), (kCFProxyPasswordKey as String, "Password")] { if let v = d[own] as? String ?? d[k + other] as? String { all[own] = v } }
        return all
    }
    func covers(_ p: String) -> Bool {
        let p = p.lowercased()
        if let slash = p.firstIndex(of: "/"), let bits = Int(p[p.index(after: slash)...]) {
            let net = p[..<slash].split(separator: ".").compactMap { UInt32($0) }, own = host.split(separator: ".").compactMap { UInt32($0) }
            guard own.count == 4, net.count <= 4, bits <= 32 else { return false }
            func number(_ a: [UInt32]) -> UInt32 { (0..<4).reduce(0) { $0 << 8 | ($1 < a.count ? a[$1] : 0) } }
            return bits == 0 || (number(net) ^ number(own)) >> UInt32(32 - bits) == 0
        }
        return p.hasPrefix("*") ? host.hasSuffix(p.dropFirst()) : host == p
    }
    var all: [[String: Any]] = []
    // A phone's own address is as any other, but where names without a dot are left out.
    let isSimple = !host.contains(".") || host.hasPrefix("127.")
    if !((d["ExceptionsList"] as? [String] ?? []).contains(where: covers)), !((d["ExcludeSimpleHostnames"] as? NSNumber)?.boolValue ?? false && isSimple) {
        if on("ProxyAutoConfig") {
            if let s = d["ProxyAutoConfigURLString"] as? String, let u = URL(string: s) { all.append([kCFProxyTypeKey as String: kCFProxyTypeAutoConfigurationURL, kCFProxyAutoConfigurationURLKey as String: u]) }
            else if let s = d["ProxyAutoConfigJavaScript"] as? String { all.append([kCFProxyTypeKey as String: kCFProxyTypeAutoConfigurationJavaScript, kCFProxyAutoConfigurationJavaScriptKey as String: s]) }
        }
        if scheme == "http", let p = one("HTTP", kCFProxyTypeHTTP) { all.append(p) }
        if scheme == "https", let p = one("HTTPS", kCFProxyTypeHTTPS) { all.append(p) }
        if let p = one("SOCKS", kCFProxyTypeSOCKS) { all.append(p) }
        // A script isn't the last one to be asked.
        if all.count == 1, on("ProxyAutoConfig") { all.append(none) }
    }
    return all.isEmpty ? [none] : all
}

// MARK: Speaking to them

/// One that stands between, as a session, a stream or a connection was told of it
public struct _Between: Sendable, Hashable {
    /// `web` is given requests of HTTP to pass on. `tunnel` is asked for a way through, by `CONNECT`; so are `socks`, in version 5 of SOCKS, and `socks4`.
    public enum Kind: Sendable { case web, tunnel, socks, socks4 }
    public var kind: Kind, host: String, port: Int, user: String?, password: String?
    /// Whether the Network framework's words told of it, and not a dictionary: what goes wrong has other names then.
    var isNew = false
    public init(_ k: Kind, _ h: String, _ p: Int, user: String? = nil, password: String? = nil) { (kind, host, port, self.user, self.password) = (k, h, p, user, password) }
}
/// What an app says of one in the words of the Network framework: whether it is for an address, and whether there may be done without it
public protocol _BetweenChoice: Sendable { func _way(to host: String) -> _Between?; var _isOptional: Bool { get } }
public enum _BetweenError: Error {
    case ended, nonsense, noWay, login, refused(Int)
}
extension URLSessionConfiguration {
    /// Who may stand between for an address, in the order to try them in; nil is the way without anybody.
    func ways(_ url: URL, tunnels: Bool) -> [_Between?] {
        let host = (url.host() ?? "").lowercased(), isOwn = ["127.0.0.1", "::1"].contains(host)
        if !_proxies.isEmpty {
            let all = isOwn ? [] : _proxies.filter { $0._way(to: host) != nil }
            return all.isEmpty ? [nil] : all.map { var w = $0._way(to: host)!; w.isNew = true; return w } + (all.contains { $0._isOptional } ? [nil] : [])
        }
        guard let d = connectionProxyDictionary, !d.isEmpty else { return [nil] }
        var all: [String: Any] = [:]
        for (k, v) in d { all["\(k.base)"] = v }
        // One that is named counts, where nothing is said of whether it does.
        for k in ["HTTP", "HTTPS", "SOCKS"] where all[k + "Proxy"] != nil && all[k + "Enable"] == nil { all[k + "Enable"] = NSNumber(value: 1) }
        return between(url, all).map { one in
            let kind = one[kCFProxyTypeKey as String] as! String, user = one[kCFProxyUsernameKey as String] as? String, password = one[kCFProxyPasswordKey as String] as? String
            guard kind != kCFProxyTypeNone as String else { return nil }
            guard let host = one[kCFProxyHostNameKey as String] as? String, let port = one[kCFProxyPortNumberKey as String] as? NSNumber else { unready("the script that chooses among proxies") }
            if kind == kCFProxyTypeSOCKS as String { return isOwn ? nil : _Between(.socks, host, port.intValue, user: user, password: password) }
            // (Who asks is never taken from the dictionary for these.)
            return _Between(kind == kCFProxyTypeHTTP as String && !tunnels ? .web : .tunnel, host, port.intValue)
        }
    }
}
private func give(_ f: Int32, _ b: [UInt8], _ wait: (UInt16) throws -> Void) throws {
    var at = 0
    while at < b.count {
        let n = b.withUnsafeBytes { _send(f, $0.baseAddress! + at, b.count - at) }
        if n > 0 { at += n } else if n == -35 { try wait(4) } else { throw _BetweenError.ended }
    }
}
/// So many bytes and no more, as what comes after them is the other end's
private func take(_ f: Int32, _ n: Int, _ wait: (UInt16) throws -> Void) throws -> [UInt8] {
    var b = [UInt8](repeating: 0, count: n), at = 0
    while at < n {
        let k = b.withUnsafeMutableBytes { _receive(f, $0.baseAddress! + at, n - at) }
        if k > 0 { at += k } else if k == -35 { try wait(1) } else { throw _BetweenError.ended }
    }
    return b
}
/// Has one that speaks SOCKS go on to an address, whose name it looks up itself.
public func _askSOCKS(_ f: Int32, _ w: _Between, _ host: String, _ port: Int, _ wait: (UInt16) throws -> Void) throws {
    try give(f, w.user == nil ? [5, 1, 0] : [5, 2, 0, 2], wait)
    let way = try take(f, 2, wait)
    guard way[0] == 5 else { throw _BetweenError.nonsense }
    if way[1] == 2, let user = w.user {
        let u = Array(user.utf8.prefix(255)), p = Array((w.password ?? "").utf8.prefix(255))
        try give(f, [1, UInt8(u.count)] + u + [UInt8(p.count)] + p, wait)
        guard try take(f, 2, wait)[1] == 0 else { throw _BetweenError.login }
    } else if way[1] != 0 { throw way[1] == 2 ? _BetweenError.login : _BetweenError.noWay }
    let name = host.utf8.prefix(255), address = _Address(host)
    try give(f, [5, 1, 0] + (address.map { [$0.isV6 ? 4 : 1] + $0.host } ?? [3, UInt8(name.count)] + name) + [UInt8(port >> 8 & 255), UInt8(port & 255)], wait)
    let said = try take(f, 4, wait)
    guard said[0] == 5 else { throw _BetweenError.nonsense }
    guard said[1] == 0 else { throw _BetweenError.refused(Int(said[1])) }
    _ = try take(f, (said[3] == 1 ? 4 : said[3] == 4 ? 16 : Int(try take(f, 1, wait)[0])) + 2, wait)
}
/// The same in version 4, with what came to it later for names that the server looks up. It knows a name, and no password.
public func _askSOCKS4(_ f: Int32, _ w: _Between, _ host: String, _ port: Int, _ wait: (UInt16) throws -> Void) throws {
    let to = [UInt8(port >> 8 & 255), UInt8(port & 255)], user = Array((w.user ?? "").utf8) + [0], address = _Address(host)
    if let address, !address.isV6 { try give(f, [4, 1] + to + address.host + user, wait) } else { try give(f, [4, 1] + to + [0, 0, 0, 1] + user + Array(host.utf8) + [0], wait) }
    let said = try take(f, 8, wait)
    guard said[0] == 0 else { throw _BetweenError.nonsense }
    guard said[1] == 90 else { throw _BetweenError.refused(Int(said[1])) }
}
/// Asks one that speaks HTTP for a way to the other end, and gives its answer. After one that says no comes what it says of it.
public func _askTunnel(_ f: Int32, _ host: String, _ port: Int, _ fields: [(String, String)], _ wait: (UInt16) throws -> Void) throws -> (status: Int, version: String, fields: [(String, String)]) {
    let to = (host.contains(":") ? "[\(host)]" : host) + ":\(port)"
    try give(f, Array(("CONNECT \(to) HTTP/1.1\r\n" + fields.map { "\($0.0): \($0.1)\r\n" }.joined() + "\r\n").utf8), wait)
    // It is looked at before it is taken, so that nothing is taken that comes after it.
    var room = [UInt8](repeating: 0, count: 4096), got: [UInt8] = []
    while true {
        let n = room.withUnsafeMutableBytes { _receive(f, $0.baseAddress!, $0.count, 2) }
        if n == -35 { try wait(1); continue }
        guard n > 0, got.count < 1 << 18 else { throw _BetweenError.ended }
        var from = max(0, got.count - 3)
        let all = got + room[..<n], end = all.withUnsafeBytes { Kinds.headEnd($0, from: &from) }
        guard all.prefix(5).elementsEqual("HTTP/".utf8.prefix(all.count)) else { throw _BetweenError.nonsense }
        got += try take(f, end == 0 ? n : end - got.count, wait)
        if end != 0 { break }
    }
    let text = String(decoding: got, as: UTF8.self)
    var lines = text.utf8.split(separator: 10, omittingEmptySubsequences: false).map { l in String(decoding: l.last == 13 ? l.dropLast() : l[...], as: UTF8.self) }
    let first = lines.removeFirst().split(separator: " ", maxSplits: 2)
    guard first.count > 1, first[0].hasPrefix("HTTP/"), let code = Int(first[1]) else { throw _BetweenError.nonsense }
    return (code, String(first[0]), lines.compactMap { l in l.firstIndex(of: ":").map { (String(l[..<$0]), l[l.index(after: $0)...].trimmingCharacters(in: .whitespaces)) } })
}
/// The fields of such a request, in Apple's order
func _tunnelFields(_ host: String, _ login: String?) -> [(String, String)] {
    let (keep, between) = (("Connection", "keep-alive"), ("Proxy-Connection", "keep-alive"))
    return [("Host", host)] + (login.map { [keep, ("Proxy-Authorization", $0), between] } ?? [between, keep])
}
/// What comes with a no, of a length that it says. False: it doesn't, or the other end goes: this connection is of no more use.
public func _skipAnswer(_ f: Int32, _ fields: [(String, String)], _ version: String, _ wait: (UInt16) throws -> Void) throws -> Bool {
    func one(_ k: String) -> String? { fields.first { $0.0.lowercased() == k }?.1.lowercased() }
    let says = (one("connection") ?? "") + (one("proxy-connection") ?? "")
    guard !says.contains("close"), version == "HTTP/1.1" || says.contains("keep-alive"), let n = one("content-length").flatMap({ Int($0) }), n >= 0 else { return false }
    var left = n
    while left > 0 { let k = min(left, 16384); _ = try take(f, k, wait); left -= k }
    return true
}
public typealias CFProxyAutoConfigurationResultCallback = @convention(c) (UnsafeMutableRawPointer, CFArray, CFError?) -> Void
public func CFNetworkCopyProxiesForAutoConfigurationScript(_ script: CFString, _ url: CFURL, _ e: UnsafeMutablePointer<Unmanaged<CFError>?>?) -> Unmanaged<CFArray>? { unready("CFNetworkCopyProxiesForAutoConfigurationScript") }
/// A way through one that stands between, for who isn't a session: who asks is known beforehand, or nobody is.
public final class _Tunnel {
    private let way: _Between, host: String, port: Int
    private var login: Login?
    public init(_ w: _Between, _ h: String, _ p: Int) { (way, host, port) = (w, h, p) }
    /// False: it is to be asked again, over another connection.
    public func opens(_ f: Int32, _ wait: (UInt16) throws -> Void) throws -> Bool {
        if way.kind == .socks { try _askSOCKS(f, way, host, port, wait); return true }
        if way.kind == .socks4 { try _askSOCKS4(f, way, host, port, wait); return true }
        let to = (host.contains(":") ? "[\(host)]" : host) + ":\(port)"
        while true {
            let said = try _askTunnel(f, host, port, _tunnelFields(to, login?.field("CONNECT", to)), wait)
            if said.status / 100 == 2 { return true }
            let offers = Offer.all(said.fields.filter { $0.0.lowercased() == "proxy-authenticate" }.map(\.1).joined(separator: ", "))
            guard said.status == 407, login == nil, let user = way.user, let o = offers.first(where: { $0.scheme == "digest" }) ?? offers.first(where: { $0.scheme == "basic" }) else { throw _BetweenError.refused(said.status) }
            login = Login(o, URLCredential(user: user, password: way.password ?? "", persistence: .none))
            if try !_skipAnswer(f, said.fields, said.version, wait) { return false }
        }
    }
}
public func CFNetworkExecuteProxyAutoConfigurationScript(_ script: CFString, _ url: CFURL, _ f: CFProxyAutoConfigurationResultCallback, _ c: UnsafeMutablePointer<CFStreamClientContext>) -> CFRunLoopSource { unready("CFNetworkExecuteProxyAutoConfigurationScript") }
public func CFNetworkExecuteProxyAutoConfigurationURL(_ script: CFURL, _ url: CFURL, _ f: CFProxyAutoConfigurationResultCallback, _ c: UnsafeMutablePointer<CFStreamClientContext>) -> CFRunLoopSource { unready("CFNetworkExecuteProxyAutoConfigurationURL") }
