import Foundation
import Native

/// A server that connections go through, for a session's `proxyConfigurations` or those of a `PrivacyContext`. What is said to it is in
/// Foundation's `Proxies.swift`.
public struct ProxyConfiguration: Sendable, CustomDebugStringConvertible, _BetweenChoice {
    public struct RelayHop: Sendable, CustomDebugStringConvertible {
        let endpoint: NWEndpoint
        public init(http3RelayEndpoint e: NWEndpoint, http2RelayEndpoint: NWEndpoint? = nil, tlsOptions: NWProtocolTLS.Options = .init(), additionalHTTPHeaderFields: [String: String] = [:]) { endpoint = http2RelayEndpoint ?? e }
        public init(http2RelayEndpoint e: NWEndpoint, tlsOptions: NWProtocolTLS.Options = .init(), additionalHTTPHeaderFields: [String: String] = [:]) { endpoint = e }
        public var debugDescription: String { "\(endpoint)" }
    }
    private enum Way: Sendable { case connect(NWEndpoint, secured: Bool), socks(NWEndpoint), relays([RelayHop]), oblivious(RelayHop) }
    private let way: Way
    private var login: (user: String, password: String)?
    /// The names that it is for, with all below them; none: for all. And those that it isn't for
    public var matchDomains: [String] = [], excludedDomains: [String] = []
    /// Whether it may go without, when this one can't be reached
    public var allowFailover = false
    public init(httpCONNECTProxy e: NWEndpoint, tlsOptions: NWProtocolTLS.Options? = nil) { way = .connect(e, secured: tlsOptions != nil) }
    public init(socksv5Proxy e: NWEndpoint) { way = .socks(e) }
    public init(relayHops: [RelayHop]) { way = .relays(relayHops) }
    public init(obliviousHTTPRelay r: RelayHop, relayResourcePath: String, gatewayKeyConfig: Data, matchDomains d: [String]) { (way, matchDomains) = (.oblivious(r), d) }
    public mutating func applyCredential(username: String, password: String) { login = (username, password) }

    var endpoint: NWEndpoint { switch way { case .connect(let e, _), .socks(let e): e; case .relays(let all): all.first?.endpoint ?? .hostPort(host: "", port: .any); case .oblivious(let r): r.endpoint } }
    public var _isOptional: Bool { allowFailover }
    public func _way(to host: String) -> _Between? {
        func covers(_ d: String) -> Bool { let d = d.lowercased().drop { $0 == "." || $0 == "*" }; return host == d || host.hasSuffix("." + d) }
        guard matchDomains.isEmpty || matchDomains.contains(where: covers), !excludedDomains.contains(where: covers) else { return nil }
        return _between
    }
    /// What is said to it, whoever it is for
    public var _between: _Between {
        let kind: _Between.Kind
        switch way {
        case .connect(_, let secured): if secured { unready("a proxy that is spoken to over TLS") }; kind = .tunnel
        case .socks: kind = .socks
        case .relays: unready("relays (ProxyConfiguration.init(relayHops:))")
        case .oblivious: unready("an oblivious relay")
        }
        guard case .hostPort(let h, let p) = endpoint else { unready("a proxy at \(endpoint)") }
        return _Between(kind, "\(h)", Int(p.rawValue), user: login?.user, password: login?.password)
    }
    public var debugDescription: String { switch way { case .connect(let e, _): "http_connect Proxy: \(e)"; case .socks(let e): "socksv5 Proxy: \(e)"; case .relays(let all): "Relays \(all)"; case .oblivious(let r): "Oblivious \(r)" } }
}
extension URLSessionConfiguration {
    /// Who stands between for this session's tasks; they count before `connectionProxyDictionary`.
    public var proxyConfigurations: [ProxyConfiguration] { get { _proxies.compactMap { $0 as? ProxyConfiguration } } set { _proxies = newValue } }
}
