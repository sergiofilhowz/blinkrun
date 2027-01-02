// What of Foundation's can be a part of a regex: the numbers, dates and URLs that are read from where the regex is. Each says how far it went.
import Regex

/// Reads from `i` on, no more of it than it takes: a text may be long, and a number seldom is. Blanks before it aren't its own, unless `blanks` says so.
func reading<T>(_ s: String, _ i: String.Index, _ b: Range<String.Index>, blanks: Bool = false, _ read: (String) throws -> (end: Int, value: T)?) rethrows -> (upperBound: String.Index, output: T)? {
    var most = 128
    if !blanks, i < b.upperBound, s.unicodeScalars[i].properties.isWhitespace { return nil }
    while i < b.upperBound {
        let all = s.unicodeScalars, cut = all.index(i, offsetBy: most, limitedBy: b.upperBound) ?? b.upperBound
        let piece = String(s[i..<cut])
        guard let (end, value) = try read(piece) else { return nil }
        // It might have gone on.
        if end == piece.utf8.count, cut < b.upperBound { most *= 4; continue }
        return end == 0 ? nil : (s.utf8.index(i, offsetBy: end), value)
    }
    return nil
}

// MARK: Numbers

extension NumberStyling {
    /// The number that a text starts with, and how many bytes it is.
    fileprivate func start(_ s: String) -> (value: NumberReader.Value, minus: Bool, end: Int)? {
        guard let r = reader(lenient: false, s) else { return nil }
        return (r.value, r.minus, s.unicodeScalars.prefix(r.end).reduce(0) { $0 + $1.utf8.count })
    }
}
extension NumberStyled {
    fileprivate func number<T>(_ s: String, _ i: String.Index, _ b: Range<String.Index>, _ make: (NumberReader.Value, Bool) throws -> T?) rethrows -> (upperBound: String.Index, output: T)? {
        try reading(s, i, b) { piece in try how.start(piece).flatMap { r in try make(r.value, r.minus).map { (r.end, $0) } } }
    }
}
// (A whole number that doesn't fit is wrong, and ends the search.)
extension IntegerFormatStyle: CustomConsumingRegexComponent {
    public typealias RegexOutput = Value
    public func consuming(_ input: String, startingAt index: String.Index, in bounds: Range<String.Index>) throws -> (upperBound: String.Index, output: Value)? { try number(input, index, bounds) { try parseStrategy.value($0, $1) } }
}
extension IntegerFormatStyle.Percent: CustomConsumingRegexComponent {
    public typealias RegexOutput = Value
    public func consuming(_ input: String, startingAt index: String.Index, in bounds: Range<String.Index>) throws -> (upperBound: String.Index, output: Value)? { try number(input, index, bounds) { try parseStrategy.value($0, $1) } }
}
extension IntegerFormatStyle.Currency: CustomConsumingRegexComponent {
    public typealias RegexOutput = Value
    public func consuming(_ input: String, startingAt index: String.Index, in bounds: Range<String.Index>) throws -> (upperBound: String.Index, output: Value)? { try number(input, index, bounds) { try parseStrategy.value($0, $1) } }
}
extension FloatingPointFormatStyle: CustomConsumingRegexComponent {
    public typealias RegexOutput = Value
    public func consuming(_ input: String, startingAt index: String.Index, in bounds: Range<String.Index>) throws -> (upperBound: String.Index, output: Value)? { number(input, index, bounds) { Value(how.double($0, $1)) } }
}
extension FloatingPointFormatStyle.Percent: CustomConsumingRegexComponent {
    public typealias RegexOutput = Value
    public func consuming(_ input: String, startingAt index: String.Index, in bounds: Range<String.Index>) throws -> (upperBound: String.Index, output: Value)? { number(input, index, bounds) { Value(how.double($0, $1)) } }
}
extension FloatingPointFormatStyle.Currency: CustomConsumingRegexComponent {
    public typealias RegexOutput = Value
    public func consuming(_ input: String, startingAt index: String.Index, in bounds: Range<String.Index>) throws -> (upperBound: String.Index, output: Value)? { number(input, index, bounds) { Value(how.double($0, $1)) } }
}
extension Decimal.FormatStyle: CustomConsumingRegexComponent {
    public typealias RegexOutput = Decimal
    public func consuming(_ input: String, startingAt index: String.Index, in bounds: Range<String.Index>) throws -> (upperBound: String.Index, output: Decimal)? { number(input, index, bounds) { how.decimal($0, $1) } }
}
extension Decimal.FormatStyle.Percent: CustomConsumingRegexComponent {
    public typealias RegexOutput = Decimal
    public func consuming(_ input: String, startingAt index: String.Index, in bounds: Range<String.Index>) throws -> (upperBound: String.Index, output: Decimal)? { number(input, index, bounds) { how.decimal($0, $1) } }
}
extension Decimal.FormatStyle.Currency: CustomConsumingRegexComponent {
    public typealias RegexOutput = Decimal
    public func consuming(_ input: String, startingAt index: String.Index, in bounds: Range<String.Index>) throws -> (upperBound: String.Index, output: Decimal)? { number(input, index, bounds) { how.decimal($0, $1) } }
}
extension RegexComponent where Self == IntegerFormatStyle<Int> { public static func localizedInteger(locale: Locale) -> Self { Self(locale: locale) } }
extension RegexComponent where Self == IntegerFormatStyle<Int>.Percent { public static func localizedIntegerPercentage(locale: Locale) -> Self { Self(locale: locale) } }
extension RegexComponent where Self == IntegerFormatStyle<Int>.Currency { public static func localizedIntegerCurrency(code: Locale.Currency, locale: Locale) -> Self { Self(code: code.identifier, locale: locale) } }
extension RegexComponent where Self == FloatingPointFormatStyle<Double> { public static func localizedDouble(locale: Locale) -> Self { Self(locale: locale) } }
extension RegexComponent where Self == FloatingPointFormatStyle<Double>.Percent { public static func localizedDoublePercentage(locale: Locale) -> Self { Self(locale: locale) } }
extension RegexComponent where Self == Decimal.FormatStyle { public static func localizedDecimal(locale: Locale) -> Self { Self(locale: locale) } }
extension RegexComponent where Self == Decimal.FormatStyle.Currency { public static func localizedCurrency(code: Locale.Currency, locale: Locale) -> Self { Self(code: code.identifier, locale: locale) } }

// MARK: Dates

extension Date.FormatStyle: CustomConsumingRegexComponent {
    public typealias RegexOutput = Date
    public func consuming(_ input: String, startingAt index: String.Index, in bounds: Range<String.Index>) throws -> (upperBound: String.Index, output: Date)? { reading(input, index, bounds) { start($0, lenient: false) } }
}
extension Date.ParseStrategy: CustomConsumingRegexComponent {
    public typealias RegexOutput = Date
    public func consuming(_ input: String, startingAt index: String.Index, in bounds: Range<String.Index>) throws -> (upperBound: String.Index, output: Date)? { reading(input, index, bounds, blanks: isLenient, start) }
}
extension Date.VerbatimFormatStyle: CustomConsumingRegexComponent {
    public typealias RegexOutput = Date
    public func consuming(_ input: String, startingAt index: String.Index, in bounds: Range<String.Index>) throws -> (upperBound: String.Index, output: Date)? { try parseStrategy.consuming(input, startingAt: index, in: bounds) }
}
extension Date.ISO8601FormatStyle: CustomConsumingRegexComponent {
    public typealias RegexOutput = Date
    public func consuming(_ input: String, startingAt index: String.Index, in bounds: Range<String.Index>) throws -> (upperBound: String.Index, output: Date)? { reading(input, index, bounds, start) }
}
extension Date.HTTPFormatStyle: CustomConsumingRegexComponent {
    public typealias RegexOutput = Date
    public func consuming(_ input: String, startingAt index: String.Index, in bounds: Range<String.Index>) throws -> (upperBound: String.Index, output: Date)? { reading(input, index, bounds, start) }
}
extension RegexComponent where Self == Date.FormatStyle {
    public static func date(_ style: Date.FormatStyle.DateStyle, locale: Locale, timeZone: TimeZone, calendar: Calendar? = nil) -> Self { Self(date: style, locale: locale, calendar: calendar ?? locale.calendar, timeZone: timeZone) }
    public static func dateTime(date: Date.FormatStyle.DateStyle, time: Date.FormatStyle.TimeStyle, locale: Locale, timeZone: TimeZone, calendar: Calendar? = nil) -> Self { Self(date: date, time: time, locale: locale, calendar: calendar ?? locale.calendar, timeZone: timeZone) }
}
extension RegexComponent where Self == Date.ParseStrategy {
    public static func date(format: Date.FormatString, locale: Locale, timeZone: TimeZone, calendar: Calendar? = nil, twoDigitStartDate: Date = Date(timeIntervalSince1970: 0)) -> Self { Self(format: format, locale: locale, timeZone: timeZone, calendar: calendar ?? locale.calendar, isLenient: false, twoDigitStartDate: twoDigitStartDate) }
}
extension RegexComponent where Self == Date.ISO8601FormatStyle {
    public static var iso8601: Self { Self() }
    public static func iso8601WithTimeZone(includingFractionalSeconds: Bool = false, dateSeparator: Self.DateSeparator = .dash, dateTimeSeparator: Self.DateTimeSeparator = .standard, timeSeparator: Self.TimeSeparator = .colon, timeZoneSeparator: Self.TimeZoneSeparator = .omitted) -> Self {
        Self(dateSeparator: dateSeparator, dateTimeSeparator: dateTimeSeparator, timeSeparator: timeSeparator, timeZoneSeparator: timeZoneSeparator, includingFractionalSeconds: includingFractionalSeconds)
    }
    public static func iso8601(timeZone: TimeZone, includingFractionalSeconds: Bool = false, dateSeparator: Self.DateSeparator = .dash, dateTimeSeparator: Self.DateTimeSeparator = .standard, timeSeparator: Self.TimeSeparator = .colon) -> Self {
        Self(dateSeparator: dateSeparator, dateTimeSeparator: dateTimeSeparator, timeSeparator: timeSeparator, timeZone: timeZone).year().month().day().time(includingFractionalSeconds: includingFractionalSeconds)
    }
    public static func iso8601Date(timeZone: TimeZone, dateSeparator: Self.DateSeparator = .dash) -> Self { Self(dateSeparator: dateSeparator, timeZone: timeZone).year().month().day() }
}
extension RegexComponent where Self == Date.HTTPFormatStyle { public static var http: Self { Self() } }
