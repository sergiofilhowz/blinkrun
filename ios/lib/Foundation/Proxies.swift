import Native

// The servers that stand between: what the phone's settings say of them, and which of them are for an address. UNMEASURED

public let kCFProxyTypeKey = "kCFProxyTypeKey" as CFString, kCFProxyHostNameKey = "kCFProxyHostNameKey" as CFString, kCFProxyPortNumberKey = "kCFProxyPortNumberKey" as CFString
public let kCFProxyAutoConfigurationURLKey = "kCFProxyAutoConfigurationURLKey" as CFString, kCFProxyAutoConfigurationJavaScriptKey = "kCFProxyAutoConfigurationJavaScriptKey" as CFString, kCFProxyAutoConfigurationHTTPResponseKey = "kCFProxyAutoConfigurationHTTPResponseKey" as CFString
public let kCFProxyUsernameKey = "kCFProxyUsernameKey" as CFString, kCFProxyPasswordKey = "kCFProxyPasswordKey" as CFString
public let kCFProxyTypeNone = "kCFProxyTypeNone" as CFString, kCFProxyTypeHTTP = "kCFProxyTypeHTTP" as CFString, kCFProxyTypeHTTPS = "kCFProxyTypeHTTPS" as CFString, kCFProxyTypeSOCKS = "kCFProxyTypeSOCKS" as CFString, kCFProxyTypeFTP = "kCFProxyTypeFTP" as CFString
public let kCFProxyTypeAutoConfigurationURL = "kCFProxyTypeAutoConfigurationURL" as CFString, kCFProxyTypeAutoConfigurationJavaScript = "kCFProxyTypeAutoConfigurationJavaScript" as CFString
public let kCFNetworkProxiesHTTPEnable = "HTTPEnable" as CFString, kCFNetworkProxiesHTTPPort = "HTTPPort" as CFString, kCFNetworkProxiesHTTPProxy = "HTTPProxy" as CFString
public let kCFNetworkProxiesProxyAutoConfigEnable = "ProxyAutoConfigEnable" as CFString, kCFNetworkProxiesProxyAutoConfigURLString = "ProxyAutoConfigURLString" as CFString, kCFNetworkProxiesProxyAutoConfigJavaScript = "ProxyAutoConfigJavaScript" as CFString

/// This phone has none, on the one way that it goes out by.
public func CFNetworkCopySystemProxySettings() -> Unmanaged<CFDictionary>? {
    let plain: [String: Any] = ["ExceptionsList": ["*.local", "169.254/16"], "FTPPassive": 1]
    return .passRetained(plain.merging(["__SCOPED__": ["en0": plain]]) { a, _ in a } as CFDictionary)
}
public func CFNetworkCopyProxiesForURL(_ url: CFURL, _ settings: CFDictionary) -> Unmanaged<CFArray> {
    let d = settings as? [String: Any] ?? [:], url = url as URL, scheme = url.scheme?.lowercased() ?? "", host = (url.host() ?? "").lowercased(), none: [String: Any] = [kCFProxyTypeKey as String: kCFProxyTypeNone]
    func on(_ k: String) -> Bool { (d[k + "Enable"] as? NSNumber)?.boolValue ?? false }
    func one(_ k: String, _ kind: CFString) -> [String: Any]? {
        guard on(k), let h = d[k + "Proxy"] as? String else { return nil }
        return [kCFProxyTypeKey as String: kind, kCFProxyHostNameKey as String: h, kCFProxyPortNumberKey as String: d[k + "Port"] as? NSNumber ?? NSNumber(value: k == "HTTP" ? 80 : k == "HTTPS" ? 443 : 1080)]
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
    let isOwn = host == "localhost" || host == "::1" || host.hasPrefix("127.")
    if !isOwn, !((d["ExceptionsList"] as? [String] ?? []).contains(where: covers)), !((d["ExcludeSimpleHostnames"] as? NSNumber)?.boolValue ?? false && !host.contains(".")) {
        if on("ProxyAutoConfig") {
            if let s = d["ProxyAutoConfigURLString"] as? String, let u = URL(string: s) { all.append([kCFProxyTypeKey as String: kCFProxyTypeAutoConfigurationURL, kCFProxyAutoConfigurationURLKey as String: u]) }
            else if let s = d["ProxyAutoConfigJavaScript"] as? String { all.append([kCFProxyTypeKey as String: kCFProxyTypeAutoConfigurationJavaScript, kCFProxyAutoConfigurationJavaScriptKey as String: s]) }
        }
        if scheme == "http", let p = one("HTTP", kCFProxyTypeHTTP) { all.append(p) }
        if scheme == "https", let p = one("HTTPS", kCFProxyTypeHTTPS) { all.append(p) }
        if let p = one("SOCKS", kCFProxyTypeSOCKS) { all.append(p) }
    }
    if all.isEmpty { all = [none] }
    return .passRetained(all as CFArray)
}
public typealias CFProxyAutoConfigurationResultCallback = @convention(c) (UnsafeMutableRawPointer, CFArray, CFError?) -> Void
public func CFNetworkCopyProxiesForAutoConfigurationScript(_ script: CFString, _ url: CFURL, _ e: UnsafeMutablePointer<Unmanaged<CFError>?>?) -> Unmanaged<CFArray>? { unready("CFNetworkCopyProxiesForAutoConfigurationScript") }
