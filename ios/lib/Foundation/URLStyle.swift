// `url.formatted()`, and URLs read from a text, alone or as a part of a regex.
import Regex

extension URL {
    public func formatted() -> String { FormatStyle().format(self) }
    public func formatted<S: Foundation.FormatStyle>(_ s: S) -> S.FormatOutput where S.FormatInput == URL { s.format(self) }
    public init<S: Foundation.ParseStrategy>(_ v: S.ParseInput, strategy: S) throws where S.ParseOutput == URL { self = try strategy.parse(v) }

    public struct FormatStyle: ParseableFormatStyle, Sendable {
        public enum Component: Int, Codable, Hashable, Sendable, CustomStringConvertible { case scheme, user, password, host, port, path, query, fragment; public var description: String { ["scheme", "user", "password", "host", "port", "path", "query", "fragment"][rawValue] } }
        /// Whether a part is shown, which another part of the same URL may say.
        fileprivate enum When: Codable, Hashable, Sendable {
            case always, never, notForHTTP, when(Component, Set<String>), unless(Component, Set<String>)
            func holds(_ u: URL) -> Bool {
                switch self {
                case .always: return true
                case .never: return false
                case .notForHTTP: return u.scheme != "http" && u.scheme != "https"
                case .when(let c, let s): return u.said(c).map(s.contains) ?? false
                case .unless(let c, let s): return !(u.said(c).map(s.contains) ?? false)
                }
            }
        }
        public struct ComponentDisplayOption: Codable, Hashable, Sendable {
            fileprivate let when: When
            public static var always: Self { Self(when: .always) }
            public static var never: Self { Self(when: .never) }
            public static var omitIfHTTPFamily: Self { Self(when: .notForHTTP) }
            public static func displayWhen(_ c: Component, matches: Set<String>) -> Self { Self(when: .when(c, matches)) }
            public static func omitWhen(_ c: Component, matches: Set<String>) -> Self { Self(when: .unless(c, matches)) }
        }
        public struct HostDisplayOption: Codable, Hashable, Sendable {
            fileprivate let when: When
            /// The names in front that are left out, when that is asked for, and whether `a` of `www.a.b.c` may go too.
            fileprivate var left: Set<String> = [], several = false, leaves = When.never
            public static var always: Self { Self(when: .always) }
            public static var never: Self { Self(when: .never) }
            public static var omitIfHTTPFamily: Self { Self(when: .notForHTTP) }
            public static func displayWhen(_ c: Component, matches: Set<String>) -> Self { Self(when: .when(c, matches)) }
            public static func omitWhen(_ c: Component, matches: Set<String>) -> Self { Self(when: .unless(c, matches)) }
            public static func omitSpecificSubdomains(_ names: Set<String> = [], includeMultiLevelSubdomains: Bool = false) -> Self { Self(when: .always, left: names, several: includeMultiLevelSubdomains, leaves: .always) }
            public static func omitSpecificSubdomains(_ names: Set<String> = [], includeMultiLevelSubdomains: Bool = false, when c: Component, matches: Set<String>) -> Self { Self(when: .always, left: names, several: includeMultiLevelSubdomains, leaves: .when(c, matches)) }
            func said(_ u: URL) -> String? {
                guard when.holds(u), let h = u.said(.host) else { return nil }
                guard leaves.holds(u) else { return h }
                let names = h.split(separator: ".", omittingEmptySubsequences: false)
                if names.count > 2, left.contains(String(names[0])) { return names.dropFirst().joined(separator: ".") }
                return several && names.count > 2 ? names.suffix(2).joined(separator: ".") : h
            }
        }
        var scheme: ComponentDisplayOption, user: ComponentDisplayOption, password: ComponentDisplayOption, host: HostDisplayOption, port: ComponentDisplayOption, path: ComponentDisplayOption, query: ComponentDisplayOption, fragment: ComponentDisplayOption
        public init(scheme: ComponentDisplayOption = .always, user: ComponentDisplayOption = .never, password: ComponentDisplayOption = .never, host: HostDisplayOption = .always, port: ComponentDisplayOption = .omitIfHTTPFamily, path: ComponentDisplayOption = .always, query: ComponentDisplayOption = .never, fragment: ComponentDisplayOption = .never) {
            (self.scheme, self.user, self.password, self.host, self.port, self.path, self.query, self.fragment) = (scheme, user, password, host, port, path, query, fragment)
        }
        private func with(_ f: (inout Self) -> Void) -> Self { var s = self; f(&s); return s }
        public func scheme(_ o: ComponentDisplayOption = .always) -> Self { with { $0.scheme = o } }
        public func user(_ o: ComponentDisplayOption = .never) -> Self { with { $0.user = o } }
        public func password(_ o: ComponentDisplayOption = .never) -> Self { with { $0.password = o } }
        public func host(_ o: HostDisplayOption = .always) -> Self { with { $0.host = o } }
        public func port(_ o: ComponentDisplayOption = .omitIfHTTPFamily) -> Self { with { $0.port = o } }
        public func path(_ o: ComponentDisplayOption = .always) -> Self { with { $0.path = o } }
        public func query(_ o: ComponentDisplayOption = .never) -> Self { with { $0.query = o } }
        public func fragment(_ o: ComponentDisplayOption = .never) -> Self { with { $0.fragment = o } }
        public func format(_ u: URL) -> String {
            func part(_ c: Component, _ o: ComponentDisplayOption) -> String? { o.when.holds(u) ? u.said(c) : nil }
            var out = "", name = host.said(u) ?? ""
            if !name.isEmpty {
                if let p = part(.port, port) { name += ":" + p }
                let who = part(.user, user), word = part(.password, password)
                if who != nil || word != nil { name = (who ?? "") + (word.map { ":" + $0 } ?? "") + "@" + name }
            }
            if let s = part(.scheme, scheme) { out = s + (u.said(.host) == nil ? ":" : "://") }
            out += name + (part(.path, path) ?? "")
            if let q = part(.query, query) { out += "?" + q }
            if let f = part(.fragment, fragment) { out += "#" + f }
            return out
        }
        /// What is always shown has to be there. (For a part that is shown but now and then, and for a host, unmeasured.)
        public var parseStrategy: URL.ParseStrategy {
            func asked<T>(_ o: When) -> URL.ParseStrategy.ComponentParseStrategy<T> { o == .always ? .required : .optional }
            return URL.ParseStrategy(scheme: asked(scheme.when), user: asked(user.when), password: asked(password.when), host: asked(host.when), port: asked(port.when), path: asked(path.when), query: asked(query.when), fragment: asked(fragment.when))
        }
    }
    fileprivate func said(_ c: FormatStyle.Component) -> String? {
        switch c {
        case .scheme: return scheme
        case .user: return user(percentEncoded: false)
        case .password: return password(percentEncoded: false)
        case .host: return host(percentEncoded: false).flatMap { $0.isEmpty ? nil : $0.contains(":") ? "[\($0)]" : $0 }
        case .port: return port.map(String.init)
        // (`/` at the end is never shown.)
        case .path: let p = path(percentEncoded: false); return p.hasSuffix("/") ? String(p.dropLast()) : p
        case .query: return query(percentEncoded: false)
        case .fragment: return fragment(percentEncoded: false)
        }
    }

    public struct ParseStrategy: Foundation.ParseStrategy, Sendable {
        public enum ComponentParseStrategy<Component: Codable & Hashable & Sendable>: Codable, Hashable, Sendable {
            case required, optional, defaultValue(Component)
            /// What there is after all, or nil if it had to be there.
            func settle(_ c: Component?) -> Component?? { switch self { case .required: return c == nil ? nil : .some(c); case .optional: return .some(c); case .defaultValue(let d): return .some(c ?? d) } }
        }
        var scheme: ComponentParseStrategy<String>, user: ComponentParseStrategy<String>, password: ComponentParseStrategy<String>, host: ComponentParseStrategy<String>, port: ComponentParseStrategy<Int>, path: ComponentParseStrategy<String>, query: ComponentParseStrategy<String>, fragment: ComponentParseStrategy<String>
        public init(scheme: ComponentParseStrategy<String> = .required, user: ComponentParseStrategy<String> = .optional, password: ComponentParseStrategy<String> = .optional, host: ComponentParseStrategy<String> = .required, port: ComponentParseStrategy<Int> = .optional, path: ComponentParseStrategy<String> = .optional, query: ComponentParseStrategy<String> = .optional, fragment: ComponentParseStrategy<String> = .optional) {
            (self.scheme, self.user, self.password, self.host, self.port, self.path, self.query, self.fragment) = (scheme, user, password, host, port, path, query, fragment)
        }
        private func with(_ f: (inout Self) -> Void) -> Self { var s = self; f(&s); return s }
        public func scheme(_ s: ComponentParseStrategy<String> = .required) -> Self { with { $0.scheme = s } }
        public func user(_ s: ComponentParseStrategy<String> = .required) -> Self { with { $0.user = s } }
        public func password(_ s: ComponentParseStrategy<String> = .required) -> Self { with { $0.password = s } }
        public func host(_ s: ComponentParseStrategy<String> = .required) -> Self { with { $0.host = s } }
        public func port(_ s: ComponentParseStrategy<Int> = .required) -> Self { with { $0.port = s } }
        public func path(_ s: ComponentParseStrategy<String> = .required) -> Self { with { $0.path = s } }
        public func query(_ s: ComponentParseStrategy<String> = .required) -> Self { with { $0.query = s } }
        public func fragment(_ s: ComponentParseStrategy<String> = .required) -> Self { with { $0.fragment = s } }
        /// The URL that a text starts with; what comes after a blank isn't looked at.
        public func parse(_ s: String) throws -> URL {
            guard let (_, u) = start(s) else { throw CocoaError(.formatting, userInfo: [NSDebugDescriptionErrorKey: "Cannot parse \(s). String should adhere to the preferred format of the locale, such as https://user:password@www.example.com/path?color=red#name."]) }
            return u
        }
        /// That one, and how many bytes it is
        fileprivate func start(_ s: String) -> (end: Int, value: URL)? {
            let said = s.prefix { !$0.isWhitespace }
            guard let c = URLComponents(string: String(said), encodingInvalidCharacters: true) else { return nil }
            func some(_ s: String?) -> String? { s?.isEmpty ?? true ? nil : s }
            var made = URLComponents()
            // (A host that is there and empty will do.)
            guard let a = scheme.settle(some(c.scheme)), let b = user.settle(c.user), let d = password.settle(c.password), let e = host.settle(c.host), let f = port.settle(c.port), let g = path.settle(some(c.path)), let h = query.settle(c.query), let k = fragment.settle(c.fragment) else { return nil }
            (made.scheme, made.user, made.password, made.host, made.port, made.path, made.query, made.fragment) = (a, b, d, some(e), f, g ?? "", h, k)
            return made.url.map { (said.utf8.count, $0) }
        }
    }
}
extension FormatStyle where Self == URL.FormatStyle { public static var url: Self { Self() } }
extension ParseStrategy where Self == URL.ParseStrategy { public static var url: Self { Self() } }
extension URL.ParseStrategy: CustomConsumingRegexComponent {
    public typealias RegexOutput = URL
    public func consuming(_ input: String, startingAt index: String.Index, in bounds: Range<String.Index>) throws -> (upperBound: String.Index, output: URL)? { reading(input, index, bounds, start) }
}
extension RegexComponent where Self == URL.ParseStrategy {
    public static func url(scheme: URL.ParseStrategy.ComponentParseStrategy<String> = .required, user: URL.ParseStrategy.ComponentParseStrategy<String> = .optional, password: URL.ParseStrategy.ComponentParseStrategy<String> = .optional, host: URL.ParseStrategy.ComponentParseStrategy<String> = .required, port: URL.ParseStrategy.ComponentParseStrategy<Int> = .optional, path: URL.ParseStrategy.ComponentParseStrategy<String> = .optional, query: URL.ParseStrategy.ComponentParseStrategy<String> = .optional, fragment: URL.ParseStrategy.ComponentParseStrategy<String> = .optional) -> Self {
        Self(scheme: scheme, user: user, password: password, host: host, port: port, path: path, query: query, fragment: fragment)
    }
}
