// Words that are to be translated: a key with marks for the values in it (`%lld files`), and what a table of the app has for it.

/// A value between words. It stays as it is until it is known in whose language it is written.
@_spi(Modules) public enum Between: Equatable, Codable, Sendable {
    case words(String), whole(Int64), natural(UInt64), real(Double)
    /// A number as a style writes it
    indirect case styled(String, Between)
    /// One with looks of its own, and whether those of the words around it have no part in it
    case text(AttributedString, alone: Bool)
    /// A moment, a time between two or an address as a style writes them: a text with looks says what it was
    case told(String, Told)
    public enum Told: Equatable, Codable, Sendable { case date(Date), span(Range<Date>), link(URL) }
    /// What a style made of a value
    public static func of(_ words: String, _ v: Any) -> Between {
        switch v {
        case let d as Date: .told(words, .date(d))
        case let r as Range<Date>: .told(words, .span(r))
        case let u as URL: .told(words, .link(u))
        default: number(v).map { .styled(words, $0.held) } ?? .words(words)
        }
    }
    /// A number with its mark in the key, by how wide it is; or nil, of what isn't a number.
    public static func number(_ v: Any) -> (mark: String, held: Between)? {
        switch v {
        case let n as Int: ("%lld", .whole(Int64(n)))
        case let n as Double: ("%lf", .real(n))
        case let n as CGFloat: ("%lf", .real(Double(n)))
        case let n as Float: ("%f", .real(Double(n)))
        case let n as any FixedWidthInteger & SignedInteger: (wide(n) ? "%lld" : "%d", .whole(Int64(n)))
        case let n as any FixedWidthInteger & UnsignedInteger: (wide(n) ? "%llu" : "%u", .natural(UInt64(n)))
        default: nil
        }
    }
    private static func wide<T: FixedWidthInteger>(_ n: T) -> Bool { T.bitWidth >= 64 }
    public var isWords: Bool { switch self { case .words, .styled, .text, .told: true; default: false } }
    public var count: Double? { switch self { case .words, .text, .told: nil; case .whole(let n): Double(n); case .natural(let n): Double(n); case .real(let d): d; case .styled(_, let n): n.count } }
    /// As a mark has it, `%.1f`, in the signs of a language.
    public func said(_ mark: String, _ l: Locale?) -> String {
        let kind = mark.last ?? "@"
        switch self {
        case .words(let s), .styled(let s, _), .told(let s, _): return s
        case .text(let t, _): return t.text
        case .whole(let n): return "fFeEgGaA".contains(kind) ? String(format: mark, locale: l, Double(n)) : String(format: kind == "@" ? "%lld" : mark, locale: l, n)
        case .natural(let n): return "fFeEgGaA".contains(kind) ? String(format: mark, locale: l, Double(n)) : String(format: kind == "@" ? "%llu" : mark, locale: l, n)
        case .real(let d): return String(format: "fFeEgGaA".contains(kind) ? mark : "%lf", locale: l, d)
        }
    }
}

extension String {
    /// Whether there are letters in it that go from right to left.
    @_spi(Modules) public var goesLeft: Bool { unicodeScalars.contains { let v = $0.value; return v >= 0x590 && (v <= 0x8FF || v >= 0xFB1D && v <= 0xFDFF || v >= 0xFE70 && v <= 0xFEFC || v >= 0x10800 && v <= 0x10FFF || v >= 0x1E800 && v <= 0x1EFFF) } }
    /// Whether its first letter is one of those; nil where there is no letter.
    @_spi(Modules) public var beginsFromRight: Bool? {
        for c in unicodeScalars where c.properties.isAlphabetic { return String(c).goesLeft }
        return nil
    }
    /// Kept apart from what is around it, so that neither turns the other.
    @_spi(Modules) public var isolated: String { "\u{2068}\(self)\u{2069}" }
}

/// What is kept apart of all that is put between words: everything where they begin from the right, else only what goes from right to left.
@_spi(Modules) public enum Apart {
    case nothing, leftward, all
    /// `said`: the words and what is between them, in their order.
    public init(_ said: [String]) { self = !said.contains(where: \.goesLeft) ? .nothing : said.lazy.compactMap(\.beginsFromRight).first == true ? .all : .leftward }
    public func holds(_ s: String) -> String { self == .all || self == .leftward && s.goesLeft ? s.isolated : s }
}

/// What a table has for a key: words with marks, and for each name in them (`%#@files@`) the forms that go with a number.
@_spi(Modules) public struct Wording {
    public enum Part { case own(String), value(Int, String) }
    let format: String, forms: [String: Any]
    /// Translated as nothing, for which a text has its key and a string nothing.
    public var isEmpty: Bool { format.isEmpty }
    /// As it is written, for a text that was written without values and so is no format: an app may go on to make one out of it,
    /// `String(format: String(localized: "%d files"), n)`. Where it has forms to choose from it is what stands for them, `%#@value@`.
    public var plain: String { format }

    static func apart(_ all: [Part], _ values: [Between]) -> Apart {
        Apart(all.map { switch $0 { case .own(let s): s; case .value(let i, _): i < values.count && values[i].isWords ? values[i].said("%@", nil) : "" } })
    }
    /// Its words, and which value is between them with which mark.
    public func parts(_ values: [Between], _ l: Locale) -> [Part] { var next = 0; return cut(format, nil, &next, values, l) }

    private func cut(_ s: String, _ mine: (at: Int, mark: String)?, _ next: inout Int, _ values: [Between], _ l: Locale) -> [Part] {
        guard s.utf8.contains(37) else { return s.isEmpty ? [] : [.own(s)] }
        var out: [Part] = [], words = "", i = s.startIndex, mine = mine
        func flush() { if !words.isEmpty { out.append(.own(words)); words = "" } }
        while i < s.endIndex {
            guard s[i] == "%" else { words.append(s[i]); i = s.index(after: i); continue }
            var j = s.index(after: i), digits = "", at: Int?
            if j < s.endIndex, s[j] == "%" { words += "%"; i = s.index(after: j); continue }
            if let one = mine, s[j...].hasPrefix("arg") { flush(); out.append(.value(one.at, one.mark)); i = s.index(j, offsetBy: 3); continue }
            let from = j
            while j < s.endIndex, s[j].isNumber { digits.append(s[j]); j = s.index(after: j) }
            if j < s.endIndex, s[j] == "$", let n = Int(digits) { at = n - 1; j = s.index(after: j) } else { j = from }
            if s[j...].hasPrefix("#@"), let end = s[s.index(j, offsetBy: 2)...].firstIndex(of: "@") {
                let name = String(s[s.index(j, offsetBy: 2)..<end]), one = at ?? next, form = forms[name] as? [String: Any] ?? [:], n = one < values.count ? values[one].count ?? 0 : 0
                if at == nil { next += 1 }
                flush()
                let text = (n == 0 ? form["zero"] as? String : nil) ?? form[l.held.plural(n)] as? String ?? form["other"] as? String ?? ""
                out += cut(text, (one, "%" + (form["NSStringFormatValueTypeKey"] as? String ?? "lld")), &next, values, l)
                i = s.index(after: end)
                continue
            }
            let body = j
            while j < s.endIndex, !"@diuxXofFgGeEaAscCSp".contains(s[j]) { j = s.index(after: j) }
            guard j < s.endIndex else { words += s[i...]; break }
            let which = at ?? mine?.at ?? next
            if at == nil { if mine == nil { next += 1 } else { mine = nil; next = max(next, which + 1) } }
            flush()
            out.append(.value(which, "%" + s[body...j]))
            i = s.index(after: j)
        }
        flush()
        return out
    }
}

extension Bundle {
    /// Whether it has tables of words at all.
    @_spi(Modules) public var hasWords: Bool { worded }
    /// The language that its words are in: the app's, or the one that a language's people would read.
    @_spi(Modules) public func tongue(_ l: Locale? = nil) -> String {
        guard let l, l.identifier != Locale.current.identifier else { return preferredLocalizations.first ?? developmentLocalization ?? "en" }
        return language(for: l) ?? "en"
    }
    /// What the table of this name has for a key, in the app's language or in the one that a language's people would read; nil if nothing.
    @_spi(Modules) public func wording(_ key: String, _ table: String?, _ l: Locale? = nil) -> Wording? {
        entry(key, table, l.flatMap { $0.identifier == Locale.current.identifier ? nil : language(for: $0) })
    }
}

extension String {
    /// What is between the parts of a text to be translated, as its key has them: `%lld files`.
    public struct LocalizationValue: ExpressibleByStringInterpolation, Equatable, Codable, Sendable {
        /// A place for a value that isn't known yet: LocalizationOptions.replacements brings it.
        public enum Placeholder: Codable, Hashable, Sendable {
            case int, uint, float, double, object
            var mark: String { switch self { case .int: "%lld"; case .uint: "%llu"; case .float: "%f"; case .double: "%lf"; case .object: "%@" } }
            /// What is written while nobody has brought a value
            fileprivate var usual: Between { switch self { case .int: .whole(0); case .uint: .natural(0); case .float, .double: .real(0); case .object: .words("(null)") } }
            fileprivate func takes(_ v: Between?) -> Bool {
                switch (self, v) { case (.int, .whole), (.uint, .natural), (.float, .real), (.double, .real), (.object, nil): true; default: false }
            }
        }
        /// `open`: nothing but a place for one of that kind
        struct Value: Equatable, Codable, Sendable { let mark: String, held: Between; var open: Placeholder? }
        var key: String
        private var values: [Value], plain: Bool
        public init(_ s: String) { (key, values, plain) = (s, [], true) }
        public init(stringLiteral s: String) { self.init(s) }
        public init(stringInterpolation i: StringInterpolation) { (key, values, plain) = (i.key, i.values, false) }
        public struct StringInterpolation: StringInterpolationProtocol {
            var key = "", values: [Value] = []
            public init(literalCapacity: Int, interpolationCount: Int) { key.reserveCapacity(literalCapacity) }
            public mutating func appendLiteral(_ s: String) { key += s.replacingOccurrences(of: "%", with: "%%") }
            private mutating func add(_ mark: String, _ v: Between) { key += mark; values.append(Value(mark: mark, held: v)) }
            public mutating func appendInterpolation(_ s: String) { add("%@", .words(s)) }
            public mutating func appendInterpolation<T>(_ v: T) { if let n = Between.number(v) { add(n.mark, n.held) } else { add("%@", .words("\(v)")) } }
            public mutating func appendInterpolation<T>(_ v: T, specifier: String) { add(specifier, Between.number(v)?.held ?? .words("\(v)")) }
            public mutating func appendInterpolation<S: FormatStyle>(_ v: S.FormatInput, format: S) where S.FormatOutput == String { add("%@", .of(format.format(v), v)) }
            public mutating func appendInterpolation<S: FormatStyle>(_ v: S.FormatInput, format: S) where S.FormatOutput == AttributedString {
                var t = format.format(v)
                if let n = Between.number(v) { t[AttributeScopes.FoundationAttributes.LocalizedNumericArgumentAttribute.self] = AttributedString.number(n.held) }
                add("%@", .text(t, alone: false))
            }
            public mutating func appendInterpolation(_ s: AttributedString) { add("%@", .text(s, alone: false)) }
            public mutating func appendInterpolation(_ s: AttributedString, options: AttributedString.InterpolationOptions) { add("%@", .text(s, alone: options.contains(.insertAttributesWithoutMerging))) }
            public mutating func appendInterpolation(_ s: AttributedSubstring) { appendInterpolation(AttributedString(s)) }
            public mutating func appendInterpolation(_ s: AttributedSubstring, options: AttributedString.InterpolationOptions) { appendInterpolation(AttributedString(s), options: options) }
            public mutating func appendInterpolation(_ r: LocalizedStringResource) { add("%@", .words(r.said)) }
            public mutating func appendInterpolation(placeholder p: Placeholder) { appendInterpolation(placeholder: p, specifier: p.mark) }
            public mutating func appendInterpolation(placeholder p: Placeholder, specifier: String) { key += specifier; values.append(Value(mark: specifier, held: p.usual, open: p)) }
        }
        /// With values for the places that it left open, in their order
        func with(_ given: [any CVarArg]?) -> Self {
            guard let given else { return self }
            // One that is missing or of another kind, and none of them is taken.
            let places = values.indices.filter { values[$0].open != nil }, new = given.map { Between.number($0)?.held }
            guard places.count <= new.count, zip(places, new).allSatisfy({ values[$0].open!.takes($1) }) else { return self }
            var out = self
            for (n, i) in places.enumerated() { out.values[i] = Value(mark: values[i].mark, held: new[n] ?? .words("\(given[n])")) }
            return out
        }
        /// In the words of a table, of this key or of another that stands for it; or in its own, if the table has none. `spoken`: in the language of
        /// the locale, as a resource is, and not only with its numbers.
        private func parts(_ bundle: Bundle?, _ table: String?, _ other: String?, _ l: Locale, _ spoken: Bool) -> ([Wording.Part], Apart) {
            let found = (bundle ?? .main).wording(other ?? key, table, spoken ? l : nil)
            if plain { return ([.own(found?.plain ?? key)], .nothing) }
            let held = values.map(\.held), all = (found ?? Wording(format: key, forms: [:])).parts(held, l)
            return (all, Wording.apart(all, held))
        }
        private func said(_ i: Int, _ mark: String, _ l: Locale, _ apart: Apart) -> String { let s = values[i].held.said(mark, l); return values[i].held.isWords ? apart.holds(s) : s }
        func said(_ bundle: Bundle?, _ table: String?, _ value: String?, key other: String? = nil, _ l: Locale = .current, spoken: Bool = false) -> String {
            let (all, apart) = parts(bundle, table, other, l, spoken)
            return all.map { switch $0 {
            case .own(let s): s
            case .value(let i, let mark): i < values.count ? said(i, mark, l, apart) : ""
            } }.joined()
        }
        /// The same where the words go on to be read as Markdown, in which those of values have no part: letters that no text has stand for them.
        func marked(_ bundle: Bundle?, _ table: String?, key other: String? = nil, _ l: Locale, spoken: Bool = false) -> (String, [AttributedString.Filling]) {
            var out = "", all: [AttributedString.Filling] = []
            let (parts, apart) = parts(bundle, table, other, l, spoken)
            for one in parts {
                switch one {
                case .own(let s): out += s
                case .value(let i, let mark) where i < values.count:
                    out.unicodeScalars.append(UnicodeScalar(AttributedString.firstPlace + UInt32(all.count))!)
                    all.append(AttributedString.Filling(said(i, mark, l, apart), values[i].held, i))
                case .value: break
                }
            }
            return (out, all)
        }
    }
}
extension AttributedString {
    private init(words s: (String, [Filling]), _ options: FormattingOptions, _ language: String, _ keys: [any AttributedStringKey.Type], _ more: LocalizationOptions?) {
        let read = (try? AttributedString(markdown: s.0, options: MarkdownParsingOptions(allowsExtendedAttributes: true, interpretedSyntax: .inlineOnlyPreservingWhitespace, failurePolicy: .returnPartiallyParsedIfPossible), baseURL: nil, keys: keys)) ?? AttributedString(s.0)
        self = read.filled(s.1, numbered: options.contains(.applyReplacementIndexAttribute))
        if more?.inflect != false { self = inflected(language, more?.concepts ?? []) }
        self[AttributeScopes.FoundationAttributes.LanguageIdentifierAttribute.self] = language
    }
    init(_ v: String.LocalizationValue, _ options: FormattingOptions, _ table: String?, _ bundle: Bundle?, _ locale: Locale?, key: String? = nil, keys: [any AttributedStringKey.Type] = [], more: LocalizationOptions? = nil) {
        self.init(words: v.with(more?.replacements).marked(bundle, table, key: key, locale ?? .current), options, (bundle ?? .main).tongue(), keys, more)
    }
    init(_ r: LocalizedStringResource, keys: [any AttributedStringKey.Type] = [], more: LocalizationOptions? = nil) {
        self.init(words: r.defaultValue.with(more?.replacements).marked(r.home, r.table, key: r.key, r.locale, spoken: true), more?.formatting ?? [], (r.home ?? .main).tongue(r.locale), keys, more)
    }
    public struct FormattingOptions: OptionSet, Sendable { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }; public static let applyReplacementIndexAttribute = Self(rawValue: 1) }
    public init(localized v: String.LocalizationValue, options: FormattingOptions = [], table: String? = nil, bundle: Bundle? = nil, locale: Locale? = nil, comment: StaticString? = nil) { self.init(v, options, table, bundle, locale) }
    public init(localized k: StaticString, defaultValue v: String.LocalizationValue, options: FormattingOptions = [], table: String? = nil, bundle: Bundle? = nil, locale: Locale? = nil, comment: StaticString? = nil) { self.init(v, options, table, bundle, locale, key: "\(k)") }
    public init(localized r: LocalizedStringResource) { self.init(r) }
}
