// Finding the next time that a calendar says something.

extension Calendar {
    /// The days, one after the other, whose own components are the wanted ones; `past` is one that would be if its month had it.
    private struct Days {
        let c: Calendar, want: DateComponents, forward: Bool
        var day: Int, left = 800
        /// A day that isn't there, and the one after it.
        var missing = false

        /// The first such weekday of each such month alone, as Apple's has it, and not of the month it starts in.
        let once: Bool

        init(_ c: Calendar, _ want: DateComponents, from start: Int, _ forward: Bool) {
            (self.c, self.want, self.forward) = (c, want, forward)
            once = forward && want.month != nil && want.day == nil && want.weekday != nil && want.weekdayOrdinal == nil && want.dayOfYear == nil && want.weekOfMonth == nil && want.weekOfYear == nil
            let p = c.parts(start), timed = want.hour != nil || want.minute != nil || want.second != nil || want.nanosecond != nil
            if once, c.month(p).number == want.month { day = start - p.day + 1 + c.length(p.year, p.month) } else if forward { day = start - 1 } else {
                // Backwards, the day that it is already doesn't count.
                day = want.day == p.day && want.month == nil || !timed && want.day == nil && want.weekday == p.weekday ? start - 1 : start + 1
            }
        }

        private func start(_ y: Int, _ m: Int, _ d: Int = 1) -> Int { c.almanac == nil ? Civil.day(y, m, d, julian: c.julian) : c.first(y, m) + d - 1 }
        private func fits(_ d: Int, _ p: Calendar.Parts) -> Bool {
            if let w = want.weekday, w != p.weekday { return false }
            if let n = want.day, n != p.day { return false }
            if let n = want.dayOfYear, n != p.ofYear { return false }
            if let n = want.weekdayOrdinal, n != (p.day - 1) / 7 + 1 { return false }
            guard want.weekOfYear != nil || want.weekOfMonth != nil || want.yearForWeekOfYear != nil else { return true }
            let all = c.dateComponents([.weekOfYear, .weekOfMonth, .yearForWeekOfYear], from: c.noon(d))
            if let n = want.weekOfYear, n != all.weekOfYear { return false }
            if let n = want.weekOfMonth, n != all.weekOfMonth { return false }
            if let n = want.yearForWeekOfYear, n != all.yearForWeekOfYear { return false }
            // Without a weekday it is the week's first day that is meant.
            return want.weekday != nil || want.day != nil || want.dayOfYear != nil || p.weekday == c.firstWeekday || want.yearForWeekOfYear != nil && want.weekOfYear == nil && all.weekOfYear == 1 && p.weekday == c.firstWeekday
        }
        /// Months that aren't wanted are stepped over whole, and so are years.
        mutating func next() -> Int? {
            while left > 0 {
                let p = c.parts(day), said = c.dateComponents([.era, .year], from: c.noon(day))
                func skip(_ y: Int, _ m: Int) { day = start(y, m); if !forward { day -= 1 }; left -= 1 }
                if let y = want.year {
                    let have = said.year!
                    if have != y || want.era.map({ $0 != said.era! }) ?? false {
                        if (have < y) != forward || abs(have - y) > 100_000 { return nil }
                        let to = p.year + (y - have)
                        day = forward ? start(to, 1) : start(to + 1, 1) - 1; left -= 1
                        continue
                    }
                }
                let quarter = want.quarter.map { (p.month - 1) / 3 + 1 != $0 } ?? false, final = c.months(p.year)
                if want.month.map({ $0 != c.month(p).number }) ?? false || quarter {
                    guard c.ours || want.quarter == nil, want.month.map({ c.maximumRange(of: .month)!.contains($0) }) ?? true, want.quarter.map({ (1...4).contains($0) }) ?? true else { return nil }
                    if forward { if p.month == final { skip(p.year + 1, 1) } else { skip(p.year, p.month + 1) } } else { skip(p.year, p.month) }
                    continue
                }
                let last = c.length(p.year, p.month)
                if let n = want.day, n > last, n <= 31, want.weekday == nil {
                    // Not there this month: it would come after its last day.
                    let end = start(p.year, p.month, last) + 1
                    // The other calendars go on to a year that has it.
                    if !c.ours, want.month != nil { day = forward ? end : end - 1 - last; left -= 1; continue }
                    day = forward ? end : end - 1 - last
                    left -= 1; missing = true
                    return end
                }
                if let n = want.day, n < 1 || n > 31 { return nil }
                missing = false
                if want.day != nil || want.dayOfYear == nil && want.weekdayOrdinal == nil && want.weekday == nil && want.weekOfYear == nil && want.weekOfMonth == nil && want.yearForWeekOfYear == nil {
                    // Only the first day will do when no day is asked for but a month or a year is.
                    let n = want.day ?? 1
                    if want.day == nil, want.month == nil, want.year == nil, want.quarter == nil, want.era == nil { defer { day += forward ? 1 : -1 }; return day }
                    let first = want.day == nil && want.month == nil ? want.quarter.map { ($0 - 1) * 3 + 1 } ?? 1 : p.month, that = start(p.year, first, n)
                    let there = forward ? day <= that : day >= that
                    if forward { if p.month == final || want.month == nil && want.day == nil { skip(p.year + 1, 1) } else { skip(p.year, p.month + 1) } } else { skip(p.year, want.month == nil && want.day == nil ? 1 : p.month) }
                    if there, want.weekday.map({ $0 == Civil.weekday(that) }) ?? true, fits(that, c.parts(that)) { return that }
                    continue
                }
                let one = day, ok = fits(one, p)
                day += forward ? 1 : -1
                if ok {
                    left = 800
                    if once { day = one - p.day + 1 + last }
                    return one
                }
                if !((day - one) % 31 == 0) { tick += 1; if tick > 31 { tick = 0; left -= 1 } }
            }
            return nil
        }
        private var tick = 0
    }
    private func noon(_ day: Int) -> Date { Date(timeIntervalSinceReferenceDate: Double(day * 86400 + 43200 - timeZone.zone.at(day * 86400).offset)) }

    /// The moments of a day that have the wanted time.
    func times(_ day: Int, _ want: DateComponents, _ policy: MatchingPolicy, _ last: Bool, missing: Bool) -> [(Date, Bool)] {
        let zone = timeZone.zone
        if missing {
            switch policy {
            case .strict: return []
            case .nextTime: return [(startOfDay(for: noon(day)), false)]
            case .nextTimePreservingSmallerComponents: return times(day, want, policy, last, missing: false).map { ($0.0, false) }
            case .previousTimePreservingSmallerComponents: return times(day - 1, want, policy, last, missing: false).map { ($0.0, false) }
            }
        }
        let bare = want.hour == nil && want.minute == nil && want.second == nil && want.nanosecond == nil
        if bare { return [(startOfDay(for: noon(day)), true)] }
        let part = Double(want.nanosecond ?? 0) / 1e9
        var out: [(Date, Bool)] = []
        for h in want.hour.map({ [$0] }) ?? Array(0..<24) {
            for m in want.minute.map({ [$0] }) ?? (want.hour != nil || want.second == nil && want.nanosecond == nil ? [0] : Array(0..<60)) {
                for s in want.second.map({ [$0] }) ?? (want.hour != nil || want.minute != nil || want.nanosecond == nil ? [0] : Array(0..<60)) {
                    guard (0..<24).contains(h), (0..<60).contains(m), (0..<60).contains(s) else { return [] }
                    let wall = day * 86400 + h * 3600 + m * 60 + s, t = zone.gmt(wall, last: last)
                    if t + zone.at(t).offset == wall { out.append((Date(timeIntervalSinceReferenceDate: Double(t) + part), true)); continue }
                    // The clock jumped over it.
                    if want.hour == nil { continue }
                    let jump = zone.next(t - 86400) ?? t
                    switch policy {
                    case .strict: break
                    case .nextTime: out.append((Date(timeIntervalSinceReferenceDate: Double(jump)), false))
                    case .nextTimePreservingSmallerComponents: out.append((Date(timeIntervalSinceReferenceDate: Double(t) + part), false))
                    case .previousTimePreservingSmallerComponents: out.append((Date(timeIntervalSinceReferenceDate: Double(wall - 3600 - zone.at(jump - 1).offset) + part), false))
                    }
                }
            }
        }
        return out
    }

    public func enumerateDates(startingAfter start: Date, matching want: DateComponents, matchingPolicy: MatchingPolicy, repeatedTimePolicy: RepeatedTimePolicy = .first, direction: SearchDirection = .forward, using f: (Date?, Bool, inout Bool) -> Void) {
        var own = self
        if let t = want.timeZone { own.timeZone = t }
        let forward = direction == .forward
        guard Component.counted.contains(where: { want.value(for: $0) != nil }) else { return }
        var days = Days(own, want, from: own.wall(start).day, forward), stop = false, before = start
        while let day = days.next() {
            let all = own.times(day, want, matchingPolicy, repeatedTimePolicy == .last, missing: days.missing)
            for (d, exact) in forward ? all : all.reversed() where forward ? d > before : d < before {
                before = d
                f(d, exact, &stop)
                if stop { return }
            }
        }
    }
    public func nextDate(after d: Date, matching want: DateComponents, matchingPolicy: MatchingPolicy, repeatedTimePolicy: RepeatedTimePolicy = .first, direction: SearchDirection = .forward) -> Date? {
        var out: Date?
        enumerateDates(startingAfter: d, matching: want, matchingPolicy: matchingPolicy, repeatedTimePolicy: repeatedTimePolicy, direction: direction) { found, _, stop in out = found; stop = true }
        return out
    }
    public func date(bySettingHour h: Int, minute m: Int, second s: Int, of d: Date, matchingPolicy: MatchingPolicy = .nextTime, repeatedTimePolicy: RepeatedTimePolicy = .first, direction: SearchDirection = .forward) -> Date? {
        guard let day = dateInterval(of: .day, for: d) else { return nil }
        let want = DateComponents(hour: h, minute: m, second: s)
        let out = nextDate(after: direction == .forward ? day.start - 0.5 : day.end, matching: want, matchingPolicy: matchingPolicy, repeatedTimePolicy: repeatedTimePolicy, direction: direction)
        guard let out, let end = date(byAdding: .day, value: 1, to: day.start) else { return nil }
        return out < day.start || out > end ? nil : out
    }
    public func date(bySetting c: Component, value: Int, of d: Date) -> Date? {
        if component(c, from: d) == value { return d }
        var want = DateComponents()
        want.setValue(value, for: c)
        return nextDate(after: d, matching: want, matchingPolicy: .nextTime)
    }
    public func date(_ d: Date, matchesComponents want: DateComponents) -> Bool {
        var own = self
        if let t = want.timeZone { own.timeZone = t }
        return Component.counted.allSatisfy { c in
            guard let v = want.value(for: c) else { return true }
            let have = own.component(c, from: d)
            return c == .nanosecond ? abs(have - v) <= 500 : have == v
        }
    }

    private func dates(_ start: Date, _ range: Range<Date>?, _ next: @escaping @Sendable (Int) -> Date?) -> DateSequence {
        DateSequence { var n = 1; return { while let d = next(n) { n += 1; if let range { if d >= range.upperBound { return nil }; if d < range.lowerBound { continue } }; return d }; return nil } }
    }
    public func dates(byAdding c: Component, value: Int = 1, startingAt start: Date, in range: Range<Date>? = nil, wrappingComponents w: Bool = false) -> DateSequence { dates(start, range) { date(byAdding: c, value: value * $0, to: start, wrappingComponents: w) } }
    public func dates(byAdding c: DateComponents, startingAt start: Date, in range: Range<Date>? = nil, wrappingComponents w: Bool = false) -> DateSequence {
        dates(start, range) { n in
            var all = c
            for one in Component.counted { if let v = c.value(for: one) { all.setValue(v * n, for: one) } }
            return date(byAdding: all, to: start, wrappingComponents: w)
        }
    }
    public func dates(byMatching want: DateComponents, startingAt start: Date, in range: Range<Date>? = nil, matchingPolicy: MatchingPolicy = .nextTime, repeatedTimePolicy: RepeatedTimePolicy = .first, direction: SearchDirection = .forward) -> DateSequence {
        DateSequence {
            var at = start, first = true
            return {
                while true {
                    if first { first = false; if date(start, matchesComponents: want), range?.contains(start) ?? true { return start } }
                    guard let d = nextDate(after: at, matching: want, matchingPolicy: matchingPolicy, repeatedTimePolicy: repeatedTimePolicy, direction: direction) else { return nil }
                    at = d
                    if let range { if direction == .forward ? d >= range.upperBound : d < range.lowerBound { return nil }; if !range.contains(d) { continue } }
                    return d
                }
            }
        }
    }
}
public struct DateSequence: Sequence, @unchecked Sendable {
    let make: () -> () -> Date?
    init(_ make: @escaping () -> () -> Date?) { self.make = make }
    public func makeIterator() -> AnyIterator<Date> { AnyIterator(make()) }
}
