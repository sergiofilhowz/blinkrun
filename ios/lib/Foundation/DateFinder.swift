// Days and times as people write them: `tomorrow at 5pm`, `Tuesday, March 5, 2024`, `3/5/24, 17:30–18:30`, `5 de março às 17h`. From each
// word or number on everything that a language (`DateTongue`) could mean by it is read; what reaches farthest and may end there is taken.

struct DateFinder {
    struct Clock {
        var hour: Int, minute = 0, second = 0
        /// Of the day's second half, where that is said
        var late: Bool?
        /// 2: an hour by itself, 1: after a word like `at`, 0: a number, which needs a day
        var sure = 0
        /// As it's written it's no other hour twelve hours on: 05, 17
        var fixed = false
        /// With minutes, with seconds; `noon`
        var full = false, exact = false, named = false
        var zone: TimeZone?
        var seconds: Int { minute * 60 + second }
    }
    struct Day {
        var date: DateComponents, begins: Int
        /// `evening`
        var part: Character?
        /// 3: a day by itself, 2: after a word like `on`, 1: with an hour, 0: only with a day of the month
        var sure = 3
        var last: DateComponents?
        /// In numbers with its year: a letter may stand right after it
        var digits = false
        var yearless = false, weekday = false
        /// `sun`, which is a word too: a number right after it isn't its hour.
        var shy = false
    }

    private let p: TextPieces, calendar: Calendar, now: Date, today: DateComponents, tongues: [DateTongue], order: (monthFirst: Bool, yearFirst: Bool)
    private var t = DateTongue.en, from = 0
    private var best: (range: Range<Int>, start: Date, long: TimeInterval, zone: TimeZone?)?
    var found: [NSDateCheckingResult] = []

    init(_ p: TextPieces, now: Date = Date(), zone: TimeZone = .current, locale: Locale = .current) {
        var c = Calendar(identifier: .gregorian); c.timeZone = zone; c.locale = Locale(identifier: "en_US_POSIX")
        let region = locale.region?.identifier ?? "US", order = DateFormatter.dateFormat(fromTemplate: "yMd", options: 0, locale: Locale(identifier: "\(locale.language.languageCode?.identifier ?? "en")_\(region)")) ?? "M/d/y"
        func at(_ c: Character) -> Int { order.firstIndex(of: c).map { order.distance(from: order.startIndex, to: $0) } ?? 0 }
        (self.p, calendar, self.now, tongues) = (p, c, now, DateTongue.heard(in: region))
        self.order = (at("M") < at("d"), at("y") < at("M"))
        today = c.dateComponents([.year, .month, .day, .weekday], from: now)
    }

    // MARK: Pieces

    /// A new line ends whatever was begun.
    private func holds(_ k: Int) -> Bool { k < p.all.count && (k <= from || !p.all[k].line) }
    private func word(_ k: Int) -> String { holds(k) ? p.word(k) : "" }
    private func sign(_ k: Int) -> String { holds(k) ? p.sign(k) : "" }
    /// Arabic's digits only where Arabic is heard
    private func number(_ k: Int) -> TextPieces.Piece? { holds(k) && (p.u[p.all[k].at.lowerBound] < 128 || tongues.last!.hourFirst == false) ? p.number(k) : nil }
    private func joined(_ k: Int) -> Bool { p.joined(k) }
    private func says(_ all: DateTongue.Phrases, _ k: Int) -> [(means: DateTongue.Meaning, end: Int)] {
        guard holds(k), let some = all.by[p.all[k].text] else { return [] }
        return some.compactMap { one in
            for j in one.words.indices.dropFirst() { guard holds(k + j), p.all[k + j].gap != one.joined[j], p.all[k + j].text == one.words[j] || one.words[j] == "'" && p.all[k + j].text == "’" else { return nil } }
            return (one.means, k + one.words.count)
        }
    }
    private static let dashes: Set<String> = ["-", "–", "—"]

    // MARK: A day

    private func plus(_ days: Int) -> DateComponents { var d = today; d.day! += days; d.weekday = nil; return d }
    /// A day of a month without its year: the next, unless it was in the month before this one.
    private func near(_ m: Int) -> Int { let far = m - today.month!; return today.year! + (far >= 11 ? -1 : far < -1 ? 1 : 0) }
    private func made(_ y: Int?, _ m: Int, _ d: Int, _ k: Int) -> Day { Day(date: DateComponents(year: y ?? near(m), month: m, day: d), begins: k, yearless: y == nil) }
    private func whole(_ n: TextPieces.Piece) -> Int? { n.digits == 4 ? (1700...2099).contains(n.value) ? n.value : nil : n.digits <= 2 ? n.value + (n.value < 50 ? 2000 : 1900) : nil }
    /// From 1 to 7 days on
    private func coming(_ w: Int) -> Int { (w - today.weekday! + 6) % 7 + 1 }
    /// `Friday the 13th`: the month next to this one where it is one, two away at most
    private func nth(_ w: Int, _ n: Int, _ k: Int) -> Day {
        for off in [0, -1, 1, -2, 2] {
            let first = calendar.date(from: DateComponents(year: today.year, month: today.month! + off, day: 1))!, days = calendar.range(of: .day, in: .month, for: first)!.count
            if calendar.component(.weekday, from: calendar.date(byAdding: .day, value: min(n, days) - 1, to: first)!) == w { return Day(date: DateComponents(year: today.year, month: today.month! + off, day: n), begins: k, weekday: true) }
        }
        return Day(date: DateComponents(year: today.year, month: today.month, day: n), begins: k)
    }
    /// A day of the month with what may hang on it: `5`, `5th`, `5.`, `1º`, `1er`; whether anything does
    private func ordinal(_ k: Int) -> (n: Int, end: Int, marked: Bool)? {
        guard let n = number(k), n.digits <= 2, (1...31).contains(n.value) else { return nil }
        if joined(k + 1) {
            let after = p.all[k + 1].text
            if t.monthFirst, after == (n.value / 10 == 1 ? "th" : ["th", "st", "nd", "rd"][safe: n.value % 10] ?? "th") { return (n.value, k + 2, true) }
            if after == t.mark, !after.isEmpty, t.mark == "." || n.value == 1 { return (n.value, k + 2, true) }
        }
        return (n.value, k + 1, false)
    }
    private func month(_ k: Int, of: Bool = false) -> (n: Int, end: Int, short: Bool, doubtful: Bool)? {
        guard let (m, e) = says(t.months, k).first else { return nil }
        let long = p.all[k].digits, short = long <= 4, doubtful = m.marks == "?" || m.marks == "," && !of || p.all[k].text == "may" && !p.all[k].capital
        return (m.n, short && sign(e) == "." && joined(e) ? e + 1 : e, short && long == 3, doubtful)
    }
    /// The year after a day and its month; `between` is the sign that parts those two.
    private func years(_ k: Int, short: Bool, dayFirst: Bool, _ between: String) -> [(Int, Int)] {
        if !between.isEmpty {
            guard sign(k) == between, joined(k), let n = number(k + 1), joined(k + 1), n.digits == 2 || n.digits == 4, let y = whole(n) else { return [] }
            return [(y, k + 2)]
        }
        var j = k, plain = true
        if let (_, e) = says(t.ofYear, k).first { (j, plain) = (e, false) } else if t.comma, sign(k) == "," || !dayFirst && sign(k) == "." && joined(k) { (j, plain) = (k + 1, false) }
        if plain, dayFirst, t.monthFirst, ["'", "’"].contains(sign(k)), joined(k + 1), let n = number(k + 1), n.digits == 2 { return [(whole(n)!, k + 2)] }
        guard let n = number(j), n.digits == 4 || plain && short && n.digits == 2, let y = whole(n) else { return [] }
        return [(y, j + 1)]
    }
    /// Whether something means that one goes on to another, after the word that began it (`o`: none)
    private func through(_ all: DateTongue.Phrases, _ k: Int, _ lead: Character) -> Int? {
        if lead != "b", !all.by.isEmpty, DateFinder.dashes.contains(sign(k)) { return k + 1 }
        return says(all, k).first { $0.means.marks.contains(lead) }?.end
    }
    /// `March 5, 2024`, `5 March`, `5–7 March`, `3/5/24`, `2024-03-05`; after a weekday (`named`) and a word like `on` less will do.
    private func dated(_ k: Int, named: Bool = false) -> [(Day, Int)] {
        var out: [(Day, Int)] = []
        func add(_ m: (n: Int, end: Int, short: Bool, doubtful: Bool), _ d: Int, _ last: Int?, _ e: Int, _ begins: Int, dayFirst: Bool, _ between: String = "") {
            func one(_ y: Int?, _ end: Int) {
                var day = made(y, m.n, d, begins)
                if let last { day.last = made(y, m.n, last, begins).date }
                if y == nil, m.doubtful { day.sure = 1 }
                out.append((day, end))
            }
            if between != "-" { one(nil, e) }
            for (y, end) in years(e, short: m.short, dayFirst: dayFirst, between) { one(y, end) }
        }
        if t.monthFirst, let m = month(k) {
            let slash = sign(m.end) == "/" && joined(m.end) && joined(m.end + 1), j = slash ? m.end + 1 : says(t.the, m.end).first?.end ?? m.end
            if let d = ordinal(j), slash || p.all[j].gap {
                if slash { if let (y, e) = years(d.end, short: true, dayFirst: false, "/").first { out.append((made(y, m.n, d.n, k), e)) } } else {
                    add(m, d.n, nil, d.end, k, dayFirst: false)
                    if let i = through(t.dayJoints, d.end, "o"), let last = ordinal(i), last.n > d.n { add(m, d.n, last.n, last.end, k, dayFirst: false) }
                }
            }
            return out
        }
        // `from the 5th to the 7th of March`
        for lead in [nil] + says(t.dayLeads, k).map(Optional.some) {
            guard let a = ordinal(lead?.end ?? k) else { continue }
            let mark = lead?.means.marks.first ?? "o", begins = lead == nil || lead!.means.marks.contains("<") ? lead?.end ?? k : k
            if lead == nil {
                let between = joined(a.end) && joined(a.end + 1) && ["-", "/"].contains(sign(a.end)) ? sign(a.end) : ""
                let of = between.isEmpty ? says(t.of, a.end).first?.end : nil
                if let m = month(of ?? (between.isEmpty ? a.end : a.end + 1), of: of != nil), a.marked || !joined(a.end) || !between.isEmpty, between != "-" || m.short || t.monthFirst && t.hourFirst { add(m, a.n, nil, m.end, begins, dayFirst: true, between) }
            }
            if let j = through(t.dayJoints, a.end, mark), let b = ordinal(j), b.n > a.n, let m = month(says(t.of, b.end).first?.end ?? b.end) { add(m, a.n, b.n, m.end, begins, dayFirst: true) }
        }
        if let (m, e) = says(t.nth, k).first, let d = ordinal(e), month(says(t.of, d.end).first?.end ?? d.end, of: true) == nil, d.marked || !m.marks.contains("?") {
            out.append((Day(date: DateComponents(year: today.year, month: today.month, day: d.n), begins: m.marks.contains("<") ? k + 1 : k, sure: m.marks.contains("?") ? 1 : 3), d.end))
        }
        return out + digits(k, named)
    }
    /// In numbers alone
    private func digits(_ k: Int, _ named: Bool) -> [(Day, Int)] {
        guard let a = number(k) else { return [] }
        func day(_ y: Int?, _ m: Int, _ d: Int, sure: Int = 3) -> Day? {
            guard (1...12).contains(m), (1...31).contains(d) else { return nil }
            var out = made(y, m, d, k); (out.digits, out.sure) = (y != nil, sure); return out
        }
        if a.digits == 8 { let y = a.value / 10000; return (1700...2099).contains(y) ? day(y, a.value / 100 % 100, a.value % 100).map { [($0, k + 1)] } ?? [] : [] }
        let s = sign(k + 1)
        guard ["/", "-", "."].contains(s), joined(k + 1), joined(k + 2), let b = number(k + 2), b.digits <= 2 else { return [] }
        // German's `5.3.` is a day and its month wherever a word says that it's a day.
        let german = s == "." && (named && t.mark == "." || k > 0 && p.word(k - 1) == "am" && !p.all[k].line && tongues.count > 2), monthFirst = order.monthFirst && !german
        func either(_ y: Int?, sure: Int = 3) -> Day? { monthFirst ? day(y, a.value, b.value, sure: sure) ?? day(y, b.value, a.value, sure: sure) : day(y, b.value, a.value, sure: sure) ?? day(y, a.value, b.value, sure: sure) }
        if sign(k + 3) == s, joined(k + 3), joined(k + 4), let c = number(k + 4) {
            if a.digits == 4 {
                if c.digits <= 2, s != "." || order.yearFirst || b.digits == 2 && c.digits == 2, let y = whole(a), let d = day(y, b.value, c.value) { return [(d, k + 5)] }
            } else if a.digits <= 2, c.digits == 4 || c.digits == 2 && (s != "." || a.digits == 2 && b.digits == 2) || c.digits == 1 && c.value > 0 && a.digits + b.digits >= 3, let y = whole(c) {
                if order.yearFirst, c.digits <= 2, a.digits == 2, let d = day(whole(a), b.value, c.value) { return [(d, k + 5)] }
                if let d = either(y) { return [(d, k + 5)] }
            }
        }
        guard a.digits <= 2 else { return [] }
        switch s {
        case "/": return either(nil, sure: named || a.digits + b.digits >= 3 ? 3 : 2).map { [($0, k + 3)] } ?? []
        case ".": return day(nil, b.value, a.value, sure: german ? 3 : 1).map { [($0, k + 3)] } ?? []
        default: return either(nil, sure: 1).map { [($0, k + 3)] } ?? []
        }
    }
    private func weekday(_ k: Int) -> [(Day, Int)] {
        let way = says(t.ways, k).first, s = way?.end ?? k
        guard let (m, at) = says(t.weekdays, s).first else { return [] }
        let short = m.marks.contains { ".?!".contains($0) }, e = short && sign(at) == "." && joined(at) ? at + 1 : at, next = coming(m.n)
        func day(_ marks: String) -> Day {
            let off = marks.contains("n") ? next <= 3 ? 7 : 0 : marks.contains("l") ? -14 : marks.contains("b") ? -7 : marks.contains("w") ? 7 : 0
            return Day(date: plus(next + off), begins: way?.means.marks.contains("<") == true ? s : k, sure: m.marks.contains("!") ? 0 : m.marks.contains("?") && !marks.contains("s") || m.marks.contains("-") ? 1 : 3, weekday: true, shy: m.marks.contains("-"))
        }
        let d = day(way?.means.marks ?? "")
        var out = [(d, e)]
        for (q, f) in says(t.trails, e) { if q.marks.contains("<") { out = [(day(q.marks), e)] } else { out.append((day(q.marks), f)) } }
        for (q, f) in says(t.parts, e) { var d = d; d.part = q.marks.first; if d.sure > 0, !d.shy { d.sure = 3 }; out.append((d, f)) }
        let j = sign(e) == "," ? e + 1 : e, the = says(t.the, j).first?.end
        if t.monthFirst, t.hourFirst, let n = ordinal(the ?? j), p.all[the ?? j].gap || j > e, n.marked || the == nil && d.sure == 3 { out.append((nth(m.n, n.n, k), n.end)) }
        for (var one, f) in dated(the ?? j, named: true) where one.sure != 1 { one.begins = d.begins; out.append((one, f)) }
        return out
    }
    private func ahead(_ k: Int) -> [(Day, Int)] {
        guard let (_, e) = says(t.ahead, k).first, holds(e) else { return [] }
        let digits = number(e), said = says(t.numbers, e).first
        guard let n = digits?.value ?? said?.means.n, (1...1000).contains(n), p.all[safe: e + 1]?.gap == true, let (u, f) = says(t.counted, e + 1).first else { return [] }
        guard digits != nil || u.marks.contains("w"), !u.marks.contains("1") || n == 1, !u.marks.contains("s") || (2...3).contains(n) else { return [] }
        return [(Day(date: plus(n * u.n), begins: k), f)]
    }
    private func days(_ k: Int) -> [(Day, Int)] {
        var out: [(Day, Int)] = []
        for (m, e) in says(t.days, k) {
            var d = Day(date: plus(m.n), begins: m.marks.contains("<") ? k + 1 : k, part: m.marks.first { $0.isLetter }, sure: m.marks.contains("?") ? 1 : 3)
            out.append((d, e))
            if d.part == nil, let (q, f) = says(t.parts, e).first { d.part = q.marks.first; out.append((d, f)) }
        }
        return out + weekday(k) + dated(k) + ahead(k)
    }

    // MARK: A time

    /// `EST`, `+02:00`, `GMT+2`; a dash before `03:00` is one to another time unless it's all one (`T14:30:00-03:00`).
    private func zone(_ k: Int, _ whole: Bool) -> (TimeZone, Int)? {
        guard holds(k) else { return nil }
        if sign(k) == "(", let (z, e) = zone(k + 1, false), sign(e) == ")" { return (z, e + 1) }
        let name = p.all[k].kind == .word ? p.written(k..<k + 1) : "", named = DateTongue.zones[name], j = named?.id == "GMT" && ["+", "-", "−"].contains(sign(k + 1)) && number(k + 2) != nil ? k + 1 : k
        if ["+", "-", "−"].contains(sign(j)), joined(j + 1), let n = number(j + 1) {
            let colon = sign(j + 2) == ":" && joined(j + 2) && joined(j + 3) ? number(j + 3) : nil
            guard n.digits == 4 || n.digits <= 2 && (j > k || colon != nil && (sign(j) == "+" || whole && joined(j))) else { return nil }
            let minutes = n.digits == 4 ? n.value / 100 * 60 + n.value % 100 : n.value * 60 + (colon?.value ?? 0)
            guard minutes <= 15 * 60, (n.digits == 4 ? n.value % 100 : colon?.value ?? 0) < 60, let z = TimeZone(secondsFromGMT: (sign(j) == "+" ? 1 : -1) * minutes * 60) else { return nil }
            return (z, colon != nil && n.digits != 4 ? j + 4 : j + 2)
        }
        guard let named else {
            if name == "London", !joined(k), word(k + 1) == "time" { return (TimeZone(identifier: "Europe/London")!, k + 2) }
            return nil
        }
        guard !joined(k) || named.joined && p.all[k - 1].kind == .number || p.sign(k - 1) == "(", let z = TimeZone(identifier: named.id) else { return nil }
        let long = name.count > 4, e = long && ["standard", "daylight"].contains(word(k + 1)) && word(k + 2) == "time" ? k + 3 : long && word(k + 1) == "time" ? k + 2 : k + 1
        return (z, e)
    }
    /// `am`, `p.m.`, `p. m.`: whether it's the second half of the day
    private func half(_ k: Int) -> (Bool, Int)? {
        let w = word(k)
        if w == "a", joined(k), p.sign(k - 2) == ":" { return (false, k + 1) }
        if w == "am" || w == "pm" { return (w == "pm", k + 1) }
        guard w == "a" || w == "p", sign(k + 1) == ".", joined(k + 1), word(k + 2) == "m" else { return nil }
        return (w == "p", sign(k + 3) == "." && joined(k + 3) ? k + 4 : k + 3)
    }
    private func clock(_ k: Int, whole: Bool = false) -> [(Clock, Int)] {
        var out: [(Clock, Int)] = says(t.noons, k).prefix(1).map { (Clock(hour: $0.means.n, late: true, sure: $0.means.marks.contains("?") ? 0 : $0.means.marks.contains("<") ? 1 : 2, named: true), $0.end) }
        func add(_ c: Clock, _ e: Int) {
            out.append((c, e))
            if let (z, f) = zone(e, c.exact && whole) { var c = c; c.zone = z; out.append((c, f)) }
        }
        /// An hour and its minutes, and what may be said after them
        func all(_ c: Clock, _ e: Int, dotted: Bool = false) {
            if !dotted || whole { add(c, e) } else { var c = c; c.sure = 0; c.named = false; out.append((c, e)) }
            if let (late, f) = half(e) { var c = c; (c.late, c.sure) = (late, 2); add(c, f) }
            for (q, f) in says(t.halves, e).prefix(1) { var c = c; (c.late, c.sure) = (q.n == 1, 2); add(c, f) }
            if c.minute > 0 || c.sure == 2, word(e) == "h", joined(e), !dotted { add(c, e + 1) }
            for (u, f) in says(t.units, e).prefix(1) where !u.marks.contains("s") || p.all[e].gap {
                var c = c; c.sure = max(c.sure, u.n)
                add(c, f)
                for (q, g) in says(t.halves, f).prefix(1) { var c = c; (c.late, c.sure) = (q.n == 1, 2); add(c, g) }
                if c.minute == 0, !dotted, u.marks.contains("u") || u.marks.contains("h") && t.mark == "er", let m = number(f), m.digits == 2, m.value < 60 { c.minute = m.value; c.sure = 2; add(c, f + 1) }
            }
        }
        if let h = number(k), h.digits <= 2, h.value < 24 {
            var c = Clock(hour: h.value, fixed: h.digits == 2 && h.value < 10 || h.value == 0 || h.value > 12)
            all(c, k + 1)
            guard joined(k + 1), joined(k + 2), let m = number(k + 2), m.digits == 2, m.value < 60 else { return out }
            switch p.all[k + 1].text {
            case ":":
                (c.minute, c.full, c.sure) = (m.value, true, 2)
                all(c, k + 3)
                if sign(k + 3) == ":", joined(k + 3), joined(k + 4), let s = number(k + 4), s.digits == 2, s.value < 60 {
                    (c.second, c.exact) = (s.value, true)
                    all(c, k + 5)
                    if sign(k + 5) == ".", joined(k + 5), joined(k + 6), number(k + 6) != nil, let (z, f) = zone(k + 7, whole) { c.zone = z; out.append((c, f)) }
                }
            case "h": (c.minute, c.full, c.sure) = (m.value, true, 2); all(c, k + 3)
            case ".": c.minute = m.value; all(c, k + 3, dotted: true)
            default: break
            }
        } else if t.monthFirst, t.hourFirst, let n = DateTongue.hours.firstIndex(of: word(k)), !says(t.units, k + 1).isEmpty {
            all(Clock(hour: n + 1), k + 1)
            out.removeFirst()
        }
        return out
    }
    /// A time, or one and the other that it goes on to; `sure` of the surer one.
    private func clocks(_ k: Int, whole: Bool = false) -> [(Clock, Clock?, Int)] {
        var out: [(Clock, Clock?, Int)] = clock(k, whole: whole).map { ($0.0, nil, $0.1) }
        for lead in [nil] + says(t.hourLeads, k).map(Optional.some) {
            let mark = lead?.means.marks.first ?? "o"
            for (a, e) in clock(lead?.end ?? k, whole: whole) {
                guard let j = through(t.hourJoints, e, mark) else { continue }
                for (b, f) in clock(j) { var a = a; a.sure = lead?.means.marks.contains("s") == true ? 2 : max(a.sure, b.sure); out.append((a, b, f)) }
            }
        }
        return out
    }
    /// The hour that is meant, in seconds from the day's beginning, and how long it goes on
    private func resolve(_ d: Day?, _ a: Clock, _ b: Clock?) -> (Int, Int) {
        func said(_ c: Clock) -> Int? { c.hour == 24 ? 24 : c.late.map { c.hour > 12 ? c.hour : c.hour % 12 + ($0 ? 12 : 0) } }
        func second(_ h: Int) -> Int { (1...7).contains(h) ? h + 12 : h }
        var h: Int
        if let sure = said(a) { h = sure == 12 && d?.part == "t" && !a.named ? 24 : sure } else {
            h = a.hour
            switch d?.part {
            case "m": if h == 12 { h = 0 }
            case "a", "e", "t": if h < 12 { h += 12 } else if h == 12, d?.part == "t" { h = 24 }
            case "n": if (6...11).contains(h) { h += 12 } else if h == 12 { h = 24 }
            default:
                if a.fixed { break }
                if let b { if b.late == nil, !(b.hour > 12) { h = second(h) } } else if d != nil { h = second(h) } else if h < 12, a.full {
                    // Alone it's the next that comes, if one still does today; the hour that now is counts as coming.
                    let here = calendar.component(.hour, from: now)
                    if h < here, h + 12 >= here { h += 12 }
                }
            }
        }
        guard let b else { return (h * 3600 + a.seconds, 0) }
        var end = b.hour, turn = 24
        if let sure = said(b) {
            end = sure
            if a.late == nil, !a.fixed || a.hour < 12, d?.part == nil {
                let later = a.hour % 12 + 12
                h = b.late == true && later * 60 + a.minute <= end * 60 + b.minute ? later : a.hour
                if b.late == false { turn = 12 }
            }
        } else if a.late == true, a.hour <= 12 || a.named, !b.fixed { end += 12 } else if a.hour <= 12, b.hour <= 12 { turn = 12 }
        var long = end * 3600 + b.seconds - h * 3600 - a.seconds
        while long <= 0 { long += turn * 3600 }
        while long > turn * 3600 { long -= turn * 3600 }
        return (h * 3600 + a.seconds, long)
    }
    static let hours: [Character: Int] = ["m": 9, "a": 15, "e": 18, "n": 19, "t": 19, "d": 12]
    private func moment(_ d: Day, _ c: Clock?) -> Date {
        let s = c.map { resolve(d, $0, nil).0 } ?? (d.part.flatMap { DateFinder.hours[$0] } ?? 12) * 3600
        return at(d.date, s, c?.zone)
    }
    private func at(_ d: DateComponents, _ seconds: Int, _ zone: TimeZone?) -> Date {
        var k = calendar, d = d
        if let zone { k.timeZone = zone }
        d.day! += seconds / 86400
        (d.hour, d.minute, d.second) = (seconds % 86400 / 3600, seconds / 60 % 60, seconds % 60)
        return k.date(from: d)!
    }

    // MARK: Both

    /// Whether the word right before means this
    private func isAfter(_ all: DateTongue.Phrases, _ k: Int) -> Bool { before(all, k) != nil }
    private func before(_ all: DateTongue.Phrases, _ k: Int) -> Int? {
        for b in 1...3 where k >= b && !all.by.isEmpty { if let hit = all.by[p.all[k - b].text]?.first(where: { one in one.words.count == b && one.words.indices.allSatisfy { one.words[$0] == p.all[k - b + $0].text } }) { return hit.means.n } }
        return nil
    }
    private static func isPart(_ c: UInt16) -> Bool { (48...57).contains(c) || (97...122).contains(c | 32) || c >= 0xC0 && c < 0x2000 && c != 0xD7 && c != 0xF7 }
    private static func isDigit(_ c: UInt16) -> Bool { (48...57).contains(c) }
    /// What may stand right after a day or a time
    private func closes(_ e: Int, digits: Bool, exact: Bool) -> Bool {
        let at = p.all[e - 1].at.upperBound, c = p.u[safe: at], n = p.u[safe: at + 1]
        guard let c, at < p.end else { return true }
        switch c {
        case 9...13, 32, 160, 0x2000...0x200A, 0x202F, 0x2028, 0x2029, 39, 40, 41, 62, 91, 93, 123, 124, 125, 0x2019, 0x3002, 0xFF08, 0xFF09, 0xD800...0xDFFF, 0x3000: return true
        case 33, 34, 46, 58, 59, 63, 0x201D, 0x2026, 0xFF1A, 0x200B, 0xFF01, 0xFF1F: return c == 46 && exact || n.map { !DateFinder.isPart($0) } ?? true
        case 44, 0xFF0C: return n.map { !DateFinder.isDigit($0) || !DateFinder.isDigit(p.u[at - 1]) } ?? true
        case 47, 0x2013, 0x2014: return true
        default: return digits && !DateFinder.isDigit(c) && (DateFinder.isPart(c) || DateFinder.isEastern(c))
        }
    }
    /// What may stand right before one
    private func opens(_ i: Int) -> Bool {
        guard !p.all[i].gap else { return p.all[i].kind != .number || p.sign(i - 1) != "$" || !["/", ":"].contains(p.sign(i + 1)) }
        let at = p.all[i].at.lowerBound, c = p.u[at - 1], free = at < 2 || at - 1 <= p.start || [9, 10, 32, 160].contains(p.u[at - 2])
        switch c {
        case 58 where !free && p.all[i].kind == .number && p.all[i - 2].kind == .number && p.all[i - 2].digits < 3: return p.all[i].digits == 1
        case 34, 39, 40, 41, 58, 60, 91, 93, 123, 124, 125, 0x2018, 0x2019, 0x201C, 0x3002, 0xFF08, 0xFF09, 0xFF1A, 0xD800...0xDFFF, 0x3000: return true
        case 44, 0x2013, 0x2014, 0xFF0C: return free || p.all[i].kind != .number || !DateFinder.isDigit(p.u[at - 2])
        case 45, 64: return free
        default: return p.all[i].kind == .number && DateFinder.isEastern(c)
        }
    }
    static func isEastern(_ c: UInt16) -> Bool { c >= 0x3040 && c < 0xA000 }
    private mutating func offer(_ begins: Int, _ e: Int, _ start: Date, _ long: TimeInterval = 0, _ zone: TimeZone? = nil, digits: Bool = false, exact: Bool = false) {
        guard e > best?.range.upperBound ?? 0, closes(e, digits: digits, exact: exact), digits || p.all[begins].gap || !DateFinder.isEastern(p.u[p.all[begins].at.lowerBound - 1]) else { return }
        best = (begins..<e, start, long, zone)
    }
    private mutating func offer(_ begins: Int, _ e: Int, _ d: Day?, _ a: Clock, _ b: Clock?) {
        let (s, long) = resolve(d, a, b), zone = a.zone ?? b?.zone
        offer(begins, e, at(d?.date ?? plus(0), s, zone), Double(long), zone, exact: (b ?? a).exact)
    }

    /// The times that go with a day that ends at `e`
    private func attached(_ e: Int, _ d: Day) -> [(Clock, Clock?, Int)] {
        guard d.sure > 0, d.last == nil else { return [] }
        var out: [(Clock, Clock?, Int)] = [], from = [(e, false)]
        let s = sign(e), spaced = p.all[safe: e]?.gap == true && p.all[safe: e + 1]?.gap == true
        if [",", "-", "–", "—", "~", "，"].contains(s) || d.digits && ["(", ")", "（", "）"].contains(s) || s == "|" && spaced || t.monthFirst && t.hourFirst && word(e) == "a" && spaced { from.append((e + 1, false)) }
        if s == "@" { from.append((e + 1, true)) }
        let iso = d.digits && joined(e) && word(e) == "t" && p.all[e].capital
        if iso { return joined(e + 1) ? clocks(e + 1, whole: true).filter { $0.0.sure == 2 && $0.1 == nil } : [] }
        for (k, at) in from {
            guard p.all[safe: k]?.gap == true || k > e || d.digits else { continue }
            for (a, b, f) in clocks(k) where at || a.named || !d.shy && (a.sure > 0 || b != nil) { out.append((a, b, f)) }
            for (m, g) in says(t.joints, k) where p.all[k].gap || k > e {
                let bare = m.marks.contains("b")
                for (a, b, f) in clocks(g) where bare || a.sure > 0 || b != nil { out.append((a, b, f)) }
                if bare, t.monthFirst, let n = number(g), n.digits == 4, n.value / 100 < 24, n.value % 100 < 60 { out.append((Clock(hour: n.value / 100, minute: n.value % 100, fixed: true), nil, g + 1)) }
            }
            if at, t.monthFirst, let n = number(k), n.digits == 4, n.value / 100 < 24, n.value % 100 < 60 { out.append((Clock(hour: n.value / 100, minute: n.value % 100, fixed: true), nil, k + 1)) }
        }
        return out
    }
    /// All that begins with a day
    private mutating func read(_ d: Day, _ e: Int, _ begins: Int, _ lead: Character) {
        let alone = lead == "o"
        if alone, d.sure == 3 || d.sure == 2 && isAfter(t.on, begins) {
            offer(begins, e, moment(d, nil), d.last.map { at($0, 43200, nil).timeIntervalSince(at(d.date, 43200, nil)) } ?? 0, digits: d.digits)
        }
        var ends: [(Day, Clock?, Int)] = d.sure > 0 ? [(d, nil, e)] : []
        for (a, b, f) in attached(e, d) { if alone { offer(begins, f, d, a, b) }; if b == nil { ends.append((d, a, f)) } }
        // `3/5 Monday`, `3/5 (Mon)`
        if alone, !d.weekday, d.last == nil, d.part == nil {
            let open = sign(e) == "("
            if let (_, f) = says(t.weekdays, open ? e + 1 : e).first, !open || sign(f) == ")" { let g = open ? f + 1 : f; offer(begins, g, moment(d, nil)); for (a, b, h) in attached(g, d) { offer(begins, h, d, a, b) } }
        }
        guard d.last == nil else { return }
        for (one, a, f) in ends {
            let wave = alone && sign(f) == "~" ? f + 1 : nil
            guard let j = wave ?? through(t.dayJoints, f, lead), !one.shy || sign(f) == "-" else { continue }
            for (other, g) in days(j) where other.sure > 0 && other.last == nil {
                var one = one
                if one.yearless, !other.yearless { one.date.year = other.date.year }
                func to(_ b: Clock?, _ h: Int) -> (Int, Date, TimeInterval)? {
                    let start = moment(one, a), long = moment(other, b).timeIntervalSince(start), whole = other.weekday && long <= 0 ? long + 604800 : long
                    return whole > 0 ? (h, start, whole) : nil
                }
                if let (h, s, l) = to(nil, g) { offer(begins, h, s, l, a?.zone, digits: other.digits) }
                for (b, c, h) in attached(g, other) where c == nil { if let (h, s, l) = to(b, h) { offer(begins, h, s, l, a?.zone ?? b.zone) } }
            }
        }
    }
    /// All that begins with a time; the day may come after it.
    private mutating func read(_ a: Clock, _ b: Clock?, _ e: Int, _ begins: Int, alone: Bool) {
        if alone, b != nil && a.sure > 0 || b == nil && a.sure + (before(t.alone, begins) ?? 0) >= 2 { offer(begins, b == nil && sign(e - 1) == ")" ? e - 1 : e, nil, a, b) }
        guard t.hourFirst, !alone || a.sure > 0 || b != nil || a.named else { return }
        for j in [e, sign(e) == "," ? e + 1 : nil, says(t.dayAfter, e).first?.end].compactMap({ $0 }) {
            for (d, f) in days(j) where d.sure > 0 && d.last == nil && (!d.shy || a.named || word(j - 1) == "on") && (d.part == nil || d.part == "t") { offer(begins, f, d, a, b) }
        }
    }
    private mutating func read(_ i: Int) {
        for (m, e) in says(t.until, i) {
            if m.marks.contains("c") { for (c, f) in clock(e) where c.sure > 0 { let (s, _) = resolve(Day(date: today, begins: i), c, nil); offer(i, f, at(plus(0), s, c.zone) - 3600, 3600, c.zone) } }
            if m.marks.contains("d") { for (d, f) in days(e) where d.sure > 1 { let now = at(plus(0), 43200, nil), long = moment(d, nil).timeIntervalSince(now); if long > 0, !d.digits { offer(i, f, now, long) } } }
        }
        for (m, e) in says(t.since, i) {
            if m.marks.contains("c") { for (c, f) in clock(e) where c.sure > 0 { let (s, _) = resolve(nil, c, nil); offer(i, f, at(plus(0), s, c.zone), 3600, c.zone) } }
            if m.marks.contains("d") { for (d, f) in days(e) where d.sure > 0 && !d.shy && d.last == nil { offer(i, f, moment(d, nil), 3600, digits: d.digits) } }
        }
        for (d, e) in days(i) { read(d, e, d.begins, "o") }
        for (m, e) in says(t.dayLeads, i) { for (d, f) in days(e) { read(d, f, m.marks.contains("<") ? e : i, m.marks.first!) } }
        for (a, b, e) in clocks(i) { read(a, b, e, i, alone: true) }
        if t.hourFirst { for (_, g) in says(t.joints, i) { for (a, b, e) in clocks(g) where a.sure < 2 { read(a, b, e, i, alone: false) } } }
    }
    mutating func run() {
        if order.yearFirst { var eastern = EasternDates(p, calendar, now: now); eastern.run(); found = eastern.found }
        let others = found
        var next = 0
        let firsts = tongues.map(\.firsts)
        var i = 0
        while i < p.all.count {
            let one = p.all[i]
            (from, best) = (i, nil)
            var far = best
            if one.kind != .sign, opens(i) {
                for (k, tongue) in tongues.enumerated() where one.kind == .number || firsts[k].contains(one.text) {
                    (t, best) = (tongue, nil)
                    read(i)
                    if let best, best.range.upperBound > far?.range.upperBound ?? 0 { far = best }
                }
            }
            guard let hit = far, !isOther(hit.range) else { i += 1; continue }
            let place = NSRange(p.all[hit.range.lowerBound].at.lowerBound..<p.all[hit.range.upperBound - 1].at.upperBound)
            while next < others.count, others[next].range.upperBound <= place.location { next += 1 }
            if next < others.count, others[next].range.location < place.upperBound { i += 1; continue }
            found.append(NSDateCheckingResult(place, hit.start, hit.long, hit.zone))
            i = hit.range.upperBound
        }
    }
    /// A verse, or somebody's name
    private func isOther(_ r: Range<Int>) -> Bool {
        let i = r.lowerBound
        guard i > 0, p.all[i].gap, !p.all[i].line, p.all[i - 1].kind == .word else { return false }
        // Nor is `due 3/5/2024` found, whatever the reason.
        if p.all[i].kind == .number, r.count == 5, ["/", "-", "."].contains(p.sign(i + 1)), ["due", "before", "until", "till"].contains(p.word(i - 1)) { return true }
        if p.all[i].kind == .number { return r.count == 3 && p.sign(i + 1) == ":" && DateTongue.books.contains(p.word(i - 1)) }
        return r.count == 1 && DateTongue.people.contains(p.word(i - 1)) && DateTongue.en.weekdays.by[p.word(i)] != nil
    }
}

private extension Array { subscript(safe i: Int) -> Element? { indices.contains(i) ? self[i] : nil } }
