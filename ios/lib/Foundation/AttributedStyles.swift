// The styles of numbers, dates, lengths of time, measures, sizes and names that give a text with what each piece of it is.

extension AttributeScopes.FoundationAttributes {
    public struct NumberFormatAttributes: AttributeScope {
        public enum NumberPartAttribute: CodableAttributedStringKey {
            public enum NumberPart: Int, Codable, Sendable { case integer, fraction }
            public typealias Value = NumberPart; public static let name = "Foundation.NumberFormatPart"
        }
        public enum SymbolAttribute: CodableAttributedStringKey {
            public enum Symbol: Int, Codable, Sendable { case groupingSeparator, sign, decimalSeparator, currency, percent }
            public typealias Value = Symbol; public static let name = "Foundation.NumberFormatSymbol"
        }
        public let numberSymbol: SymbolAttribute, numberPart: NumberPartAttribute
    }
    public enum DateFieldAttribute: CodableAttributedStringKey {
        public enum Field: Hashable, Codable, Sendable { case era, year, relatedGregorianYear, quarter, month, weekOfYear, weekOfMonth, weekday, weekdayOrdinal, day, dayOfYear, amPM, hour, minute, second, secondFraction, timeZone }
        public typealias Value = Field; public static let name = "Foundation.DateFormatField"
        // Written as the letter that a pattern has for it
        private static let letters: [(Field, String)] = [(.era, "G"), (.year, "y"), (.relatedGregorianYear, "r"), (.quarter, "Q"), (.month, "M"), (.weekOfYear, "w"), (.weekOfMonth, "W"), (.weekday, "E"), (.weekdayOrdinal, "F"), (.day, "d"), (.dayOfYear, "D"), (.amPM, "a"), (.hour, "h"), (.minute, "m"), (.second, "s"), (.secondFraction, "S"), (.timeZone, "z")]
        public static func encode(_ v: Field, to e: any Encoder) throws { try letters.first { $0.0 == v }!.1.encode(to: e) }
        public static func decode(from d: any Decoder) throws -> Field {
            let s = try String(from: d)
            guard let f = letters.first(where: { $0.1 == s }) else { throw DecodingError.dataCorrupted(.init(codingPath: d.codingPath, debugDescription: "Invalid field: \(s)")) }
            return f.0
        }
    }
    public enum DurationFieldAttribute: CodableAttributedStringKey {
        public enum Field: Int, Codable, Sendable { case weeks, days, hours, minutes, seconds, milliseconds, microseconds, nanoseconds }
        public typealias Value = Field; public static let name = "Foundation.DurationFieldAttribute"
    }
    public enum MeasurementAttribute: CodableAttributedStringKey {
        public enum Component: Int, Codable, Sendable { case value, unit }
        public typealias Value = Component; public static let name = "Foundation.MeasurementAttribute"
    }
    public enum ByteCountAttribute: CodableAttributedStringKey {
        public enum Component: Codable, Hashable, Sendable { case value, spelledOutValue, unit(Unit), actualByteCount }
        public enum Unit: Codable, Sendable { case byte, kb, mb, gb, tb, pb, eb, zb, yb }
        public typealias Value = Component; public static let name = "Foundation.ByteCountAttribute"
    }
}
extension AttributeDynamicLookup {
    public subscript<T: AttributedStringKey>(dynamicMember path: KeyPath<AttributeScopes.FoundationAttributes.NumberFormatAttributes, T>) -> T { self[T.self] }
    public subscript<T: AttributedStringKey>(dynamicMember path: KeyPath<AttributeScopes.FoundationAttributes.LocalizedStringArgumentAttributes, T>) -> T { self[T.self] }
}
private typealias Scope = AttributeScopes.FoundationAttributes

// MARK: Pieces

/// What a piece of a text that is being written is; the lengths of time are 0 to 7, as their units are counted. A mark stands in the text before the piece, as a letter that nobody has, and another after it.
enum Mark {
    static let value = 8, unit = 9, spelled = 10, exact = 11, bytes = 12, count = 21, names = 24
    static func letter(_ k: Int) -> String { String(Unicode.Scalar(0x10F000 + UInt32(k))!) }
    static let end = "\u{10FFFD}"
}
extension String {
    func marked(_ k: Int) -> String { isEmpty ? self : Mark.letter(k) + self + Mark.end }
    /// Without its marks, or with those of one kind alone. They don't stand in each other here.
    func unmarked(but k: Int?) -> String {
        var out = "", keeps = false
        for c in unicodeScalars {
            if (0x10F000..<0x10F040).contains(c.value) { keeps = k.map { Int(c.value) - 0x10F000 == $0 } ?? false; if !keeps { continue } } else if c.value == 0x10FFFD, !keeps { continue }
            out.unicodeScalars.append(c)
        }
        return out
    }
    /// A form with a number in it, `{0} hours`, and what each of both is. Spaces between them are neither.
    func filled(_ number: String, _ k: Int = Mark.value, _ unit: Int = Mark.unit) -> String {
        guard let i = range(of: "{0}") else { return marked(unit) }
        func named(_ s: Substring) -> String { let t = s.trimmingCharacters(in: LocaleData.around); return t.isEmpty ? String(s) : s.replacingOccurrences(of: t, with: t.marked(unit)) }
        // The letter that only says which way to read stands before the number, and is none of it.
        let way = number.unicodeScalars.first.map { LocaleData.ways.contains($0) } ?? false ? 1 : 0
        return named(self[..<i.lowerBound]) + number.prefix(way) + String(number.dropFirst(way)).marked(k) + named(self[i.upperBound...])
    }
}
extension AttributedString {
    /// From a text with marks: each run has all that it stands in, and its number in pieces.
    init(marked s: String, _ l: LocaleData) {
        self.init()
        var open: [Int] = [], text = ""
        func close() {
            guard !text.isEmpty else { return }
            defer { text = "" }
            var a = AttributeContainer(), number = false
            for k in open {
                switch k {
                case 0..<8: a[Scope.DurationFieldAttribute.self] = Scope.DurationFieldAttribute.Field(rawValue: k)
                // The numbers of a length of time aren't told apart.
                case Mark.value: a[Scope.MeasurementAttribute.self] = .value; number = open.count == 1
                case Mark.unit: a[Scope.MeasurementAttribute.self] = .unit
                case Mark.count: a[Scope.ByteCountAttribute.self] = .value; number = true
                case Mark.spelled: a[Scope.ByteCountAttribute.self] = .spelledOutValue
                case Mark.exact: a[Scope.ByteCountAttribute.self] = .actualByteCount; number = true
                case Mark.names...: a[Scope.PersonNameComponentAttribute.self] = PersonNames.kinds[k - Mark.names]
                default: a[Scope.ByteCountAttribute.self] = .unit([.byte, .kb, .mb, .gb, .tb, .pb, .eb, .zb, .yb][k - Mark.bytes])
                }
            }
            append(number ? AttributedString(number: text, l, a) : AttributedString(text, attributes: a))
        }
        for c in s.unicodeScalars {
            switch c.value {
            case 0x10F000..<0x10F040: close(); open.append(Int(c.value) - 0x10F000)
            case 0x10FFFD: close(); open.removeLast()
            default: text.unicodeScalars.append(c)
            }
        }
        close()
    }
    /// A number that is written, in its pieces: the whole part with what parts it, the point, the rest, and the signs around it.
    init(number s: String, _ l: LocaleData, _ with: AttributeContainer = AttributeContainer(), percent: Bool = false, money: [String] = []) {
        self.init()
        typealias Part = Scope.NumberFormatAttributes.NumberPartAttribute.NumberPart; typealias Sign = Scope.NumberFormatAttributes.SymbolAttribute.Symbol
        let all = l.symbols, own = l.digits.map { $0.map { Unicode.Scalar(String(decoding: $0, as: UTF8.self))! } } ?? []
        // The letters that only say which way to read are no part of a sign.
        let marks: [(String, Sign)] = ([(all[4], .sign), ("-", .sign), (all[3], .sign), ("+", .sign)] + (percent ? [(all[2], .percent), ("%", .percent)] : []) + money.map { ($0, .currency) }).map { ($0.0.trimmingCharacters(in: LocaleData.around), $0.1) }
        let signs = l.moneySigns(money.contains("EUR") ? "EUR" : money.first), points = [all[0]] + (money.isEmpty ? [] : [signs.point]), groups = [all[1]] + (money.isEmpty ? [] : [signs.group])
        var rest = s[...], text = "", kind: (Part?, Sign?) = (nil, nil), step = 0
        func close() { guard !text.isEmpty else { return }; var a = with; a[Scope.NumberFormatAttributes.NumberPartAttribute.self] = kind.0; a[Scope.NumberFormatAttributes.SymbolAttribute.self] = kind.1; append(AttributedString(text, attributes: a)); text = "" }
        func put(_ p: String, _ k: (Part?, Sign?)) { if k != kind { close(); kind = k }; text += p; rest = rest.dropFirst(p.count) }
        func digit(_ c: Character?) -> Bool { c.map { c in c.unicodeScalars.first.map { (48...57).contains($0.value) || own.contains($0) } ?? false } ?? false }
        while let c = rest.first {
            if digit(c) { put(String(c), (step == 0 ? .integer : step == 1 ? .fraction : nil, nil)); continue }
            if step == 0, kind.0 == .integer, let g = groups.first(where: { !$0.isEmpty && rest.hasPrefix($0) && digit(rest.dropFirst($0.count).first) }) { put(g, (.integer, .groupingSeparator)); continue }
            if step == 0, kind.0 == .integer, let p = points.first(where: { !$0.isEmpty && rest.hasPrefix($0) }) { put(p, (nil, .decimalSeparator)); step = 1; continue }
            if kind.0 != nil || kind.1 == .decimalSeparator { step = 2 }
            if let m = marks.first(where: { !$0.0.isEmpty && rest.hasPrefix($0.0) }), m.1 != .sign || step == 0 { put(m.0, (nil, m.1)); continue }
            if let w = [all[6], all[7]].first(where: { !$0.isEmpty && rest.hasPrefix($0) }) { put(w, (.integer, nil)); step = 2; continue }
            put(String(c), (nil, nil))
        }
        close()
    }
    /// A date whose writer tells which bytes each field is
    init(fields write: ((@escaping (UInt8, Int, Int) -> Void) -> String), _ l: LocaleData) {
        self.init()
        var all: [(UInt8, Int, Int)] = []
        let s = Array(write { all.append(($0, $1, $2)) }.utf8)
        var at = 0
        func put(_ to: Int, _ f: Scope.DateFieldAttribute.Field?) { guard to > at else { return }; var a = AttributeContainer(); a[Scope.DateFieldAttribute.self] = f; append(AttributedString(String(decoding: s[at..<to], as: UTF8.self), attributes: a)); at = to }
        for (c, from, to) in all {
            put(from, nil)
            let f: Scope.DateFieldAttribute.Field? = switch c {
            case 71: .era
            case 121, 117, 89, 85: .year
            case 81, 113: .quarter
            case 77, 76: .month
            case 119: .weekOfYear
            case 87: .weekOfMonth
            case 69, 99, 101: .weekday
            case 70: .weekdayOrdinal
            case 100: .day
            case 68: .dayOfYear
            case 97, 98, 66: .amPM
            case 104, 72, 75, 107: .hour
            case 109: .minute
            case 115: .second
            case 83, 65: .secondFraction
            case 122, 90, 79, 118, 86, 88, 120: .timeZone
            default: nil
            }
            put(to, f)
        }
        put(s.count, nil)
    }
}
extension LocaleData {
    /// Spaces, and the letters that say which way a text is read
    static let around = CharacterSet.whitespaces.union(ways), ways = CharacterSet(charactersIn: "\u{61C}\u{200E}\u{200F}")
}
enum PersonNames {
    static let kinds: [AttributeScopes.FoundationAttributes.PersonNameComponentAttribute.Component] = [.givenName, .familyName, .middleName, .namePrefix, .nameSuffix, .nickname, .delimiter]
}

// MARK: Styles

extension NumberStyling {
    func attributed(_ d: NumberDigits) -> AttributedString {
        let l = locale.held, c = code.map { ($0, l.currency($0)) }
        // A name of money is said by how many there are: all that it may be.
        let money = c.map { code, c in presentation == 3 ? c.plural.split(separator: ";").map { f in f.firstIndex(of: "~").map { String(f[f.index(after: $0)...]) } ?? String(f) } + [code, c.symbol] : [c.symbol, c.narrow, code] } ?? []
        return AttributedString(number: text(d), l, percent: percent, money: money.sorted { $0.count > $1.count })
    }
}
extension IntegerFormatStyle {
    public struct Attributed: FormatStyle, Sendable { var how: NumberStyling; public func format(_ v: Value) -> AttributedString { how.attributed(NumberDigits(v)) }; public func locale(_ l: Locale) -> Self { var s = self; s.how.locale = l; return s } }
    public var attributed: Attributed { Attributed(how: how) }
}
extension IntegerFormatStyle.Percent { public var attributed: IntegerFormatStyle.Attributed { IntegerFormatStyle.Attributed(how: how) } }
extension IntegerFormatStyle.Currency { public var attributed: IntegerFormatStyle.Attributed { IntegerFormatStyle.Attributed(how: how) } }
extension FloatingPointFormatStyle {
    public struct Attributed: FormatStyle, Sendable { var how: NumberStyling; public func format(_ v: Value) -> AttributedString { how.attributed(NumberDigits(Double(v))) }; public func locale(_ l: Locale) -> Self { var s = self; s.how.locale = l; return s } }
    public var attributed: Attributed { Attributed(how: how) }
}
extension FloatingPointFormatStyle.Percent { public var attributed: FloatingPointFormatStyle.Attributed { FloatingPointFormatStyle.Attributed(how: how) } }
extension FloatingPointFormatStyle.Currency { public var attributed: FloatingPointFormatStyle.Attributed { FloatingPointFormatStyle.Attributed(how: how) } }
extension Decimal.FormatStyle {
    public struct Attributed: FormatStyle, Sendable { var how: NumberStyling; public func format(_ v: Decimal) -> AttributedString { how.attributed(NumberDigits(v)) }; public func locale(_ l: Locale) -> Self { var s = self; s.how.locale = l; return s } }
    public var attributed: Attributed { Attributed(how: how) }
}
extension Decimal.FormatStyle.Percent { public var attributed: Decimal.FormatStyle.Attributed { Decimal.FormatStyle.Attributed(how: how) } }
extension Decimal.FormatStyle.Currency { public var attributed: Decimal.FormatStyle.Attributed { Decimal.FormatStyle.Attributed(how: how) } }

extension Date.FormatStyle {
    /// Whatever its style has is its own too, and can be changed there.
    @dynamicMemberLookup public struct Attributed: Foundation.FormatStyle, Sendable {
        var base: Date.FormatStyle
        public func format(_ v: Date) -> AttributedString { base.attributed(v) }
        public func locale(_ l: Locale) -> Self { Self(base: base.locale(l)) }
        public subscript<T>(dynamicMember k: KeyPath<Date.FormatStyle, T>) -> T { base[keyPath: k] }
        public subscript<T>(dynamicMember k: WritableKeyPath<Date.FormatStyle, T>) -> T { get { base[keyPath: k] } set { base[keyPath: k] = newValue } }
    }
    public var attributed: Attributed { Attributed(base: self) }
    public var attributedStyle: Attributed { attributed }
}
extension Date.VerbatimFormatStyle {
    @dynamicMemberLookup public struct Attributed: FormatStyle, Sendable {
        var base: Date.VerbatimFormatStyle
        public func format(_ v: Date) -> AttributedString { base.attributed(v) }
        public func locale(_ l: Locale) -> Self { Self(base: base.locale(l)) }
        public subscript<T>(dynamicMember k: KeyPath<Date.VerbatimFormatStyle, T>) -> T { base[keyPath: k] }
        public subscript<T>(dynamicMember k: WritableKeyPath<Date.VerbatimFormatStyle, T>) -> T { get { base[keyPath: k] } set { base[keyPath: k] = newValue } }
    }
    public var attributed: Attributed { Attributed(base: self) }
    public var attributedStyle: Attributed { attributed }
}

extension Duration.TimeFormatStyle {
    public struct Attributed: FormatStyle, Sendable { var style: Duration.TimeFormatStyle; public func format(_ v: Duration) -> AttributedString { AttributedString(marked: style.text(v, marks: true), style.locale.held) }; public func locale(_ l: Locale) -> Self { Self(style: style.locale(l)) } }
    public var attributed: Attributed { Attributed(style: self) }
}
extension Duration.UnitsFormatStyle {
    public struct Attributed: FormatStyle, Sendable { var style: Duration.UnitsFormatStyle; public func format(_ v: Duration) -> AttributedString { AttributedString(marked: style.text(v, marks: true), style.locale.held) }; public func locale(_ l: Locale) -> Self { Self(style: style.locale(l)) } }
    public var attributed: Attributed { Attributed(style: self) }
}
extension ByteCountFormatStyle {
    public struct Attributed: FormatStyle, Sendable {
        var style: ByteCountFormatStyle
        public var allowedUnits: Units { get { style.allowedUnits } set { style.allowedUnits = newValue } }
        public var spellsOutZero: Bool { get { style.spellsOutZero } set { style.spellsOutZero = newValue } }
        public var includesActualByteCount: Bool { get { style.includesActualByteCount } set { style.includesActualByteCount = newValue } }
        public func format(_ v: Int64) -> AttributedString { AttributedString(marked: style.text(v, marks: true), style.locale.held) }
        public func locale(_ l: Locale) -> Self { Self(style: style.locale(l)) }
    }
    public var attributed: Attributed { Attributed(style: self) }
}
extension Measurement where UnitType: Dimension {
    @dynamicMemberLookup public struct AttributedStyle: Foundation.FormatStyle, Sendable {
        var style: FormatStyle
        public func format(_ v: Measurement) -> AttributedString { AttributedString(marked: style.text(v, marks: true), style.locale.held) }
        public func locale(_ l: Locale) -> Self { Self(style: style.locale(l)) }
        public subscript<T>(dynamicMember k: KeyPath<FormatStyle, T>) -> T { style[keyPath: k] }
        public subscript<T>(dynamicMember k: WritableKeyPath<FormatStyle, T>) -> T { get { style[keyPath: k] } set { style[keyPath: k] = newValue } }
    }
}
extension Measurement.FormatStyle { public var attributed: Measurement.AttributedStyle { Measurement.AttributedStyle(style: self) } }
extension Measurement.FormatStyle.ByteCount { public var attributed: Measurement.AttributedStyle.ByteCount { Measurement.AttributedStyle.ByteCount(held: held) } }
extension Measurement.AttributedStyle where UnitType == UnitInformationStorage {
    public struct ByteCount: Foundation.FormatStyle, Sendable {
        public typealias Style = ByteCountFormatStyle.Style
        public typealias Units = ByteCountFormatStyle.Units
        var held: ByteCountFormatStyle
        init(held: ByteCountFormatStyle) { self.held = held }
        public init(style: Style, allowedUnits: Units, spellsOutZero: Bool, includesActualByteCount: Bool, locale: Locale) {
            held = ByteCountFormatStyle(style: style, allowedUnits: allowedUnits, spellsOutZero: spellsOutZero, includesActualByteCount: includesActualByteCount, locale: locale)
        }
        public var style: Style { get { held.style } set { held.style = newValue } }
        public var allowedUnits: Units { get { held.allowedUnits } set { held.allowedUnits = newValue } }
        public var spellsOutZero: Bool { get { held.spellsOutZero } set { held.spellsOutZero = newValue } }
        public var includesActualByteCount: Bool { get { held.includesActualByteCount } set { held.includesActualByteCount = newValue } }
        public var locale: Locale { get { held.locale } set { held.locale = newValue } }
        public func format(_ v: Measurement<UnitInformationStorage>) -> AttributedString { held.attributed.format(Int64(v.converted(to: .bytes).value)) }
        public func locale(_ l: Locale) -> Self { var s = self; s.held.locale = l; return s }
    }
}
extension PersonNameComponents {
    public struct AttributedStyle: Foundation.FormatStyle, Sendable {
        var style: FormatStyle
        public func format(_ v: PersonNameComponents) -> AttributedString {
            AttributedString(marked: style.writer.string(from: v, marks: true), style.locale.held)
        }
        public func locale(_ l: Locale) -> Self { Self(style: style.locale(l)) }
    }
}
extension PersonNameComponents.FormatStyle { public var attributed: PersonNameComponents.AttributedStyle { PersonNameComponents.AttributedStyle(style: self) } }

