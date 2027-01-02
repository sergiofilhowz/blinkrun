// What comes back: each Friday, the last day of every month, the third Thursday of November. The rules are those of iCalendar (RFC 5545);
// a rule is asked for its moments one after the other, period after period, and no further than somebody wants to know.

extension Calendar {
    public struct RecurrenceRule: Sendable, Hashable, Codable {
        public enum Frequency: Int, Sendable, Codable { case minutely = 1, hourly, daily, weekly, monthly, yearly }
        public struct End: Sendable, Hashable, Codable, CustomStringConvertible {
            private enum Way: Hashable { case never, times(Int), date(Date) }
            private let way: Way
            public static let never = End(way: .never)
            public static func afterOccurrences(_ n: Int) -> End { End(way: .times(n)) }
            /// A moment that is the very end still counts.
            public static func afterDate(_ d: Date) -> End { End(way: .date(d)) }
            public var occurrences: Int? { if case .times(let n) = way { n } else { nil } }
            public var date: Date? { if case .date(let d) = way { d } else { nil } }
            private enum Key: String, CodingKey { case count, until }
            public init(from d: any Decoder) throws {
                let c = try d.container(keyedBy: Key.self)
                way = if let n = try c.decodeIfPresent(Int.self, forKey: .count) { .times(n) } else if let d = try c.decodeIfPresent(Date.self, forKey: .until) { .date(d) } else { .never }
            }
            private init(way: Way) { self.way = way }
            public func encode(to e: any Encoder) throws {
                var c = e.container(keyedBy: Key.self)
                try c.encodeIfPresent(occurrences, forKey: .count)
                try c.encodeIfPresent(date, forKey: .until)
            }
            public var description: String {
                switch way {
                case .never: "Never"
                case .times(let n): "After \(n) occurrences"
                case .date(let d): "After \(d)"
                }
            }
        }
        /// Every such day, or the nth of its month or year; from the end when it is less than nothing.
        public enum Weekday: Sendable, Hashable, Codable {
            case every(Locale.Weekday), nth(Int, Locale.Weekday)
            private enum Key: String, CodingKey { case n, weekday }
            public init(from d: any Decoder) throws {
                let c = try d.container(keyedBy: Key.self), day = try c.decode(Locale.Weekday.self, forKey: .weekday)
                self = try c.decodeIfPresent(Int.self, forKey: .n).map { .nth($0, day) } ?? .every(day)
            }
            public func encode(to e: any Encoder) throws {
                var c = e.container(keyedBy: Key.self)
                switch self {
                case .every(let d): try c.encode(d, forKey: .weekday)
                case .nth(let n, let d): try c.encode(n, forKey: .n); try c.encode(d, forKey: .weekday)
                }
            }
        }
        public struct Month: Sendable, Hashable, Codable, ExpressibleByIntegerLiteral {
            public var index: Int, isLeap: Bool
            public init(_ index: Int, isLeap: Bool = false) { (self.index, self.isLeap) = (index, isLeap) }
            public init(integerLiteral n: Int) { self.init(n) }
            private enum Key: String, CodingKey { case month, leap }
            public init(from d: any Decoder) throws {
                if let n = try? d.singleValueContainer().decode(Int.self) { self.init(n); return }
                let c = try d.container(keyedBy: Key.self)
                self.init(try c.decode(Int.self, forKey: .month), isLeap: try c.decodeIfPresent(Bool.self, forKey: .leap) ?? false)
            }
            /// A number alone, unless it is a leap month.
            public func encode(to e: any Encoder) throws {
                if !isLeap { var c = e.singleValueContainer(); try c.encode(index); return }
                var c = e.container(keyedBy: Key.self)
                try c.encode(index, forKey: .month)
                try c.encode(true, forKey: .leap)
            }
        }
        public var calendar: Calendar, matchingPolicy: MatchingPolicy, repeatedTimePolicy: RepeatedTimePolicy
        public var frequency: Frequency, interval: Int, end: End
        public var seconds: [Int], minutes: [Int], hours: [Int], weekdays: [Weekday], daysOfTheMonth: [Int], daysOfTheYear: [Int], months: [Month], weeks: [Int], setPositions: [Int]

        public init(calendar: Calendar, frequency: Frequency, interval: Int = 1, end: End = .never, matchingPolicy: MatchingPolicy = .nextTimePreservingSmallerComponents, repeatedTimePolicy: RepeatedTimePolicy = .first, months: [Month] = [], daysOfTheYear: [Int] = [], daysOfTheMonth: [Int] = [], weeks: [Int] = [], weekdays: [Weekday] = [], hours: [Int] = [], minutes: [Int] = [], seconds: [Int] = [], setPositions: [Int] = []) {
            (self.calendar, self.frequency, self.interval, self.end, self.matchingPolicy, self.repeatedTimePolicy) = (calendar, frequency, interval, end, matchingPolicy, repeatedTimePolicy)
            (self.months, self.daysOfTheYear, self.daysOfTheMonth, self.weeks, self.weekdays) = (months, daysOfTheYear, daysOfTheMonth, weeks, weekdays)
            (self.hours, self.minutes, self.seconds, self.setPositions) = (hours, minutes, seconds, setPositions)
        }
        public static func minutely(calendar: Calendar, interval: Int = 1, end: End = .never, matchingPolicy: MatchingPolicy = .nextTimePreservingSmallerComponents, repeatedTimePolicy: RepeatedTimePolicy = .first, months: [Month] = [], daysOfTheYear: [Int] = [], daysOfTheMonth: [Int] = [], weekdays: [Weekday] = [], hours: [Int] = [], minutes: [Int] = [], seconds: [Int] = [], setPositions: [Int] = []) -> Self {
            Self(calendar: calendar, frequency: .minutely, interval: interval, end: end, matchingPolicy: matchingPolicy, repeatedTimePolicy: repeatedTimePolicy, months: months, daysOfTheYear: daysOfTheYear, daysOfTheMonth: daysOfTheMonth, weekdays: weekdays, hours: hours, minutes: minutes, seconds: seconds, setPositions: setPositions)
        }
        public static func hourly(calendar: Calendar, interval: Int = 1, end: End = .never, matchingPolicy: MatchingPolicy = .nextTimePreservingSmallerComponents, repeatedTimePolicy: RepeatedTimePolicy = .first, months: [Month] = [], daysOfTheYear: [Int] = [], daysOfTheMonth: [Int] = [], weekdays: [Weekday] = [], hours: [Int] = [], minutes: [Int] = [], seconds: [Int] = [], setPositions: [Int] = []) -> Self {
            Self(calendar: calendar, frequency: .hourly, interval: interval, end: end, matchingPolicy: matchingPolicy, repeatedTimePolicy: repeatedTimePolicy, months: months, daysOfTheYear: daysOfTheYear, daysOfTheMonth: daysOfTheMonth, weekdays: weekdays, hours: hours, minutes: minutes, seconds: seconds, setPositions: setPositions)
        }
        public static func daily(calendar: Calendar, interval: Int = 1, end: End = .never, matchingPolicy: MatchingPolicy = .nextTimePreservingSmallerComponents, repeatedTimePolicy: RepeatedTimePolicy = .first, months: [Month] = [], daysOfTheMonth: [Int] = [], weekdays: [Weekday] = [], hours: [Int] = [], minutes: [Int] = [], seconds: [Int] = [], setPositions: [Int] = []) -> Self {
            Self(calendar: calendar, frequency: .daily, interval: interval, end: end, matchingPolicy: matchingPolicy, repeatedTimePolicy: repeatedTimePolicy, months: months, daysOfTheMonth: daysOfTheMonth, weekdays: weekdays, hours: hours, minutes: minutes, seconds: seconds, setPositions: setPositions)
        }
        public static func weekly(calendar: Calendar, interval: Int = 1, end: End = .never, matchingPolicy: MatchingPolicy = .nextTimePreservingSmallerComponents, repeatedTimePolicy: RepeatedTimePolicy = .first, months: [Month] = [], weekdays: [Weekday] = [], hours: [Int] = [], minutes: [Int] = [], seconds: [Int] = [], setPositions: [Int] = []) -> Self {
            Self(calendar: calendar, frequency: .weekly, interval: interval, end: end, matchingPolicy: matchingPolicy, repeatedTimePolicy: repeatedTimePolicy, months: months, weekdays: weekdays, hours: hours, minutes: minutes, seconds: seconds, setPositions: setPositions)
        }
        public static func monthly(calendar: Calendar, interval: Int = 1, end: End = .never, matchingPolicy: MatchingPolicy = .nextTimePreservingSmallerComponents, repeatedTimePolicy: RepeatedTimePolicy = .first, months: [Month] = [], daysOfTheMonth: [Int] = [], weekdays: [Weekday] = [], hours: [Int] = [], minutes: [Int] = [], seconds: [Int] = [], setPositions: [Int] = []) -> Self {
            Self(calendar: calendar, frequency: .monthly, interval: interval, end: end, matchingPolicy: matchingPolicy, repeatedTimePolicy: repeatedTimePolicy, months: months, daysOfTheMonth: daysOfTheMonth, weekdays: weekdays, hours: hours, minutes: minutes, seconds: seconds, setPositions: setPositions)
        }
        public static func yearly(calendar: Calendar, interval: Int = 1, end: End = .never, matchingPolicy: MatchingPolicy = .nextTimePreservingSmallerComponents, repeatedTimePolicy: RepeatedTimePolicy = .first, months: [Month] = [], daysOfTheYear: [Int] = [], daysOfTheMonth: [Int] = [], weeks: [Int] = [], weekdays: [Weekday] = [], hours: [Int] = [], minutes: [Int] = [], seconds: [Int] = [], setPositions: [Int] = []) -> Self {
            Self(calendar: calendar, frequency: .yearly, interval: interval, end: end, matchingPolicy: matchingPolicy, repeatedTimePolicy: repeatedTimePolicy, months: months, daysOfTheYear: daysOfTheYear, daysOfTheMonth: daysOfTheMonth, weeks: weeks, weekdays: weekdays, hours: hours, minutes: minutes, seconds: seconds, setPositions: setPositions)
        }
        private enum Key: String, CodingKey { case calendar, matchingPolicy, repeatedTimePolicy, frequency, interval, end, seconds, minutes, hours, weekdays, daysOfTheMonth, daysOfTheYear, months, weeks, setPositions }
        private static let policies: [MatchingPolicy] = [.nextTime, .nextTimePreservingSmallerComponents, .previousTimePreservingSmallerComponents, .strict]
        public init(from d: any Decoder) throws {
            let c = try d.container(keyedBy: Key.self), policy = try c.decode(Int.self, forKey: .matchingPolicy)
            guard Self.policies.indices.contains(policy) else { throw DecodingError.dataCorruptedError(forKey: .matchingPolicy, in: c, debugDescription: "Unknown matching policy") }
            self.init(calendar: try c.decode(Calendar.self, forKey: .calendar), frequency: try c.decode(Frequency.self, forKey: .frequency), interval: try c.decode(Int.self, forKey: .interval), end: try c.decode(End.self, forKey: .end),
                matchingPolicy: Self.policies[policy], repeatedTimePolicy: try c.decode(Int.self, forKey: .repeatedTimePolicy) == 1 ? .last : .first,
                months: try c.decode([Month].self, forKey: .months), daysOfTheYear: try c.decode([Int].self, forKey: .daysOfTheYear), daysOfTheMonth: try c.decode([Int].self, forKey: .daysOfTheMonth), weeks: try c.decode([Int].self, forKey: .weeks),
                weekdays: try c.decode([Weekday].self, forKey: .weekdays), hours: try c.decode([Int].self, forKey: .hours), minutes: try c.decode([Int].self, forKey: .minutes), seconds: try c.decode([Int].self, forKey: .seconds), setPositions: try c.decode([Int].self, forKey: .setPositions))
        }
        public func encode(to e: any Encoder) throws {
            var c = e.container(keyedBy: Key.self)
            try c.encode(calendar, forKey: .calendar)
            try c.encode(Self.policies.firstIndex(of: matchingPolicy)!, forKey: .matchingPolicy)
            try c.encode(repeatedTimePolicy == .last ? 1 : 0, forKey: .repeatedTimePolicy)
            try c.encode(frequency, forKey: .frequency)
            try c.encode(interval, forKey: .interval)
            try c.encode(end, forKey: .end)
            for (k, v) in [(Key.seconds, seconds), (.minutes, minutes), (.hours, hours), (.daysOfTheMonth, daysOfTheMonth), (.daysOfTheYear, daysOfTheYear), (.weeks, weeks), (.setPositions, setPositions)] { try c.encode(v, forKey: k) }
            try c.encode(weekdays, forKey: .weekdays)
            try c.encode(months, forKey: .months)
        }
        /// The moments of something that happens first at `start`, those of `range` alone when it is given.
        public func recurrences(of start: Date, in range: Range<Date>? = nil) -> some (Sequence<Date> & Sendable) { DateSequence { var walk = Recurrences(self, start, range); return { walk.next() } } }
    }
}

/// Goes from period to period: a year's, a month's … an hour's moments are found together, put in order and given one by one.
private struct Recurrences {
    private struct Day { let start: Date, month: Int, isLeap: Bool, day: Int, left: Int, weekday: Int }
    private let r: Calendar.RecurrenceRule, c: Calendar, start: Date, range: Range<Date>?, own: DateComponents
    private var turn = 0, ready: [Date] = [], given = 0, over = false, empty = 0
    private let first: Date

    init(_ r: Calendar.RecurrenceRule, _ start: Date, _ range: Range<Date>?) {
        (self.r, self.c, self.start, self.range) = (r, r.calendar, start, range)
        own = c.dateComponents([.month, .day, .weekday, .hour, .minute, .second, .nanosecond], from: start)
        let unit: Calendar.Component = switch r.frequency { case .minutely: .minute; case .hourly: .hour; case .daily: .day; case .weekly: .weekOfYear; case .monthly: .month; case .yearly: .year }
        first = c.dateInterval(of: unit, for: start)?.start ?? start
        over = r.interval < 1 || r.end.occurrences.map { $0 < 1 } ?? false
    }
    mutating func next() -> Date? {
        while !over {
            while !ready.isEmpty {
                let d = ready.removeFirst()
                if let end = r.end.date, d > end { over = true; return nil }
                if let range { if d >= range.upperBound { over = true; return nil }; if d < range.lowerBound { continue } }
                // Of a range only what is in it counts, as an iPhone counts.
                given += 1
                if let most = r.end.occurrences, given >= most { over = true }
                return d
            }
            guard let from = period(turn) else { over = true; return nil }
            if let end = r.end.date, from > end { over = true; return nil }
            if let range, from >= range.upperBound { over = true; return nil }
            let all = moments(from)
            turn += all.skipped
            ready = all.found.filter { $0 >= start }
            // What never comes isn't looked for without end.
            empty = ready.isEmpty ? empty + 1 : 0
            if empty > 5000 { over = true }
        }
        return nil
    }
    private func period(_ n: Int) -> Date? {
        let n = n * r.interval
        switch r.frequency {
        case .minutely: return first + Double(n * 60)
        case .hourly: return first + Double(n * 3600)
        case .daily: return c.date(byAdding: .day, value: n, to: first)
        case .weekly: return c.date(byAdding: .day, value: n * 7, to: first)
        case .monthly: return c.date(byAdding: .month, value: n, to: first)
        case .yearly: return c.date(byAdding: .year, value: n, to: first)
        }
    }

    // MARK: The days of a period

    private func number(_ w: Locale.Weekday) -> Int { switch w { case .sunday: 1; case .monday: 2; case .tuesday: 3; case .wednesday: 4; case .thursday: 5; case .friday: 6; case .saturday: 7 } }
    private func wants(_ m: Int, _ isLeap: Bool) -> Bool { r.months.isEmpty || r.months.contains { $0.index == m && $0.isLeap == isLeap } }
    /// The days of the month that begins at `d`
    private func days(ofMonth d: Date) -> [Day] {
        let p = c.dateComponents([.month, .weekday], from: d), n = c.range(of: .day, in: .month, for: d)?.count ?? 0
        return (0..<n).compactMap { i in c.date(byAdding: .day, value: i, to: d).map { Day(start: $0, month: p.month ?? 1, isLeap: p.isLeapMonth ?? false, day: i + 1, left: n - i, weekday: (p.weekday! - 1 + i) % 7 + 1) } }
    }
    private func day(_ d: Date) -> Day {
        let p = c.dateComponents([.month, .day, .weekday], from: d), n = c.range(of: .day, in: .month, for: d)?.count ?? 0
        return Day(start: d, month: p.month!, isLeap: p.isLeapMonth ?? false, day: p.day!, left: n - p.day! + 1, weekday: p.weekday!)
    }
    private func isDay(_ d: Day) -> Bool { r.daysOfTheMonth.isEmpty || r.daysOfTheMonth.contains(d.day) || r.daysOfTheMonth.contains(-d.left) }
    /// Whether a weekday is asked for; `at` says which of its kind it is in the month or the year, from either end.
    private func isWeekday(_ w: Int, _ at: (Int, Int)?) -> Bool {
        r.weekdays.isEmpty || r.weekdays.contains {
            switch $0 {
            case .every(let d): number(d) == w
            case .nth(let n, let d): number(d) == w && at.map { n == $0.0 || n == -$0.1 } ?? true
            }
        }
    }

    /// No day is asked for: it is the one that the start has.
    private var isPlain: Bool { r.daysOfTheMonth.isEmpty && r.daysOfTheYear.isEmpty && r.weeks.isEmpty && r.weekdays.isEmpty }
    /// The days that are wanted of a month or a year, and those that would be if the month had them: the day after its last.
    private func days(_ from: Date) -> [(start: Date, missing: Bool)] {
        var out: [(Date, Bool)] = [], month = from
        guard let end = c.dateInterval(of: r.frequency == .monthly ? .month : .year, for: from)?.end else { return [] }
        let inMonth = r.frequency == .monthly || !r.months.isEmpty, all = r.frequency == .yearly ? c.range(of: .day, in: .year, for: from)?.count ?? 365 : 0
        var before = 0
        while month < end {
            let p = c.dateComponents([.month], from: month), isLeap = p.isLeapMonth ?? false
            guard let next = c.date(byAdding: .month, value: 1, to: month), next > month else { break }
            let length = c.range(of: .day, in: .month, for: month)?.count ?? 0
            defer { month = next; before += length }
            if !wants(p.month!, isLeap) { continue }
            if isPlain {
                if r.frequency == .yearly, r.months.isEmpty, p.month != own.month || isLeap != own.isLeapMonth ?? false { continue }
                if own.day! > length { out.append((next, true)) } else if let d = c.date(byAdding: .day, value: own.day! - 1, to: month) { out.append((d, false)) }
                continue
            }
            for d in days(ofMonth: month) where isDay(d) {
                let n = before + d.day
                if !r.daysOfTheYear.isEmpty, !r.daysOfTheYear.contains(n), !r.daysOfTheYear.contains(n - all - 1) { continue }
                if !r.weeks.isEmpty {
                    let w = c.component(.weekOfYear, from: d.start), last = c.range(of: .weekOfYear, in: .yearForWeekOfYear, for: d.start)?.count ?? 52
                    if !r.weeks.contains(w) && !r.weeks.contains(w - last - 1) { continue }
                    if r.weekdays.isEmpty, r.daysOfTheMonth.isEmpty, r.daysOfTheYear.isEmpty, d.weekday != own.weekday { continue }
                }
                if isWeekday(d.weekday, inMonth ? ((d.day - 1) / 7 + 1, (d.left - 1) / 7 + 1) : ((n - 1) / 7 + 1, (all - n) / 7 + 1)) { out.append((d.start, false)) }
            }
        }
        return out
    }

    // MARK: The moments of a period

    private func moments(_ from: Date) -> (found: [Date], skipped: Int) {
        var out: [Date] = [], skipped = 1
        func at(_ d: Date, _ hours: [Int], _ minutes: [Int], missing: Bool = false) {
            let day = c.wall(d).day
            for h in hours { for m in minutes { for s in r.seconds.isEmpty ? [own.second!] : r.seconds {
                out += c.times(day, DateComponents(hour: h, minute: m, second: s, nanosecond: own.nanosecond), r.matchingPolicy, r.repeatedTimePolicy == .last, missing: missing).map { $0.0 }
            } } }
        }
        let hours = r.hours.isEmpty ? [own.hour!] : r.hours, minutes = r.minutes.isEmpty ? [own.minute!] : r.minutes
        switch r.frequency {
        case .monthly, .yearly: for (d, missing) in days(from) { at(d, hours, minutes, missing: missing) }
        case .weekly:
            for i in 0..<7 {
                guard let d = c.date(byAdding: .day, value: i, to: from) else { continue }
                let w = (c.component(.weekday, from: from) - 1 + i) % 7 + 1
                if r.weekdays.isEmpty ? w != own.weekday : !isWeekday(w, nil) { continue }
                if !r.months.isEmpty { let p = c.dateComponents([.month], from: d); if !wants(p.month!, p.isLeapMonth ?? false) { continue } }
                at(d, hours, minutes)
            }
        case .daily, .hourly, .minutely:
            let d = day(from), step = Double(r.interval) * (r.frequency == .hourly ? 3600 : 60)
            /// Everything before that moment is passed over at once.
            func pass(_ end: Date?) { if let end { skipped = max(1, r.frequency == .daily ? (c.dateComponents([.day], from: from, to: end).day! + r.interval - 1) / r.interval : Int((end.timeIntervalSince(from) / step).rounded(.up))) } }
            if !wants(d.month, d.isLeap) { pass(c.dateInterval(of: .month, for: from)?.end); break }
            var fits = isDay(d) && isWeekday(d.weekday, ((d.day - 1) / 7 + 1, (d.left - 1) / 7 + 1))
            if fits, !r.daysOfTheYear.isEmpty { let n = c.component(.dayOfYear, from: from); fits = r.daysOfTheYear.contains(n) || r.daysOfTheYear.contains(n - c.range(of: .day, in: .year, for: from)!.count - 1) }
            if !fits { if r.frequency != .daily { pass(c.dateInterval(of: .day, for: from)?.end) }; break }
            if r.frequency == .daily { at(from, hours, minutes); break }
            let p = c.dateComponents([.hour, .minute], from: from)
            if !r.hours.isEmpty, !r.hours.contains(p.hour!) { pass(c.dateInterval(of: .hour, for: from)?.end); break }
            if r.frequency == .minutely, !r.minutes.isEmpty, !r.minutes.contains(p.minute!) { break }
            for m in r.frequency == .hourly ? minutes : [0] { for s in r.seconds.isEmpty ? [own.second!] : r.seconds { out.append(from + Double(m * 60 + s) + Double(own.nanosecond ?? 0) / 1e9) } }
        }
        out.sort()
        if !r.setPositions.isEmpty {
            var one: [Date] = []
            for d in out where one.last != d { one.append(d) }
            out = one.indices.filter { r.setPositions.contains($0 + 1) || r.setPositions.contains($0 - one.count) }.map { one[$0] }
        }
        return (out, skipped)
    }
}
