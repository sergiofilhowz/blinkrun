// What a page of an app may be asked for without TLS: what the app itself may be, and what its Info.plist says of pages alone.

public func _needsSecurity(inPage host: String) -> Bool {
    let h = host.hasPrefix("[") ? String(host.dropFirst().dropLast()) : host
    guard Kinds.needsSecurity(h) else { return false }
    let rules = Bundle.main.infoDictionary?["NSAppTransportSecurity"] as? [String: Any] ?? [:]
    func yes(_ a: Any?) -> Bool { (a as? Bool) ?? (a as? NSNumber)?.boolValue ?? false }
    // That pages may ask anybody doesn't hold for a name that has a rule of its own.
    return !yes(rules["NSAllowsArbitraryLoadsInWebContent"]) || (rules["NSExceptionDomains"] as? [String: Any] ?? [:]).contains { k, v in h == k || yes((v as? [String: Any])?["NSIncludesSubdomains"]) && h.hasSuffix("." + k) }
}
