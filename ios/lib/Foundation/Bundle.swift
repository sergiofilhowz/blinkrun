open class Bundle: NSObject, @unchecked Sendable {
    /// The program's own: the folder with an `Info.plist` that it is in, or the folder that it is in.
    nonisolated(unsafe) public private(set) static var main: Bundle = {
        let p = ProcessInfo.processInfo.environment["BLINKRUN_BUNDLE"] ?? Paths.parent(_native_program())
        return Bundle(folder: p)
    }()
    /// For the simulator, which runs many apps from one program.
    public static func setMain(path: String) { main = Bundle(folder: path); LocaleData.reset() }
    /// Those that were asked for by their path, for who asks by name.
    nonisolated(unsafe) private static var known: [String] = []
    /// Which bundle a class came with, when it isn't the program's: by the name of its module.
    nonisolated(unsafe) public static var ofModule: [String: String] = [:]

    public let bundlePath: String
    private init(folder: String) { bundlePath = folder; super.init() }
    public init?(path: String) {
        let p = Paths.standard(path.hasPrefix("/") ? path : FileManager.default.currentDirectoryPath + "/" + path)
        guard Files.isFolder(p) else { return nil }
        bundlePath = p
        super.init()
        if !Bundle.known.contains(p) { Bundle.known.append(p) }
    }
    public convenience init?(url: URL) { guard url.isFileURL else { return nil }; self.init(path: url.path) }
    public convenience init(for c: AnyClass) {
        let module = String(String(reflecting: c).prefix { $0 != "." })
        self.init(folder: Bundle.ofModule[module] ?? Bundle.main.bundlePath)
    }
    public convenience init?(identifier: String) { guard let b = Bundle.all.first(where: { $0.bundleIdentifier == identifier }) else { return nil }; self.init(folder: b.bundlePath) }
    private static var all: [Bundle] { [main] + (ofModule.values.sorted() + known).map { Bundle(folder: $0) } }
    private static func others(tests: Bool) -> [Bundle] { ofModule.values.filter { $0.hasSuffix(".xctest") == tests }.sorted().map { Bundle(folder: $0) } }
    open class var allBundles: [Bundle] { [main] + others(tests: true) }
    open class var allFrameworks: [Bundle] { others(tests: false) }

    open override func isEqual(_ o: Any?) -> Bool { (o as? Bundle).map { $0.bundlePath == bundlePath } ?? false }
    open override var hash: Int { bundlePath.hashValue }
    open override var description: String { "NSBundle <\(bundlePath)> (loaded)" }

    open var bundleURL: URL { URL(fileURLWithPath: bundlePath, isDirectory: true) }
    open var resourceURL: URL? { bundleURL }
    open var resourcePath: String? { bundlePath }
    open var executablePath: String? { (object(forInfoDictionaryKey: "CFBundleExecutable") as? String).map { bundlePath + "/" + $0 } ?? (self == Bundle.main ? _native_program() : nil) }
    open var executableURL: URL? { executablePath.map { URL(fileURLWithPath: $0) } }
    open var builtInPlugInsPath: String? { bundlePath + "/PlugIns" }
    open var builtInPlugInsURL: URL? { bundleURL.appendingPathComponent("PlugIns", isDirectory: true) }
    open var privateFrameworksPath: String? { bundlePath + "/Frameworks" }
    open var privateFrameworksURL: URL? { bundleURL.appendingPathComponent("Frameworks", isDirectory: true) }
    open var sharedSupportURL: URL? { bundleURL.appendingPathComponent("SharedSupport", isDirectory: true) }
    open var appStoreReceiptURL: URL? { bundleURL.appendingPathComponent("StoreKit/sandboxReceipt") }
    open var isLoaded: Bool { true }
    open func load() -> Bool { true }
    open func classNamed(_ n: String) -> AnyClass? { NSKeyedUnarchiver.finder?(n) ?? _classNamed(n) }

    // MARK: What it says of itself

    open lazy var infoDictionary: [String: Any]? = {
        guard let b = Files.read(bundlePath + "/Info.plist") else { return [:] }
        return (try? PropertyListSerialization.propertyList(from: Data(b), format: nil)) as? [String: Any] ?? [:]
    }()
    private lazy var info: [String: Any] = {
        guard let l = preferredLocalizations.first, let b = Files.read("\(bundlePath)/\(l).lproj/InfoPlist.strings") else { return [:] }
        return (try? PropertyListSerialization.propertyList(from: Data(b), format: nil)) as? [String: Any] ?? [:]
    }()
    open var localizedInfoDictionary: [String: Any]? { info }
    open func object(forInfoDictionaryKey k: String) -> Any? { info[k] ?? infoDictionary?[k] }
    open var bundleIdentifier: String? { infoDictionary?["CFBundleIdentifier"] as? String }
    open var principalClass: AnyClass? { (infoDictionary?["NSPrincipalClass"] as? String).flatMap(classNamed) }

    // MARK: Languages

    open lazy var localizations: [String] = {
        let all = _native_list(bundlePath).filter { $0.hasSuffix(".lproj") }.map { String($0.dropLast(6)) }
        return all.isEmpty ? (infoDictionary?["CFBundleLocalizations"] as? [String]) ?? developmentLocalization.map { [$0] } ?? [] : all.sorted()
    }()
    open var developmentLocalization: String? { infoDictionary?["CFBundleDevelopmentRegion"] as? String }
    open lazy var preferredLocalizations: [String] = {
        let all = localizations.filter { $0 != "Base" }, found = Bundle.preferredLocalizations(from: all)
        return found.isEmpty ? developmentLocalization.map { [$0] } ?? [] : found
    }()
    open class func preferredLocalizations(from all: [String]) -> [String] { preferredLocalizations(from: all, forPreferences: nil) }
    open class func preferredLocalizations(from all: [String], forPreferences wanted: [String]?) -> [String] {
        func parts(_ s: String) -> [String] { let l = LocaleData.of(s); return LocaleData.likely(l.language ?? "en", l.script, l.region) }
        for w in wanted ?? Locale.preferredLanguages {
            let p = parts(w)
            if let one = all.first(where: { $0.replacingOccurrences(of: "_", with: "-") == w.replacingOccurrences(of: "_", with: "-") }) ?? all.first(where: { let q = parts($0); return q == p }) ?? all.first(where: { let q = parts($0); return q[0] == p[0] && q[1] == p[1] }) {
                // The language with no place is there for what this one lacks.
                let base = LocaleData.of(one).language ?? one
                return parts(one) != p && base != one && all.contains(base) ? [one, base] : [one]
            }
        }
        return [all.first ?? "en"]
    }

    // MARK: Files

    /// Where it may be: with no language, then in each of those that are preferred, then in the one that has them all.
    private func folders(_ sub: String?, _ language: String?) -> [String] {
        let under = sub.map { $0.isEmpty ? "" : "/" + $0 } ?? ""
        if let language { return [bundlePath + under + "/\(language).lproj"] }
        return [bundlePath + under] + preferredLocalizations.map { bundlePath + under + "/\($0).lproj" } + [bundlePath + under + "/Base.lproj"]
    }
    open func path(forResource name: String?, ofType ext: String?, inDirectory sub: String?, forLocalization language: String?) -> String? {
        let e = ext.map { $0.isEmpty ? "" : $0.hasPrefix(".") ? $0 : "." + $0 } ?? ""
        for f in folders(sub, language) {
            guard let name, !name.isEmpty else { if let one = _native_list(f).sorted().first(where: { !e.isEmpty && $0.hasSuffix(e) }) { return f + "/" + one }; continue }
            // A phone looks for its own version of a file first.
            for own in ["~iphone", ""] { let p = f + "/" + name + own + e; if Files.there(p) { return p } }
        }
        return nil
    }
    open func path(forResource n: String?, ofType e: String?) -> String? { path(forResource: n, ofType: e, inDirectory: nil, forLocalization: nil) }
    open func path(forResource n: String?, ofType e: String?, inDirectory d: String?) -> String? { path(forResource: n, ofType: e, inDirectory: d, forLocalization: nil) }
    open func url(forResource n: String?, withExtension e: String?) -> URL? { path(forResource: n, ofType: e).map { URL(fileURLWithPath: $0) } }
    open func url(forResource n: String?, withExtension e: String?, subdirectory d: String?) -> URL? { path(forResource: n, ofType: e, inDirectory: d).map { URL(fileURLWithPath: $0) } }
    open func url(forResource n: String?, withExtension e: String?, subdirectory d: String?, localization l: String?) -> URL? { path(forResource: n, ofType: e, inDirectory: d, forLocalization: l).map { URL(fileURLWithPath: $0) } }
    open func paths(forResourcesOfType ext: String?, inDirectory sub: String?, forLocalization l: String?) -> [String] {
        let e = ext.map { $0.isEmpty ? "" : $0.hasPrefix(".") ? $0 : "." + $0 } ?? ""
        return folders(sub, l).flatMap { f in _native_list(f).sorted().filter { e.isEmpty ? !$0.hasSuffix(".lproj") : $0.hasSuffix(e) }.map { f + "/" + $0 } }
    }
    open func paths(forResourcesOfType e: String?, inDirectory d: String?) -> [String] { paths(forResourcesOfType: e, inDirectory: d, forLocalization: nil) }
    open func urls(forResourcesWithExtension e: String?, subdirectory d: String?) -> [URL]? { let all = paths(forResourcesOfType: e, inDirectory: d); return all.isEmpty ? nil : all.map { URL(fileURLWithPath: $0) } }
    open func urls(forResourcesWithExtension e: String?, subdirectory d: String?, localization l: String?) -> [URL]? { let all = paths(forResourcesOfType: e, inDirectory: d, forLocalization: l); return all.isEmpty ? nil : all.map { URL(fileURLWithPath: $0) } }

    // MARK: Words

    private var tables: [String: [String: Any]] = [:]
    private func table(_ name: String, _ language: String?) -> [String: Any] {
        let k = (language ?? "") + "/" + name
        if let t = tables[k] { return t }
        var out: [String: Any] = [:]
        for ext in ["strings", "stringsdict"] {
            guard let p = path(forResource: name, ofType: ext, inDirectory: nil, forLocalization: language), let b = Files.read(p), let t = (try? PropertyListSerialization.propertyList(from: Data(b), format: nil)) as? [String: Any] else { continue }
            out.merge(t) { $1 }
        }
        tables[k] = out
        return out
    }
    open func localizedString(forKey k: String, value: String?, table name: String?) -> String {
        let t = table(name.map { $0.isEmpty ? "Localizable" : $0 } ?? "Localizable", nil)
        if let s = t[k] as? String { return s }
        // Words that change with a number carry their rules with them, for String(format:locale:) to read.
        if let d = t[k] as? [String: Any], let s = d["NSStringLocalizedFormatKey"] as? String { Plurals.rules[s] = d; return s }
        return value.map { $0.isEmpty ? k : $0 } ?? k
    }
}
/// What a `.stringsdict` says: `%#@files@` and, for `files`, a form for one, for few and for the others.
enum Plurals {
    nonisolated(unsafe) static var rules: [String: [String: Any]] = [:]
    static func text(_ format: String, _ rule: [String: Any], _ args: [CVarArg], _ locale: Locale?) -> String {
        var out = format, at = 0
        while let r = out.range(of: "%#@"), let end = out[r.upperBound...].firstIndex(of: "@") {
            let name = String(out[r.upperBound..<end])
            guard let one = rule[name] as? [String: Any], at < args.count else { break }
            let n = (args[at] as? any BinaryInteger).map { Double(Int64(truncatingIfNeeded: $0)) } ?? (args[at] as? Double) ?? 0, l = (locale ?? .current).held
            let form = (n == 0 ? one["zero"] as? String : nil) ?? one[l.plural(n)] as? String ?? one["other"] as? String ?? ""
            out.replaceSubrange(r.lowerBound...end, with: String(format: form, locale: locale, arguments: [args[at]]))
            at += 1
        }
        return out
    }
}
public func NSLocalizedString(_ key: String, tableName: String? = nil, bundle: Bundle = .main, value: String = "", comment: String) -> String { bundle.localizedString(forKey: key, value: value, table: tableName) }

// MARK: String(localized:)

extension String {
    /// What is between the parts of a text to be translated, as its key has them: `%lld files`.
    public struct LocalizationValue: ExpressibleByStringInterpolation, Equatable, Codable, Sendable {
        var key: String
        private var values: [String]
        public init(_ s: String) { (key, values) = (s, []) }
        public init(stringLiteral s: String) { self.init(s) }
        public init(stringInterpolation i: StringInterpolation) { (key, values) = (i.key, i.values) }
        public struct StringInterpolation: StringInterpolationProtocol {
            var key = "", values: [String] = [], numbers: [Double?] = []
            public init(literalCapacity: Int, interpolationCount: Int) { key.reserveCapacity(literalCapacity) }
            public mutating func appendLiteral(_ s: String) { key += s.replacingOccurrences(of: "%", with: "%%") }
            private mutating func add(_ spec: String, _ s: String) { key += spec; values.append(s) }
            public mutating func appendInterpolation(_ s: String) { add("%@", s) }
            public mutating func appendInterpolation<T: BinaryInteger>(_ v: T) { add("%lld", String(v)) }
            public mutating func appendInterpolation(_ v: Double) { add("%lf", String(format: "%lf", v)) }
            public mutating func appendInterpolation(_ v: Float) { add("%f", String(format: "%f", v)) }
            public mutating func appendInterpolation<T: BinaryInteger>(_ v: T, specifier: String) { add(specifier, String(format: specifier, Int(v))) }
            public mutating func appendInterpolation(_ v: Double, specifier: String) { add(specifier, String(format: specifier, v)) }
            public mutating func appendInterpolation<S: FormatStyle>(_ v: S.FormatInput, format: S) where S.FormatOutput == String { add("%@", format.format(v)) }
            public mutating func appendInterpolation<T>(_ v: T) { add("%@", "\(v)") }
        }
        func said(_ bundle: Bundle?, _ table: String?, _ value: String?) -> String {
            let s = (bundle ?? .main).localizedString(forKey: key, value: value, table: table)
            guard s.utf8.contains(37) else { return s }
            // Each value takes the place of its mark, by order or by its number: `%2$@`.
            var out = "", i = s.startIndex, next = 0
            while i < s.endIndex {
                guard s[i] == "%" else { out.append(s[i]); i = s.index(after: i); continue }
                var j = s.index(after: i), digits = ""
                if j < s.endIndex, s[j] == "%" { out += "%"; i = s.index(after: j); continue }
                while j < s.endIndex, s[j].isNumber { digits.append(s[j]); j = s.index(after: j) }
                var at = next
                if j < s.endIndex, s[j] == "$", let n = Int(digits) { at = n - 1; j = s.index(after: j) } else { next += 1 }
                while j < s.endIndex, !"@diuxXfFgGeEsc".contains(s[j]) { j = s.index(after: j) }
                if at < values.count { out += values[at] }
                i = j < s.endIndex ? s.index(after: j) : j
            }
            return out
        }
    }
    public init(localized v: LocalizationValue, table: String? = nil, bundle: Bundle? = nil, locale: Locale = .current, comment: StaticString? = nil) { self = v.said(bundle, table, nil) }
    public init(localized k: StaticString, defaultValue v: LocalizationValue, table: String? = nil, bundle: Bundle? = nil, locale: Locale = .current, comment: StaticString? = nil) { self = (bundle ?? .main).localizedString(forKey: "\(k)", value: v.said(nil, "\u{0}", nil), table: table) }
    public init(localized r: LocalizedStringResource) { self = r.said }
}
public struct LocalizedStringResource: ExpressibleByStringInterpolation, Equatable, Codable, Sendable, CustomLocalizedStringResourceConvertible {
    public enum BundleDescription: Codable, Equatable, Sendable { case main, atURL(URL), forModule(String); public static func forClass(_ c: AnyClass) -> Self { .atURL(Bundle(for: c).bundleURL) } }
    public let key: String, defaultValue: String.LocalizationValue, table: String?
    public var locale: Locale, bundle: BundleDescription
    public init(_ v: String.LocalizationValue, table: String? = nil, locale: Locale = .current, bundle: BundleDescription = .main, comment: StaticString? = nil) { (key, defaultValue, self.table, self.locale, self.bundle) = (v.key, v, table, locale, bundle) }
    public init(_ k: StaticString, defaultValue v: String.LocalizationValue, table: String? = nil, locale: Locale = .current, bundle: BundleDescription = .main, comment: StaticString? = nil) { (key, defaultValue, self.table, self.locale, self.bundle) = ("\(k)", v, table, locale, bundle) }
    public init(stringLiteral s: String) { self.init(String.LocalizationValue(s)) }
    public init(stringInterpolation i: String.LocalizationValue.StringInterpolation) { self.init(String.LocalizationValue(stringInterpolation: i)) }
    var said: String { var b = Bundle.main; if case let .atURL(u) = bundle, let one = Bundle(url: u) { b = one }; return key == defaultValue.key ? defaultValue.said(b, table, nil) : b.localizedString(forKey: key, value: defaultValue.said(nil, "\u{0}", nil), table: table) }
    public var localizedStringResource: LocalizedStringResource { self }
}
public protocol CustomLocalizedStringResourceConvertible { var localizedStringResource: LocalizedStringResource { get } }
