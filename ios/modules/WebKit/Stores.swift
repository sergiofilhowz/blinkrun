import Foundation
@_exported import Network

// What pages leave behind, and the app's hand in it. As long as no page of a store is open all of it is here: an app that only takes its cookies away
// starts nothing for that. From the first page on the pages' thread has it.

/// Cookies and `localStorage` as both sides say them
struct Left {
    var cookies: [HTTPCookie] = [], areas: [(origin: String, items: [(String, String)])] = []
    init() {}
    init(_ r: inout Reader) {
        cookies = (0 ..< r.word()).compactMap { _ in r.cookie() }
        areas = (0 ..< r.word()).map { _ in let o = r.text(); return (o, r.fields()) }
    }
    func add(to n: inout Note) {
        n.word(UInt32(cookies.count))
        for c in cookies { n.cookie(c) }
        n.word(UInt32(areas.count))
        for a in areas { n.text(a.origin); n.fields(a.items) }
    }
}
extension Note {
    mutating func cookie(_ c: HTTPCookie) {
        text(c.name); text(c.value); text(c.domain); text(c.path); flag(c.isHTTPOnly); flag(c.isSecure); text(c.sameSitePolicy.map { $0.rawValue.capitalized } ?? "")
        flag(c.expiresDate != nil)
        if let d = c.expiresDate { real(d.timeIntervalSince1970) }
    }
}
extension Reader {
    mutating func cookie() -> HTTPCookie? {
        var p: [HTTPCookiePropertyKey: Any] = [.name: text(), .value: text(), .domain: text(), .path: text(), .version: "1"]
        if flag() { p[HTTPCookiePropertyKey("HttpOnly")] = "TRUE" }
        if flag() { p[.secure] = "TRUE" }
        let same = text()
        if !same.isEmpty { p[.sameSitePolicy] = same.lowercased() }
        if flag() { p[.expires] = Date(timeIntervalSince1970: real()) } else { p[.discard] = "TRUE" }
        return HTTPCookie(properties: p)
    }
}

/// What a site has left behind, by the name that people know it by
@MainActor @preconcurrency public final class WKWebsiteDataRecord: NSObject { public let displayName: String, dataTypes: Set<String>; init(_ n: String, _ t: Set<String>) { (displayName, dataTypes) = (n, t) } }
public let WKWebsiteDataTypeFetchCache = "WKWebsiteDataTypeFetchCache", WKWebsiteDataTypeDiskCache = "WKWebsiteDataTypeDiskCache", WKWebsiteDataTypeMemoryCache = "WKWebsiteDataTypeMemoryCache", WKWebsiteDataTypeOfflineWebApplicationCache = "WKWebsiteDataTypeOfflineWebApplicationCache", WKWebsiteDataTypeCookies = "WKWebsiteDataTypeCookies", WKWebsiteDataTypeSessionStorage = "WKWebsiteDataTypeSessionStorage", WKWebsiteDataTypeLocalStorage = "WKWebsiteDataTypeLocalStorage", WKWebsiteDataTypeWebSQLDatabases = "WKWebsiteDataTypeWebSQLDatabases", WKWebsiteDataTypeIndexedDBDatabases = "WKWebsiteDataTypeIndexedDBDatabases", WKWebsiteDataTypeServiceWorkerRegistrations = "WKWebsiteDataTypeServiceWorkerRegistrations", WKWebsiteDataTypeFileSystem = "WKWebsiteDataTypeFileSystem", WKWebsiteDataTypeSearchFieldRecentSearches = "WKWebsiteDataTypeSearchFieldRecentSearches", WKWebsiteDataTypeMediaKeys = "WKWebsiteDataTypeMediaKeys", WKWebsiteDataTypeHashSalt = "WKWebsiteDataTypeHashSalt", WKWebsiteDataTypeScreenTime = "WKWebsiteDataTypeScreenTime"

@MainActor @preconcurrency public final class WKWebsiteDataStore: NSObject {
    private static let one = WKWebsiteDataStore(true, nil)
    private static var named: [UUID: WKWebsiteDataStore] = [:]
    public class func `default`() -> WKWebsiteDataStore { one }
    public class func nonPersistent() -> WKWebsiteDataStore { WKWebsiteDataStore(false, nil) }
    public convenience init(forIdentifier i: UUID) { self.init(true, i) }
    private init(_ p: Bool, _ i: UUID?) { (isPersistent, identifier) = (p, i); super.init(); httpCookieStore.store = self }
    let id = Pages.number()
    public let isPersistent: Bool, identifier: UUID?
    public var proxyConfigurations: [ProxyConfiguration] = [] { didSet { if isOpen { goesThrough() } } }
    private func goesThrough() {
        does(.proxies, { n in
            n.word(UInt32(proxyConfigurations.count))
            for p in proxyConfigurations {
                let way = p._between
                if way.kind != .tunnel { unready("a proxy of web pages that isn't one of HTTP") }
                n.text("\(way.host):\(way.port)")
                n.text(way.user.map { "Basic " + Data("\($0):\(way.password ?? "")".utf8).base64EncodedString() } ?? "")
                n.flag(p.allowFailover)
                for all in [p.matchDomains, p.excludedDomains] { n.word(UInt32(all.count)); for one in all { n.text(String(one.lowercased().drop { $0 == "." || $0 == "*" })) } }
            }
        }, here: { _ in })
    }
    public let httpCookieStore = WKHTTPCookieStore()

    // MARK: Where it is

    private static var folder: URL { FileManager.default.urls(for: .libraryDirectory, in: .userDomainMask)[0].appendingPathComponent("WebKit/WebsiteDataStore") }
    private var file: URL? { isPersistent ? WKWebsiteDataStore.folder.appendingPathComponent((identifier?.uuidString ?? "Default") + ".plist") : nil }
    /// Nil once the pages' thread has it
    private var left: Left?
    private(set) var isOpen = false
    private func reads() -> Left {
        if let left { return left }
        var l = Left()
        if let file, let d = try? Data(contentsOf: file), let all = (try? PropertyListSerialization.propertyList(from: d, format: nil)) as? [String: Any], let bytes = all["left"] as? Data { var r = Reader([UInt8](bytes)); l = Left(&r) }
        left = l
        return l
    }
    private func writes(_ l: Left) {
        guard let file else { return }
        var l = l, n = Note()
        l.cookies.removeAll { $0.isSessionOnly }
        l.add(to: &n)
        try? FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? PropertyListSerialization.data(fromPropertyList: ["left": Data(n.bytes)], format: .binary, options: 0).write(to: file, options: .atomic)
    }
    /// The first page of it is made.
    func opens(_ agent: String) {
        guard !isOpen else { return }
        var n = Note(.stores, 0)
        n.word(id); n.text(agent); n.flag(isPersistent)
        reads().add(to: &n)
        isOpen = true
        left = nil
        Pages.stores[id] = self
        Pages.tell(n)
        if isShut { shuts(true) }
        if !proxyConfigurations.isEmpty { goesThrough() }
    }
    private var isShut = false
    /// Whether pages and servers may still leave cookies
    fileprivate func shuts(_ on: Bool) { isShut = on; if isOpen { does(.shutsCookies, { $0.flag(on) }, here: { _ in }) } }
    func keeps(_ r: inout Reader) { writes(Left(&r)) }
    /// Changes what is here, or has the pages' thread do it.
    fileprivate func does(_ k: Asks, _ more: (inout Note) -> Void, here: (inout Left) -> Void, then: @escaping (inout Reader) -> Void = { _ in }, done: @escaping () -> Void = {}) {
        guard isOpen else {
            var l = reads()
            here(&l)
            left = l
            writes(l)
            return DispatchQueue.main.async { MainActor.assumeIsolated { done() } }
        }
        let number = Pages.later { r in then(&r); done() }
        var n = Note(k, 0)
        n.word(id); n.word(number)
        more(&n)
        Pages.tell(n)
    }

    // MARK: What is in it

    private static let kinds: [(String, UInt32)] = [(WKWebsiteDataTypeCookies, 1), (WKWebsiteDataTypeDiskCache, 2), (WKWebsiteDataTypeMemoryCache, 2), (WKWebsiteDataTypeSessionStorage, 4), (WKWebsiteDataTypeLocalStorage, 8), (WKWebsiteDataTypeIndexedDBDatabases, 16), (WKWebsiteDataTypeFetchCache, 32), (WKWebsiteDataTypeServiceWorkerRegistrations, 64)]
    public class func allWebsiteDataTypes() -> Set<String> { Set([WKWebsiteDataTypeFetchCache, WKWebsiteDataTypeDiskCache, WKWebsiteDataTypeMemoryCache, WKWebsiteDataTypeOfflineWebApplicationCache, WKWebsiteDataTypeCookies, WKWebsiteDataTypeSessionStorage, WKWebsiteDataTypeLocalStorage, WKWebsiteDataTypeWebSQLDatabases, WKWebsiteDataTypeIndexedDBDatabases, WKWebsiteDataTypeServiceWorkerRegistrations, WKWebsiteDataTypeFileSystem, WKWebsiteDataTypeSearchFieldRecentSearches, WKWebsiteDataTypeMediaKeys, WKWebsiteDataTypeHashSalt, WKWebsiteDataTypeScreenTime]) }
    private static func bits(_ t: Set<String>) -> UInt32 { kinds.reduce(0) { t.contains($1.0) ? $0 | $1.1 : $0 } }
    /// The name that WebKit has for the site of a host: what is registered, `example.co.uk`
    private static func site(_ host: String) -> String { let h = host.hasPrefix(".") ? String(host.dropFirst()) : host, p = h.split(separator: "."); return p.count > 2 && Int(p.last!) == nil ? p.suffix(p.last!.count == 2 && p[p.count - 2].count <= 3 ? 3 : 2).joined(separator: ".") : h }
    public func fetchDataRecords(ofTypes t: Set<String>, completionHandler done: @escaping @MainActor ([WKWebsiteDataRecord]) -> Void) {
        var all: [WKWebsiteDataRecord] = []
        does(.records, { _ in }, here: { l in
            var found: [(String, UInt32)] = []
            func add(_ s: String, _ k: UInt32) { if let i = found.firstIndex(where: { $0.0 == s }) { found[i].1 |= k } else { found.append((s, k)) } }
            for c in l.cookies { add(WKWebsiteDataStore.site(c.domain), 1) }
            for a in l.areas { add(WKWebsiteDataStore.site(URL(string: a.origin)?.host() ?? a.origin), 8) }
            all = found.compactMap { WKWebsiteDataStore.record($0.0, $0.1, t) }
        }, then: { r in all = (0 ..< r.word()).compactMap { _ in let s = r.text(); return WKWebsiteDataStore.record(s, r.word(), t) } }) { done(all) }
    }
    private static func record(_ s: String, _ bits: UInt32, _ t: Set<String>) -> WKWebsiteDataRecord? { let k = Set(kinds.filter { bits & $0.1 != 0 && t.contains($0.0) }.map { $0.0 }); return k.isEmpty ? nil : WKWebsiteDataRecord(s, k) }
    public func dataRecords(ofTypes t: Set<String>) async -> [WKWebsiteDataRecord] { await withCheckedContinuation { c in fetchDataRecords(ofTypes: t) { c.resume(returning: $0) } } }
    private func clears(_ t: Set<String>, _ since: Date, _ sites: [String]?, _ done: @escaping @MainActor () -> Void) {
        let bits = WKWebsiteDataStore.bits(t)
        does(.clears, { n in
            n.word(bits); n.real(since.timeIntervalSince1970); n.flag(sites == nil); n.word(UInt32(sites?.count ?? 0))
            for s in sites ?? [] { n.text(s) }
        }, here: { l in
            // How old they are isn't known any more: all that the last time left is older than what comes.
            func goes(_ host: String) -> Bool { sites?.contains(WKWebsiteDataStore.site(host)) ?? true }
            if bits & 1 != 0 { l.cookies.removeAll { goes($0.domain) } }
            if bits & 8 != 0 { l.areas.removeAll { goes(URL(string: $0.origin)?.host() ?? $0.origin) } }
        }, done: done)
    }
    public func removeData(ofTypes t: Set<String>, modifiedSince d: Date, completionHandler done: @escaping @MainActor () -> Void) { clears(t, d, nil, done) }
    public func removeData(ofTypes t: Set<String>, modifiedSince d: Date) async { await withCheckedContinuation { c in clears(t, d, nil) { c.resume() } } }
    public func removeData(ofTypes t: Set<String>, for r: [WKWebsiteDataRecord], completionHandler done: @escaping @MainActor () -> Void) { clears(t, .distantPast, r.map { $0.displayName }, done) }
    public func removeData(ofTypes t: Set<String>, for r: [WKWebsiteDataRecord]) async { await withCheckedContinuation { c in clears(t, .distantPast, r.map { $0.displayName }) { c.resume() } } }
    public class func remove(forIdentifier i: UUID) async throws { try? FileManager.default.removeItem(at: folder.appendingPathComponent(i.uuidString + ".plist")) }
    public class func remove(forIdentifier i: UUID, completionHandler done: @escaping @MainActor ((any Error)?) -> Void) { try? FileManager.default.removeItem(at: folder.appendingPathComponent(i.uuidString + ".plist")); DispatchQueue.main.async { MainActor.assumeIsolated { done(nil) } } }
    public class var allDataStoreIdentifiers: [UUID] { get async { ((try? FileManager.default.contentsOfDirectory(atPath: folder.path)) ?? []).compactMap { UUID(uuidString: String($0.dropLast(6))) } } }
}

@MainActor @preconcurrency public protocol WKHTTPCookieStoreObserver: NSObjectProtocol { func cookiesDidChange(in s: WKHTTPCookieStore) }
extension WKHTTPCookieStoreObserver { public func cookiesDidChange(in s: WKHTTPCookieStore) {} }
@MainActor @preconcurrency public final class WKHTTPCookieStore: NSObject {
    @_foreign("WKCookiePolicy") public enum CookiePolicy: Int, Sendable { case allow, disallow }
    fileprivate(set) weak var store: WKWebsiteDataStore?
    private var watchers: [Watcher] = [], policy = CookiePolicy.allow
    private struct Watcher { weak var who: (any WKHTTPCookieStoreObserver)? }
    private static func same(_ a: HTTPCookie, _ b: HTTPCookie) -> Bool { a.name == b.name && a.domain == b.domain && a.path == b.path }
    public func getAllCookies(_ done: @escaping @MainActor ([HTTPCookie]) -> Void) {
        var all: [HTTPCookie] = []
        guard let store else { return done([]) }
        store.does(.cookies, { _ in }, here: { all = $0.cookies.filter { $0.expiresDate.map { $0 > Date() } ?? true } }, then: { r in all = (0 ..< r.word()).compactMap { _ in r.cookie() } }) { done(all) }
    }
    public func allCookies() async -> [HTTPCookie] { await withCheckedContinuation { c in getAllCookies { c.resume(returning: $0) } } }
    public func setCookie(_ c: HTTPCookie, completionHandler done: (@MainActor () -> Void)? = nil) {
        guard let store else { done?(); return }
        let wasOpen = store.isOpen
        store.does(.setsCookie, { $0.cookie(c) }, here: { l in l.cookies.removeAll { WKHTTPCookieStore.same($0, c) }; l.cookies.append(c) }) { [weak self] in if !wasOpen { self?.moved() }; done?() }
    }
    public func setCookie(_ c: HTTPCookie) async { await withCheckedContinuation { k in setCookie(c) { k.resume() } } }
    public func setCookies(_ all: [HTTPCookie], completionHandler done: (@MainActor () -> Void)? = nil) { if all.isEmpty { done?() }; for (i, c) in all.enumerated() { setCookie(c, completionHandler: i == all.count - 1 ? done : nil) } }
    public func setCookies(_ all: [HTTPCookie]) async { for c in all { await setCookie(c) } }
    public func delete(_ c: HTTPCookie, completionHandler done: (@MainActor () -> Void)? = nil) {
        guard let store else { done?(); return }
        let wasOpen = store.isOpen
        store.does(.dropsCookie, { n in n.text(c.name); n.text(c.domain); n.text(c.path) }, here: { l in l.cookies.removeAll { WKHTTPCookieStore.same($0, c) } }) { [weak self] in if !wasOpen { self?.moved() }; done?() }
    }
    public func deleteCookie(_ c: HTTPCookie) async { await withCheckedContinuation { k in delete(c) { k.resume() } } }
    public func setCookiePolicy(_ p: CookiePolicy, completionHandler done: (@MainActor () -> Void)? = nil) { policy = p; store?.shuts(p == .disallow); DispatchQueue.main.async { MainActor.assumeIsolated { done?() } } }
    public func getCookiePolicy(_ done: @escaping @MainActor (CookiePolicy) -> Void) { let p = policy; DispatchQueue.main.async { MainActor.assumeIsolated { done(p) } } }
    public func add(_ o: any WKHTTPCookieStoreObserver) { watchers.append(Watcher(who: o)) }
    public func remove(_ o: any WKHTTPCookieStoreObserver) { watchers.removeAll { $0.who == nil || $0.who === o } }
    func moved() { for w in watchers { w.who?.cookiesDidChange(in: self) } }
}
