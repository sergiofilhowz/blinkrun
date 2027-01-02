// The styles of dates: `date.formatted(.dateTime.day().month())` and what goes with it.

extension Date {
    public func formatted() -> String { FormatStyle(date: .numeric, time: .shortened).format(self) }
    public func formatted(date: FormatStyle.DateStyle, time: FormatStyle.TimeStyle) -> String { FormatStyle(date: date, time: time).format(self) }
    public func formatted<S: Foundation.FormatStyle>(_ s: S) -> S.FormatOutput where S.FormatInput == Date { s.format(self) }
    public init<S: Foundation.ParseStrategy>(_ v: S.ParseInput, strategy: S) throws where S.ParseOutput == Date { self = try strategy.parse(v) }
    public func ISO8601Format(_ s: ISO8601FormatStyle = .init()) -> String { s.format(self) }

    public struct FormatStyle: ParseableFormatStyle, Foundation.ParseStrategy, Sendable {
        public struct DateStyle: Codable, Hashable, Sendable {
            let fields: [Int: String]
            public static let omitted = Self(fields: [:]), numeric = Self(fields: [1: "y", 4: "M", 6: "d"]), abbreviated = Self(fields: [1: "y", 4: "MMM", 6: "d"]), long = Self(fields: [1: "y", 4: "MMMM", 6: "d"]), complete = Self(fields: [1: "y", 4: "MMMM", 6: "d", 8: "EEEE"])
        }
        public struct TimeStyle: Codable, Hashable, Sendable {
            let fields: [Int: String]
            public static let omitted = Self(fields: [:]), shortened = Self(fields: [9: "j", 10: "mm"]), standard = Self(fields: [9: "j", 10: "mm", 11: "ss"]), complete = Self(fields: [9: "j", 10: "mm", 11: "ss", 13: "z"])
        }
        /// Which fields there are, by where each goes in a skeleton.
        var fields: [Int: String] = [:]
        public var locale: Locale, calendar: Calendar, timeZone: TimeZone, capitalizationContext: FormatStyleCapitalizationContext
        public init(date: DateStyle? = nil, time: TimeStyle? = nil, locale: Locale = .autoupdatingCurrent, calendar: Calendar = .autoupdatingCurrent, timeZone: TimeZone = .autoupdatingCurrent, capitalizationContext: FormatStyleCapitalizationContext = .unknown) {
            (self.locale, self.calendar, self.timeZone, self.capitalizationContext) = (locale, calendar, timeZone, capitalizationContext)
            if let date { fields = date.fields }
            if let time { fields.merge(time.fields) { $1 } }
        }
        private func with(_ i: Int, _ s: String) -> Self { var o = self; o.fields[i] = s.isEmpty ? nil : s; return o }
        public func locale(_ l: Locale) -> Self { var o = self; o.locale = l; return o }
        public func era(_ f: Symbol.Era = .abbreviated) -> Self { with(0, f.said) }
        public func year(_ f: Symbol.Year = .defaultDigits) -> Self { with(1, f.said) }
        public func quarter(_ f: Symbol.Quarter = .abbreviated) -> Self { with(3, f.said) }
        public func month(_ f: Symbol.Month = .abbreviated) -> Self { with(4, f.said) }
        public func week(_ f: Symbol.Week = .defaultDigits) -> Self { with(5, f.said) }
        public func day(_ f: Symbol.Day = .defaultDigits) -> Self { with(6, f.said) }
        public func dayOfYear(_ f: Symbol.DayOfYear = .defaultDigits) -> Self { with(7, f.said) }
        public func weekday(_ f: Symbol.Weekday = .abbreviated) -> Self { with(8, f.said) }
        public func hour(_ f: Symbol.Hour = .defaultDigits(amPM: .abbreviated)) -> Self { with(9, f.said) }
        public func minute(_ f: Symbol.Minute = .defaultDigits) -> Self { with(10, f.said) }
        public func second(_ f: Symbol.Second = .defaultDigits) -> Self { with(11, f.said) }
        public func secondFraction(_ f: Symbol.SecondFraction) -> Self { with(12, f.said) }
        public func timeZone(_ f: Symbol.TimeZone = .specificName(.short)) -> Self { with(13, f.said) }

        private var all: [Int: String] { fields.isEmpty ? FormatStyle(date: .numeric, time: .shortened).fields : fields }
        private static func letters(_ f: [Int: String]) -> String { f.sorted { $0.key < $1.key }.map { $0.value }.joined() }
        /// Both ends of a time in one text.
        func between(_ a: Date, _ b: Date) -> String { locale.held.dated(calendar.identifier).between(FormatStyle.letters(all)).text(a, b, used, locale) }
        var pattern: DatePattern {
            // An hour alone that says no half of the day is only its number.
            if fields.count == 1, fields[9] == "J" { var p = DatePattern(locale.held.dated(calendar.identifier).pattern("J", exact: true)); p.pieces = p.pieces.filter { if case .field = $0 { return true }; return false }; return p }
            return DatePattern.held(locale.held.dated(calendar.identifier).pattern(FormatStyle.letters(all), exact: true))
        }
        var used: Calendar {
            var c = calendar
            let (first, least) = (c.firstWeekday, c.minimumDaysInFirstWeek)
            (c.timeZone, c.locale) = (timeZone, locale)
            (c.firstWeekday, c.minimumDaysInFirstWeek) = (first, least)
            return c
        }
        public func format(_ d: Date) -> String { pattern.text(d, used, locale, context: capitalizationContext.meant) }
        func attributed(_ d: Date) -> AttributedString { AttributedString(fields: { pattern.text(d, used, locale, context: capitalizationContext.meant, told: $0) }, locale.held) }
        public var parseStrategy: Self { self }
        public func parse(_ s: String) throws -> Date { guard let (_, d) = start(s, lenient: true) else { throw unformatted(s, format(.now)) }; return d }
        /// The date that a text starts with, and how many bytes it is.
        func start(_ s: String, lenient: Bool) -> (end: Int, value: Date)? { var end = 0; return pattern.read(s, used, locale, lenient: lenient, exact: !lenient, year: 1970, end: &end).map { (end, $0) } }
    }
}
/// A style that has a calendar, and a zone if it speaks of moments.
private protocol CalendarStyle: FormatStyle { mutating func move(_ zone: TimeZone, _ calendar: Calendar) }
extension Date.FormatStyle: CalendarStyle { fileprivate mutating func move(_ z: TimeZone, _ c: Calendar) { (timeZone, calendar) = (z, c) } }
extension Date.IntervalFormatStyle: CalendarStyle { fileprivate mutating func move(_ z: TimeZone, _ c: Calendar) { (timeZone, calendar) = (z, c) } }
extension Date.RelativeFormatStyle: CalendarStyle { fileprivate mutating func move(_ z: TimeZone, _ c: Calendar) { calendar = c; calendar.timeZone = z } }
extension FormatStyle {
    /// The same in another place of the world, whatever it says of its own.
    @_spi(Modules) public func taken(to l: Locale, _ zone: TimeZone, _ calendar: Calendar) -> Self {
        let s = locale(l)
        guard var moved = s as? any CalendarStyle else { return s }
        moved.move(zone, calendar)
        return moved as! Self
    }
}
extension Date.FormatStyle {
    /// A field and how wide it is, as CLDR's letters.
    public struct Symbol: Hashable, Sendable {
        public struct Era: Codable, Hashable, Sendable {
            let said: String
            public static let omitted = Self(said: ""), abbreviated = Self(said: "G"), wide = Self(said: "GGGG"), narrow = Self(said: "GGGGG")
        }
        public struct Year: Codable, Hashable, Sendable {
            let said: String
            public static let omitted = Self(said: ""), defaultDigits = Self(said: "y"), twoDigits = Self(said: "yy")
            public static func padded(_ n: Int) -> Self { Self(said: String(repeating: "y", count: max(1, n))) }
            public static func relatedGregorian(minimumLength n: Int = 1) -> Self { Self(said: String(repeating: "r", count: max(1, n))) }
            public static func extended(minimumLength n: Int = 1) -> Self { Self(said: String(repeating: "u", count: max(1, n))) }
        }
        public struct YearForWeekOfYear: Codable, Hashable, Sendable {
            let said: String
            public static let omitted = Self(said: ""), defaultDigits = Self(said: "Y"), twoDigits = Self(said: "YY")
            public static func padded(_ n: Int) -> Self { Self(said: String(repeating: "Y", count: max(1, n))) }
        }
        public struct CyclicYear: Codable, Hashable, Sendable {
            let said: String
            public static let omitted = Self(said: ""), abbreviated = Self(said: "U"), wide = Self(said: "UUUU"), narrow = Self(said: "UUUUU")
        }
        public struct Quarter: Codable, Hashable, Sendable {
            let said: String
            public static let omitted = Self(said: ""), oneDigit = Self(said: "Q"), twoDigits = Self(said: "QQ"), abbreviated = Self(said: "QQQ"), wide = Self(said: "QQQQ"), narrow = Self(said: "QQQQQ")
        }
        public struct StandaloneQuarter: Codable, Hashable, Sendable {
            let said: String
            public static let omitted = Self(said: ""), oneDigit = Self(said: "q"), twoDigits = Self(said: "qq"), abbreviated = Self(said: "qqq"), wide = Self(said: "qqqq"), narrow = Self(said: "qqqqq")
        }
        public struct Month: Codable, Hashable, Sendable {
            let said: String
            public static let omitted = Self(said: ""), defaultDigits = Self(said: "M"), twoDigits = Self(said: "MM"), abbreviated = Self(said: "MMM"), wide = Self(said: "MMMM"), narrow = Self(said: "MMMMM")
        }
        public struct StandaloneMonth: Codable, Hashable, Sendable {
            let said: String
            public static let omitted = Self(said: ""), defaultDigits = Self(said: "L"), twoDigits = Self(said: "LL"), abbreviated = Self(said: "LLL"), wide = Self(said: "LLLL"), narrow = Self(said: "LLLLL")
        }
        public struct Week: Codable, Hashable, Sendable {
            let said: String
            public static let omitted = Self(said: ""), defaultDigits = Self(said: "w"), twoDigits = Self(said: "ww"), weekOfMonth = Self(said: "W")
        }
        public struct Day: Codable, Hashable, Sendable {
            let said: String
            public static let omitted = Self(said: ""), defaultDigits = Self(said: "d"), twoDigits = Self(said: "dd"), ordinalOfDayInMonth = Self(said: "F")
            public static func julianModified(minimumLength n: Int = 1) -> Self { Self(said: String(repeating: "g", count: max(1, n))) }
        }
        public struct DayOfYear: Codable, Hashable, Sendable {
            let said: String
            public static let omitted = Self(said: ""), defaultDigits = Self(said: "D"), twoDigits = Self(said: "DD"), threeDigits = Self(said: "DDD")
        }
        public struct Weekday: Codable, Hashable, Sendable {
            let said: String
            public static let omitted = Self(said: ""), abbreviated = Self(said: "EEE"), wide = Self(said: "EEEE"), narrow = Self(said: "EEEEE"), short = Self(said: "EEEEEE"), oneDigit = Self(said: "e"), twoDigits = Self(said: "ee")
        }
        public struct StandaloneWeekday: Codable, Hashable, Sendable {
            let said: String
            public static let omitted = Self(said: ""), oneDigit = Self(said: "c"), abbreviated = Self(said: "ccc"), wide = Self(said: "cccc"), narrow = Self(said: "ccccc"), short = Self(said: "cccccc")
        }
        public struct Minute: Codable, Hashable, Sendable {
            let said: String
            public static let omitted = Self(said: ""), defaultDigits = Self(said: "m"), twoDigits = Self(said: "mm")
        }
        public struct Second: Codable, Hashable, Sendable {
            let said: String
            public static let omitted = Self(said: ""), defaultDigits = Self(said: "s"), twoDigits = Self(said: "ss")
        }
        public struct Hour: Codable, Hashable, Sendable {
            public struct AMPMStyle: Codable, Hashable, Sendable {
                let how: Int
                public static let omitted = Self(how: 0), abbreviated = Self(how: 1), wide = Self(how: 2), narrow = Self(how: 3)
            }
            let said: String
            public static let omitted = Self(said: "")
            public static func defaultDigits(amPM: AMPMStyle) -> Self { Self(said: ["J", "j", "jjj", "jjjjj"][amPM.how]) }
            public static func twoDigits(amPM: AMPMStyle) -> Self { Self(said: ["JJ", "jj", "jjjj", "jjjjjj"][amPM.how]) }
            public static func conversationalDefaultDigits(amPM: AMPMStyle) -> Self { defaultDigits(amPM: amPM) }
            public static func conversationalTwoDigits(amPM: AMPMStyle) -> Self { twoDigits(amPM: amPM) }
            public static var defaultDigitsNoAMPM: Self { defaultDigits(amPM: .omitted) }
            public static var twoDigitsNoAMPM: Self { twoDigits(amPM: .omitted) }
        }
        public struct VerbatimHour: Codable, Hashable, Sendable {
            public struct Clock: Codable, Hashable, Sendable { let twelve: Bool; public static let twelveHour = Self(twelve: true), twentyFourHour = Self(twelve: false) }
            public struct HourCycle: Codable, Hashable, Sendable { let zero: Bool; public static let zeroBased = Self(zero: true), oneBased = Self(zero: false) }
            let said: String
            private static func letter(_ c: Clock, _ h: HourCycle) -> String { c.twelve ? h.zero ? "K" : "h" : h.zero ? "H" : "k" }
            public static func defaultDigits(clock: Clock, hourCycle: HourCycle) -> Self { Self(said: letter(clock, hourCycle)) }
            public static func twoDigits(clock: Clock, hourCycle: HourCycle) -> Self { let l = letter(clock, hourCycle); return Self(said: l + l) }
        }
        public struct DayPeriod: Codable, Hashable, Sendable {
            public enum Width: Int, Codable, Sendable { case abbreviated, wide, narrow }
            let said: String
            private static func of(_ c: String, _ w: Width) -> Self { Self(said: String(repeating: c, count: [1, 4, 5][w.rawValue])) }
            public static let omitted = Self(said: "")
            public static func standard(_ w: Width) -> Self { of("a", w) }
            public static func with12s(_ w: Width) -> Self { of("b", w) }
            public static func conversational(_ w: Width) -> Self { of("B", w) }
        }
        public struct SecondFraction: Codable, Hashable, Sendable {
            let said: String
            public static let omitted = Self(said: "")
            public static func fractional(_ n: Int) -> Self { Self(said: String(repeating: "S", count: max(1, n))) }
            public static func milliseconds(_ n: Int) -> Self { Self(said: String(repeating: "A", count: max(1, n))) }
        }
        public struct TimeZone: Codable, Hashable, Sendable {
            public enum Width: Int, Codable, Sendable { case short, long }
            let said: String
            public static let omitted = Self(said: "")
            public static func specificName(_ w: Width) -> Self { Self(said: w == .short ? "z" : "zzzz") }
            public static func genericName(_ w: Width) -> Self { Self(said: w == .short ? "v" : "vvvv") }
            public static func iso8601(_ w: Width) -> Self { Self(said: w == .short ? "Z" : "ZZZZZ") }
            public static func localizedGMT(_ w: Width) -> Self { Self(said: w == .short ? "O" : "OOOO") }
            public static func identifier(_ w: Width) -> Self { Self(said: w == .short ? "V" : "VV") }
            public static var exemplarLocation: Self { Self(said: "VVV") }
            public static var genericLocation: Self { Self(said: "VVVV") }
        }
    }
}
extension Date {
    /// A pattern put together of fields: `"\(year: .defaultDigits)-\(month: .twoDigits)"`.
    public struct FormatString: ExpressibleByStringInterpolation, Hashable, Sendable {
        var said: String
        public init(stringLiteral v: String) { said = StringInterpolation.quoted(v) }
        public init(stringInterpolation v: StringInterpolation) { said = v.said }
        public struct StringInterpolation: StringInterpolationProtocol, Sendable {
            var said = ""
            public init(literalCapacity: Int, interpolationCount: Int) {}
            static func quoted(_ s: String) -> String { s.isEmpty ? "" : "'" + s.replacingOccurrences(of: "'", with: "''") + "'" }
            public mutating func appendLiteral(_ s: String) { said += StringInterpolation.quoted(s) }
            public mutating func appendInterpolation(era: FormatStyle.Symbol.Era) { said += era.said }
            public mutating func appendInterpolation(year: FormatStyle.Symbol.Year) { said += year.said }
            public mutating func appendInterpolation(yearForWeekOfYear: FormatStyle.Symbol.YearForWeekOfYear) { said += yearForWeekOfYear.said }
            public mutating func appendInterpolation(cyclicYear: FormatStyle.Symbol.CyclicYear) { said += cyclicYear.said }
            public mutating func appendInterpolation(quarter: FormatStyle.Symbol.Quarter) { said += quarter.said }
            public mutating func appendInterpolation(standaloneQuarter: FormatStyle.Symbol.StandaloneQuarter) { said += standaloneQuarter.said }
            public mutating func appendInterpolation(month: FormatStyle.Symbol.Month) { said += month.said }
            public mutating func appendInterpolation(standaloneMonth: FormatStyle.Symbol.StandaloneMonth) { said += standaloneMonth.said }
            public mutating func appendInterpolation(week: FormatStyle.Symbol.Week) { said += week.said }
            public mutating func appendInterpolation(day: FormatStyle.Symbol.Day) { said += day.said }
            public mutating func appendInterpolation(dayOfYear: FormatStyle.Symbol.DayOfYear) { said += dayOfYear.said }
            public mutating func appendInterpolation(weekday: FormatStyle.Symbol.Weekday) { said += weekday.said }
            public mutating func appendInterpolation(standaloneWeekday: FormatStyle.Symbol.StandaloneWeekday) { said += standaloneWeekday.said }
            public mutating func appendInterpolation(dayPeriod: FormatStyle.Symbol.DayPeriod) { said += dayPeriod.said }
            public mutating func appendInterpolation(hour: FormatStyle.Symbol.VerbatimHour) { said += hour.said }
            public mutating func appendInterpolation(minute: FormatStyle.Symbol.Minute) { said += minute.said }
            public mutating func appendInterpolation(second: FormatStyle.Symbol.Second) { said += second.said }
            public mutating func appendInterpolation(secondFraction: FormatStyle.Symbol.SecondFraction) { said += secondFraction.said }
            public mutating func appendInterpolation(timeZone: FormatStyle.Symbol.TimeZone) { said += timeZone.said }
        }
    }
    public struct VerbatimFormatStyle: ParseableFormatStyle, Sendable {
        public var parseStrategy: ParseStrategy { ParseStrategy(formatPattern, locale, timeZone, calendar) }
        let formatPattern: String
        public var locale: Locale?, timeZone: TimeZone, calendar: Calendar
        public init(format: FormatString, locale: Locale? = nil, timeZone: TimeZone, calendar: Calendar) { (formatPattern, self.locale, self.timeZone, self.calendar) = (format.said, locale, timeZone, calendar) }
        public func locale(_ l: Locale) -> Self { var s = self; s.locale = l; return s }
        public func format(_ d: Date) -> String { text(d) }
        func text(_ d: Date, told: ((UInt8, Int, Int) -> Void)? = nil) -> String { var c = calendar; c.timeZone = timeZone; return DatePattern.held(formatPattern).text(d, c, locale ?? Locale(identifier: ""), told: told) }
        func attributed(_ d: Date) -> AttributedString { AttributedString(fields: { text(d, told: $0) }, (locale ?? Locale(identifier: "")).held) }
    }
    public struct ParseStrategy: Foundation.ParseStrategy, Sendable {
        public let format: String
        fileprivate init(_ said: String, _ l: Locale?, _ z: TimeZone, _ c: Calendar) { (format, locale, timeZone, calendar, isLenient, twoDigitStartDate) = (said, l, z, c, true, Date(timeIntervalSince1970: 0)) }
        public var locale: Locale?, timeZone: TimeZone, calendar: Calendar, isLenient: Bool, twoDigitStartDate: Date
        public init(format: FormatString, locale: Locale? = nil, timeZone: TimeZone, calendar: Calendar = Calendar(identifier: .gregorian), isLenient: Bool = true, twoDigitStartDate: Date = Date(timeIntervalSince1970: 0)) { (self.format, self.locale, self.timeZone, self.calendar, self.isLenient, self.twoDigitStartDate) = (format.said, locale, timeZone, calendar, isLenient, twoDigitStartDate) }
        /// The date that a text starts with: what comes after it isn't looked at.
        public func parse(_ s: String) throws -> Date {
            guard let (_, d) = start(s) else {
                var c = calendar
                c.timeZone = timeZone
                throw CocoaError(.formatting, userInfo: [NSDebugDescriptionErrorKey: "Cannot parse \(s). String should adhere to the preferred format of the locale, such as \(DatePattern.held(format).text(.now, c, locale ?? Locale(identifier: "")))."])
            }
            return d
        }
        func start(_ s: String) -> (end: Int, value: Date)? {
            var c = calendar, end = 0
            c.timeZone = timeZone
            return DatePattern.held(format).read(s, c, locale ?? Locale(identifier: ""), lenient: isLenient, exact: !isLenient, century: twoDigitStartDate, year: 1970, end: &end).map { (end, $0) }
        }
    }
}
extension DatePattern {
    nonisolated(unsafe) private static var all: [String: DatePattern] = [:]
    static func held(_ s: String) -> DatePattern { if let p = all[s] { return p }; let p = DatePattern(s); if all.count > 64 { all = [:] }; all[s] = p; return p }
}
extension FormatStyle where Self == Date.FormatStyle { public static var dateTime: Self { Self() } }
extension ParseStrategy where Self == Date.FormatStyle { public static var dateTime: Self { Self() } }
extension FormatStyle where Self == Date.VerbatimFormatStyle { public static func verbatim(_ f: Date.FormatString, locale: Locale? = nil, timeZone: TimeZone, calendar: Calendar) -> Self { Self(format: f, locale: locale, timeZone: timeZone, calendar: calendar) } }
extension ParseStrategy where Self == Date.ParseStrategy { public static func fixed(format: Date.FormatString, timeZone: TimeZone, locale: Locale? = nil) -> Self { Self(format: format, locale: locale, timeZone: timeZone) } }

// MARK: ISO 8601

extension Date {
    public struct ISO8601FormatStyle: ParseableFormatStyle, Foundation.ParseStrategy, Sendable {
        public enum DateSeparator: String, Codable, Sendable { case omitted = "", dash = "-" }
        public enum TimeSeparator: String, Codable, Sendable { case omitted = "", colon = ":" }
        public enum TimeZoneSeparator: String, Codable, Sendable { case omitted = "", colon = ":" }
        public enum DateTimeSeparator: String, Codable, Sendable { case space = " ", standard = "'T'" }
        public var dateSeparator: DateSeparator, dateTimeSeparator: DateTimeSeparator, timeSeparator = TimeSeparator.colon, timeZoneSeparator = TimeZoneSeparator.omitted, includingFractionalSeconds = false, timeZone: TimeZone
        /// What of a date was asked for, in the order that an archive has: the year, the month, the week, the day, the time and the zone
        private var fields: UInt = 0
        private static let all: [ISO8601DateFormatter.Options] = [.withYear, .withMonth, .withWeekOfYear, .withDay, .withTime, .withTimeZone]
        public init(dateSeparator: DateSeparator = .dash, dateTimeSeparator: DateTimeSeparator = .standard, timeZone: TimeZone = .gmt) { (self.dateSeparator, self.dateTimeSeparator, self.timeZone) = (dateSeparator, dateTimeSeparator, timeZone) }
        public init(dateSeparator: DateSeparator = .dash, dateTimeSeparator: DateTimeSeparator = .standard, timeSeparator: TimeSeparator = .colon, timeZoneSeparator: TimeZoneSeparator = .omitted, includingFractionalSeconds: Bool = false, timeZone: TimeZone = .gmt) {
            self.init(dateSeparator: dateSeparator, dateTimeSeparator: dateTimeSeparator, timeZone: timeZone)
            (self.timeSeparator, self.timeZoneSeparator, self.includingFractionalSeconds) = (timeSeparator, timeZoneSeparator, includingFractionalSeconds)
        }
        private func with(_ f: (inout Self) -> Void) -> Self { var s = self; f(&s); return s }
        private func adding(_ o: ISO8601DateFormatter.Options) -> Self { with { $0.fields |= 1 << UInt(Self.all.firstIndex(of: o)!) } }
        public func year() -> Self { adding(.withYear) }
        public func month() -> Self { adding(.withMonth) }
        public func day() -> Self { adding(.withDay) }
        public func weekOfYear() -> Self { adding(.withWeekOfYear) }
        public func time(includingFractionalSeconds: Bool) -> Self { adding(.withTime).with { $0.includingFractionalSeconds = includingFractionalSeconds } }
        public func timeZone(separator: TimeZoneSeparator) -> Self { adding(.withTimeZone).with { $0.timeZoneSeparator = separator } }
        public func dateSeparator(_ s: DateSeparator) -> Self { with { $0.dateSeparator = s } }
        public func dateTimeSeparator(_ s: DateTimeSeparator) -> Self { with { $0.dateTimeSeparator = s } }
        public func timeSeparator(_ s: TimeSeparator) -> Self { with { $0.timeSeparator = s } }
        public func timeZoneSeparator(_ s: TimeZoneSeparator) -> Self { with { $0.timeZoneSeparator = s } }
        var options: ISO8601DateFormatter.Options {
            var o = ISO8601DateFormatter.Options(fields == 0 ? [.withYear, .withMonth, .withDay, .withTime, .withTimeZone] : Self.all.enumerated().filter { fields >> UInt($0.offset) & 1 != 0 }.map(\.element))
            if dateSeparator == .dash { o.insert(.withDashSeparatorInDate) }
            if timeSeparator == .colon { o.insert(.withColonSeparatorInTime) }
            if timeZoneSeparator == .colon { o.insert(.withColonSeparatorInTimeZone) }
            if dateTimeSeparator == .space { o.insert(.withSpaceBetweenDateAndTime) }
            if includingFractionalSeconds { o.insert(.withFractionalSeconds) }
            return o
        }
        public func format(_ d: Date) -> String { ISO8601DateFormatter.text(d, timeZone, options, strict: true) }
        public var parseStrategy: Self { self }
        public func parse(_ s: String) throws -> Date { guard let (_, d) = start(s) else { throw unformatted(s, format(.now)) }; return d }
        func start(_ s: String) -> (end: Int, value: Date)? { var r = ISOReader(Array(s.utf8), options, timeZone, strict: true); return r.date().map { (r.i, $0) } }
    }
    /// `Tue, 15 Nov 1994 08:12:31 GMT`
    public struct HTTPFormatStyle: ParseableFormatStyle, Foundation.ParseStrategy, Sendable {
        public init() {}
        private static let pattern = DatePattern("EEE, dd MMM yyyy HH:mm:ss 'GMT'")
        static let months = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"], days = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]
        private var calendar: Calendar { var c = Calendar(identifier: .gregorian); c.timeZone = .gmt; return c }
        public func format(_ d: Date) -> String { HTTPFormatStyle.pattern.text(d, calendar, Locale(identifier: "en_US_POSIX")) }
        public var parseStrategy: Self { self }
        public func parse(_ s: String) throws -> Date { guard let (_, d) = start(s) else { throw unformatted(s, format(.now)) }; return d }
        /// The name of the day may be missing or that of another, and nothing else. A 31 February is 3 March, and a leap second the one before.
        func start(_ s: String) -> (end: Int, value: Date)? {
            guard var (end, c) = HTTPFormatStyle.parts(s) else { return nil }
            c.weekday = nil
            return calendar.date(from: c).map { (end, $0) }
        }
        /// As they stand there: that there is such a day nobody asks.
        static func parts(_ s: String) -> (end: Int, value: DateComponents)? {
            let u = Array(s.utf8.prefix(29)), from = u.count > 3 && u[3] == 44 ? 5 : 0
            guard u.count >= from + 24, zip(from..., "00 MMM 0000 00:00:00 GMT".utf8).allSatisfy({ i, want in want == 48 ? u[i] >= 48 && u[i] <= 57 : want == 77 || u[i] == want }) else { return nil }
            func number(_ at: Int, _ count: Int = 2) -> Int { u[(from + at)...].prefix(count).reduce(0) { $0 * 10 + Int($1) - 48 } }
            func name(_ at: Int) -> String { String(decoding: u[at..<at + 3], as: UTF8.self) }
            let day = number(0), hour = number(12), minute = number(15), second = number(18)
            guard let month = HTTPFormatStyle.months.firstIndex(of: name(from + 3)), from == 0 || u[4] == 32 && HTTPFormatStyle.days.contains(name(0)), hour < 24, minute < 60, second <= 60 else { return nil }
            return (from + 24, DateComponents(year: number(7, 4), month: month + 1, day: day, hour: hour, minute: minute, second: min(second, 59), weekday: from == 0 ? nil : HTTPFormatStyle.days.firstIndex(of: name(0))! + 1))
        }
    }
}
extension FormatStyle where Self == Date.ISO8601FormatStyle {
    public static var iso8601: Self { Self() }
    public static func iso8601(timeZone: TimeZone, includingFractionalSeconds: Bool = false, dateSeparator: Self.DateSeparator = .dash, dateTimeSeparator: Self.DateTimeSeparator = .standard, timeSeparator: Self.TimeSeparator = .colon) -> Self {
        // It says its parts, which don't have the time zone among them.
        Self(dateSeparator: dateSeparator, dateTimeSeparator: dateTimeSeparator, timeSeparator: timeSeparator, timeZone: timeZone).year().month().day().time(includingFractionalSeconds: includingFractionalSeconds)
    }
}
extension ParseStrategy where Self == Date.ISO8601FormatStyle { public static var iso8601: Self { Self() } }
extension FormatStyle where Self == Date.HTTPFormatStyle { public static var http: Self { Self() } }
extension ParseStrategy where Self == Date.HTTPFormatStyle { public static var http: Self { Self() } }

// MARK: How long ago

/// The largest field that differs, and by how many: `-3 day`.
struct RelativeText {
    static let names: [Calendar.Component: String] = [.year: "year", .month: "month", .weekOfMonth: "week", .weekOfYear: "week", .day: "day", .hour: "hour", .minute: "minute", .second: "second", .quarter: "quarter"]
    static func text(_ n: Double, _ unit: String, named: Bool, _ width: String, _ l: LocaleData, back: Bool? = nil, words: Bool = false) -> String {
        let all = l.list("r" + width + unit), d = NumberDigits(abs(n)), whole = Int(n)
        if named, Double(whole) == n, let s = all.first(where: { $0.hasPrefix("\(whole)~") }) { return String(s.drop { $0 != "~" }.dropFirst()) }
        var out: [UInt8] = [], layout = NumberLayout()
        let s = l.symbols
        (layout.point, layout.group, layout.first, layout.second, layout.leastGrouped) = (s[0], s[1], 3, 3, Int(s[8]) ?? 1)
        layout.digits = l.digits
        layout.put(d, &out)
        return (l.form(all, abs(n), digits: d.fraction, after: back ?? (n < 0 || n.sign == .minus) ? "-" : "+") ?? "{0}").replacingOccurrences(of: "{0}", with: words ? l.inWords(abs(whole)) : String(decoding: out, as: UTF8.self))
    }
}
open class RelativeDateTimeFormatter: Formatter, @unchecked Sendable {
    @_foreign("NSRelativeDateTimeFormatterStyle") public enum DateTimeStyle: Int, Sendable { case numeric, named }
    @_foreign("NSRelativeDateTimeFormatterUnitsStyle") public enum UnitsStyle: Int, Sendable { case full, spellOut, short, abbreviated }
    open var dateTimeStyle = DateTimeStyle.numeric
    open var unitsStyle = UnitsStyle.full
    open var formattingContext = Context.unknown
    open var calendar: Calendar! = .autoupdatingCurrent
    open var locale: Locale! = .autoupdatingCurrent
    private func text(_ n: Double, _ unit: String, back: Bool? = nil) -> String {
        let s = RelativeText.text(n, unit, named: dateTimeStyle == .named, ["w", "w", "s", "n"][unitsStyle.rawValue], (locale ?? .current).held, back: back, words: unitsStyle == .spellOut)
        return formattingContext == .beginningOfSentence || formattingContext == .standalone || formattingContext == .listItem ? s.prefix(1).uppercased() + s.dropFirst() : s
    }
    open func localizedString(for d: Date, relativeTo from: Date) -> String {
        let c = calendar ?? .current, parts = c.dateComponents([.year, .month, .weekOfMonth, .day, .hour, .minute, .second], from: from.seconds == from.timeIntervalSinceReferenceDate.rounded(.down).asInt ? from : from, to: d)
        for (v, u) in [(parts.year, "year"), (parts.month, "month"), (parts.weekOfMonth, "week"), (parts.day, "day"), (parts.hour, "hour"), (parts.minute, "minute")] { if let v, v != 0 { return text(Double(v), u) } }
        let s = parts.second ?? 0
        return text(Double(s), "second", back: s < 0)
    }
    open func localizedString(fromTimeInterval t: TimeInterval) -> String { let now = Date(); return localizedString(for: now + t, relativeTo: now) }
    open func localizedString(from c: DateComponents) -> String {
        for (v, u) in [(c.year, "year"), (c.month, "month"), (c.weekOfMonth ?? c.weekOfYear, "week"), (c.day, "day"), (c.hour, "hour"), (c.minute, "minute"), (c.second, "second")] { if let v, v != 0 { return text(Double(v), u) } }
        for (v, u) in [(c.second, "second"), (c.minute, "minute"), (c.hour, "hour"), (c.day, "day"), (c.weekOfMonth ?? c.weekOfYear, "week"), (c.month, "month"), (c.year, "year")] { if v != nil { return text(0, u) } }
        return ""
    }
    open override func string(for v: Any?) -> String? { (v as? Date).map { localizedString(for: $0, relativeTo: Date()) } }
}
extension Double { var asInt: Int { abs(self) < 9e18 ? Int(self) : 0 } }

extension Date {
    public struct RelativeFormatStyle: Foundation.FormatStyle, Sendable {
        public struct UnitsStyle: Codable, Hashable, Sendable {
            let how: Int
            public static var wide: Self { Self(how: 0) }
            public static var spellOut: Self { Self(how: 1) }
            public static var abbreviated: Self { Self(how: 2) }
            public static var narrow: Self { Self(how: 3) }
        }
        public struct Presentation: Codable, Hashable, Sendable {
            let named: Bool
            public static var numeric: Self { Self(named: false) }
            public static var named: Self { Self(named: true) }
        }
        public enum Field: Int, Codable, Sendable, CaseIterable { case year, month, week, day, hour, minute, second }
        public var presentation: Presentation, unitsStyle: UnitsStyle, locale: Locale, calendar: Calendar, capitalizationContext: FormatStyleCapitalizationContext, allowedFields: Set<Field>
        public init(allowedFields: Set<Field> = Set(Field.allCases), presentation: Presentation = .numeric, unitsStyle: UnitsStyle = .wide, locale: Locale = .autoupdatingCurrent, calendar: Calendar = .autoupdatingCurrent, capitalizationContext: FormatStyleCapitalizationContext = .unknown) { (self.allowedFields, self.presentation, self.unitsStyle, self.locale, self.calendar, self.capitalizationContext) = (allowedFields, presentation, unitsStyle, locale, calendar, capitalizationContext) }
        public func locale(_ l: Locale) -> Self { var s = self; s.locale = l; return s }
        public func format(_ d: Date) -> String { format(d, from: .now) }
        private var kept: [(Field, Calendar.Component, Int)] { let all: [(Field, Calendar.Component, Int)] = [(.year, .year, 0), (.month, .month, 12), (.week, .weekOfMonth, 5), (.day, .day, 7), (.hour, .hour, 24), (.minute, .minute, 60), (.second, .second, 60)]; return all.filter { allowedFields.contains($0.0) } }
        /// How many of which unit it is from one to the other.
        func far(_ date: Date, from now: Date) -> (n: Int, unit: Field)? {
            let d = now + (date.timeIntervalSinceReferenceDate - now.timeIntervalSinceReferenceDate).rounded(), kept = kept
            if kept.isEmpty { return nil }
            var (n, unit) = (0, kept.count - 1)
            func far(_ from: Date, _ to: Date) -> [Int] { let c = calendar.dateComponents(Set(kept.map { $0.1 }), from: from, to: to); return kept.map { c.value(for: $0.1) ?? 0 } }
            var parts = far(now, d)
            let i = parts.firstIndex { $0 != 0 } ?? unit, all = Int(abs(d.timeIntervalSinceReferenceDate - now.timeIntervalSinceReferenceDate)), size = [.hour: 3600, .minute: 60][kept[i].0] ?? 0
            (n, unit) = (parts[i], i)
            if size == 0, kept[i].0 != .second, let own = calendar.dateInterval(of: kept[i].1, for: now) {
                // Days and what is longer are counted from where the one of now starts, or ends: what is 14 hours ahead may be tomorrow.
                parts = far(d > now ? own.start : own.end - 1, date)
                if let k = parts.firstIndex(where: { $0 != 0 }) { (n, unit) = (parts[k], k) }
            } else if size > 0, all % size * 2 >= size {
                // The rest is rounded to the nearest, also where what it is made of isn't allowed, and as many as the next one has are one of it.
                n += d < now ? -1 : 1
                if i > 0, kept[i - 1].0.rawValue == kept[i].0.rawValue - 1, abs(n) == kept[i].2 { (n, unit) = (n < 0 ? -1 : 1, i - 1) }
            }
            return (n, kept[unit].0)
        }
        func format(_ date: Date, from now: Date) -> String {
            guard let (n, unit) = far(date, from: now) else { return "" }
            let s = RelativeText.text(Double(n), ["year", "month", "week", "day", "hour", "minute", "second"][unit.rawValue], named: presentation.named, ["w", "w", "s", "n"][unitsStyle.how], locale.held, back: n < 0, words: unitsStyle.how == 1)
            return capitalizationContext.apply(s)
        }
    }
}
extension Date {
    /// How far a moment that stays is from the one that is given.
    public struct AnchoredRelativeFormatStyle: Foundation.FormatStyle, Sendable {
        public typealias Field = RelativeFormatStyle.Field
        public typealias Presentation = RelativeFormatStyle.Presentation
        public typealias UnitsStyle = RelativeFormatStyle.UnitsStyle
        public var anchor: Date
        fileprivate(set) var style: RelativeFormatStyle
        public init(anchor: Date, allowedFields: Set<Field> = Set(Field.allCases), presentation: Presentation = .numeric, unitsStyle: UnitsStyle = .wide, locale: Locale = .autoupdatingCurrent, calendar: Calendar = .autoupdatingCurrent, capitalizationContext: FormatStyleCapitalizationContext = .unknown) {
            self.anchor = anchor
            style = RelativeFormatStyle(allowedFields: allowedFields, presentation: presentation, unitsStyle: unitsStyle, locale: locale, calendar: calendar, capitalizationContext: capitalizationContext)
        }
        public var presentation: Presentation { get { style.presentation } set { style.presentation = newValue } }
        public var unitsStyle: UnitsStyle { get { style.unitsStyle } set { style.unitsStyle = newValue } }
        public var locale: Locale { get { style.locale } set { style.locale = newValue } }
        public var calendar: Calendar { get { style.calendar } set { style.calendar = newValue } }
        public var capitalizationContext: FormatStyleCapitalizationContext { get { style.capitalizationContext } set { style.capitalizationContext = newValue } }
        public var allowedFields: Set<Field> { get { style.allowedFields } set { style.allowedFields = newValue } }
        public func locale(_ l: Locale) -> Self { var s = self; s.locale = l; return s }
        /// So many whole seconds from the anchor
        func whole(_ d: Date) -> Date { anchor + (d.timeIntervalSinceReferenceDate - anchor.timeIntervalSinceReferenceDate).rounded() }
        public func format(_ d: Date) -> String { style.format(anchor, from: whole(d)) }
    }
}
extension FormatStyle where Self == Date.RelativeFormatStyle { public static func relative(presentation: Date.RelativeFormatStyle.Presentation, unitsStyle: Date.RelativeFormatStyle.UnitsStyle = .wide) -> Self { Self(presentation: presentation, unitsStyle: unitsStyle) } }
