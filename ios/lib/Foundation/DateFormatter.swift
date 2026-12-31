open class Formatter: NSObject, NSCopying, NSCoding, @unchecked Sendable {
    public enum Context: Int, Sendable { case unknown, dynamic, standalone, listItem, beginningOfSentence, middleOfSentence }
    public enum UnitStyle: Int, Sendable { case short = 1, medium, long }
    public override init() {}
    public required init?(coder: NSCoder) {}
    open func encode(with coder: NSCoder) {}
    open func copy(with zone: NSZone? = nil) -> Any { self }
    open func string(for v: Any?) -> String? { nil }
    open func editingString(for v: Any) -> String? { string(for: v) }
    open func getObjectValue(_ out: UnsafeMutablePointer<AnyObject?>?, for s: String, errorDescription: UnsafeMutablePointer<NSString?>?) -> Bool { false }
}

open class DateFormatter: Formatter, @unchecked Sendable {
    public enum Style: UInt, Sendable { case none, short, medium, long, full }
    public enum Behavior: UInt, Sendable { case `default` = 0, behavior10_4 = 1040 }
    private var said: String?, template: String?, ready: (String, DatePattern)?, ownNames: DatePattern.Names = [:]
    private var ownLocale: Locale?, ownZone: TimeZone?, ownCalendar: Calendar?
    public override init() { super.init() }
    public required init?(coder: NSCoder) { super.init(coder: coder) }

    open var locale: Locale! { get { ownLocale ?? .current } set { ownLocale = newValue; ready = nil } }
    open var timeZone: TimeZone! { get { ownZone ?? ownCalendar?.timeZone ?? .current } set { ownZone = newValue } }
    open var calendar: Calendar! { get { used } set { ownCalendar = newValue } }
    private var used: Calendar {
        var c = ownCalendar ?? Calendar(identifier: locale.held.calendar)
        if ownCalendar == nil { c.locale = locale }
        c.timeZone = timeZone
        return c
    }
    open var dateStyle = Style.none { didSet { said = nil; ready = nil } }
    open var timeStyle = Style.none { didSet { said = nil; ready = nil } }
    open var isLenient = false
    open var doesRelativeDateFormatting = false
    open var generatesCalendarDates = false
    open var formatterBehavior = Behavior.behavior10_4
    open var formattingContext = Context.unknown
    open var twoDigitStartDate: Date?
    open var defaultDate: Date?
    open var gregorianStartDate: Date?

    open var dateFormat: String! { get { said ?? locale.held.styled(date: Int(dateStyle.rawValue), time: Int(timeStyle.rawValue)) } set { said = newValue ?? ""; ready = nil } }
    open func setLocalizedDateFormatFromTemplate(_ t: String) { said = DateFormatter.dateFormat(fromTemplate: t, options: 0, locale: locale) }
    open class func dateFormat(fromTemplate t: String, options: Int, locale: Locale?) -> String? { (locale ?? .current).held.pattern(t) }
    private var pattern: DatePattern {
        let now = dateFormat!
        if let ready, ready.0 == now { return ready.1 }
        let p = DatePattern(now)
        ready = (now, p)
        return p
    }

    open func string(from d: Date) -> String {
        guard d.timeIntervalSinceReferenceDate.isFinite else { return "" }
        if doesRelativeDateFormatting, said == nil, dateStyle != .none, let day = relative(d) {
            guard timeStyle != .none else { return day }
            let l = locale.held
            return PatternFinder.joined(l, date: [.text(day)], time: [.text(DatePattern(l.styled(date: 0, time: Int(timeStyle.rawValue))).text(d, used, locale, ownNames))], width: 4 - Int(dateStyle.rawValue), at: true).map { if case let .text(s) = $0 { return s }; return "" }.joined()
        }
        return pattern.text(d, used, locale, ownNames)
    }
    private func relative(_ d: Date) -> String? {
        let c = used, days = c.wall(d).day - c.wall(Date()).day
        guard let s = locale.held.name("rwday", "\(days)"), !s.isEmpty else { return nil }
        return s.prefix(1).uppercased() + s.dropFirst()
    }
    open func date(from s: String) -> Date? {
        var end = 0
        guard let d = pattern.read(s, used, locale, ownNames, lenient: isLenient, century: twoDigitStartDate, base: defaultDate, end: &end) else { return nil }
        // All of it has to be read, save for space at the end.
        return s.utf8.dropFirst(end).allSatisfy { $0 == 32 || $0 == 10 || $0 == 9 } ? d : nil
    }
    open override func string(for v: Any?) -> String? { (v as? Date).map(string(from:)) }
    open class func localizedString(from d: Date, dateStyle: Style, timeStyle: Style) -> String { let f = DateFormatter(); (f.dateStyle, f.timeStyle) = (dateStyle, timeStyle); return f.string(from: d) }
    open override func copy(with zone: NSZone? = nil) -> Any {
        let f = DateFormatter()
        (f.dateStyle, f.timeStyle) = (dateStyle, timeStyle)
        (f.said, f.ownNames, f.ownLocale, f.ownZone, f.ownCalendar) = (said, ownNames, ownLocale, ownZone, ownCalendar)
        (f.isLenient, f.doesRelativeDateFormatting, f.twoDigitStartDate, f.defaultDate) = (isLenient, doesRelativeDateFormatting, twoDigitStartDate, defaultDate)
        return f
    }

    private func names(_ k: String, _ other: String) -> [String] { ownNames[k] ?? locale.held.find(k) ?? ownNames[other] ?? locale.held.list(other) }
    open var monthSymbols: [String]! { get { names("Mw", "Mw") } set { ownNames["Mw"] = newValue } }
    open var shortMonthSymbols: [String]! { get { names("Ma", "Ma") } set { ownNames["Ma"] = newValue } }
    open var veryShortMonthSymbols: [String]! { get { names("Mn", "Mn") } set { ownNames["Mn"] = newValue } }
    open var standaloneMonthSymbols: [String]! { get { names("Lw", "Mw") } set { ownNames["Lw"] = newValue } }
    open var shortStandaloneMonthSymbols: [String]! { get { names("La", "Ma") } set { ownNames["La"] = newValue } }
    open var veryShortStandaloneMonthSymbols: [String]! { get { names("Ln", "Mn") } set { ownNames["Ln"] = newValue } }
    open var weekdaySymbols: [String]! { get { names("Ew", "Ew") } set { ownNames["Ew"] = newValue } }
    open var shortWeekdaySymbols: [String]! { get { names("Ea", "Ea") } set { ownNames["Ea"] = newValue } }
    open var veryShortWeekdaySymbols: [String]! { get { names("En", "En") } set { ownNames["En"] = newValue } }
    open var standaloneWeekdaySymbols: [String]! { get { names("cw", "Ew") } set { ownNames["cw"] = newValue } }
    open var shortStandaloneWeekdaySymbols: [String]! { get { names("ca", "Ea") } set { ownNames["ca"] = newValue } }
    open var veryShortStandaloneWeekdaySymbols: [String]! { get { names("cn", "En") } set { ownNames["cn"] = newValue } }
    open var quarterSymbols: [String]! { get { names("Qw", "Qw") } set { ownNames["Qw"] = newValue } }
    open var shortQuarterSymbols: [String]! { get { names("Qa", "Qa") } set { ownNames["Qa"] = newValue } }
    open var eraSymbols: [String]! { get { names("Ga", "Ga") } set { ownNames["Ga"] = newValue } }
    open var longEraSymbols: [String]! { get { names("Gw", "Ga") } set { ownNames["Gw"] = newValue } }
    open var amSymbol: String! { get { names("aa", "aa")[0] } set { ownNames["aa"] = [newValue ?? "", pmSymbol] } }
    open var pmSymbol: String! { get { names("aa", "aa")[1] } set { ownNames["aa"] = [amSymbol, newValue ?? ""] } }
}

open class ISO8601DateFormatter: Formatter, @unchecked Sendable {
    public struct Options: OptionSet, Sendable {
        public let rawValue: UInt
        public init(rawValue: UInt) { self.rawValue = rawValue }
        public static let withYear = Self(rawValue: 1), withMonth = Self(rawValue: 2), withWeekOfYear = Self(rawValue: 4), withDay = Self(rawValue: 16), withTime = Self(rawValue: 32), withTimeZone = Self(rawValue: 64), withSpaceBetweenDateAndTime = Self(rawValue: 128)
        public static let withDashSeparatorInDate = Self(rawValue: 256), withColonSeparatorInTime = Self(rawValue: 512), withColonSeparatorInTimeZone = Self(rawValue: 1024), withFractionalSeconds = Self(rawValue: 2048), withFullDate = Self(rawValue: 275), withFullTime = Self(rawValue: 1632), withInternetDateTime = Self(rawValue: 1907)
    }
    open var timeZone: TimeZone! = .gmt { didSet { if timeZone == nil { timeZone = .gmt } } }
    open var formatOptions: Options = .withInternetDateTime
    public override init() { super.init() }
    public required init?(coder: NSCoder) { super.init(coder: coder) }

    open class func string(from d: Date, timeZone: TimeZone, formatOptions: Options = .withInternetDateTime) -> String { let f = ISO8601DateFormatter(); (f.timeZone, f.formatOptions) = (timeZone, formatOptions); return f.string(from: d) }
    open override func string(for v: Any?) -> String? { (v as? Date).map(string(from:)) }
    open func string(from d: Date) -> String {
        guard d.timeIntervalSinceReferenceDate.isFinite else { return "" }
        let o = formatOptions, dash = o.contains(.withDashSeparatorInDate), t = d.timeIntervalSinceReferenceDate
        // Thousandths are rounded, and may so make the next second.
        let ms = o.contains(.withFractionalSeconds) ? Int((t * 1000).rounded()) : d.seconds * 1000, s = Civil.floor(ms, 1000), zone = timeZone.zone.at(s).offset, day = Civil.floor(s + zone, 86400), left = s + zone - day * 86400
        let (y, m, dd) = Civil.date(day, julian: false)
        var out: [UInt8] = []
        func sep() { if dash, !out.isEmpty { out.append(45) } }
        if o.contains(.withWeekOfYear) {
            var c = Calendar(identifier: .iso8601)
            c.timeZone = timeZone
            let w = c.dateComponents([.weekOfYear, .yearForWeekOfYear, .weekday], from: d)
            if o.contains(.withYear) { Civil.put(w.yearForWeekOfYear!, 4, &out) }
            sep(); out.append(87); Civil.put(w.weekOfYear!, 2, &out)
            if o.contains(.withDay) { sep(); Civil.put((w.weekday! + 5) % 7 + 1, 2, &out) }
        } else {
            if o.contains(.withYear) { Civil.put(y, 4, &out) }
            if o.contains(.withMonth) { sep(); Civil.put(m, 2, &out) }
            if o.contains(.withDay) { sep(); Civil.put(o.contains(.withMonth) ? dd : day - Civil.day(y, 1, 1, julian: false) + 1, o.contains(.withMonth) ? 2 : 3, &out) }
        }
        if o.contains(.withTime) {
            if !out.isEmpty { out.append(o.contains(.withSpaceBetweenDateAndTime) ? 32 : 84) }
            let colon = o.contains(.withColonSeparatorInTime)
            Civil.put(left / 3600, 2, &out); if colon { out.append(58) }; Civil.put(left / 60 % 60, 2, &out); if colon { out.append(58) }; Civil.put(left % 60, 2, &out)
            if o.contains(.withFractionalSeconds) { out.append(46); Civil.put(ms - s * 1000, 3, &out) }
        }
        if o.contains(.withTimeZone) {
            if zone == 0 { out.append(90) } else {
                let z = abs(zone)
                out.append(zone < 0 ? 45 : 43); Civil.put(z / 3600, 2, &out); if o.contains(.withColonSeparatorInTimeZone) { out.append(58) }; Civil.put(z / 60 % 60, 2, &out)
                if z % 60 != 0 { if o.contains(.withColonSeparatorInTimeZone) { out.append(58) }; Civil.put(z % 60, 2, &out) }
            }
        }
        return String(decoding: out, as: UTF8.self)
    }
    open func date(from s: String) -> Date? { var r = ISOReader(Array(s.utf8), formatOptions, timeZone); return r.date() }
}
/// Reads a date by the parts that are asked for, in their order, and lets what comes after be.
struct ISOReader {
    let b: [UInt8], o: ISO8601DateFormatter.Options, zone: TimeZone
    var i = 0
    init(_ b: [UInt8], _ o: ISO8601DateFormatter.Options, _ z: TimeZone) { (self.b, self.o, zone) = (b, o, z) }
    private mutating func number(_ most: Int, _ least: Int = 1) -> Int? {
        var v = 0, n = 0
        while n < most, i < b.count, b[i] >= 48, b[i] <= 57 { v = v * 10 + Int(b[i] - 48); i += 1; n += 1 }
        return n >= least ? v : nil
    }
    private mutating func has(_ c: UInt8) -> Bool { if i < b.count, b[i] == c { i += 1; return true }; return false }
    mutating func date() -> Date? {
        let dash = o.contains(.withDashSeparatorInDate), week = o.contains(.withWeekOfYear)
        while i < b.count, b[i] == 32 { i += 1 }
        var c = DateComponents(), some = false
        func sep(_ r: inout ISOReader) -> Bool { !some || !dash || r.has(45) }
        if o.contains(.withYear) { guard let y = number(4) else { return nil }; if week { c.yearForWeekOfYear = y } else { c.year = y }; some = true } else { if week { c.yearForWeekOfYear = 2000 } else { c.year = 2000 } }
        if week { guard sep(&self), has(87), let w = number(2) else { return nil }; c.weekOfYear = w; some = true; c.weekday = 2 }
        else if o.contains(.withMonth) { guard sep(&self), let m = number(2), m >= 1, m <= 12 else { return nil }; c.month = m; some = true }
        if o.contains(.withDay) {
            guard sep(&self), let d = number(o.contains(.withMonth) || week ? 2 : 3) else { return nil }
            some = true
            if week { guard d >= 1, d <= 7 else { return nil }; c.weekday = d % 7 + 1 } else if o.contains(.withMonth) { guard d >= 1, d <= Civil.length(c.year!, c.month!, julian: false) else { return nil }; c.day = d } else { guard d >= 1, d <= 366 else { return nil }; c.dayOfYear = d }
        }
        var fraction = 0.0
        if o.contains(.withTime) {
            if some { guard has(o.contains(.withSpaceBetweenDateAndTime) ? 32 : 84) || !o.contains(.withSpaceBetweenDateAndTime) && has(116) else { return nil } }
            let colon = o.contains(.withColonSeparatorInTime)
            guard let h = number(2), !colon || has(58), let m = number(2), !colon || has(58), let s = number(2), h < 25, m < 60, s < 61, h < 24 || m == 0 && s == 0 else { return nil }
            (c.hour, c.minute, c.second) = (h, m, s)
            if o.contains(.withFractionalSeconds) {
                guard has(46) || has(44) else { return nil }
                let k = i
                guard let v = number(9) else { return nil }
                fraction = Double(v)
                for _ in k..<i { fraction /= 10 }
                while i < b.count, b[i] >= 48, b[i] <= 57 { i += 1 }
                fraction = (fraction * 1000 + 1e-6).rounded(.down) / 1000
            }
        }
        var z = zone
        if o.contains(.withTimeZone) {
            if has(90) || has(122) { z = .gmt } else {
                if b[i...].starts(with: "GMT".utf8) || b[i...].starts(with: "UTC".utf8) { i += 3; z = .gmt }
                if i < b.count, b[i] == 43 || b[i] == 45 {
                    let minus = b[i] == 45
                    i += 1
                    guard let h = number(2) else { return nil }
                    _ = has(58)
                    let m = number(2) ?? 0
                    guard let t = TimeZone(secondsFromGMT: (h * 3600 + m * 60) * (minus ? -1 : 1)) else { return nil }
                    z = t
                } else if z != .gmt || !(i >= 3 && b[i - 1] >= 65) { return nil }
            }
        }
        var cal = Calendar(identifier: .iso8601)
        cal.timeZone = z
        return cal.date(from: c).map { $0 + fraction }
    }
}
