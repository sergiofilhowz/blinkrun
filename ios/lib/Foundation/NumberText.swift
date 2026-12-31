// Numbers as text, in the ways of a language: what NumberFormatter and the number styles share.

enum Rounding: Sendable { case ceiling, floor, down, up, halfEven, halfDown, halfUp
    init(_ r: FloatingPointRoundingRule) {
        switch r {
        case .up: self = .ceiling
        case .down: self = .floor
        case .towardZero: self = .down
        case .awayFromZero: self = .up
        case .toNearestOrAwayFromZero: self = .halfUp
        default: self = .halfEven
        }
    }
}

/// A number as its decimal digits (0 to 9), of which `point` come before the point. What is nothing has none.
struct NumberDigits {
    enum Kind { case finite, infinite, nan }
    var minus = false, digits: [UInt8] = [], point = 0, kind = Kind.finite

    init<T: BinaryInteger>(_ v: T) {
        minus = v < 0
        if v.bitWidth <= 64 { var m = UInt64(v.magnitude); while m > 0 { digits.append(UInt8(m % 10)); m /= 10 }; digits.reverse() } else { digits = String(v.magnitude).utf8.map { $0 - 48 } }
        point = digits.count
        trim()
    }
    init(_ v: Double) { self.init(text: v.description, v.sign == .minus, v.isNaN, v.isInfinite) }
    /// Rounded to so many places by all of its digits and not by the few that tell it apart.
    init(fixed v: Double, _ places: Int) { self.init(text: String(format: "%.\(places)f", v), v < 0, v.isNaN, v.isInfinite) }
    init(_ v: Float) { self.init(text: v.description, v.sign == .minus, v.isNaN, v.isInfinite) }
    init(_ v: Decimal) {
        minus = v.minus
        if v.isNaN { kind = .nan; return }
        let (d, p) = v.digits
        digits = d.map { $0 - 48 }; point = p
        trim()
    }
    init(_ n: NSNumber) {
        if n.isDecimal { self.init(n.decimalValue) } else if n.kind == 102 { self.init(n.floatValue) } else if n.isReal { self.init(n.doubleValue) } else if n.hasSign { self.init(n.int64Value) } else { self.init(n.uint64Value) }
    }
    /// From how Swift writes a real number, which is with the fewest digits that say which it is.
    private init(text: String, _ minus: Bool, _ nan: Bool, _ infinite: Bool) {
        self.minus = minus && !nan
        if nan || infinite { kind = nan ? .nan : .infinite; return }
        var seen = false, e = 0, eMinus = false, inE = false
        for c in text.utf8 {
            switch c {
            case 48...57 where inE: e = e * 10 + Int(c - 48)
            case 48...57: digits.append(c - 48); if !seen { point += 1 }
            case 46: seen = true
            case 101: inE = true
            case 45 where inE: eMinus = true
            default: break
            }
        }
        point += eMinus ? -e : e
        trim()
    }
    private mutating func trim() {
        while digits.last == 0 { digits.removeLast() }
        let zeros = digits.prefix { $0 == 0 }.count
        if zeros > 0 { digits.removeFirst(zeros); point -= zeros }
        if digits.isEmpty { point = 0 }
    }
    var isZero: Bool { digits.isEmpty && kind == .finite }
    var decimal: Decimal { var m: UInt128 = 0; for d in digits.prefix(38) { m = m * 10 + UInt128(d) }; return Decimal(m, point - min(digits.count, 38), minus) }
    var fraction: Int { max(0, digits.count - point) }

    /// Keeps `n` digits after the point; below zero, that many before it are made nothing.
    mutating func round(fraction n: Int, _ how: Rounding) { round(keep: point + n, how) }
    mutating func round(keep: Int, _ how: Rounding) {
        guard kind == .finite, keep < digits.count else { return }
        let next = keep >= 0 ? digits[keep] : 0, more = keep >= 0 ? digits[(keep + 1)...].contains { $0 != 0 } : true
        let up: Bool
        switch how {
        case .ceiling: up = !minus
        case .floor: up = minus
        case .down: up = false
        case .up: up = true
        case .halfUp: up = next >= 5
        case .halfDown: up = next > 5 || next == 5 && more
        case .halfEven: up = next > 5 || next == 5 && (more || keep > 0 && digits[keep - 1] % 2 == 1)
        }
        if keep <= 0 { digits = up ? [1] : []; point = up ? point - keep + 1 : 0; if up { point = point - 0 }; return }
        digits.removeLast(digits.count - keep)
        if up {
            var i = keep - 1
            while i >= 0 { if digits[i] == 9 { digits[i] = 0; i -= 1 } else { digits[i] += 1; break } }
            if i < 0 { digits.insert(1, at: 0); point += 1 }
        }
        trim()
    }
    /// To the nearest number that `step` goes into.
    mutating func round(step: Decimal, _ how: Rounding) {
        guard kind == .finite, step != 0 else { return }
        var times = NumberDigits(decimal / step)
        times.round(fraction: 0, how)
        let was = minus
        self = NumberDigits(times.decimal * step)
        minus = was
    }
    mutating func scale(_ by: Decimal) { if kind == .finite, by != 1 { let m = minus; if by == 100 { if !digits.isEmpty { point += 2 } } else { self = NumberDigits(decimal * by); if digits.isEmpty { minus = m } } } }
}

/// What a pattern such as `#,##0.00;(#)` says. In what goes before and after, `¤`, `%`, `-` and `+` still stand for the language's.
struct NumberPattern {
    var prefix = "", suffix = "", minusPrefix: String?, minusSuffix: String?
    var whole = 1, least = 0, most = 0, first = 0, second = 0, significant: (Int, Int)?, exponent: Int?, plusExponent = false, step: Decimal?, point = false

    init(_ said: String) {
        var parts = [[Character]](), part: [Character] = [], quoted = false
        for c in said { if c == "'" { quoted.toggle() }; if c == ";", !quoted { parts.append(part); part = [] } else { part.append(c) } }
        parts.append(part)
        func split(_ p: [Character]) -> (String, String, ArraySlice<Character>) {
            var before = "", after = "", i = 0, quoted = false
            func plain(_ out: inout String) { let c = p[i]; if c == "'" { if i + 1 < p.count, p[i + 1] == "'" { out.append("'"); i += 1 } else { quoted.toggle() } } else { out.append(c) }; i += 1 }
            func isBody(_ c: Character) -> Bool { "#0123456789@,.".contains(c) }
            while i < p.count, quoted || !isBody(p[i]) { plain(&before) }
            let from = i
            while i < p.count, isBody(p[i]) || p[i] == "E" && i + 1 < p.count && "0+".contains(p[i + 1]) || p[i] == "+" && i > from && p[i - 1] == "E" { i += 1 }
            let body = p[from..<i]
            while i < p.count { plain(&after) }
            return (before, after, body)
        }
        let b = split(parts[0])
        (prefix, suffix) = (b.0, b.1)
        var ints = 0, zeros = 0, fz = 0, fh = 0, at = 0, hash = 0, dot = false, sinceComma: Int?, before: Int?, digits = "", inE = false, e = 0
        for c in b.2 {
            if inE { if c == "0" { e += 1 } else if c == "+" { plusExponent = true }; continue }
            switch c {
            case ",": before = sinceComma; sinceComma = 0
            case ".": dot = true
            case "E": inE = true
            case "@": at += 1; sinceComma = sinceComma.map { $0 + 1 }
            default:
                if dot { if c == "#" { fh += 1 } else { fz += 1; digits.append(c) } } else {
                    ints += 1; sinceComma = sinceComma.map { $0 + 1 }
                    if c == "#" { hash += at > 0 ? 1 : 0 } else { zeros += 1; digits.append(c) }
                }
            }
            if c == ".", !digits.isEmpty { digits.append(".") }
        }
        (whole, least, most, point) = (zeros, fz, fz + fh, dot && fz + fh == 0)
        if at > 0 { significant = (at, at + hash) }
        first = sinceComma ?? 0; second = before ?? first
        if inE { exponent = e; if zeros == 0 { whole = 1 } }
        if digits.contains(where: { $0 >= "1" && $0 <= "9" }) { step = Decimal(string: digits) }
        if parts.count > 1 { let s = split(parts[1]); (minusPrefix, minusSuffix) = (s.0, s.1) }
    }
}

struct NumberLayout {
    var least = 1, mostWhole: Int?, fraction = 0, first = 0, second = 0, leastGrouped = 1, group = "", point = ".", always = false

    func put(_ n: NumberDigits, _ out: inout [UInt8]) {
        var from = 0, whole = max(n.point, 0)
        if let mostWhole, whole > mostWhole { from = whole - mostWhole; whole = mostWhole }
        let width = max(whole, least), grouped = first > 0 && width >= first + leastGrouped
        for i in 0..<width {
            let left = width - i, at = from + i - (width - whole)
            if grouped, i > 0, left >= first, left == first || (left - first) % max(second, 1) == 0 { out += group.utf8 }
            out.append(48 + (at >= from && at < n.digits.count && n.point > 0 ? n.digits[at] : 0))
        }
        let after = max(n.digits.isEmpty ? 0 : n.digits.count - n.point, fraction)
        guard after > 0 else { if always { out += point.utf8 }; return }
        out += point.utf8
        for i in 0..<after { let at = n.point + i; out.append(48 + (at >= 0 && at < n.digits.count ? n.digits[at] : 0)) }
    }
}

extension LocaleData {
    var fractions: (String) -> Int { { code in
        switch code {
        case "JPY", "KRW", "VND", "CLP", "ISK", "PYG", "UGX", "XAF", "XOF", "XPF", "KMF", "GNF", "RWF", "DJF", "BIF", "VUV", "UYI", "IQD", "IRR", "LBP", "MMK", "SOS", "SYP", "YER", "ALL", "AFN", "LAK", "MGA", "KPW", "SLL": return 0
        case "BHD", "JOD", "KWD", "OMR", "TND", "LYD": return 3
        case "CLF", "UYW": return 4
        default: return 2
        }
    } }
    /// Puts what a pattern says around a number, with a space where letters would touch it.
    func around(_ prefix: String, _ suffix: String, _ number: [UInt8], money: String = "", percent: String? = nil, minus: String? = nil, plus: String? = nil) -> String {
        guard !prefix.isEmpty || !suffix.isEmpty else { return String(decoding: number, as: UTF8.self) }
        func put(_ s: String, before: Bool) -> String {
            var out = ""
            for c in s {
                switch c {
                case "¤":
                    let touches = before ? s.last == "¤" : s.first == "¤"
                    // A sign such as $ or € needs none; a letter does.
                    let edge = (before ? money.unicodeScalars.last : money.unicodeScalars.first).map { CharacterSet.symbols.contains($0) || CharacterSet.whitespaces.contains($0) } ?? true
                    out += !before && touches && !edge ? "\u{a0}" + money : before && touches && !edge ? money + "\u{a0}" : money
                case "%": out += percent ?? symbols[2]
                case "-": out += minus ?? symbols[4]
                case "+": out += plus ?? symbols[3]
                default: out.append(c)
                }
            }
            return out
        }
        return put(prefix, before: true) + String(decoding: number, as: UTF8.self) + put(suffix, before: false)
    }
}

/// Reads a number as a language writes it: what it is, and how many bytes were it.
enum NumberReader {
    static func read(_ b: [UInt8], from start: Int, _ symbols: [String], group: String?, point: String?, exponent: Bool = true) -> (Decimal, real: Double?, end: Int)? {
        func has(_ s: String, _ i: Int) -> Int { let u = s.utf8; return !u.isEmpty && i + u.count <= b.count && b[i..<i + u.count].elementsEqual(u) ? u.count : 0 }
        func isSpace(_ s: String) -> Bool { s == "\u{a0}" || s == "\u{202f}" }
        var i = start, digits: [UInt8] = [], seen = false, any = false
        while i < b.count {
            let c = b[i]
            if c >= 48, c <= 57 { digits.append(c); any = true; i += 1; continue }
            if !seen, let point, case let n = has(point, i), n > 0 { seen = true; digits.append(46); i += n; continue }
            if !seen, any, let group {
                var n = has(group, i)
                if n == 0, isSpace(group) { n = max(has(" ", i), has("\u{a0}", i), has("\u{202f}", i)) }
                if n > 0, i + n < b.count, b[i + n] >= 48, b[i + n] <= 57 { i += n; continue }
            }
            break
        }
        guard any else { return nil }
        if exponent, i < b.count, b[i] == 69 || b[i] == 101 {
            var j = i + 1, e: [UInt8] = [101]
            if j < b.count, b[j] == 45 || b[j] == 43 { e.append(b[j]); j += 1 }
            let k = j
            while j < b.count, b[j] >= 48, b[j] <= 57 { e.append(b[j]); j += 1 }
            if j > k { digits += e; i = j }
        }
        let text = String(decoding: digits.first == 46 ? [48] + digits : digits, as: UTF8.self)
        return (Decimal(string: text) ?? .nan, Double(text.hasSuffix(".") ? String(text.dropLast()) : text), i)
    }
}
