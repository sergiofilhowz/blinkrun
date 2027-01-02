// Days and times as people write them: `tomorrow at 5pm`, `Tuesday, March 5, 2024`, `3/5/24, 17:30–18:30`. A text is cut into words, numbers
// and signs (`TextPieces`); from each place on, a day, a time or both are read as far as they go.

struct DateFinder {
    struct Clock { var hour = 0, minute = 0, second = 0, half: Bool?, zone: TimeZone?, sure = false }
    private struct Day { var date: DateComponents, last: DateComponents?, rough: Clock?, sure = true }

    private let p: TextPieces, calendar: Calendar, now: Date, dayFirst: Bool
    var found: [NSDateCheckingResult] = []

    init(_ p: TextPieces, now: Date = Date(), zone: TimeZone = .current) {
        var c = Calendar(identifier: .gregorian); c.timeZone = zone; c.locale = Locale(identifier: "en_US_POSIX")
        let order = DateFormatter.dateFormat(fromTemplate: "yMd", options: 0, locale: .current) ?? ""
        (self.p, calendar, self.now) = (p, c, now)
        dayFirst = (order.firstIndex(of: "d") ?? order.endIndex) < (order.firstIndex { $0 == "M" || $0 == "L" } ?? order.endIndex)
    }

    private static let months: [String: Int] = {
        let names = ["january", "february", "march", "april", "may", "june", "july", "august", "september", "october", "november", "december"]
        var out: [String: Int] = ["sept": 9]
        for (i, n) in names.enumerated() { out[n] = i + 1; out[String(n.prefix(3))] = i + 1 }
        return out
    }()
    private static let weekdays: [String: Int] = {
        let names = ["sunday", "monday", "tuesday", "wednesday", "thursday", "friday", "saturday"]
        var out = ["tues": 3, "weds": 4, "thur": 5, "thurs": 5]
        for (i, n) in names.enumerated() { out[n] = i + 1; out[String(n.prefix(3))] = i + 1 }
        return out
    }()
    private static let parts: [String: Clock] = ["morning": Clock(hour: 9), "afternoon": Clock(hour: 15), "evening": Clock(hour: 18), "night": Clock(hour: 20)]
    private static let zones: [String: String] = [
        "gmt": "GMT", "utc": "GMT", "z": "GMT", "est": "EST", "edt": "EDT", "et": "America/New_York", "cst": "CST", "cdt": "CDT", "ct": "America/Chicago", "mst": "MST", "mdt": "MDT", "mt": "America/Denver",
        "pst": "PST", "pdt": "PDT", "pt": "America/Los_Angeles", "cet": "CET", "cest": "CEST", "bst": "BST", "ist": "IST", "jst": "JST",
    ]

    // MARK: A day

    private func plus(_ days: Int) -> DateComponents { calendar.dateComponents([.year, .month, .day], from: calendar.date(byAdding: .day, value: days, to: now)!) }
    private func exists(_ y: Int, _ m: Int, _ d: Int) -> Bool {
        guard (1...12).contains(m), d >= 1 else { return false }
        return d <= [31, y % 4 == 0 && (y % 100 != 0 || y % 400 == 0) ? 29 : 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31][m - 1]
    }
    private func whole(_ n: TextPieces.Piece) -> Int? { n.digits == 4 ? n.value : n.digits == 2 ? n.value + (n.value < 50 ? 2000 : 1900) : nil }
    /// A year after a day, with or without a comma
    private func year(_ i: inout Int) -> Int? {
        var k = i
        if p.sign(k) == "," { k += 1 }
        guard let n = p.number(k), p.all[k].gap, n.digits == 4, (1000...2999).contains(n.value), ![":", "/"].contains(p.sign(k + 1)) || !p.joined(k + 1) else { return nil }
        i = k + 1
        return n.value
    }
    private func ordinal(_ i: inout Int) -> Int? {
        guard let n = p.number(i), n.digits <= 2, (1...31).contains(n.value) else { return nil }
        i += 1
        if p.joined(i), p.isOneOf(i, ["st", "nd", "rd", "th"]) { i += 1 }
        return n.value
    }
    private func month(_ i: inout Int) -> Int? {
        guard let m = DateFinder.months[p.word(i)] else { return nil }
        i += 1
        if p.sign(i) == ".", p.joined(i), p.all[i - 1].digits <= 4 { i += 1 }
        return m
    }
    private func made(_ y: Int?, _ m: Int, _ d: Int) -> Day? {
        let here = calendar.component(.year, from: now)
        guard exists(y ?? here, m, d) else { return nil }
        return Day(date: DateComponents(year: y ?? here, month: m, day: d))
    }
    /// The next such weekday; today is one.
    private func next(_ w: Int, _ weeks: Int = 0) -> Day { let n = (w - calendar.component(.weekday, from: now) + 7) % 7; return Day(date: plus(n + 7 * weeks)) }

    private func day(_ i: inout Int) -> Day? {
        var k = i
        switch p.word(k) {
        case "today", "tonight", "tomorrow", "yesterday":
            var d = Day(date: plus(p.word(k) == "tomorrow" ? 1 : p.word(k) == "yesterday" ? -1 : 0))
            if p.word(k) == "tonight" { d.rough = DateFinder.parts["night"] } else if let rough = DateFinder.parts[p.word(k + 1)] { d.rough = rough; k += 1 }
            i = k + 1
            return d
        case "this", "next", "last":
            let way = p.word(k)
            if way == "this", let rough = DateFinder.parts[p.word(k + 1)] { i = k + 2; return Day(date: plus(0), rough: rough) }
            if let w = DateFinder.weekdays[p.word(k + 1)] { i = k + 2; var d = next(w, way == "next" ? 0 : way == "last" ? -1 : 0); if let rough = DateFinder.parts[p.word(i)] { d.rough = rough; i += 1 }; return d }
            return nil
        default: break
        }
        if let w = DateFinder.weekdays[p.word(k)] {
            k += 1
            if p.sign(k) == ".", p.joined(k) { k += 1 }
            var d = next(w), j = k
            if p.sign(j) == "," { j += 1 }
            if let exact = calendarDay(&j) { i = j; return exact }
            // `sat` and `sun` are words too: short ones need a time after them.
            d.sure = p.word(k - 1).count > 5 || p.sign(k - 1) == "."
            if let rough = DateFinder.parts[p.word(k)] { d.rough = rough; k += 1 }
            i = k
            return d
        }
        return calendarDay(&i)
    }
    /// `March 5, 2024`, `5 March 2024`, `3/5/24`, `2024-03-05`
    private func calendarDay(_ i: inout Int) -> Day? {
        var k = i
        if let m = month(&k) {
            var j = k
            if let d = ordinal(&j), !(p.sign(j) == ":" && p.joined(j)) {
                var last: Int?
                if p.word(j) != "and", var n = through(j), let to = ordinal(&n), to > d, half(&n) == nil, p.sign(n) != ":" { (last, j) = (to, n) }
                let y = year(&j)
                if var out = made(y, m, d) { if let last { out.last = made(y, m, last)?.date }; i = j; return out }
            }
            return nil
        }
        if p.word(k) == "the", p.number(k + 1) != nil { k += 1 }
        let first = k
        if let d = ordinal(&k) {
            var j = k
            if p.word(j) == "of" || p.sign(j) == "-" && p.joined(j) { j += 1 }
            if let m = month(&j) {
                if p.sign(j) == "-", p.joined(j), let n = p.number(j + 1), p.joined(j + 1), let y = whole(n), let out = made(y, m, d) { i = j + 2; return out }
                let y = year(&j)
                if let out = made(y, m, d) { i = j; return out }
            }
        }
        // In digits alone
        guard let a = p.number(first), ["/", "-", "."].contains(p.sign(first + 1)), p.joined(first + 1), let b = p.number(first + 2), p.joined(first + 2) else { return nil }
        let between = p.sign(first + 1)
        guard p.sign(first + 3) == between, p.joined(first + 3), let c = p.number(first + 4), p.joined(first + 4) else { return nil }
        if a.digits == 4, b.digits <= 2, c.digits <= 2 { if let out = made(a.value, b.value, c.value) { i = first + 5; return out }; return nil }
        guard a.digits <= 2, b.digits <= 2, let y = whole(c) else { return nil }
                for (m, d) in dayFirst ? [(b.value, a.value), (a.value, b.value)] : [(a.value, b.value), (b.value, a.value)] { if let out = made(y, m, d) { i = first + 5; return out } }
        return nil
    }

    // MARK: A time

    /// `EST`, `+02:00`, `GMT+2`; a dash is one to another time unless seconds stand before it.
    private func zone(_ i: inout Int, _ exact: Bool) -> TimeZone? {
        let named = p.isOneOf(i, ["gmt", "utc"]), k = named ? i + 1 : i
        if p.sign(k) == "+" || ["-", "−"].contains(p.sign(k)) && (named || exact), named && p.joined(k) || p.joined(k) && p.joined(k + 1) || !p.joined(k) && p.joined(k + 1) && p.sign(k) == "+", let n = p.number(k + 1), p.joined(k + 1) {
            let short = n.digits <= 2, more = p.sign(k + 2) == ":" && p.joined(k + 2) ? p.number(k + 3) : nil
            guard short || n.digits == 4 else { return nil }
            let minutes = short ? n.value * 60 + (more?.value ?? 0) : n.value / 100 * 60 + n.value % 100
            guard minutes <= 14 * 60 else { return nil }
            i = more != nil ? k + 4 : k + 2
            return TimeZone(secondsFromGMT: (p.sign(k) == "+" ? 1 : -1) * minutes * 60)
        }
        guard let id = DateFinder.zones[p.word(i)] else { return nil }
        i += 1
        return TimeZone(abbreviation: id) ?? TimeZone(identifier: id)
    }
    /// `am`, `p.m.`: whether it is the second half of the day
    private func half(_ i: inout Int) -> Bool? {
        switch p.word(i) {
        case "am", "pm": defer { i += 1 }; return p.word(i) == "pm"
        case "a", "p":
            guard p.sign(i + 1) == ".", p.joined(i + 1), p.word(i + 2) == "m", p.joined(i + 2) else { return nil }
            defer { i += p.sign(i + 3) == "." && p.joined(i + 3) ? 4 : 3 }
            return p.word(i) == "p"
        default: return nil
        }
    }
    private func clock(_ i: inout Int) -> Clock? {
        if p.isOneOf(i, ["noon", "midnight"]) { defer { i += 1 }; return Clock(hour: p.word(i) == "noon" ? 12 : 0, sure: true) }
        guard let h = p.number(i), h.digits <= 2, h.value <= 24 else { return nil }
        var c = Clock(hour: h.value), k = i + 1, exact = false
        if p.sign(k) == ":", p.joined(k), let m = p.number(k + 1), p.joined(k + 1), m.digits == 2 {
            guard m.value < 60 else { return nil }
            (c.minute, c.sure, k) = (m.value, true, k + 2)
            if p.sign(k) == ":", p.joined(k), let s = p.number(k + 1), p.joined(k + 1), s.digits == 2, s.value < 60 { (c.second, exact, k) = (s.value, true, k + 2) }
        }
        if let late = half(&k) {
            guard (1...12).contains(c.hour) else { return nil }
            (c.half, c.sure) = (late, true)
            c.hour = c.hour % 12 + (late ? 12 : 0)
        } else if p.sign(k) == "'" || p.sign(k) == "’", p.word(k - 1) == "o", p.word(k + 1) == "clock" { k += 2; c.sure = true }
        guard c.hour < 24 || c.hour == 24 && c.minute == 0 else { return nil }
        c.zone = c.sure ? zone(&k, exact) : nil
        i = k
        return c
    }
    private static let dashes: Set<String> = ["-", "–", "—"]
    /// What stands between two that belong together
    private func through(_ i: Int) -> Int? { DateFinder.dashes.contains(p.sign(i)) || p.isOneOf(i, ["to", "until", "till", "and"]) ? i + 1 : nil }
    /// A time and, where there is one, the other that it goes on to
    private func clocks(_ i: inout Int) -> (Clock, Clock?)? {
        var k = i
        guard var a = clock(&k) else { return nil }
        i = k
        guard var j = through(k), p.word(k) != "and" || p.word(i - 2) == "between", let b = clock(&j), a.sure || b.sure else { return (a, nil) }
        // `5-6pm`: the first is of the half that the other says.
        if a.half == nil, let late = b.half, a.hour <= 12 { a.hour = a.hour % 12 + (late ? 12 : 0); if a.hour > b.hour { a.hour -= 12 } }
        a.sure = true
        if a.zone == nil { a.zone = b.zone }
        i = j
        return (a, b)
    }

    // MARK: Both

    private func moment(_ d: DateComponents, _ c: Clock) -> Date? {
        var k = calendar, d = d
        if let z = c.zone { k.timeZone = z }
        (d.hour, d.minute, d.second) = (c.hour, c.minute, c.second)
        return k.date(from: d)
    }
    private func read(_ i: inout Int) -> NSDateCheckingResult? {
        let from = i
        var k = i, d: Day?, t: (Clock, Clock?)?, last: DateComponents?
        let asked = p.isOneOf(k, ["at", "from", "between"]) || p.sign(k) == "@"
        if asked { k += 1; t = clocks(&k); if t == nil { return nil } } else if let one = day(&k) { d = one } else { t = clocks(&k); guard let c = t?.0, c.sure else { return nil } }
        if d != nil {
            last = d!.last
            var j = k
            if p.sign(j) == "," || p.word(j) == "t" && p.joined(j) && p.joined(j + 1) { j += 1 }
            let said = p.isOneOf(j, ["at", "from", "between"]) || p.sign(j) == "@"
            if said { j += 1 }
            if let c = clocks(&j), said || c.0.sure { t = c; k = j; d!.sure = true }
            else if d!.last == nil, p.word(k) != "and", let j2 = through(k) { var j = j2; if let other = day(&j) { last = other.date; k = j } }
        } else {
            var j = k
            if p.sign(j) == "," { j += 1 }
            if p.word(j) == "on" { j += 1 }
            if let one = day(&j) { d = one; k = j }
        }
        if d?.sure == false, d?.rough == nil, last == nil { return nil }
        // `noon` alone isn't a time of any day, nor is `at 5`.
        if d == nil, let c = t?.0, !c.sure || p.isOneOf(from, ["noon", "midnight"]) { return nil }
        let date = d?.date ?? plus(0), c = t?.0 ?? d?.rough ?? Clock(hour: 12)
        guard let start = moment(date, c) else { return nil }
        var long: TimeInterval = 0
        if let end = t?.1 { var e = end; e.zone = c.zone; if let to = moment(date, e) { long = to.timeIntervalSince(start); if long < 0 { long += 86400 } } }
        if let last, let to = moment(last, c) { long = to.timeIntervalSince(start) }
        i = k
        return NSDateCheckingResult(NSRange(p.all[from].at.lowerBound..<p.all[k - 1].at.upperBound), start, max(0, long), c.zone)
    }
    mutating func run() {
        var i = 0
        while i < p.all.count {
            var k = i
            // What hangs on a word or a number before it is a part of that.
            let free = p.all[i].gap || p.all[i - 1].kind == .sign && ![".", "/", "-", ":", "@", "$", "€", "£", "#", "+"].contains(p.all[i - 1].text)
            if free, let one = read(&k), !(p.joined(k) && (p.all[k].kind != .sign || ["/", "%", ":"].contains(p.all[k].text))) { found.append(one); i = k } else { i += 1 }
        }
    }
}
