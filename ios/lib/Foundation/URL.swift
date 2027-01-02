public struct URL: Hashable, Codable, CustomStringConvertible, CustomDebugStringConvertible, Sendable {
    public typealias ReferenceType = NSURL
    public enum DirectoryHint: Hashable, Sendable { case isDirectory, notDirectory, checkFileSystem, inferFromPath }

    /// The text, taken apart once. It never changes, so all the copies have the same one.
    final class Held: Sendable {
        let text: String, parts: URLParts, base: URL?
        init(_ text: String, _ parts: URLParts, _ base: URL?) { (self.text, self.parts, self.base) = (text, parts, base) }
        func at(_ r: Range<Int>?) -> String? {
            guard let r else { return nil }
            if r.lowerBound == 0, r.upperBound == text.utf8.count { return text }
            let from = text.utf8.index(text.startIndex, offsetBy: r.lowerBound)
            return String(text[from..<text.utf8.index(from, offsetBy: r.count)])
        }
    }
    let held: Held
    var parts: URLParts { held.parts }

    private init(_ text: String, _ base: URL?) {
        // What comes here is made of parts that are fine already.
        if let (text, parts) = URLParts.read(text, encoding: true) { held = Held(text, parts, base) } else { held = Held("", withBytes("") { URLParts($0)! }, base) }
    }
    /// One without any text, which some of Apple's own calls give
    @_spi(Modules) public static var nothing: URL { URL("", nil) }
    /// What `NSURL` also takes: no text at all, and a `:` in the first name of a path.
    fileprivate init?(loose text: String, _ base: URL?) {
        if let u = URL(string: text, relativeTo: base) { self = u; return }
        guard let (text, parts) = URLParts.read(text, encoding: true, colons: true) else { return nil }
        held = Held(text, parts, base?.absoluteURL)
    }
    /// Whether what comes after the scheme is a word for somebody else, as in `mailto:`, and no path
    var isOpaque: Bool { guard parts.scheme != nil, parts.host == nil, parts.user == nil else { return false }; return parts.isBare || held.at(parts.path)!.utf8.first != 47 && !parts.path.isEmpty }
    /// As `NSURL` knows it, whose path and question an opaque one hasn't: who has been one has lost them.
    var old: URL {
        guard isOpaque, !parts.isBare else { return self }
        var p = parts
        (p.path, p.query, p.isBare) = (p.path.upperBound..<p.path.upperBound, nil, true)
        return URL(Held(held.text, p, held.base))
    }
    private init(_ h: Held) { held = h }
    public init?(string: String) { self.init(string: string, encodingInvalidCharacters: true) }
    public init?(string: String, encodingInvalidCharacters e: Bool) {
        guard !string.isEmpty, let (text, parts) = URLParts.read(string, encoding: e) else { return nil }
        held = Held(text, parts, nil)
    }
    public init?(string: String, relativeTo base: URL?) {
        guard !string.isEmpty, let (text, parts) = URLParts.read(string, encoding: true) else { return nil }
        // One that says its scheme doesn't need another.
        held = Held(text, parts, parts.scheme != nil ? nil : base?.absoluteURL)
    }
    public init?(dataRepresentation: Data, relativeTo base: URL?, isAbsolute: Bool = false) {
        guard let s = String(data: dataRepresentation, encoding: .utf8) else { return nil }
        self.init(string: s, relativeTo: base)
        if isAbsolute { self = absoluteURL }
    }

    // MARK: Files

    public init(fileURLWithPath path: String) { self.init(filePath: path, directoryHint: .checkFileSystem) }
    public init(fileURLWithPath path: String, isDirectory: Bool) { self.init(filePath: path, directoryHint: isDirectory ? .isDirectory : .notDirectory) }
    public init(fileURLWithPath path: String, relativeTo base: URL?) { self.init(filePath: path, directoryHint: .checkFileSystem, relativeTo: base) }
    public init(fileURLWithPath path: String, isDirectory: Bool, relativeTo base: URL?) { self.init(filePath: path, directoryHint: isDirectory ? .isDirectory : .notDirectory, relativeTo: base) }
    public init(fileURLWithFileSystemRepresentation path: UnsafePointer<Int8>, isDirectory: Bool, relativeTo base: URL?) { self.init(fileURLWithPath: String(cString: path), isDirectory: isDirectory, relativeTo: base) }
    public init(filePath said: String, directoryHint hint: DirectoryHint = .inferFromPath, relativeTo base: URL? = nil) {
        var path = said.isEmpty ? "." : Paths.expanded(said)
        if said.isEmpty { path = "./" } else {
            let whole = path.utf8.first == 47
            var folder = path.utf8.last == 47
            switch hint {
            case .isDirectory: folder = true
            case .notDirectory: folder = path == "/"
            case .inferFromPath: break
            case .checkFileSystem:
                let from = whole ? path : (base.map { $0.hasDirectoryPath ? $0.path : Paths.parent($0.path) } ?? _native_cwd()) + "/" + path
                folder = folder || isFolder(from)
            }
            while path.utf8.count > 1, path.utf8.last == 47 { path.removeLast() }
            if folder, path != "/" { path += "/" }
        }
        let text = URLParts.escaped(path, 4)
        if path.utf8.first == 47 { self.init("file://" + text, nil) } else {
            self.init(text.utf8.prefix { $0 != 47 }.contains(58) ? "./" + text : text, (base ?? URL.currentDirectory()).absoluteURL)
        }
    }
    public static func currentDirectory() -> URL { URL(filePath: _native_cwd(), directoryHint: .isDirectory) }
    public static var homeDirectory: URL { URL(filePath: NSHomeDirectory(), directoryHint: .isDirectory) }
    public static var temporaryDirectory: URL { URL(filePath: NSTemporaryDirectory(), directoryHint: .isDirectory) }
    private static func inHome(_ s: String) -> URL { homeDirectory.appendingPathComponent(s, isDirectory: true) }
    public static var documentsDirectory: URL { inHome("Documents") }
    public static var libraryDirectory: URL { inHome("Library") }
    public static var cachesDirectory: URL { inHome("Library/Caches") }
    public static var applicationSupportDirectory: URL { inHome("Library/Application Support") }
    public static var downloadsDirectory: URL { inHome("Downloads") }
    public static var desktopDirectory: URL { inHome("Desktop") }
    public static var picturesDirectory: URL { inHome("Pictures") }
    public static var moviesDirectory: URL { inHome("Movies") }
    public static var musicDirectory: URL { inHome("Music") }
    public static var sharedPublicDirectory: URL { inHome("Public") }

    // MARK: Its parts

    public var relativeString: String { held.text }
    public var baseURL: URL? { held.base }
    public var absoluteString: String { held.base == nil ? held.text : absoluteURL.held.text }
    public var dataRepresentation: Data { Data(held.text.utf8) }
    /// Itself on what it is relative to, by RFC 3986.
    public var absoluteURL: URL {
        guard let base = held.base else { return self }
        let own = parts, b = base.parts
        func part(_ u: URL, _ from: Int, _ to: Int) -> String { u.held.at(from..<to)! }
        let end = held.text.utf8.count, scheme = b.scheme.map { part(base, 0, $0.upperBound + 1) } ?? ""
        if own.host != nil { return URL(scheme + held.text, nil) }
        let start = part(base, 0, b.path.lowerBound), path = held.at(own.path)!, rest = part(self, own.path.upperBound, end)
        if path.isEmpty {
            let query = own.query == nil ? b.query.map { "?" + base.held.at($0)! } ?? "" : ""
            return URL(start + base.held.at(b.path)! + query + rest, nil)
        }
        if path.utf8.first == 47 { return URL(start + URLParts.withoutDots(path) + rest, nil) }
        let on = base.held.at(b.path)!, folder = on.isEmpty && b.host != nil ? "/" : on.utf8.lastIndex(of: 47).map { String(on[...$0]) } ?? ""
        return URL(start + URLParts.withoutDots(folder + path) + rest, nil)
    }
    private func whole(_ get: (URLParts) -> Range<Int>?) -> String? { held.at(get(parts)) ?? (held.base == nil ? nil : { let u = absoluteURL; return u.held.at(get(u.parts)) }()) }
    private func said(_ s: String?, _ encoded: Bool) -> String? { encoded ? s : s?.removingPercentEncoding }

    public var scheme: String? { whole { $0.scheme } }
    public var isFileURL: Bool { scheme.map { $0 == "file" || $0.lowercased() == "file" } ?? false }
    private var hostText: String? { whole { $0.host }.flatMap { $0.isEmpty && whole({ $0.user }) == nil && whole({ $0.port }) == nil ? nil : $0 } }
    public var host: String? { hostText.map { $0.utf8.first == 91 ? String($0.dropFirst().dropLast()) : $0.removingPercentEncoding ?? $0 } }
    public func host(percentEncoded: Bool = true) -> String? {
        guard let h = hostText else { return nil }
        if h.utf8.first == 91 { return String(h.dropFirst().dropLast()) }
        let name = Punycode.shown(h)
        return percentEncoded ? URLParts.escaped(name, 2, but: { _ in false }).replacingOccurrences(of: "%25", with: "%") : name.removingPercentEncoding
    }
    public var port: Int? { whole { $0.port }.flatMap { Int($0) } }
    public var user: String? { user(percentEncoded: false) }
    public func user(percentEncoded: Bool = true) -> String? { said(whole { $0.user }, percentEncoded) }
    public var password: String? { password(percentEncoded: true) }
    public func password(percentEncoded: Bool = true) -> String? { said(whole { $0.password }, percentEncoded) }
    public var query: String? { query(percentEncoded: true) }
    public func query(percentEncoded: Bool = true) -> String? {
        guard held.base != nil, parts.query == nil else { return said(held.at(parts.query), percentEncoded) }
        let u = absoluteURL
        return said(u.held.at(u.parts.query), percentEncoded)
    }
    public var fragment: String? { fragment(percentEncoded: true) }
    public func fragment(percentEncoded: Bool = true) -> String? { said(held.at(parts.fragment), percentEncoded) }
    /// As it is written, without what it is relative to.
    private var ownPath: String { held.at(parts.path)! }
    private var fullPath: String { held.base == nil ? ownPath : { let u = absoluteURL; return u.held.at(u.parts.path)! }() }
    private static func shown(_ path: String) -> String { let p = path.utf8.contains(37) ? path.removingPercentEncoding ?? "" : path; return p.utf8.last == 47 && p.utf8.count > 1 ? String(p.dropLast()) : p }
    public var path: String { URL.shown(fullPath) }
    public func path(percentEncoded: Bool = true) -> String { let p = fullPath; return percentEncoded ? p : p.removingPercentEncoding ?? "" }
    public var relativePath: String { URL.shown(ownPath) }
    public var hasDirectoryPath: Bool { let p = parts.isBare ? held.at(0..<parts.path.lowerBound)! : fullPath; return p.utf8.last == 47 || p.hasSuffix("/.") || p.hasSuffix("/..") || p == "." || p == ".." }
    public var lastPathComponent: String { let p = Paths.last(fullPath); return p.removingPercentEncoding ?? "" }
    public var pathComponents: [String] {
        let p = fullPath
        return (p.utf8.first == 47 ? ["/"] : []) + p.utf8.split(separator: 47).map { let s = String(Substring($0)); return s.removingPercentEncoding ?? s }
    }
    public var pathExtension: String { Paths.ext(lastPathComponent) }

    public func withUnsafeFileSystemRepresentation<R>(_ body: (UnsafePointer<Int8>?) throws -> R) rethrows -> R { try path.withCString { try body($0) } }

    // MARK: Others made of it

    /// The same with another path, already escaped.
    private func with(path: String) -> URL {
        let end = held.text.utf8.count, from = held.at(0..<parts.path.lowerBound)!, rest = held.at(parts.path.upperBound..<end)!
        return URL(from + path + rest, held.base)
    }
    private func adding(_ more: String, _ folder: Bool?) -> URL {
        var path = ownPath
        if path.isEmpty { path = parts.isBare && hasDirectoryPath ? "" : parts.host != nil || parts.isBare ? "/" : "./" } else if path.utf8.last != 47 { path += "/" }
        var new = more[...]
        while new.utf8.first == 47 { new = new.dropFirst() }
        if new.utf8.last == 47 || folder != nil { while new.utf8.last == 47 { new = new.dropLast() }; if folder != false { new += "/" } }
        if new == "/" { return with(path: path) }
        return with(path: path + new)
    }
    private func hasFolder(_ more: String) -> Bool { isFileURL && isFolder(path + "/" + more) }
    public func appendingPathComponent(_ s: String) -> URL { appending(path: s, directoryHint: .checkFileSystem) }
    public func appendingPathComponent(_ s: String, isDirectory: Bool) -> URL { appending(path: s, directoryHint: isDirectory ? .isDirectory : .notDirectory) }
    public func appending<S: StringProtocol>(path s: S, directoryHint hint: DirectoryHint = .inferFromPath) -> URL {
        let s = String(s)
        return adding(URLParts.escaped(s, 4), hint == .isDirectory ? true : hint == .checkFileSystem && hasFolder(s) ? true : nil)
    }
    public func appending<S: StringProtocol>(component s: S, directoryHint hint: DirectoryHint = .inferFromPath) -> URL {
        if isFileURL { return appending(path: s, directoryHint: hint) }
        return adding(URLParts.escaped(String(s), 4, but: { $0 == 47 }), hint == .isDirectory ? true : hint == .notDirectory ? false : nil)
    }
    public func appending<S: StringProtocol>(components all: S..., directoryHint hint: DirectoryHint = .inferFromPath) -> URL { adding(all, hint) }
    private func adding<S: StringProtocol>(_ all: [S], _ hint: DirectoryHint) -> URL {
        var u = self
        for (i, s) in all.enumerated() { u = i == all.count - 1 ? u.appending(component: s, directoryHint: hint) : u.appending(component: s, directoryHint: .isDirectory) }
        return u
    }
    public func appending(queryItems: [URLQueryItem]) -> URL {
        guard var c = URLComponents(url: self, resolvingAgainstBaseURL: true) else { return self }
        c.queryItems = (c.queryItems ?? []) + queryItems
        return c.url ?? self
    }
    public mutating func appendPathComponent(_ s: String) { self = appendingPathComponent(s) }
    public mutating func appendPathComponent(_ s: String, isDirectory: Bool) { self = appendingPathComponent(s, isDirectory: isDirectory) }
    public mutating func append<S: StringProtocol>(path: S, directoryHint: DirectoryHint = .inferFromPath) { self = appending(path: path, directoryHint: directoryHint) }
    public mutating func append<S: StringProtocol>(component: S, directoryHint: DirectoryHint = .inferFromPath) { self = appending(component: component, directoryHint: directoryHint) }
    public mutating func append<S: StringProtocol>(components: S..., directoryHint: DirectoryHint = .inferFromPath) { self = adding(components, directoryHint) }
    public mutating func append(queryItems: [URLQueryItem]) { self = appending(queryItems: queryItems) }

    public func deletingLastPathComponent() -> URL {
        let path = held.base != nil && ownPath.isEmpty ? fullPath : ownPath
        if path.isEmpty { return parts.host != nil || parts.isBare ? self : with(path: "../") }
        if path == "/" { return self }
        let last = Paths.last(path)
        if last == ".." || last == "." && path.utf8.count < 3 { return with(path: Paths.trimmed(path) + "/../") }
        let trimmed = Paths.trimmed(path)
        guard let slash = trimmed.utf8.lastIndex(of: 47) else { return with(path: parts.scheme != nil && parts.host == nil ? "" : "./") }
        let up = Paths.trimmed(String(trimmed[..<slash]))
        return with(path: up.isEmpty || up == "/" ? "/" : up + "/")
    }
    public func appendingPathExtension(_ ext: String) -> URL {
        let path = ownPath
        guard !ext.isEmpty, !ext.contains("/"), !path.isEmpty else { return self }
        let folder = path != "/" && path.utf8.last == 47
        return with(path: Paths.trimmed(path) + "." + URLParts.escaped(ext, 4) + (folder ? "/" : ""))
    }
    public func deletingPathExtension() -> URL {
        let path = ownPath
        guard !Paths.ext(Paths.last(path)).isEmpty else { return self }
        return with(path: Paths.withoutExt(path) + (path.utf8.last == 47 ? "/" : ""))
    }
    public mutating func deleteLastPathComponent() { self = deletingLastPathComponent() }
    public mutating func deletePathExtension() { self = deletingPathExtension() }
    public mutating func appendPathExtension(_ ext: String) { self = appendingPathExtension(ext) }
    public var standardized: URL { let u = absoluteURL, path = u.ownPath; if path.isEmpty, u.held.at(u.parts.host)?.isEmpty == true { return u.with(path: "/") }; return path.utf8.first == 47 || path.isEmpty ? u.with(path: URLParts.withoutDots(path)) : u }
    public mutating func standardize() { self = standardized }
    public var standardizedFileURL: URL { isFileURL ? URL(filePath: Paths.standard(path), directoryHint: hasDirectoryPath ? .isDirectory : .notDirectory) : self }
    public func resolvingSymlinksInPath() -> URL {
        guard isFileURL else { return self }
        let real = Paths.followed(path)
        return URL(filePath: real, directoryHint: hasDirectoryPath ? .isDirectory : .checkFileSystem)
    }
    public mutating func resolveSymlinksInPath() { self = resolvingSymlinksInPath() }

    public var description: String { held.base.map { "\(held.text) -- \($0)" } ?? held.text }
    public var debugDescription: String { description }
    public static func == (a: URL, b: URL) -> Bool { a.held === b.held || a.held.text == b.held.text && a.held.base == b.held.base }
    public func hash(into h: inout Hasher) { h.combine(held.text) }

    private enum Keys: String, CodingKey { case base, relative }
    public init(from decoder: any Decoder) throws {
        let all = try decoder.container(keyedBy: Keys.self), text = try all.decode(String.self, forKey: .relative)
        guard let u = URL(string: text, relativeTo: try all.decodeIfPresent(URL.self, forKey: .base)) else { throw DecodingError.dataCorrupted(.init(codingPath: decoder.codingPath, debugDescription: "Invalid URL string.")) }
        self = u
    }
    public func encode(to encoder: any Encoder) throws {
        var all = encoder.container(keyedBy: Keys.self)
        try all.encode(relativeString, forKey: .relative)
        if let base = baseURL { try all.encode(base, forKey: .base) }
    }
}
/// Whether there is a folder there, through links.
func isFolder(_ path: String) -> Bool { let s = _native_stat(path, true); return !s.isEmpty && s[0] & 0o170000 == 0o040000 }

public struct URLQueryItem: Hashable, CustomStringConvertible, CustomDebugStringConvertible, CustomReflectable, Codable, Sendable {
    public var customMirror: Mirror { Mirror(self, children: [("name", name)] + (value.map { [("value", $0)] } ?? []), displayStyle: .struct) }
    public var name: String, value: String?
    public init(name: String, value: String?) { (self.name, self.value) = (name, value) }
    public var description: String { value.map { "\(name)=\($0)" } ?? name }
    public var debugDescription: String { description }
}

public struct URLComponents: Hashable, Codable, CustomStringConvertible, CustomDebugStringConvertible, Sendable {
    public var scheme: String?
    // All of it as it is written in a URL.
    public var percentEncodedUser: String?, percentEncodedPassword: String?, encodedHost: String?, port: Int?
    public var percentEncodedPath = "", percentEncodedQuery: String?, percentEncodedFragment: String?
    /// `http://a:/` has a port that doesn't say which.
    private var bare = false

    public init() {}
    public init?(string: String) { self.init(string: string, encodingInvalidCharacters: true) }
    public init?(string: String, encodingInvalidCharacters e: Bool) {
        guard let (text, parts) = URLParts.read(string, encoding: e) else { return nil }
        self.init(URL.Held(text, parts, nil))
    }
    public init?(url: URL, resolvingAgainstBaseURL resolve: Bool) { self.init((resolve ? url.absoluteURL : url).held) }
    private init(_ h: URL.Held) {
        let p = h.parts
        (scheme, percentEncodedUser, percentEncodedPassword, encodedHost) = (h.at(p.scheme), h.at(p.user), h.at(p.password), h.at(p.host))
        (percentEncodedPath, percentEncodedQuery, percentEncodedFragment) = (h.at(p.path)!, h.at(p.query), h.at(p.fragment))
        port = h.at(p.port).flatMap { Int($0) }
        bare = p.port?.isEmpty == true
        if p.scheme?.isEmpty == true { scheme = nil; percentEncodedPath = ":" + percentEncodedPath }
    }
    public var string: String? {
        let authority = encodedHost != nil || percentEncodedUser != nil || percentEncodedPassword != nil || port != nil
        if authority { if !percentEncodedPath.isEmpty, percentEncodedPath.utf8.first != 47 { return nil } } else if percentEncodedPath.hasPrefix("//") { return nil }
        var out = scheme.map { $0 + ":" } ?? ""
        if authority {
            out += "//"
            if percentEncodedUser != nil || percentEncodedPassword != nil { out += percentEncodedUser ?? ""; if let w = percentEncodedPassword { out += ":" + w }; out += "@" }
            out += encodedHost ?? ""
            if let port { out += ":\(port)" } else if bare { out += ":" }
        }
        out += percentEncodedPath
        if let q = percentEncodedQuery { out += "?" + q }
        if let f = percentEncodedFragment { out += "#" + f }
        return out
    }
    public var url: URL? { string.flatMap { $0.isEmpty ? URL.nothing : URL(string: $0) } }
    public func url(relativeTo base: URL?) -> URL? { string.flatMap { URL(string: $0, relativeTo: base) } }

    public var user: String? { get { percentEncodedUser?.removingPercentEncoding } set { percentEncodedUser = newValue.map { URLParts.escaped($0, 1) } } }
    public var password: String? { get { percentEncodedPassword?.removingPercentEncoding } set { percentEncodedPassword = newValue.map { URLParts.escaped($0, 1) } } }
    public var host: String? {
        get { encodedHost.map { Punycode.shown($0).removingPercentEncoding ?? $0 } }
        set { encodedHost = newValue.map { h in h.utf8.first == 91 ? h : withBytes(h, isASCII) ? URLParts.escaped(h, 2) : Punycode.host(h) ?? URLParts.escaped(h, 2) } }
    }
    public var percentEncodedHost: String? { get { encodedHost } set { encodedHost = newValue } }
    public var path: String { get { percentEncodedPath.removingPercentEncoding ?? "" } set { percentEncodedPath = URLParts.escaped(newValue, 4) } }
    public var query: String? { get { percentEncodedQuery?.removingPercentEncoding } set { percentEncodedQuery = newValue.map { URLParts.escaped($0, 8) } } }
    public var fragment: String? { get { percentEncodedFragment?.removingPercentEncoding } set { percentEncodedFragment = newValue.map { URLParts.escaped($0, 8) } } }
    public var percentEncodedQueryItems: [URLQueryItem]? {
        get {
            guard let q = percentEncodedQuery else { return nil }
            if q.isEmpty { return [] }
            return q.utf8.split(separator: 38, omittingEmptySubsequences: false).map { one in
                guard let e = one.firstIndex(of: 61) else { return URLQueryItem(name: String(Substring(one)), value: nil) }
                return URLQueryItem(name: String(Substring(one[..<e])), value: String(Substring(one[one.index(after: e)...])))
            }
        }
        set { percentEncodedQuery = newValue.map { $0.map(\.description).joined(separator: "&") }; bare = false }
    }
    public var queryItems: [URLQueryItem]? {
        get { percentEncodedQueryItems?.map { URLQueryItem(name: $0.name.removingPercentEncoding ?? "", value: $0.value.map { $0.removingPercentEncoding ?? "" }) } }
        set {
            func e(_ s: String) -> String { URLParts.escaped(s, 8) { $0 == 38 || $0 == 61 } }
            percentEncodedQueryItems = newValue?.map { URLQueryItem(name: e($0.name), value: $0.value.map(e)) }
        }
    }

    private func place(_ get: (URLParts) -> Range<Int>?) -> Range<String.Index>? {
        guard let s = string, let (_, p) = URLParts.read(s, encoding: false), let r = get(p) else { return nil }
        return s.utf8.index(s.startIndex, offsetBy: r.lowerBound)..<s.utf8.index(s.startIndex, offsetBy: r.upperBound)
    }
    public var rangeOfScheme: Range<String.Index>? { place { $0.scheme } }
    public var rangeOfUser: Range<String.Index>? { place { $0.user } }
    public var rangeOfPassword: Range<String.Index>? { place { $0.password } }
    public var rangeOfHost: Range<String.Index>? { place { $0.host } }
    public var rangeOfPort: Range<String.Index>? { place { $0.port } }
    public var rangeOfPath: Range<String.Index>? { place { $0.path } }
    public var rangeOfQuery: Range<String.Index>? { place { $0.query } }
    public var rangeOfFragment: Range<String.Index>? { place { $0.fragment } }

    public var description: String {
        if let string { return string }
        // What can't be a URL is said by its parts.
        let all: [(String, String?)] = [("scheme", scheme), ("user", user), ("password", password), ("host", host), ("port", port.map { "\($0)" }), ("path", path), ("queryItems", queryItems.map { "\($0)" }), ("fragment", fragment)]
        return all.map { name, value in value.map { "\(name): \($0) " } ?? "" }.joined()
    }
    public var debugDescription: String { description }
    private enum Keys: String, CodingKey { case scheme, user, password, host, port, path, query, fragment }
    public init(from decoder: any Decoder) throws {
        let all = try decoder.container(keyedBy: Keys.self)
        scheme = try all.decodeIfPresent(String.self, forKey: .scheme)
        user = try all.decodeIfPresent(String.self, forKey: .user)
        password = try all.decodeIfPresent(String.self, forKey: .password)
        host = try all.decodeIfPresent(String.self, forKey: .host)
        port = try all.decodeIfPresent(Int.self, forKey: .port)
        path = try all.decode(String.self, forKey: .path)
        query = try all.decodeIfPresent(String.self, forKey: .query)
        fragment = try all.decodeIfPresent(String.self, forKey: .fragment)
    }
    public func encode(to encoder: any Encoder) throws {
        var all = encoder.container(keyedBy: Keys.self)
        try all.encodeIfPresent(scheme, forKey: .scheme)
        try all.encodeIfPresent(user, forKey: .user)
        try all.encodeIfPresent(password, forKey: .password)
        try all.encodeIfPresent(host, forKey: .host)
        try all.encodeIfPresent(port, forKey: .port)
        try all.encode(path, forKey: .path)
        try all.encodeIfPresent(query, forKey: .query)
        try all.encodeIfPresent(fragment, forKey: .fragment)
    }
}

open class NSURL: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    let held: URL
    init(_ u: URL) { held = u.old }
    /// Nothing for what an opaque one hasn't
    private func own<T>(_ v: T?) -> T? { held.isOpaque ? nil : v }
    public convenience init?(string: String) { guard let u = URL(loose: string, nil) else { return nil }; self.init(u) }
    public convenience init?(string: String, relativeTo base: URL?) { guard let u = URL(loose: string, base) else { return nil }; self.init(u) }
    public convenience init(fileURLWithPath path: String) { self.init(URL(fileURLWithPath: path)) }
    public convenience init(fileURLWithPath path: String, isDirectory: Bool) { self.init(URL(fileURLWithPath: path, isDirectory: isDirectory)) }
    public required init?(coder: NSCoder) {
        guard let s = coder.decodeObject(forKey: "NS.relative") as? String, let u = URL(string: s, relativeTo: coder.decodeObject(forKey: "NS.base") as? URL) else { return nil }
        held = u
    }
    public func encode(with coder: NSCoder) { coder.encode(held.baseURL, forKey: "NS.base"); coder.encode(held.relativeString, forKey: "NS.relative") }
    public static var supportsSecureCoding: Bool { true }
    public func copy(with zone: NSZone? = nil) -> Any { self }
    open var absoluteString: String? { held.absoluteString }
    open var relativeString: String { held.relativeString }
    open var absoluteURL: URL? { held.absoluteURL }
    open var baseURL: URL? { held.baseURL }
    open var scheme: String? { held.scheme }
    open var host: String? { held.host }
    open var port: NSNumber? { held.port.map { NSNumber(value: $0) } }
    open var user: String? { held.user }
    open var password: String? { held.password }
    open var path: String? { own(held.path) }
    open var relativePath: String? { own(held.relativePath) }
    open var query: String? { held.query }
    open var fragment: String? { held.fragment }
    open var resourceSpecifier: String? { held.scheme.map { String(held.absoluteString.dropFirst($0.count + 1)) } ?? held.absoluteString }
    open var isFileURL: Bool { held.isFileURL }
    open func isFileReferenceURL() -> Bool { held.isFileURL && held.path.hasPrefix("/.file/id=") }
    @objc open func fileReferenceURL() -> URL? { unready("a URL by the number of a file") }
    open var hasDirectoryPath: Bool { held.hasDirectoryPath }
    open var lastPathComponent: String? { own(held.lastPathComponent) }
    open var pathExtension: String? { own(held.pathExtension) }
    open var pathComponents: [String]? { own(held.pathComponents) }
    open var standardized: URL? { held.standardized }
    open var standardizingPath: URL? { held.standardizedFileURL }
    open var resolvingSymlinksInPath: URL? { held.resolvingSymlinksInPath() }
    open var deletingLastPathComponent: URL? { held.deletingLastPathComponent() }
    open var deletingPathExtension: URL? { held.deletingPathExtension() }
    open func appendingPathComponent(_ s: String) -> URL? { held.appendingPathComponent(s) }
    open func appendingPathComponent(_ s: String, isDirectory: Bool) -> URL? { held.appendingPathComponent(s, isDirectory: isDirectory) }
    open func appendingPathExtension(_ s: String) -> URL? { held.appendingPathExtension(s) }
    open func checkResourceIsReachable() throws -> Bool { try held.checkResourceIsReachable() }
    open override func isEqual(_ o: Any?) -> Bool { (o as? NSURL)?.held == held || o as? URL == held }
    open override var hash: Int { held.hashValue }
    open override var description: String { held.description }
}
open class NSURLComponents: NSObject, NSCopying, @unchecked Sendable {
    var held: URLComponents
    public override init() { held = URLComponents() }
    init(_ c: URLComponents) { held = c }
    public convenience init?(string: String) { guard let c = URLComponents(string: string) else { return nil }; self.init(c) }
    public convenience init?(string: String, encodingInvalidCharacters e: Bool) { guard let c = URLComponents(string: string, encodingInvalidCharacters: e) else { return nil }; self.init(c) }
    public convenience init?(url: URL, resolvingAgainstBaseURL r: Bool) { guard let c = URLComponents(url: url, resolvingAgainstBaseURL: r) else { return nil }; self.init(c) }
    public func copy(with zone: NSZone? = nil) -> Any { NSURLComponents(held) }
    open var url: URL? { held.url }
    open var string: String? { held.string }
    open var scheme: String? { get { held.scheme } set { held.scheme = newValue } }
    open var host: String? { get { held.host } set { held.host = newValue } }
    open var port: NSNumber? { get { held.port.map { NSNumber(value: $0) } } set { held.port = newValue?.intValue } }
    open var user: String? { get { held.user } set { held.user = newValue } }
    open var password: String? { get { held.password } set { held.password = newValue } }
    open var path: String? { get { held.path } set { held.path = newValue ?? "" } }
    open var query: String? { get { held.query } set { held.query = newValue } }
    open var fragment: String? { get { held.fragment } set { held.fragment = newValue } }
    open var queryItems: [URLQueryItem]? { get { held.queryItems } set { held.queryItems = newValue } }
    open func url(relativeTo base: URL?) -> URL? { held.url(relativeTo: base) }
    open var percentEncodedUser: String? { get { held.percentEncodedUser } set { held.percentEncodedUser = newValue } }
    open var percentEncodedPassword: String? { get { held.percentEncodedPassword } set { held.percentEncodedPassword = newValue } }
    open var encodedHost: String? { get { held.encodedHost } set { held.encodedHost = newValue } }
    open var percentEncodedHost: String? { get { held.encodedHost } set { held.encodedHost = newValue } }
    open var percentEncodedPath: String? { get { held.percentEncodedPath } set { held.percentEncodedPath = newValue ?? "" } }
    open var percentEncodedQuery: String? { get { held.percentEncodedQuery } set { held.percentEncodedQuery = newValue } }
    open var percentEncodedFragment: String? { get { held.percentEncodedFragment } set { held.percentEncodedFragment = newValue } }
    open var percentEncodedQueryItems: [URLQueryItem]? { get { held.percentEncodedQueryItems } set { held.percentEncodedQueryItems = newValue } }
    /// (A URL has one byte for each of its letters.)
    private func place(_ r: Range<String.Index>?) -> NSRange { guard let r, let s = string else { return NSRange(location: NSNotFound, length: 0) }; return NSRange(r, in: s) }
    open var rangeOfScheme: NSRange { place(held.rangeOfScheme) }
    open var rangeOfUser: NSRange { place(held.rangeOfUser) }
    open var rangeOfPassword: NSRange { place(held.rangeOfPassword) }
    open var rangeOfHost: NSRange { place(held.rangeOfHost) }
    open var rangeOfPort: NSRange { place(held.rangeOfPort) }
    open var rangeOfPath: NSRange { place(held.rangeOfPath) }
    open var rangeOfQuery: NSRange { place(held.rangeOfQuery) }
    open var rangeOfFragment: NSRange { place(held.rangeOfFragment) }
    open override func isEqual(_ o: Any?) -> Bool { (o as? NSURLComponents)?.held == held }
    open override var hash: Int { held.hashValue }
}
extension URLComponents: ObjectBridged { public func _bridgeToObjectiveC() -> NSURLComponents { NSURLComponents(self) }; public static func from(_ o: NSURLComponents) -> URLComponents? { o.held } }

open class NSURLQueryItem: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    let held: URLQueryItem
    init(_ i: URLQueryItem) { held = i }
    public static var supportsSecureCoding: Bool { true }
    public required init?(coder c: NSCoder) { held = URLQueryItem(name: c.decodeObject(forKey: "NS.name") as? String ?? "", value: c.decodeObject(forKey: "NS.value") as? String) }
    public func encode(with c: NSCoder) { c.encode(name, forKey: "NS.name"); c.encode(value, forKey: "NS.value") }
    public convenience init(name: String, value: String?) { self.init(URLQueryItem(name: name, value: value)) }
    public func copy(with zone: NSZone? = nil) -> Any { self }
    open var name: String { held.name }
    open var value: String? { held.value }
    open override func isEqual(_ o: Any?) -> Bool { (o as? NSURLQueryItem)?.held == held }
    open override var hash: Int { held.hashValue }
    open override var description: String { "<\(type(of: self)) \(ObjectBox.at(self))> {name = \(name), value = \(value ?? "(null)")}" }
}
extension URLQueryItem: ObjectBridged { public func _bridgeToObjectiveC() -> NSURLQueryItem { NSURLQueryItem(self) }; public static func from(_ o: NSURLQueryItem) -> URLQueryItem? { o.held } }
