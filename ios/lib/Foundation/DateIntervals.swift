// From one moment to another: `Mar 5 – 6, 2024`, `2:24 – 3:24 PM`. What both ends have in common is said once, by the patterns that CLDR has for each set of
// fields and the largest field in which the two differ. What they don't foresee is both ends in full.

final class IntervalText {
    private enum Way { case parts(String, String, laterFirst: Bool), whole(String) }
    /// The fields by size: era, year, month, day, half of the day, hour, minute, second.
    private static let letters: [UInt8] = [71, 121, 77, 100, 97, 104, 109]
    private let single: String
    private var ways: [Int: Way] = [:]
    /// The day and the time each by itself, when both are asked for.
    private var day: String?, time: String?, both = "{1} {0}", between: String
    private let parted: Bool

    /// `said` are the letters of the fields; what is in quotes counts too where Apple's looks for a pattern, though not where it finds the one for a single date.
    /// `style` is that of the day when they are those of a style's pattern; 0 when somebody asked for them.
    init(_ said: String, _ l: LocaleData, style: Int) {
        // Of years that are told by ours or by a name of sixty there are always both ends in full.
        let form = l.almanac == "chinese" ? style > 0 && !said.hasPrefix("U/") ? said : l.pattern(said).replacingOccurrences(of: "ddd", with: "d") : "", full = form.utf8.contains(114) || form.utf8.contains(85)
        single = full ? form : l.pattern(said)
        between = l.list("i*").first ?? "{0} – {1}"
        parted = said.utf8.contains(66)
        var letters = Array(said.utf8)
        // An hour as the place has it, which brings its half of the day along.
        if let at = letters.firstIndex(where: { $0 == 106 || $0 == 74 || $0 == 67 }) {
            let n = letters[at...].prefix { $0 == letters[at] }.count, hour = l.hourLetter, twelve = hour == 104 || hour == 75
            letters.replaceSubrange(at..<(at + n), with: [hour] + (twelve && letters[at] != 74 ? [UInt8](repeating: l.halfLetter, count: n < 3 ? 1 : n < 5 ? 4 : 5) : []))
        }
        var date: [UInt8] = [], clock: [UInt8] = [], dateKey: [UInt8] = [], clockKey: [UInt8] = [], n = [Int](repeating: 0, count: 128), hour: UInt8 = 0
        for c in letters {
            switch c {
            case 69, 100, 77, 121: date.append(c); n[Int(c)] += 1 // E d M y
            case 71, 89, 117, 81, 113, 76, 108, 87, 119, 68, 70, 103, 101, 99, 85, 114: date.append(c); dateKey.append(c) // G Y u Q q L l W w D F g e c U r
            case 97: clock.append(c)
            case 104, 72, 107, 75: clock.append(c); if hour == 0 { hour = c } // h H k K
            case 109, 122, 118: clock.append(c); n[Int(c)] += 1 // m z v
            case 66 where style > 0: clock.append(c)
            case 86, 90, 115, 83, 65, 98, 66: clock.append(c); clockKey.append(c) // V Z s S A b B
            default: break
            }
        }
        dateKey += [UInt8](repeating: 121, count: n[121]) + [UInt8](repeating: 77, count: n[77] < 3 ? min(n[77], 1) : min(n[77], 5))
        dateKey += [UInt8](repeating: 69, count: n[69] <= 3 ? min(n[69], 1) : min(n[69], 5)) + (n[100] > 0 ? [100] : [])
        clockKey += (hour != 0 ? [hour] : []) + (n[109] > 0 ? [109] : []) + (n[122] > 0 ? [122] : []) + (n[118] > 0 ? [118] : [])
        func text(_ b: [UInt8]) -> String { String(decoding: b, as: UTF8.self) }
        // The day of a style is one of its own in some languages.
        let own = style > 2 ? l.list("iday\(style)").first : nil
        if !date.isEmpty, !clock.isEmpty { day = own ?? l.pattern(text(date)); time = l.pattern(text(clock)); both = l.usual("D").dropFirst(8).first ?? both }
        if full, clock.isEmpty { return }
        let found = find(clock.isEmpty ? dateKey : clockKey, l, clock: !clock.isEmpty)
        if clock.isEmpty { return }
        guard date.isEmpty else {
            guard found else { (day, time) = (own ?? l.pattern(text(dateKey)), l.pattern(text(clockKey))); return }
            // What isn't said of the day is when it differs.
            for (i, c) in [(3, "d"), (2, "M"), (1, "y"), (0, "G")] where !full && !date.contains(c.utf8.first!) { ways[i] = .whole(l.pattern(c + said)) }
            // The day, and then from when to when.
            for i in 4...6 { if case let .parts(a, b, later)? = ways[i] { ways[i] = joined(day!, a, b, later) } }
            return
        }
        let whole = Way.whole(l.pattern("yMd" + text(clock)))
        (ways[1], ways[2], ways[3], ways[0]) = (whole, whole, whole, .whole(l.pattern("GyMd" + text(clock))))
    }
    private func joined(_ day: String, _ a: String, _ b: String, _ later: Bool) -> Way {
        // The place of the time in `{1}, {0}` is where its two halves go.
        let halves = both.components(separatedBy: "{0}"), before = halves[0].replacingOccurrences(of: "{1}", with: day), after = (halves.count > 1 ? halves[1] : "").replacingOccurrences(of: "{1}", with: day)
        return .parts(before + a, b + after, laterFirst: later)
    }

    // MARK: Finding the patterns

    private static func widths(_ s: [UInt8]) -> [Int] { var n = [Int](repeating: 0, count: 128); for c in s { n[Int(c)] += 1 }; return n }
    /// The set of fields nearest to what is wanted, and how it differs: 0 not at all, 1 in widths, 2 in a letter that stands for another, -1 in fields.
    private static func nearest(_ said: [UInt8], _ all: [[UInt8]]) -> ([UInt8], Int)? {
        var want = said, other = false
        if want.contains(where: { [122, 107, 75, 97, 98].contains($0) }) {
            want = want.compactMap { $0 == 122 ? 118 : $0 == 107 ? 72 : $0 == 75 ? 104 : $0 == 97 || $0 == 98 ? nil : $0 }
            other = true
        }
        let mine = widths(want)
        var best = Int.max, found: ([UInt8], Int)?
        for one in all {
            let its = widths(one)
            var far = 0, how = 1
            for c in 65..<123 where mine[c] != its[c] {
                if mine[c] == 0 || its[c] == 0 { far += 0x1000; how = -1 } else if c == 77, (mine[c] <= 2) != (its[c] <= 2) { far += 0x100 } else { far += abs(mine[c] - its[c]) }
            }
            if far < best { (best, found) = (far, (one, far == 0 ? 0 : how)); if far == 0 { break } }
        }
        if other, let f = found, f.1 != -1 { found = (f.0, 2) }
        return found
    }
    private func find(_ want: [UInt8], _ l: LocaleData, clock: Bool) -> Bool {
        let all = l.keys("i:").map { Array($0.utf8.dropFirst(2)) }
        guard let (one, first) = IntervalText.nearest(want, all), first != -1 else { return false }
        var key = want, best = one, how = first
        func said(_ k: [UInt8], _ field: Int) -> String? {
            let forms = l.spans(String(decoding: k, as: UTF8.self)), letter = ["G", "y", "M", "d", "a", "h", "m"][field]
            return (forms.first { $0.hasPrefix(letter + "~") } ?? (field == 5 ? forms.first { $0.hasPrefix("H~") } : nil)).map { String($0.dropFirst(2)) }
        }
        for field in clock ? [6, 5, 4] : [3, 2, 1, 0] {
            var p = said(best, field)
            if p == nil {
                if IntervalText.isBelow(best, field) { continue }
                if field == 4 { if let h = said(best, 5) { ways[4] = split(fitted(h, key, best, how, l), l) }; continue }
                if !clock {
                    // `MMMd` says nothing of two years; `yMMMd` does.
                    let more = [IntervalText.letters[field]]
                    p = said(more + best, field)
                    if p != nil { (key, best) = (more + key, more + best) }
                    else if how == 0, let (near, far) = IntervalText.nearest(more + best, all), far != -1, let q = said(near, field) { p = q; (key, best, how) = (more + key, near, far) }
                }
            }
            if let p { ways[field] = split(how == 0 ? p : fitted(p, key, best, how, l), l) }
        }
        return true
    }
    /// Whether nothing that is said is as small as a field.
    private static func isBelow(_ s: [UInt8], _ field: Int) -> Bool { !s.contains { level($0) >= field } }
    private static func level(_ c: UInt8) -> Int {
        switch c {
        case 71: return 0
        case 121, 89, 117, 114, 85: return 1
        case 77, 76, 81, 113: return 2
        case 69, 101, 99, 100, 68, 70, 87, 119, 103: return 3
        case 97, 98, 66: return 4
        case 104, 72, 75, 107: return 5
        case 109: return 6
        case 115: return 7
        case 83, 65: return 8
        default: return -1
        }
    }
    /// The pattern with fields as wide as they were asked for.
    private func fitted(_ p: String, _ want: [UInt8], _ has: [UInt8], _ how: Int, _ l: LocaleData) -> String {
        let mine = IntervalText.widths(want)
        var its = IntervalText.widths(has)
        if its[97] == 0 { its[97] = 1 }
        return PatternFinder.text(DatePattern(p, quoted: true).pieces.map { piece in
            guard case var .field(c, n) = piece else { return piece }
            let k = Int(c == 76 ? 77 : c)
            if its[k] == n, mine[k] > n { n = mine[k] }
            if how == 2 { if c == 118, mine[122] > 0 { c = 122; n = max(n, mine[122]) } else if c == 104, mine[75] > 0 { c = 75 } else if c == 72, mine[107] > 0 { c = 107 } }
            return .field(c, n)
        })
    }
    /// The second end begins where a field comes again.
    private func split(_ p: String, _ l: LocaleData) -> Way {
        var p = p, later = between.hasPrefix("{1}")
        for (mark, first) in [("latestFirst:", true), ("earliestFirst:", false)] where p.hasPrefix(mark) { p = String(p.dropFirst(mark.count)); later = first }
        let all = DatePattern(p, quoted: true).pieces
        var had: Set<UInt8> = []
        for (i, one) in all.enumerated() { if case let .field(c, _) = one, !had.insert(c).inserted { return .parts(PatternFinder.text(Array(all[..<i])), PatternFinder.text(Array(all[i...])), laterFirst: later) } }
        return .parts(p, "", laterFirst: later)
    }

    // MARK: Writing

    /// `hours`: whatever the days, and both ends even where they say the same.
    func text(_ from: Date, _ to: Date, _ cal: Calendar, _ locale: Locale, hours: Bool = false) -> String {
        func put(_ p: String, _ d: Date) -> String { p.isEmpty ? "" : DatePattern.held(p).text(d, cal, locale) }
        func range(_ p: String) -> String { between.replacingOccurrences(of: "{0}", with: put(p, from)).replacingOccurrences(of: "{1}", with: put(p, to)) }
        let a = cal.dateComponents([.era, .year, .month, .day, .hour, .minute, .second], from: from), b = cal.dateComponents([.era, .year, .month, .day, .hour, .minute, .second], from: to)
        var field: Int
        if hours { field = a.hour! / 12 != b.hour! / 12 ? 4 : a.hour != b.hour ? 5 : 6 }
        else if a.era != b.era { field = 0 } else if a.year != b.year { field = 1 } else if a.month != b.month || a.isLeapMonth != b.isLeapMonth { field = 2 } else if a.day != b.day { field = 3 }
        else if a.hour! / 12 != b.hour! / 12 { field = 4 } else if a.hour != b.hour { field = 5 } else if a.minute != b.minute { field = 6 } else if a.second != b.second { field = 7 } else { return put(single, from) }
        // From the afternoon into the evening both are said, where those parts of a day were asked for.
        if field > 4, parted, put("B", from) != put("B", to) { field = 4 }
        switch ways[field] {
        case .parts(let first, let second, let later)?: return put(first, later ? to : from) + put(second, later ? from : to)
        case .whole(let p)?: return range(p)
        case nil:
            if !DatePattern.held(single).pieces.contains(where: { if case let .field(c, _) = $0 { return IntervalText.level(c) >= field }; return false }) { return put(single, from) }
            guard field > 3, let day, let time else { return range(single) }
            return both.replacingOccurrences(of: "{0}", with: range(time)).replacingOccurrences(of: "{1}", with: put(day, from))
        }
    }
}
extension LocaleData {
    func between(_ fields: String, style: Int = 0) -> IntervalText {
        let k = style > 0 ? "\(style)" + fields : fields
        if let had = intervals[k] { return had }
        let one = IntervalText(fields, self, style: style)
        intervals[k] = one
        return one
    }
}

open class DateIntervalFormatter: Formatter, @unchecked Sendable {
    @_foreign("NSDateIntervalFormatterStyle") public enum Style: UInt, Sendable { case none, short, medium, long, full }
    open var locale: Locale! = .autoupdatingCurrent
    open var calendar: Calendar! = .autoupdatingCurrent
    open var timeZone: TimeZone! = .autoupdatingCurrent
    private var template: String?
    /// Which fields there are; else they are those of the styles, whose pattern it then is.
    open var dateTemplate: String! {
        get {
            if let template { return template }
            let f = DateFormatter()
            f.locale = locale; f.calendar = calendar ?? .current; f.dateStyle = .init(rawValue: dateStyle.rawValue)!; f.timeStyle = .init(rawValue: timeStyle.rawValue)!
            return f.dateFormat
        }
        set { template = newValue }
    }
    open var dateStyle = Style.short { didSet { template = nil } }
    open var timeStyle = Style.short { didSet { template = nil } }
    public override init() { super.init() }
    public required init?(coder: NSCoder) { super.init(coder: coder) }
    open func string(from: Date, to: Date) -> String { said(from, to, hours: false) }
    /// From one hour to another, whatever their days are.
    @_spi(Modules) public func hours(from: Date, to: Date) -> String { said(from, to, hours: true) }
    private func said(_ from: Date, _ to: Date, hours: Bool) -> String {
        let locale = locale ?? .current, l = locale.held.dated((calendar ?? .current).identifier), fields = template ?? l.styled(date: Int(dateStyle.rawValue), time: Int(timeStyle.rawValue))
        if fields.isEmpty { return "" }
        var c = calendar ?? .current
        (c.timeZone, c.locale) = (timeZone ?? .current, locale)
        return l.between(fields, style: template == nil ? Int(dateStyle.rawValue) + 1 : 0).text(from, to, c, locale, hours: hours)
    }
    open func string(from i: DateInterval) -> String? { string(from: i.start, to: i.end) }
    open override func string(for v: Any?) -> String? { (v as? DateInterval).flatMap(string(from:)) }
}

extension Date {
    /// `10:00 – 11:30 AM`
    public struct IntervalFormatStyle: Foundation.FormatStyle, Sendable {
        public typealias DateStyle = FormatStyle.DateStyle
        public typealias TimeStyle = FormatStyle.TimeStyle
        public typealias Symbol = FormatStyle.Symbol
        var style: FormatStyle
        public var locale: Locale { get { style.locale } set { style.locale = newValue } }
        public var calendar: Calendar { get { style.calendar } set { style.calendar = newValue } }
        public var timeZone: TimeZone { get { style.timeZone } set { style.timeZone = newValue } }
        public init(date: DateStyle? = nil, time: TimeStyle? = nil, locale: Locale = .autoupdatingCurrent, calendar: Calendar = .autoupdatingCurrent, timeZone: TimeZone = .autoupdatingCurrent) { style = FormatStyle(date: date, time: time, locale: locale, calendar: calendar, timeZone: timeZone) }
        public func locale(_ l: Locale) -> Self { var s = self; s.style.locale = l; return s }
        public func format(_ v: Range<Date>) -> String { style.between(v.lowerBound, v.upperBound) }
        private func with(_ f: (FormatStyle) -> FormatStyle) -> Self { var s = self; s.style = f(style); return s }
        public func year() -> Self { with { $0.year() } }
        public func month(_ f: Symbol.Month = .abbreviated) -> Self { with { $0.month(f) } }
        public func day() -> Self { with { $0.day() } }
        public func weekday(_ f: Symbol.Weekday = .abbreviated) -> Self { with { $0.weekday(f) } }
        public func hour(_ f: Symbol.Hour = .defaultDigits(amPM: .abbreviated)) -> Self { with { $0.hour(f) } }
        public func minute() -> Self { with { $0.minute() } }
        public func second() -> Self { with { $0.second() } }
        public func timeZone(_ f: Symbol.TimeZone = .genericName(.short)) -> Self { with { $0.timeZone(f) } }
    }
}
extension FormatStyle where Self == Date.IntervalFormatStyle { public static var interval: Self { Self() } }
extension Range where Bound == Date {
    public func formatted() -> String { Date.IntervalFormatStyle().format(self) }
    public func formatted(date: Date.IntervalFormatStyle.DateStyle, time: Date.IntervalFormatStyle.TimeStyle) -> String { Date.IntervalFormatStyle(date: date, time: time).format(self) }
    public func formatted<S: FormatStyle>(_ s: S) -> S.FormatOutput where S.FormatInput == Range<Date> { s.format(self) }
}
