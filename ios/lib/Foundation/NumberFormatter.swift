open class NumberFormatter: Formatter, @unchecked Sendable {
    @_foreign("NSNumberFormatterStyle") public enum Style: UInt, Sendable { case none, decimal, currency, percent, scientific, spellOut, ordinal, currencyISOCode = 8, currencyPlural, currencyAccounting }
    @_foreign("NSNumberFormatterBehavior") public enum Behavior: UInt, Sendable { case `default` = 0, behavior10_4 = 1040 }
    @_foreign("NSNumberFormatterPadPosition") public enum PadPosition: UInt, Sendable { case beforePrefix, afterPrefix, beforeSuffix, afterSuffix }
    @_foreign("NSNumberFormatterRoundingMode") public enum RoundingMode: UInt, Sendable { case ceiling, floor, down, up, halfEven, halfDown, halfUp }

    /// What was said over what the style has.
    private struct Said {
        var least, most, leastFraction, mostFraction, leastSignificant, mostSignificant, first, second: Int?
        var usesGroups, usesSignificant: Bool?
        var texts: [String: String] = [:]
        var positive, negative: String?
        var step: NSNumber?, times: NSNumber?
        /// Said as one text for all, in which nothing has no sign.
        var whole = false
    }
    private var said = Said()
    private var ownLocale: Locale?
    public override init() { super.init() }
    public required init?(coder: NSCoder) { super.init(coder: coder) }

    /// What was said of it stays when the style is another.
    open var numberStyle = Style.none { didSet { made = nil; grown = said.usesGroups == true } }
    /// Groups were asked for where the style has none.
    private var grown = false
    open var locale: Locale! { get { ownLocale ?? .current } set { ownLocale = newValue; made = nil } }
    open var formatterBehavior = Behavior.behavior10_4
    open var generatesDecimalNumbers = false
    open var allowsFloats = true
    open var isLenient = false
    open var isPartialStringValidationEnabled = false
    open var alwaysShowsDecimalSeparator = false
    open var formattingContext = Context.unknown
    open var minimum: NSNumber?
    open var maximum: NSNumber?
    open var roundingMode = RoundingMode.halfEven
    open var formatWidth = -1
    open var paddingCharacter: String! { get { padding ?? (silent ? nil : " ") } set { padding = newValue } }
    private var padding: String?
    open var paddingPosition = PadPosition.beforePrefix
    open var nilSymbol = ""
    open var zeroSymbol: String?
    open class func defaultFormatterBehavior() -> Behavior { .behavior10_4 }
    /// Both are the one that there is on a phone.
    open class func setDefaultFormatterBehavior(_ b: Behavior) {}
    open var textAttributesForNegativeValues, textAttributesForPositiveValues, textAttributesForZero, textAttributesForNil, textAttributesForNotANumber, textAttributesForPositiveInfinity, textAttributesForNegativeInfinity: [String: Any]?
    /// How many digits stand before the first group at least, `1000` and `10.000` where it is two: what the language has, if nothing is said
    open var minimumGroupingDigits: Int { get { leastGrouped ?? Int(locale.held.symbols[8]) ?? 1 } set { leastGrouped = newValue } }
    private var leastGrouped: Int?
    /// The number with what its kind looks like
    open override func attributedString(for v: Any, withDefaultAttributes a: [NSAttributedString.Key: Any]? = nil) -> NSAttributedString? {
        let n = v as? NSNumber ?? boxed(v) as? NSNumber, x = n?.doubleValue
        let own = v is NSNull ? textAttributesForNil : x.flatMap { $0.isNaN ? textAttributesForNotANumber : $0.isInfinite ? $0 > 0 ? textAttributesForPositiveInfinity : textAttributesForNegativeInfinity : $0 == 0 ? textAttributesForZero : $0 > 0 ? textAttributesForPositiveValues : textAttributesForNegativeValues }
        guard let s = v is NSNull ? nilSymbol : string(for: v) else { return nil }
        return NSAttributedString(string: s, attributes: (a ?? [:]).merging((own ?? [:]).map { (NSAttributedString.Key($0), $1) }) { $1 })
    }

    // MARK: What the style says

    private var made: NumberPattern?
    private var pattern: NumberPattern {
        if let made { return made }
        let s = locale.held.symbols
        var p: NumberPattern
        switch numberStyle {
        case .none, .spellOut, .ordinal: p = NumberPattern("0")
            if numberStyle == .ordinal { p.first = 3; p.second = 3 }
        case .decimal: p = NumberPattern(s[9])
        case .percent: p = NumberPattern(s[10])
        case .scientific:
            // `[#E0]` in some languages of India; in a few nothing is said of powers, and there are none.
            let own = (locale.held.numbering == "latn" ? nil : locale.held.find("nx:" + locale.held.numbering)) ?? locale.held.list("nx"), way = own.count > 2 ? own[2] : "#E0"
            p = NumberPattern(locale.held.variant == "POSIX" ? "0.000000E+000" : way.contains("E") ? way.replacingOccurrences(of: "#E0", with: "0.################E0") : "0")
        case .currency: p = NumberPattern(s[11])
        case .currencyISOCode: p = NumberPattern(s[11].replacingOccurrences(of: "¤", with: "¤¤"))
        case .currencyAccounting: p = NumberPattern(s[12])
        case .currencyPlural: p = NumberPattern(s[9])
        }
        if let positive = said.positive {
            p = NumberPattern(positive + (said.negative.map { ";" + $0 } ?? ""))
            if p.whole == 0 { p.whole = 1 }
        } else if let negative = said.negative {
            let n = NumberPattern("#;" + negative)
            (p.minusPrefix, p.minusSuffix) = (n.minusPrefix, n.minusSuffix)
        }
        if said.positive == nil, isMoney { let n = locale.held.fractions(numberStyle == .currencyPlural ? locale.held.money ?? "XXX" : currencyCode); (p.least, p.most) = (n, n) }
        made = p
        return p
    }
    /// Of a style that writes the name of the money, nothing is said but what was set; the one that writes for it knows.
    private var silent: Bool { numberStyle == .currencyPlural && !writes }
    private var writes = false
    private var writer: NumberFormatter { let f = copy() as! NumberFormatter; f.writes = true; return f }
    private var isMoney: Bool { switch numberStyle { case .currency, .currencyISOCode, .currencyPlural, .currencyAccounting: return true; default: return false } }
    private func text(_ k: String, _ i: Int) -> String? { said.texts[k] ?? (silent ? nil : locale.held.symbols[i]) }

    open var minimumIntegerDigits: Int { get { said.least ?? pattern.whole } set { said.least = max(newValue, 0); if let m = said.most, m < newValue { said.most = newValue } } }
    open var maximumIntegerDigits: Int { get { said.most ?? (pattern.exponent != nil ? 1 : numberStyle == .none && said.positive == nil ? 42 : 2_000_000_000) } set { said.most = max(newValue, 0); if minimumIntegerDigits > newValue { said.least = newValue } } }
    open var minimumFractionDigits: Int { get { said.leastFraction ?? (silent ? 0 : min(pattern.least, said.mostFraction ?? .max)) } set { said.leastFraction = max(newValue, 0); if let m = said.mostFraction, m < newValue { said.mostFraction = newValue } } }
    open var maximumFractionDigits: Int { get { said.mostFraction ?? (silent ? 0 : max(numberStyle == .scientific && said.positive == nil && pattern.least == 0 ? 0 : pattern.most, said.leastFraction ?? 0)) } set { said.mostFraction = max(newValue, 0); if let m = said.leastFraction, m > newValue { said.leastFraction = newValue } } }
    open var usesSignificantDigits: Bool { get { said.usesSignificant ?? (pattern.significant != nil) } set { said.usesSignificant = newValue } }
    open var minimumSignificantDigits: Int { get { said.leastSignificant ?? pattern.significant?.0 ?? (usesSignificantDigits ? 1 : -1) } set { said.leastSignificant = newValue; said.usesSignificant = true; if maximumSignificantDigits < newValue { said.mostSignificant = newValue } } }
    open var maximumSignificantDigits: Int { get { said.mostSignificant ?? pattern.significant?.1 ?? (usesSignificantDigits ? 6 : -1) } set { said.mostSignificant = newValue; said.usesSignificant = true; if minimumSignificantDigits > newValue { said.leastSignificant = newValue } } }
    open var usesGroupingSeparator: Bool { get { said.usesGroups ?? (!silent && pattern.first > 0) } set { if newValue, groupingSize == 0 { grown = true }; said.usesGroups = newValue } }
    open var hasThousandSeparators: Bool { get { usesGroupingSeparator } set { usesGroupingSeparator = newValue } }
    open var groupingSize: Int { get { said.first ?? (silent ? 0 : pattern.first == 0 && grown ? 3 : pattern.first) } set { said.first = newValue } }
    open var secondaryGroupingSize: Int { get { said.second ?? (silent ? 0 : pattern.second == pattern.first ? 0 : pattern.second) } set { said.second = newValue } }
    open var multiplier: NSNumber? { get { said.times ?? ((said.positive?.contains("%") ?? (numberStyle == .percent)) ? 100 : nil) } set { said.times = newValue } }
    open var roundingIncrement: NSNumber! { get { said.step ?? 0 } set { said.step = newValue } }

    open var decimalSeparator: String! { get { text("point", 0) } set { said.texts["point"] = newValue } }
    open var groupingSeparator: String! { get { text("group", 1) } set { said.texts["group"] = newValue } }
    open var thousandSeparator: String! { get { groupingSeparator } set { groupingSeparator = newValue } }
    open var currencyDecimalSeparator: String! { get { said.texts["cpoint"] ?? (silent ? nil : locale.held.moneySigns(currencyCode).point) } set { said.texts["cpoint"] = newValue } }
    open var currencyGroupingSeparator: String! { get { said.texts["cgroup"] ?? (silent ? nil : locale.held.moneySigns(currencyCode).group) } set { said.texts["cgroup"] = newValue } }
    open var percentSymbol: String! { get { text("percent", 2) } set { said.texts["percent"] = newValue } }
    open var perMillSymbol: String! { get { said.texts["mille"] ?? (silent ? nil : "‰") } set { said.texts["mille"] = newValue } }
    open var plusSign: String! { get { text("plus", 3) } set { said.texts["plus"] = newValue } }
    open var minusSign: String! { get { text("minus", 4) } set { said.texts["minus"] = newValue } }
    open var exponentSymbol: String! { get { text("e", 5) } set { said.texts["e"] = newValue } }
    open var positiveInfinitySymbol: String { get { said.texts["+inf"] ?? "+∞" } set { said.texts["+inf"] = newValue } }
    open var negativeInfinitySymbol: String { get { said.texts["-inf"] ?? "-∞" } set { said.texts["-inf"] = newValue } }
    open var notANumberSymbol: String! { get { text("nan", 7) } set { said.texts["nan"] = newValue } }
    open var currencyCode: String! { get { said.texts["code"] ?? (silent ? nil : locale.held.money ?? "XXX") } set { said.texts["code"] = newValue; made = nil } }
    open var internationalCurrencySymbol: String! { get { said.texts["icode"] ?? currencyCode } set { said.texts["icode"] = newValue } }
    open var currencySymbol: String! { get { said.texts["money"] ?? (silent ? nil : locale.held.currency(currencyCode).symbol) } set { said.texts["money"] = newValue } }

    private func whole(_ s: String) -> String { let s = s.replacingOccurrences(of: "¤¤", with: "¤"); return locale.held.around(s, "", [], money: numberStyle == .currencyISOCode ? currencyCode : currencySymbol, percent: percentSymbol, minus: minusSign, plus: plusSign, touching: false) }
    open var positivePrefix: String! { get { said.texts["pp"] ?? (silent ? nil : whole(pattern.prefix)) } set { said.texts["pp"] = newValue } }
    open var positiveSuffix: String! { get { said.texts["ps"] ?? (silent ? nil : whole(pattern.suffix)) } set { said.texts["ps"] = newValue } }
    open var negativePrefix: String! { get { said.texts["np"] ?? (silent ? nil : whole(pattern.minusPrefix ?? "-" + pattern.prefix)) } set { said.texts["np"] = newValue } }
    open var negativeSuffix: String! { get { said.texts["ns"] ?? (silent ? nil : whole(pattern.minusSuffix ?? pattern.suffix)) } set { said.texts["ns"] = newValue } }

    private func said(_ p: NumberPattern) -> String {
        if said.positive == nil, numberStyle == .scientific, maximumFractionDigits == 0 { return p.exponent == nil ? "0" : "#E" + (p.plusExponent ? "+" : "") + String(repeating: "0", count: p.exponent!) }
        let first = usesGroupingSeparator ? groupingSize : 0, second = secondaryGroupingSize == 0 ? first : secondaryGroupingSize, plain = said.positive == nil && numberStyle == .none
        var s = "", whole = Array(repeating: Character("#"), count: max(first > 0 ? first + (second == first ? 0 : second) + 1 : 0, minimumIntegerDigits, plain ? maximumIntegerDigits : 1))
        for i in 0..<minimumIntegerDigits { whole[whole.count - 1 - i] = "0" }
        for (i, c) in whole.enumerated() { let left = whole.count - i; if first > 0, i > 0, left >= first, left == first || left == first + second && second != first { s += "," }; s.append(c) }
        if maximumFractionDigits > 0 { s += "." + String(repeating: "0", count: minimumFractionDigits) + String(repeating: "#", count: maximumFractionDigits - minimumFractionDigits) }
        if let e = p.exponent { s += "E" + String(repeating: "0", count: e) }
        return s
    }
    /// A text in a pattern, where some letters say something else.
    private func quoted(_ s: String) -> String {
        s.map { "+-#@.,;%‰¤E*0123456789".contains($0) ? "'\($0)'" : $0 == "'" ? "''" : String($0) }.joined().replacingOccurrences(of: "''", with: s.contains("'") ? "''" : "")
    }
    open var positiveFormat: String! { get { said.positive ?? (silent ? nil : (said.texts["pp"].map(quoted) ?? pattern.prefix) + said(pattern) + (said.texts["ps"].map(quoted) ?? pattern.suffix)) } set { said.positive = newValue; made = nil; said.leastFraction = nil; said.mostFraction = nil; said.least = nil; said.most = nil; said.usesGroups = nil; said.first = nil; grown = false } }
    open var negativeFormat: String! { get { said.negative ?? (silent ? nil : (said.texts["np"].map(quoted) ?? pattern.minusPrefix ?? (["pp", "ps", "ns"].contains { said.texts[$0] != nil } ? "-" : "") + pattern.prefix) + said(pattern) + (said.texts["ns"].map(quoted) ?? pattern.minusSuffix ?? pattern.suffix)) } set { said.negative = newValue; made = nil } }
    open var format: String {
        get { [positiveFormat, zeroSymbol ?? positiveFormat, negativeFormat].map { $0 ?? "" }.joined(separator: ";") }
        set { said.whole = true; let p = newValue.split(separator: ";", omittingEmptySubsequences: false).map(String.init); positiveFormat = p[0]; if p.count == 2 { negativeFormat = p[1] } else if p.count > 2 { negativeFormat = p[2] } }
    }

    // MARK: Writing

    open class func localizedString(from n: NSNumber, number style: Style) -> String { let f = NumberFormatter(); f.numberStyle = style; return f.string(from: n) ?? "" }
    open override func getObjectValue(_ out: AutoreleasingUnsafeMutablePointer<AnyObject?>?, for s: String, errorDescription: AutoreleasingUnsafeMutablePointer<NSString?>?) -> Bool {
        if s.isEmpty { out?.pointee = nil; return true }
        if let n = number(from: s) { out?.pointee = n; return true }
        let (low, high) = (minimum, maximum)
        (minimum, maximum) = (nil, nil)
        defer { (minimum, maximum) = (low, high) }
        guard low != nil || high != nil, let n = number(from: s) else { return refuse(s, errorDescription) }
        errorDescription?.pointee = "The value \(n) is too \(low.map { n.compare($0) == .orderedAscending } ?? false ? "small" : "large")." as NSString
        return false
    }
    /// What of a text there is a number in, which is said back
    open func getObjectValue(_ out: AutoreleasingUnsafeMutablePointer<AnyObject?>?, for s: String, range: UnsafeMutablePointer<NSRange>?) throws {
        let all = s as NSString, part = range.map { all.substring(with: $0.pointee) } ?? s
        var end = part.endIndex
        while true {
            if let n = number(from: String(part[..<end])) { out?.pointee = n; 
                // Room behind it isn't a part of it, and that before it is.
                while end > part.startIndex, part[part.index(before: end)].isWhitespace { end = part.index(before: end) }
                range?.pointee.length = part[..<end].utf16.count
                return
            }
            guard end > part.startIndex else { throw CocoaError(.formatting, userInfo: [NSLocalizedDescriptionKey: "The value “\(s)” is invalid."]) }
            end = part.index(before: end)
        }
    }
    open override func string(for v: Any?) -> String? { (v as? NSNumber ?? v.flatMap(boxed) as? NSNumber).flatMap(string(from:)) }
    /// Measures have all the digits that tell a number from its neighbours, and not 15 at most.
    var exact = false
    open func string(from n: NSNumber) -> String? {
        if silent { return writer.string(from: n) }
        var d = NumberDigits(n)
        let l = locale.held
        if d.kind == .nan { return notANumberSymbol }
        if d.kind == .infinite { return said.texts[d.minus ? "-inf" : "+inf"] ?? (d.minus ? "-" : "+") + l.symbols[6] }
        if numberStyle == .spellOut { return n.isReal || n.isDecimal ? l.inWords(n.doubleValue) : l.inWords(n.intValue) }
        if d.isZero, let zeroSymbol { return zeroSymbol }
        if let m = multiplier { d.scale(m.decimalValue) }
        let p = pattern, how = Rounding(roundingMode)
        if d.isZero, said.whole { d.minus = false }
        var layout = NumberLayout(), out: [UInt8] = []
        layout.least = minimumIntegerDigits
        layout.point = isMoney ? currencyDecimalSeparator : decimalSeparator
        layout.always = alwaysShowsDecimalSeparator
        layout.digits = l.digits
        if usesGroupingSeparator { (layout.first, layout.group) = (groupingSize, isMoney ? currencyGroupingSeparator : groupingSeparator); layout.second = secondaryGroupingSize == 0 ? groupingSize : secondaryGroupingSize; layout.leastGrouped = minimumGroupingDigits }
        if let e = p.exponent {
            // One digit before the point, or as many as were asked for.
            let least = max(minimumIntegerDigits, 1), every = max(p.wholeMost, least)
            var wide = least
            // `##0.#E0`: the power is one that 3 goes into.
            func widen() { if every > least, !d.isZero { let e = d.point - 1; wide = e - (e >= 0 ? e / every : -((every - 1 - e) / every)) * every + 1 } }
            widen()
            // What is asked for after the point is counted in all of the digits.
            d.round(keep: usesSignificantDigits ? maximumSignificantDigits : least + (said.mostFraction ?? p.most), how)
            widen()
            let power = d.isZero ? 0 : d.point - wide
            d.point = d.isZero ? 0 : wide
            layout.fraction = usesSignificantDigits ? max(0, minimumSignificantDigits - wide) : minimumFractionDigits
            layout.first = 0
            layout.put(d, &out)
            out += exponentSymbol.utf8
            if power < 0 { out += minusSign.utf8 } else if p.plusExponent { out += plusSign.utf8 }
            let s = String(abs(power))
            out += l.ownDigits([UInt8](repeating: 48, count: max(0, e - s.utf8.count)) + Array(s.utf8))
        } else {
            if let step = said.step ?? p.step.map(NSDecimalNumber.init(decimal:)), step.decimalValue != 0 { d.round(step: step.decimalValue, how) }
            if usesSignificantDigits {
                d.round(keep: maximumSignificantDigits, how)
                layout.fraction = max(0, minimumSignificantDigits - (d.isZero ? 1 : d.point))
            } else if numberStyle == .ordinal { d.round(fraction: 0, how)
            } else { d.round(fraction: maximumFractionDigits, how); layout.fraction = minimumFractionDigits; if n.isReal, !exact { d.round(keep: 15, .halfEven) } }
            layout.mostWhole = said.most
            if layout.least == 0, d.point <= 0, d.digits.isEmpty && layout.fraction == 0 { layout.least = 1 }
            layout.put(d, &out)
        }
        if numberStyle == .currencyPlural {
            // It is the money of the place that is named, whatever was set.
            let own = l.money ?? "XXX", v = max(d.fraction, layout.fraction), name = l.currency(own).plural.split(separator: ";").map(String.init)
            let s = (d.minus ? minusSign : "") + String(decoding: out, as: UTF8.self)
            return (l.form(l.list("cp"), abs(n.doubleValue), digits: v) ?? "{0} {1}").drop { $0 != "{" }.replacingOccurrences(of: "}{", with: "}\u{a0}{").replacingOccurrences(of: "{0}", with: s).replacingOccurrences(of: "{1}", with: l.form(name, abs(n.doubleValue), digits: v) ?? own)
        }
        if numberStyle == .ordinal { return l.inRow(n.doubleValue) }
        let minus = d.minus
        var before = minus ? p.minusPrefix ?? "-" + p.prefix : p.prefix, after = minus ? p.minusSuffix ?? p.suffix : p.suffix
        if before.contains("¤¤") { before = before.replacingOccurrences(of: "¤¤", with: "¤") }
        if after.contains("¤¤") { after = after.replacingOccurrences(of: "¤¤", with: "¤") }
        let money = !before.contains("¤") && !after.contains("¤") ? "" : numberStyle == .currencyISOCode || (said.positive?.contains("¤¤") ?? false) ? currencyCode! : currencySymbol!
        // What is said in full is itself; the rest is the pattern's.
        let own = (said.texts[minus ? "np" : "pp"], said.texts[minus ? "ns" : "ps"])
        var s = l.around(own.0 == nil ? before : "", own.1 == nil ? after : "", out, money: money, percent: percentSymbol, minus: minusSign, plus: plusSign)
        if let a = own.0 { s = a + s }
        if let a = own.1 { s += a }
        let missing = formatWidth - s.count
        guard missing > 0, let pad = paddingCharacter, !pad.isEmpty else { return s }
        let fill = String(repeating: pad, count: missing)
        switch paddingPosition {
        case .beforePrefix: return fill + s
        case .afterSuffix: return s + fill
        case .afterPrefix: let k = (minus ? negativePrefix : positivePrefix)!.count; return s.prefix(k) + fill + s.dropFirst(k)
        case .beforeSuffix: let k = (minus ? negativeSuffix : positiveSuffix)!.count; return s.dropLast(k) + fill + s.suffix(k)
        }
    }
    // MARK: Reading

    open func number(from s: String) -> NSNumber? {
        if silent { return writer.number(from: s) }
        // Only with its sign is what has no end a number, whatever the style.
        let plain = s.trimmingCharacters(in: .whitespaces)
        if plain == positiveInfinitySymbol || plain == "+∞" { return NSNumber(value: Double.infinity) }
        if plain == negativeInfinitySymbol || plain == "-∞" { return NSNumber(value: -Double.infinity) }
        var r = NumberReader(locale.held.symbols)
        let p = pattern
        r.lenient = isLenient
        (r.point, r.group) = isMoney ? (currencyDecimalSeparator, currencyGroupingSeparator) : (decimalSeparator, groupingSeparator)
        (r.minus, r.plus, r.percent, r.exponent) = (minusSign, plusSign, percentSymbol, exponentSymbol)
        r.first = usesGroupingSeparator ? groupingSize : 0
        r.second = secondaryGroupingSize == 0 ? r.first : secondaryGroupingSize
        if isMoney || p.prefix.contains("¤") || p.suffix.contains("¤") { r.money = [currencySymbol, currencyCode] }
        (r.before, r.after) = (said.texts["pp"] ?? p.prefix, said.texts["ps"] ?? p.suffix)
        (r.minusBefore, r.minusAfter) = (said.texts["np"] ?? p.minusPrefix ?? "-" + p.prefix, said.texts["ns"] ?? p.minusSuffix ?? p.suffix)
        if numberStyle == .currencyPlural {
            (r.after, r.minusAfter) = (" ¤", " ¤")
            let own = locale.held.money ?? "XXX"
            r.money = [own]
            for one in locale.held.currency(own).plural.split(separator: ";") { r.money.append(String(one.drop { $0 != "~" }.dropFirst())) }
            if isLenient { r.money.append(currencySymbol) }
        }
        if numberStyle == .ordinal {
            // `2nd`, with nothing else: what comes after the digits is what is written after them.
            guard locale.held.language ?? "en" == "en" else { unready("reading ordinal numbers in \(locale.identifier)") }
            let digits = s.prefix { $0 >= "0" && $0 <= "9" }
            guard let n = Int(digits), ["st", "nd", "rd", "th"].contains(s.dropFirst(digits.count)) else { return nil }
            return NSNumber(value: n)
        }
        func whole(_ f: (value: NumberReader.Value, minus: Bool, end: Int, count: Int)?) -> (NumberReader.Value, Bool, Bool)? {
            guard let f, case .digits = f.value else { return nil }
            return f.end == f.count ? (f.value, f.minus, false) : s.unicodeScalars.suffix(f.count - f.end).allSatisfy { $0 == " " || $0 == "\u{a0}" } ? (f.value, f.minus, true) : nil
        }
        var got = whole(r.read(s))
        if got == nil, said.positive != nil, said.negative == nil { r = NumberReader(locale.held.symbols); (r.point, r.first) = (decimalSeparator, 0); got = whole(r.read(s)) }
        guard let (value, minus, spaced) = got else { return nil }
        var d = value.double(minus)
        // What is too big, or so small that a `Double` has it with fewer digits or not at all, is no number here; less than nothing is nothing.
        guard d.isNormal || d == 0 && value.isZero else { return nil }
        if d == 0 { d = 0 }
        if let m = multiplier?.doubleValue, m != 0 { d /= m }
        let out: NSNumber
        if generatesDecimalNumbers { out = NSDecimalNumber(decimal: multiplier == nil ? value.decimal(minus) ?? .nan : NumberDigits(d).decimal) }
        else if !value.hasPoint, !spaced || !allowsFloats, d == d.rounded(), abs(d) < 9.2e18 { out = NSNumber(value: value.decimal(minus).map { multiplier == nil ? $0.int64 : Int64(d) } ?? Int64(d)) }
        else if !allowsFloats { return nil }
        else { out = NSNumber(value: d) }
        if let minimum, out.compare(minimum) == .orderedAscending { return nil }
        if let maximum, out.compare(maximum) == .orderedDescending { return nil }
        return out
    }
    open override func copy(with zone: NSZone? = nil) -> Any {
        let f = NumberFormatter()
        f.numberStyle = numberStyle
        (f.said, f.ownLocale, f.generatesDecimalNumbers, f.allowsFloats, f.isLenient, f.alwaysShowsDecimalSeparator) = (said, ownLocale, generatesDecimalNumbers, allowsFloats, isLenient, alwaysShowsDecimalSeparator)
        (f.minimum, f.maximum, f.roundingMode, f.formatWidth, f.paddingCharacter, f.paddingPosition, f.zeroSymbol) = (minimum, maximum, roundingMode, formatWidth, paddingCharacter, paddingPosition, zeroSymbol)
        (f.formattingContext, f.isPartialStringValidationEnabled) = (formattingContext, isPartialStringValidationEnabled)
        return f
    }
}
extension Rounding {
    init(_ m: NumberFormatter.RoundingMode) {
        switch m {
        case .ceiling: self = .ceiling
        case .floor: self = .floor
        case .down: self = .down
        case .up: self = .up
        case .halfEven: self = .halfEven
        case .halfDown: self = .halfDown
        case .halfUp: self = .halfUp
        }
    }
}
