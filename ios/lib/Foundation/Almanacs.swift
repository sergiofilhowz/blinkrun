// The years and months of the calendars that aren't counted as the Gregorian one: by the moon, by both it and the sun, or with a month of a few days at the end. Worked out as ICU does it.

struct Almanac {
    /// A year: its first day, counted from 1 January 2001, and its months one after the other, a leap one too. One that the year does not have is there with no day, as Adar I in most of the Hebrew ones.
    struct Year {
        var start = 0, months = 12, leap = 0
        /// Four bits for each month: 0, 5, 6, 29, 30, 31 or 32 days.
        private var long: UInt64 = 0
        init(_ start: Int, _ lengths: [Int]) { self.start = start; months = lengths.count; for (i, n) in lengths.enumerated() { set(i + 1, n) } }
        init(start: Int, months: Int, leap: Int, long bits: UInt32) { (self.start, self.months, self.leap) = (start, months, leap); for m in 1...months { set(m, 29 + Int(bits >> UInt32(m - 1) & 1)) } }
        private mutating func set(_ m: Int, _ n: Int) { long |= UInt64(n == 0 ? 0 : n < 7 ? n - 4 : n - 26) << UInt64(4 * m - 4) }
        func length(_ m: Int) -> Int { let n = Int(long >> UInt64(4 * m - 4) & 15); return n == 0 ? 0 : n < 3 ? n + 4 : n + 26 }
        var length: Int { var n = 0; for m in 1...months { n += length(m) }; return n }
        func first(_ m: Int) -> Int { var at = start; for k in 1..<m { at += length(k) }; return at }
    }
    let kind: Calendar.Identifier
    /// The day that Julian days are counted from, seen from 2001.
    private static let zero = -2_451_911

    init?(_ kind: Calendar.Identifier) {
        switch kind {
        case .gregorian, .iso8601, .buddhist, .republicOfChina, .japanese: return nil
        case .bangla, .dangi, .gujarati, .kannada, .malayalam, .marathi, .odia, .tamil, .telugu, .vietnamese, .vikram: unready("the calendar \(kind.cldr)")
        default: self.kind = kind
        }
    }

    func year(_ y: Int) -> Year {
        func half(_ last: Int) -> [Int] { [30, 29, 30, 29, 30, 29, 30, 29, 30, 29, 30, last] }
        switch kind {
        case .coptic, .ethiopicAmeteMihret, .ethiopicAmeteAlem:
            let epoch = Almanac.zero + (kind == .coptic ? 1_824_665 : 1_723_856)
            return Year(epoch + 365 * y + Civil.floor(y, 4), [Int](repeating: 30, count: 12) + [Civil.floor(y + 1, 4) > Civil.floor(y, 4) ? 6 : 5])
        case .hebrew:
            let start = Almanac.hebrew(y), n = Almanac.hebrew(y + 1) - start, leap = n > 380, type = (leap ? n - 30 : n) - 353
            return Year(Almanac.zero + 347_998 + start, [30, type == 2 ? 30 : 29, type > 0 ? 30 : 29, 29, 30, leap ? 30 : 0, 29, 30, 29, 30, 29, 30, 29])
        case .indian:
            let leap = Civil.isLeap(y + 78, julian: false)
            return Year(Civil.day(y + 78, 3, leap ? 21 : 22, julian: false), [leap ? 31 : 30, 31, 31, 31, 31, 31, 30, 30, 30, 30, 30, 30])
        case .persian:
            let start = Almanac.persian(y), n = Almanac.persian(y + 1) - start
            return Year(Almanac.zero + 1_948_320 + start, [31, 31, 31, 31, 31, 31, 30, 30, 30, 30, 30, n == 366 ? 30 : 29])
        case .islamicCivil, .islamicTabular: return Almanac.tabular(y, kind == .islamicCivil)
        case .islamicUmmAlQura:
            // What the king's observatory has printed; before and after it, the years are reckoned.
            return Almanac.moons(AlmanacTable.ummAlQura, y) ?? Almanac.tabular(y, true)
        case .islamic:
            guard let own = Almanac.moons(AlmanacTable.islamic, y) else { unready("the year \(y) of the calendar islamic") }
            return own
        default:
            guard kind == .chinese, let own = Almanac.moons(AlmanacTable.chinese, y) else { unready("the year \(y) of the calendar \(kind.rawValue)") }
            return own
        }
    }
    private static func hebrew(_ y: Int) -> Int {
        let months = Civil.floor(235 * y - 234, 19), parts = months * 13753 + 12084
        var day = months * 29 + Civil.floor(parts, 25920)
        let rest = parts - Civil.floor(parts, 25920) * 25920, weekday = day - Civil.floor(day, 7) * 7
        func leap(_ y: Int) -> Bool { let x = (y * 12 + 17) % 19; return x >= (x < 0 ? -7 : 12) }
        if weekday == 2 || weekday == 4 || weekday == 6 { day += 1 }
        else if weekday == 1, rest > 15 * 1080 + 204, !leap(y) { day += 2 }
        else if weekday == 0, rest > 21 * 1080 + 589, leap(y - 1) { day += 1 }
        return day
    }
    /// The years that would have a day more by the rule of 33 years, and by the sun have not.
    private static let common: [Int] = [1502, 1601, 1634, 1667, 1700, 1733, 1766, 1799, 1832, 1865, 1898, 1931, 1964, 1997, 2030, 2059, 2063, 2096, 2129, 2158, 2162, 2191, 2195, 2224, 2228, 2257, 2261, 2290, 2294, 2323, 2327, 2356, 2360, 2389, 2393, 2422, 2426, 2455, 2459, 2488, 2492,
        2521, 2525, 2554, 2558, 2587, 2591, 2620, 2624, 2653, 2657, 2686, 2690, 2719, 2723, 2748, 2752, 2756, 2781, 2785, 2789, 2818, 2822, 2847, 2851, 2855, 2880, 2884, 2888, 2913, 2917, 2921, 2946, 2950, 2954, 2979, 2983, 2987]
    private static func persian(_ y: Int) -> Int { 365 * (y - 1) + Civil.floor(8 * y + 21, 33) - (y > 1502 && common.contains(y - 1) ? 1 : 0) }
    private static func tabular(_ y: Int, _ civil: Bool) -> Year {
        func start(_ y: Int) -> Int { 354 * (y - 1) + Civil.floor(11 * y + 3, 30) }
        let at = start(y), last = start(y + 1) - at - 325
        return Year(zero + (civil ? 1_948_440 : 1_948_439) + at, [30, 29, 30, 29, 30, 29, 30, 29, 30, 29, 30, last])
    }
    private static func moons(_ table: (first: Int, years: StaticString), _ y: Int) -> Year? {
        let sun = table.first == 1600, width = sun ? 4 : 3, at = (sun ? y - 2637 : y) - table.first
        guard at >= 0, (at + 1) * width <= table.years.utf8CodeUnitCount else { return nil }
        var v: UInt32 = 0
        for i in 0..<width {
            let c = table.years.utf8Start[at * width + i]
            v = v << 6 | UInt32(c >= 97 ? c - 71 : c >= 65 ? c - 65 : c >= 48 ? c + 4 : c == 43 ? 62 : 63)
        }
        if sun { let leap = Int(v >> 6 & 15); return Year(start: Civil.day(y - 2637, 1, 20, julian: false) + Int(v & 63), months: leap > 0 ? 13 : 12, leap: leap, long: v >> 10) }
        return Year(start: zero + 1_948_440 + Civil.floor((y - 1) * 10631, 30) + Int(v & 63) - 8, months: 12, leap: 0, long: v >> 6)
    }

    /// The year of a day.
    func find(_ day: Int) -> (Int, Year) {
        let (day1, length): (Int, Double)
        switch kind {
        case .coptic: (day1, length) = (Almanac.zero + 1_825_030, 365.25)
        case .ethiopicAmeteMihret, .ethiopicAmeteAlem: (day1, length) = (Almanac.zero + 1_724_221, 365.25)
        case .hebrew: (day1, length) = (Almanac.zero + 347_998, 365.2468)
        case .indian: (day1, length) = (-701_735, 365.2425)
        case .persian: (day1, length) = (Almanac.zero + 1_948_320, 365.2424)
        case .chinese, .islamic, .islamicCivil, .islamicTabular, .islamicUmmAlQura: (day1, length) = kind == .chinese ? (-1_693_600, 365.2425) : (Almanac.zero + 1_948_440, 354.36667)
        default: (day1, length) = (0, 365.2425)
        }
        var y = Int((Double(day - day1) / length).rounded(.down)) + 1, one = year(y)
        while day < one.start { y -= 1; one = year(y) }
        while day >= one.start + one.length { y += 1; one = year(y) }
        return (y, one)
    }
}
