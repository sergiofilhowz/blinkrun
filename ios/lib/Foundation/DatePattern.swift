// Dates as text and back, by patterns such as `EEE, d MMM y`, and the finding of a pattern for the fields that are asked for.

extension LocaleData {
    /// Whether the name that a date begins with has a capital there: always where a sentence begins, and in a list or alone if the language has it so for names of that kind.
    func raises(_ c: UInt8, _ n: Int, _ x: Formatter.Context) -> Bool {
        if x == .beginningOfSentence { return true }
        guard x == .standalone || x == .listItem else { return false }
        let kind: UInt8 = switch c { case 69, 101, 99 where n >= 3 && n != 5: c == 99 ? 99 : 69; case 77, 76 where n == 3 || n == 4: c; case 71 where n != 5: n == 4 ? 78 : 71; default: 0 }
        return kind != 0 && list("ct").contains { let b = Array($0.utf8); return b[0] == kind && b[1] & (x == .listItem ? 1 : 2) != 0 }
    }
    static func raised(_ s: String) -> String { s.prefix(1).uppercased() + s.dropFirst() }
}
struct DatePattern {
    enum Piece: Equatable { case field(UInt8, Int), text(String) }
    var pieces: [Piece] = []

    /// Letters are fields. What is between quotes is itself, and two of them are one. `quoted`: the text stays as it's written, quotes and all, to be put in another pattern.
    init(_ said: String, quoted: Bool = false) {
        var text: [UInt8] = []
        let b = Array(said.utf8)
        var i = 0
        func flush() { if !text.isEmpty { pieces.append(.text(String(decoding: text, as: UTF8.self))); text = [] } }
        while i < b.count {
            let c = b[i]
            if c == 39 {
                if quoted {
                    var j = i + 1
                    while j < b.count, b[j] != 39 { j += 1 }
                    text += b[i..<min(j + 1, b.count)]; i = j + 1
                    continue
                }
                if i + 1 < b.count, b[i + 1] == 39 { text.append(39); i += 2; continue }
                i += 1
                while i < b.count { if b[i] == 39 { if i + 1 < b.count, b[i + 1] == 39 { text.append(39); i += 2; continue }; break }; text.append(b[i]); i += 1 }
                i += 1
            } else if c >= 65 && c <= 90 || c >= 97 && c <= 122 {
                var n = 1
                while i + n < b.count, b[i + n] == c { n += 1 }
                flush(); pieces.append(.field(c, n)); i += n
            } else { text.append(c); i += 1 }
        }
        flush()
    }

    // MARK: Writing

    /// Names that a DateFormatter was given in place of the language's.
    typealias Names = [String: [String]]

    /// `told` hears which bytes each field is.
    func text(_ d: Date, _ cal: Calendar, _ locale: Locale, _ names: Names = [:], context: Formatter.Context = .unknown, spelled: Bool = false, told: ((UInt8, Int, Int) -> Void)? = nil) -> String {
        // Counted from 1970, as an iPhone writes them: of a moment less than that count can tell apart from the next second, it's that second.
        let d = Date(timeIntervalSince1970: d.timeIntervalSince1970), l = locale.held.dated(cal.identifier), w = cal.wall(d), p = cal.parts(w.day), month = cal.month(p), leaps = cal.identifier == .hebrew && cal.length(p.year, 6) > 0
        var out: [UInt8] = []
        out.reserveCapacity(24)
        let digits = l.digits
        var named = false, begun = false
        let quarter = ((cal.identifier == .chinese ? month.number : p.month) - 1) / 3
        func name(_ key: String, _ other: String, _ i: Int) { named = true; let all = names[key] ?? l.find(key) ?? names[other] ?? l.list(other); if i < all.count { out += all[i].utf8 } }
        /// A month by its name. The Hebrew Adar is another in a leap year, and the Chinese leap months say that they are.
        func monthly(_ key: String, _ other: String, _ width: Int) {
            let from = out.count
            name(key, other, leaps && p.month == 7 ? 13 : month.number - 1)
            if month.leap { leap(from, width) }
        }
        func leap(_ from: Int, _ width: Int) {
            let forms = l.list("leap"), said = String(decoding: out[from...], as: UTF8.self)
            out.removeLast(out.count - from); out += (width < forms.count ? forms[width] : "{0}bis").replacingOccurrences(of: "{0}", with: said).utf8
        }
        func monthNumber(_ n: Int) { let from = out.count; Civil.put(cal.identifier == .hebrew && !leaps && p.month > 6 ? p.month - 1 : month.number, n, &out); if month.leap { leap(from, 3) } }
        func more(_ c: Calendar.Component) -> Int { cal.component(c, from: d) }
        for piece in pieces {
            guard case let .field(c, n) = piece else { if case let .text(s) = piece { out += s.utf8 }; continue }
            let from = out.count
            named = false
            defer { told?(c, from, out.count) }
            defer { if !begun { begun = true; if context != .unknown, out.count > from, l.raises(c, n, context) { out.replaceSubrange(from..., with: LocaleData.raised(String(decoding: out[from...], as: UTF8.self)).utf8) } } }
            // What is between machines, -05:00, has the digits of ASCII everywhere.
            let plain = c == 88 || c == 120 || c == 90 && n != 4
            defer {
                if spelled, !named, out.count > from, let n = Int(String(decoding: out[from...], as: UTF8.self)), let s = DatePattern.spelled(n, c, cal.identifier, l.language) { named = true; out.removeLast(out.count - from); out += s.utf8 }
            }
            defer { if digits != nil, !named, !plain { let own = l.ownDigits(Array(out[from...])); out.removeLast(out.count - from); out += own } }
            switch c {
            case 121, 117: // y u
                let y = c == 121 ? more(.year) : cal.identifier == .chinese || cal.identifier == .ethiopicAmeteAlem ? cal.ofWeeks(p.year) : p.year
                if n == 2, c == 121, !(spelled && cal.identifier == .hebrew && l.language == "he") { Civil.put(abs(y) % 100, 2, &out) } else { Civil.put(y, n, &out) }
            case 89: let y = more(.yearForWeekOfYear); if n == 2 { Civil.put(abs(y) % 100, 2, &out) } else { Civil.put(y, n, &out) }
            case 114: Civil.put(cal.related(p.year), n, &out) // the year of ours in which it begins
            case 85: if let all = l.find("cycleyears"), all.count == 60 { named = true; out += all[(more(.year) - 1) % 60].utf8 } else { Civil.put(more(.year), n, &out) }
            case 77: n > 2 ? monthly(n == 3 ? "Ma" : n == 4 ? "Mw" : "Mn", "Mw", n == 3 ? 1 : n == 4 ? 0 : 2) : monthNumber(n)
            case 76: n > 2 ? monthly(n == 3 ? "La" : n == 4 ? "Lw" : "Ln", n == 3 ? "Ma" : n == 4 ? "Mw" : "Mn", n == 3 ? 1 : n == 4 ? 0 : 2) : monthNumber(n)
            case 100: if n == 3, cal.identifier == .chinese, l.language == "zh" || l.language == "yue" { named = true; out += DatePattern.moonDay(p.day).utf8 } else { Civil.put(p.day, n, &out) }
            case 68: Civil.put(p.ofYear, n, &out)
            case 69: name(n <= 3 ? "Ea" : n == 4 ? "Ew" : n == 5 ? "En" : "Es", "Ea", p.weekday - 1)
            case 99, 101: // c e
                if n <= 2 { Civil.put((p.weekday - cal.firstWeekday + 7) % 7 + 1, n, &out) } else {
                    let k = n == 3 ? "a" : n == 4 ? "w" : n == 5 ? "n" : "s"
                    name(c == 99 ? "c" + k : "E" + k, "E" + k, p.weekday - 1)
                }
            case 104: let h = w.second / 3600 % 12; Civil.put(h == 0 ? 12 : h, n, &out)
            case 72: Civil.put(w.second / 3600, n, &out)
            case 75: Civil.put(w.second / 3600 % 12, n, &out)
            case 107: let h = w.second / 3600; Civil.put(h == 0 ? 24 : h, n, &out)
            case 109: Civil.put(w.second / 60 % 60, n, &out)
            case 115: Civil.put(w.second % 60, n, &out)
            case 83: // S, cut and not rounded
                let ms = DatePattern.thousandths(d), s = [ms / 100 % 10, ms / 10 % 10, ms % 10]
                for i in 0..<n { out.append(48 + UInt8(i < 3 ? s[i] : 0)) }
            case 65: Civil.put(w.second * 1000 + DatePattern.thousandths(d), n, &out)
            case 98, 66: // Noon is a name of its own when no minute after it is shown.
                let sharp = !pieces.contains { if case let .field(f, _) = $0 { return f == 109 && w.second % 3600 >= 60 || f == 115 && w.second % 60 > 0 }; return false }
                let part = c == 98 ? w.second / 3600 == 12 && sharp ? "noon" : "" : DatePattern.part(w.second / 3600, sharp, locale)
                if let s = part.isEmpty ? nil : l.name(n <= 3 ? "Ba" : n == 4 ? "Bw" : "Bn", part) ?? l.name("Ba", part) ?? l.name("Bw", part) { named = true; out += s.utf8 } else { fallthrough }
            case 97: name(n <= 3 ? "aa" : n == 4 ? "aw" : "an", "aw", w.second >= 43200 ? 1 : 0)
            case 71: if cal.identifier == .chinese { Civil.put(more(.era), 1, &out) } else { name(n <= 3 ? "Ga" : n == 4 ? "Gw" : "Gn", "Ga", cal.identifier == .japanese ? cal.place(ofEra: more(.era), in: l) : more(.era)) }
            case 81: n > 2 ? name(n == 3 ? "Qa" : n == 4 ? "Qw" : "Qn", "Qa", quarter) : Civil.put(quarter + 1, n, &out)
            case 113: n > 2 ? name(n == 3 ? "qa" : n == 4 ? "qw" : "qn", n == 3 ? "Qa" : n == 4 ? "Qw" : "Qn", quarter) : Civil.put(quarter + 1, n, &out)
            case 119: Civil.put(more(.weekOfYear), n, &out)
            case 87: Civil.put(more(.weekOfMonth), n, &out)
            case 70: Civil.put((p.day - 1) / 7 + 1, n, &out)
            case 103: Civil.put(w.day + 2_451_911, n, &out)
            case 122, 118, 86, 90, 79, 88, 120: DatePattern.zone(c, n, d, cal.timeZone.zone, locale, &out)
            default: break
            }
        }
        return String(decoding: out, as: UTF8.self)
    }
    /// A day of the Chinese month as its calendars have it: 初一, 廿三.
    static func moonDay(_ n: Int) -> String {
        let all = Array("一二三四五六七八九十")
        return n == 20 ? "二十" : n == 30 ? "三十" : ["初", "十", "廿"][(n - 1) / 10 == 1 && n % 10 > 0 ? 1 : n < 11 ? 0 : 2] + String(all[(n - 1) % 10])
    }
    /// A number of a date in letters, where a language writes them so for a calendar: all of the Hebrew one, and the days of the Chinese one in Japan.
    static func spelled(_ n: Int, _ c: UInt8, _ kind: Calendar.Identifier, _ language: String?) -> String? {
        guard n > 0 else { return nil }
        if kind == .chinese, language == "ja", c == 100 {
            let all = Array("一二三四五六七八九十"), tens = n / 10, rest = n % 10
            return (tens > 1 ? String(all[tens - 1]) : "") + (tens > 0 ? "十" : "") + (rest > 0 ? String(all[rest - 1]) : "")
        }
        guard kind == .hebrew, language == "he", !"hHkKmsSaAbB".utf8.contains(c) else { return nil }
        // The year of this millennium goes without its thousands.
        var n = (c == 121 || c == 89 || c == 85) && n > 5000 && n < 6000 ? n - 5000 : n, head = ""
        func letters(_ v: Int) -> String {
            var v = v, s = ""
            while v >= 400 { s += "ת"; v -= 400 }
            if v >= 100 { s += ["ק", "ר", "ש"][v / 100 - 1]; v %= 100 }
            if v == 15 || v == 16 { return s + (v == 15 ? "טו" : "טז") }
            if v >= 10 { s += String(Array("יכלמנסעפצ")[v / 10 - 1]); v %= 10 }
            if v > 0 { s += String(Array("אבגדהוזחט")[v - 1]) }
            return s
        }
        if n >= 1000 { head = letters(n / 1000) + "׳"; n %= 1000 }
        let s = letters(n)
        return head + (s.isEmpty ? "" : s.count == 1 ? s + "׳" : s.dropLast() + "״" + s.suffix(1))
    }
    /// A number in Hebrew letters, as they are written above, and how long it is.
    private static func hebrew(_ b: ArraySlice<UInt8>) -> (Int, Int)? {
        var v = 0, long = 0, last = 0, ends = false
        for u in String(decoding: b.prefix(24), as: UTF8.self).unicodeScalars {
            let n: Int
            switch u.value {
            case 0x5d0...0x5d8: n = Int(u.value) - 0x5cf
            case 0x5d9, 0x5db, 0x5dc, 0x5de, 0x5e0, 0x5e1, 0x5e2, 0x5e4, 0x5e6: n = ([0x5d9, 0x5db, 0x5dc, 0x5de, 0x5e0, 0x5e1, 0x5e2, 0x5e4, 0x5e6].firstIndex(of: u.value)! + 1) * 10
            case 0x5e7...0x5ea: n = Int(u.value - 0x5e6) * 100
            case 0x5f4, 0x22: if v == 0 { return nil }; ends = true; long += UTF8.width(u); continue
            // After thousands more letters come, else it ends there.
            case 0x5f3, 0x27: if v == 0 { return nil }; long += UTF8.width(u); last = v; v *= 1000; continue
            default: return v == 0 ? nil : (last > 0 && v == last * 1000 ? last : v, long)
            }
            v += n; long += UTF8.width(u)
            if ends { return (v, long) }
        }
        return v == 0 ? nil : (last > 0 && v == last * 1000 ? last : v, long)
    }
    /// Of the second that it is, cut and not rounded. Apple's counts them from 1970, and a date that was read from a text
    /// with thousandths is a whole number of them only there.
    private static func thousandths(_ d: Date) -> Int {
        let ms = ((d.timeIntervalSinceReferenceDate + 978_307_200) * 1000).rounded(.down)
        guard abs(ms) < 1e18 else { return 0 }
        return min(max(Int(ms) - (d.seconds + 978_307_200) * 1000, 0), 999)
    }
    /// The nearest thousandth of a second, which may be in the next one.
    static func nearest(_ d: Date) -> Date {
        let t = d.timeIntervalSinceReferenceDate
        guard t != t.rounded(.down), abs(t) < 1e12 else { return d }
        return Date(timeIntervalSinceReferenceDate: ((t + 978_307_200) * 1000 + 0.5).rounded(.down) / 1000 - 978_307_200)
    }
    /// The part of the day that an hour is in, as the language has them.
    private static func part(_ hour: Int, _ sharp: Bool, _ locale: Locale) -> String {
        for r in LocaleText.world("parts:" + (locale.languageCode ?? "en")) {
            let p = r.split(separator: ","), a = Int(p[1])!, b = p.count > 2 ? Int(p[2])! : a + 1
            if p.count == 2 ? hour == a && sharp && p[0] == "noon" : a < b ? hour >= a && hour < b : hour >= a || hour < b { return String(p[0]) }
        }
        return ""
    }
    private static func zone(_ c: UInt8, _ n: Int, _ d: Date, _ z: Zone, _ locale: Locale, _ out: inout [UInt8]) {
        let s = z.at(d.seconds).offset
        func offset(colon: Bool, minutes: Bool = true, zulu: Bool) {
            if s == 0, zulu { out.append(90); return }
            let m = abs(s) / 60
            out.append(s < 0 ? 45 : 43); Civil.put(m / 60, 2, &out)
            if minutes || m % 60 != 0 { if colon { out.append(58) }; Civil.put(m % 60, 2, &out) }
        }
        switch (c, n) {
        case (122, 1...3): out += z.name(d.seconds, short: true, generic: false, locale).utf8
        case (122, _): out += z.name(d.seconds, short: false, generic: false, locale).utf8
        case (118, 1...3): out += z.name(d.seconds, short: true, generic: true, locale).utf8
        case (118, _): out += z.name(d.seconds, short: false, generic: true, locale).utf8
        case (86, 1): out += "unk".utf8
        case (86, 2): out += z.id.utf8
        case (86, 3): out += Zone.city(z.known, locale).utf8
        case (86, _): out += z.name(d.seconds, short: !z.known.contains("/") || z.known.hasPrefix("Etc/") ? false : true, generic: true, locale, place: true).utf8
        case (90, 1...3): offset(colon: false, zulu: false)
        case (90, 4), (79, 4): out += Zone.gmtName(s, short: false, locale).utf8
        case (79, _): out += Zone.gmtName(s, short: true, locale).utf8
        case (90, _): offset(colon: true, zulu: true)
        case (_, 1): offset(colon: false, minutes: false, zulu: c == 88)
        case (_, 2), (_, 4): offset(colon: false, zulu: c == 88)
        default: offset(colon: true, zulu: c == 88)
        }
    }

    // MARK: Reading

    /// What a text says, or nil; `end` is where the reading stopped. Lenient, a 30 February is 1 March. `exact`: what is between the fields has to be just so.
    func read(_ said: String, _ cal: Calendar, _ locale: Locale, _ names: Names = [:], lenient: Bool = false, exact: Bool = false, century: Date? = nil, base: Date? = nil, year: Int = 2000, end: UnsafeMutablePointer<Int>? = nil) -> Date? {
        let l = locale.held.dated(cal.identifier), b = Array(said.utf8)
        var i = 0, c = DateComponents(), pm: Bool?, twelve = false, zone: TimeZone?, fraction = 0.0, yearIsShort = false, summer: Bool?, ofDay: Int?, told = 0
        let hebrew = cal.identifier == .hebrew, months = cal.maximumRange(of: .month)!.upperBound - 1

        func white(_ k: Int) -> Int { // how long the space there is
            if k < b.count { if b[k] == 32 || b[k] == 9 { return 1 }; if b[k] == 0xc2, k + 1 < b.count, b[k + 1] == 0xa0 { return 2 }; if b[k] == 0xe2, k + 2 < b.count, b[k + 1] == 0x80, b[k + 2] == 0xaf || b[k + 2] == 0x89 { return 3 } }
            return 0
        }
        func spaces() { while true { let n = white(i); if n == 0 { return }; i += n } }
        func number(_ most: Int = 18) -> Int? {
            let minus = lenient && most == 18 && i < b.count && b[i] == 45, from = minus ? i + 1 : i
            var v = 0, k = from
            told = 0
            while k < b.count, told < most {
                if b[k] >= 48, b[k] <= 57 { v = v * 10 + Int(b[k] - 48); k += 1; told += 1; continue }
                // The digits of every script are read.
                guard b[k] >= 0xd9, let u = String(decoding: b[k..<min(k + 4, b.count)], as: UTF8.self).unicodeScalars.first, u.properties.numericType == .decimal else { break }
                v = v * 10 + Int(u.properties.numericValue!); k += UTF8.width(u); told += 1
            }
            if k == from {
                guard hebrew, l.language == "he", most == 18, let (n, long) = DatePattern.hebrew(b[i...]) else { return nil }
                i += long
                return n
            }
            i = k
            return minus ? -v : v
        }
        /// The longest of these names that is here, letters' case aside.
        func named(_ lists: [[String]?]) -> Int? {
            var best: (Int, Int)?
            for list in lists { for (k, s) in (list ?? []).enumerated() { let n = here(s); if n > (best?.1 ?? 0) { best = (k, n) } } }
            guard let best else { return nil }
            i += best.1
            return best.0
        }
        func here(_ s: String) -> Int {
            let u = Array(s.utf8)
            guard !u.isEmpty, i + u.count <= b.count else { return 0 }
            var plain = true
            for k in 0..<u.count {
                let x = b[i + k], y = u[k]
                if x == y { continue }
                if x >= 128 || y >= 128 { plain = false; break }
                if x | 32 != y | 32 || x | 32 < 97 || x | 32 > 122 { return 0 }
            }
            return plain || String(decoding: b[i..<i + u.count], as: UTF8.self).lowercased() == s.lowercased() ? u.count : 0
        }
        func list(_ k: String) -> [String]? { names[k] ?? l.find(k) }
        /// What says of a month that it is a leap one, before or after its name or number.
        func leap(_ before: Bool = false) {
            guard cal.identifier == .chinese else { return }
            for form in l.list("leap") where form.hasPrefix("{0}") != before { let n = here(form.replacingOccurrences(of: "{0}", with: "")); if n > 0 { i += n; c.isLeapMonth = true; return } }
        }
        /// The long names and the short ones; `exact`, those of the length that the pattern asks for.
        func lists(_ k: [String], _ n: Int) -> [[String]?] { k.filter { !exact || $0.hasSuffix(n == 4 ? "w" : n == 6 ? "s" : "a") }.map { list($0) } }

        /// Text of the pattern. A mark such as `-` or `:` may be another of its sort, and lenient it may be cut short or missing.
        func literal(_ u: [UInt8], _ at: Int) -> Bool {
            func space(_ k: Int) -> Int { k < u.count ? u[k] == 32 || u[k] == 9 ? 1 : k + 2 < u.count && u[k] == 0xe2 && u[k + 1] == 0x80 && (u[k + 2] == 0xaf || u[k + 2] == 0x89) ? 3 : k + 1 < u.count && u[k] == 0xc2 && u[k + 1] == 0xa0 ? 2 : 0 : 0 }
            let start = i
            var p = 0, before: UInt8 = 0
            if at > 0, case let .field(f, _) = pieces[at - 1] { before = f }
            func isMark(_ c: UInt8) -> Bool {
                switch before {
                case 0, 97, 98, 66, 122, 118, 90, 79, 86, 88, 120, 71: return false
                case 104, 72, 75, 107, 109, 115, 83, 65: return c == 45 || c == 46 || c == 58
                default: return c >= 44 && c <= 47
                }
            }
            while p < u.count, i < b.count {
                if space(p) > 0 {
                    while space(p) > 0 { p += space(p) }
                    let was = i
                    spaces()
                    if i == was { if !lenient { return false }; if p >= u.count { while i < b.count, isMark(b[i]) || white(i) > 0 { i += max(white(i), 1) } } }
                    continue
                }
                if u[p] == b[i] { p += 1; i += 1; continue }
                if lenient, white(i) > 0 { i += white(i); continue }
                if p == 0 {
                    i = start
                    if !lenient, !isMark(u[0]) { return false }
                    while i < b.count, isMark(b[i]) || white(i) > 0 { i += max(white(i), 1) }
                    return true
                }
                return lenient
            }
            return true
        }
        for (at, piece) in pieces.enumerated() {
            guard case let .field(f, n) = piece else {
                guard case let .text(s) = piece else { continue }
                if exact {
                    guard b.count - i >= s.utf8.count, s.utf8.elementsEqual(b[i..<i + s.utf8.count]) else { end?.pointee = i; return nil }
                    i += s.utf8.count
                    continue
                }
                if !literal(Array(s.utf8), at) { end?.pointee = i; return nil }
                continue
            }
            // Numbers that touch each other end where their width does.
            var most = 18
            if DatePattern.isNumber(f, n) {
                if at + 1 < pieces.count, case let .field(g, k) = pieces[at + 1], DatePattern.isNumber(g, k) { most = n }
                if at > 0, case let .field(g, k) = pieces[at - 1], DatePattern.isNumber(g, k) { most = n }
            }
            spaces()
            let from = i
            var ok = most == 18 || i + n <= b.count
            func take(_ range: ClosedRange<Int>, _ set: (Int) -> Void) { if let v = number(most), lenient || range.contains(v) && (most == 18 || told == n) { set(v) } else { ok = false } }
            switch f {
            case 85: if let k = named([list("cycleyears")]) { (c.era, c.year) = (nil, k + 1) } else { take(1...60) { (c.era, c.year) = (nil, $0) } }
            case 121, 117, 89, 114:
                guard var v = number(most), lenient || (v > 0 || f != 121) && (most == 18 || told == n) else { ok = false; break }
                if n <= 2, told == 2, f == 121, v >= 0, cal.identifier != .japanese, cal.identifier != .chinese { yearIsShort = true }
                if f == 114, cal.almanac != nil {
                    guard cal.identifier == .chinese else { unready("reading a year of ours in the calendar \(cal.identifier.cldr)") }
                    v += 2637
                    if c.year == nil { (c.era, c.year) = ((v - 1) / 60 + 1, (v - 1) % 60 + 1) }
                    break
                }
                // In their letters the years of this millennium go without it.
                if hebrew, told == 0, v < 1000 { v += 5000 }
                if f == 89 { c.yearForWeekOfYear = v } else { c.year = v }
            case 77, 76:
                // The number of a Hebrew month is its place in the year, which is another from Adar on in one of thirteen; while the year isn't known it is taken for such a one.
                leap(true)
                if n <= 2 { take(1...months) { c.month = hebrew && $0 > 5 && c.year.map { cal.length($0, 6) == 0 } ?? false ? $0 + 1 : $0 }; leap() }
                else if let k = named(lists(["Mw", "Ma", "Lw", "La"], n)) { c.month = hebrew && k == 13 ? 7 : k + 1; leap() } else if lenient { take(1...12) { c.month = $0 } } else { ok = false }
            case 100: if n == 3, cal.identifier == .chinese, l.language == "zh" || l.language == "yue", let k = named([(1...30).map(DatePattern.moonDay)]) { c.day = k + 1 } else { take(1...(cal.ours ? 31 : 32)) { c.day = $0 } }
            case 68: take(1...366) { c.dayOfYear = $0 }
            case 65: take(0...86_399_999) { ofDay = $0 }
            case 104, 75: take(0...(f == 75 ? 11 : 12)) { c.hour = f == 104 && $0 == 12 ? 0 : $0; twelve = true }
            case 72: take(0...23) { c.hour = $0; if $0 > 24 { ok = false } }
            case 107: take(0...24) { c.hour = $0 % 24 }
            case 109: take(0...59) { c.minute = $0 }
            case 115: take(0...59) { c.second = $0 }
            case 83:
                let k = i
                guard let v = number(min(most, 9)) else { ok = false; break }
                // Cut to thousandths as whole numbers, so that `.878` is 878 of them.
                var ms = v
                if i - k > 3 { for _ in 3..<(i - k) { ms /= 10 } } else { for _ in (i - k)..<3 { ms *= 10 } }
                fraction = Double(ms) / 1000
                while i < b.count, b[i] >= 48, b[i] <= 57 { i += 1 }
            case 97, 98, 66: if let k = named([list("aw"), list("an")]) { pm = k == 1 } else { ok = false }
            case 69, 99, 101:
                if f != 69, n <= 2 { take(1...7) { c.weekday = ($0 - 1 + cal.firstWeekday - 1) % 7 + 1 } } else if let k = named(lists(["Ew", "Ea", "cw", "ca", "Es"], n)) { c.weekday = k + 1 } else { ok = false }
            case 71 where cal.identifier == .chinese: take(1...83333) { c.era = $0 }
            case 71:
                // Most languages have the names of Japan's latest eras only.
                guard let k = named([list("Ga"), list("Gw"), list("Gn")]) else { ok = false; break }
                c.era = cal.identifier == .japanese ? k + 237 - l.list("Ga").count : k
            case 81, 113: if n <= 2 { take(1...4) { c.quarter = $0 } } else if let k = named(lists(["Qw", "Qa", "qw", "qa"], n)) { c.quarter = k + 1 } else { ok = false }
            case 119: take(1...53) { c.weekOfYear = $0 }
            case 87: take(1...6) { c.weekOfMonth = $0 }
            case 70: take(1...5) { c.weekdayOrdinal = $0 }
            case 122, 118, 90, 79, 88, 120, 86:
                if i < b.count, b[i] == 90 || b[i] == 122, i + 1 == b.count || !DatePattern.isLetter(b[i + 1]) { i += 1; zone = .gmt; break }
                let was = i
                if here("GMT") == 3 || here("UTC") == 3 { i += 3; zone = .gmt }
                if i < b.count, b[i] == 43 || b[i] == 45 {
                    let minus = b[i] == 45, k = i + 1
                    i += 1
                    guard var h = number(4) else { ok = zone != nil; i = k - 1; break }
                    var m = 0
                    if i - k > 2 { m = h % 100; h /= 100 } else if i < b.count, b[i] == 58 { i += 1; guard let v = number(2) else { ok = false; break }; m = v }
                    guard h <= 23, m < 60, let t = TimeZone(secondsFromGMT: (h * 3600 + m * 60) * (minus ? -1 : 1)) else { ok = false; break }
                    zone = t
                } else if zone == nil, f == 90 || f == 88 || f == 120 || f == 79 { ok = false
                } else if zone == nil {
                    // A place, or how one is called for short.
                    while i < b.count, DatePattern.isLetter(b[i]) || b[i] == 47 || b[i] == 95 { i += 1 }
                    let s = String(decoding: b[was..<i], as: UTF8.self)
                    if f == 86, let t = TimeZone(identifier: s) { zone = t } else if lenient, let t = TimeZone(abbreviation: s.uppercased()) { zone = t; if s.uppercased().hasSuffix("DT") || s.uppercased().hasSuffix("ST") { summer = s.uppercased().hasSuffix("DT") } }
                    else {
                        i = was
                        guard let t = DatePattern.placed(&i, b, locale, lenient ? 0..<6 : n < 4 ? 3..<6 : 0..<3) else { ok = false; break }
                        (zone, summer) = t
                    }
                }
            default: ok = false
            }
            if !ok { end?.pointee = from; return nil }
            if [104, 75, 72, 107, 109, 115, 83, 97, 98, 66].contains(f) { ofDay = nil }
        }
        end?.pointee = i
        if let pm { c.hour = (twelve ? c.hour ?? 0 : 0) + (pm ? 12 : 0) } // which wins over an hour of twenty-four
        // The thousandths of the day win over what came before them, and lose to what comes after.
        if let ofDay { (c.hour, c.minute, c.second) = (ofDay / 3_600_000, ofDay / 60_000 % 60, ofDay / 1000 % 60); fraction = Double(ofDay % 1000) / 1000 }
        var own = cal
        if let zone { own.timeZone = zone }
        if yearIsShort, let y = c.year {
            // Within a hundred years of a start, which for Apple is 1950.
            let start = century.map { own.component(.year, from: $0) } ?? 1950, k = start / 100 * 100 + y
            c.year = k < start ? k + 100 : k
        }
        let hasDay = [c.year, c.month, c.day, c.weekday, c.dayOfYear, c.weekOfYear, c.yearForWeekOfYear, c.quarter].contains { $0 != nil }
        let from = base ?? cal.almanac.map { _ in Date(timeIntervalSinceReferenceDate: -366 * 86400) } ?? own.date(from: DateComponents(year: year == 1970 ? own.component(.year, from: Date(timeIntervalSince1970: 0)) : year, month: 1, day: 1))!, b0 = own.dateComponents([.year, .month, .day], from: from)
        if let q = c.quarter, c.month == nil { c.month = q * 3 - 2; c.quarter = nil }
        if c.yearForWeekOfYear == nil, c.year == nil { c.year = b0.year }
        if c.weekOfYear != nil || c.yearForWeekOfYear != nil {
            if c.month == nil, c.day == nil { if c.yearForWeekOfYear == nil { c.yearForWeekOfYear = c.year }; c.year = nil } else { c.weekOfYear = nil; c.yearForWeekOfYear = nil }
        } else if c.dayOfYear == nil {
            if c.month == nil { c.month = hasDay && base == nil ? 1 : b0.month }
            // A weekday next to a whole date says nothing new.
            if c.day != nil { c.weekday = nil } else if c.weekday == nil { c.day = hasDay && base == nil ? 1 : b0.day } else { if c.weekOfMonth == nil { c.weekdayOrdinal = c.weekdayOrdinal ?? 1 } }
        }
        if !lenient, cal.almanac == nil, let m = c.month, let d = c.day, let y = c.year, d > cal.length(cal.identifier == .gregorian ? y : own.component(.year, from: from), m), !(m == 2 && d == 29 && y % 4 == 0 && y < cal.turn ?? y) { end?.pointee = 0; return nil }
        if let base { let b1 = own.dateComponents([.hour, .minute, .second], from: base); c.hour = c.hour ?? b1.hour; c.minute = c.minute ?? b1.minute; c.second = c.second ?? b1.second }
        guard var d = own.date(from: c) else { return nil }
        if !lenient, cal.almanac != nil, let day = c.day, own.component(.day, from: d) != day { end?.pointee = 0; return nil }
        // An hour that the clocks went over isn't one.
        if !lenient, c.hour != nil || c.minute != nil { let w = own.dateComponents([.hour, .minute], from: d); if w.hour != c.hour ?? 0 || w.minute != c.minute ?? 0 { end?.pointee = 0; return nil } }
        if fraction > 0 { d = DatePattern.since1970(d, Int((fraction * 1000).rounded())); fraction = 0 }
        if let summer, let zone { let z = zone.zone.at(d.seconds); if z.summer != summer { return d + fraction + (summer ? -3600 : 3600) } }
        return d + fraction
    }
    /// Apple's counts thousandths since 1970, which shows in the last digit.
    static func since1970(_ d: Date, _ ms: Int) -> Date { Date(timeIntervalSinceReferenceDate: Double((d.seconds + 978_307_200) * 1000 + ms) / 1000 - 978_307_200) }
    static func isLetter(_ c: UInt8) -> Bool { c >= 65 && c <= 90 || c >= 97 && c <= 122 }
    private static func isNumber(_ c: UInt8, _ n: Int) -> Bool {
        switch c {
        case 121, 100, 72, 104, 107, 75, 109, 115, 83, 68, 89, 117, 119, 87, 70: return true
        case 77, 76, 81, 113, 101, 99: return n <= 2
        default: return false
        }
    }
    /// `Pacific Standard Time`, which every place of that name would do for: the first one is taken.
    private static func placed(_ i: inout Int, _ b: [UInt8], _ locale: Locale, _ which: Range<Int>) -> (TimeZone, Bool?)? {
        let rest = String(decoding: b[i...], as: UTF8.self)
        if rest.hasPrefix("Greenwich Mean Time") { i += 19; return (.gmt, nil) }
        if rest.hasPrefix("Coordinated Universal Time") { i += 26; return (.gmt, nil) }
        for line in LocaleText.world("metas") {
            let meta = line.prefix { $0 != "~" }
            guard let names = locale.held.find("z" + meta) else { continue }
            for (k, n) in names.enumerated() where which.contains(k) && !n.isEmpty && rest.hasPrefix(n) {
                guard let place = line.drop(while: { $0 != "~" }).dropFirst().split(separator: ",").first, let t = TimeZone(identifier: String(place)) else { continue }
                i += n.utf8.count
                return (t, k % 3 == 0 ? nil : k % 3 == 2)
            }
        }
        return nil
    }
}

/// Finds a language's pattern for a set of fields (`yMMMd`), the way ICU does: the nearest one that CLDR has, and what it lacks put after it.
struct PatternFinder {
    let l: LocaleData, hour: UInt8
    /// Whether the widths of numbers are as asked for and not as the language has them.
    var exact = false

    // How each letter counts: its field, and what sort of it each width is. Numbers are above zero; the distance between two sorts is how unlike they are.
    private static let fields = 16
    private static func sort(_ c: UInt8, _ n: Int) -> (Int, Int)? {
        let narrow = -0x101, shorter = -0x102, short = -0x103, long = -0x104, numeric = 0x100, step = 0x10
        func wide(_ f: Int, _ k: Int) -> (Int, Int) { (f, n <= 2 ? numeric + k * step + n : n == 3 ? short - k * step : n == 4 ? long - k * step : n == 5 ? narrow - k * step : shorter - k * step) }
        func name(_ f: Int, _ k: Int = 0) -> (Int, Int) { (f, n <= 3 ? short - k * step : n == 4 ? long - k * step : n == 5 ? narrow - k * step : shorter - k * step) }
        switch c {
        case 71: return name(0)
        case 121: return (1, numeric + n)
        case 89: return (1, numeric + step + n)
        case 117: return (1, numeric + 2 * step + n)
        case 114, 85: return (1, numeric + 3 * step + n)
        case 81: return wide(2, 0)
        case 113: return wide(2, 1)
        case 77: return wide(3, 0)
        case 76: return wide(3, 1)
        case 119: return (4, numeric + n)
        case 87: return (5, numeric + n)
        case 69: return name(6)
        case 99: return wide(6, 2)
        case 101: return wide(6, 1)
        case 68: return (7, numeric + n)
        case 70: return (8, numeric + n)
        case 100: return (9, numeric + n)
        case 103: return (9, numeric + step + n)
        case 97: return name(10)
        case 98: return name(10, 1)
        case 66: return name(10, 3)
        case 72: return (11, numeric + 10 * step + n)
        case 107: return (11, numeric + 11 * step + n)
        case 104: return (11, numeric + n)
        case 75: return (11, numeric + step + n)
        case 109: return (12, numeric + n)
        case 115: return (13, numeric + n)
        case 65: return (13, numeric + step + n)
        case 83: return (14, numeric + n)
        case 118: return (15, n < 4 ? short - 2 * step : long - 2 * step)
        case 122: return (15, n < 4 ? short : long)
        case 90: return (15, n < 4 ? narrow - step : n == 4 ? long - step : short - step)
        case 79: return (15, n < 4 ? short - step : long - step)
        case 86: return (15, n == 1 ? short - step : n == 2 ? long - step : n == 3 ? long - 1 - step : long - 2 - step)
        case 88, 120: return (15, narrow - step)
        default: return nil
        }
    }
    struct Skeleton: Equatable {
        var sorts = [Int](repeating: 0, count: fields), letters = [UInt8](repeating: 0, count: fields), widths = [Int](repeating: 0, count: fields)
        init(_ pieces: [DatePattern.Piece]) {
            for p in pieces {
                guard case let .field(c, n) = p, let (f, s) = PatternFinder.sort(c, n), sorts[f] == 0 || f != 10 else { continue }
                (sorts[f], letters[f], widths[f]) = (s, c, n)
            }
            // An hour of twelve goes with its half of the day even when that isn't said.
            if sorts[11] != 0, sorts[10] == 0, letters[11] == 104 || letters[11] == 75 { (sorts[10], letters[10], widths[10]) = (-0x103, 97, 1); assumed = true }
            if sorts[11] != 0, letters[11] == 72 || letters[11] == 107, sorts[10] != 0 { (sorts[10], letters[10], widths[10]) = (0, 0, 0) }
        }
        var assumed = false
        /// The fields, a number as a number whatever its width
        var base: [Int] { sorts.map { $0 > 0 ? $0 & ~15 : $0 } }
        var mask: Int { var m = 0; for f in 0..<fields where sorts[f] != 0 { m |= 1 << f }; return m }
    }
    private struct Known { let skeleton: Skeleton, pattern: [DatePattern.Piece], said: Bool }
    nonisolated(unsafe) private static var known: [ObjectIdentifier: [Known]] = [:]
    private var all: [Known] {
        if let k = PatternFinder.known[ObjectIdentifier(l)] { return k }
        var out: [Known] = [], had: [[Int]] = [], bases: [[Int]] = []
        func add(_ pattern: String, _ skeleton: String?, style: Bool = false) {
            let p = DatePattern(pattern, quoted: true).pieces, s = Skeleton(DatePattern(skeleton ?? pattern).pieces)
            // Of the styles only the first that has the same fields, whatever their widths: the short one of `d. M. y` and `dd.MM.yy` counts for nothing.
            if style { if bases.contains(s.base) { return }; bases.append(s.base) }
            if let i = had.firstIndex(of: s.sorts) { if skeleton != nil { out[i] = Known(skeleton: s, pattern: p, said: true) }; return }
            had.append(s.sorts); out.append(Known(skeleton: s, pattern: p, said: skeleton != nil))
        }
        // Where the others tell the era of another calendar, one that doesn't is none to go by.
        let styles = l.list("D").prefix(8), told = l.almanac != nil && styles.count > 4 && styles[4].contains("G")
        for p in styles where !told || p.contains("G") || !p.contains("y") { add(p, nil, style: true) }
        // A day in digits alone is as the main language of the country has it, and comes before what is as near.
        var theirs: Set<String> = []
        for (s, p) in l.hosted { if let p = l.digitsAlone(p) { add(p, s); theirs.insert(s) } }
        for (s, p) in l.pairs("S") where !theirs.contains(s) { add(p, s) }
        for p in ["G", "y", "Q", "M", "w", "W", "E", "d", "D", "F", "a", "H", "m", "s", "S", "v", "B", "b", "g", "A"] { add(p, nil) }
        // In the order of ICU's own table: by letter, and then as they came.
        out = out.enumerated().sorted { a, b in let x = PatternFinder.first(a.element.skeleton), y = PatternFinder.first(b.element.skeleton); return x != y ? x < y : a.offset < b.offset }.map(\.element)
        PatternFinder.known[ObjectIdentifier(l)] = out
        return out
    }
    private static func first(_ s: Skeleton) -> UInt8 { for f in 0..<fields where s.sorts[f] != 0 { return s.letters[f] }; return 0 }

    private func nearest(_ want: Skeleton, _ mask: Int) -> (Known, missing: Int, extra: Int)? {
        var best = Int.max, bestMissing = -1, found: (Known, Int, Int)?
        for k in all {
            var far = 0, missing = 0, extra = 0
            for f in 0..<PatternFinder.fields {
                let mine = mask & 1 << f == 0 ? 0 : want.sorts[f], other = k.skeleton.sorts[f]
                if mine == other { continue }
                if mine == 0 { far += 0x10000; extra |= 1 << f } else if other == 0 { far += 0x1000; missing |= 1 << f } else { far += abs(mine - other) }
            }
            if far < best || far == best && bestMissing < missing { (best, bestMissing, found) = (far, missing, (k, missing, extra)); if far == 0 { break } }
        }
        return found
    }
    /// The pattern with the widths and the letters that were asked for.
    private func fitted(_ k: Known, _ want: Skeleton, fraction: Int = 0) -> [DatePattern.Piece] {
        k.pattern.flatMap { p -> [DatePattern.Piece] in
            guard case let .field(c, n) = p, let (f, s) = PatternFinder.sort(c, n) else { return [p] }
            guard want.sorts[f] != 0 else { return [p] }
            let asked = want.letters[f], wide = asked == 69 && want.widths[f] < 3 ? 3 : want.widths[f]
            var width = wide
            if !exact && (f == 11 || f == 12 || f == 13) { width = n }
            else if k.said, asked != 99, asked != 101 {
                let own = k.skeleton.widths[f]
                if own == wide || (s > 0) != (want.sorts[f] > 0) { width = n }
            }
            var letter = f != 11 && f != 3 && f != 6 && (f != 1 || asked == 89) ? asked : c
            if letter == 69, width < 3 { letter = 101 }
            // The hours are as the pattern has them, but for the place's own way to count twelve or twenty-four.
            if f == 11 { letter = exact ? asked : hour == 104 && c == 75 ? 104 : hour == 75 && c == 104 ? 75 : hour == 72 && c == 107 ? 72 : hour == 107 && c == 72 ? 107 : c }
            if f == 10 { return [want.assumed ? .field(c, n) : .field(asked, max(width, 1))] }
            var out: [DatePattern.Piece] = [.field(letter, width)]
            if f == 13, fraction > 0 { out += [.text(l.symbols[0]), .field(83, fraction)] }
            return out
        }
    }
    /// Where the form and the name of a field stand among those of a language; the last three have a name only.
    private static let names = [0, 1, 2, 3, 4, 11, 5, 12, 13, 6, -1, 7, 8, 9, -1, 10]

    private func appended(_ want: Skeleton, _ mask: Int) -> [DatePattern.Piece]? {
        guard mask != 0, var (k, missing, _) = nearest(want, mask) else { return nil }
        var fraction = 0
        if missing & 1 << 14 != 0, mask & 1 << 13 != 0, missing & 1 << 13 == 0 { fraction = want.widths[14]; missing &= ~(1 << 14) }
        var out = fitted(k, want, fraction: fraction), before = -1
        while missing != 0, missing != before {
            before = missing
            guard let (more, left, _) = nearest(want, missing) else { break }
            k = more
            let extra = fitted(more, want), done = missing & ~left
            missing = left
            guard done != 0 else { break }
            let top = Int.bitWidth - 1 - done.leadingZeroBitCount, name = PatternFinder.names[top], items = l.list("A")
            let form = name < 0 ? "{0} {1}" : name > 10 ? "{0} \u{251C}{2}: {1}\u{2524}" : name < items.count ? items[name] : "{0} {1}"
            out = PatternFinder.filled(form, [out, extra, [.text(name >= 0 && name + 11 < items.count ? "'" + items[name + 11].replacingOccurrences(of: "'", with: "''") + "'" : "")]])
        }
        return out
    }
    private static func filled(_ form: String, _ parts: [[DatePattern.Piece]]) -> [DatePattern.Piece] {
        var out: [DatePattern.Piece] = [], text: [UInt8] = [], b = Array(form.utf8)[...], quoted = false
        func add(_ s: String) { if case let .text(t)? = out.last { out[out.count - 1] = .text(t + s) } else { out.append(.text(s)) } }
        while let c = b.popFirst() {
            if c == 39 { quoted.toggle() }
            if c == 123, !quoted, let d = b.first, d >= 48, d < 51, b.dropFirst().first == 125 {
                b = b.dropFirst(2)
                if !text.isEmpty { add(String(decoding: text, as: UTF8.self)); text = [] }
                for p in parts[Int(d - 48)] { if case let .text(s) = p { add(s) } else { out.append(p) } }
            } else { text.append(c) }
        }
        if !text.isEmpty { add(String(decoding: text, as: UTF8.self)) }
        return out
    }
    /// A date and a time as one, in the language's words. `width`: 0 full, 1 long, 2 medium, 3 short.
    static func joined(_ l: LocaleData, date: [DatePattern.Piece], time: [DatePattern.Piece], width: Int, at: Bool) -> [DatePattern.Piece] {
        let forms = l.list("D"), with = l.list("Dt")
        return filled(at && width < with.count && !with[width].isEmpty ? with[width] : forms[9 + width], [time, date])
    }

    func pattern(_ said: String) -> [DatePattern.Piece] {
        // `j` is an hour as the place has it, `J` the same without saying which half of the day.
        var bare = false, halfAssumed = false, pieces: [DatePattern.Piece] = []
        let asked = DatePattern(said).pieces
        for (i, p) in asked.enumerated() {
            guard case let .field(c, n) = p else { continue }
            switch c {
            case 106:
                pieces.append(.field(hour, n % 2 == 1 ? 1 : 2))
                // At the end of a template, Apple's takes two of them for more than they are.
                if hour == 104 || hour == 75 { pieces.append(.field(exact ? l.halfLetter : 97, exact ? n <= 2 ? 1 : n <= 4 ? 4 : 5 : i == asked.count - 1 && n > 1 ? 4 + (n - 1) / 2 : 1)); halfAssumed = !exact && (n == 1 || i < asked.count - 1) }
            case 67: pieces.append(.field(hour, n % 2 == 1 ? 1 : 2))
            case 74: pieces.append(.field(hour, n)); bare = true
            case 108: pieces.append(.field(c, n))
            case 114 where l.almanac != nil: pieces.append(.field(121, 4)) // other calendars have none of these
            default: pieces.append(p)
            }
        }
        var want = Skeleton(pieces)
        if halfAssumed, want.letters[10] == 97 { want.assumed = true }
        let date = appended(want, want.mask & 0x3ff), whole = nearest(want, -1)
        var out: [DatePattern.Piece]
        if let whole, whole.missing == 0, whole.extra == 0 { out = fitted(whole.0, want) }
        else {
            let time = appended(want, want.mask & 0xfc00)
            guard let date else { out = time ?? []; return bare ? PatternFinder.withoutHalf(out) : out }
            guard let time else { return date }
            let m = want.widths[3]
            out = PatternFinder.joined(l, date: date, time: time, width: m == 4 ? want.widths[6] > 0 ? 0 : 1 : m == 3 ? 2 : 3, at: true)
        }
        return bare ? PatternFinder.withoutHalf(out) : out
    }
    /// Takes away `a` and the space by it.
    private static func withoutHalf(_ all: [DatePattern.Piece]) -> [DatePattern.Piece] {
        guard let i = all.firstIndex(where: { if case let .field(c, _) = $0 { return c == 97 || c == 98 || c == 66 }; return false }) else { return all }
        var out = all
        func cut(_ k: Int, _ last: Bool) -> Bool {
            guard k >= 0, k < out.count, case let .text(s) = out[k] else { return false }
            let t = last ? String(s.reversed().drop { $0.isWhitespace }.reversed()) : String(s.drop { $0.isWhitespace })
            if t == s { return false }
            out[k] = .text(t)
            return true
        }
        if !cut(i - 1, true) { _ = cut(i + 1, false) }
        out.remove(at: i)
        return out.filter { $0 != .text("") }
    }
    static func text(_ pieces: [DatePattern.Piece]) -> String {
        pieces.map { p in
            switch p {
            case let .field(c, n): return String(repeating: Character(UnicodeScalar(c)), count: n)
            case let .text(s): return s
            }
        }.joined()
    }
}
extension LocaleData {
    var hourLetter: UInt8 { switch cycle { case .oneToTwelve: return 104; case .zeroToEleven: return 75; case .oneToTwentyFour: return 107; default: return 72 } }
    /// How an hour says what part of the day it is in: `a`, or `B` where that is usual, in the afternoon or at night.
    var halfLetter: UInt8 { pattern("hm").contains("B") ? 66 : 97 }
    /// The pattern of a skeleton, found once.
    func pattern(_ skeleton: String, exact: Bool = false) -> String {
        let k = (exact ? "=" : "~") + skeleton
        if let p = formats[k] { return p }
        var f = PatternFinder(l: self, hour: hourLetter)
        f.exact = exact
        let p = PatternFinder.text(f.pattern(skeleton))
        formats[k] = p
        return p
    }
    /// `date` and `time`: 0 none, 1 short, 2 medium, 3 long, 4 full.
    func styled(date: Int, time: Int) -> String {
        let k = "#\(date)\(time)"
        if let p = formats[k] { return p }
        let all = find("Da") ?? list("D"), times = almanac == nil ? all : usual("Da") + usual("D"), t = time == 0 ? nil : zoned(time) ?? clock(times[4 - time]), d = date == 0 ? nil : inDigits(date, all[8 - date]) ?? all[8 - date]
        var out = d ?? t ?? ""
        if let d, let t { out = PatternFinder.text(PatternFinder.joined(self, date: DatePattern(d, quoted: true).pieces, time: DatePattern(t, quoted: true).pieces, width: 4 - date, at: true)) }
        formats[k] = out
        return out
    }
    /// A date in digits alone as the main language of the country has it, when this one has no form for that country: the short one, and the medium one where either of them has that in digits.
    fileprivate func inDigits(_ date: Int, _ own: String) -> String? {
        guard date < 3, let host, host.numbering == "latn" else { return nil }
        func plain(_ p: String) -> String? { digitsAlone(p) }
        // What an iPhone has for the Maldives
        let all = region == "MV" ? ["dd-MM-y", "d-M-yy"] : Array((host.find("Da") ?? host.list("D"))[6...7])
        return date == 1 ? plain(all[1]) : plain(all[0]) ?? (plain(own) == nil ? nil : plain(all[1]))
    }
    /// A pattern of the country's main language that says nothing of the day in words but what weekday and era it is, or nil
    fileprivate func digitsAlone(_ p: String) -> String? {
        let p = unmarked(p)
        var many = 0, month = false
        for piece in DatePattern(p).pieces {
            switch piece {
            case let .field(c, n):
                if c == 69 || c == 99 || c == 71 { continue }
                guard "dMyL".utf8.contains(c), c == 121 || n < 3 else { return nil }
                many += 1; if c == 77 || c == 76 { month = true }
            case let .text(t): if t.unicodeScalars.contains(where: { $0.properties.isAlphabetic }) { return nil }
            }
        }
        return month && many > 1 ? p : nil
    }
    /// What goes from right to left keeps the marks for it.
    func unmarked(_ p: String) -> String {
        language == "he" || language == "fa" || language == "ur" ? p : String(String.UnicodeScalarView(p.unicodeScalars.filter { $0.value != 0x200E && $0.value != 0x200F }))
    }
    /// A time with its zone, where the language has no form for the country: that with any zone.
    private func zoned(_ time: Int) -> String? {
        guard time > 2, host != nil, language != "zh", let p = pairs("S").first(where: { $0.0 == (hourLetter == 104 || hourLetter == 75 ? "hmsv" : "Hmsv") })?.1 else { return nil }
        // Greek names the zone in full in both, by 24 hours.
        return PatternFinder.text(DatePattern(p, quoted: true).pieces.map { if case .field(118, _) = $0 { .field(122, time == 3 && (language != "el" || hourLetter == 104) ? 1 : 4) } else if case let .field(75, n) = $0 { .field(hourLetter, n) } else { $0 } })
    }
    /// A time as the language writes it, by the hours that the place or the user has.
    private func clock(_ p: String) -> String {
        let own = DatePattern(p, quoted: true).pieces, want = hourLetter
        guard let i = own.firstIndex(where: { if case let .field(c, _) = $0 { return c == 72 || c == 104 || c == 75 || c == 107 }; return false }), case let .field(c, n) = own[i] else { return p }
        if c == want { return p }
        let twelve = want == 104 || want == 75
        if (c == 104 || c == 75) == twelve { var o = own; o[i] = .field(want, n); return PatternFinder.text(o) }
        // The words of Korean for an hour and its minutes aren't for where it has no form of its own.
        if !twelve, language == "ko", let region, region != "KR", region != "KP" { return PatternFinder.text(own.filter { if case .field(97, _) = $0 { false } else { true } }.map { if case let .field(f, _) = $0, f == c { .field(want, 2) } else { $0 } }).trimmingCharacters(in: .whitespaces) }
        var s = twelve ? "hm" : "Hm"
        for piece in own { if case let .field(f, k) = piece { if f == 115 { s += "s" } else if f == 122 || f == 118 { s += String(repeating: f == 122 ? "z" : "v", count: k) } } }
        return pattern(s)
    }
}
