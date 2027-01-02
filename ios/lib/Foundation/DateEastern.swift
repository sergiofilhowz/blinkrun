// Days and times in Japanese and Chinese, which are written without spaces: `明日の午後5時`, `3月5日（金）17:30〜18:30`, `下周五下午3点`.
// An iPhone looks for both where either is spoken.

struct EasternDates {
    /// Words by their first letter, the longest before, and what each says: a number and marks
    private struct Words: Sendable {
        private(set) var by: [UInt16: [(text: [UInt16], n: Int, marks: String)]] = [:]
        init(_ s: String) {
            for group in s.split(separator: "|") {
                let two = group.split(separator: "="), means = two[1]
                for w in two[0].split(separator: ",") { let t = Array(w.utf16); by[t[0], default: []].append((t, Int(means.prefix { $0 == "-" || $0.isNumber }) ?? 0, String(means.drop { $0 == "-" || $0.isNumber }))) }
            }
            for k in by.keys { by[k]!.sort { $0.text.count > $1.text.count } }
        }
    }
    private static let days = Words("今日,今天=0|明日,あした,明天=1|昨日,きのう,昨天=-1|明後日,あさって,后天,後天=2|一昨日,前天=-2|大后天,大後天=3|今夜,今晩,今晚=0e|今朝=0m|明晚=1E|今=0?")
    /// After a day, and before an hour: its half
    private static let parts = Words("朝,早上,上午,午前=0m|凌晨=0M|午後,下午=0a|夜,晚上=0e|中午,正午=0d")
    private static let halves = Words("午前,上午,早上,凌晨,朝=0|午後,下午,晚上,夜=1")
    private static let noons = Words("正午,中午=12|午夜=24")
    private static let weeks = Words("次の=0c|今週の,今週,本周,这周,這週,本週=0|来週の,来週,下周,下週=1|再来週の,再来週=2|先週の,先週=-1")
    private static let chinese = Words("星期,周,週,礼拜=0c|这个星期,這個星期,本星期,这星期=0|下星期,下个星期,下個星期=1")
    private static let eras = Words("令和=2018|平成=1988|昭和=1925|大正=1911|明治=1867")
    private static let letters: [UInt16: Int] = [82: 2018, 72: 1988, 83: 1925, 84: 1911, 77: 1867]
    private static let waves = Words("〜,～,-,–,~=0|から=0k|到,至=0")
    private static let figures = Array("〇一二三四五六七八九".utf16), week = Array("日月火水木金土".utf16), names = Array("日一二三四五六天".utf16)

    private struct Day { var date: DateComponents, hour: Int?, sure = true, closed = false, weekday = false, month = false }
    private let u: [UInt16], start: Int, end: Int, calendar: Calendar, now: Date, today: DateComponents
    private var best: (end: Int, start: Date, long: TimeInterval)?
    var found: [NSDateCheckingResult] = []

    init(_ p: TextPieces, _ calendar: Calendar, now: Date) {
        (u, start, end, self.calendar, self.now) = (p.u, p.start, p.end, calendar, now)
        today = calendar.dateComponents([.year, .month, .day, .weekday], from: now)
    }

    // MARK: Pieces

    private func says(_ w: Words, _ k: Int) -> (n: Int, marks: String, end: Int)? {
        guard k < end, let some = w.by[u[k]] else { return nil }
        for one in some where k + one.text.count <= end && one.text.indices.allSatisfy({ u[k + $0] == one.text[$0] }) { return (one.n, one.marks, k + one.text.count) }
        return nil
    }
    private func at(_ k: Int, _ any: String) -> Bool { k < end && any.utf16.contains(u[k]) }
    private func space(_ k: Int) -> Int { k < end && (u[k] == 32 || u[k] == 0x3000) ? k + 1 : k }
    private static func digit(_ c: UInt16) -> Int? { switch c { case 48...57: Int(c) - 48; case 0xFF10...0xFF19: Int(c) - 0xFF10; default: nil } }
    /// `12`, `１２`, `十二`, `二〇二四`
    private func number(_ k: Int) -> (n: Int, end: Int, count: Int)? {
        var e = k, n = 0
        while e < end, e - k < 9, let d = EasternDates.digit(u[e]) { n = n * 10 + d; e += 1 }
        if e > k { return (n, e, e - k) }
        var tens = false, last = 0
        while e < end, e - k < 5 {
            if u[e] == 0x5341, !tens { (n, tens, last) = (max(1, last) * 10, true, 0) } else if let d = EasternDates.figures.firstIndex(of: u[e]) { if tens { if last > 0 { return nil }; last = d } else { last = last * 10 + d } } else { break }
            e += 1
        }
        return e > k ? (tens ? n + last : last, e, e - k) : nil
    }

    // MARK: A day

    private func plus(_ days: Int) -> DateComponents { var d = today; d.day! += days; d.weekday = nil; return d }
    private func near(_ m: Int) -> Int { let far = m - today.month!; return today.year! + (far >= 11 ? -1 : far < -1 ? 1 : 0) }
    private func valid(_ m: Int, _ d: Int) -> Bool { (1...12).contains(m) && (1...31).contains(d) }
    /// `（金）`, `(金)`, ` 金曜日`, `星期二` after a day
    private func named(_ k: Int) -> Int? {
        if at(k, "(（"), k + 2 < end, EasternDates.week.contains(u[k + 1]), at(k + 2, ")）") { return k + 3 }
        return weekday(space(k), plain: true)?.end
    }
    private func weekday(_ k: Int, plain: Bool = false) -> (day: Day, end: Int)? {
        func day(_ w: Int, _ n: Int, _ marks: String, _ e: Int) -> (Day, Int) {
            (Day(date: plus(marks == "c" ? (w - today.weekday! + 6) % 7 + 1 : w - today.weekday! + 7 * n), weekday: true), e)
        }
        // `上周五`, the last, isn't found.
        if k > start, at(k - 1, "上") { return nil }
        let before = plain ? nil : says(EasternDates.weeks, k), s = before?.end ?? k
        if s + 1 < end, let w = EasternDates.week.firstIndex(of: u[s]), at(s + 1, "曜") { return day(w + 1, before?.n ?? 0, before?.marks ?? "c", at(s + 2, "日") ? s + 3 : s + 2) }
        if let (n, marks, e) = says(EasternDates.chinese, k), !plain || marks == "c", e < end, let w = EasternDates.names.firstIndex(of: u[e]) { return day(w % 7 + 1, n, marks, e + 1) }
        if let before, before.marks != "c", before.n >= 0, u[before.end - 1] != 0x306E, s < end, let w = EasternDates.names.firstIndex(of: u[s]), u[before.end - 1] == 0x5468 || u[before.end - 1] == 0x9031 { return day(w % 7 + 1, before.n, before.marks, s + 1) }
        return nil
    }
    /// `3月5日`, `2024年3月5日`, `令和6年3月5日`, `R6.3.5`, and in numbers alone
    private func dated(_ k: Int) -> (day: Day, end: Int)? {
        var year: Int?, j = k
        if let era = says(EasternDates.eras, k) {
            if at(era.end, "元"), at(era.end + 1, "年") { (year, j) = (era.n + 1, era.end + 2) } else if let n = number(era.end), n.count <= 2, at(n.end, "年") { (year, j) = (era.n + n.n, n.end + 1) } else { return nil }
        } else if let era = EasternDates.letters[u[k]], k == start || !EasternDates.isPart(u[k - 1]), let y = number(k + 1), at(y.end, "."), let m = number(y.end + 1), at(m.end, "."), let d = number(m.end + 1), y.count <= 2, valid(m.n, d.n) {
            return (Day(date: DateComponents(year: era + y.n, month: m.n, day: d.n)), d.end)
        } else if let y = number(k), at(y.end, "年") {
            guard y.count == 4 && (1700...2099).contains(y.n) || y.count == 2 else { return nil }
            (year, j) = (y.count == 2 ? y.n + (y.n < 50 ? 2000 : 1900) : y.n, y.end + 1)
        }
        if year != nil { j = space(j) }
        if let m = number(j), at(m.end, "月"), let d = number(space(m.end + 1)), at(d.end, "日号號"), valid(m.n, d.n) { return (Day(date: DateComponents(year: year ?? near(m.n), month: m.n, day: d.n), month: true), d.end + 1) }
        guard year == nil, j == k, let a = number(k), at(a.end, "/-."), let b = number(a.end + 1), b.count <= 2 else { return nil }
        if b.end < end, u[b.end] == u[a.end], let c = number(b.end + 1), c.count <= 2, a.count == 4 || a.count == 2, valid(b.n, c.n) { return (Day(date: DateComponents(year: a.count == 4 ? a.n : a.n + (a.n < 50 ? 2000 : 1900), month: b.n, day: c.n)), c.end) }
        return at(a.end, "/") && a.count <= 2 && valid(a.n, b.n) ? (Day(date: DateComponents(year: near(a.n), month: a.n, day: b.n), sure: false), b.end) : nil
    }
    private func days(_ k: Int) -> [(Day, Int)] {
        var out: [(Day, Int)] = []
        func add(_ d: Day, _ e: Int) {
            out.append((d, e))
            if d.hour == nil, let (_, marks, f) = says(EasternDates.parts, at(e, "の") ? e + 1 : e), marks != "M" { var d = d; d.hour = DateFinder.hours[marks.first!]; d.closed = marks == "d"; out.append((d, f)) }
        }
        if let (n, marks, e) = says(EasternDates.days, k) {
            if marks == "?" { if e == end || !DateFinder.isEastern(u[e]) { out.append((Day(date: plus(0), closed: true), e)) } } else { add(Day(date: plus(n), hour: marks.isEmpty ? nil : marks == "m" ? 9 : 18, closed: marks == "E"), e) }
        }
        if let (d, e) = weekday(k) { add(d, e) }
        if let (d, e) = dated(k) { add(d, e); if let f = named(e) { var d = d; d.sure = true; add(d, f) } }
        if let n = number(k) {
            if at(n.end, "日"), at(n.end + 1, "後后") { out.append((Day(date: plus(n.n)), n.end + 2)) } else if at(n.end, "日"), (1...31).contains(n.n) { out.append((Day(date: DateComponents(year: today.year, month: today.month, day: n.n), sure: false), n.end + 1)) }
        }
        // `下个月5号`
        if at(k, "下"), at(k + 1, "个個"), at(k + 2, "月"), let n = number(k + 3), at(n.end, "日号號"), (1...31).contains(n.n) { add(Day(date: DateComponents(year: today.year, month: today.month! + 1, day: n.n)), n.end + 1) }
        return out
    }

    // MARK: A time

    /// In minutes of the day; `sure` if it's one without a day.
    private func clock(_ k: Int, _ day: Day?) -> (minutes: Int, end: Int, sure: Bool, half: Bool?)? {
        if let (n, _, e) = says(EasternDates.noons, k) { return (n * 60, e, true, nil) }
        let part = says(EasternDates.halves, k), late = part.map { $0.n == 1 } ?? (day?.hour == 18 ? true : day?.hour == 9 ? false : day?.hour == 15 ? true : nil)
        guard let h = number(part.map { space($0.end) } ?? k), h.n < 24, h.count <= 3 else { return nil }
        var e = h.end, minutes = 0, sure = part != nil
        if at(e, ":："), let m = number(e + 1), m.count == 2, m.n < 60 { (minutes, e, sure) = (m.n, m.end, true) } else if at(e, "時时点點") {
            sure = sure || at(e, "時时"); e += 1
            if at(e, "半") { (minutes, e, sure) = (30, e + 1, true) } else if at(e, "一"), at(e + 1, "刻") { (minutes, e, sure) = (15, e + 2, true) } else if let m = number(e), m.n < 60, at(m.end, "分") { (minutes, e, sure) = (m.n, m.end + 1, true) }
        } else { return nil }
        var hour = h.n
        if let late { if late, hour < 12 { hour += 12 } else if !late, hour == 12 { hour = 0 } } else if day != nil, (1...7).contains(hour) { hour += 12 }
        return (hour * 60 + minutes, e, sure, late)
    }

    // MARK: Both

    private func date(_ d: DateComponents, _ minutes: Int) -> Date {
        var d = d; d.day! += minutes / 1440
        (d.hour, d.minute) = (minutes % 1440 / 60, minutes % 60)
        return calendar.date(from: d)!
    }
    private static func isPart(_ c: UInt16) -> Bool { digit(c) != nil || (97...122).contains(c | 32) }
    private mutating func offer(_ k: Int, _ e: Int, _ start: Date, _ long: TimeInterval = 0) {
        // Numbers and nothing else are for those who read our letters.
        guard e > best?.end ?? 0, u[k..<e].contains(where: { $0 > 0x3000 }) || EasternDates.letters[u[k]] != nil, e >= end || !(EasternDates.isPart(u[e - 1]) && EasternDates.isPart(u[e])) else { return }
        best = (e, start, long)
    }
    /// What an hour goes on to: `〜18時`, `から18時まで`
    private func until(_ e: Int, _ from: Int, _ half: Bool?, _ day: Day?) -> (minutes: Int, end: Int)? {
        guard let (_, marks, j) = says(EasternDates.waves, e), let b = clock(j, nil) else { return nil }
        var long = b.minutes - from
        if long <= 0 { long += b.half == nil && b.minutes < 720 ? 720 : 1440 }
        return (long, marks == "k" && at(b.end, "ま") && at(b.end + 1, "で") ? b.end + 2 : b.end)
    }
    private mutating func read(_ k: Int) {
        for (d, e) in days(k) {
            let noon = date(d.date, (d.hour ?? 12) * 60)
            if d.sure { offer(k, e, noon) }
            if !d.closed {
                for j in Set([e, at(e, "の") ? e + 1 : space(e)]) {
                    guard let a = clock(j, d) else { continue }
                    offer(k, a.end, date(d.date, a.minutes))
                    if let (long, f) = until(a.end, a.minutes, a.half, d) { offer(k, f, date(d.date, a.minutes), Double(long * 60)) }
                }
            }
            if d.hour == nil, let (_, marks, j) = says(EasternDates.waves, e) {
                func to(_ last: DateComponents, _ f: Int) { let long = date(last, 720).timeIntervalSince(noon); if long > 0 { offer(k, marks == "k" && at(f, "ま") && at(f + 1, "で") ? f + 2 : f, noon, long) } }
                if d.month, let n = number(j), at(n.end, "日号號") { var last = d.date; last.day = n.n; to(last, n.end + 1) }
                for (other, f) in days(j) where other.hour == nil && other.sure && other.weekday == d.weekday { var last = other.date; if d.month, other.month, last.year == near(last.month!) { last.year = d.date.year }; to(last, f) }
            }
        }
        if let a = clock(k, nil) {
            if a.sure { offer(k, a.end, date(plus(0), a.minutes)) }
            if let (long, f) = until(a.end, a.minutes, a.half, nil) { offer(k, f, date(plus(0), a.minutes), Double(long * 60)) }
        }
    }
    mutating func run() {
        guard u[start..<end].contains(where: { $0 > 0x3000 || EasternDates.letters[$0] != nil }) else { return }
        var i = start
        while i < end {
            best = nil
            if u[i] > 0x3000 || EasternDates.digit(u[i]) != nil || EasternDates.letters[u[i]] != nil, i == start || !EasternDates.isPart(u[i]) || !EasternDates.isPart(u[i - 1]) && !at(i - 1, "/-.:") { read(i) }
            guard let best else { i += 1; continue }
            found.append(NSDateCheckingResult(NSRange(i..<best.end), best.start, best.long, nil))
            i = best.end
        }
    }
}
