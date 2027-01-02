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
    /// Those that the program made by their path are there too.
    private static func made(frameworks: Bool, _ there: [Bundle]) -> [Bundle] { there + known.filter { k in k.hasSuffix(".framework") == frameworks && !there.contains { $0.bundlePath == k } }.map { Bundle(folder: $0) } }
    open class var allBundles: [Bundle] { made(frameworks: false, [main] + others(tests: true)) }
    open class var allFrameworks: [Bundle] { made(frameworks: true, others(tests: false)) }

    open override func isEqual(_ o: Any?) -> Bool { (o as? Bundle).map { $0.bundlePath == bundlePath } ?? false }
    open override var hash: Int { bundlePath.hashValue }
    open override var description: String { "NSBundle <\(bundlePath)> (loaded)" }

    open var bundleURL: URL { URL(fileURLWithPath: bundlePath, isDirectory: true) }
    open var resourceURL: URL? { bundleURL }
    open var resourcePath: String? { bundlePath }
    /// That of a bundle whose file isn't there is none; what runs always has one.
    open var executablePath: String? {
        guard let name = object(forInfoDictionaryKey: "CFBundleExecutable") as? String else { return self == Bundle.main ? _native_program() : nil }
        let at = bundlePath + "/" + name
        return self == Bundle.main || Files.there(at) ? at : nil
    }
    open var executableURL: URL? { executablePath.map { URL(fileURLWithPath: $0) } }
    open var builtInPlugInsPath: String? { bundlePath + "/PlugIns" }
    open var builtInPlugInsURL: URL? { bundleURL.appendingPathComponent("PlugIns", isDirectory: true) }
    open var privateFrameworksPath: String? { bundlePath + "/Frameworks" }
    open var privateFrameworksURL: URL? { bundleURL.appendingPathComponent("Frameworks", isDirectory: true) }
    open var sharedFrameworksPath: String? { bundlePath + "/SharedFrameworks" }
    open var sharedFrameworksURL: URL? { bundleURL.appendingPathComponent("SharedFrameworks", isDirectory: true) }
    open var sharedSupportPath: String? { bundlePath + "/SharedSupport" }
    open var sharedSupportURL: URL? { bundleURL.appendingPathComponent("SharedSupport", isDirectory: true) }
    open var appStoreReceiptURL: URL? { bundleURL.appendingPathComponent("StoreKit/sandboxReceipt") }
    open var isLoaded: Bool { true }
    open func load() -> Bool { true }
    open func classNamed(_ n: String) -> AnyClass? { NSClassFromString(n) }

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
        // What is in Base is in the language that the app was written in, and there is no folder for that one then.
        let own = localizations.contains("Base") ? developmentLocalization.map { [$0] } ?? [] : []
        let all = localizations.filter { $0 != "Base" }
        // What is said in an app is in one language: its bundles have that of the whole, whatever else they could say.
        let app = Bundle.main, wanted = self === app || app.localizations.isEmpty || app.infoDictionary?["CFBundleAllowMixedLocalizations"] as? Bool == true ? Locale.preferredLanguages : Bundle.main.preferredLocalizations
        return Bundle.matched(own.filter { !all.contains($0) } + all, wanted) ?? (developmentLocalization ?? all.first).map { [$0] } ?? []
    }()
    /// The one that a language's people would read, or that it was written in.
    func language(for l: Locale) -> String? { Bundle.matched(localizations.filter { $0 != "Base" }, [l.identifier])?.first ?? developmentLocalization }
    open class func preferredLocalizations(from all: [String]) -> [String] { preferredLocalizations(from: all, forPreferences: nil) }
    open class func preferredLocalizations(from all: [String], forPreferences wanted: [String]?) -> [String] { matched(all, wanted ?? Locale.preferredLanguages) ?? [all.first ?? "en"] }
    private static func matched(_ all: [String], _ wanted: [String]) -> [String]? {
        func parts(_ s: String) -> [String] { let l = LocaleData.of(s); return LocaleData.likely(l.language ?? "en", l.script, l.region) }
        for w in wanted {
            let p = parts(w)
            if let one = all.first(where: { $0.replacingOccurrences(of: "_", with: "-") == w.replacingOccurrences(of: "_", with: "-") }) ?? all.first(where: { let q = parts($0); return q == p }) ?? all.first(where: { let q = parts($0); return q[0] == p[0] && q[1] == p[1] }) {
                // The language with no place is there for what this one lacks.
                let base = LocaleData.of(one).language ?? one
                return parts(one) != p && base != one && all.contains(base) ? [one, base] : [one]
            }
        }
        return nil
    }

    // MARK: Files

    /// Where it may be: with no language, then in each of those that are preferred, then in the one that has them all.
    private func folders(_ sub: String?, _ language: String?, all many: Bool = false) -> [String] {
        let under = sub.map { $0.isEmpty ? "" : "/" + $0 } ?? ""
        if let language { return [bundlePath + under, bundlePath + under + "/\(language).lproj"] }
        // What a language lacks is there in the one that the app was written in, but for who asks for all that there is.
        let all = preferredLocalizations, last = many ? nil : developmentLocalization.flatMap { all.contains($0) ? nil : $0 }
        return [bundlePath + under] + (all + [last, "Base"].compactMap { $0 }).map { bundlePath + under + "/\($0).lproj" }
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
        // What two languages have counts once: the one that comes first has it.
        var seen = Set<String>()
        return folders(sub, l, all: true).flatMap { f in _native_list(f).sorted().filter { (e.isEmpty || $0.hasSuffix(e)) && seen.insert($0).inserted }.map { f + "/" + $0 } }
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
            out.merge(t) { old, new in
                // Words for each kind of device: those of a phone, or else those of all others.
                guard let d = (new as? [String: Any])?["NSStringDeviceSpecificRuleType"] as? [String: Any] else { return new }
                return d["iphone"] ?? old
            }
        }
        for (k, v) in out { if let d = (v as? [String: Any])?["NSStringDeviceSpecificRuleType"] as? [String: Any] { out[k] = d["iphone"] ?? d["other"] } }
        tables[k] = out
        return out
    }
    /// Whether it has any words, those without a language among them: a `Localizable.strings` beside the folders of the languages
    private(set) lazy var worded = ([""] + localizations.map { "/\($0).lproj" }).contains { f in _native_list(bundlePath + f).contains { $0.hasSuffix(".strings") && $0 != "InfoPlist.strings" || $0.hasSuffix(".stringsdict") } }
    func entry(_ k: String, _ name: String?, _ language: String?) -> Wording? {
        switch table(name.map { $0.isEmpty ? "Localizable" : $0 } ?? "Localizable", language)[k] {
        case let s as String: Wording(format: s, forms: [:])
        case let d as [String: Any]: (d["NSStringLocalizedFormatKey"] as? String).map { Wording(format: $0, forms: d) }
        default: nil
        }
    }
    open func localizedString(forKey k: String, value: String?, table name: String?) -> String {
        let t = table(name.map { $0.isEmpty ? "Localizable" : $0 } ?? "Localizable", nil)
        if let s = t[k] as? String { return s }
        // Words that change with a number carry their rules with them, for String(format:locale:) to read.
        if let d = t[k] as? [String: Any], let s = d["NSStringLocalizedFormatKey"] as? String { return Plurals.named(s, d) }
        return value.map { $0.isEmpty ? k : $0 } ?? k
    }
    /// In the one of these languages that it has, whatever language the phone is in
    open func localizedString(forKey k: String, value: String?, table name: String?, localizations wanted: [Locale.Language]) -> String {
        for l in Bundle.matched(localizations, wanted.map(\.maximalIdentifier)) ?? [] { if let w = entry(k, name, l) { return w.forms.isEmpty ? w.format : Plurals.named(w.format, w.forms) } }
        return value.map { $0.isEmpty ? k : $0 } ?? k
    }
}
/// What a `.stringsdict` says: `%#@files@` and, for `files`, a form for one, for few and for the others.
enum Plurals {
    nonisolated(unsafe) static var rules: [String: [String: Any]] = [:]
    /// The format by which these rules are found. Another key may have the same one with rules of its own: then its parts get names that nobody else has.
    static func named(_ format: String, _ rule: [String: Any]) -> String {
        var (format, rule, n) = (format, rule, 1)
        while let known = rules[format], !NSDictionary(dictionary: known).isEqual(to: rule) {
            n += 1
            for (name, forms) in rule where forms is [String: Any] && format.contains("#@\(name)@") {
                let new = name.components(separatedBy: "\u{2060}")[0] + "\u{2060}\(n)"
                format = format.replacingOccurrences(of: "#@\(name)@", with: "#@\(new)@")
                (rule[name], rule[new]) = (nil, forms)
            }
        }
        rules[format] = rule
        return format
    }
    /// The format with the forms that these numbers ask for, in which each value is named by its place: `%1$lld files` for `%#@files@` and a 3.
    static func open(_ format: String, _ rule: [String: Any], _ locale: Locale?, _ number: (Int) -> Double) -> String {
        let held = (locale ?? .current).held
        var out: [UInt8] = []
        /// `first` is the value that comes next where none is named, `own` the one that a form is chosen by, which is its `%arg` too.
        func read(_ f: [UInt8], _ first: Int, _ own: Int?) {
            var i = 0, next = first
            while i < f.count {
                guard f[i] == 37, i + 1 < f.count else { out.append(f[i]); i += 1; continue }
                i += 1
                if f[i] == 37 { out += [37, 37]; i += 1; continue }
                if let own, f[i...].starts(with: "arg".utf8) { out += "%\(own + 1)$lld".utf8; i += 3; continue }
                var k = i, at = 0
                while k < f.count, f[k] >= 48, f[k] <= 57 { at = at * 10 + Int(f[k] - 48); k += 1 }
                if k < f.count, f[k] == 36, at > 0 { at -= 1; i = k + 1 } else { at = next; next += 1 }
                guard f[i...].starts(with: "#@".utf8), let end = f[(i + 2)...].firstIndex(of: 64) else { out += "%\(at + 1)$".utf8; continue }
                let forms = rule[String(decoding: f[(i + 2)..<end], as: UTF8.self)] as? [String: Any], n = number(at)
                read(Array((((n == 0 ? forms?["zero"] : nil) ?? forms?[held.plural(n)] ?? forms?["other"]) as? String ?? "").utf8), at, at)
                i = end + 1
            }
        }
        read(Array(format.utf8), 0, nil)
        return String(decoding: out, as: UTF8.self)
    }
}
public func NSLocalizedString(_ key: String, tableName: String? = nil, bundle: Bundle = .main, value: String = "", comment: String) -> String { bundle.localizedString(forKey: key, value: value, table: tableName) }

// MARK: String(localized:)

extension String {
    public init(localized v: LocalizationValue, table: String? = nil, bundle: Bundle? = nil, locale: Locale = .current, comment: StaticString? = nil) { self = v.said(bundle, table, nil, locale) }
    public init(localized k: StaticString, defaultValue v: LocalizationValue, table: String? = nil, bundle: Bundle? = nil, locale: Locale = .current, comment: StaticString? = nil) { self = v.said(bundle, table, nil, key: "\(k)", locale) }
    public init(localized r: LocalizedStringResource) { self = r.said }
    /// What goes into the places that a text left open, `\(placeholder: .int)`.
    public struct LocalizationOptions { public var replacements: [any CVarArg]?; public init() {} }
    public init(localized v: LocalizationValue, options o: LocalizationOptions, table: String? = nil, bundle: Bundle? = nil, locale: Locale = .current, comment: StaticString? = nil) { self = v.with(o.replacements).said(bundle, table, nil, locale) }
    public init(localized k: StaticString, defaultValue v: LocalizationValue, options o: LocalizationOptions, table: String? = nil, bundle: Bundle? = nil, locale: Locale = .current, comment: StaticString? = nil) { self = v.with(o.replacements).said(bundle, table, nil, key: "\(k)", locale) }
    public init(localized r: LocalizedStringResource, options o: LocalizationOptions) { self = r.defaultValue.with(o.replacements).said(r.home, r.table, nil, key: r.key, r.locale, spoken: true) }
}
public struct LocalizedStringResource: ExpressibleByStringInterpolation, Equatable, Codable, Sendable, CustomLocalizedStringResourceConvertible {
    public enum BundleDescription: Codable, Equatable, Sendable { case main, atURL(URL), forModule(String); public static func forClass(_ c: AnyClass) -> Self { .atURL(Bundle(for: c).bundleURL) } }
    public let key: String, defaultValue: String.LocalizationValue, table: String?
    public var locale: Locale, bundle: BundleDescription
    public init(_ v: String.LocalizationValue, table: String? = nil, locale: Locale = .current, bundle: BundleDescription = .main, comment: StaticString? = nil) { (key, defaultValue, self.table, self.locale, self.bundle) = (v.key, v, table, locale, bundle) }
    public init(_ k: StaticString, defaultValue v: String.LocalizationValue, table: String? = nil, locale: Locale = .current, bundle: BundleDescription = .main, comment: StaticString? = nil) { (key, defaultValue, self.table, self.locale, self.bundle) = ("\(k)", v, table, locale, bundle) }
    public init(stringLiteral s: String) { self.init(String.LocalizationValue(s)) }
    public init(stringInterpolation i: String.LocalizationValue.StringInterpolation) { self.init(String.LocalizationValue(stringInterpolation: i)) }
    var home: Bundle { if case let .atURL(u) = bundle, let one = Bundle(url: u) { one } else { .main } }
    var said: String { defaultValue.said(home, table, nil, key: key, locale, spoken: true) }
    public var localizedStringResource: LocalizedStringResource { self }
}
public protocol CustomLocalizedStringResourceConvertible { var localizedStringResource: LocalizedStringResource { get } }
