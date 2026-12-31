// The Gregorian calendar and ISO 8601's, and those that only count its years from elsewhere.

public struct Calendar: Hashable, Codable, CustomStringConvertible, CustomDebugStringConvertible, Sendable {
    public typealias ReferenceType = NSCalendar
    public enum Component: Hashable, Codable, Sendable, CaseIterable {
        case era, year, month, day, hour, minute, second, weekday, weekdayOrdinal, quarter, weekOfMonth, weekOfYear, yearForWeekOfYear, nanosecond, calendar, timeZone, isLeapMonth, isRepeatedDay, dayOfYear
        /// Those with a number, the largest first.
        static let counted: [Component] = [.era, .year, .yearForWeekOfYear, .quarter, .month, .weekOfYear, .weekOfMonth, .weekday, .weekdayOrdinal, .day, .dayOfYear, .hour, .minute, .second, .nanosecond]
    }
    public enum Identifier: String, Hashable, Codable, Sendable, CustomDebugStringConvertible {
        case gregorian, buddhist, chinese, coptic, ethiopicAmeteMihret, ethiopicAmeteAlem, hebrew, iso8601, indian, islamic, islamicCivil, japanese, persian, republicOfChina, islamicTabular, islamicUmmAlQura
        public var debugDescription: String { rawValue }
        var cldr: String { self == .gregorian ? "gregorian" : self == .republicOfChina ? "roc" : self == .islamicCivil ? "islamic-civil" : self == .islamicTabular ? "islamic-tbla" : self == .islamicUmmAlQura ? "islamic-umalqura" : rawValue }
        init?(cldr s: String) { self = s == "gregory" ? .gregorian : s == "roc" ? .republicOfChina : Identifier(rawValue: s) ?? .gregorian }
    }
    public enum MatchingPolicy: Hashable, Codable, Sendable { case nextTime, nextTimePreservingSmallerComponents, previousTimePreservingSmallerComponents, strict }
    public enum RepeatedTimePolicy: Hashable, Codable, Sendable { case first, last }
    public enum SearchDirection: Hashable, Codable, Sendable { case forward, backward }

    public let identifier: Identifier
    public var locale: Locale?
    private var zone: TimeZone?
    private var first: Int?, days: Int?
    private var auto = false
    /// Whether what is before 15 October 1582 is of the Julian calendar.
    var julian: Bool { identifier != .iso8601 }

    public init(identifier: Identifier) {
        switch identifier {
        case .gregorian, .iso8601, .buddhist, .republicOfChina: break
        default: unready("the calendar \(identifier.rawValue)")
        }
        self.identifier = identifier
        locale = Locale(identifier: "")
    }
    public static var current: Calendar { let l = Locale.current; var c = Calendar(identifier: l.held.calendar); c.locale = l; return c }
    public static var autoupdatingCurrent: Calendar { var c = current; c.auto = true; return c }

    public var timeZone: TimeZone { get { zone ?? .current } set { zone = newValue } }
    public var firstWeekday: Int {
        get { first ?? (identifier == .iso8601 ? 2 : locale.map { $0.identifier.isEmpty ? 1 : $0.held.week.first } ?? 1) }
        set { precondition((1...7).contains(newValue), "Weekday should be in 1...7"); first = newValue }
    }
    public var minimumDaysInFirstWeek: Int {
        get { days ?? (identifier == .iso8601 ? 4 : locale.map { $0.identifier.isEmpty ? 1 : $0.held.week.days } ?? 1) }
        set { days = min(max(newValue, 1), 7) }
    }
    public static func == (a: Calendar, b: Calendar) -> Bool {
        if a.auto || b.auto { return a.auto && b.auto }
        return a.identifier == b.identifier && a.locale == b.locale && a.timeZone == b.timeZone && a.firstWeekday == b.firstWeekday && a.minimumDaysInFirstWeek == b.minimumDaysInFirstWeek
    }
    public func hash(into h: inout Hasher) { h.combine(auto); if !auto { h.combine(identifier); h.combine(timeZone); h.combine(firstWeekday); h.combine(minimumDaysInFirstWeek) } }
    public var description: String { "\(identifier) (\(auto ? "autoupdating " : "")\(identifier)) locale: \(locale?.identifier ?? "") time zone: \(timeZone) firstWeekday: \(firstWeekday) minDaysInFirstWeek: \(minimumDaysInFirstWeek)" }
    public var debugDescription: String { description }

    // MARK: Taking a moment apart

    /// A moment by the clock on the wall: its day from 2001 and its second in it.
    struct Wall { var day: Int, second: Int, offset: Int }
    func wall(_ d: Date) -> Wall {
        let s = d.seconds, offset = timeZone.zone.at(s).offset, day = Civil.floor(s + offset, 86400)
        return Wall(day: day, second: s + offset - day * 86400, offset: offset)
    }
    private static func part(_ d: Date) -> Int { let t = d.timeIntervalSinceReferenceDate; return Int((t - t.rounded(.down)) * 1e9) }

    struct Parts { var year = 0, month = 0, day = 0, ofYear = 0, weekday = 0 }
    func parts(_ day: Int) -> Parts {
        let (y, m, d) = Civil.date(day, julian: julian)
        return Parts(year: y, month: m, day: d, ofYear: day - Civil.day(y, 1, 1, julian: julian) + 1, weekday: Civil.weekday(day))
    }
    func length(ofYear y: Int) -> Int { Civil.day(y + 1, 1, 1, julian: julian) - Civil.day(y, 1, 1, julian: julian) }
    func length(_ y: Int, _ m: Int) -> Int { julian && y == 1582 && m == 10 ? 21 : Civil.length(y, m, julian: julian) }

    /// The week that a day is in, of a stretch in which it is the n-th.
    private func week(_ n: Int, _ weekday: Int) -> Int {
        var start = (weekday - firstWeekday - n + 1) % 7
        if start < 0 { start += 7 }
        let w = (n + start - 1) / 7
        return 7 - start >= minimumDaysInFirstWeek ? w + 1 : w
    }
    private func weekOfYear(_ p: Parts) -> (year: Int, week: Int) {
        let w = week(p.ofYear, p.weekday)
        if w == 0 { return (p.year - 1, week(p.ofYear + length(ofYear: p.year - 1), p.weekday)) }
        let last = length(ofYear: p.year)
        if p.ofYear >= last - 5 {
            let into = (p.weekday - firstWeekday + 7) % 7, end = (into + last - p.ofYear) % 7
            if 6 - end >= minimumDaysInFirstWeek, p.ofYear + 7 - into > last { return (p.year + 1, 1) }
        }
        return (p.year, w)
    }
    /// The first day of a week of a year.
    private func start(ofWeek w: Int, _ year: Int) -> Int {
        let one = Civil.day(year, 1, 1, julian: julian), into = (Civil.weekday(one) - firstWeekday + 7) % 7
        return one - into + (7 - into >= minimumDaysInFirstWeek ? 0 : 7) + (w - 1) * 7
    }

    // Eras and years as each calendar counts them.
    private func said(_ year: Int) -> (era: Int, year: Int) {
        switch identifier {
        case .buddhist: return (0, year + 543)
        case .republicOfChina: return year > 1911 ? (1, year - 1911) : (0, 1912 - year)
        case .iso8601: return (year > 0 ? 1 : 0, year > 0 ? year : 1 - year)
        default: return year > 0 ? (1, year) : (0, 1 - year)
        }
    }
    private func year(_ era: Int?, _ y: Int) -> Int {
        switch identifier {
        case .buddhist: return y - 543
        case .republicOfChina: return era == 0 ? 1912 - y : y + 1911
        default: return era == 0 ? 1 - y : y
        }
    }

    public func component(_ c: Component, from d: Date) -> Int {
        let w = wall(d)
        switch c {
        case .hour: return w.second / 3600
        case .minute: return w.second / 60 % 60
        case .second: return w.second % 60
        case .nanosecond: return Calendar.part(d)
        case .weekday: return Civil.weekday(w.day)
        default: return dateComponents([c], from: d).value(for: c) ?? 0
        }
    }
    public func dateComponents(_ all: Set<Component>, from d: Date) -> DateComponents {
        let w = wall(d), p = parts(w.day)
        var out = DateComponents()
        for c in all {
            switch c {
            case .era: out.era = said(p.year).era
            case .year: out.year = said(p.year).year
            case .month: out.month = p.month; out.isLeapMonth = false
            case .day: out.day = p.day
            case .hour: out.hour = w.second / 3600
            case .minute: out.minute = w.second / 60 % 60
            case .second: out.second = w.second % 60
            case .weekday: out.weekday = p.weekday
            case .weekdayOrdinal: out.weekdayOrdinal = (p.day - 1) / 7 + 1
            case .quarter: out.quarter = (p.month - 1) / 3 + 1
            case .weekOfMonth: out.weekOfMonth = week(p.day, p.weekday)
            case .weekOfYear: out.weekOfYear = weekOfYear(p).week
            case .yearForWeekOfYear: out.yearForWeekOfYear = identifier == .buddhist ? weekOfYear(p).year + 543 : weekOfYear(p).year
            case .nanosecond: out.nanosecond = Calendar.part(d)
            case .calendar: out.calendar = self
            case .timeZone: out.timeZone = timeZone
            case .isLeapMonth: out.isLeapMonth = false
            case .isRepeatedDay: out.isRepeatedDay = false
            case .dayOfYear: out.dayOfYear = p.ofYear
            }
        }
        return out
    }
    public func dateComponents(in t: TimeZone, from d: Date) -> DateComponents { var c = self; c.timeZone = t; return c.dateComponents(Set(Component.allCases).subtracting([.isRepeatedDay]), from: d) }

    // MARK: Putting one together

    private func moment(_ wall: Int, last: Bool = false) -> Date { Date(timeIntervalSinceReferenceDate: Double(timeZone.zone.gmt(wall, last: last))) }

    public func date(from c: DateComponents) -> Date? {
        var own = self
        if let t = c.timeZone { own.timeZone = t }
        return own.made(c)
    }
    private func made(_ c: DateComponents) -> Date? {
        // What says the most about the day wins, as in ICU.
        var y = year(c.era, c.year ?? (c.yearForWeekOfYear ?? (identifier == .buddhist ? 544 : 1))), m = c.month ?? 1
        if m < 1 || m > 12 { let k = Civil.floor(m - 1, 12); y += k; m -= 12 * k }
        let one = Civil.day(y, m, 1, julian: julian)
        func first(_ weekday: Int, from day: Int) -> Int { day + (weekday - Civil.weekday(day) + 7) % 7 }
        /// The day of a week that starts there.
        func inWeek(_ start: Int, _ weekday: Int?) -> Int { start + ((weekday ?? firstWeekday) - firstWeekday + 7) % 7 }
        let day: Int
        if let d = c.day { day = d >= 1 && d <= 31 ? Civil.day(y, m, min(d, length(y, m)), julian: julian) + max(0, d - length(y, m)) : one + d - 1 }
        else if let w = c.weekOfYear, c.weekday != nil || c.yearForWeekOfYear != nil || c.year == nil && c.month == nil { day = inWeek(start(ofWeek: w, c.yearForWeekOfYear.map { year(nil, $0) } ?? y), c.weekday) }
        else if let w = c.weekOfMonth, c.weekday != nil || c.weekdayOrdinal == nil {
            let into = (Civil.weekday(one) - firstWeekday + 7) % 7
            day = inWeek(one - into + (7 - into >= minimumDaysInFirstWeek ? 0 : 7) + (w - 1) * 7, c.weekday)
        } else if let d = c.dayOfYear { day = Civil.day(y, 1, 1, julian: julian) + d - 1 }
        else if let n = c.weekdayOrdinal {
            let weekday = c.weekday ?? firstWeekday
            if n >= 0 { day = first(weekday, from: one) + (n - 1) * 7 } else { let last = one + length(y, m) - 1; day = last - (Civil.weekday(last) - weekday + 7) % 7 + (n + 1) * 7 }
        } else if c.yearForWeekOfYear != nil, c.year == nil { day = inWeek(start(ofWeek: 1, year(nil, c.yearForWeekOfYear!)), c.weekday) }
        else if let weekday = c.weekday, c.month != nil || c.year != nil { day = inWeek(one - (Civil.weekday(one) - firstWeekday + 7) % 7, weekday) + (inWeek(one - (Civil.weekday(one) - firstWeekday + 7) % 7, weekday) < one ? 7 : 0) }
        else if let weekday = c.weekday { day = first(weekday, from: one) } else { day = one }
        let second = (c.hour ?? 0) * 3600 + (c.minute ?? 0) * 60 + (c.second ?? 0)
        guard abs(day) < 1 << 40 else { return nil }
        return moment(day * 86400 + second) + Double(c.nanosecond ?? 0) / 1e9
    }

    public func startOfDay(for d: Date) -> Date { Date(timeIntervalSinceReferenceDate: Double(start(ofDay: wall(d).day))) }
    /// When a day begins, which isn't midnight where the clock jumps over it.
    private func start(ofDay day: Int) -> Int {
        let zone = timeZone.zone, t = zone.gmt(day * 86400)
        if t + zone.at(t).offset != day * 86400, let change = zone.next(t - 86400), change <= t { return change }
        return t
    }

    // MARK: Adding

    /// The same time on the wall some days later. While the offset can stay as it was, it does.
    private func moved(_ d: Date, _ w: Wall, to day: Int) -> Date {
        if day == w.day { return d }
        let t = d.timeIntervalSinceReferenceDate, s = day * 86400 + w.second, zone = timeZone.zone, kept = s - w.offset
        return Date(timeIntervalSinceReferenceDate: Double(zone.at(kept).offset == w.offset ? kept : zone.gmt(s)) + (t - t.rounded(.down)))
    }
    private func add(_ c: Component, _ n: Int, to d: Date) -> Date {
        if n == 0 { return d }
        switch c {
        case .hour: return d + Double(n) * 3600
        case .minute: return d + Double(n) * 60
        case .second: return d + Double(n)
        case .nanosecond: return d + Double(n) / 1e9
        case .day, .weekday, .dayOfYear: let w = wall(d); return moved(d, w, to: w.day + n)
        case .weekOfYear, .weekOfMonth, .weekdayOrdinal: let w = wall(d); return moved(d, w, to: w.day + 7 * n)
        case .year, .quarter, .month:
            let w = wall(d), p = parts(w.day), months = p.year * 12 + p.month - 1 + n * (c == .year ? said(p.year).era == 0 && identifier == .gregorian ? -12 : 12 : c == .quarter ? 3 : 1)
            let y = Civil.floor(months, 12), m = months - y * 12 + 1
            return moved(d, w, to: Civil.day(y, m, min(p.day, Civil.length(y, m, julian: julian)), julian: julian))
        case .yearForWeekOfYear:
            let w = wall(d), p = parts(w.day), at = weekOfYear(p), y = at.year + n, weeks = (start(ofWeek: 1, y + 1) - start(ofWeek: 1, y)) / 7
            return moved(d, w, to: start(ofWeek: min(at.week, weeks), y) + (p.weekday - firstWeekday + 7) % 7)
        default: return d
        }
    }
    /// Goes round inside of what is next in size: 31 January and a day is 1 January.
    private func wrap(_ c: Component, _ n: Int, to d: Date) -> Date {
        if n == 0 { return d }
        let w = wall(d), p = parts(w.day)
        func round(_ v: Int, _ of: Int) -> Int { let r = v % of; return r < 0 ? r + of : r }
        switch c {
        case .hour: let h = w.second / 3600; return d + Double(round(h + n, 24) - h) * 3600
        case .minute: let m = w.second / 60 % 60; return d + Double(round(m + n, 60) - m) * 60
        case .second: let s = w.second % 60; return d + Double(round(s + n, 60) - s)
        case .nanosecond: let v = Calendar.part(d); return d + Double(round(v + n, 1_000_000_000) - v) / 1e9
        case .day: return moved(d, w, to: w.day - p.day + 1 + round(p.day - 1 + n, length(p.year, p.month)))
        case .dayOfYear: return moved(d, w, to: w.day - p.ofYear + 1 + round(p.ofYear - 1 + n, length(ofYear: p.year)))
        case .weekday: let into = (p.weekday - firstWeekday + 7) % 7; return moved(d, w, to: w.day - into + round(into + n, 7))
        case .month: let m = round(p.month - 1 + n, 12) + 1; return moved(d, w, to: Civil.day(p.year, m, min(p.day, length(p.year, m)), julian: julian))
        case .weekdayOrdinal:
            let first = (p.day - 1) % 7, count = (length(p.year, p.month) - 1 - first) / 7 + 1
            return moved(d, w, to: w.day + 7 * (round((p.day - 1) / 7 + n, count) - (p.day - 1) / 7))
        case .weekOfYear:
            let at = weekOfYear(p), weeks = (start(ofWeek: 1, at.year + 1) - start(ofWeek: 1, at.year)) / 7
            return moved(d, w, to: w.day + 7 * (round(at.week - 1 + n, weeks) - at.week + 1))
        case .weekOfMonth: unready("adding a weekOfMonth that wraps")
        default: return add(c, n, to: d)
        }
    }
    public func date(byAdding c: Component, value: Int, to d: Date, wrappingComponents: Bool = false) -> Date? { wrappingComponents ? wrap(c, value, to: d) : add(c, value, to: d) }
    public func date(byAdding c: DateComponents, to d: Date, wrappingComponents: Bool = false) -> Date? {
        var own = self, d = d
        if let t = c.timeZone { own.timeZone = t }
        for one in Component.counted { if let n = c.value(for: one), n != 0 { d = wrappingComponents ? own.wrap(one, n, to: d) : own.add(one, n, to: d) } }
        return d
    }

    // MARK: From one to another

    /// How many of something fit between two moments, and where they lead.
    private func count(_ c: Component, _ a: Date, _ b: Date) -> (Int, Date) {
        let gap = b.timeIntervalSince(a)
        guard gap != 0 else { return (0, a) }
        let unit: Double
        switch c {
        case .nanosecond: let n = (gap * 1e9).rounded(.towardZero); return (Int(max(min(n, 9e18), -9e18)), b)
        case .second: unit = 1
        case .minute: unit = 60
        case .hour: unit = 3600
        case .day, .weekday, .dayOfYear: unit = 86400
        case .weekOfYear, .weekOfMonth, .weekdayOrdinal: unit = 604800
        case .month: unit = 2_629_746
        case .quarter: unit = 7_889_238
        case .year, .yearForWeekOfYear: unit = 31_556_952
        default: return (0, a)
        }
        var n = Int((gap / unit).rounded(.towardZero)), at = add(c, n, to: a)
        if gap > 0 {
            while at > b { n -= 1; at = add(c, n, to: a) }
            while n < .max { let next = add(c, n + 1, to: a); if next > b { break }; n += 1; at = next }
        } else {
            while at < b { n += 1; at = add(c, n, to: a) }
            while n > .min { let next = add(c, n - 1, to: a); if next < b { break }; n -= 1; at = next }
        }
        return (n, at)
    }
    public func dateComponents(_ all: Set<Component>, from a: Date, to b: Date) -> DateComponents {
        var out = DateComponents(), at = a
        for c in Component.counted where all.contains(c) { let (n, next) = count(c, at, b); at = next; out.setValue(n, for: c) }
        if all.contains(.calendar) { out.calendar = self }
        if all.contains(.timeZone) { out.timeZone = timeZone }
        if all.contains(.month) { out.isLeapMonth = false }
        return out
    }
    public func dateComponents(_ all: Set<Component>, from a: DateComponents, to b: DateComponents) -> DateComponents {
        guard let x = (a.calendar ?? self).date(from: a), let y = (b.calendar ?? self).date(from: b) else { return DateComponents() }
        return dateComponents(all, from: x, to: y)
    }

    public func compare(_ a: Date, to b: Date, toGranularity c: Component) -> ComparisonResult {
        if c == .nanosecond { return a.compare(b) }
        if c == .calendar || c == .timeZone { return .orderedSame }
        guard let x = dateInterval(of: c, for: a)?.start, let y = dateInterval(of: c, for: b)?.start else { return .orderedSame }
        return x.compare(y)
    }
    public func isDate(_ a: Date, equalTo b: Date, toGranularity c: Component) -> Bool { compare(a, to: b, toGranularity: c) == .orderedSame }
    public func isDate(_ a: Date, inSameDayAs b: Date) -> Bool { wall(a).day == wall(b).day }
    public func isDateInToday(_ d: Date) -> Bool { isDate(d, inSameDayAs: Date()) }
    public func isDateInYesterday(_ d: Date) -> Bool { wall(d).day == wall(Date()).day - 1 }
    public func isDateInTomorrow(_ d: Date) -> Bool { wall(d).day == wall(Date()).day + 1 }

    // MARK: Stretches

    public func dateInterval(of c: Component, for d: Date) -> DateInterval? {
        let w = wall(d), p = parts(w.day)
        func days(_ a: Int, _ b: Int) -> DateInterval { DateInterval(start: Date(timeIntervalSinceReferenceDate: Double(start(ofDay: a))), end: Date(timeIntervalSinceReferenceDate: Double(start(ofDay: b)))) }
        func civil(_ y: Int, _ m: Int) -> Int { Civil.day(m > 12 ? y + 1 : y, m > 12 ? m - 12 : m, 1, julian: julian) }
        switch c {
        case .era:
            guard p.year > 0 else { return nil }
            return DateInterval(start: Date(timeIntervalSinceReferenceDate: Double(start(ofDay: Civil.day(1, 1, 1, julian: julian)))), duration: 4_398_046_511_104)
        case .year: return days(civil(p.year, 1), civil(p.year, 13))
        case .quarter: let m = (p.month - 1) / 3 * 3 + 1; return days(civil(p.year, m), civil(p.year, m + 3))
        case .month: return days(civil(p.year, p.month), civil(p.year, p.month + 1))
        case .yearForWeekOfYear: let y = weekOfYear(p).year; return days(start(ofWeek: 1, y), start(ofWeek: 1, y + 1))
        case .weekOfYear, .weekOfMonth: let from = w.day - (p.weekday - firstWeekday + 7) % 7; return days(from, from + 7)
        case .day, .weekday, .weekdayOrdinal, .dayOfYear: return days(w.day, w.day + 1)
        // An hour is one of the wall's, whose offset may not be of whole hours.
        case .hour: return DateInterval(start: Date(timeIntervalSinceReferenceDate: Double(d.seconds - w.second % 3600)), duration: 3600)
        case .minute: return DateInterval(start: Date(timeIntervalSinceReferenceDate: Double(d.seconds - w.second % 60)), duration: 60)
        case .second: return DateInterval(start: Date(timeIntervalSinceReferenceDate: Double(d.seconds)), duration: 1)
        case .nanosecond: return DateInterval(start: d, duration: 1e-9)
        default: return nil
        }
    }
    public func dateInterval(of c: Component, start: inout Date, interval: inout TimeInterval, for d: Date) -> Bool {
        guard let i = dateInterval(of: c, for: d) else { return false }
        (start, interval) = (i.start, i.duration)
        return true
    }

    public func minimumRange(of c: Component) -> Range<Int>? {
        switch c {
        case .year: return 1..<140743
        case .day: return 1..<29
        case .weekdayOrdinal, .weekOfMonth: return 1..<5
        case .weekOfYear: return 1..<53
        case .yearForWeekOfYear: return 140742..<140743
        case .dayOfYear: return 1..<366
        default: return maximumRange(of: c)
        }
    }
    public func maximumRange(of c: Component) -> Range<Int>? {
        switch c {
        case .era: return 0..<2
        case .year: return 1..<144684
        case .month: return 1..<13
        case .day: return 1..<32
        case .hour: return 0..<24
        case .minute, .second: return 0..<60
        case .weekday: return 1..<8
        case .weekdayOrdinal: return 1..<6
        case .quarter: return 1..<5
        case .weekOfMonth: return 1..<7
        case .weekOfYear: return 1..<54
        case .yearForWeekOfYear: return 140742..<144684
        case .nanosecond: return 0..<1_000_000_000
        case .dayOfYear: return 1..<367
        default: return nil
        }
    }
    /// How many days each of these has, and those of time have parts of.
    private static func size(_ c: Component) -> Int {
        switch c {
        case .era: return 9
        case .year, .yearForWeekOfYear: return 8
        case .quarter: return 7
        case .month: return 6
        case .weekOfYear, .weekOfMonth: return 5
        case .day, .weekday, .weekdayOrdinal, .dayOfYear: return 4
        case .hour: return 3
        case .minute: return 2
        case .second: return 1
        default: return 0
        }
    }
    public func range(of a: Component, in b: Component, for d: Date) -> Range<Int>? {
        guard Calendar.size(a) < Calendar.size(b), b != .weekdayOrdinal else { return nil }
        let p = parts(wall(d).day), quarter = (p.month - 1) / 3 * 3 + 1
        func days(_ c: Component) -> Int { Int((dateInterval(of: c, for: d)!.duration / 86400).rounded()) }
        switch (a, b) {
        case (.hour, _), (.minute, _), (.second, _), (.nanosecond, _), (_, .era) where a != .yearForWeekOfYear && a != .dayOfYear: return maximumRange(of: a)
        case (.month, .year): return 1..<13
        case (.month, .quarter): return quarter..<quarter + 3
        case (.quarter, .year): return 1..<5
        case (.day, .month): return 1..<length(p.year, p.month) + 1
        case (.day, .year), (.dayOfYear, .year): return 1..<length(ofYear: p.year) + 1
        case (.day, .quarter): return 1..<days(.quarter) + 1
        case (.day, .weekOfMonth):
            guard let w = dateInterval(of: .weekOfMonth, for: d) else { return nil }
            let from = component(.day, from: w.start)
            return from..<from + 7
        case (.weekday, .day), (.weekday, .weekdayOrdinal), (.weekday, .dayOfYear): return nil
        case (.weekday, _): return 1..<8
        case (.weekdayOrdinal, .month): return 1..<(length(p.year, p.month) + 6) / 7 + 1
        case (.weekOfMonth, .month): let one = parts(Civil.day(p.year, p.month, 1, julian: julian)), n = length(p.year, p.month); return week(1, one.weekday)..<week(n, (one.weekday + n - 2) % 7 + 1) + 1
        case (.weekOfYear, .year), (.weekOfYear, .yearForWeekOfYear):
            let y = b == .year ? p.year : weekOfYear(p).year, n = (start(ofWeek: 1, y + 1) - start(ofWeek: 1, y)) / 7
            return 1..<(b == .year ? 54 : n + 1)
        case (.weekOfYear, .month):
            let one = Civil.day(p.year, p.month, 1, julian: julian), from = weekOfYear(parts(one)), to = weekOfYear(parts(one + length(p.year, p.month) - 1))
            return from.week > to.week ? 1..<to.week + 1 : from.week..<to.week + 1
        default: return nil
        }
    }
    public func ordinality(of a: Component, in b: Component, for d: Date) -> Int? {
        guard Calendar.size(a) < Calendar.size(b), b != .weekdayOrdinal else { return nil }
        let w = wall(d), p = parts(w.day)
        if b == .era {
            switch a {
            case .year: return said(p.year).year
            case .yearForWeekOfYear: return weekOfYear(p).year
            case .month: return (p.year - 1) * 12 + p.month
            case .quarter: return (p.year - 1) * 4 + (p.month - 1) / 3 + 1
            default: break
            }
        }
        guard let from = b == .era ? Date(timeIntervalSinceReferenceDate: Double(start(ofDay: Civil.day(1, 1, 1, julian: false)))) : dateInterval(of: b, for: d)?.start else { return nil }
        let first = wall(from).day, day = w.day - first
        switch a {
        case .month: return b == .quarter ? (p.month - 1) % 3 + 1 : p.month
        case .quarter: return (p.month - 1) / 3 + 1
        case .day, .dayOfYear: return a == .dayOfYear && (b == .month || b == .weekOfYear || b == .weekOfMonth) ? nil : day + 1
        case .weekday, .weekdayOrdinal: return day / 7 + 1
        case .weekOfYear, .weekOfMonth: return a == .weekOfYear && b == .month || a == .weekOfMonth && b == .year ? nil : b == .month || b == .year ? week(b == .month ? p.day : p.ofYear, p.weekday) : (day + (Civil.weekday(first) - firstWeekday + 7) % 7) / 7 + 1
        case .hour: return b == .day || b == .weekday || b == .dayOfYear ? w.second / 3600 + 1 : day * 24 + w.second / 3600 + 1
        case .minute: return Int(d.timeIntervalSince(from)) / 60 + 1
        case .second: return Int(d.timeIntervalSince(from)) + 1
        case .nanosecond: return b == .era ? nil : Int(d.timeIntervalSince(from) * 1e9) + 1
        default: return nil
        }
    }

    // MARK: Weekends

    public func isDateInWeekend(_ d: Date) -> Bool { isWeekend(Civil.weekday(wall(d).day)) }
    private func isWeekend(_ day: Int) -> Bool {
        let (_, _, a, b) = (locale ?? .current).held.week
        return a <= b ? day >= a && day <= b : day >= a || day <= b
    }
    public func dateIntervalOfWeekend(containing d: Date) -> DateInterval? {
        var a = wall(d).day, b = a + 1
        guard isWeekend(Civil.weekday(a)) else { return nil }
        while isWeekend(Civil.weekday(a - 1)) { a -= 1 }
        while isWeekend(Civil.weekday(b)) { b += 1 }
        return DateInterval(start: Date(timeIntervalSinceReferenceDate: Double(start(ofDay: a))), end: Date(timeIntervalSinceReferenceDate: Double(start(ofDay: b))))
    }
    public func nextWeekend(startingAfter d: Date, direction: SearchDirection = .forward) -> DateInterval? {
        var day = wall(d).day, step = direction == .forward ? 1 : -1
        while isWeekend(Civil.weekday(day)) { day += step }
        while !isWeekend(Civil.weekday(day)) { day += step }
        step = start(ofDay: day)
        return dateIntervalOfWeekend(containing: Date(timeIntervalSinceReferenceDate: Double(step)))
    }

    // MARK: Names

    private func names(_ key: String, _ other: String) -> [String] { let l = (locale.map { $0.identifier.isEmpty ? Locale(identifier: "en") : $0 } ?? Locale(identifier: "en")).held; return l.find(key) ?? l.list(other) }
    public var monthSymbols: [String] { names("Mw", "Mw") }
    public var shortMonthSymbols: [String] { names("Ma", "Ma") }
    public var veryShortMonthSymbols: [String] { names("Mn", "Mn") }
    public var standaloneMonthSymbols: [String] { names("Lw", "Mw") }
    public var shortStandaloneMonthSymbols: [String] { names("La", "Ma") }
    public var veryShortStandaloneMonthSymbols: [String] { names("Ln", "Mn") }
    public var weekdaySymbols: [String] { names("Ew", "Ew") }
    public var shortWeekdaySymbols: [String] { names("Ea", "Ea") }
    public var veryShortWeekdaySymbols: [String] { names("En", "En") }
    public var standaloneWeekdaySymbols: [String] { names("cw", "Ew") }
    public var shortStandaloneWeekdaySymbols: [String] { names("ca", "Ea") }
    public var veryShortStandaloneWeekdaySymbols: [String] { names("cn", "En") }
    public var quarterSymbols: [String] { names("Qw", "Qw") }
    public var shortQuarterSymbols: [String] { names("Qa", "Qa") }
    public var standaloneQuarterSymbols: [String] { names("qw", "Qw") }
    public var shortStandaloneQuarterSymbols: [String] { names("qa", "Qa") }
    public var eraSymbols: [String] { names("Ga", "Ga") }
    public var longEraSymbols: [String] { names("Gw", "Ga") }
    public var amSymbol: String { names("aa", "aa")[0] }
    public var pmSymbol: String { names("aa", "aa")[1] }

    private enum Keys: String, CodingKey { case identifier, locale, timeZone, firstWeekday, minimumDaysInFirstWeek, current }
    public init(from decoder: any Decoder) throws {
        let all = try decoder.container(keyedBy: Keys.self)
        if try all.decodeIfPresent(Int.self, forKey: .current) == 2 { self = .autoupdatingCurrent; return }
        self.init(identifier: try all.decode(Identifier.self, forKey: .identifier))
        locale = try all.decode(Locale.self, forKey: .locale)
        timeZone = try all.decode(TimeZone.self, forKey: .timeZone)
        firstWeekday = try all.decode(Int.self, forKey: .firstWeekday)
        minimumDaysInFirstWeek = try all.decode(Int.self, forKey: .minimumDaysInFirstWeek)
    }
    public func encode(to encoder: any Encoder) throws {
        var all = encoder.container(keyedBy: Keys.self)
        try all.encode(identifier, forKey: .identifier)
        try all.encode(locale ?? Locale(identifier: ""), forKey: .locale)
        try all.encode(timeZone, forKey: .timeZone)
        try all.encode(firstWeekday, forKey: .firstWeekday)
        try all.encode(minimumDaysInFirstWeek, forKey: .minimumDaysInFirstWeek)
        if auto { try all.encode(2, forKey: .current) }
    }
}

public struct DateComponents: Hashable, Codable, CustomStringConvertible, CustomDebugStringConvertible, Sendable {
    public typealias ReferenceType = NSDateComponents
    public var calendar: Calendar?, timeZone: TimeZone?
    public var era: Int?, year: Int?, month: Int?, day: Int?, hour: Int?, minute: Int?, second: Int?, nanosecond: Int?
    public var weekday: Int?, weekdayOrdinal: Int?, quarter: Int?, weekOfMonth: Int?, weekOfYear: Int?, yearForWeekOfYear: Int?, dayOfYear: Int?
    public var isLeapMonth: Bool?, isRepeatedDay: Bool?

    public init(calendar: Calendar? = nil, timeZone: TimeZone? = nil, era: Int? = nil, year: Int? = nil, month: Int? = nil, day: Int? = nil, hour: Int? = nil, minute: Int? = nil, second: Int? = nil, nanosecond: Int? = nil,
                weekday: Int? = nil, weekdayOrdinal: Int? = nil, quarter: Int? = nil, weekOfMonth: Int? = nil, weekOfYear: Int? = nil, yearForWeekOfYear: Int? = nil) {
        (self.calendar, self.timeZone, self.era, self.year, self.month, self.day) = (calendar, timeZone, era, year, month, day)
        (self.hour, self.minute, self.second, self.nanosecond) = (hour, minute, second, nanosecond)
        (self.weekday, self.weekdayOrdinal, self.quarter, self.weekOfMonth, self.weekOfYear, self.yearForWeekOfYear) = (weekday, weekdayOrdinal, quarter, weekOfMonth, weekOfYear, yearForWeekOfYear)
    }
    public init(calendar: Calendar? = nil, timeZone: TimeZone? = nil, era: Int? = nil, year: Int? = nil, month: Int? = nil, day: Int? = nil, hour: Int? = nil, minute: Int? = nil, second: Int? = nil, nanosecond: Int? = nil,
                weekday: Int? = nil, weekdayOrdinal: Int? = nil, quarter: Int? = nil, weekOfMonth: Int? = nil, weekOfYear: Int? = nil, yearForWeekOfYear: Int? = nil, dayOfYear: Int?) {
        self.init(calendar: calendar, timeZone: timeZone, era: era, year: year, month: month, day: day, hour: hour, minute: minute, second: second, nanosecond: nanosecond, weekday: weekday, weekdayOrdinal: weekdayOrdinal, quarter: quarter, weekOfMonth: weekOfMonth, weekOfYear: weekOfYear, yearForWeekOfYear: yearForWeekOfYear)
        self.dayOfYear = dayOfYear
    }
    public func value(for c: Calendar.Component) -> Int? {
        switch c {
        case .era: return era
        case .year: return year
        case .month: return month
        case .day: return day
        case .hour: return hour
        case .minute: return minute
        case .second: return second
        case .nanosecond: return nanosecond
        case .weekday: return weekday
        case .weekdayOrdinal: return weekdayOrdinal
        case .quarter: return quarter
        case .weekOfMonth: return weekOfMonth
        case .weekOfYear: return weekOfYear
        case .yearForWeekOfYear: return yearForWeekOfYear
        case .dayOfYear: return dayOfYear
        default: return nil
        }
    }
    public mutating func setValue(_ v: Int?, for c: Calendar.Component) {
        switch c {
        case .era: era = v
        case .year: year = v
        case .month: month = v
        case .day: day = v
        case .hour: hour = v
        case .minute: minute = v
        case .second: second = v
        case .nanosecond: nanosecond = v
        case .weekday: weekday = v
        case .weekdayOrdinal: weekdayOrdinal = v
        case .quarter: quarter = v
        case .weekOfMonth: weekOfMonth = v
        case .weekOfYear: weekOfYear = v
        case .yearForWeekOfYear: yearForWeekOfYear = v
        case .dayOfYear: dayOfYear = v
        default: break
        }
    }
    public var date: Date? { calendar?.date(from: self) }
    public var isValidDate: Bool { calendar.map { isValidDate(in: $0) } ?? false }
    /// Whether a day there is called just this.
    public func isValidDate(in c: Calendar) -> Bool {
        if let n = nanosecond, n < 0 || n >= 1_000_000_000 { return false }
        var own = self
        own.nanosecond = nil
        guard let d = c.date(from: own) else { return false }
        var c = c
        if let t = timeZone { c.timeZone = t }
        return Calendar.Component.counted.allSatisfy { one in own.value(for: one).map { $0 == c.component(one, from: d) } ?? true }
    }
    public var description: String {
        var out = ""
        if let c = calendar { out += "calendar: \(c) " }
        if let t = timeZone { out += "timeZone: \(t) " }
        for (name, v) in [("era", era), ("year", year), ("month", month), ("day", day), ("hour", hour), ("minute", minute), ("second", second), ("nanosecond", nanosecond), ("weekday", weekday), ("weekdayOrdinal", weekdayOrdinal), ("quarter", quarter),
                          ("weekOfMonth", weekOfMonth), ("weekOfYear", weekOfYear), ("dayOfYear", dayOfYear), ("yearForWeekOfYear", yearForWeekOfYear)] { if let v { out += "\(name): \(v) " } }
        if let l = isLeapMonth { out += "isLeapMonth: \(l) " }
        if let r = isRepeatedDay { out += "isRepeatedDay: \(r) " }
        return out
    }
    public var debugDescription: String { description }
}

open class NSDateComponents: NSObject, NSCopying, @unchecked Sendable {
    var held: DateComponents
    public override init() { held = DateComponents() }
    init(_ c: DateComponents) { held = c }
    public func copy(with zone: NSZone? = nil) -> Any { NSDateComponents(held) }
    open var calendar: Calendar? { get { held.calendar } set { held.calendar = newValue } }
    open var timeZone: TimeZone? { get { held.timeZone } set { held.timeZone = newValue } }
    open var year: Int { get { held.year ?? NSDateComponentUndefined } set { held.year = newValue } }
    open var month: Int { get { held.month ?? NSDateComponentUndefined } set { held.month = newValue } }
    open var day: Int { get { held.day ?? NSDateComponentUndefined } set { held.day = newValue } }
    open var hour: Int { get { held.hour ?? NSDateComponentUndefined } set { held.hour = newValue } }
    open var minute: Int { get { held.minute ?? NSDateComponentUndefined } set { held.minute = newValue } }
    open var second: Int { get { held.second ?? NSDateComponentUndefined } set { held.second = newValue } }
    open var weekday: Int { get { held.weekday ?? NSDateComponentUndefined } set { held.weekday = newValue } }
    open var date: Date? { held.date }
    open override func isEqual(_ o: Any?) -> Bool { (o as? NSDateComponents)?.held == held }
    open override var hash: Int { held.hashValue }
}
public let NSDateComponentUndefined = Int.max
extension DateComponents: ObjectBridged { public func _bridgeToObjectiveC() -> NSDateComponents { NSDateComponents(self) }; public static func from(_ o: NSDateComponents) -> DateComponents? { o.held } }

open class NSCalendar: NSObject, NSCopying, @unchecked Sendable {
    let held: Calendar
    init(_ c: Calendar) { held = c }
    public func copy(with zone: NSZone? = nil) -> Any { self }
    open class var current: Calendar { .current }
    open override func isEqual(_ o: Any?) -> Bool { (o as? NSCalendar)?.held == held }
    open override var hash: Int { held.hashValue }
}
extension Calendar: ObjectBridged { public func _bridgeToObjectiveC() -> NSCalendar { NSCalendar(self) }; public static func from(_ o: NSCalendar) -> Calendar? { o.held } }
extension NSNotification.Name {
    public static let NSCalendarDayChanged = NSNotification.Name("NSCalendarDayChangedNotification"), NSSystemClockDidChange = NSNotification.Name("NSSystemClockDidChangeNotification"), NSSystemTimeZoneDidChange = NSNotification.Name("NSSystemTimeZoneDidChangeNotification")
}
