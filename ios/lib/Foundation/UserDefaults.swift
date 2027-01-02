/// What a program keeps between its runs: a property list for each domain, in Library/Preferences.
open class UserDefaults: NSObject, @unchecked Sendable {
    public static let argumentDomain = "NSArgumentDomain", globalDomain = "NSGlobalDomain", registrationDomain = "NSRegistrationDomain"
    public static let didChangeNotification = NSNotification.Name("NSUserDefaultsDidChangeNotification"), sizeLimitExceededNotification = NSNotification.Name("NSUserDefaultsSizeLimitExceededNotification")
    /// Runs something a little later, so that many changes are written once. The runtime sets it; without it each is written at once.
    nonisolated(unsafe) public static var later: ((@escaping () -> Void) -> Void)?

    final class Domain {
        let path: String?
        var changed = false
        lazy var values: [String: Any] = path.flatMap { Files.read($0) }.flatMap { try? PropertyListSerialization.propertyList(from: Data($0), format: nil) as? [String: Any] } ?? [:]
        init(_ path: String?) { self.path = path }
        func touch() {
            guard path != nil, !changed else { return }
            changed = true
            if let later = UserDefaults.later { later { self.save() } } else { save() }
        }
        func save() {
            guard changed, let path else { return }
            changed = false
            if values.isEmpty { _ = _native_unlink(path); return }
            guard let d = try? PropertyListSerialization.data(fromPropertyList: values, format: .binary, options: 0) else { return }
            if !Files.there(Paths.parent(path)) { try? FileManager.default.createDirectory(atPath: Paths.parent(path), withIntermediateDirectories: true) }
            try? d.withUnsafeBytes { try Files.save($0, path, atomic: true, mode: 0o600) }
        }
    }
    nonisolated(unsafe) private static var domains: [String: Domain] = [:]
    private static func domain(_ name: String) -> Domain {
        if let d = domains[name] { return d }
        let d = Domain(name == registrationDomain ? nil : name.hasPrefix("/") ? name.hasSuffix(".plist") ? name : name + ".plist" : Paths.join(NSHomeDirectory(), "Library/Preferences/\(name == globalDomain ? ".GlobalPreferences" : name).plist"))
        domains[name] = d
        return d
    }
    private static let mine = Bundle.main.bundleIdentifier ?? ProcessInfo.processInfo.processName
    /// `-name value` of the command line.
    nonisolated(unsafe) private static var said: [String: Any] = {
        var out: [String: Any] = [:]
        let all = _native_arguments()
        for i in all.indices.dropFirst() where i + 1 < all.count && all[i].hasPrefix("-") && all[i].utf8.count > 1 && !all[i + 1].hasPrefix("-") { out[String(all[i].dropFirst())] = (try? PropertyListSerialization.propertyList(from: Data(all[i + 1].utf8), format: nil)) ?? all[i + 1] }
        return out
    }()

    private let name: String
    private var more: [String] = []
    private var volatile: [String: [String: Any]] = [:]
    nonisolated(unsafe) private static var one: UserDefaults?
    @objc(standardUserDefaults) open class var standard: UserDefaults { if let one { return one }; let d = UserDefaults(name: mine); one = d; return d }
    open class func resetStandardUserDefaults() { one?.synchronize(); one = nil }
    private init(name: String) { self.name = name }
    public convenience override init() { self.init(name: UserDefaults.mine) }
    public init?(suiteName: String?) {
        guard suiteName != UserDefaults.globalDomain, suiteName != Bundle.main.bundleIdentifier || suiteName == nil else { return nil }
        name = suiteName ?? UserDefaults.mine
    }

    // MARK: Reading

    open func object(forKey k: String) -> Any? {
        if let v = UserDefaults.said[k] { return v }
        if let v = UserDefaults.domain(name).values[k] { return v }
        for m in more { if let v = UserDefaults.domain(m).values[k] { return v } }
        return UserDefaults.domain(UserDefaults.globalDomain).values[k] ?? UserDefaults.domain(UserDefaults.registrationDomain).values[k]
    }
    /// What it was asked for by, as Apple's says to who knows the name of this
    @objc func _identifier() -> String? { name }
    open func string(forKey k: String) -> String? { let v = object(forKey: k); return v as? String ?? (v as? NSNumber)?.stringValue }
    open func array(forKey k: String) -> [Any]? { object(forKey: k) as? [Any] }
    open func dictionary(forKey k: String) -> [String: Any]? { object(forKey: k) as? [String: Any] }
    open func data(forKey k: String) -> Data? { object(forKey: k) as? Data }
    open func stringArray(forKey k: String) -> [String]? { object(forKey: k) as? [String] }
    open func integer(forKey k: String) -> Int { let v = object(forKey: k); return (v as? NSNumber)?.intValue ?? (v as? String).map(UserDefaults.whole) ?? 0 }
    /// Only when all of the text is a number, and never past 32 bits.
    private static func whole(_ s: String) -> Int {
        var u = s.utf8.drop { $0 == 32 || $0 >= 9 && $0 <= 13 }, v = 0
        let minus = u.first == 45
        if minus || u.first == 43 { u = u.dropFirst() }
        guard u.allSatisfy({ $0 >= 48 && $0 <= 57 }) else { return 0 }
        for c in u { v = Swift.min(v * 10 + Int(c - 48), 1 << 31) }
        return minus ? -v : Swift.min(v, 1 << 31 - 1)
    }
    open func float(forKey k: String) -> Float { Float(double(forKey: k)) }
    open func double(forKey k: String) -> Double { let v = object(forKey: k); return (v as? NSNumber)?.doubleValue ?? (v as? String).map { NSString(holding: $0).doubleValue } ?? 0 }
    open func bool(forKey k: String) -> Bool { let v = object(forKey: k); return (v as? NSNumber)?.boolValue ?? (v as? String).map { ["1", "true", "yes"].contains($0.lowercased()) } ?? false }
    open func url(forKey k: String) -> URL? {
        let v = object(forKey: k)
        if let s = v as? String { return s.isEmpty ? nil : URL(fileURLWithPath: Paths.trimmed(Paths.squeezed(Paths.expanded(s)))) }
        return (v as? Data).flatMap { try? NSKeyedUnarchiver.unarchivedObject(ofClass: NSURL.self, from: $0) }?.held
    }

    // MARK: Writing

    private func plain(_ v: Any) -> Any {
        switch v {
        case let s as String: return s
        case let a as [Any]: return a.map(plain)
        case let d as [String: Any]: return d.mapValues(plain)
        case let n as NSNumber: return n
        case is Data, is Date: return v
        default:
            guard let o = boxed(v), PropertyListSerialization.propertyList(o, isValidFor: .binary) else { fatalError("Attempt to insert non-property list object \(v) for key") }
            return o is NSNumber ? o : unboxed(o)
        }
    }
    private func change(_ k: String, _ v: Any?) {
        let d = UserDefaults.domain(name)
        if v == nil, d.values[k] == nil { return }
        // All that are of these values hear of another one.
        let hears = KeyWatchers.all.isEmpty || isSame(v, d.values[k]) ? [] : KeyWatchers.all.values.compactMap { $0.last?.object as? UserDefaults }.filter { $0.name == name || $0.more.contains(name) || name == UserDefaults.globalDomain }
        willChange(k)
        for one in hears { one.willChangeValue(forKey: k) }
        d.values[k] = v
        d.touch()
        for one in hears { one.didChangeValue(forKey: k) }
        didChange(k)
        NotificationCenter.default.post(name: UserDefaults.didChangeNotification, object: self)
    }
    private func isSame(_ a: Any?, _ b: Any?) -> Bool { if let a = a.flatMap(boxed), let b = b.flatMap(boxed) { a.isEqual(b) } else { false } }
    /// For who watches one key: the runtime takes these over.
    nonisolated(unsafe) public static var watch: ((_ defaults: UserDefaults, _ key: String, _ after: Bool) -> Void)?
    private func willChange(_ k: String) { UserDefaults.watch?(self, k, false) }
    private func didChange(_ k: String) { UserDefaults.watch?(self, k, true) }

    open func set(_ v: Any?, forKey k: String) { let v = (v as? any OptionalValue)?.inner ?? v; if let u = v as? URL { set(u, forKey: k); return }; change(k, v.map(plain)) }
    open func set(_ v: Int, forKey k: String) { change(k, NSNumber(value: v)) }
    open func set(_ v: Float, forKey k: String) { change(k, NSNumber(value: v)) }
    open func set(_ v: Double, forKey k: String) { change(k, NSNumber(value: v)) }
    open func set(_ v: Bool, forKey k: String) { change(k, NSNumber(value: v)) }
    open func set(_ u: URL?, forKey k: String) {
        guard let u else { change(k, nil); return }
        if u.isFileURL { let p = u.path, home = NSHomeDirectory(); change(k, home != "/" && p.hasPrefix(home + "/") ? "~" + p.dropFirst(home.count) : p) } else { change(k, try? NSKeyedArchiver.archivedData(withRootObject: NSURL(u), requiringSecureCoding: true)) }
    }
    open override func setValue(_ v: Any?, forKey k: String) { set(v, forKey: k) }
    open override func value(forKey k: String) -> Any? { object(forKey: k) }
    open func removeObject(forKey k: String) { change(k, nil) }
    open func register(defaults: [String: Any]) { let d = UserDefaults.domain(UserDefaults.registrationDomain); for (k, v) in defaults { d.values[k] = (v as? URL).map { $0.path as Any } ?? plain(v) } }
    @discardableResult open func synchronize() -> Bool { UserDefaults.domain(name).save(); return true }

    open func dictionaryRepresentation() -> [String: Any] {
        var out = UserDefaults.domain(UserDefaults.registrationDomain).values.merging(UserDefaults.domain(UserDefaults.globalDomain).values) { $1 }
        for m in more { out.merge(UserDefaults.domain(m).values) { $1 } }
        return out.merging(UserDefaults.domain(name).values) { $1 }.merging(UserDefaults.said) { $1 }
    }
    open func addSuite(named n: String) { more.append(n) }
    open func removeSuite(named n: String) { more.removeAll { $0 == n } }
    open func persistentDomain(forName n: String) -> [String: Any]? { let v = UserDefaults.domain(n).values; return v.isEmpty ? nil : v }
    open func setPersistentDomain(_ v: [String: Any], forName n: String) { let d = UserDefaults.domain(n); d.values = v.mapValues(plain); d.touch(); NotificationCenter.default.post(name: UserDefaults.didChangeNotification, object: self) }
    open func removePersistentDomain(forName n: String) { let d = UserDefaults.domain(n); let had = !d.values.isEmpty; d.values = [:]; if had || d.path.map(Files.there) ?? false { d.touch(); NotificationCenter.default.post(name: UserDefaults.didChangeNotification, object: self) } }
    open var volatileDomainNames: [String] { [UserDefaults.argumentDomain, UserDefaults.registrationDomain] + volatile.keys }
    open func volatileDomain(forName n: String) -> [String: Any] { n == UserDefaults.argumentDomain ? UserDefaults.said : n == UserDefaults.registrationDomain ? UserDefaults.domain(n).values : volatile[n] ?? [:] }
    open func setVolatileDomain(_ v: [String: Any], forName n: String) { if n == UserDefaults.argumentDomain { UserDefaults.said = v } else { volatile[n] = v } }
    open func removeVolatileDomain(forName n: String) { if n == UserDefaults.argumentDomain { UserDefaults.said = [:] } else { volatile[n] = nil } }
    open func objectIsForced(forKey k: String) -> Bool { false }
}
