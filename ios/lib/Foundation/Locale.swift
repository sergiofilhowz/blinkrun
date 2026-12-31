/// A language, a place and what is particular to how someone writes. What is said in each language is in LocaleTables.swift.
public struct Locale: Hashable, Codable, CustomStringConvertible, CustomDebugStringConvertible, Sendable {
    public typealias ReferenceType = NSLocale
    let held: LocaleData
    var auto = false

    public init(identifier: String) { held = LocaleData.of(identifier) }
    public init(components c: Components) { self.init(identifier: c.identifier) }
    public init(languageCode: LanguageCode? = nil, script: Script? = nil, languageRegion: Region? = nil) { self.init(components: Components(languageCode: languageCode, script: script, languageRegion: languageRegion)) }
    public init(languageComponents l: Language.Components) { self.init(languageCode: l.languageCode, script: l.script, languageRegion: l.region) }

    /// The one that the device is set to: `AppleLocale` among its settings, or the first language of the environment.
    public static var current: Locale { Locale(identifier: LocaleData.system) }
    public static var autoupdatingCurrent: Locale { var l = current; l.auto = true; return l }
    public static var preferredLanguages: [String] {
        if let all = UserDefaults.standard.object(forKey: "AppleLanguages") as? [String], !all.isEmpty { return all }
        return [current.identifier(.bcp47).split(separator: "-").prefix { $0 != "u" }.joined(separator: "-")]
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
    public var numberingSystem: NumberingSystem { NumberingSystem(held.keywords["numbers"] ?? "latn") }
    public var availableNumberingSystems: [NumberingSystem] { [numberingSystem] }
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
        return r == "US" || r == "LR" || r == "MM" ? .us : r == "GB" ? .uk : .metric
    }
    public var usesMetricSystem: Bool { measurementSystem != .us }
    private var quotes: [String] { held.list("q") }
    public var quotationBeginDelimiter: String? { quotes[0] }
    public var quotationEndDelimiter: String? { quotes[1] }
    public var alternateQuotationBeginDelimiter: String? { quotes[2] }
    public var alternateQuotationEndDelimiter: String? { quotes[3] }

    // MARK: What things are called in it

    public func localizedString(forLanguageCode c: String) -> String? { let l = LocaleData.of(c); return held.known("Nl", l.language ?? c) }
    public func localizedString(forRegionCode c: String) -> String? { held.name("Nr", c.uppercased()) }
    public func localizedString(forScriptCode c: String) -> String? { held.name("Ns", c) }
    public func localizedString(forVariantCode c: String) -> String? { c == "POSIX" ? held.list("Nv").first : c }
    public func localizedString(forCurrencyCode c: String) -> String? { held.find("c" + c.uppercased())?[2] ?? held.known("Nc", c.uppercased()) }
    public func localizedString(for c: Calendar.Identifier) -> String? { c == .gregorian ? "Gregorian Calendar" : c == .iso8601 ? "ISO-8601 Calendar" : "\(c)" }
    public func localizedString(forCollationIdentifier c: String) -> String? { c == "standard" ? "Standard Sort Order" : nil }
    public func localizedString(forIdentifier s: String) -> String? {
        let l = LocaleData.of(s)
        guard let code = l.language, var name = held.known("Nl", code) else { return nil }
        var rest: [String] = []
        if let script = l.scriptSaid {
            // `traditional Chinese` is a name of its own, that may have its brackets already.
            if let one = held.name("Nl", code + "_" + script) {
                name = one
                let marks = held.list("Np")[0].components(separatedBy: "{1}")
                if name.hasSuffix(marks[1]), let at = name.range(of: marks[0].replacingOccurrences(of: "{0}", with: "")) { rest = [String(name[at.upperBound...].dropLast(marks[1].count))]; name = String(name[..<at.lowerBound]) }
            } else { rest.append(held.name("Ns", script) ?? script) }
        }
        if let r = l.region { rest.append(held.name("Nr", r) ?? r) }
        if let v = l.variant { rest.append(localizedString(forVariantCode: v)!) }
        let p = held.list("Np")
        return rest.isEmpty ? name : p[0].replacingOccurrences(of: "{0}", with: name).replacingOccurrences(of: "{1}", with: rest.dropFirst().reduce(rest[0]) { p[1].replacingOccurrences(of: "{0}", with: $0).replacingOccurrences(of: "{1}", with: $1) })
    }

    // MARK: Lists

    public static var isoLanguageCodes: [String] { LocaleData.of("en").pairs("Nl").map { $0.0 }.filter { !$0.contains("_") } }
    public static var isoRegionCodes: [String] { LocaleData.of("en").pairs("Nr").map { $0.0 }.filter { $0.utf8.count == 2 } }
    public static var isoCurrencyCodes: [String] { LocaleTables.money.split(separator: "|").map { String($0.prefix(3)) } }
    public static var commonISOCurrencyCodes: [String] { isoCurrencyCodes }
    public static var availableIdentifiers: [String] { LocaleTables.likely.split(separator: "|").compactMap { l in l.split(separator: "~").last.map { p in let q = p.split(separator: "_"); return q.count == 3 ? "\(q[0])_\(q[2])" : String(p) } }.reduce(into: ["en_US", "en_GB", "en_AU", "en_CA", "en_IN", "pt_PT", "es_MX", "fr_CA", "de_CH"]) { if !$0.contains($1) { $0.append($1) } } }
    public static func characterDirection(forLanguage l: String) -> LanguageDirection { Language(identifier: l).characterDirection }
    public static func lineDirection(forLanguage l: String) -> LanguageDirection { .topToBottom }

    public static func == (a: Locale, b: Locale) -> Bool { a.held === b.held && a.auto == b.auto || a.identifier == b.identifier && a.auto == b.auto }
    public func hash(into h: inout Hasher) { h.combine(identifier) }
    public var description: String { "\(identifier) (\(auto ? "autoupdating" : "fixed") \(identifier))" }
    public var debugDescription: String { description }
    private enum Keys: String, CodingKey { case identifier, current }
    public init(from decoder: any Decoder) throws {
        let all = try decoder.container(keyedBy: Keys.self)
        self.init(identifier: try all.decode(String.self, forKey: .identifier))
        if let kind = try all.decodeIfPresent(Int.self, forKey: .current), kind > 0 { self = kind == 2 ? .autoupdatingCurrent : .current }
    }
    public func encode(to encoder: any Encoder) throws { var all = encoder.container(keyedBy: Keys.self); try all.encode(identifier, forKey: .identifier); try all.encode(auto ? 2 : 0, forKey: .current) }

    // MARK: Its parts as values

    public enum IdentifierType: Codable, Sendable { case icu, bcp47, cldr }
    public enum LanguageDirection: UInt, Codable, Sendable { case unknown, leftToRight, rightToLeft, topToBottom, bottomToTop }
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
        public func identifier(_ t: IdentifierType) -> String? { if t == .alpha2 && identifier.utf8.count == 2 || t == .alpha3 && identifier.utf8.count == 3 { return identifier }; unready("Locale.LanguageCode.identifier(.alpha3)") }
        public static var isoLanguageCodes: [Self] { Locale.isoLanguageCodes.map { Self($0) } }
    }
    public struct Region: LocaleCode {
        public var identifier: String
        public init(_ s: String) { identifier = s }
        public var isISORegion: Bool { Locale.isoRegionCodes.contains(identifier) }
        public static var isoRegions: [Self] { Locale.isoRegionCodes.map { Self($0) } }
    }
    public struct Script: LocaleCode { public var identifier: String; public init(_ s: String) { identifier = s } }
    public struct Variant: LocaleCode { public var identifier: String; public init(_ s: String) { identifier = s }; public static let posix: Self = "POSIX" }
    public struct Subdivision: LocaleCode { public var identifier: String; public init(_ s: String) { identifier = s } }
    public struct Collation: LocaleCode { public var identifier: String; public init(_ s: String) { identifier = s }; public static let standard: Self = "standard", searchRules: Self = "search" }
    public struct NumberingSystem: LocaleCode { public var identifier: String; public init(_ s: String) { identifier = s } }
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
        public var characterDirection: LanguageDirection { ["Arab", "Hebr", "Thaa", "Syrc", "Nkoo", "Adlm"].contains(script?.identifier ?? "") ? .rightToLeft : .leftToRight }
        public var lineLayoutDirection: LanguageDirection { .topToBottom }
        public var parent: Language? { components.region != nil ? Language(languageCode: components.languageCode, script: components.script) : components.script != nil ? Language(languageCode: components.languageCode) : nil }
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
    var formats: [String: String] = [:]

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
    static var system: String {
        if let chosen { return chosen }
        let s = (UserDefaults.standard.object(forKey: "AppleLocale") as? String) ?? { () -> String? in
            for k in ["LC_ALL", "LANG"] { if let v = ProcessInfo.processInfo.environment[k]?.split(separator: ".").first.map(String.init), v != "C", v != "POSIX", v.utf8.count > 1 { return v } }
            return nil
        }() ?? "en_US"
        chosen = of(s).said
        return chosen!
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
        // `zh_Hant_TW` is what `zh_TW` says already.
        scriptSaid = script
        if !tag, script != nil, region != nil, LocaleData.likely(language ?? "", nil, region)[1] == script { script = nil }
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
        func find(_ k: String) -> [String]? {
            guard let at = LocaleTables.likely.range(of: "|" + k + "~", options: .literal) else { return nil }
            return LocaleTables.likely[at.upperBound...].prefix { $0 != "|" }.split(separator: "_").map(String.init)
        }
        let whole = (region.flatMap { find(language + "_" + $0) } ?? script.flatMap { find(language + "_" + $0) }) ?? find(language) ?? [language, "", ""]
        return [language, script ?? whole[1], region ?? (whole.count > 2 ? whole[2] : "")]
    }
    /// Its region, or where its language is mostly spoken.
    var place: String { keywords["rg"].map { String($0.prefix(2)).uppercased() } ?? region ?? LocaleData.likely(language ?? "en", script, nil)[2] }

    // MARK: Its table

    /// The names of the tables to look in, the closest first.
    private lazy var tables: [String] = {
        guard let language, language != "root", LocaleTables.languages.contains("|" + language + "|") else { return ["root", "en"] }
        if variant == "POSIX" { return ["en"] }
        let l = language == "no" || language == "nn" ? "nb" : language
        var names: [String] = []
        if let region { names.append("\(l)_\(region)") }
        if l == "zh", script == "Hant" || script == nil && ["TW", "HK", "MO"].contains(region) { if region == "HK" || region == "MO" { names.append("zh_HK") }; names.append("zh_Hant") }
        // English outside of the Americas, Spanish in them, and Portuguese everywhere but in Brazil have ways in common.
        if l == "en", let region, !["US", "PH", "PR", "GU", "AS", "VI", "UM", "MP", "MH"].contains(region) { names.append("en_001") }
        if l == "es", let region, region != "ES", region != "GQ", region != "PH" { names.append("es_419") }
        if l == "pt", let region, region != "BR" { names.append("pt_PT") }
        guard var at = (names + [l]).first(where: { LocaleTables.text($0) != nil }) else { unready("what is said in \(identifier): its language has no table in LocaleTables.swift") }
        var out: [String] = []
        while true {
            out.append(at)
            guard let text = LocaleTables.text(at), text.utf8.first == 60 else { return out }
            at = String(text.dropFirst().prefix { $0 != "\n" })
        }
    }()
    func find(_ key: String) -> [String]? {
        if let had = read[key] { return had.isEmpty ? nil : had }
        for name in tables {
            guard let text = LocaleTables.text(name), let line = LocaleData.line(key, text) else { continue }
            let all = line.split(separator: 124, omittingEmptySubsequences: false).map { String(Substring($0)) }
            read[key] = all
            return all
        }
        read[key] = []
        return nil
    }
    private static func line(_ key: String, _ text: String) -> Substring.UTF8View? {
        withBytes(text) { b -> Range<Int>? in
            let k = Array(key.utf8), n = k.count
            var i = 0
            while i + n < b.count {
                var j = 0
                while j < n, b[i + j] == k[j] { j += 1 }
                let found = j == n && b[i + n] == 61
                var end = i
                while end < b.count, b[end] != 10 { end += 1 }
                if found { return i + n + 1..<end }
                i = end + 1
            }
            return nil
        }.map { let u = text.utf8, from = u.index(u.startIndex, offsetBy: $0.lowerBound); return Substring(text[from..<u.index(from, offsetBy: $0.count)]).utf8 }
    }
    func list(_ key: String) -> [String] { find(key) ?? [] }
    func pairs(_ key: String) -> [(String, String)] { list(key).map { let kv = $0.split(separator: "~", maxSplits: 1, omittingEmptySubsequences: false); return kv.count == 2 ? (String(kv[0]), String(kv[1])) : ("", $0) } }
    func name(_ key: String, _ of: String) -> String? { list(key).first { $0.hasPrefix(of) && $0.utf8.dropFirst(of.utf8.count).first == 126 }.map { String($0.dropFirst(of.count + 1)) } }

    /// What English has a name for and this language has none here isn't ready.
    func known(_ key: String, _ of: String) -> String? {
        if let own = name(key, of) { return own }
        if tables.last == "en" || LocaleData.of("en").name(key, of) == nil { return tables.last == "en" ? LocaleData.of("en").name(key, of) : nil }
        unready("what \(identifier) calls \(of)")
    }
    /// Decimal, thousands, percent, plus, minus, exponent, infinity, not a number, how few digits are still grouped, and the patterns: plain, percent, money, money in books.
    lazy var symbols: [String] = {
        if variant == "POSIX" { return [".", ",", "%", "+", "-", "E", "INF", "NaN", "1", "0.######", "0%", "¤\u{a0}0.00", "¤#,##0.00;(¤#,##0.00)"] }
        return list("n")
    }()
    private var coins: [String: (symbol: String, narrow: String, name: String, plural: String)] = [:]
    func currency(_ code: String) -> (symbol: String, narrow: String, name: String, plural: String) {
        if let one = coins[code] { return one }
        let one = readCurrency(code)
        coins[code] = one
        return one
    }
    private func readCurrency(_ code: String) -> (symbol: String, narrow: String, name: String, plural: String) {
        guard let c = find("c" + code) else { return (code, code, code, code) }
        return (c[0], c.count > 1 && !c[1].isEmpty ? c[1] : c[0], c.count > 2 ? c[2] : code, c.count > 3 && !c[3].isEmpty ? c[3] : c.count > 2 ? c[2] : code)
    }
    lazy var money: String? = {
        let r = place
        guard region != nil || keywords["rg"] != nil else { return nil }
        for one in LocaleTables.money.split(separator: "|") { if one.dropFirst(4).split(separator: ",").contains(where: { $0 == r }) { return String(one.prefix(3)) } }
        return nil
    }()
    lazy var week: (first: Int, days: Int, start: Int, end: Int) = {
        let r = place, all = LocaleTables.weeks.split(separator: "|")
        let v = (all.first { $0.hasPrefix(r + "~") } ?? all[0]).drop { $0 != "~" }.dropFirst().split(separator: ",").map { Int($0)! }
        let first = keywords["fw"].flatMap { Locale.Weekday(rawValue: $0)?.number } ?? (calendar == .iso8601 ? 2 : variant == "POSIX" ? 1 : v[0])
        return (first, v[1], v[2], v[3])
    }()
    lazy var cycle: Locale.HourCycle = {
        if let said = keywords["hours"].flatMap(Locale.HourCycle.init) { return said }
        let r = place
        if r == "JP", keywords["hours"] == nil { return .zeroToTwentyThree }
        if let own = LocaleTables.cycles.range(of: "|\(language ?? "")_\(r)~", options: .literal) { return LocaleTables.cycles[own.upperBound] == "1" ? .oneToTwelve : .zeroToTwentyThree }
        return LocaleTables.twelve.range(of: "|\(r)|", options: .literal) != nil ? .oneToTwelve : .zeroToTwentyThree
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

    /// Which of a language's forms goes with a number: `v` digits after the point, of which `f` is the value.
    func plural(_ value: Double, digits v: Int = 0) -> String {
        let n = abs(value), i = Int(min(n, 1e15)), v0 = v == 0, m10 = i % 10, m100 = i % 100
        let million = i != 0 && i % 1_000_000 == 0 && v0
        switch language ?? "en" {
        case "ja", "ko", "zh", "vi", "id", "th", "ms": return "other"
        case "pt": return (region == "PT" ? i == 1 && v0 : i <= 1) ? "one" : million ? "many" : "other"
        case "fr": return i <= 1 ? "one" : million ? "many" : "other"
        case "es": return n == 1 ? "one" : million ? "many" : "other"
        case "it", "ca": return i == 1 && v0 ? "one" : million ? "many" : "other"
        case "da": return n == 1 || n < 2 && n > 0 && n != 1 ? "one" : "other"
        case "tr", "hu", "el", "nb", "no", "nn", "bg": return n == 1 ? "one" : "other"
        case "ru", "uk":
            guard v0 else { return "other" }
            return m10 == 1 && m100 != 11 ? "one" : (2...4).contains(m10) && !(12...14).contains(m100) ? "few" : "many"
        case "pl": return i == 1 && v0 ? "one" : !v0 ? "other" : (2...4).contains(m10) && !(12...14).contains(m100) ? "few" : "many"
        case "cs", "sk": return i == 1 && v0 ? "one" : (2...4).contains(i) && v0 ? "few" : v0 ? "other" : "many"
        case "ro": return i == 1 && v0 ? "one" : !v0 || n == 0 || (1...19).contains(m100) ? "few" : "other"
        default: return i == 1 && v0 ? "one" : "other"
        }
    }
    /// The form for a number among `one~{0} day|other~{0} days`, or the only one.
    func form(_ all: [String], _ value: Double, digits: Int = 0, after: String = "") -> String? {
        guard let first = all.first else { return nil }
        let case_ = after + plural(value, digits: digits) + "~", other = after + "other~"
        if let one = all.first(where: { $0.hasPrefix(case_) }) ?? all.first(where: { $0.hasPrefix(other) }) { return String(one.drop { $0 != "~" }.dropFirst()) }
        return after.isEmpty && !first.contains("~") ? first : all.first { $0.hasPrefix(after) && !after.isEmpty }.map { String($0.drop { $0 != "~" }.dropFirst()) }
    }
}

open class NSLocale: NSObject, NSCopying, @unchecked Sendable {
    let held: Locale
    init(_ l: Locale) { held = l }
    public init(localeIdentifier s: String) { held = Locale(identifier: s) }
    public func copy(with zone: NSZone? = nil) -> Any { self }
    open class var current: Locale { .current }
    open class var preferredLanguages: [String] { Locale.preferredLanguages }
    open class var system: Locale { Locale(identifier: "") }
    open var localeIdentifier: String { held.identifier }
    open var languageCode: String { held.languageCode ?? "" }
    open var countryCode: String? { held.regionCode }
    open var decimalSeparator: String { held.decimalSeparator! }
    open var groupingSeparator: String { held.groupingSeparator! }
    open var currencyCode: String? { held.currencyCode }
    open var currencySymbol: String { held.currencySymbol ?? "" }
    open override func isEqual(_ o: Any?) -> Bool { (o as? NSLocale)?.held == held }
    open override var hash: Int { held.hashValue }
    public static let currentLocaleDidChangeNotification = Notification.Name("kCFLocaleCurrentLocaleDidChangeNotification")
}
extension Locale: ObjectBridged { public func _bridgeToObjectiveC() -> NSLocale { NSLocale(self) }; public static func from(_ o: NSLocale) -> Locale? { o.held } }
