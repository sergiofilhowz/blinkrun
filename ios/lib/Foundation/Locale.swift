/// A language, a place and what is particular to how someone writes. What is said in each language is in LocaleText.swift.
public struct Locale: Hashable, Codable, CustomStringConvertible, CustomDebugStringConvertible, Sendable {
    public typealias ReferenceType = NSLocale
    let held: LocaleData
    var auto = false
    /// Whether it was the device's when it was asked for, which only its JSON tells.
    private var isOwn = false

    public init(identifier: String) { held = LocaleData.of(identifier) }
    public init(components c: Components) { self.init(identifier: c.identifier) }
    public init(languageCode: LanguageCode? = nil, script: Script? = nil, languageRegion: Region? = nil) { self.init(components: Components(languageCode: languageCode, script: script, languageRegion: languageRegion)) }
    public init(languageComponents l: Language.Components) { self.init(languageCode: l.languageCode, script: l.script, languageRegion: l.region) }

    /// The one that the device is set to: `AppleLocale` among its settings, or the first language of the environment.
    public static var current: Locale { var l = Locale(identifier: LocaleData.system); l.isOwn = true; return l }
    public static var autoupdatingCurrent: Locale { var l = current; l.auto = true; return l }
    public static var preferredLanguages: [String] {
        if let all = UserDefaults.standard.object(forKey: "AppleLanguages") as? [String], !all.isEmpty { return all }
        return [Locale(identifier: LocaleData.device).identifier(.bcp47).split(separator: "-").prefix { $0 != "u" }.joined(separator: "-")]
    }
    public static var preferredLocales: [Locale] { preferredLanguages.map { Locale(identifier: $0) } }

    public var identifier: String { held.said }
    public func identifier(_ type: IdentifierType) -> String { Locale.identifier(type, from: identifier) }
    public static func identifier(_ type: IdentifierType, from s: String) -> String { type == .bcp47 ? LocaleData.of(s).bcp47 : type == .cldr ? LocaleData.of(s).cldr : LocaleData.of(s).identifier }
    public static func canonicalIdentifier(from s: String) -> String { LocaleData.of(s).said }
    public static func canonicalLanguageIdentifier(from s: String) -> String {
        let l = LocaleData.of(s), said = l.said
        if l.script == nil, let script = l.scriptSaid { return "\(l.language!)-\(script)-\(l.region!)" }
        return ["zh_TW": "zh-Hant-TW", "zh_HK": "zh-Hant-HK", "zh_MO": "zh-Hant-MO", "zh_CN": "zh-Hans"][said] ?? said.replacingOccurrences(of: "_", with: "-")
    }
    public static func components(fromIdentifier s: String) -> [String: String] {
        let l = LocaleData.of(s)
        var out: [String: String] = [:]
        out["kCFLocaleLanguageCodeKey"] = l.language
        out["kCFLocaleScriptCodeKey"] = l.scriptSaid
        out["kCFLocaleCountryCodeKey"] = l.region
        out["kCFLocaleVariantCodeKey"] = l.variant
        for (k, v) in l.keywords { out[k] = v }
        return out
    }
    public static func identifier(fromComponents c: [String: String]) -> String {
        var out = c["kCFLocaleLanguageCodeKey"] ?? "", words: [String] = []
        for k in ["kCFLocaleScriptCodeKey", "kCFLocaleCountryCodeKey", "kCFLocaleVariantCodeKey"] { if let v = c[k], !v.isEmpty { out += "_" + v } }
        for (k, v) in c.sorted(by: { $0.key < $1.key }) where !k.hasPrefix("kCFLocale") { words.append("\(k)=\(v)") }
        return words.isEmpty ? out : out + "@" + words.joined(separator: ";")
    }

    // MARK: What it is made of

    public var language: Language { Language(components: .init(languageCode: held.language.map { LanguageCode($0) }, script: held.script.map { Script($0) }, region: held.region.map { Region($0) })) }
    public var region: Region? { (held.keywords["rg"].map { String($0.prefix(2)).uppercased() } ?? held.region).map { Region($0) } }
    public var languageCode: String? { held.language }
    public var regionCode: String? { region?.identifier }
    public var scriptCode: String? { held.script }
    public var variantCode: String? { held.variant }
    public var variant: Variant? { held.variant.map { Variant($0) } }
    public var subdivision: Subdivision? { held.keywords["sd"].map { Subdivision($0) } }
    public var collation: Collation { Collation(held.keywords["collation"] ?? "standard") }
    public var collationIdentifier: String? { held.keywords["collation"] }
    public var collatorIdentifier: String? { identifier }
    public var numberingSystem: NumberingSystem { NumberingSystem(held.keywords["numbers"] ?? held.numbering) }
    public var availableNumberingSystems: [NumberingSystem] { ([held.numbering] + Set(["latn"] + held.list("nu")).subtracting([held.numbering]).sorted()).map { NumberingSystem($0) } }
    public var timeZone: TimeZone? { held.keywords["timezone"].flatMap { TimeZone(identifier: $0) } }
    public var calendar: Calendar { var c = Calendar(identifier: held.calendar); c.locale = self; return c }
    public var firstDayOfWeek: Weekday { Weekday(number: held.week.first) }
    public var hourCycle: HourCycle { held.cycle }
    public var decimalSeparator: String? { held.symbols[0] }
    public var groupingSeparator: String? { held.symbols[1] }
    public var currency: Currency? { currencyCode.map { Currency($0) } }
    public var currencyCode: String? { held.keywords["currency"]?.uppercased() ?? held.money }
    public var currencySymbol: String? { currencyCode.map { held.currency($0).symbol } ?? "¤" }
    public var measurementSystem: MeasurementSystem {
        if let said = held.keywords["measure"] { return MeasurementSystem(said) }
        let r = held.place
        return r == "US" || r == "LR" ? .us : r == "GB" || r == "MM" ? .uk : .metric
    }
    public var usesMetricSystem: Bool { measurementSystem != .us }
    private var quotes: [String] { held.list("q") }
    public var quotationBeginDelimiter: String? { quotes[0] }
    public var quotationEndDelimiter: String? { quotes[1] }
    public var alternateQuotationBeginDelimiter: String? { quotes[2] }
    public var alternateQuotationEndDelimiter: String? { quotes[3] }

    // MARK: What things are called in it

    /// What its language has no name for is called as in the first of the user's languages that has one.
    fileprivate func called(_ keys: String..., of: String) -> String? {
        for l in [held] + Locale.preferredLanguages.map({ LocaleData.of($0) }) { for k in keys { if let one = l.name(k, of) { return one } } }
        return nil
    }
    public func localizedString(forLanguageCode c: String) -> String? { held.name("Nl", c.lowercased()) ?? called("Nl", of: LocaleData.of(c).language ?? c) }
    public func localizedString(forRegionCode c: String) -> String? { called("Nr", of: c.uppercased()) }
    public func localizedString(forScriptCode c: String) -> String? { called("Nsa", "Ns", of: c) }
    public func localizedString(forVariantCode c: String) -> String? { called("Nv", of: c) ?? c }
    public func localizedString(forCurrencyCode c: String) -> String? {
        let c = c.uppercased()
        func said(_ l: LocaleData) -> String? { l.find("c" + c).flatMap { $0.count > 2 && $0[2] != c ? $0[2] : nil } ?? l.name("Nc", c) }
        return said(held) ?? said(.of("en"))
    }
    public func localizedString(for c: Calendar.Identifier) -> String? { called("Ntcalendar", of: c.cldr) }
    public func localizedString(forCollationIdentifier c: String) -> String? { called("Ntcollation", of: c) }
    public var exemplarCharacterSet: CharacterSet? { held.list("X").first.flatMap(TransformReader.letters) }
    public func localizedString(forIdentifier s: String) -> String? {
        let l = LocaleData.of(s)
        guard let code = l.language, var name = called("Nl", of: code) else { return nil }
        var rest: [String] = []
        if let script = l.scriptSaid {
            // `traditional Chinese` is a name of its own, that may have its brackets already.
            if let one = held.name("Nl", code + "_" + script) {
                name = one
                let marks = held.list("Np")[0].components(separatedBy: "{1}")
                if name.hasSuffix(marks[1]), let at = name.range(of: marks[0].replacingOccurrences(of: "{0}", with: "")) { rest = [String(name[at.upperBound...].dropLast(marks[1].count))]; name = String(name[..<at.lowerBound]) }
            } else { rest.append(called("Ns", of: script) ?? script) }
        }
        if let r = l.region { rest.append(called("Nr", of: r) ?? r) }
        if let v = l.variant { rest.append(localizedString(forVariantCode: v)!) }
        for (k, v) in l.keywords.sorted(by: { $0.key < $1.key }) {
            if k == "numbers" { unready("the name of the digits \(v)") }
            rest.append((called("Nk", of: k) ?? k) + "=" + ((k == "currency" ? localizedString(forCurrencyCode: v) : called("Nt" + k, of: v)) ?? v))
        }
        let p = held.list("Np")
        return rest.isEmpty ? name : p[0].replacingOccurrences(of: "{0}", with: name).replacingOccurrences(of: "{1}", with: rest.dropFirst().reduce(rest[0]) { p[1].replacingOccurrences(of: "{0}", with: $0).replacingOccurrences(of: "{1}", with: $1) })
    }

    // MARK: Lists

    public static var isoLanguageCodes: [String] { LocaleText.world("isolanguages") }
    public static var isoRegionCodes: [String] { LocaleText.world("isoregions").filter { $0.utf8.first! > 57 && !["QO", "EU", "EZ", "UN"].contains($0) } }
    public static var isoCurrencyCodes: [String] { LocaleText.world("isomoney") }
    public static var commonISOCurrencyCodes: [String] { LocaleText.world("commonmoney") }
    public static var availableIdentifiers: [String] { LocaleText.world("available") }
    public static func characterDirection(forLanguage l: String) -> LanguageDirection { Language(identifier: l).characterDirection }
    public static func lineDirection(forLanguage l: String) -> LanguageDirection { .topToBottom }

    public static func == (a: Locale, b: Locale) -> Bool { a.held === b.held && a.auto == b.auto || a.identifier == b.identifier && a.auto == b.auto }
    public func hash(into h: inout Hasher) { h.combine(identifier) }
    public var description: String { "\(identifier) (\(auto ? "autoupdating" : "fixed") \(identifier))" }
    public var debugDescription: String { description }
    private enum Keys: String, CodingKey { case identifier, current, preferences }
    private struct Preferences: Encodable { var langs = Locale.preferredLanguages, locale = LocaleData.device }
    public init(from decoder: any Decoder) throws {
        let all = try decoder.container(keyedBy: Keys.self)
        self.init(identifier: try all.decode(String.self, forKey: .identifier))
        if let kind = try all.decodeIfPresent(Int.self, forKey: .current), kind > 0 { self = kind == 2 ? .autoupdatingCurrent : .current }
    }
    public func encode(to encoder: any Encoder) throws { var all = encoder.container(keyedBy: Keys.self); try all.encode(identifier, forKey: .identifier); try all.encode(auto ? 2 : isOwn ? 1 : 0, forKey: .current); if auto || isOwn { try all.encode(Preferences(), forKey: .preferences) } }

    // MARK: Its parts as values

    public enum IdentifierType: Codable, Sendable { case icu, bcp47, cldr }
    @_foreign("NSLocaleLanguageDirection") public enum LanguageDirection: UInt, Codable, Sendable { case unknown, leftToRight, rightToLeft, topToBottom, bottomToTop }
    public enum HourCycle: String, Codable, Sendable { case zeroToEleven = "h11", oneToTwelve = "h12", zeroToTwentyThree = "h23", oneToTwentyFour = "h24" }
    public enum Weekday: String, Codable, CaseIterable, Sendable {
        case sunday = "sun", monday = "mon", tuesday = "tue", wednesday = "wed", thursday = "thu", friday = "fri", saturday = "sat"
        init(number n: Int) { self = Weekday.allCases[(n + 6) % 7] }
        var number: Int { Weekday.allCases.firstIndex(of: self)! + 1 }
    }
    public struct LanguageCode: LocaleCode {
        public var identifier: String
        public init(_ s: String) { identifier = s }
        public enum IdentifierType: Codable, Sendable { case alpha2, alpha3 }
        public var isISOLanguage: Bool { Locale.isoLanguageCodes.contains(identifier) }
        public func identifier(_ t: IdentifierType) -> String? {
            let n = identifier.utf8.count, threes = LocaleText.world("threes")
            switch t {
            case .alpha3: return n == 3 ? identifier : threes.first { $0.hasPrefix(identifier + "~") }.map { String($0.suffix(3)) }
            case .alpha2: return n == 2 ? identifier : threes.first { $0.hasSuffix("~" + identifier) }.map { String($0.prefix(2)) } ?? (isISOLanguage ? identifier : nil)
            }
        }
        public static var isoLanguageCodes: [Self] { Locale.isoLanguageCodes.map { Self($0) } }
    }
    public struct Region: LocaleCode {
        public var identifier: String
        public init(_ s: String) { identifier = s }
        public var isISORegion: Bool { Locale.isoRegionCodes.contains(identifier) || !subRegions.isEmpty || identifier == "ZZ" }
        public static var isoRegions: [Self] { LocaleText.world("isoregions").map { Self($0) } }
        private static func parts(_ key: String) -> [(String, [String])] { LocaleText.world(key).map { l in let p = l.split(separator: "~"); return (String(p[0]), p[1].split(separator: ",").map(String.init)) } }
        /// The world in its parts, and what is made of some of them: the European Union, Latin America.
        private static let within = parts("within"), groups = parts("groups")
        private static let continents: Set = ["002", "009", "019", "142", "150"]
        /// The parts of the world that it is made of
        public var subRegions: [Region] { (Region.within.first { $0.0 == identifier } ?? Region.groups.first { $0.0 == identifier })?.1.map { Region($0) } ?? [] }
        public var containingRegion: Region? { Region.within.first { $0.1.contains(identifier) }.map { Region($0.0) } }
        public var continent: Region? {
            guard var r = containingRegion, !Region.continents.contains(identifier) else { return nil }
            while !Region.continents.contains(r.identifier) { guard let more = r.containingRegion else { return nil }; r = more }
            return r
        }
        /// The part of a continent that it is in
        public var subcontinent: Region? {
            var r = self
            while let more = r.containingRegion { if Region.continents.contains(more.identifier) { return r == self && !r.subRegions.isEmpty ? nil : r }; r = more }
            return nil
        }
    }
    public struct Script: LocaleCode {
        public var identifier: String
        public init(_ s: String) { identifier = s }
        /// What has a name is one of ISO 15924's; an iPhone says so of whatever hasn't four letters too.
        public var isISOScript: Bool { identifier.utf8.count != 4 || Locale(identifier: "en").localizedString(forScriptCode: identifier.prefix(1).uppercased() + identifier.dropFirst().lowercased()) != nil }
    }
    public struct Variant: LocaleCode { public var identifier: String; public init(_ s: String) { identifier = s }; public static let posix: Self = "POSIX" }
    public struct Subdivision: LocaleCode { public var identifier: String; public init(_ s: String) { identifier = s } }
    public struct Collation: LocaleCode { public var identifier: String; public init(_ s: String) { identifier = s }; public static let standard: Self = "standard", searchRules: Self = "search"; public static var availableCollations: [Self] { LocaleText.world("collations").map { Self($0) } } }
    public struct NumberingSystem: LocaleCode {
        public var identifier: String
        public init(_ s: String) { identifier = s }
        public static var availableNumberingSystems: [Self] { LocaleText.world("numberings").map { Self($0) } }
    }
    public struct MeasurementSystem: LocaleCode {
        public var identifier: String
        public init(_ s: String) { identifier = s }
        public static let metric: Self = "metric", us: Self = "ussystem", uk: Self = "uksystem"
        public static var measurementSystems: [Self] { [.metric, .us, .uk] }
    }
    public struct Currency: LocaleCode {
        public var identifier: String
        public init(_ s: String) { identifier = s }
        public static let unknown: Self = "XXX"
        public var isISOCurrency: Bool { Locale.isoCurrencyCodes.contains(identifier.uppercased()) }
        public static var isoCurrencies: [Self] { Locale.isoCurrencyCodes.map { Self($0) } }
    }
    public struct Language: Hashable, Codable, Sendable {
        public struct Components: Hashable, Codable, Sendable {
            public var languageCode: LanguageCode?, script: Script?, region: Region?
            public init(languageCode: LanguageCode? = nil, script: Script? = nil, region: Region? = nil) { (self.languageCode, self.script, self.region) = (languageCode, script, region) }
            public init(language: Language) { self = language.components }
            public init(identifier s: String) { let l = LocaleData.of(s); self.init(languageCode: l.language.map { LanguageCode($0) }, script: l.script.map { Script($0) }, region: l.region.map { Region($0) }) }
        }
        var components: Components
        public init(components: Components) { self.components = components }
        public init(languageCode: LanguageCode? = nil, script: Script? = nil, region: Region? = nil) { components = Components(languageCode: languageCode, script: script, region: region) }
        public init(identifier: String) { components = Components(identifier: identifier) }
        private var full: [String] { LocaleData.likely(components.languageCode?.identifier ?? "und", components.script?.identifier, components.region?.identifier) }
        public var languageCode: LanguageCode? { components.languageCode }
        /// The one that it is most often written in, when it doesn't say.
        public var script: Script? { components.script ?? (full.count > 1 && !full[1].isEmpty ? Script(full[1]) : nil) }
        public var region: Region? { components.region }
        public var maximalIdentifier: String { full.filter { !$0.isEmpty }.joined(separator: "-") }
        public var minimalIdentifier: String {
            let f = full
            if LocaleData.likely(f[0], nil, nil) == f { return f[0] }
            if LocaleData.likely(f[0], nil, f[2]) == f { return "\(f[0])-\(f[2])" }
            if LocaleData.likely(f[0], f[1], nil) == f { return "\(f[0])-\(f[1])" }
            return maximalIdentifier
        }
        public var characterDirection: LanguageDirection { ["Arab", "Aran", "Hebr", "Thaa", "Syrc", "Nkoo", "Adlm", "Rohg", "Mand"].contains(script?.identifier ?? "") && !isStrange ? .rightToLeft : .leftToRight }
        /// In a script that there is nothing known of for the language, which then goes as the language does: Azeri in Arabic letters
        private var isStrange: Bool {
            guard let l = components.languageCode?.identifier, let s = components.script?.identifier, LocaleData.likely(l, nil, nil)[1] != s else { return false }
            let all = Locale.availableIdentifiers
            return all.contains(l) && !all.contains("\(l)_\(s)")
        }
        public var lineLayoutDirection: LanguageDirection { .topToBottom }
        /// Whose words it takes where it has none of its own: British English of the one of the world, Mexico's Spanish of Latin America's.
        public var parent: Language? {
            guard let l = components.languageCode, l != "root" else { return nil }
            let root = Language(languageCode: "root"), usual = LocaleData.likely(l.identifier, nil, nil)
            if let s = script, s.identifier != usual[1], LocaleData.likely(l.identifier, nil, components.region?.identifier)[1] != s.identifier || l == "sr" || l == "zh" && components.region == nil { return root }
            guard let r = components.region else { return components.script == nil ? root : Language(languageCode: l) }
            if l == "nb" || l == "nn" || l == "no" { return Language(languageCode: "no") }
            if let near = LocaleData.kin(l.identifier, r.identifier) { return Language(languageCode: l, region: Region(near)) }
            return Language(languageCode: l, script: components.script)
        }
        public func hasCommonParent(with o: Language) -> Bool { languageCode == o.languageCode && script == o.script }
        public func isEquivalent(to o: Language) -> Bool { maximalIdentifier == o.maximalIdentifier }
        public static var systemLanguages: [Language] { Locale.preferredLanguages.map { Language(identifier: $0) } }
    }
    public struct Components: Hashable, Codable, Sendable {
        public var languageComponents: Language.Components
        public var calendar: Calendar.Identifier?, collation: Collation?, currency: Currency?, numberingSystem: NumberingSystem?, firstDayOfWeek: Weekday?, hourCycle: HourCycle?, measurementSystem: MeasurementSystem?
        public var region: Region?, subdivision: Subdivision?, timeZone: TimeZone?, variant: Variant?
        public init(languageCode: LanguageCode? = nil, script: Script? = nil, languageRegion: Region? = nil) { languageComponents = .init(languageCode: languageCode, script: script, region: languageRegion) }
        public init(identifier s: String) { self.init(locale: Locale(identifier: s)) }
        public init(locale: Locale) {
            languageComponents = locale.language.components
            let k = locale.held.keywords
            calendar = k["calendar"].map { _ in locale.held.calendar }
            collation = k["collation"].map { Collation($0) }
            currency = k["currency"].map { Currency($0) }
            numberingSystem = k["numbers"].map { NumberingSystem($0) }
            firstDayOfWeek = k["fw"].flatMap { Weekday(rawValue: $0) }
            hourCycle = k["hours"].flatMap { HourCycle(rawValue: $0) }
            measurementSystem = k["measure"].map { MeasurementSystem($0) }
            region = k["rg"].map { Region(String($0.prefix(2)).uppercased()) }
            subdivision = k["sd"].map { Subdivision($0) }
            timeZone = k["timezone"].flatMap { TimeZone(identifier: $0) }
            variant = locale.variant
        }
        var identifier: String {
            var out = languageComponents.languageCode?.identifier ?? "", words: [String] = []
            if let s = languageComponents.script { out += "_" + s.identifier }
            if let r = languageComponents.region { out += "_" + r.identifier }
            if let v = variant { out += (languageComponents.region == nil ? "__" : "_") + v.identifier }
            func word(_ k: String, _ v: String?) { if let v { words.append("\(k)=\(v)") } }
            word("calendar", calendar?.cldr); word("collation", collation?.identifier); word("currency", currency?.identifier); word("fw", firstDayOfWeek?.rawValue); word("hours", hourCycle?.rawValue)
            word("measure", measurementSystem?.identifier); word("numbers", numberingSystem?.identifier)
            if let r = region, r != languageComponents.region { word("rg", r.identifier.lowercased() + "zzzz") }
            word("sd", subdivision?.identifier); word("timezone", timeZone?.identifier)
            return words.isEmpty ? out : out + "@" + words.joined(separator: ";")
        }
    }
}
/// A code that stands for itself, and says the same whatever its case.
public protocol LocaleCode: Hashable, Codable, ExpressibleByStringLiteral, CustomDebugStringConvertible, Sendable {
    var identifier: String { get set }
    init(_ identifier: String)
}
extension LocaleCode {
    public init(stringLiteral s: String) { self.init(s) }
    public var debugDescription: String { identifier }
    public static func == (a: Self, b: Self) -> Bool { a.identifier == b.identifier || a.identifier.lowercased() == b.identifier.lowercased() }
    public func hash(into h: inout Hasher) { h.combine(identifier.lowercased()) }
    public init(from decoder: any Decoder) throws { self.init(try decoder.singleValueContainer().decode(String.self)) }
    public func encode(to encoder: any Encoder) throws { var one = encoder.singleValueContainer(); try one.encode(identifier) }
}

/// What there is to know about a locale, once for each that is in use.
final class LocaleData: @unchecked Sendable {
    /// `said` is how Apple writes what was asked for: `en-GB` and `en_GB` stay two names of one place.
    let identifier: String, said: String, scriptSaid: String?, language: String?, script: String?, region: String?, variant: String?, keywords: [String: String]
    private var read: [String: [String]] = [:]
    var formats: [String: String] = [:], intervals: [String: IntervalText] = [:]
    private(set) lazy var wholes = WholeNumbers(self)

    nonisolated(unsafe) private static var known: [String: LocaleData] = [:]
    static func of(_ s: String) -> LocaleData {
        if let l = known[s] { return l }
        let l = LocaleData(s)
        // A canonical name and another way to write it are one.
        let key = l.scriptSaid.map { l.said + "#" + $0 } ?? l.said, one = known[key] ?? l
        known[key] = one
        known[s] = one
        return one
    }
    nonisolated(unsafe) private static var chosen: String?
    /// Where the device is, in the language that the app speaks: one that is only in English is in `en_DE` on a German phone.
    static var system: String {
        if let chosen { return chosen }
        let d = of(device), app = Bundle.main
        var s = d.said
        if !app.localizations.isEmpty, let own = app.preferredLocalizations.first.map({ of($0) }), let l = own.language, l != d.language {
            s = l + (own.scriptSaid.map { "_" + $0 } ?? "") + (d.region.map { "_" + $0 } ?? "") + (d.said.firstIndex(of: "@").map { String(d.said[$0...]) } ?? "")
        }
        chosen = of(s).said
        return chosen!
    }
    /// What it is set to itself
    static var device: String {
        (UserDefaults.standard.object(forKey: "AppleLocale") as? String) ?? { () -> String? in
            for k in ["LC_ALL", "LANG"] { if let v = ProcessInfo.processInfo.environment[k]?.split(separator: ".").first.map(String.init), v != "C", v != "POSIX", v.utf8.count > 1 { return v } }
            return nil
        }() ?? "en_US"
    }
    /// Forgets what the device is set to, so that it is read again.
    static func reset() { chosen = nil }

    private init(_ s: String) {
        let halves = s.split(separator: "@", maxSplits: 1, omittingEmptySubsequences: false)
        var parts = (halves.first ?? "").split(whereSeparator: { $0 == "_" || $0 == "-" }).map(String.init)[...]
        var words: [String: String] = [:]
        if halves.count > 1 { for w in halves[1].split(separator: ";") { let kv = w.split(separator: "=", maxSplits: 1); if kv.count == 2 { words[kv[0].lowercased()] = String(kv[1]) } } }
        // `-u-hc-h23-ca-iso8601`, as BCP 47 writes them.
        if let u = parts.firstIndex(where: { $0 == "u" }), u > 0 {
            var key: String?
            let names = ["ca": "calendar", "co": "collation", "cu": "currency", "hc": "hours", "nu": "numbers", "ms": "measure", "tz": "timezone", "fw": "fw", "rg": "rg", "sd": "sd"]
            for p in parts[(u + 1)...] { if p.utf8.count == 2 { key = names[p.lowercased()] } else if let k = key { words[k] = words[k].map { $0 + "-" + p } ?? p } }
            parts = parts[..<u]
        }
        let language = parts.first.map { l in let l = l.lowercased(); return ["iw": "he", "in": "id", "no": "nb", "tl": "fil"][l] ?? l }
        parts = parts.dropFirst()
        var script: String?, region: String?, variant: String?
        if let p = parts.first, p.utf8.count == 4, p.utf8.first! > 57 { script = p.prefix(1).uppercased() + p.dropFirst().lowercased(); parts = parts.dropFirst() }
        if let p = parts.first, p.utf8.count == 2 || p.utf8.count == 3 && p.utf8.allSatisfy({ $0 < 58 }) { region = p.uppercased(); parts = parts.dropFirst() }
        if !parts.isEmpty { variant = parts.joined(separator: "_").uppercased() }
        let tag = (halves.first ?? "").contains("-"), sep = tag ? "-" : "_"
        // `zh_Hant_TW` is what `zh_TW` says already, and `az_Latn` is `az`.
        scriptSaid = script
        if !tag, let s = script, LocaleData.isUsual(s, of: language ?? "", region) { script = nil }
        var name = language ?? ""
        if let script { name += "_" + script }
        if let region { name += "_" + region }
        if let variant { name += (region == nil ? "__" : "_") + variant }
        if !words.isEmpty { name += "@" + words.sorted { $0.key < $1.key }.map { "\($0.key)=\($0.value)" }.joined(separator: ";") }
        (self.language, self.script, self.region, self.variant, keywords, identifier) = (language, script, region, variant, words, name)
        var own = language ?? ""
        if let script { own += "-" + script }
        if let region { own += sep + region }
        if let variant { own += (region == nil ? sep : "") + sep + (tag ? variant.lowercased() : variant) }
        // What came after the place is as it was.
        if halves.count > 1 { own += "@" + halves[1] } else if tag, let u = s.range(of: "-u-") { own += s[u.lowerBound...] }
        said = own
    }
    /// Whether a name leaves its script out: the one that its language is mostly written in, wherever it is spoken. A few always say theirs, and with Chinese it is the place that counts.
    private static func isUsual(_ script: String, of l: String, _ region: String?) -> Bool {
        switch l {
        case "zh": return region.map { (script == "Hant" ? ["TW", "HK", "MO"] : script == "Hans" ? ["CN", "SG"] : []).contains($0) } ?? false
        case "yue": return script == "Hant" && region == "HK" || script == "Hans" && region == "CN"
        case "shi": return script == "Latn"
        case "ku", "kxv", "mni", "rhg", "sat", "sd", "su": return false
        default: return likely(l, nil, nil)[1] == script
        }
    }
    private func written(_ sep: String, _ long: Bool) -> String {
        var out = language ?? "und"
        if let script { out += sep + script }
        if let region { out += sep + region }
        if let variant { out += sep + (variant == "POSIX" ? "u\(sep)va\(sep)posix" : variant.lowercased()) }
        let short = ["calendar": "ca", "collation": "co", "currency": "cu", "hours": "hc", "numbers": "nu", "measure": "ms", "timezone": "tz"]
        let words = keywords.map { ((short[$0.key] ?? $0.key), $0.value.lowercased()) }.sorted { $0.0 < $1.0 }
        let values = ["gregorian": "gregory", "phonebook": "phonebk"]
        return words.isEmpty ? out : out + "\(sep)u\(sep)" + words.map { $0 + sep + (values[$1] ?? $1) }.joined(separator: sep)
    }
    var bcp47: String { written("-", true) }
    var cldr: String { written("_", true) }

    /// A language, its script and its place, with what is missing as it most often is.
    static func likely(_ language: String, _ script: String?, _ region: String?) -> [String] {
        func find(_ k: String) -> [String]? { LocaleText.world("likely", k).map { $0.split(separator: "_").map(String.init) } }
        let whole = (region.flatMap { find(language + "_" + $0) } ?? script.flatMap { find(language + "_" + $0) }) ?? find(language) ?? [language, "", ""]
        return [language == "und" ? whole[0] : language, script ?? whole[1], region ?? (whole.count > 2 ? whole[2] : "")]
    }
    /// The place whose way of a language is nearest to that of another: `001` for most of English, `419` for Spanish in the Americas.
    static func kin(_ language: String, _ region: String) -> String? {
        for one in LocaleText.world("kin") where one.hasPrefix(language + "_") {
            let kv = one.split(separator: "~")
            if kv[1].split(separator: ",").contains(where: { $0 == region }) { return String(kv[0].dropFirst(language.utf8.count + 1)) }
        }
        return nil
    }
    /// Its region, or where its language is mostly spoken.
    var place: String { keywords["rg"].map { String($0.prefix(2)).uppercased() } ?? region ?? LocaleData.likely(language ?? "en", script, nil)[2] }

    // MARK: Its table

    /// The places to look in, the closest first. What no language has is as English has it.
    private(set) lazy var places: [String] = {
        guard let language, language != "root", variant != "POSIX" else { return variant == "POSIX" ? LocaleText.chain("en") : ["root", "en"] }
        // Nastaliq is a hand that Arabic is written in, and has no words of its own.
        func written(_ s: String) -> String { s == "Aran" ? "Arab" : s }
        let script = written(LocaleData.likely(language, script, region)[1]), usual = written(LocaleData.likely(language, nil, nil)[1]), here = written(LocaleData.likely(language, nil, region)[1])
        var names: [String] = []
        if let region { if !script.isEmpty { names.append("\(language)_\(script)_\(region)") }; if script == here { names.append("\(language)_\(region)") } }
        if !script.isEmpty, script != usual { names.append("\(language)_\(script)") }
        // The English of most of the world, Latin America's Spanish and the Portuguese outside of Brazil have ways in common.
        if let region, let near = LocaleData.kin(language, region) { names.append("\(language)_\(near)") }
        // What is written in another script than most of it takes nothing from it.
        if script == usual || script == here { names.append(language) }
        for n in names { if let one = LocaleText.world("aliases", n) ?? (LocaleText.names.contains(n) ? n : nil) { return LocaleText.chain(one) } }
        return ["root", "en"]
    }()
    private func part(_ place: String, _ key: String) -> LocaleText { LocaleText.of(place == "root" ? "" : String(place.prefix { $0 != "_" }), LocaleText.part(key)) }
    /// This one as it writes dates in another calendar: their names, patterns and stretches are what it has for that one.
    func dated(_ c: Calendar.Identifier) -> LocaleData {
        let name: String
        switch c {
        case .gregorian, .iso8601: return self
        case .islamicCivil, .islamicTabular, .islamicUmmAlQura: name = "islamic"
        default: name = c.cldr
        }
        if almanac == name { return self }
        if let had = others[name] { return had }
        let one = LocaleData(said)
        one.almanac = name; others[name] = one
        return one
    }
    private(set) var almanac: String?, others: [String: LocaleData] = [:]
    /// What another calendar doesn't say is as in all that aren't ours, and the days of the week and the quarters are as in our own.
    func find(_ key: String) -> [String]? {
        guard let almanac else { return look(key) }
        let b = Array(key.utf8)
        if b.count > 1, b[0] == 105, b[1] == 58 || b[1] == 42 {
            return look("i" + almanac + key.dropFirst()) ?? look("ig" + key.dropFirst())
        }
        if b.count == 2, "MLEcQqG".utf8.contains(b[0]), "wans".utf8.contains(b[1]) {
            // Years that are ours by another number have our months.
            let ours = (b[0] == 77 || b[0] == 76) && ["buddhist", "japanese", "roc"].contains(almanac)
            // A month that stands alone is called as it is in a date, where nothing else is said of it.
            if b[0] == 76, !ours { return look("y\(almanac):\(key)") ?? (look("y\(almanac):M\(key.dropFirst())") == nil ? look("ygeneric:\(key)") : nil) }
            return look("y\(almanac):\(key)") ?? (ours ? nil : look("ygeneric:\(key)")) ?? (b[0] == 71 ? nil : look(key))
        }
        if key == "Da" { return nil }
        // Times are written as with our own calendar.
        if key == "S", let own = look("y\(almanac):S") ?? look("ygeneric:S") {
            func timed(_ s: String) -> Bool { s.utf8.prefix { $0 != 126 }.allSatisfy { "BhHKkmsSavz".utf8.contains($0) } }
            return own.filter { !timed($0) } + (look(key) ?? []).filter(timed)
        }
        return ["D", "Dt", "S", "A", "leap"].contains(key) || key.hasPrefix("cycle") ? look("y\(almanac):\(key)") ?? look("ygeneric:\(key)") ?? (key == "A" ? look(key) : nil) : look(key)
    }
    private func look(_ key: String) -> [String]? {
        if let had = read[key] { return had.isEmpty ? nil : had }
        for p in places { if let all = part(p, key).line(key, p) { read[key] = all == [""] ? [] : all; return all == [""] ? nil : all } }
        read[key] = []
        return nil
    }
    func list(_ key: String) -> [String] { find(key) ?? [] }
    /// What our own calendar has for it, whatever this one is for.
    func usual(_ key: String) -> [String] { look(key) ?? [] }
    /// All keys that begin so and aren't said to be nothing.
    func keys(_ start: String) -> [String] {
        if let almanac, start == "i:" { return Set(like("ig:").map { "i" + $0.dropFirst(2) } + like("i\(almanac):").map { "i" + $0.dropFirst(1 + almanac.utf8.count) }).sorted() }
        return like(start)
    }
    private func like(_ start: String) -> [String] { var all: Set<String> = []; for p in places { all.formUnion(part(p, start).keys(start, p)) }; return all.sorted().filter { look($0) != nil } }
    func pairs(_ key: String) -> [(String, String)] { pairs(list(key)) }
    private func pairs(_ all: [String]) -> [(String, String)] { all.map { let kv = $0.split(separator: "~", maxSplits: 1, omittingEmptySubsequences: false); return kv.count == 2 ? (String(kv[0]), String(kv[1])) : ("", $0) } }
    func name(_ key: String, _ of: String) -> String? {
        for p in places { let one = part(p, key).name(key, of, p); if one.found { return one.1 } }
        return nil
    }
    /// How it puts texts in order, as `_native_collate` takes it.
    lazy var order: Int = {
        guard let language else { return 0 }
        let full = LocaleData.likely(language, script, region)
        var names = [region.map { "\(language)_\(full[1])_\($0)" }, region.map { "\(language)_\($0)" }, "\(language)_\(full[1])", full[1] == LocaleData.likely(language, nil, nil)[1] ? language : nil].compactMap { $0 }
        if variant == "POSIX" { names.insert("en_US_POSIX", at: 0) }
        func first(_ kind: String) -> Int { for n in names { let one = _nativeOrder(n + kind); if one > 0 { return one } }; return 0 }
        if let kind = keywords["collation"], kind != "standard", kind != "search" {
            let one = first("+" + kind)
            if one > 0 { return one }
            if ["zhuyin", "unihan", "big5han", "gb2312han", "emoji", "eor", "compat"].contains(kind) { unready("putting texts in order by \(kind)") }
        }
        return first("")
    }()
    /// The main language of the country it is in, where its own has no form for that country: numbers are parted as that one's are, its signs of money stand there, and dates in digits alone are in its order.
    private(set) lazy var host: LocaleData? = {
        guard variant == nil, almanac == nil, let language, let region else { return nil }
        let full = LocaleData.likely(language, script, region), usual = full[1] == LocaleData.likely(language, nil, region)[1]
        if LocaleData.written.contains("\(language)_\(full[1])_\(region)") || usual && LocaleData.written.contains("\(language)_\(region)") { return nil }
        // Where that language is one that an iPhone has nothing of, it is the next one.
        let next = ["BQ": "nl_BQ", "CW": "nl_CW", "VU": "fr_VU", "AS": "en_WS", "PG": "en_PG", "PW": "en_PW", "TK": "en_TK", "TV": "en_TV", "WS": "en_WS"], main = LocaleData.likely("und", nil, region)
        let id = next[region] ?? (main[1] == LocaleData.likely(main[0], nil, nil)[1] ? "\(main[0])_\(region)" : main.joined(separator: "_"))
        guard !id.hasPrefix("und") else { return nil }
        let there = LocaleData.of(id)
        return there.language == language && there.script == script ? nil : there
    }()
    /// The patterns of dates of that country's main language in this calendar, when it has any of its own for it.
    var hosted: [(String, String)] {
        guard let almanac else { return host?.numbering == "latn" ? host!.pairs("S") : [] }
        guard let there = LocaleData.of(said).host, there.numbering == "latn", let all = there.look("y\(almanac):S") else { return [] }
        return there.pairs(all)
    }
    /// From one day to another, by the letter of what differs: with the month in digits as in that language, otherwise as in its own.
    func spans(_ key: String) -> [String] {
        let own = list("i:" + key)
        guard !key.contains("MMM"), key.contains("M"), let there = almanac == nil ? host : LocaleData.of(said).host, let theirs = almanac == nil ? there.find("i:" + key) : there.look("i\(almanac!):" + key) else { return own }
        return theirs.map(unmarked) + own.filter { o in !theirs.contains { $0.prefix(2) == o.prefix(2) } }
    }
    private static let written = LocaleText.names.union(LocaleText.world("available"))
    /// Decimal, thousands, percent, plus, minus, exponent, infinity, not a number, how few digits are still grouped, and the patterns: plain, percent, money, money in books.
    lazy var symbols: [String] = {
        if variant == "POSIX" { return [".", ",", "%", "+", "-", "E", "INF", "NaN", "1", "0.######", "0%", "¤\u{a0}0.00", "¤#,##0.00;(¤#,##0.00)"] }
        var all = (numbering == "latn" ? nil : find("n:" + numbering)) ?? list("n")
        if numbering == "latn", let host {
            let there = host.numbering == "latn" ? host.symbols : LocaleData.of("\(host.language!)_\(region!)@numbers=latn").symbols
            all = Array((region == "HT" ? [".", "\u{a0}"] : region == "LB" ? [".", ","] : there[0..<2]) + all[2..<13] + (region == "CV" ? [] : there.dropFirst(13)))
            let few = host.symbols[9].contains("#,##,##0")
            if few != all[9].contains("#,##,##0") { all[9] = few ? all[9].replacingOccurrences(of: "#,##0", with: "#,##,##0") : all[9].replacingOccurrences(of: "#,##,##0", with: "#,##0") }
        }
        return all
    }()
    /// The digits that it writes, by their name: those that are asked for, or its language's. What isn't digits but letters of old writes the language's own here.
    lazy var numbering: String = {
        let own = list("nu")
        guard let asked = keywords["numbers"] else { return own.first ?? "latn" }
        if asked == "native" { return own.count > 1 ? own[1] : "latn" }
        return asked == "latn" || LocaleText.world("digits", asked) != nil ? asked : own.first ?? "latn"
    }()
    /// How it writes 0 to 9, when that is otherwise.
    lazy var digits: [[UInt8]]? = numbering == "latn" ? nil : LocaleText.world("digits", numbering).map { $0.unicodeScalars.map { Array(String($0).utf8) } }
    func ownDigits(_ b: [UInt8]) -> [UInt8] {
        guard let digits else { return b }
        var out: [UInt8] = []
        for c in b { if c >= 48, c <= 57 { out += digits[Int(c - 48)] } else { out.append(c) } }
        return out
    }
    /// Said of a language that writes no space between the letters of a money and its number.
    lazy var tight: [String]? = find("tight")
    private var inWords: [String: NumberWords?] = [:]
    /// The rules for numbers in words (`ws`) and in a row (`wo`).
    func words(_ key: String) -> NumberWords? { if let had = inWords[key] { return had }; let w = NumberWords(key, self); inWords[key] = .some(w); return w }
    private var coins: [String: (symbol: String, narrow: String, name: String, plural: String)] = [:]
    func currency(_ code: String) -> (symbol: String, narrow: String, name: String, plural: String) {
        if let one = coins[code] { return one }
        let one = readCurrency(code)
        coins[code] = one
        return one
    }
    private func readCurrency(_ code: String) -> (symbol: String, narrow: String, name: String, plural: String) {
        var one = ownCurrency(code)
        guard let host else { return one }
        // What an iPhone has where the main language says nothing, or a name that no other takes.
        if code == money, let known = ["ERN": "Nfk", "GYD": "$", "PYG": "₲"][code] { one.symbol = known; return one }
        let there = host.currency(code).symbol
        if there != code, code != "WST", isRead(there) { one.symbol = there }
        // The Swiss write the letters even where there is little room.
        if region == "CH", code == "EUR" { one.narrow = code }
        return one
    }
    /// Whether its letters are Latin, or those that the language is written in.
    private func isRead(_ s: String) -> Bool {
        let own = language.map { LocaleData.likely($0, script, region)[1] }, all: [(String, Range<UInt32>)] = [("Cyrl", 0x400..<0x530), ("Arab", 0x600..<0x700), ("Deva", 0x900..<0x980), ("Ethi", 0x1200..<0x1380)]
        return s.unicodeScalars.allSatisfy { c in !c.properties.isAlphabetic || c.value < 0x370 || all.contains { $0.0 == own && $0.1.contains(c.value) } }
    }
    private func ownCurrency(_ code: String) -> (symbol: String, narrow: String, name: String, plural: String) {
        let usual = LocaleText.world("narrow", code)
        guard let c = find("c" + code) else { return (code, usual ?? code, code, code) }
        return (c[0], c.count > 1 && !c[1].isEmpty ? c[1] : usual ?? c[0], c.count > 2 ? c[2] : code, c.count > 3 && !c[3].isEmpty ? c[3] : c.count > 2 ? c[2] : code)
    }
    /// Where an iPhone has a way of their own for euros in the English of countries that speak something else: their sign stands beside their name too, as that of all money does where euros are their own.
    private lazy var euros: Bool = language == "en" && variant == nil && " AL AT BE BG CH CV CZ DE DK EE ES FI FR GE GR HU IT LT LV NL NO PL PT RO RU SA SE SI UA 150 ".contains(" \(region ?? "-") ")
    func signBesideName(_ code: String) -> Bool { euros && (code == "EUR" || money == "EUR" || region == "SA") }
    /// The pattern of a money, and in books. In some of those countries the sign of euros comes first and that of other money last.
    func moneyPattern(_ code: String?, books: Bool) -> String {
        code == "EUR" && euros && " AL CZ HU NO PL RU SE UA ".contains(" \(region ?? "-") ") ? "¤#,##0.00" : symbols[books ? 12 : 11]
    }
    /// What stands before the cents of a money and between its thousands.
    func moneySigns(_ code: String?) -> (point: String, group: String) {
        let s = symbols
        if code == "EUR", euros, let own = ["CH": (".", "’"), "GE": (",", "."), "PL": (",", "\u{a0}"), "150": (",", ".")][region!] { return own }
        return (s.count > 13 ? s[13] : s[0], s.count > 14 ? s[14] : s[1])
    }
    lazy var money: String? = {
        let r = place
        guard region != nil || keywords["rg"] != nil else { return nil }
        for one in LocaleText.world("money") { if one.dropFirst(4).split(separator: ",").contains(where: { $0 == r }) { return String(one.prefix(3)) } }
        return nil
    }()
    lazy var week: (first: Int, days: Int, start: Int, end: Int) = {
        let v = (LocaleText.world("weeks", place) ?? LocaleText.world("weeks", "001")!).split(separator: ",").map { Int($0)! }
        let first = keywords["fw"].flatMap { Locale.Weekday(rawValue: $0)?.number } ?? (calendar == .iso8601 ? 2 : variant == "POSIX" ? 1 : v[0])
        return (first, v[1], v[2], v[3])
    }()
    lazy var cycle: Locale.HourCycle = {
        if let said = keywords["hours"].flatMap(Locale.HourCycle.init) { return said }
        let r = place
        if r == "JP", keywords["hours"] == nil { return .zeroToTwentyThree }
        if let own = LocaleText.world("cycles", "\(language ?? "")_\(r)") { return own == "12" ? .oneToTwelve : .zeroToTwentyThree }
        return LocaleText.world("twelve").contains(r) ? .oneToTwelve : .zeroToTwentyThree
    }()
    var calendar: Calendar.Identifier {
        if let own = keywords["calendar"].flatMap(Calendar.Identifier.init(cldr:)) { return own }
        switch place {
        case "TH": return .buddhist
        case "SA": return .islamicUmmAlQura
        case "IR", "AF": return .persian
        default: return .gregorian
        }
    }

    lazy var counts = PluralRules("p", language ?? "en", region)
    lazy var ranks = PluralRules("o", language ?? "en", region)
    /// Which of a language's forms goes with a number that is written with `v` digits after the point.
    func plural(_ value: Double, digits v: Int = 0) -> String { counts.of(value, digits: v) }
    /// The form for a number among `one~{0} day|other~{0} days`, or the only one.
    func form(_ all: [String], _ value: Double, digits: Int = 0, after: String = "") -> String? {
        guard let first = all.first else { return nil }
        // Only the names of cases end in this; a name may have years in it, 1964~2022.
        func hasCase(_ s: String) -> Bool { ["zero", "one", "two", "few", "many", "other"].contains(String(s.prefix { $0 != "~" })) }
        let case_ = after + plural(value, digits: digits) + "~", other = after + "other~"
        if let one = all.first(where: { $0.hasPrefix(case_) }) ?? all.first(where: { $0.hasPrefix(other) }) { return String(one.drop { $0 != "~" }.dropFirst()) }
        return after.isEmpty && !hasCase(first) ? first : all.first { $0.hasPrefix(after) && !after.isEmpty }.map { String($0.drop { $0 != "~" }.dropFirst()) }
    }
}

open class NSLocale: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    let held: Locale
    init(_ l: Locale) { held = l }
    public init(localeIdentifier s: String) { held = Locale(identifier: s) }
    public func copy(with zone: NSZone? = nil) -> Any { self }
    public required init?(coder: NSCoder) { guard let s = coder.decodeObject(forKey: "NS.identifier") as? String else { return nil }; held = Locale(identifier: s) }
    open func encode(with c: NSCoder) { c.encode(localeIdentifier, forKey: "NS.identifier") }
    public static var supportsSecureCoding: Bool { true }

    public struct Key: NamedText, Hashable, Sendable {
        public let rawValue: String
        public init(rawValue: String) { self.rawValue = rawValue }
        private init(_ s: String) { rawValue = s }
        public static let identifier = Key("kCFLocaleIdentifierKey"), languageCode = Key("kCFLocaleLanguageCodeKey"), countryCode = Key("kCFLocaleCountryCodeKey"), scriptCode = Key("kCFLocaleScriptCodeKey"), variantCode = Key("kCFLocaleVariantCodeKey")
        public static let exemplarCharacterSet = Key("kCFLocaleExemplarCharacterSetKey"), calendar = Key("kCFLocaleCalendarKey"), collationIdentifier = Key("collation"), collatorIdentifier = Key("kCFLocaleCollatorIdentifierKey")
        public static let usesMetricSystem = Key("kCFLocaleUsesMetricSystemKey"), measurementSystem = Key("kCFLocaleMeasurementSystemKey"), decimalSeparator = Key("kCFLocaleDecimalSeparatorKey"), groupingSeparator = Key("kCFLocaleGroupingSeparatorKey")
        public static let currencySymbol = Key("kCFLocaleCurrencySymbolKey"), currencyCode = Key("currency"), quotationBeginDelimiterKey = Key("kCFLocaleQuotationBeginDelimiterKey"), quotationEndDelimiterKey = Key("kCFLocaleQuotationEndDelimiterKey")
        public static let alternateQuotationBeginDelimiterKey = Key("kCFLocaleAlternateQuotationBeginDelimiterKey"), alternateQuotationEndDelimiterKey = Key("kCFLocaleAlternateQuotationEndDelimiterKey")
    }
    public typealias LanguageDirection = Locale.LanguageDirection
    open func object(forKey k: Key) -> Any? {
        switch k {
        case .identifier: held.identifier
        case .languageCode: held.languageCode
        case .countryCode: held.regionCode
        case .scriptCode: held.scriptCode
        case .variantCode: held.variantCode
        case .exemplarCharacterSet: held.exemplarCharacterSet
        case .calendar: held.calendar
        case .collationIdentifier: held.collationIdentifier ?? "standard"
        case .collatorIdentifier: held.collatorIdentifier
        case .usesMetricSystem: NSNumber(value: held.usesMetricSystem)
        case .measurementSystem: held.measurementSystem == .us ? "U.S." : held.measurementSystem == .uk ? "U.K." : "Metric"
        case .decimalSeparator: held.decimalSeparator
        case .groupingSeparator: held.groupingSeparator
        case .currencySymbol: held.currencySymbol
        case .currencyCode: held.currencyCode
        case .quotationBeginDelimiterKey: held.quotationBeginDelimiter
        case .quotationEndDelimiterKey: held.quotationEndDelimiter
        case .alternateQuotationBeginDelimiterKey: held.alternateQuotationBeginDelimiter
        case .alternateQuotationEndDelimiterKey: held.alternateQuotationEndDelimiter
        default: nil
        }
    }
    open func displayName(forKey k: Key, value: Any) -> String? {
        guard let s = value as? String else { return nil }
        switch k {
        case .identifier: return held.localizedString(forIdentifier: s)
        case .languageCode: return held.localizedString(forLanguageCode: s)
        case .countryCode: return held.localizedString(forRegionCode: s)
        case .scriptCode: return held.localizedString(forScriptCode: s)
        case .variantCode: return held.localizedString(forVariantCode: s)
        case .calendar: return held.called("Ntcalendar", of: s)
        case .collationIdentifier: return held.localizedString(forCollationIdentifier: s)
        case .currencyCode: return held.localizedString(forCurrencyCode: s)
        case .currencySymbol: return held.held.currency(s.uppercased()).symbol
        default: return nil
        }
    }
    open func localizedString(forLocaleIdentifier s: String) -> String { held.localizedString(forIdentifier: s) ?? s }
    open func localizedString(forLanguageCode s: String) -> String? { held.localizedString(forLanguageCode: s) }
    open func localizedString(forCountryCode s: String) -> String? { held.localizedString(forRegionCode: s) }
    open func localizedString(forScriptCode s: String) -> String? { held.localizedString(forScriptCode: s) }
    open func localizedString(forVariantCode s: String) -> String? { held.localizedString(forVariantCode: s) }
    open func localizedString(forCalendarIdentifier s: String) -> String? { displayName(forKey: .calendar, value: s) }
    open func localizedString(forCollationIdentifier s: String) -> String? { held.localizedString(forCollationIdentifier: s) }
    open func localizedString(forCurrencyCode s: String) -> String? { held.localizedString(forCurrencyCode: s) }

    open class var current: Locale { .current }
    open class var autoupdatingCurrent: Locale { .autoupdatingCurrent }
    open class var preferredLanguages: [String] { Locale.preferredLanguages }
    open class var system: Locale { Locale(identifier: "") }
    open class var availableLocaleIdentifiers: [String] { Locale.availableIdentifiers }
    open class var isoLanguageCodes: [String] { Locale.isoLanguageCodes }
    open class var isoCountryCodes: [String] { Locale.isoRegionCodes }
    open class var isoCurrencyCodes: [String] { Locale.isoCurrencyCodes }
    open class var commonISOCurrencyCodes: [String] { Locale.commonISOCurrencyCodes }
    open class func components(fromLocaleIdentifier s: String) -> [String: String] { Locale.components(fromIdentifier: s) }
    open class func localeIdentifier(fromComponents c: [String: String]) -> String { Locale.identifier(fromComponents: c) }
    open class func canonicalLocaleIdentifier(from s: String) -> String { Locale.canonicalIdentifier(from: s) }
    open class func canonicalLanguageIdentifier(from s: String) -> String { Locale.canonicalLanguageIdentifier(from: s) }
    open class func characterDirection(forLanguage l: String) -> LanguageDirection { Locale.characterDirection(forLanguage: l) }
    open class func lineDirection(forLanguage l: String) -> LanguageDirection { Locale.lineDirection(forLanguage: l) }
    open var localeIdentifier: String { held.identifier }
    open var languageCode: String { held.languageCode ?? "" }
    open var languageIdentifier: String { held.language.maximalIdentifier.isEmpty ? "" : held.variantCode == "POSIX" ? held.identifier(.bcp47).replacingOccurrences(of: "-u-va-posix", with: "") : held.identifier(.bcp47) }
    open var countryCode: String? { held.regionCode }
    open var regionCode: String? { held.regionCode }
    open var scriptCode: String? { held.scriptCode }
    open var variantCode: String? { held.variantCode }
    open var exemplarCharacterSet: CharacterSet { held.exemplarCharacterSet ?? CharacterSet() }
    open var calendarIdentifier: String { held.held.calendar.cldr }
    open var collationIdentifier: String? { held.collationIdentifier }
    open var collatorIdentifier: String { held.collatorIdentifier ?? "" }
    open var usesMetricSystem: Bool { held.usesMetricSystem }
    open var decimalSeparator: String { held.decimalSeparator! }
    open var groupingSeparator: String { held.groupingSeparator! }
    open var currencyCode: String? { held.currencyCode }
    open var currencySymbol: String { held.currencySymbol ?? "" }
    open var quotationBeginDelimiter: String { held.quotationBeginDelimiter! }
    open var quotationEndDelimiter: String { held.quotationEndDelimiter! }
    open var alternateQuotationBeginDelimiter: String { held.alternateQuotationBeginDelimiter! }
    open var alternateQuotationEndDelimiter: String { held.alternateQuotationEndDelimiter! }
    open override func isEqual(_ o: Any?) -> Bool { (o as? NSLocale)?.held == held }
    open override var hash: Int { held.hashValue }
    public static let currentLocaleDidChangeNotification = Notification.Name("kCFLocaleCurrentLocaleDidChangeNotification")
}
extension Locale: ObjectBridged { public func _bridgeToObjectiveC() -> NSLocale { NSLocale(self) }; public static func from(_ o: NSLocale) -> Locale? { o.held } }
