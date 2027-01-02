// The Gregorian calendar and ISO 8601's, and those that only count its years from elsewhere.

public struct Calendar: Hashable, Codable, CustomStringConvertible, CustomDebugStringConvertible, Sendable {
    public typealias ReferenceType = NSCalendar
    public enum Component: Hashable, Codable, Sendable, CaseIterable {
        case era, year, month, day, hour, minute, second, weekday, weekdayOrdinal, quarter, weekOfMonth, weekOfYear, yearForWeekOfYear, nanosecond, calendar, timeZone, isLeapMonth, isRepeatedDay, dayOfYear
        /// Those with a number, the largest first.
        static let counted: [Component] = [.era, .year, .yearForWeekOfYear, .quarter, .month, .weekOfYear, .weekOfMonth, .day, .weekday, .weekdayOrdinal, .dayOfYear, .hour, .minute, .second, .nanosecond]
    }
    public enum Identifier: String, Hashable, Codable, Sendable, CustomDebugStringConvertible {
        case gregorian, buddhist, chinese, coptic, ethiopicAmeteMihret, ethiopicAmeteAlem, hebrew, iso8601, indian, islamic, islamicCivil, japanese, persian, republicOfChina, islamicTabular, islamicUmmAlQura
        @available(iOS 26, *) case bangla, dangi, gujarati, kannada, malayalam, marathi, odia, tamil, telugu, vietnamese, vikram
        public var debugDescription: String { self == .ethiopicAmeteAlem ? "ethioaa" : cldr }
        var cldr: String { self == .gregorian ? "gregorian" : self == .republicOfChina ? "roc" : self == .islamicCivil ? "islamic-civil" : self == .islamicTabular ? "islamic-tbla" : self == .islamicUmmAlQura ? "islamic-umalqura" : self == .ethiopicAmeteMihret ? "ethiopic" : self == .ethiopicAmeteAlem ? "ethiopic-amete-alem" : rawValue }
        init?(cldr s: String) {
            let all: [Identifier] = [.gregorian, .buddhist, .chinese, .coptic, .ethiopicAmeteMihret, .ethiopicAmeteAlem, .hebrew, .iso8601, .indian, .islamic, .islamicCivil, .japanese, .persian, .republicOfChina, .islamicTabular, .islamicUmmAlQura, .bangla, .dangi, .gujarati, .kannada, .malayalam, .marathi, .odia, .tamil, .telugu, .vietnamese, .vikram]
            self = s == "ethioaa" ? .ethiopicAmeteAlem : s == "islamicc" ? .islamicCivil : all.first { $0.cldr == s } ?? .gregorian
        }
    }
    public enum MatchingPolicy: Hashable, Codable, Sendable { case nextTime, nextTimePreservingSmallerComponents, previousTimePreservingSmallerComponents, strict }
    public enum RepeatedTimePolicy: Hashable, Codable, Sendable { case first, last }
    public enum SearchDirection: Hashable, Codable, Sendable { case forward, backward }

    public let identifier: Identifier
    public var locale: Locale?
    private var zone: TimeZone?
    private var first: Int?, days: Int?
    private var auto = false
    /// What is before 15 October 1582 is of the Julian calendar, and so has Apple's ISO 8601.
    var julian: Bool { turn == nil }
    /// The year in which a DateFormatter was told that the Gregorian calendar began. Whatever it is, an iPhone counts the days of all times by it; only which years have a 29 February goes by the other before.
    var turn: Int?

    public init(identifier: Identifier) {
        self.identifier = identifier
        locale = Locale(identifier: identifier == .iso8601 ? "en_001" : "")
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

    /// The years go on from one era to the next, and the months of a year are counted one after the other.
    struct Parts { var year = 0, month = 0, day = 0, ofYear = 0, weekday = 0 }
    var almanac: Almanac? { Almanac(identifier) }
    func parts(_ day: Int) -> Parts {
        if let almanac {
            let (y, year) = almanac.find(day)
            var m = 1, d = day - year.start
            while d >= year.length(m) { d -= year.length(m); m += 1 }
            return Parts(year: y, month: m, day: d + 1, ofYear: day - year.start + 1, weekday: Civil.weekday(day))
        }
        let (y, m, d) = Civil.date(day, julian: julian)
        return Parts(year: y, month: m, day: d, ofYear: day - Civil.day(y, 1, 1, julian: julian) + 1, weekday: Civil.weekday(day))
    }
    func length(ofYear y: Int) -> Int { almanac?.year(y).length ?? Civil.day(y + 1, 1, 1, julian: julian) - Civil.day(y, 1, 1, julian: julian) }
    func length(_ y: Int, _ m: Int) -> Int { almanac?.year(y).length(m) ?? (julian && y == 1582 && m == 10 ? 21 : Civil.length(y, m, julian: julian)) }
    /// How many months a year has, with one that only other years have.
    func months(_ y: Int) -> Int { almanac?.year(y).months ?? 12 }
    /// The first day of a month, which may be one after the year's last.
    func first(_ y: Int, _ m: Int = 1) -> Int {
        guard let almanac else { return Civil.day(m > 12 ? y + 1 : y, m > 12 ? m - 12 : m, 1, julian: julian) }
        let year = almanac.year(y)
        return m > year.months ? year.start + year.length : year.first(m)
    }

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
        let one = first(year), into = (Civil.weekday(one) - firstWeekday + 7) % 7
        return one - into + (7 - into >= minimumDaysInFirstWeek ? 0 : 7) + (w - 1) * 7
    }

    // Eras and years as each calendar counts them.
    private func said(_ year: Int, _ day: Int) -> (era: Int, year: Int) {
        switch identifier {
        case .japanese: let all = Calendar.eras, e = all.last { $0.start <= day } ?? all[0]; return (e.era, year - e.year + 1)
        // Cycles of sixty years.
        case .chinese: return (Civil.floor(year - 1, 60) + 1, year - 1 - Civil.floor(year - 1, 60) * 60 + 1)
        case .ethiopicAmeteAlem: return (0, year + 5500)
        case .ethiopicAmeteMihret: return year > 0 ? (1, year) : (0, year + 5500)
        case .hebrew, .indian, .persian, .islamic, .islamicCivil, .islamicTabular, .islamicUmmAlQura: return (0, year)
        case .buddhist: return (0, year + 543)
        case .republicOfChina: return year > 1911 ? (1, year - 1911) : (0, 1912 - year)
        case .iso8601: return (year > 0 ? 1 : 0, year > 0 ? year : 1 - year)
        default: return year > 0 ? (1, year) : (0, 1 - year)
        }
    }
    /// When each era of Japan began, the latest last.
    private static let eras: [(era: Int, year: Int, start: Int)] = LocaleText.world("eras").compactMap { one in
        let kv = one.split(separator: "~"), d = kv[1].split(separator: ",").compactMap { Int($0) }
        return d.count == 3 ? (Int(kv[0])!, d[0], Civil.day(d[0], d[1], d[2], julian: true)) : nil
    }
    private func year(_ era: Int?, _ y: Int) -> Int {
        switch identifier {
        case .japanese: let all = Calendar.eras; return y + ((era.flatMap { n in all.first { $0.era == n } } ?? all.last!).year - 1)
        case .chinese: return ((era ?? 1) - 1) * 60 + y
        case .ethiopicAmeteAlem: return y - 5500
        case .ethiopicAmeteMihret: return era == 0 ? y - 5500 : y
        case .hebrew, .indian, .persian, .islamic, .islamicCivil, .islamicTabular, .islamicUmmAlQura: return y
        case .buddhist: return y - 543
        case .republicOfChina: return era == 0 ? 1912 - y : y + 1911
        default: return era == 0 ? 1 - y : y
        }
    }

    /// What a month is called by its number, and whether it is a leap one, which has the number of the one before it.
    func month(_ p: Parts) -> (number: Int, leap: Bool) {
        guard identifier == .chinese, let leap = almanac?.year(p.year).leap, leap > 0 else { return (p.month, false) }
        return (p.month >= leap ? p.month - 1 : p.month, p.month == leap)
    }
    /// Where the month of that number is in a year. A leap one that isn't there is the next.
    private func place(_ year: Int, _ number: Int, _ isLeap: Bool) -> Int {
        guard identifier == .chinese, let leap = almanac?.year(year).leap else { return number }
        return isLeap || leap > 0 && number >= leap ? number + 1 : number
    }

    /// Ours and ISO's, which an iPhone reckons by rules of its own; the others it leaves to ICU.
    var ours: Bool { identifier == .gregorian || identifier == .iso8601 }
    /// Those with our months and days, whose years begin elsewhere.
    private var alike: Bool { ours || almanac == nil }
    /// The months that a year has: in most Hebrew ones there is no Adar I.
    private func real(_ y: Int) -> Int { identifier == .hebrew && length(y, 6) == 0 ? 12 : months(y) }
    /// Which quarter of the year it is, and its first and last month. The Hebrew ones are counted from Nisan, and the month of a few days is of the last.
    private func quarter(_ p: Parts) -> (number: Int, from: Int, to: Int) {
        let n = month(p).number, i = identifier == .hebrew ? n < 4 ? 0 : n < 8 ? 1 : n < 11 ? 2 : 3 : min((n - 1) / 3, 3), from = i * 3 + 1
        switch identifier {
        case .hebrew: return ((i + 2) % 4 + 1, i < 2 ? from : from + 1, i == 1 && length(p.year, 6) > 0 ? 6 : from + (i == 0 ? 2 : 3))
        case .chinese: let m = place(p.year, from, false); return (i + 1, m, m + 2)
        default: return (i + 1, from, i == 3 ? months(p.year) : from + 2)
        }
    }
    /// Where an iPhone knows of no year of weeks.
    private func weekless(_ p: Parts) -> Bool { identifier == .chinese || identifier == .republicOfChina && p.year < 1912 }
    /// An era from its start to the next one's.
    private func era(_ p: Parts, _ day: Int) -> DateInterval? {
        let long = 4_398_046_511_104.0
        func at(_ day: Int) -> Date { Date(timeIntervalSinceReferenceDate: Double(start(ofDay: day))) }
        switch identifier {
        case .gregorian, .iso8601: return p.year > 0 ? DateInterval(start: Date(timeIntervalSinceReferenceDate: -63_113_904_000), duration: long) : nil
        case .japanese:
            let all = Calendar.eras, i = all.lastIndex { $0.start <= day } ?? 0
            guard i + 1 < all.count else { return DateInterval(start: at(all[i].start), duration: long) }
            // It ends with the day that it began with, in its last year.
            let one = parts(all[i].start)
            return DateInterval(start: at(all[i].start), end: at(first(all[i + 1].year, one.month) + one.day - 1))
        case .chinese: let one = p.year - said(p.year, day).year + 1; return DateInterval(start: at(first(one)), end: at(first(one + 60)))
        case .republicOfChina, .coptic, .ethiopicAmeteMihret:
            let one = at(first(year(1, 1)))
            return DateInterval(start: said(p.year, day).era == 0 ? one - long : one, duration: long)
        case .islamic, .islamicUmmAlQura: return DateInterval(start: at(-503_472), duration: long)
        default: return DateInterval(start: at(first(year(0, 1)) + (identifier == .persian ? 1 : 0)), duration: long)
        }
    }

    /// The year that a week belongs to, as it is said: that of ours in calendars that count theirs otherwise.
    func ofWeeks(_ year: Int) -> Int { identifier == .chinese ? year - 2637 : identifier == .ethiopicAmeteAlem ? year + 5500 : year }
    private func ofWeeks(said year: Int) -> Int { identifier == .chinese ? year + 2637 : identifier == .ethiopicAmeteAlem ? year - 5500 : year }
    /// The year of ours in which one begins, by and large.
    func related(_ year: Int) -> Int {
        switch identifier {
        case .chinese: return year - 2637
        case .hebrew: return year - 3760
        case .coptic: return year + 284
        case .ethiopicAmeteMihret: return year + 8
        case .ethiopicAmeteAlem: return year + 5508
        case .indian: return year + 79
        case .persian: return year + 622
        case .islamic, .islamicCivil, .islamicTabular, .islamicUmmAlQura:
            // Good from 1846 to 2138, as ICU reckons it.
            if year >= 1397 { let (n, rest) = (year - 1397).quotientAndRemainder(dividingBy: 67); return year + 579 - 2 * n - (rest >= 33 ? 1 : 0) }
            let (n, rest) = (year - 1396).quotientAndRemainder(dividingBy: 67)
            return year + 579 - 2 * (n - 1) - (-rest <= 33 ? 1 : 0)
        default: return year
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
            case .era: out.era = said(p.year, w.day).era
            case .year: out.year = said(p.year, w.day).year
            case .month: (out.month, out.isLeapMonth) = month(p)
            case .day: out.day = p.day
            case .hour: out.hour = w.second / 3600
            case .minute: out.minute = w.second / 60 % 60
            case .second: out.second = w.second % 60
            case .weekday: out.weekday = p.weekday
            case .weekdayOrdinal: out.weekdayOrdinal = (p.day - 1) / 7 + 1
            // Of the others an iPhone says none.
            case .quarter: out.quarter = ours ? (p.month - 1) / 3 + 1 : 0
            case .weekOfMonth: out.weekOfMonth = week(p.day, p.weekday)
            case .weekOfYear: out.weekOfYear = weekOfYear(p).week
            case .yearForWeekOfYear: out.yearForWeekOfYear = ofWeeks(weekOfYear(p).year)
            case .nanosecond: out.nanosecond = Calendar.part(d)
            case .calendar: out.calendar = self
            case .timeZone: out.timeZone = timeZone
            case .isLeapMonth: out.isLeapMonth = month(p).leap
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
        var y = c.year == nil ? c.yearForWeekOfYear.map { ofWeeks(said: $0) } ?? year(c.era, 1) : year(c.era, c.year!), m = c.month ?? 1
        if almanac != nil { m = place(y, m, c.isLeapMonth == true) }
        while m < 1 { y -= 1; m += real(y) }
        while m > months(y) { m -= real(y); y += 1 }
        if length(y, m) == 0 { m += 1 }
        let one = self.first(y, m)
        func first(_ weekday: Int, from day: Int) -> Int { day + (weekday - Civil.weekday(day) + 7) % 7 }
        /// The day of a week that starts there.
        func inWeek(_ start: Int, _ weekday: Int?) -> Int { start + ((weekday ?? firstWeekday) - firstWeekday + 7) % 7 }
        let day: Int
        if let d = c.day { day = almanac == nil && d >= 1 && d <= 31 ? Civil.day(y, m, min(d, length(y, m)), julian: julian) + max(0, d - length(y, m)) : one + d - 1 }
        else if let w = c.weekOfYear, c.weekday != nil || c.yearForWeekOfYear != nil || c.year == nil && c.month == nil { day = inWeek(start(ofWeek: w, c.yearForWeekOfYear.map { ofWeeks(said: $0) } ?? y), c.weekday) }
        else if let w = c.weekOfMonth, c.weekday != nil {
            let into = (Civil.weekday(one) - firstWeekday + 7) % 7
            day = inWeek(one - into + (7 - into >= minimumDaysInFirstWeek ? 0 : 7) + (w - 1) * 7, c.weekday)
        } else if let d = c.dayOfYear { day = self.first(y) + d - 1 }
        else if let n = c.weekdayOrdinal {
            let weekday = c.weekday ?? firstWeekday
            if n >= 0 { day = first(weekday, from: one) + (n - 1) * 7 } else { let last = one + length(y, m) - 1; day = last - (Civil.weekday(last) - weekday + 7) % 7 + (n + 1) * 7 }
        } else if c.yearForWeekOfYear != nil, c.year == nil { day = inWeek(start(ofWeek: 1, ofWeeks(said: c.yearForWeekOfYear!)), c.weekday) }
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
        case .year, .month:
            if almanac != nil { return moved(d, c, n) }
            let w = wall(d), p = parts(w.day), months = p.year * 12 + p.month - 1 + n * (c == .year ? 12 : 1)
            let y = Civil.floor(months, 12), m = months - y * 12 + 1
            return moved(d, w, to: Civil.day(y, m, min(p.day, Civil.length(y, m, julian: julian)), julian: julian))
        case .yearForWeekOfYear where identifier != .chinese:
            // Before the Republic an iPhone goes the other way.
            let w = wall(d), p = parts(w.day), at = weekOfYear(p), y = at.year + (identifier == .republicOfChina && p.year < 1912 ? -n : n)
            return moved(d, w, to: start(ofWeek: at.week, y) + (p.weekday - firstWeekday + 7) % 7)
        case .era where turning: return turned(d, to: { min(max($0 + n, 0), $1 - 1) })
        // Neither eras nor quarters are added by Apple's, which gives the date back.
        default: return d
        }
    }
    /// Whether there are eras to go from one to another.
    private var turning: Bool { identifier == .japanese || identifier == .republicOfChina || identifier == .chinese }
    /// The same year, month and day of another era.
    private func turned(_ d: Date, to other: (Int, Int) -> Int) -> Date {
        let w = wall(d), p = parts(w.day), (era, n) = said(p.year, w.day), new = other(era, identifier == .japanese ? Calendar.eras.count : identifier == .chinese ? 83334 : 2)
        return new == era ? d : moved(d, w, to: first(year(new, n), p.month) + p.day - 1)
    }
    /// Years and months of other lengths: a year later is the month of that number, a month later the next one that the year has.
    private func moved(_ d: Date, _ c: Component, _ n: Int) -> Date {
        let w = wall(d), p = parts(w.day)
        var y = p.year, m = p.month
        if c == .year {
            let (number, leap) = month(p)
            y += n; m = place(y, number, leap)
            if m > months(y) { y += 1; m = 1 }
            if length(y, m) == 0 { m += 1 }
        } else {
            var left = n, year = almanac!.year(y)
            while left != 0 {
                m += n > 0 ? 1 : -1
                if m > year.months { y += 1; year = almanac!.year(y); m = 1 } else if m < 1 { y -= 1; year = almanac!.year(y); m = year.months }
                if year.length(m) > 0 { left += n > 0 ? -1 : 1 }
            }
        }
        return moved(d, w, to: first(y, m) + min(p.day, length(y, m)) - 1)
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
        case .nanosecond: return d + Double(n) * 1e-9
        case .day: return moved(d, w, to: w.day - p.day + 1 + round(p.day - 1 + n, length(p.year, p.month)))
        case .dayOfYear: return moved(d, w, to: w.day - p.ofYear + 1 + round(p.ofYear - 1 + n, length(ofYear: p.year)))
        case .weekday: let into = (p.weekday - firstWeekday + 7) % 7; return moved(d, w, to: w.day - into + round(into + n, 7))
        case .month where identifier == .chinese:
            // Round in twelve or thirteen, as there are from one winter solstice to the next, which is in the eleventh month.
            func leap(_ y: Int) -> Int { let l = almanac!.year(y).leap; return l == 0 ? 0 : l - 1 }
            let (number, isLeap) = month(p), other = number > 10 ? leap(p.year + 1) : leap(p.year - 1), here = leap(p.year)
            let long = here > 0 && (here > 10) == (number > 10) || other > 0 && (other > 10) != (number > 10)
            let m = number - 1 + (isLeap || long && here > 0 && here < number ? 1 : 0)
            return add(c, round(m + n, long ? 13 : 12) - m, to: d)
        case .month:
            let all = (1...months(p.year)).filter { length(p.year, $0) > 0 }, m = all[round(all.firstIndex(of: p.month)! + n, all.count)]
            return moved(d, w, to: first(p.year, m) + min(p.day, length(p.year, m)) - 1)
        case .era where turning: return turned(d, to: { round($0 + n, $1) })
        case .year where turning:
            // An era that has an end is gone round in, in another there is nothing before its first year.
            let (era, now) = said(p.year, w.day), all = Calendar.eras
            let most = identifier == .chinese ? 60 : identifier == .japanese ? all.firstIndex { $0.era == era }.flatMap { $0 + 1 < all.count ? all[$0 + 1].year - all[$0].year + 1 : nil } : nil
            let new = most.map { round(now + n - 1, $0) + 1 } ?? max(now + (era == 0 ? -n : n), 1)
            return add(c, year(era, new) - p.year, to: d)
        case .weekdayOrdinal:
            let first = (p.day - 1) % 7, count = (length(p.year, p.month) - 1 - first) / 7 + 1
            return d + Double(round((p.day - 1) / 7 + n, count) - (p.day - 1) / 7) * 604800
        case .weekOfYear where !alike:
            // As with the weeks of a month below.
            let into = (p.weekday - firstWeekday + 7) % 7, head = ((into - p.ofYear + 1) % 7 + 7) % 7, last = length(ofYear: p.year)
            let from = 7 - head < minimumDaysInFirstWeek ? 8 - head : 1 - head, to = last + 7 - (last - p.ofYear + into) % 7
            return moved(d, w, to: w.day - p.ofYear + min(max(round(p.ofYear + n * 7 - from, to - from) + from, 1), last))
        case .weekOfYear:
            // The year's last week is found as ICU does, which gives one more or one less than there are in some calendars.
            let at = weekOfYear(p), day = p.ofYear + (at.year < p.year ? length(ofYear: at.year) : at.year > p.year ? -length(ofYear: p.year) : 0)
            var to = at.week + n
            if to < 1 || to > 52 {
                var last = length(ofYear: at.year)
                let into = round(last - day + p.weekday - firstWeekday, 7)
                if 6 - into >= minimumDaysInFirstWeek { last -= 7 }
                let weeks = week(last, into + 1)
                to = (to + weeks - 1) % weeks + 1
            }
            return moved(d, w, to: w.day + 7 * (to - at.week))
        case .weekOfMonth:
            // Whole weeks of the month, whose first and last may be short: a day that isn't in them is its first or last.
            let into = (p.weekday - firstWeekday + 7) % 7, head = ((into - p.day + 1) % 7 + 7) % 7, last = length(p.year, p.month)
            let from = 7 - head < minimumDaysInFirstWeek ? 8 - head : 1 - head, to = last + 7 - (last - p.day + into) % 7
            return moved(d, w, to: w.day - p.day + min(max(round(p.day + n * 7 - from, to - from) + from, 1), last))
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
        if c == .era, turning {
            func era(_ d: Date) -> Int { let w = wall(d); return said(parts(w.day).year, w.day).era }
            let n = era(b) - era(a)
            return (n, add(c, n, to: a))
        }
        switch c {
        case .nanosecond: let n = (gap * 1e9).rounded(.towardZero); return (Int(max(min(n, 9e18), -9e18)), b)
        case .second: unit = 1
        case .minute: unit = 60
        case .hour: unit = 3600
        case .day, .weekday, .dayOfYear: unit = 86400
        case .weekOfYear, .weekOfMonth, .weekdayOrdinal: unit = 604800
        case .month: unit = 2_629_746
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
        // Where there is no year of weeks an iPhone leaves it at that.
        if all.contains(.yearForWeekOfYear), weekless(parts(wall(a).day)) { for c in Component.counted where all.contains(c) { out.setValue(0, for: c) }; return out }
        for c in Component.counted where all.contains(c) { let (n, next) = count(c, at, b); at = next; out.setValue(n, for: c) }
        if all.contains(.calendar) { out.calendar = self }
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
        switch c {
        case .era: return era(p, w.day)
        case .year: return days(first(p.year), first(p.year + 1))
        case .quarter: let q = quarter(p); return days(first(p.year, q.from), first(p.year, q.to + 1))
        case .month: return days(first(p.year, p.month), first(p.year, p.month + 1))
        case .yearForWeekOfYear:
            if weekless(p) { return nil }
            let y = weekOfYear(p).year
            return days(start(ofWeek: 1, y), start(ofWeek: 1, y + 1))
        case .weekOfYear, .weekOfMonth: let from = w.day - (p.weekday - firstWeekday + 7) % 7; return days(from, from + 7)
        case .day, .weekday, .weekdayOrdinal, .dayOfYear: return days(w.day, w.day + 1)
        // An hour is one of the wall's, whose offset may not be of whole hours.
        case .hour: return DateInterval(start: Date(timeIntervalSinceReferenceDate: Double(d.seconds - w.second % 3600)), duration: 3600)
        case .minute: return DateInterval(start: Date(timeIntervalSinceReferenceDate: Double(Civil.floor(d.seconds, 60) * 60)), duration: 60)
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

    /// The least and the most that the other calendars have of something, as ICU tells it.
    private func limits(_ c: Component) -> (Range<Int>, Range<Int>)? {
        let few = [.coptic, .ethiopicAmeteMihret, .ethiopicAmeteAlem].contains(identifier), alike = alike
        let moon = [.islamic, .islamicCivil, .islamicTabular, .islamicUmmAlQura].contains(identifier), both = identifier == .chinese || identifier == .hebrew, all = -5_000_000..<5_000_001
        switch c {
        case .era:
            let n = identifier == .japanese ? 0..<Calendar.eras.count : identifier == .chinese ? 1..<83334 : identifier == .coptic || identifier == .ethiopicAmeteMihret || identifier == .republicOfChina ? 0..<2 : 0..<1
            return (n, n)
        case .year: return identifier == .japanese ? (1..<2, 1..<142665) : alike ? (1..<140743, 1..<144684) : identifier == .chinese ? (1..<61, 1..<61) : few || moon ? (1..<5_000_001, 1..<5_000_001) : (all, all)
        case .month: let n = few || identifier == .hebrew ? 1..<14 : 1..<13; return (n, n)
        case .day: return alike ? (1..<29, 1..<32) : (1..<(few ? 6 : identifier == .indian ? 31 : 30), 1..<(few || both ? 31 : 32))
        case .weekdayOrdinal: return identifier == .persian ? (1..<6, 1..<6) : (-1..<(alike ? 5 : few ? 2 : 6), -1..<6)
        case .weekOfMonth: return (1..<(alike ? 5 : few ? 2 : 6), minimumDaysInFirstWeek == 1 ? 1..<7 : 0..<6)
        case .weekOfYear: return identifier == .chinese ? (1..<51, 1..<56) : identifier == .hebrew ? (1..<52, 1..<57) : moon ? (1..<51, 1..<52) : (1..<53, 1..<54)
        case .yearForWeekOfYear: return alike ? (-140742..<140743, -140742..<144684) : moon ? (1..<5_000_001, 1..<5_000_001) : (all, all)
        case .dayOfYear: return both ? (1..<354, 1..<386) : moon ? (1..<355, 1..<356) : (1..<366, 1..<367)
        default: return nil
        }
    }
    public func minimumRange(of c: Component) -> Range<Int>? {
        if !ours, let l = limits(c) { return l.0 }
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
        if !ours, let l = limits(c) { return l.1 }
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
        case .weekOfMonth: return minimumDaysInFirstWeek == 1 ? 1..<7 : 0..<6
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
        if !ours, a == .weekday, b == .dayOfYear { return 1..<8 }
        guard Calendar.size(a) < Calendar.size(b), b != .weekdayOrdinal else { return nil }
        let p = parts(wall(d).day), quarter = quarter(p), months = (b == .year ? 1...months(p.year) : quarter.from...quarter.to).filter { length(p.year, $0) > 0 }
        func days(_ c: Component) -> Int { Int((dateInterval(of: c, for: d)!.duration / 86400).rounded()) }
        switch (a, b) {
        case (.weekdayOrdinal, .era): return 1..<6
        case (.hour, _), (.minute, _), (.second, _), (.nanosecond, _), (_, .era) where a != .yearForWeekOfYear && a != .dayOfYear: return maximumRange(of: a)
        case (.month, .year): return maximumRange(of: .month)
        case (.month, .quarter): func number(_ m: Int) -> Int { month(Parts(year: p.year, month: m)).number }; return number(quarter.from)..<number(quarter.to) + 1
        case (.quarter, .year): return identifier == .hebrew ? 3..<3 : 1..<5
        case (.day, .month): return 1..<length(p.year, p.month) + 1
        case (.day, .year), (.dayOfYear, .year): return 1..<length(ofYear: p.year) + 1
        case (.day, .quarter): return 1..<days(.quarter) + 1
        case (.day, .weekOfMonth):
            // The part of the week that is in the month.
            let from = p.day - (p.weekday - firstWeekday + 7) % 7
            return max(1, from)..<min(from + 7, length(p.year, p.month) + 1)
        case (.weekday, .day), (.weekday, .weekdayOrdinal), (.weekday, .dayOfYear): return nil
        case (.day, .yearForWeekOfYear) where !ours, (.weekdayOrdinal, .yearForWeekOfYear) where !ours:
            // Those of all months that the year of weeks has something of.
            guard let all = dateInterval(of: b, for: d) else { return nil }
            let end = wall(all.end).day
            var at = parts(wall(all.start).day), n = 0
            while first(at.year, at.month) < end {
                let long = length(at.year, at.month)
                n += a == .day ? long : (long + 6) / 7
                at = parts(first(at.year, at.month) + long)
            }
            return 1..<n + 1
        case (.weekday, _): return 1..<8
        case (.weekdayOrdinal, .month): return 1..<(length(p.year, p.month) + 6) / 7 + 1
        case (.weekOfMonth, .month): let one = parts(first(p.year, p.month)), n = length(p.year, p.month); return week(1, one.weekday)..<week(n, (one.weekday + n - 2) % 7 + 1) + 1
        case (.weekdayOrdinal, .year), (.weekdayOrdinal, .quarter), (.weekOfMonth, .year), (.weekOfMonth, .quarter):
            // Those of each month, one after the other.
            var n = 0, from = 1
            for m in months {
                let last = length(p.year, m), one = Civil.weekday(first(p.year, m))
                if a == .weekdayOrdinal { n += (last + 6) / 7 } else { n += week(last, (one + last - 2) % 7 + 1); let low = week(1, one); if m == months[0] { n += 1 - low }; from = min(from, low) }
            }
            return from..<n + from
        case (.weekOfYear, .yearForWeekOfYear):
            if weekless(p) { return nil }
            let y = weekOfYear(p).year
            return 1..<(start(ofWeek: 1, y + 1) - start(ofWeek: 1, y)) / 7 + 1
        case (.weekOfYear, .year), (.weekOfYear, .quarter), (.weekOfYear, .month):
            // Counted from the first of January, also the days that are of a week of another year.
            let m = b == .month ? p.month : months[0], end = b == .month ? m : months.last!
            let one = parts(first(p.year, m)), last = parts(first(p.year, end + 1) - 1)
            return week(one.ofYear, one.weekday)..<week(last.ofYear, last.weekday) + 1
        default: return nil
        }
    }
    public func ordinality(of a: Component, in b: Component, for d: Date) -> Int? {
        guard Calendar.size(a) < Calendar.size(b), b != .weekdayOrdinal else { return nil }
        let w = wall(d), p = parts(w.day)
        // That of an era is at 0 h of Greenwich, on what was 3 January of the year 1.
        let eve = b != .era ? d : ours ? Date(timeIntervalSinceReferenceDate: -63_113_904_000) : era(p, w.day)!.start
        /// Whole days gone by since the start of what is `b`, counted with the clock and not on the wall when that is what Apple's does.
        func day() -> Int? {
            switch b {
            case .era: return Civil.floor(Int(d.timeIntervalSince(eve).rounded(.down)), 86400)
            case .quarter: return dateInterval(of: b, for: d).map { Civil.floor(Int(d.timeIntervalSince($0.start).rounded(.down)), 86400) }
            case .year: return p.ofYear - 1
            case .month: return p.day - 1
            case .weekOfYear, .weekOfMonth: return (p.weekday - firstWeekday + 7) % 7
            case .yearForWeekOfYear: return w.day - start(ofWeek: 1, weekOfYear(p).year)
            default: return 0
            }
        }
        switch a {
        case .year: return b == .era ? said(p.year, w.day).year : nil
        case .yearForWeekOfYear: return b == .era ? ofWeeks(weekOfYear(p).year) : nil
        case .month:
            func place(_ p: Parts) -> Int { identifier == .hebrew && p.month > 6 && length(p.year, 6) == 0 ? p.month - 1 : p.month }
            if b == .quarter { let from = Parts(year: p.year, month: quarter(p).from); return 1 + (identifier == .chinese ? month(p).number - month(from).number : place(p) - place(from)) }
            guard b == .era else { return b == .year ? month(p).number : nil }
            let from = wall(eve), of = identifier == .islamic ? Parts(year: 0, month: 12, day: 30) : parts(from.day)
            func before(_ y: Int) -> Int { identifier == .hebrew ? Civil.floor(235 * y - 234, 19) : y * months(p.year) }
            let years = identifier == .chinese ? (of.year..<p.year).reduce(0) { $0 + months($1) } : before(p.year) - before(of.year)
            return years + place(p) - place(of) + ((p.day, w.second) < (of.day, from.second) ? 0 : 1)
        case .quarter:
            if b == .yearForWeekOfYear { return nil }
            return b == .era ? (said(p.year, w.day).year - 1) * 4 + quarter(p).number : quarter(p).number
        case .dayOfYear where !ours && b != .year: return nil
        case .dayOfYear: return b == .year || b == .quarter || b == .yearForWeekOfYear ? day()! + 1 : nil
        case .day: return day().map { $0 + 1 }
        case .weekday, .weekdayOrdinal:
            if b == .weekOfYear || b == .weekOfMonth { return a == .weekday ? day()! + 1 : nil }
            if b == .era, !ours { unready("the number of a week in an era of the calendar \(identifier.cldr)") }
            return day().map { $0 / 7 + 1 }
        case .weekOfYear, .weekOfMonth:
            if b == .era {
                if !ours { unready("the number of a week in an era of the calendar \(identifier.cldr)") }
                let first = wall(eve).day
                return Civil.floor(w.day - (p.weekday - firstWeekday + 7) % 7 - first + (parts(first).weekday - firstWeekday + 7) % 7, 7) + 1
            }
            if a == .weekOfYear && b == .month || a == .weekOfMonth && (b == .year || b == .yearForWeekOfYear) { return nil }
            if b == .yearForWeekOfYear { return day()! / 7 + 1 }
            return week(b == .month ? p.day : b == .year ? p.ofYear : w.day - first(p.year, quarter(p).from) + 1, p.weekday)
        // Of the year of a week Apple's counts the whole days only.
        case .hour where b == .yearForWeekOfYear: return day()! * 24 + 1
        case .minute where b == .yearForWeekOfYear: return day()! * 1440 + 1
        case .second where b == .yearForWeekOfYear: return day()! * 86400 + 1
        case .hour: return day().map { $0 * 24 + w.second / 3600 + 1 }
        case .minute: return (b == .hour ? 1 : ordinality(of: .hour, in: b, for: d)).map { ($0 - 1) * 60 + w.second / 60 % 60 + 1 }
        case .second: return (b == .minute ? 1 : ordinality(of: .minute, in: b, for: d)).map { ($0 - 1) * 60 + w.second % 60 + 1 }
        case .nanosecond: return b == .era ? nil : (b == .second ? 1 : ordinality(of: .second, in: b, for: d)).map { ($0 - 1) * 1_000_000_000 + Calendar.part(d) + 1 }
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

    private func names(_ key: String, _ other: String) -> [String] { let l = (locale ?? Locale(identifier: "")).held.dated(identifier); return l.find(key) ?? l.list(other) }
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
    /// Where an era of Japan is in the names that a language has, which are all 237 or those since Meiji.
    func place(ofEra e: Int, in l: LocaleData) -> Int {
        let less = 237 - l.list("Ga").count
        if e < less { unready("the eras of Japan before Meiji by their names in this language") }
        return e - less
    }
    /// Those of the Chinese calendar are numbers, and an iPhone has the first of ours for them.
    private func eras(_ key: String) -> [String] {
        if identifier == .japanese { _ = place(ofEra: 0, in: (locale ?? Locale(identifier: "")).held.dated(.japanese)) }
        return identifier == .chinese ? [((locale ?? Locale(identifier: "")).held.list(key).first ?? "")] : names(key, "Ga").filter { !$0.isEmpty }
    }
    public var eraSymbols: [String] { eras("Ga") }
    public var longEraSymbols: [String] { eras("Gw") }
    public var amSymbol: String { names("aa", "aw")[0] }
    public var pmSymbol: String { names("aa", "aw")[1] }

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
        try all.encode(auto ? 2 : 0, forKey: .current)
    }
}

public struct DateComponents: Hashable, Codable, CustomStringConvertible, CustomDebugStringConvertible, Sendable {
    public typealias ReferenceType = NSDateComponents
    /// The calendar is always in the time zone that is said.
    public var calendar: Calendar? { didSet { if let timeZone { calendar?.timeZone = timeZone } } }
    public var timeZone: TimeZone? { didSet { if let timeZone { calendar?.timeZone = timeZone } } }
    // `Int.max`, which is `NSDateComponentUndefined`, says nothing.
    public var era: Int? { didSet { if era == .max { era = nil } } }; public var year: Int? { didSet { if year == .max { year = nil } } }; public var month: Int? { didSet { if month == .max { month = nil } } }; public var day: Int? { didSet { if day == .max { day = nil } } }
    public var hour: Int? { didSet { if hour == .max { hour = nil } } }; public var minute: Int? { didSet { if minute == .max { minute = nil } } }; public var second: Int? { didSet { if second == .max { second = nil } } }; public var nanosecond: Int? { didSet { if nanosecond == .max { nanosecond = nil } } }
    public var weekday: Int? { didSet { if weekday == .max { weekday = nil } } }; public var weekdayOrdinal: Int? { didSet { if weekdayOrdinal == .max { weekdayOrdinal = nil } } }; public var quarter: Int? { didSet { if quarter == .max { quarter = nil } } }; public var weekOfMonth: Int? { didSet { if weekOfMonth == .max { weekOfMonth = nil } } }
    public var weekOfYear: Int? { didSet { if weekOfYear == .max { weekOfYear = nil } } }; public var yearForWeekOfYear: Int? { didSet { if yearForWeekOfYear == .max { yearForWeekOfYear = nil } } }; public var dayOfYear: Int? { didSet { if dayOfYear == .max { dayOfYear = nil } } }
    public var isLeapMonth: Bool?, isRepeatedDay: Bool?
    private var numbers: [Int?] { [era, year, month, day, hour, minute, second, nanosecond, weekday, weekdayOrdinal, quarter, weekOfMonth, weekOfYear, yearForWeekOfYear, dayOfYear] }
    /// No leap month is as nothing said of one, but for its hash, as with Apple.
    public static func == (a: Self, b: Self) -> Bool {
        a.numbers == b.numbers && (a.isLeapMonth ?? false) == (b.isLeapMonth ?? false) && (a.isRepeatedDay ?? false) == (b.isRepeatedDay ?? false) && a.calendar == b.calendar && a.timeZone == b.timeZone
    }
    public func hash(into h: inout Hasher) { h.combine(numbers); h.combine(isLeapMonth); h.combine(isRepeatedDay); h.combine(calendar); h.combine(timeZone) }

    public init(calendar: Calendar? = nil, timeZone: TimeZone? = nil, era: Int? = nil, year: Int? = nil, month: Int? = nil, day: Int? = nil, hour: Int? = nil, minute: Int? = nil, second: Int? = nil, nanosecond: Int? = nil,
                weekday: Int? = nil, weekdayOrdinal: Int? = nil, quarter: Int? = nil, weekOfMonth: Int? = nil, weekOfYear: Int? = nil, yearForWeekOfYear: Int? = nil) {
        (self.calendar, self.timeZone, self.era, self.year, self.month, self.day) = (calendar, timeZone, era, year, month, day)
        if let timeZone { self.calendar?.timeZone = timeZone }
        (self.hour, self.minute, self.second, self.nanosecond) = (hour, minute, second, nanosecond)
        (self.weekday, self.weekdayOrdinal, self.quarter, self.weekOfMonth, self.weekOfYear, self.yearForWeekOfYear) = (weekday, weekdayOrdinal, quarter, weekOfMonth, weekOfYear, yearForWeekOfYear)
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

open class NSDateComponents: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    public required init?(coder c: NSCoder) { unready("NSDateComponents from an archive") }
    open func encode(with c: NSCoder) { unready("NSDateComponents in an archive") as Void }
    public class var supportsSecureCoding: Bool { true }
    var held: DateComponents
    public override init() { held = DateComponents() }
    init(_ c: DateComponents) { held = c }
    public func copy(with zone: NSZone? = nil) -> Any { NSDateComponents(held) }
    open var calendar: Calendar? { get { held.calendar } set { held.calendar = newValue } }
    open var timeZone: TimeZone? { get { held.timeZone } set { held.timeZone = newValue } }
    private func read(_ p: KeyPath<DateComponents, Int?>) -> Int { held[keyPath: p] ?? NSDateComponentUndefined }
    private func put(_ p: WritableKeyPath<DateComponents, Int?>, _ n: Int) { held[keyPath: p] = n == NSDateComponentUndefined ? nil : n }
    open var era: Int { get { read(\.era) } set { put(\.era, newValue) } }
    open var year: Int { get { read(\.year) } set { put(\.year, newValue) } }
    open var yearForWeekOfYear: Int { get { read(\.yearForWeekOfYear) } set { put(\.yearForWeekOfYear, newValue) } }
    open var quarter: Int { get { read(\.quarter) } set { put(\.quarter, newValue) } }
    open var month: Int { get { read(\.month) } set { put(\.month, newValue) } }
    open var weekOfYear: Int { get { read(\.weekOfYear) } set { put(\.weekOfYear, newValue) } }
    open var weekOfMonth: Int { get { read(\.weekOfMonth) } set { put(\.weekOfMonth, newValue) } }
    open var weekday: Int { get { read(\.weekday) } set { put(\.weekday, newValue) } }
    open var weekdayOrdinal: Int { get { read(\.weekdayOrdinal) } set { put(\.weekdayOrdinal, newValue) } }
    open var day: Int { get { read(\.day) } set { put(\.day, newValue) } }
    open var dayOfYear: Int { get { read(\.dayOfYear) } set { put(\.dayOfYear, newValue) } }
    open var hour: Int { get { read(\.hour) } set { put(\.hour, newValue) } }
    open var minute: Int { get { read(\.minute) } set { put(\.minute, newValue) } }
    open var second: Int { get { read(\.second) } set { put(\.second, newValue) } }
    open var nanosecond: Int { get { read(\.nanosecond) } set { put(\.nanosecond, newValue) } }
    open var isLeapMonth: Bool { get { held.isLeapMonth ?? false } set { held.isLeapMonth = newValue } }
    open var isValidDate: Bool { held.isValidDate }
    open func isValidDate(in calendar: Calendar) -> Bool { held.isValidDate(in: calendar) }
    open var date: Date? { held.date }
    open override func isEqual(_ o: Any?) -> Bool { (o as? NSDateComponents)?.held == held }
    open override var hash: Int { held.hashValue }
}
public let NSDateComponentUndefined = Int.max
extension DateComponents: ObjectBridged { public func _bridgeToObjectiveC() -> NSDateComponents { NSDateComponents(self) }; public static func from(_ o: NSDateComponents) -> DateComponents? { o.held } }

open class NSCalendar: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    public required init?(coder c: NSCoder) { unready("a calendar from an archive") }
    open func encode(with c: NSCoder) { unready("a calendar in an archive") as Void }
    public class var supportsSecureCoding: Bool { true }
    var held: Calendar
    init(_ c: Calendar) { held = c }
    public init?(calendarIdentifier: Identifier) {
        guard let i = Calendar.Identifier.allNamed[calendarIdentifier.rawValue] else { return nil }
        held = Calendar(identifier: i)
    }
    public func copy(with zone: NSZone? = nil) -> Any { NSCalendar(held) }
    open class var current: Calendar { .current }
    open class var autoupdatingCurrent: Calendar { .autoupdatingCurrent }
    open var calendarIdentifier: Identifier { Identifier(rawValue: Calendar.Identifier.allNamed.first { $0.value == held.identifier }!.key) }
    open var locale: Locale? { get { held.locale } set { held.locale = newValue } }
    open var timeZone: TimeZone { get { held.timeZone } set { held.timeZone = newValue } }
    open var firstWeekday: Int { get { held.firstWeekday } set { held.firstWeekday = newValue } }
    open var minimumDaysInFirstWeek: Int { get { held.minimumDaysInFirstWeek } set { held.minimumDaysInFirstWeek = newValue } }
    open var monthSymbols: [String] { held.monthSymbols }
    open var shortMonthSymbols: [String] { held.shortMonthSymbols }
    open var veryShortMonthSymbols: [String] { held.veryShortMonthSymbols }
    open var standaloneMonthSymbols: [String] { held.standaloneMonthSymbols }
    open var shortStandaloneMonthSymbols: [String] { held.shortStandaloneMonthSymbols }
    open var veryShortStandaloneMonthSymbols: [String] { held.veryShortStandaloneMonthSymbols }
    open var weekdaySymbols: [String] { held.weekdaySymbols }
    open var shortWeekdaySymbols: [String] { held.shortWeekdaySymbols }
    open var veryShortWeekdaySymbols: [String] { held.veryShortWeekdaySymbols }
    open var standaloneWeekdaySymbols: [String] { held.standaloneWeekdaySymbols }
    open var shortStandaloneWeekdaySymbols: [String] { held.shortStandaloneWeekdaySymbols }
    open var veryShortStandaloneWeekdaySymbols: [String] { held.veryShortStandaloneWeekdaySymbols }
    open var quarterSymbols: [String] { held.quarterSymbols }
    open var shortQuarterSymbols: [String] { held.shortQuarterSymbols }
    open var standaloneQuarterSymbols: [String] { held.standaloneQuarterSymbols }
    open var shortStandaloneQuarterSymbols: [String] { held.shortStandaloneQuarterSymbols }
    open var eraSymbols: [String] { held.eraSymbols }
    open var longEraSymbols: [String] { held.longEraSymbols }
    open var amSymbol: String { held.amSymbol }
    open var pmSymbol: String { held.pmSymbol }
    open func date(from c: DateComponents) -> Date? { held.date(from: c) }
    open func components(_ u: Unit, from d: Date) -> DateComponents { held.dateComponents(u.components, from: d) }
    open func components(_ u: Unit, from a: Date, to b: Date, options: Options = []) -> DateComponents { options.plain(); return held.dateComponents(u.components, from: a, to: b) }
    open func components(_ u: Unit, from a: DateComponents, to b: DateComponents, options: Options = []) -> DateComponents { options.plain(); return held.dateComponents(u.components, from: a, to: b) }
    open func components(in z: TimeZone, from d: Date) -> DateComponents { held.dateComponents(in: z, from: d) }
    open func component(_ u: Unit, from d: Date) -> Int { held.component(u.component, from: d) }
    open func date(byAdding u: Unit, value: Int, to d: Date, options: Options = []) -> Date? { held.date(byAdding: u.component, value: value, to: d, wrappingComponents: options.wraps()) }
    open func date(byAdding c: DateComponents, to d: Date, options: Options = []) -> Date? { held.date(byAdding: c, to: d, wrappingComponents: options.wraps()) }
    open func date(bySettingHour h: Int, minute m: Int, second s: Int, of d: Date, options: Options = []) -> Date? { options.plain(); return held.date(bySettingHour: h, minute: m, second: s, of: d) }
    open func startOfDay(for d: Date) -> Date { held.startOfDay(for: d) }
    open func range(of a: Unit, in b: Unit, for d: Date) -> NSRange { held.range(of: a.component, in: b.component, for: d).map { NSRange($0) } ?? NSRange(location: NSNotFound, length: NSNotFound) }
    open func range(of u: Unit, start: AutoreleasingUnsafeMutablePointer<NSDate?>?, interval: UnsafeMutablePointer<TimeInterval>?, for d: Date) -> Bool {
        guard let i = held.dateInterval(of: u.component, for: d) else { return false }
        start?.pointee = i.start as NSDate
        interval?.pointee = i.duration
        return true
    }
    open func minimumRange(of u: Unit) -> NSRange { held.minimumRange(of: u.component).map { NSRange($0) } ?? NSRange(location: NSNotFound, length: NSNotFound) }
    open func maximumRange(of u: Unit) -> NSRange { held.maximumRange(of: u.component).map { NSRange($0) } ?? NSRange(location: NSNotFound, length: NSNotFound) }
    open func ordinality(of a: Unit, in b: Unit, for d: Date) -> Int { held.ordinality(of: a.component, in: b.component, for: d) ?? NSNotFound }
    open func compare(_ a: Date, to b: Date, toUnitGranularity u: Unit) -> ComparisonResult { held.compare(a, to: b, toGranularity: u.component) }
    open func isDate(_ a: Date, equalTo b: Date, toUnitGranularity u: Unit) -> Bool { held.isDate(a, equalTo: b, toGranularity: u.component) }
    open func isDate(_ a: Date, inSameDayAs b: Date) -> Bool { held.isDate(a, inSameDayAs: b) }
    open func isDateInToday(_ d: Date) -> Bool { held.isDateInToday(d) }
    open func isDateInYesterday(_ d: Date) -> Bool { held.isDateInYesterday(d) }
    open func isDateInTomorrow(_ d: Date) -> Bool { held.isDateInTomorrow(d) }
    open func isDateInWeekend(_ d: Date) -> Bool { held.isDateInWeekend(d) }
    open override func isEqual(_ o: Any?) -> Bool { (o as? NSCalendar)?.held == held }
    open override var hash: Int { held.hashValue }
}
extension NSCalendar {
    @_foreign("NSCalendarIdentifier") public struct Identifier: NamedText, Hashable, Sendable {
        public let rawValue: String
        public init(_ s: String) { rawValue = s }
        public init(rawValue: String) { self.rawValue = rawValue }
        public static let gregorian = Self("gregorian"), buddhist = Self("buddhist"), chinese = Self("chinese"), coptic = Self("coptic"), ethiopicAmeteMihret = Self("ethiopic"), ethiopicAmeteAlem = Self("ethiopic-amete-alem"), hebrew = Self("hebrew"), ISO8601 = Self("iso8601"), indian = Self("indian")
        public static let islamic = Self("islamic"), islamicCivil = Self("islamic-civil"), islamicTabular = Self("islamic-tbla"), islamicUmmAlQura = Self("islamic-umalqura"), japanese = Self("japanese"), persian = Self("persian"), republicOfChina = Self("roc")
        @available(iOS 26, *) public static let bangla = Self("bangla"), dangi = Self("dangi"), gujarati = Self("gujarati"), kannada = Self("kannada"), malayalam = Self("malayalam"), marathi = Self("marathi"), odia = Self("odia"), tamil = Self("tamil"), telugu = Self("telugu"), vietnamese = Self("vietnamese"), vikram = Self("vikram")
    }
    @_foreign("NSCalendarOptions") public struct Options: OptionSet, Sendable {
        public let rawValue: UInt
        public init(rawValue: UInt) { self.rawValue = rawValue }
        public static let wrapComponents = Self(rawValue: 1), matchStrictly = Self(rawValue: 2), searchBackwards = Self(rawValue: 4), matchPreviousTimePreservingSmallerUnits = Self(rawValue: 256), matchNextTimePreservingSmallerUnits = Self(rawValue: 512), matchNextTime = Self(rawValue: 1024), matchFirst = Self(rawValue: 4096), matchLast = Self(rawValue: 8192)
        func plain() { if !isEmpty { unready("NSCalendar.Options \(rawValue) here") } }
        func wraps() -> Bool { if !isSubset(of: .wrapComponents) { unready("NSCalendar.Options \(rawValue) here") }; return contains(.wrapComponents) }
    }
}
extension Calendar.Identifier {
    static let allNamed: [String: Calendar.Identifier] = [
        "gregorian": .gregorian, "buddhist": .buddhist, "chinese": .chinese, "coptic": .coptic, "ethiopic": .ethiopicAmeteMihret, "ethiopic-amete-alem": .ethiopicAmeteAlem, "hebrew": .hebrew, "iso8601": .iso8601, "indian": .indian,
        "islamic": .islamic, "islamic-civil": .islamicCivil, "islamic-tbla": .islamicTabular, "islamic-umalqura": .islamicUmmAlQura, "japanese": .japanese, "persian": .persian, "roc": .republicOfChina,
        "bangla": .bangla, "dangi": .dangi, "gujarati": .gujarati, "kannada": .kannada, "malayalam": .malayalam, "marathi": .marathi, "odia": .odia, "tamil": .tamil, "telugu": .telugu, "vietnamese": .vietnamese, "vikram": .vikram,
    ]
}
extension Calendar: ObjectBridged { public func _bridgeToObjectiveC() -> NSCalendar { NSCalendar(self) }; public static func from(_ o: NSCalendar) -> Calendar? { o.held } }
extension NSNotification.Name {
    public static let NSCalendarDayChanged = NSNotification.Name("NSCalendarDayChangedNotification"), NSSystemClockDidChange = NSNotification.Name("NSSystemClockDidChangeNotification"), NSSystemTimeZoneDidChange = NSNotification.Name("NSSystemTimeZoneDidChangeNotification")
}
