open class Formatter: NSObject, NSCopying, NSCoding, @unchecked Sendable {
    @_foreign("NSFormattingContext") public enum Context: Int, Sendable { case unknown, dynamic, standalone, listItem, beginningOfSentence, middleOfSentence }
    @_foreign("NSFormattingUnitStyle") public enum UnitStyle: Int, Sendable { case short = 1, medium, long }
    public override init() {}
    public required init?(coder: NSCoder) {}
    open func encode(with coder: NSCoder) {}
    open func copy(with zone: NSZone? = nil) -> Any { self }
    open func string(for v: Any?) -> String? { nil }
    open func editingString(for v: Any) -> String? { string(for: v) }
    open func getObjectValue(_ out: AutoreleasingUnsafeMutablePointer<AnyObject?>?, for s: String, errorDescription: AutoreleasingUnsafeMutablePointer<NSString?>?) -> Bool {
        _raise(.invalidArgumentException, "*** -getObjectValue:forString:errorDescription: only defined for abstract class.  Define -[\(NSStringFromClass(type(of: self))) getObjectValue:forString:errorDescription:]!")
    }
    /// For those that can't read what they write
    func refuse(_ s: String, _ why: AutoreleasingUnsafeMutablePointer<NSString?>?) -> Bool { why?.pointee = "The value “\(s)” is invalid." as NSString; return false }
    /// Whether what is typed so far may go on
    open func isPartialStringValid(_ partialString: String, newEditingString: AutoreleasingUnsafeMutablePointer<NSString?>?, errorDescription: AutoreleasingUnsafeMutablePointer<NSString?>?) -> Bool { true }
    open func isPartialStringValid(_ partialStringPtr: AutoreleasingUnsafeMutablePointer<NSString>, proposedSelectedRange: NSRangePointer?, originalString: String, originalSelectedRange: NSRange, errorDescription: AutoreleasingUnsafeMutablePointer<NSString?>?) -> Bool {
        var other: NSString?
        if isPartialStringValid(partialStringPtr.pointee as String, newEditingString: &other, errorDescription: errorDescription) { return true }
        if let other { partialStringPtr.pointee = other; proposedSelectedRange?.pointee = NSRange(location: other.length, length: 0) }
        return false
    }
}

open class DateFormatter: Formatter, @unchecked Sendable {
    @_foreign("NSDateFormatterStyle") public enum Style: UInt, Sendable { case none, short, medium, long, full }
    @_foreign("NSDateFormatterBehavior") public enum Behavior: UInt, Sendable { case `default` = 0, behavior10_4 = 1040 }
    private var said: String?, template: String?, ready: (String, DatePattern)?, ownNames: DatePattern.Names = [:]
    private var ownLocale: Locale?, ownZone: TimeZone?, ownCalendar: Calendar?
    public override init() { super.init() }
    public required init?(coder: NSCoder) { super.init(coder: coder) }

    open var locale: Locale! { get { ownLocale ?? .current } set { ownLocale = newValue; ready = nil } }
    open var timeZone: TimeZone! { get { ownZone ?? ownCalendar?.timeZone ?? .current } set { ownZone = newValue } }
    open var calendar: Calendar! { get { used } set { ownCalendar = newValue; ready = nil } }
    private var used: Calendar {
        var c = ownCalendar ?? Calendar(identifier: locale.held.calendar)
        if ownCalendar == nil { c.locale = locale }
        c.timeZone = timeZone
        if let begins { c.turn = c.component(.year, from: begins) }
        return c
    }
    open var dateStyle = Style.none { didSet { said = nil; ready = nil } }
    open var timeStyle = Style.none { didSet { said = nil; ready = nil } }
    open var isLenient = false
    open var doesRelativeDateFormatting = false
    open var generatesCalendarDates = false
    open var formatterBehavior = Behavior.behavior10_4
    nonisolated(unsafe) open class var defaultFormatterBehavior: Behavior { get { .behavior10_4 } set {} }
    open var formattingContext = Context.unknown
    /// The first of 1950: `49` is 2049.
    open var twoDigitStartDate: Date? = Date(timeIntervalSince1970: -631152000)
    open var defaultDate: Date?
    open var gregorianStartDate: Date? { get { begins ?? Date(timeIntervalSince1970: -12_219_292_800) } set { begins = newValue } }
    private var begins: Date?

    open var dateFormat: String! { get { said ?? spoken.styled(date: Int(dateStyle.rawValue), time: Int(timeStyle.rawValue)) } set { said = newValue ?? ""; ready = nil } }
    private var spoken: LocaleData { locale.held.dated(ownCalendar?.identifier ?? locale.held.calendar) }
    open func setLocalizedDateFormatFromTemplate(_ t: String) {
        // The form is found for the calendar of the place, also where the formatter was given another.
        said = Self.dateFormat(fromTemplate: t, options: 0, locale: locale)
    }
    open class func dateFormat(fromTemplate t: String, options: Int, locale: Locale?) -> String? { let l = (locale ?? .current).held; return l.dated(l.calendar).pattern(t) }
    private var pattern: DatePattern {
        let now = dateFormat!
        if let ready, ready.0 == now { return ready.1 }
        let p = DatePattern(now)
        ready = (now, p)
        return p
    }

    open func string(from date: Date) -> String {
        guard date.timeIntervalSinceReferenceDate.isFinite else { return "" }
        // Of the nearest thousandth of a second, as Apple's has it, though the styles of a date cut them.
        let d = DatePattern.nearest(date)
        if doesRelativeDateFormatting, said == nil, dateStyle != .none, let day = relative(d) {
            guard timeStyle != .none else { return day }
            let l = spoken
            let p = PatternFinder.joined(l, date: [.text("'" + day.replacingOccurrences(of: "'", with: "''") + "'")], time: DatePattern(l.styled(date: 0, time: Int(timeStyle.rawValue)), quoted: true).pieces, width: 4 - Int(dateStyle.rawValue), at: true)
            return DatePattern(PatternFinder.text(p)).text(d, used, locale, ownNames, context: formattingContext)
        }
        return pattern.text(d, used, locale, ownNames, context: formattingContext, spelled: dateStyle != .none && (used.identifier == .hebrew || used.identifier == .chinese && dateStyle != .short))
    }
    private func relative(_ d: Date) -> String? {
        let c = used, days = c.wall(d).day - c.wall(Date()).day
        return locale.held.near(days)
    }
    open func date(from s: String) -> Date? {
        var end = 0
        guard let d = pattern.read(s, used, locale, ownNames, lenient: isLenient, century: twoDigitStartDate, base: defaultDate, end: &end) else { return nil }
        // All of it has to be read, save for space at the end.
        return s.utf8.dropFirst(end).allSatisfy { $0 == 32 || $0 == 10 || $0 == 9 } ? d : nil
    }
    open override func string(for v: Any?) -> String? { (v as? Date).map(string(from:)) }
    open override func getObjectValue(_ out: AutoreleasingUnsafeMutablePointer<AnyObject?>?, for s: String, errorDescription: AutoreleasingUnsafeMutablePointer<NSString?>?) -> Bool { guard let d = date(from: s) else { return refuse(s, errorDescription) }; out?.pointee = d as NSDate; return true }
    open class func localizedString(from d: Date, dateStyle: Style, timeStyle: Style) -> String { let f = DateFormatter(); (f.dateStyle, f.timeStyle) = (dateStyle, timeStyle); return f.string(from: d) }
    open override func copy(with zone: NSZone? = nil) -> Any {
        let f = DateFormatter()
        (f.dateStyle, f.timeStyle) = (dateStyle, timeStyle)
        (f.said, f.ownNames, f.ownLocale, f.ownZone, f.ownCalendar, f.formattingContext, f.generatesCalendarDates) = (said, ownNames, ownLocale, ownZone, ownCalendar, formattingContext, generatesCalendarDates)
        (f.isLenient, f.doesRelativeDateFormatting, f.twoDigitStartDate, f.defaultDate, f.begins) = (isLenient, doesRelativeDateFormatting, twoDigitStartDate, defaultDate, begins)
        return f
    }

    private func names(_ k: String, _ other: String) -> [String] { let l = spoken; return ownNames[k] ?? l.find(k) ?? ownNames[other] ?? l.list(other) }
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
    open var standaloneQuarterSymbols: [String]! { get { names("qw", "Qw") } set { ownNames["qw"] = newValue } }
    open var shortStandaloneQuarterSymbols: [String]! { get { names("qa", "Qa") } set { ownNames["qa"] = newValue } }
    open var eraSymbols: [String]! { get { names("Ga", "Ga") } set { ownNames["Ga"] = newValue } }
    open var longEraSymbols: [String]! { get { names("Gw", "Ga") } set { ownNames["Gw"] = newValue } }
    open var amSymbol: String! { get { names("aa", "aw")[0] } set { ownNames["aa"] = [newValue ?? "", pmSymbol] } }
    open var pmSymbol: String! { get { names("aa", "aw")[1] } set { ownNames["aa"] = [amSymbol, newValue ?? ""] } }
}

open class ISO8601DateFormatter: Formatter, @unchecked Sendable {
    @_foreign("NSISO8601DateFormatOptions") public struct Options: OptionSet, Sendable {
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
    open override func getObjectValue(_ out: AutoreleasingUnsafeMutablePointer<AnyObject?>?, for s: String, errorDescription: AutoreleasingUnsafeMutablePointer<NSString?>?) -> Bool { guard let d = date(from: s) else { return refuse(s, errorDescription) }; out?.pointee = d as NSDate; return true }
    open func string(from d: Date) -> String { ISO8601DateFormatter.text(d, timeZone, formatOptions, strict: false) }
    /// `strict`: a year before the first has a minus, and isn't said as one of the other era.
    static func text(_ d: Date, _ timeZone: TimeZone, _ o: Options, strict: Bool) -> String {
        guard d.timeIntervalSinceReferenceDate.isFinite else { return "" }
        let dash = o.contains(.withDashSeparatorInDate), t = d.timeIntervalSinceReferenceDate
        // Thousandths are rounded, and may so make the next second; a style cuts them.
        let ms = !o.contains(.withFractionalSeconds) ? d.seconds * 1000 : strict ? d.seconds * 1000 + Int((t - Double(d.seconds)) * 1000) : Int(((t + 978_307_200) * 1000 + 0.5).rounded(.down)) - 978_307_200_000, s = Civil.floor(ms, 1000), zone = timeZone.zone.at(s).offset, day = Civil.floor(s + zone, 86400), left = s + zone - day * 86400
        let (y, m, dd) = Civil.date(day, julian: true)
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
            if o.contains(.withYear) { Civil.put(!strict && y < 1 ? 1 - y : y, 4, &out) }
            if o.contains(.withMonth) { sep(); Civil.put(m, 2, &out) }
            if o.contains(.withDay) { sep(); Civil.put(o.contains(.withMonth) ? dd : day - Civil.day(y, 1, 1, julian: true) + 1, o.contains(.withMonth) ? 2 : 3, &out) }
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
    open func date(from s: String) -> Date? { var r = ISOReader(Array(s.utf8), formatOptions, timeZone, strict: false); return r.date() }
}
/// Reads a date by the parts that are asked for, in their order, and lets what comes after be. `strict` is how the format style does it: its marks are those and no others, but any hour and minute will do, and parts of a second may be there or not.
struct ISOReader {
    let b: [UInt8], o: ISO8601DateFormatter.Options, zone: TimeZone, strict: Bool
    var i = 0
    init(_ b: [UInt8], _ o: ISO8601DateFormatter.Options, _ z: TimeZone, strict: Bool) { (self.b, self.o, zone, self.strict) = (b, o, z, strict) }
    /// What a mark comes after has as many digits as there are, and what the next one touches exactly its own.
    private mutating func number(_ digits: Int, _ marked: Bool = false) -> Int? {
        var v = 0, n = 0
        while n < (marked ? 18 : digits), i < b.count, b[i] >= 48, b[i] <= 57 { v = v * 10 + Int(b[i] - 48); i += 1; n += 1 }
        return n == digits || marked && n > 0 ? v : nil
    }
    private mutating func has(_ c: UInt8) -> Bool { if i < b.count, b[i] == c { i += 1; return true }; return false }
    private mutating func mark(_ c: UInt8) -> Bool {
        if strict { return has(c) }
        let k = i
        while i < b.count, b[i] == 45 || b[i] == 46 || b[i] == 32 || (c == 58 ? b[i] == 58 : b[i] == 44 || b[i] == 47) { i += 1 }
        return i > k
    }
    /// The parts that were there, those of seconds apart, with the zone if there was one
    mutating func parts() -> (DateComponents, fraction: Double)? {
        let dash = o.contains(.withDashSeparatorInDate), week = o.contains(.withWeekOfYear)
        if !strict { while i < b.count, b[i] == 32 { i += 1 } }
        var c = DateComponents(), some = false
        func next(_ r: inout ISOReader) -> Bool { !some || !dash || r.mark(45) }
        if o.contains(.withYear) { let minus = !strict && has(45); guard let y = number(4, dash) else { return nil }; if week { c.yearForWeekOfYear = minus ? -y : y } else { c.year = minus ? -y : y }; some = true }
        if week { guard next(&self), has(87), let w = number(2, dash) else { return nil }; c.weekOfYear = w; some = true }
        else if o.contains(.withMonth) { guard next(&self), let m = number(2, dash), m >= 1, m <= 12 else { return nil }; c.month = m; some = true }
        if o.contains(.withDay) {
            guard next(&self), let d = number(o.contains(.withMonth) || week ? 2 : 3, dash) else { return nil }
            some = true
            if week { guard d >= 1, d <= 7 else { return nil }; c.weekday = d % 7 + 1 } else if o.contains(.withMonth) { guard d >= 1, d <= 31 else { return nil }; c.day = d } else { guard d >= 1, d <= 366 else { return nil }; c.dayOfYear = d }
        }
        var fraction = 0.0
        if o.contains(.withTime) {
            if some {
                if o.contains(.withSpaceBetweenDateAndTime) { guard has(32) else { return nil }; while has(32) {} } else if !has(84) { return nil }
            }
            let colon = o.contains(.withColonSeparatorInTime)
            guard let h = number(2, colon), !colon || mark(58), let m = number(2, colon), !colon || mark(58), let s = number(2, colon), strict || h < 25 && m < 60 && s < 60 else { return nil }
            (c.hour, c.minute, c.second) = (h, m, s)
            if strict ? i < b.count && b[i] == 46 : o.contains(.withFractionalSeconds) {
                guard has(46) else { return nil }
                let k = i
                var tenth = 0.1
                while i < b.count, b[i] >= 48, b[i] <= 57 { fraction += Double(b[i] - 48) * tenth; tenth /= 10; i += 1 }
                if i == k { return nil }
                if strict, i - k > 9 { return nil }
                if i - k < 16, let v = Double(String(decoding: b[(k - 1)..<i], as: UTF8.self)) { fraction = v }
            }
        }
        if o.contains(.withTimeZone) {
            if !strict { while has(32) {} }
            if has(90) || strict && has(122) { c.timeZone = .gmt } else {
                let named = b[i...].starts(with: "GMT".utf8) || b[i...].starts(with: "UTC".utf8)
                if named { i += 3; c.timeZone = .gmt }
                if i < b.count, b[i] == 43 || b[i] == 45 {
                    let minus = b[i] == 45
                    i += 1
                    let k = i
                    guard var h = number(2) ?? (i > k ? Int(b[k] - 48) : nil) else { return nil }
                    if h > 23 { if strict { return nil }; h = Int(b[k] - 48); i = k + 1 }
                    var rest = [0, 0]
                    for j in 0..<2 { let k = i; _ = has(58); if let v = number(2), strict || v < 60 { rest[j] = v } else { i = k; break } }
                    guard let t = TimeZone(secondsFromGMT: (h * 3600 + rest[0] * 60 + rest[1]) * (minus ? -1 : 1)) else { return nil }
                    c.timeZone = t
                } else if !named { return nil }
            }
        }
        return (c, fraction)
    }
    mutating func date() -> Date? {
        guard case (var c, let fraction)? = parts() else { return nil }
        let usual = strict ? 1970 : 2000
        if o.contains(.withWeekOfYear) { c.yearForWeekOfYear = c.yearForWeekOfYear ?? usual; c.weekday = c.weekday ?? 2 } else { c.year = c.year ?? usual }
        var cal = Calendar(identifier: .iso8601)
        cal.timeZone = c.timeZone ?? zone
        c.timeZone = nil
        guard let d = cal.date(from: c) else { return nil }
        return fraction == 0 ? d : strict ? d + fraction : DatePattern.since1970(d, Int(fraction * 1000 + 1e-6))
    }
}
extension LocaleData {
    /// A day by how near it is, as it stands alone
    func near(_ days: Int) -> String? {
        guard let s = name("rwday", "\(days)"), !s.isEmpty else { return nil }
        return find("cap") == nil ? s : LocaleData.raised(s)
    }
}
extension Locale { @_spi(Modules) public var nameOfToday: String? { held.near(0) } }
