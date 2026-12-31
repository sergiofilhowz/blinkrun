// Dates as text and back, by patterns such as `EEE, d MMM y`, and the finding of a pattern for the fields that are asked for.

struct DatePattern {
    enum Piece: Equatable { case field(UInt8, Int), text(String) }
    var pieces: [Piece] = []

    /// Letters are fields. What is between quotes is itself, and two of them are one.
    init(_ said: String) {
        var text: [UInt8] = []
        let b = Array(said.utf8)
        var i = 0
        func flush() { if !text.isEmpty { pieces.append(.text(String(decoding: text, as: UTF8.self))); text = [] } }
        while i < b.count {
            let c = b[i]
            if c == 39 {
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

    func text(_ d: Date, _ cal: Calendar, _ locale: Locale, _ names: Names = [:]) -> String {
        let l = locale.held, w = cal.wall(d), p = cal.parts(w.day)
        var out: [UInt8] = []
        out.reserveCapacity(24)
        func name(_ key: String, _ other: String, _ i: Int) { let all = names[key] ?? l.find(key) ?? names[other] ?? l.list(other); if i < all.count { out += all[i].utf8 } }
        func more(_ c: Calendar.Component) -> Int { cal.component(c, from: d) }
        for piece in pieces {
            guard case let .field(c, n) = piece else { if case let .text(s) = piece { out += s.utf8 }; continue }
            switch c {
            case 121, 117: // y u
                let y = c == 117 ? p.year : more(.year)
                if n == 2, c == 121 { Civil.put(abs(y) % 100, 2, &out) } else { Civil.put(y, n, &out) }
            case 89: let y = more(.yearForWeekOfYear); if n == 2 { Civil.put(abs(y) % 100, 2, &out) } else { Civil.put(y, n, &out) }
            case 114, 85: Civil.put(p.year, n, &out) // r U
            case 77: n > 2 ? name(n == 3 ? "Ma" : n == 4 ? "Mw" : "Mn", "Mw", p.month - 1) : Civil.put(p.month, n, &out)
            case 76: n > 2 ? name(n == 3 ? "La" : n == 4 ? "Lw" : "Ln", n == 3 ? "Ma" : n == 4 ? "Mw" : "Mn", p.month - 1) : Civil.put(p.month, n, &out)
            case 100: Civil.put(p.day, n, &out)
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
                let t = d.timeIntervalSinceReferenceDate, ms = Int(((t - t.rounded(.down)) * 1000 + 1e-4).rounded(.down)), s = [ms / 100 % 10, ms / 10 % 10, ms % 10]
                for i in 0..<n { out.append(48 + UInt8(i < 3 ? s[i] : 0)) }
            case 65: let t = d.timeIntervalSinceReferenceDate; Civil.put(w.second * 1000 + Int((t - t.rounded(.down)) * 1000), n, &out)
            case 97, 98, 66: name(n <= 3 ? "aa" : n == 4 ? "aw" : "an", "aa", w.second >= 43200 ? 1 : 0)
            case 71: name(n <= 3 ? "Ga" : n == 4 ? "Gw" : "Gn", "Ga", more(.era))
            case 81: n > 2 ? name(n == 3 ? "Qa" : n == 4 ? "Qw" : "Qn", "Qa", (p.month - 1) / 3) : Civil.put((p.month - 1) / 3 + 1, n, &out)
            case 113: n > 2 ? name(n == 3 ? "qa" : n == 4 ? "qw" : "qn", n == 3 ? "Qa" : n == 4 ? "Qw" : "Qn", (p.month - 1) / 3) : Civil.put((p.month - 1) / 3 + 1, n, &out)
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
        case (86, 3): out += (z.id.split(separator: "/").last.map(String.init) ?? z.id).replacingOccurrences(of: "_", with: " ").utf8
        case (86, _): out += z.name(d.seconds, short: true, generic: true, locale).utf8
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

    /// What a text says, or nil; `end` is where the reading stopped. Lenient, a 30 February is 1 March.
    func read(_ said: String, _ cal: Calendar, _ locale: Locale, _ names: Names = [:], lenient: Bool = false, century: Date? = nil, base: Date? = nil, end: UnsafeMutablePointer<Int>? = nil) -> Date? {
        let l = locale.held, b = Array(said.utf8)
        var i = 0, c = DateComponents(), pm: Bool?, twelve = false, zone: TimeZone?, fraction = 0.0, yearIsShort = false, summer: Bool?

        func white(_ k: Int) -> Int { // how long the space there is
            if k < b.count { if b[k] == 32 || b[k] == 9 { return 1 }; if b[k] == 0xc2, k + 1 < b.count, b[k + 1] == 0xa0 { return 2 }; if b[k] == 0xe2, k + 2 < b.count, b[k + 1] == 0x80, b[k + 2] == 0xaf || b[k + 2] == 0x89 { return 3 } }
            return 0
        }
        func spaces() { while true { let n = white(i); if n == 0 { return }; i += n } }
        func number(_ most: Int = 18) -> Int? {
            let from = i
            var v = 0
            while i < b.count, i - from < most, b[i] >= 48, b[i] <= 57 { v = v * 10 + Int(b[i] - 48); i += 1 }
            return i > from ? v : nil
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

        for (at, piece) in pieces.enumerated() {
            guard case let .field(f, n) = piece else {
                guard case let .text(s) = piece else { continue }
                var u = Array(s.utf8)[...]
                while let x = u.first {
                    var k = 0
                    if x == 32 || x == 9 { k = 1 } else if u.starts(with: [0xe2, 0x80, 0xaf]) || u.starts(with: [0xe2, 0x80, 0x89]) { k = 3 } else if u.starts(with: [0xc2, 0xa0]) { k = 2 }
                    if k > 0 { u = u.dropFirst(k); spaces(); continue }
                    // Space that the pattern doesn't have is let by before what it does.
                    if i < b.count, b[i] != x { let was = i; spaces(); if i >= b.count || b[i] != x { i = was } }
                    guard i < b.count, b[i] == x else { if lenient, x == 46 || x == 44 { u = u.dropFirst(); continue }; end?.pointee = i; return nil }
                    i += 1; u = u.dropFirst()
                }
                continue
            }
            // Numbers that touch each other end where their width does.
            var most = 18
            if at + 1 < pieces.count, case let .field(g, k) = pieces[at + 1], DatePattern.isNumber(g, k) { most = n }
            if at > 0, case let .field(g, k) = pieces[at - 1], DatePattern.isNumber(g, k), DatePattern.isNumber(f, n) {} else { spaces() }
            let from = i
            var ok = true
            func take(_ range: ClosedRange<Int>, _ set: (Int) -> Void) { if let v = number(most), lenient || range.contains(v) { set(v) } else { ok = false } }
            switch f {
            case 121, 117, 89, 114:
                let minus = i < b.count && b[i] == 45
                if minus { i += 1 }
                let k = i
                guard var v = number(most) else { ok = false; break }
                if n == 2 || n == 1 && false, i - k == 2, f == 121 { yearIsShort = true } else if minus { v = -v }
                if f == 89 { c.yearForWeekOfYear = v } else { c.year = v }
            case 77, 76:
                if n <= 2 { take(1...12) { c.month = $0 } } else if let k = named([list("Mw"), list("Ma"), list("Lw"), list("La")]) { c.month = k + 1 } else if lenient { take(1...12) { c.month = $0 } } else { ok = false }
            case 100: take(1...31) { c.day = $0 }
            case 68: take(1...366) { c.dayOfYear = $0 }
            case 104, 75: take(0...12) { c.hour = $0 % 12; twelve = true }
            case 72: take(0...24) { c.hour = $0 }
            case 107: take(0...24) { c.hour = $0 % 24 }
            case 109: take(0...59) { c.minute = $0 }
            case 115: take(0...59) { c.second = $0 }
            case 83:
                let k = i
                guard let v = number(min(most, 9)) else { ok = false; break }
                fraction = Double(v)
                for _ in k..<i { fraction /= 10 }
                fraction = (fraction * 1000).rounded(.down) / 1000
                while i < b.count, b[i] >= 48, b[i] <= 57 { i += 1 }
            case 97, 98, 66: if let k = named([list("aa"), list("aw"), list("an")]) { pm = k == 1 } else { ok = false }
            case 69, 99, 101:
                if f != 69, n <= 2 { take(1...7) { c.weekday = ($0 - 1 + cal.firstWeekday - 1) % 7 + 1 } } else if let k = named([list("Ew"), list("Ea"), list("cw"), list("ca"), list("Es")]) { c.weekday = k + 1 } else { ok = false }
            case 71: if let k = named([list("Ga"), list("Gw"), list("Gn")]) { c.era = k } else { ok = false }
            case 81, 113: if n <= 2 { take(1...4) { c.quarter = $0 } } else if let k = named([list("Qw"), list("Qa"), list("qw"), list("qa")]) { c.quarter = k + 1 } else { ok = false }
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
                } else if zone == nil {
                    // A place, or how one is called for short.
                    while i < b.count, DatePattern.isLetter(b[i]) || b[i] == 47 || b[i] == 95 { i += 1 }
                    let s = String(decoding: b[was..<i], as: UTF8.self)
                    if f == 86, let t = TimeZone(identifier: s) { zone = t } else if let t = TimeZone(abbreviation: s.uppercased()) { zone = t; if s.uppercased().hasSuffix("DT") || s.uppercased().hasSuffix("ST") { summer = s.uppercased().hasSuffix("DT") } }
                    else {
                        i = was
                        guard let t = DatePattern.placed(&i, b, locale) else { ok = false; break }
                        (zone, summer) = t
                    }
                }
            default: ok = false
            }
            if !ok { end?.pointee = from; return nil }
        }
        end?.pointee = i
        if twelve || pm != nil, let h = c.hour { if let pm { c.hour = twelve ? h + (pm ? 12 : 0) : h } }
        var own = cal
        if let zone { own.timeZone = zone }
        if yearIsShort, let y = c.year {
            // Within a hundred years of a start, which for Apple is 1950.
            let start = century.map { own.component(.year, from: $0) } ?? 1950, k = start / 100 * 100 + y
            c.year = k < start ? k + 100 : k
        }
        let hasDay = c.year != nil || c.month != nil || c.day != nil || c.weekday != nil || c.dayOfYear != nil || c.weekOfYear != nil || c.yearForWeekOfYear != nil || c.quarter != nil
        let from = base ?? own.date(from: DateComponents(year: 2000, month: 1, day: 1))!, b0 = own.dateComponents([.year, .month, .day], from: from)
        if let q = c.quarter, c.month == nil { c.month = q * 3 - 2; c.quarter = nil }
        if c.yearForWeekOfYear == nil, c.year == nil { c.year = b0.year }
        if c.weekOfYear != nil || c.yearForWeekOfYear != nil {
            if c.month == nil, c.day == nil { if c.yearForWeekOfYear == nil { c.yearForWeekOfYear = c.year }; c.year = nil } else { c.weekOfYear = nil; c.yearForWeekOfYear = nil }
        } else if c.dayOfYear == nil {
            if c.month == nil { c.month = hasDay && base == nil ? 1 : b0.month }
            // A weekday next to a whole date says nothing new.
            if c.day != nil { c.weekday = nil } else if c.weekday == nil { c.day = hasDay && base == nil ? 1 : b0.day } else { c.weekOfMonth = c.weekOfMonth ?? 1 }
        }
        if !lenient, let m = c.month, let d = c.day, let y = c.year, d > cal.length(cal.identifier == .gregorian ? y : own.component(.year, from: from), m) { end?.pointee = 0; return nil }
        if !lenient, let h = c.hour, h == 24 { end?.pointee = 0; return nil }
        guard let d = own.date(from: c) else { return nil }
        if let summer, let zone { let z = zone.zone.at(d.seconds); if z.summer != summer { return d + fraction + (summer ? -3600 : 3600) } }
        return d + fraction
    }
    static func isLetter(_ c: UInt8) -> Bool { c >= 65 && c <= 90 || c >= 97 && c <= 122 }
    private static func isNumber(_ c: UInt8, _ n: Int) -> Bool {
        switch c {
        case 121, 100, 72, 104, 107, 75, 109, 115, 83, 68, 89, 117, 119, 87, 70: return true
        case 77, 76, 81, 113, 101, 99: return n <= 2
        default: return false
        }
    }
    /// `Pacific Standard Time`, which every place of that name would do for: the first one is taken.
    private static func placed(_ i: inout Int, _ b: [UInt8], _ locale: Locale) -> (TimeZone, Bool?)? {
        let rest = String(decoding: b[i...], as: UTF8.self)
        if rest.hasPrefix("Greenwich Mean Time") { i += 19; return (.gmt, nil) }
        if rest.hasPrefix("Coordinated Universal Time") { i += 26; return (.gmt, nil) }
        for line in LocaleTables.metas.split(separator: "\n") {
            let meta = line.prefix { $0 != "=" }
            guard let names = locale.held.find("z" + meta) else { continue }
            for (k, n) in names.enumerated() where !n.isEmpty && rest.hasPrefix(n) {
                guard let place = line.drop(while: { $0 != "=" }).dropFirst().split(separator: "|").first, let t = TimeZone(identifier: String(place)) else { continue }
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
        case 97: return name(10)
        case 98: return name(10, 1)
        case 66: return name(10, 3)
        case 72: return (11, numeric + 10 * step + n)
        case 107: return (11, numeric + 11 * step + n)
        case 104: return (11, numeric + n)
        case 75: return (11, numeric + step + n)
        case 109: return (12, numeric + n)
        case 115: return (13, numeric + n)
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
        var mask: Int { var m = 0; for f in 0..<fields where sorts[f] != 0 { m |= 1 << f }; return m }
    }
    private struct Known { let skeleton: Skeleton, pattern: [DatePattern.Piece], said: Bool }
    nonisolated(unsafe) private static var known: [ObjectIdentifier: [Known]] = [:]
    private var all: [Known] {
        if let k = PatternFinder.known[ObjectIdentifier(l)] { return k }
        var out: [Known] = [], had: [[Int]] = []
        func add(_ pattern: String, _ skeleton: String?) {
            let p = DatePattern(pattern).pieces, s = Skeleton(DatePattern(skeleton ?? pattern).pieces)
            if let i = had.firstIndex(of: s.sorts) { if skeleton != nil { out[i] = Known(skeleton: s, pattern: p, said: true) }; return }
            had.append(s.sorts); out.append(Known(skeleton: s, pattern: p, said: skeleton != nil))
        }
        for (s, p) in l.pairs("S") { add(p, s) }
        for p in l.list("D").prefix(8) { add(p, nil) }
        for p in ["G", "y", "Q", "M", "w", "W", "E", "d", "D", "F", "a", "H", "m", "s", "S", "v"] { add(p, nil) }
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
            if !exact && (f == 11 && !hourExact || f == 12 || f == 13) { width = n }
            else if k.said, asked != 99, asked != 101 {
                let own = k.skeleton.widths[f]
                if own == want.widths[f] || (s > 0) != (want.sorts[f] > 0) { width = n }
            }
            var letter = f != 11 && f != 3 && f != 6 && (f != 1 || asked == 89) ? asked : c
            if letter == 69, width < 3 { letter = 101 }
            if f == 11 { letter = asked }
            if f == 10 { return [.field(c, asked == 97 && want.assumed ? n : max(width, 1))] }
            var out: [DatePattern.Piece] = [.field(letter, width)]
            if f == 13, fraction > 0 { out += [.text(l.symbols[0]), .field(83, fraction)] }
            return out
        }
    }
    var hourExact = false
    private static let names = [0, 1, 2, 3, 4, -1, 5, -1, -1, 6, -1, 7, 8, 9, -1, 10]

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
            let form = name >= 0 && name < items.count ? items[name] : "{0} {1}"
            out = PatternFinder.filled(form, [out, extra, [.text(name >= 0 && name + 11 < items.count ? items[name + 11] : "")]])
        }
        return out
    }
    private static func filled(_ form: String, _ parts: [[DatePattern.Piece]]) -> [DatePattern.Piece] {
        var out: [DatePattern.Piece] = [], text: [UInt8] = [], b = Array(form.utf8)[...], quoted = false
        func add(_ s: String) { if case let .text(t)? = out.last { out[out.count - 1] = .text(t + s) } else { out.append(.text(s)) } }
        while let c = b.popFirst() {
            if c == 39 { if b.first == 39 { text.append(39); b.removeFirst() } else { quoted.toggle() }; continue }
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
        var bare = false, pieces: [DatePattern.Piece] = []
        for p in DatePattern(said).pieces {
            guard case let .field(c, n) = p else { continue }
            switch c {
            case 106: pieces.append(.field(hour, n % 2 == 1 ? 1 : 2)); if hour == 104 || hour == 75 { pieces.append(.field(97, n <= 2 ? 1 : n <= 4 ? 4 : 5)) }
            case 67: pieces.append(.field(hour, n % 2 == 1 ? 1 : 2))
            case 74: pieces.append(.field(hour, n)); bare = true
            case 108: pieces.append(.field(c, n))
            default: pieces.append(p)
            }
        }
        let want = Skeleton(pieces), date = appended(want, want.mask & 0x3ff), whole = nearest(want, -1)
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
            case let .text(s):
                let q = s.replacingOccurrences(of: "'", with: "''")
                guard s.utf8.contains(where: DatePattern.isLetter) else { return q }
                // Only from the first letter to the last is it put between quotes.
                let u = Array(q.utf8), a = u.firstIndex(where: DatePattern.isLetter)!, b = u.lastIndex(where: DatePattern.isLetter)!
                return String(decoding: u[..<a], as: UTF8.self) + "'" + String(decoding: u[a...b], as: UTF8.self) + "'" + String(decoding: u[(b + 1)...], as: UTF8.self)
            }
        }.joined()
    }
}
extension LocaleData {
    var hourLetter: UInt8 { switch cycle { case .oneToTwelve: return 104; case .zeroToEleven: return 75; case .oneToTwentyFour: return 107; default: return 72 } }
    /// The pattern of a skeleton, found once.
    func pattern(_ skeleton: String, exact: Bool = false) -> String {
        let k = (exact ? "=" : "~") + skeleton
        if let p = formats[k] { return p }
        var f = PatternFinder(l: self, hour: hourLetter)
        (f.exact, f.hourExact) = (exact, true)
        let p = PatternFinder.text(f.pattern(skeleton))
        formats[k] = p
        return p
    }
    /// `date` and `time`: 0 none, 1 short, 2 medium, 3 long, 4 full.
    func styled(date: Int, time: Int) -> String {
        let k = "#\(date)\(time)"
        if let p = formats[k] { return p }
        let all = list("D"), t = time == 0 ? nil : clock(all[4 - time]), d = date == 0 ? nil : all[8 - date]
        var out = d ?? t ?? ""
        if let d, let t { out = PatternFinder.text(PatternFinder.joined(self, date: DatePattern(d).pieces, time: DatePattern(t).pieces, width: 4 - date, at: true)) }
        formats[k] = out
        return out
    }
    /// A time as the language writes it, by the hours that the place or the user has.
    private func clock(_ p: String) -> String {
        let own = DatePattern(p).pieces, want = hourLetter
        guard let i = own.firstIndex(where: { if case let .field(c, _) = $0 { return c == 72 || c == 104 || c == 75 || c == 107 }; return false }), case let .field(c, n) = own[i] else { return p }
        if c == want { return p }
        let twelve = want == 104 || want == 75
        if (c == 104 || c == 75) == twelve { var o = own; o[i] = .field(want, n); return PatternFinder.text(o) }
        var s = twelve ? "hm" : "Hm"
        for piece in own { if case let .field(f, k) = piece { if f == 115 { s += "s" } else if f == 122 || f == 118 { s += String(repeating: f == 122 ? "z" : "v", count: k) } } }
        return pattern(s)
    }
}
