// `formatted(_:)` and the styles of numbers, lists, sizes and lengths of time.

public protocol FormatStyle<FormatInput, FormatOutput>: Decodable, Encodable, Hashable {
    associatedtype FormatInput
    associatedtype FormatOutput
    func format(_ value: FormatInput) -> FormatOutput
    func locale(_ locale: Locale) -> Self
}
extension FormatStyle { public func locale(_ locale: Locale) -> Self { self } }
public protocol ParseStrategy: Decodable, Encodable, Hashable {
    associatedtype ParseInput
    associatedtype ParseOutput
    func parse(_ value: ParseInput) throws -> ParseOutput
}
public protocol ParseableFormatStyle: FormatStyle {
    associatedtype Strategy: ParseStrategy where Strategy.ParseInput == FormatOutput, Strategy.ParseOutput == FormatInput
    var parseStrategy: Strategy { get }
}
func unformatted(_ s: String, _ like: String) -> CocoaError { CocoaError(.formatting, userInfo: [NSDebugDescriptionErrorKey: "Cannot parse \(s). String should adhere to the preferred format of the locale, such as \(like)."]) }

public struct FormatStyleCapitalizationContext: Codable, Hashable, Sendable {
    let how: Int
    public static let unknown = Self(how: 0), standalone = Self(how: 1), listItem = Self(how: 2), beginningOfSentence = Self(how: 3), middleOfSentence = Self(how: 4)
    func apply(_ s: String) -> String { how == 1 || how == 2 || how == 3 ? s.prefix(1).uppercased() + s.dropFirst() : s }
}
public struct StringStyle: FormatStyle, Sendable { public init() {}; public func format(_ v: String) -> String { v } }

// MARK: Numbers

public enum NumberFormatStyleConfiguration {
    public typealias RoundingRule = FloatingPointRoundingRule
    public struct Grouping: Codable, Hashable, CustomStringConvertible, Sendable {
        let on: Bool
        public static let automatic = Self(on: true), never = Self(on: false)
        public var description: String { on ? "automatic" : "never" }
    }
    public struct Precision: Codable, Hashable, Sendable {
        var significant: ClosedRange<Int>?, whole: ClosedRange<Int>?, fraction: ClosedRange<Int>?
        private static func limits<R: RangeExpression>(_ r: R, _ least: Int) -> ClosedRange<Int> where R.Bound == Int { let c = r.relative(to: 0..<Int.max), low = max(c.lowerBound, least); return low...max(low, c.upperBound == .max ? 999 : min(999, c.upperBound - 1)) }
        public static func significantDigits<R: RangeExpression>(_ r: R) -> Self where R.Bound == Int { Self(significant: limits(r, 1)) }
        public static func significantDigits(_ n: Int) -> Self { Self(significant: max(n, 1)...max(n, 1)) }
        public static func integerLength<R: RangeExpression>(_ r: R) -> Self where R.Bound == Int { Self(whole: limits(r, 0)) }
        public static func integerLength(_ n: Int) -> Self { Self(whole: n...n) }
        public static func fractionLength<R: RangeExpression>(_ r: R) -> Self where R.Bound == Int { Self(fraction: limits(r, 0)) }
        public static func fractionLength(_ n: Int) -> Self { Self(fraction: n...n) }
        public static func integerAndFractionLength<A: RangeExpression, B: RangeExpression>(integerLimits a: A, fractionLimits b: B) -> Self where A.Bound == Int, B.Bound == Int { Self(whole: limits(a, 0), fraction: limits(b, 0)) }
        public static func integerAndFractionLength(integer a: Int, fraction b: Int) -> Self { Self(whole: a...a, fraction: b...b) }
    }
    public struct DecimalSeparatorDisplayStrategy: Codable, Hashable, CustomStringConvertible, Sendable {
        let on: Bool
        public static let automatic = Self(on: false), always = Self(on: true)
        public var description: String { on ? "always" : "automatic" }
    }
    public struct SignDisplayStrategy: Codable, Hashable, CustomStringConvertible, Sendable {
        let how: NumberSign
        public static let automatic = Self(how: .automatic), never = Self(how: .never)
        public static func always(includingZero: Bool = true) -> Self { Self(how: includingZero ? .always : .exceptZero) }
        public var description: String { switch how { case .always: return "always(includingZero: true)"; case .exceptZero: return "always(includingZero: false)"; case .never: return "never"; default: return "automatic" } }
    }
    public struct Notation: Codable, Hashable, CustomStringConvertible, Sendable {
        let how: Int
        public static let automatic = Self(how: 0), scientific = Self(how: 1), compactName = Self(how: 2)
        public var description: String { ["automatic", "scientific", "compact name"][how] }
    }
}
public enum CurrencyFormatStyleConfiguration {
    public typealias Grouping = NumberFormatStyleConfiguration.Grouping
    public typealias Precision = NumberFormatStyleConfiguration.Precision
    public typealias DecimalSeparatorDisplayStrategy = NumberFormatStyleConfiguration.DecimalSeparatorDisplayStrategy
    public typealias RoundingRule = FloatingPointRoundingRule
    public typealias Notation = NumberFormatStyleConfiguration.Notation
    public struct SignDisplayStrategy: Codable, Hashable, Sendable {
        let how: NumberSign, books: Bool
        public static let automatic = Self(how: .automatic, books: false), never = Self(how: .never, books: false), accounting = Self(how: .automatic, books: true)
        public static func always(showZero: Bool = true) -> Self { Self(how: showZero ? .always : .exceptZero, books: false) }
        public static func accountingAlways(showZero: Bool = false) -> Self { Self(how: showZero ? .always : .exceptZero, books: true) }
    }
    public struct Presentation: Codable, Hashable, Sendable {
        let how: Int
        public static let standard = Self(how: 0), narrow = Self(how: 1), isoCode = Self(how: 2), fullName = Self(how: 3)
    }
}
enum NumberSign: Int, Codable, Sendable { case automatic, always, exceptZero, never }

/// All that a number's style can say; every one of them holds one of these.
public struct NumberStyling: Codable, Hashable, Sendable {
    public var locale: Locale
    var grouping = true, precision: NumberFormatStyleConfiguration.Precision?, sign = NumberSign.automatic, books = false, point = false, rule = 0, step: Double?, scale: Double?, notation = 0
    var percent = false, code: String?, presentation = 0
    init(_ l: Locale) { locale = l }

    private static let rules: [FloatingPointRoundingRule] = [.toNearestOrEven, .toNearestOrAwayFromZero, .up, .down, .towardZero, .awayFromZero]
    mutating func round(_ r: FloatingPointRoundingRule, _ s: Double?) { rule = NumberStyling.rules.firstIndex(of: r) ?? 0; step = s }

    func text(_ from: NumberDigits) -> String {
        var d = from, layout = NumberLayout(), out: [UInt8] = []
        let l = locale.held, s = l.symbols
        guard d.kind == .finite else { return signed(d, Array((d.kind == .nan ? s[7] : s[6]).utf8), l) }
        if let scale { d.scale(NumberDigits(scale).decimal) }
        let how = Rounding(NumberStyling.rules[rule]), compact = notation == 2
        (layout.point, layout.always) = (s[0], point)
        if grouping, notation != 1 { let p = LocaleData.groups(l); (layout.group, layout.first, layout.second, layout.leastGrouped) = (s[1], p.0, p.1, compact ? max(2, Int(s[8]) ?? 1) : Int(s[8]) ?? 1) }
        var name: String?, wide = 0

        func round(_ d: inout NumberDigits) {
            if let step { d.round(step: NumberDigits(step).decimal, how); if precision == nil { if code != nil { layout.fraction = l.fractions(code!) }; return } }
            if let p = precision?.significant { d.round(keep: p.upperBound, how); layout.fraction = max(0, p.lowerBound - (d.isZero ? 1 : d.point)); return }
            if let p = precision?.fraction { d.round(fraction: p.upperBound, how); layout.fraction = p.lowerBound; return }
            if compact, precision == nil { d.round(keep: max(2, d.point), how); layout.fraction = 0; return }
            if let code, notation != 1 { let n = l.fractions(code); d.round(fraction: n, how); layout.fraction = n } else { d.round(fraction: 6, how); layout.fraction = 0 }
        }
        if notation == 1 {
            let was = d.isZero ? 1 : d.point
            d.point = d.isZero ? 0 : 1
            round(&d)
            wide = d.isZero ? 0 : was - 1 + d.point - 1
            if !d.isZero { d.point = 1 }
        } else if compact {
            let forms = l.list(presentation == 3 ? "kl" : "ks")
            func fit(_ d: NumberDigits) -> (Int, String)? {
                guard d.point >= 4, !forms.isEmpty else { return nil }
                let f = forms[min(d.point - 4, forms.count - 1)], sample = f.drop { $0 != "~" }.isEmpty ? f[...] : f.drop { $0 != "~" }.dropFirst(), zeros = sample.prefix { $0 != ";" }.filter { $0 == "0" }.count
                let from = min(d.point, forms.count + 3)
                return zeros == 0 || sample == "0" ? nil : (from - zeros, f)
            }
            let from = fit(d), was = d
            d.point -= from?.0 ?? 0
            round(&d)
            // 999,999 comes to be a million.
            var whole = d
            whole.point += from?.0 ?? 0
            if whole.point > was.point, let again = fit(whole), again.0 != (from?.0 ?? 0) { d = was; d.point -= again.0; round(&d); name = again.1 } else { name = from?.1 }
        } else { round(&d) }
        if let w = precision?.whole { layout.least = w.lowerBound; if w.upperBound < 999 { layout.mostWhole = w.upperBound } }
        layout.put(d, &out)
        if notation == 1 { out += s[5].utf8; if wide < 0 { out += s[4].utf8 }; out += String(abs(wide)).utf8 }
        if let name {
            let v = Double(String(decoding: out, as: UTF8.self).replacingOccurrences(of: s[0], with: ".")) ?? 0
            let form = l.form(name.split(separator: ";").map(String.init), v, digits: d.fraction) ?? name, p = NumberPattern(form)
            return signed(d, out, l, (p.prefix, p.suffix), plural: max(d.fraction, layout.fraction))
        }
        return signed(d, out, l, plural: max(d.fraction, layout.fraction))
    }
    private func signed(_ d: NumberDigits, _ number: [UInt8], _ l: LocaleData, _ name: (String, String)? = nil, plural: Int = 0) -> String {
        let s = l.symbols, minus = d.minus && sign != .never && !(sign == .exceptZero && d.isZero), plus = !d.minus && (sign == .always || sign == .exceptZero && !d.isZero && d.kind != .nan)
        var number = number
        if let name { number = Array(name.0.utf8) + number + Array(name.1.utf8) }
        guard percent || code != nil else {
            if minus { number = Array(s[4].utf8) + number } else if plus { number = Array(s[3].utf8) + number }
            return String(decoding: number, as: UTF8.self)
        }
        if code != nil, presentation == 3 {
            if minus { number = Array(s[4].utf8) + number } else if plus { number = Array(s[3].utf8) + number }
            let v = abs(d.decimal.doubleValue), forms = l.currency(code!).plural.split(separator: ";").map(String.init)
            return (l.find("cp")?.first ?? "{0} {1}").replacingOccurrences(of: "{0}", with: String(decoding: number, as: UTF8.self)).replacingOccurrences(of: "{1}", with: l.form(forms, v, digits: plural) ?? code!)
        }
        let p = LocaleData.pattern(percent ? s[10] : books ? s[12] : s[11])
        var (before, after) = (p.prefix, p.suffix)
        if minus { (before, after) = p.minusPrefix.map { ($0, p.minusSuffix ?? after) } ?? ("-" + before, after) }
        else if plus { if let m = p.minusPrefix, m.contains("-") { before = m.replacingOccurrences(of: "-", with: "+") } else { before = "+" + before } }
        let money = code.map { c -> String in switch presentation { case 2: return c; case 1: return l.currency(c).narrow; default: return l.currency(c).symbol } } ?? ""
        return l.around(before, after, number, money: money)
    }
    func read(_ said: String, lenient: Bool) -> Decimal? {
        let f = NumberFormatter()
        f.locale = locale
        f.numberStyle = percent ? .percent : code == nil ? .decimal : presentation == 2 ? .currencyISOCode : .currency
        if let code { f.currencyCode = code }
        (f.isLenient, f.generatesDecimalNumbers) = (lenient, true)
        if percent { f.multiplier = 1 }
        guard var d = f.number(from: said)?.decimalValue else { return nil }
        if let scale, scale != 0 { d /= Decimal(scale) }
        return d
    }
}
extension LocaleData {
    nonisolated(unsafe) private static var patterns: [String: NumberPattern] = [:]
    static func pattern(_ s: String) -> NumberPattern { if let p = patterns[s] { return p }; let p = NumberPattern(s); patterns[s] = p; return p }
    static func groups(_ l: LocaleData) -> (Int, Int) { let p = pattern(l.symbols[9]); return p.first == 0 ? (3, 3) : (p.first, p.second) }
}
/// What the styles of numbers all do.
public protocol NumberStyled: FormatStyle { var how: NumberStyling { get set } }
extension NumberStyled {
    func with(_ f: (inout NumberStyling) -> Void) -> Self { var s = self; f(&s.how); return s }
    public var locale: Locale { get { how.locale } set { how.locale = newValue } }
    public func locale(_ l: Locale) -> Self { with { $0.locale = l } }
    public func grouping(_ g: NumberFormatStyleConfiguration.Grouping) -> Self { with { $0.grouping = g.on } }
    public func precision(_ p: NumberFormatStyleConfiguration.Precision) -> Self { with { $0.precision = p } }
    public func decimalSeparator(strategy: NumberFormatStyleConfiguration.DecimalSeparatorDisplayStrategy) -> Self { with { $0.point = strategy.on } }
    public func rounded(rule: FloatingPointRoundingRule = .toNearestOrEven, increment: Double? = nil) -> Self { with { $0.round(rule, increment) } }
    public func scale(_ by: Double) -> Self { with { $0.scale = by } }
    public func notation(_ n: NumberFormatStyleConfiguration.Notation) -> Self { with { $0.notation = n.how } }
}
public protocol PlainNumberStyled: NumberStyled {}
extension PlainNumberStyled { public func sign(strategy: NumberFormatStyleConfiguration.SignDisplayStrategy) -> Self { with { $0.sign = strategy.how } } }
public protocol MoneyStyled: NumberStyled {}
extension MoneyStyled {
    public var currencyCode: String { how.code ?? "" }
    public func sign(strategy: CurrencyFormatStyleConfiguration.SignDisplayStrategy) -> Self { with { $0.sign = strategy.how; $0.books = strategy.books } }
    public func presentation(_ p: CurrencyFormatStyleConfiguration.Presentation) -> Self { with { $0.presentation = p.how } }
}
private func percentStyling(_ l: Locale) -> NumberStyling { var h = NumberStyling(l); h.percent = true; return h }
private func moneyStyling(_ code: String, _ l: Locale) -> NumberStyling { var h = NumberStyling(l); h.code = code.uppercased(); return h }

public struct IntegerFormatStyle<Value: BinaryInteger>: PlainNumberStyled, ParseableFormatStyle, Sendable {
    public typealias Configuration = NumberFormatStyleConfiguration
    public var how: NumberStyling
    public init(locale: Locale = .autoupdatingCurrent) { how = NumberStyling(locale) }
    public func format(_ v: Value) -> String { how.text(NumberDigits(v)) }
    public var parseStrategy: IntegerParseStrategy<Self> { IntegerParseStrategy(format: self) }
    public func rounded(rule: FloatingPointRoundingRule = .toNearestOrEven, increment: Int? = nil) -> Self { with { $0.round(rule, increment.map(Double.init)) } }
    public struct Percent: PlainNumberStyled, ParseableFormatStyle, Sendable {
        public typealias Configuration = NumberFormatStyleConfiguration
        public var how: NumberStyling
        public init(locale: Locale = .autoupdatingCurrent) { how = percentStyling(locale) }
        public func format(_ v: Value) -> String { how.text(NumberDigits(v)) }
        public var parseStrategy: IntegerParseStrategy<Self> { IntegerParseStrategy(format: self) }
        public func rounded(rule: FloatingPointRoundingRule = .toNearestOrEven, increment: Int? = nil) -> Self { with { $0.round(rule, increment.map(Double.init)) } }
    }
    public struct Currency: MoneyStyled, ParseableFormatStyle, Sendable {
        public typealias Configuration = CurrencyFormatStyleConfiguration
        public var how: NumberStyling
        public init(code: String, locale: Locale = .autoupdatingCurrent) { how = moneyStyling(code, locale) }
        public func format(_ v: Value) -> String { how.text(NumberDigits(v)) }
        public var parseStrategy: IntegerParseStrategy<Self> { IntegerParseStrategy(format: self) }
        public func rounded(rule: FloatingPointRoundingRule = .toNearestOrEven, increment: Int? = nil) -> Self { with { $0.round(rule, increment.map(Double.init)) } }
    }
}
public struct FloatingPointFormatStyle<Value: BinaryFloatingPoint>: PlainNumberStyled, ParseableFormatStyle, Sendable {
    public typealias Configuration = NumberFormatStyleConfiguration
    public var how: NumberStyling
    public init(locale: Locale = .autoupdatingCurrent) { how = NumberStyling(locale) }
    public func format(_ v: Value) -> String { how.text(floatDigits(v)) }
    public var parseStrategy: FloatingPointParseStrategy<Self> { FloatingPointParseStrategy(format: self) }
    public struct Percent: PlainNumberStyled, ParseableFormatStyle, Sendable {
        public typealias Configuration = NumberFormatStyleConfiguration
        public var how: NumberStyling
        public init(locale: Locale = .autoupdatingCurrent) { how = percentStyling(locale); how.scale = 100 }
        public func format(_ v: Value) -> String { how.text(floatDigits(v)) }
        public var parseStrategy: FloatingPointParseStrategy<Self> { FloatingPointParseStrategy(format: self) }
    }
    public struct Currency: MoneyStyled, ParseableFormatStyle, Sendable {
        public typealias Configuration = CurrencyFormatStyleConfiguration
        public var how: NumberStyling
        public init(code: String, locale: Locale = .autoupdatingCurrent) { how = moneyStyling(code, locale) }
        public func format(_ v: Value) -> String { how.text(floatDigits(v)) }
        public var parseStrategy: FloatingPointParseStrategy<Self> { FloatingPointParseStrategy(format: self) }
    }
}
private func floatDigits<V: BinaryFloatingPoint>(_ v: V) -> NumberDigits { NumberDigits(Double(v)) }
extension Decimal {
    public struct FormatStyle: PlainNumberStyled, ParseableFormatStyle, Sendable {
        public typealias Configuration = NumberFormatStyleConfiguration
        public var how: NumberStyling
        public init(locale: Locale = .autoupdatingCurrent) { how = NumberStyling(locale) }
        public func format(_ v: Decimal) -> String { how.text(NumberDigits(v)) }
        public var parseStrategy: Decimal.ParseStrategy<Self> { Decimal.ParseStrategy(formatStyle: self) }
        public struct Percent: PlainNumberStyled, ParseableFormatStyle, Sendable {
            public typealias Configuration = NumberFormatStyleConfiguration
            public var how: NumberStyling
            public init(locale: Locale = .autoupdatingCurrent) { how = percentStyling(locale); how.scale = 100 }
            public func format(_ v: Decimal) -> String { how.text(NumberDigits(v)) }
            public var parseStrategy: Decimal.ParseStrategy<Self> { Decimal.ParseStrategy(formatStyle: self) }
        }
        public struct Currency: MoneyStyled, ParseableFormatStyle, Sendable {
            public typealias Configuration = CurrencyFormatStyleConfiguration
            public var how: NumberStyling
            public init(code: String, locale: Locale = .autoupdatingCurrent) { how = moneyStyling(code, locale) }
            public func format(_ v: Decimal) -> String { how.text(NumberDigits(v)) }
            public var parseStrategy: Decimal.ParseStrategy<Self> { Decimal.ParseStrategy(formatStyle: self) }
        }
    }
    public struct ParseStrategy<Format: NumberStyled>: Foundation.ParseStrategy where Format.FormatInput == Decimal {
        public var formatStyle: Format
        public var lenient = true
        public init(formatStyle: Format, lenient: Bool = true) { (self.formatStyle, self.lenient) = (formatStyle, lenient) }
        public func parse(_ s: String) throws -> Decimal { guard let d = formatStyle.how.read(s, lenient: lenient) else { throw unformatted(s, "\(formatStyle.how.text(NumberDigits(Decimal(string: "3.14")!)))") }; return d }
    }
    public func formatted() -> String { FormatStyle().format(self) }
    public func formatted<S: Foundation.FormatStyle>(_ s: S) -> S.FormatOutput where S.FormatInput == Decimal { s.format(self) }
    public init<S: ParseableFormatStyle>(_ s: S.FormatOutput, format: S, lenient: Bool = true) throws where S.FormatInput == Decimal { self = try format.parseStrategy.parse(s) }
    public init<S: Foundation.ParseStrategy>(_ s: S.ParseInput, strategy: S) throws where S.ParseOutput == Decimal { self = try strategy.parse(s) }
}
public struct IntegerParseStrategy<Format: NumberStyled>: ParseStrategy where Format.FormatInput: BinaryInteger {
    public var formatStyle: Format
    public var lenient: Bool
    public init(format: Format, lenient: Bool = true) { (formatStyle, self.lenient) = (format, lenient) }
    public func parse(_ s: String) throws -> Format.FormatInput {
        guard let d = formatStyle.how.read(s, lenient: lenient) else { throw unformatted(s, formatStyle.how.text(NumberDigits(123))) }
        guard let v = Format.FormatInput(exactly: d.minus ? d.doubleValue : d.doubleValue) else { throw CocoaError(.formatting, userInfo: [NSDebugDescriptionErrorKey: "Cannot parse \(s). The number does not fall within the valid bounds of the specified output type"]) }
        return d.int64 != 0 && abs(d.doubleValue) < 9e18 ? Format.FormatInput(truncatingIfNeeded: d.int64) : v
    }
}
public struct FloatingPointParseStrategy<Format: NumberStyled>: ParseStrategy where Format.FormatInput: BinaryFloatingPoint {
    public var formatStyle: Format
    public var lenient: Bool
    public init(format: Format, lenient: Bool = true) { (formatStyle, self.lenient) = (format, lenient) }
    public func parse(_ s: String) throws -> Format.FormatInput { guard let d = formatStyle.how.read(s, lenient: lenient) else { throw unformatted(s, formatStyle.how.text(NumberDigits(3.14))) }; return Format.FormatInput(d.doubleValue) }
}
extension BinaryInteger {
    public func formatted() -> String { IntegerFormatStyle<Self>().format(self) }
    public func formatted<S: FormatStyle>(_ s: S) -> S.FormatOutput where S.FormatInput == Self { s.format(self) }
    public func formatted<S: FormatStyle>(_ s: S) -> S.FormatOutput where S.FormatInput: BinaryInteger { s.format(S.FormatInput(self)) }
    public init<S: ParseStrategy>(_ v: S.ParseInput, strategy: S) throws where S.ParseOutput: BinaryInteger { self = Self(try strategy.parse(v)) }
    public init<S: ParseableFormatStyle>(_ v: S.FormatOutput, format: S, lenient: Bool = true) throws where S.FormatInput: BinaryInteger { self = Self(try format.parseStrategy.parse(v)) }
    public init(_ v: String, format: IntegerFormatStyle<Self>, lenient: Bool = true) throws { self = try IntegerParseStrategy(format: format, lenient: lenient).parse(v) }
}
extension BinaryFloatingPoint {
    public func formatted() -> String { FloatingPointFormatStyle<Self>().format(self) }
    public func formatted<S: FormatStyle>(_ s: S) -> S.FormatOutput where S.FormatInput == Self { s.format(self) }
    public func formatted<S: FormatStyle>(_ s: S) -> S.FormatOutput where S.FormatInput: BinaryFloatingPoint { s.format(S.FormatInput(self)) }
    public init<S: ParseStrategy>(_ v: S.ParseInput, strategy: S) throws where S.ParseOutput: BinaryFloatingPoint { self = Self(try strategy.parse(v)) }
    public init<S: ParseableFormatStyle>(_ v: S.FormatOutput, format: S, lenient: Bool = true) throws where S.FormatInput: BinaryFloatingPoint { self = Self(try format.parseStrategy.parse(v)) }
}
extension FormatStyle where Self == IntegerFormatStyle<Int> { public static var number: Self { Self() } }
extension FormatStyle where Self == IntegerFormatStyle<Int>.Percent { public static var percent: Self { Self() } }
extension FormatStyle where Self == IntegerFormatStyle<Int8> { public static var number: Self { Self() } }
extension FormatStyle where Self == IntegerFormatStyle<Int8>.Percent { public static var percent: Self { Self() } }
extension FormatStyle where Self == IntegerFormatStyle<Int16> { public static var number: Self { Self() } }
extension FormatStyle where Self == IntegerFormatStyle<Int16>.Percent { public static var percent: Self { Self() } }
extension FormatStyle where Self == IntegerFormatStyle<Int32> { public static var number: Self { Self() } }
extension FormatStyle where Self == IntegerFormatStyle<Int32>.Percent { public static var percent: Self { Self() } }
extension FormatStyle where Self == IntegerFormatStyle<Int64> { public static var number: Self { Self() } }
extension FormatStyle where Self == IntegerFormatStyle<Int64>.Percent { public static var percent: Self { Self() } }
extension FormatStyle where Self == IntegerFormatStyle<UInt> { public static var number: Self { Self() } }
extension FormatStyle where Self == IntegerFormatStyle<UInt>.Percent { public static var percent: Self { Self() } }
extension FormatStyle where Self == IntegerFormatStyle<UInt8> { public static var number: Self { Self() } }
extension FormatStyle where Self == IntegerFormatStyle<UInt8>.Percent { public static var percent: Self { Self() } }
extension FormatStyle where Self == IntegerFormatStyle<UInt16> { public static var number: Self { Self() } }
extension FormatStyle where Self == IntegerFormatStyle<UInt16>.Percent { public static var percent: Self { Self() } }
extension FormatStyle where Self == IntegerFormatStyle<UInt32> { public static var number: Self { Self() } }
extension FormatStyle where Self == IntegerFormatStyle<UInt32>.Percent { public static var percent: Self { Self() } }
extension FormatStyle where Self == IntegerFormatStyle<UInt64> { public static var number: Self { Self() } }
extension FormatStyle where Self == IntegerFormatStyle<UInt64>.Percent { public static var percent: Self { Self() } }
extension FormatStyle where Self == FloatingPointFormatStyle<Double> { public static var number: Self { Self() } }
extension FormatStyle where Self == FloatingPointFormatStyle<Double>.Percent { public static var percent: Self { Self() } }
extension FormatStyle where Self == FloatingPointFormatStyle<Float> { public static var number: Self { Self() } }
extension FormatStyle where Self == FloatingPointFormatStyle<Float>.Percent { public static var percent: Self { Self() } }
extension FormatStyle where Self == Decimal.FormatStyle { public static var number: Self { Self() } }
extension FormatStyle where Self == Decimal.FormatStyle.Percent { public static var percent: Self { Self() } }
extension FormatStyle where Self == Decimal.FormatStyle.Currency { public static func currency(code: String) -> Self { Self(code: code) } }
extension FormatStyle { public static func currency<V: BinaryInteger>(code: String) -> Self where Self == IntegerFormatStyle<V>.Currency { Self(code: code) }
    public static func currency<V: BinaryFloatingPoint>(code: String) -> Self where Self == FloatingPointFormatStyle<V>.Currency { Self(code: code) } }

// MARK: Lists

extension LocaleData {
    /// Puts a language's words between things: `{0} and {1}`, start, middle and end.
    func joined(_ all: [String], _ key: String) -> String {
        guard all.count > 1 else { return all.first ?? "" }
        let p = list(key)
        func put(_ form: String, _ a: String, _ b: String) -> String {
            guard let i = form.range(of: "{0}"), let j = form.range(of: "{1}") else { return a + b }
            return form[..<i.lowerBound] + a + form[i.upperBound..<j.lowerBound] + b + form[j.upperBound...]
        }
        if all.count == 2 { return put(p[0], all[0], all[1]) }
        var out = all[all.count - 1]
        out = put(p[3], all[all.count - 2], out)
        for i in stride(from: all.count - 3, through: 1, by: -1) { out = put(p[2], all[i], out) }
        return put(p[1], all[0], out)
    }
}
public struct ListFormatStyle<Style: FormatStyle, Base: Sequence>: FormatStyle where Style.FormatInput == Base.Element, Style.FormatOutput == String {
    public enum ListType: Int, Codable, Sendable { case and, or }
    public enum Width: Int, Codable, Sendable { case standard, short, narrow }
    private var member: Style
    public var width = Width.standard, listType = ListType.and, locale = Locale.autoupdatingCurrent
    public init(memberStyle: Style) { member = memberStyle }
    public func format(_ v: Base) -> String { locale.held.joined(v.map(member.format), (listType == .and ? "la" : "lo") + ["w", "s", "n"][width.rawValue]) }
    public func locale(_ l: Locale) -> Self { var s = self; s.locale = l; s.member = member.locale(l); return s }
}
extension ListFormatStyle: Sendable where Style: Sendable {}
extension FormatStyle {
    public static func list<M: FormatStyle, B: Sequence>(memberStyle: M, type: ListFormatStyle<M, B>.ListType, width: ListFormatStyle<M, B>.Width = .standard) -> Self where Self == ListFormatStyle<M, B> { var s = Self(memberStyle: memberStyle); s.listType = type; s.width = width; return s }
    public static func list<B: Sequence>(type: ListFormatStyle<StringStyle, B>.ListType, width: ListFormatStyle<StringStyle, B>.Width = .standard) -> Self where Self == ListFormatStyle<StringStyle, B> { var s = Self(memberStyle: StringStyle()); s.listType = type; s.width = width; return s }
}
extension Sequence {
    public func formatted<S: FormatStyle>(_ s: S) -> S.FormatOutput where S.FormatInput == Self { s.format(self) }
}
extension Sequence where Element == String { public func formatted() -> String { ListFormatStyle<StringStyle, Self>(memberStyle: StringStyle()).format(self) } }
open class ListFormatter: Formatter, @unchecked Sendable {
    open var locale: Locale! = .autoupdatingCurrent
    open var itemFormatter: Formatter?
    open func string(from items: [Any]) -> String? { (locale ?? .current).held.joined(items.map { itemFormatter?.string(for: $0) ?? "\($0)" }, "law") }
    open override func string(for v: Any?) -> String? { (v as? [Any]).flatMap(string(from:)) }
    open class func localizedString(byJoining s: [String]) -> String { Locale.current.held.joined(s, "law") }
}

// MARK: Sizes

/// `kB` in a style and `KB` in a formatter is how Apple has it.
private func size(_ n: Int64, _ l: LocaleData, binary: Bool, units: UInt, zero: Bool, actual: Bool, old: Bool, adaptive: Bool = true, pad: Bool = false, count: Bool = true, unit: Bool = true) -> String {
    let keys = ["byte", "kilobyte", "megabyte", "gigabyte", "terabyte", "petabyte"], base = binary ? 1024.0 : 1000, allowed = (0..<6).filter { units == 0 || units & 1 << UInt($0) != 0 }, ks = allowed.isEmpty ? Array(0..<6) : allowed
    func named(_ s: String, _ u: Int, _ v: Double, _ digits: Int) -> String {
        if !count || !unit { return unit ? (u == 0 ? "bytes" : ["", "KB", "MB", "GB", "TB", "PB"][u]) : s }
        var form = l.form(l.list(u == 0 ? "uwbyte" : "us" + keys[u]), v, digits: digits) ?? "{0} \(keys[u])"
        if old, u == 1 { form = form.replacingOccurrences(of: "kB", with: "KB") }
        return form.replacingOccurrences(of: "{0}", with: s)
    }
    if n == 0, zero, count, unit { return named("Zero", old || ks.contains(1) ? 1 : ks[0], 2, 0) }
    // The largest unit of which there is one, once it is rounded.
    var u = ks[0], v = 0.0, digits = 0
    let m = Double(n.magnitude)
    for k in ks {
        var by = 1.0
        for _ in 0..<k { by *= base }
        (u, v) = (k, m / by)
        digits = k == 0 ? 0 : adaptive ? (k == 1 ? 0 : k == 2 ? 1 : 2) : 2
        var r = NumberDigits(v)
        r.round(fraction: digits, .halfEven)
        if r.decimal.doubleValue < (old && k == 0 || k > 0 ? base : base) - (k == 0 && !binary && !old ? 1 : 0), true { break }
    }
    var d = NumberDigits(v), layout = NumberLayout(), out: [UInt8] = []
    if adaptive { d.round(fraction: digits, .halfEven) } else { d.round(keep: max(3, d.point), .halfEven) }
    d.minus = false
    let s = l.symbols
    (layout.point, layout.group, layout.first, layout.second, layout.leastGrouped) = (s[0], s[1], 3, 3, Int(s[8]) ?? 1)
    if pad { layout.fraction = digits }
    if n < 0 { out += s[4].utf8 }
    layout.put(d, &out)
    let text = named(String(decoding: out, as: UTF8.self), u, d.decimal.doubleValue, d.fraction)
    guard actual, u > 0 else { return text }
    var all: [UInt8] = []
    layout.fraction = 0
    layout.put(NumberDigits(n.magnitude), &all)
    return text + " (" + named((n < 0 ? s[4] : "") + String(decoding: all, as: UTF8.self), 0, Double(n), 0) + ")"
}
public struct ByteCountFormatStyle: FormatStyle, Sendable {
    public enum Style: Int, Codable, Sendable { case file, memory, decimal, binary }
    public struct Units: OptionSet, Codable, Hashable, Sendable {
        public var rawValue: UInt
        public init(rawValue: UInt) { self.rawValue = rawValue }
        public static let bytes = Self(rawValue: 1), kb = Self(rawValue: 2), mb = Self(rawValue: 4), gb = Self(rawValue: 8), tb = Self(rawValue: 16), pb = Self(rawValue: 32), eb = Self(rawValue: 64), zb = Self(rawValue: 128), ybOrHigher = Self(rawValue: 0xff00), all = Self(rawValue: 0xffff), `default` = Self.all
    }
    public var style: Style, allowedUnits: Units, spellsOutZero: Bool, includesActualByteCount: Bool, locale: Locale
    public init(style: Style = .file, allowedUnits: Units = .all, spellsOutZero: Bool = true, includesActualByteCount: Bool = false, locale: Locale = .autoupdatingCurrent) { (self.style, self.allowedUnits, self.spellsOutZero, self.includesActualByteCount, self.locale) = (style, allowedUnits, spellsOutZero, includesActualByteCount, locale) }
    public func locale(_ l: Locale) -> Self { var s = self; s.locale = l; return s }
    public func format(_ v: Int64) -> String { size(v, locale.held, binary: style == .memory || style == .binary, units: allowedUnits.rawValue, zero: spellsOutZero, actual: includesActualByteCount, old: false) }
}
extension FormatStyle where Self == ByteCountFormatStyle { public static func byteCount(style: ByteCountFormatStyle.Style, allowedUnits: ByteCountFormatStyle.Units = .all, spellsOutZero: Bool = true, includesActualByteCount: Bool = false) -> Self { Self(style: style, allowedUnits: allowedUnits, spellsOutZero: spellsOutZero, includesActualByteCount: includesActualByteCount) } }
open class ByteCountFormatter: Formatter, @unchecked Sendable {
    public struct Units: OptionSet, Sendable {
        public let rawValue: UInt
        public init(rawValue: UInt) { self.rawValue = rawValue }
        public static let useBytes = Self(rawValue: 1), useKB = Self(rawValue: 2), useMB = Self(rawValue: 4), useGB = Self(rawValue: 8), useTB = Self(rawValue: 16), usePB = Self(rawValue: 32), useEB = Self(rawValue: 64), useZB = Self(rawValue: 128), useYBOrHigher = Self(rawValue: 0xff00), useAll = Self(rawValue: 0xffff)
    }
    public enum CountStyle: Int, Sendable { case file, memory, decimal, binary }
    open var allowedUnits: Units = []
    open var countStyle = CountStyle.file
    open var allowsNonnumericFormatting = true, includesUnit = true, includesCount = true, includesActualByteCount = false, isAdaptive = true, zeroPadsFractionDigits = false
    open var formattingContext = Context.unknown
    open class func string(fromByteCount n: Int64, countStyle: CountStyle) -> String { let f = ByteCountFormatter(); f.countStyle = countStyle; return f.string(fromByteCount: n) }
    open func string(fromByteCount n: Int64) -> String { size(n, Locale.current.held, binary: countStyle == .memory || countStyle == .binary, units: allowedUnits.rawValue, zero: allowsNonnumericFormatting, actual: includesActualByteCount, old: true, adaptive: isAdaptive, pad: zeroPadsFractionDigits, count: includesCount, unit: includesUnit) }
    open override func string(for v: Any?) -> String? { (v as? NSNumber ?? v.flatMap(boxed) as? NSNumber).map { string(fromByteCount: $0.int64Value) } }
}

// MARK: Lengths of time

extension Duration {
    /// In millionths of a millionth of a second, which is as fine as one gets.
    private static let second: Int128 = 1_000_000_000_000_000_000
    var atoms: Int128 { let c = components; return Int128(c.seconds) * Duration.second + Int128(c.attoseconds) }
    static func rounded(_ v: Int128, to unit: Int128, _ rule: FloatingPointRoundingRule, minus: Bool) -> Int128 {
        let (q, r) = v.quotientAndRemainder(dividingBy: unit)
        if r == 0 { return q }
        switch Rounding(rule) {
        case .ceiling: return minus ? q : q + 1
        case .floor: return minus ? q + 1 : q
        case .down: return q
        case .up: return q + 1
        case .halfUp: return r * 2 >= unit ? q + 1 : q
        case .halfDown: return r * 2 > unit ? q + 1 : q
        case .halfEven: return r * 2 > unit || r * 2 == unit && q % 2 == 1 ? q + 1 : q
        }
    }
    static func number(_ whole: Int128, of parts: Int, _ l: LocaleData, least: Int, fraction: Int, grouping: Bool = true) -> String {
        var d = NumberDigits(Int(whole)), layout = NumberLayout(), out: [UInt8] = []
        if !d.isZero { d.point -= parts }
        let s = l.symbols
        (layout.point, layout.least, layout.fraction) = (s[0], least, fraction)
        if grouping { (layout.group, layout.first, layout.second, layout.leastGrouped) = (s[1], 3, 3, Int(s[8]) ?? 1) }
        layout.put(d, &out)
        return String(decoding: out, as: UTF8.self)
    }
    public struct TimeFormatStyle: Foundation.FormatStyle, Sendable {
        public struct Pattern: Codable, Hashable, Sendable {
            let hours: Bool, seconds: Bool, pad: Int, digits: Int, rule: Int
            private static let rules: [FloatingPointRoundingRule] = [.toNearestOrEven, .toNearestOrAwayFromZero, .up, .down, .towardZero, .awayFromZero]
            var rounding: FloatingPointRoundingRule { Pattern.rules[rule] }
            private static func of(_ h: Bool, _ s: Bool, _ p: Int, _ d: Int, _ r: FloatingPointRoundingRule) -> Self { Self(hours: h, seconds: s, pad: max(1, p), digits: d, rule: rules.firstIndex(of: r) ?? 0) }
            public static var hourMinute: Self { of(true, false, 1, 0, .toNearestOrEven) }
            public static var hourMinuteSecond: Self { of(true, true, 1, 0, .toNearestOrEven) }
            public static var minuteSecond: Self { of(false, true, 1, 0, .toNearestOrEven) }
            public static func hourMinute(padHourToLength n: Int, roundSeconds: FloatingPointRoundingRule = .toNearestOrEven) -> Self { of(true, false, n, 0, roundSeconds) }
            public static func hourMinuteSecond(padHourToLength n: Int, fractionalSecondsLength: Int = 0, roundFractionalSeconds: FloatingPointRoundingRule = .toNearestOrEven) -> Self { of(true, true, n, fractionalSecondsLength, roundFractionalSeconds) }
            public static func minuteSecond(padMinuteToLength n: Int, fractionalSecondsLength: Int = 0, roundFractionalSeconds: FloatingPointRoundingRule = .toNearestOrEven) -> Self { of(false, true, n, fractionalSecondsLength, roundFractionalSeconds) }
        }
        public var pattern: Pattern, locale: Locale, grouping = NumberFormatStyleConfiguration.Grouping.automatic
        public init(pattern: Pattern, locale: Locale = .autoupdatingCurrent) { (self.pattern, self.locale) = (pattern, locale) }
        public func locale(_ l: Locale) -> Self { var s = self; s.locale = l; return s }
        public func grouping(_ g: NumberFormatStyleConfiguration.Grouping) -> Self { var s = self; s.grouping = g; return s }
        public func format(_ v: Duration) -> String {
            let p = pattern, all = v.atoms, minus = all < 0, l = locale.held
            var parts: Int128 = 1
            for _ in 0..<p.digits { parts *= 10 }
            var out = minus ? l.symbols[4] : ""
            guard p.seconds else {
                let m = Duration.rounded(minus ? -all : all, to: Duration.second * 60, p.rounding, minus: minus)
                return out + Duration.number(m / 60, of: 0, l, least: p.pad, fraction: 0, grouping: grouping.on) + ":" + Duration.number(m % 60, of: 0, l, least: 2, fraction: 0)
            }
            let t = Duration.rounded(minus ? -all : all, to: Duration.second / parts, p.rounding, minus: minus), s = t / parts
            out += Duration.number(p.hours ? s / 3600 : s / 60, of: 0, l, least: p.pad, fraction: 0, grouping: grouping.on)
            if p.hours { out += ":" + Duration.number(s / 60 % 60, of: 0, l, least: 2, fraction: 0) }
            return out + ":" + Duration.number(t % (60 * parts), of: p.digits, l, least: 2, fraction: p.digits)
        }
    }
    public struct UnitsFormatStyle: Foundation.FormatStyle, Sendable {
        public struct Unit: Codable, Hashable, Sendable {
            let at: Int
            public static var weeks: Self { Self(at: 0) }
            public static var days: Self { Self(at: 1) }
            public static var hours: Self { Self(at: 2) }
            public static var minutes: Self { Self(at: 3) }
            public static var seconds: Self { Self(at: 4) }
            public static var milliseconds: Self { Self(at: 5) }
            public static var microseconds: Self { Self(at: 6) }
            public static var nanoseconds: Self { Self(at: 7) }
            static let names = ["week", "day", "hour", "minute", "second", "millisecond", "microsecond", "nanosecond"]
            var size: Int128 { switch at { case 0: return Duration.second * 604800; case 1: return Duration.second * 86400; case 2: return Duration.second * 3600; case 3: return Duration.second * 60; case 4: return Duration.second; case 5: return Duration.second / 1000; case 6: return Duration.second / 1_000_000; default: return Duration.second / 1_000_000_000 } }
        }
        public struct UnitWidth: Codable, Hashable, Sendable {
            let how: Int
            public static var wide: Self { Self(how: 0) }
            public static var abbreviated: Self { Self(how: 1) }
            public static var condensedAbbreviated: Self { Self(how: 2) }
            public static var narrow: Self { Self(how: 3) }
        }
        public struct ZeroValueUnitsDisplayStrategy: Codable, Hashable, Sendable {
            var length: Int
            public static var hide: Self { Self(length: 0) }
            public static func show(length: Int) -> Self { Self(length: length) }
        }
        public struct FractionalPartDisplayStrategy: Codable, Hashable, Sendable {
            public var minimumLength: Int, maximumLength: Int, roundingRule: FloatingPointRoundingRule, roundingIncrement: Double?
            public init(lengthLimits: some RangeExpression<Int>, roundingRule: FloatingPointRoundingRule = .toNearestOrEven, roundingIncrement: Double? = nil) { let r = lengthLimits.relative(to: 0..<Int.max); (minimumLength, maximumLength, self.roundingRule, self.roundingIncrement) = (r.lowerBound, min(18, r.upperBound - 1), roundingRule, roundingIncrement) }
            public static var hide: Self { hide() }
            public static func hide(rounded: FloatingPointRoundingRule = .toNearestOrEven) -> Self { Self(lengthLimits: 0...0, roundingRule: rounded) }
            public static func show(length: Int, rounded: FloatingPointRoundingRule = .toNearestOrEven, increment: Double? = nil) -> Self { Self(lengthLimits: length...length, roundingRule: rounded, roundingIncrement: increment) }
        }
        public var allowedUnits: Set<Unit>, unitWidth: UnitWidth, maximumUnitCount: Int?, zeroValueUnitsDisplay: ZeroValueUnitsDisplayStrategy, valueLengthLimits: Range<Int>?, fractionalPartDisplay: FractionalPartDisplayStrategy, locale = Locale.autoupdatingCurrent
        public init(allowedUnits: Set<Unit>, width: UnitWidth, maximumUnitCount: Int? = nil, zeroValueUnits: ZeroValueUnitsDisplayStrategy = .hide, valueLength: Int? = nil, fractionalPart: FractionalPartDisplayStrategy = .hide) {
            (self.allowedUnits, unitWidth, self.maximumUnitCount, zeroValueUnitsDisplay, valueLengthLimits, fractionalPartDisplay) = (allowedUnits, width, maximumUnitCount, zeroValueUnits, valueLength.map { $0..<$0 + 1 }, fractionalPart)
        }
        public init<R: RangeExpression>(allowedUnits: Set<Unit>, width: UnitWidth, maximumUnitCount: Int? = nil, zeroValueUnits: ZeroValueUnitsDisplayStrategy = .hide, valueLengthLimits: R, fractionalPart: FractionalPartDisplayStrategy = .hide) where R.Bound == Int {
            self.init(allowedUnits: allowedUnits, width: width, maximumUnitCount: maximumUnitCount, zeroValueUnits: zeroValueUnits, fractionalPart: fractionalPart)
            self.valueLengthLimits = valueLengthLimits.relative(to: 0..<Int.max)
        }
        public func locale(_ l: Locale) -> Self { var s = self; s.locale = l; return s }
        public func format(_ v: Duration) -> String {
            var units = allowedUnits.sorted { $0.at < $1.at }
            guard !units.isEmpty else { return "" }
            let atoms = v.atoms, minus = atoms < 0, all = minus ? -atoms : atoms, l = locale.held, show = zeroValueUnitsDisplay.length > 0
            var values: [Int128] = [], parts: Int128 = 1
            let digits = fractionalPartDisplay.maximumLength
            for _ in 0..<digits { parts *= 10 }
            // The last one is rounded, and may so make one more of those before it.
            func split(_ units: [Unit]) -> [Int128] {
                let last = units.last!
                var step = last.size / parts
                if let i = fractionalPartDisplay.roundingIncrement, i > 0 { step = Int128(Double(last.size) * i) }
                var left = Duration.rounded(all, to: max(step, 1), fractionalPartDisplay.roundingRule, minus: minus) * max(step, 1), out: [Int128] = []
                for u in units.dropLast() { out.append(left / u.size); left %= u.size }
                return out + [left * parts / last.size]
            }
            values = split(units)
            if let most = maximumUnitCount, most > 0 {
                while true {
                    let from = show ? 0 : values.firstIndex { $0 != 0 } ?? units.count - 1
                    let kept = Array(units[from..<min(units.count, from + most)])
                    let again = split(kept)
                    // Rounding may have filled a larger unit, which then is the first.
                    if from > 0, let f = again.first, f * kept[0].size >= units[from - 1].size * (kept.count == 1 ? parts : 1) { values = split(Array(units[(from - 1)..<min(units.count, from - 1 + most)])); units = Array(units[(from - 1)..<min(units.count, from - 1 + most)]); break }
                    (units, values) = (kept, again)
                    break
                }
            }
            let key = ["uw", "us", "us", "un"][unitWidth.how]
            var out: [String] = []
            let last = units.count - 1
            for (i, u) in units.enumerated() {
                let n = values[i], isLast = i == last
                if n == 0, !show, !(isLast && out.isEmpty) { continue }
                let fraction = isLast ? fractionalPartDisplay.minimumLength : 0, of = isLast ? digits : 0
                let text = Duration.number(n, of: of, l, least: max(1, n == 0 && show ? zeroValueUnitsDisplay.length : valueLengthLimits?.lowerBound ?? (show ? zeroValueUnitsDisplay.length : 1)), fraction: fraction)
                let value = Double(n) / (isLast ? Double(parts) : 1), form = l.form(l.list(key + Unit.names[u.at]), value, digits: fraction) ?? "{0}"
                out.append(form.replacingOccurrences(of: "{0}", with: (minus && out.isEmpty ? l.symbols[4] : "") + text))
            }
            return unitWidth.how == 2 ? out.joined(separator: " ") : l.joined(out, ["luw", "lus", "lus", "lun"][unitWidth.how])
        }
    }
    public func formatted() -> String { TimeFormatStyle(pattern: .hourMinuteSecond).format(self) }
    public func formatted<S: Foundation.FormatStyle>(_ s: S) -> S.FormatOutput where S.FormatInput == Duration { s.format(self) }
}
extension FloatingPointRoundingRule: Codable {
    private static let all: [FloatingPointRoundingRule] = [.toNearestOrAwayFromZero, .toNearestOrEven, .up, .down, .towardZero, .awayFromZero]
    public init(from d: any Decoder) throws { self = FloatingPointRoundingRule.all[min(5, max(0, try d.singleValueContainer().decode(Int.self)))] }
    public func encode(to e: any Encoder) throws { var c = e.singleValueContainer(); try c.encode(FloatingPointRoundingRule.all.firstIndex(of: self) ?? 1) }
}
extension FormatStyle where Self == Duration.TimeFormatStyle { public static func time(pattern: Duration.TimeFormatStyle.Pattern) -> Self { Self(pattern: pattern) } }
extension FormatStyle where Self == Duration.UnitsFormatStyle {
    public static func units(allowed: Set<Duration.UnitsFormatStyle.Unit> = [.hours, .minutes, .seconds], width: Duration.UnitsFormatStyle.UnitWidth = .abbreviated, maximumUnitCount: Int? = nil, zeroValueUnits: Duration.UnitsFormatStyle.ZeroValueUnitsDisplayStrategy = .hide, valueLength: Int? = nil, fractionalPart: Duration.UnitsFormatStyle.FractionalPartDisplayStrategy = .hide) -> Self { Self(allowedUnits: allowed, width: width, maximumUnitCount: maximumUnitCount, zeroValueUnits: zeroValueUnits, valueLength: valueLength, fractionalPart: fractionalPart) }
}
