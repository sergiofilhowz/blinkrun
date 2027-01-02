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
    init(_ v: Decimal) {
        minus = v.minus
        if v.isNaN { kind = .nan; return }
        let (d, p) = v.digits
        digits = d.map { $0 - 48 }; point = p
        trim()
    }
    init(_ n: NSNumber) {
        if n.isDecimal { self.init(n.decimalValue) } else if n.isReal {
            self.init(n.doubleValue)
            // Of a whole `Float` that isn't too big, seven digits are kept, and all of any other one.
            if n.kind == 102, n.doubleValue.rounded() == n.doubleValue, abs(n.doubleValue) < 0x1p55 { round(keep: 7, .halfEven) }
        } else if n.hasSign { self.init(n.int64Value) } else { self.init(n.uint64Value) }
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
    var whole = 1, wholeMost = 0, least = 0, most = 0, first = 0, second = 0, significant: (Int, Int)?, exponent: Int?, plusExponent = false, step: Decimal?, point = false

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
        if inE { exponent = e; wholeMost = ints; if zeros == 0 { whole = 1 } }
        if digits.contains(where: { $0 >= "1" && $0 <= "9" }) { step = Decimal(string: digits) }
        if parts.count > 1 { let s = split(parts[1]); (minusPrefix, minusSuffix) = (s.0, s.1) }
    }
}

struct NumberLayout {
    var least = 1, mostWhole: Int?, fraction = 0, first = 0, second = 0, leastGrouped = 1, group = "", point = ".", always = false
    /// How the language writes 0 to 9, when it has digits of its own.
    var digits: [[UInt8]]?

    func put(_ n: NumberDigits, _ out: inout [UInt8]) {
        var from = 0, whole = max(n.point, 0)
        if let mostWhole, whole > mostWhole {
            from = whole - mostWhole; whole = mostWhole
            while whole > 0, from >= n.digits.count || n.digits[from] == 0 { from += 1; whole -= 1 }
        }
        let width = max(whole, least), grouped = first > 0 && width >= first + leastGrouped
        for i in 0..<width {
            let left = width - i, at = from + i - (width - whole)
            if grouped, i > 0, left >= first, left == first || (left - first) % max(second, 1) == 0 { out += group.utf8 }
            digit(at >= from && at < n.digits.count && n.point > 0 ? n.digits[at] : 0, &out)
        }
        let after = max(n.digits.isEmpty ? 0 : n.digits.count - n.point, fraction)
        guard after > 0 else { if always { out += point.utf8 }; return }
        out += point.utf8
        for i in 0..<after { let at = n.point + i; digit(at >= 0 && at < n.digits.count ? n.digits[at] : 0, &out) }
    }
    private func digit(_ d: UInt8, _ out: inout [UInt8]) { if let digits { out += digits[Int(d)] } else { out.append(48 + d) } }
}

/// What a whole number needs to be written as a language does, at hand: texts are full of them.
final class WholeNumbers {
    let first: Int, second: Int, leastGrouped: Int, group: [UInt8], minus: [UInt8], plus: [UInt8], digits: [[UInt8]]?
    init(_ l: LocaleData) {
        let s = l.symbols, p = NumberPattern(s[9])
        (first, second, leastGrouped, digits) = (p.first, max(p.second, 1), Int(s[8]) ?? 1, l.digits)
        (group, minus, plus) = (Array(s[1].utf8), Array(s[4].utf8), Array(s[3].utf8))
    }
    func put(_ v: UInt64, least: Int = 1, _ out: inout [UInt8]) {
        // Sixteen digits lie in a word, the last one lowest.
        var low: UInt64 = 0, high: UInt64 = 0, n = 0, left = v
        while left > 0 { let d = left % 10; if n < 16 { low |= d << UInt64(4 * n) } else { high |= d << UInt64(4 * (n - 16)) }; left /= 10; n += 1 }
        n = max(n, least)
        let grouped = first > 0 && n >= first + leastGrouped
        var i = n
        while i > 0 {
            if grouped, i < n, i >= first, i == first || (i - first) % second == 0 { out += group }
            i -= 1
            let d = i < 16 ? low >> UInt64(4 * i) & 15 : i < 32 ? high >> UInt64(4 * (i - 16)) & 15 : 0
            if let digits { out += digits[Int(d)] } else { out.append(48 + UInt8(truncatingIfNeeded: d)) }
        }
    }
}

extension LocaleData {
    /// How many digits an amount of a currency has after the point.
    func fractions(_ code: String) -> Int { LocaleText.world("places", code).flatMap { Int($0.prefix { $0 != "," }) } ?? 2 }
    /// Puts what a pattern says around a number, with a space where letters would touch it.
    func around(_ prefix: String, _ suffix: String, _ number: [UInt8], money: String = "", percent: String? = nil, minus: String? = nil, plus: String? = nil, touching: Bool = true) -> String {
        guard !prefix.isEmpty || !suffix.isEmpty else { return String(decoding: number, as: UTF8.self) }
        func put(_ s: String, before: Bool) -> String {
            var out = ""
            for c in s {
                switch c {
                case "¤":
                    let touches = touching && tight == nil && (before ? s.last == "¤" : s.first == "¤")
                    // A sign such as $ or € needs none; a letter does, but in Indonesia only a capital one: Rp7 and RM 7.
                    let edge = language == "id" && !(money.unicodeScalars.last?.properties.isUppercase ?? true) || (before ? money.unicodeScalars.last : money.unicodeScalars.first).map { CharacterSet.symbols.contains($0) || CharacterSet.whitespaces.contains($0) && $0 != "\u{200B}" || $0 == "\u{20C1}" } ?? true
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

/// Reads a number as a language writes it. What is lenient takes signs, money and spaces where they aren't, and groups of any size but one.
struct NumberReader {
    enum Value {
        case digits(String), infinite, nan
        var isZero: Bool { if case .digits(let d) = self { return d.utf8.prefix { $0 | 32 != 101 }.allSatisfy { $0 == 48 || $0 == 46 || $0 == 45 } }; return false }
    }
    var point = ".", group = ",", first = 3, second = 3, lenient = false
    var minus = "-", plus = "+", percent = "%", exponent = "E", infinity = "∞", nan = "NaN"
    /// What stands for the money, of which the longest that fits goes; and what goes around a number, in a pattern's signs.
    var money: [String] = [], before = "", after = "", minusBefore = "-", minusAfter = ""
    private var text: [Unicode.Scalar] = []

    private static let commas: Set<Unicode.Scalar> = [",", "،", "٫", "、", "︐", "︑", "﹐", "﹑", "，", "､"], periods: Set<Unicode.Scalar> = [".", "․", "。", "︒", "﹒", "．", "｡"]
    private static func isSpace(_ c: Unicode.Scalar) -> Bool { switch c.value { case 32, 0xa0, 0x2000...0x200a, 0x202f, 0x205f, 0x3000: return true; default: return false } }
    private static func isMinus(_ c: Unicode.Scalar) -> Bool { switch c.value { case 0x2d, 0x2212, 0x207b, 0x208b, 0x2796, 0xfe63, 0xff0d: return true; default: return false } }
    private static func isPlus(_ c: Unicode.Scalar) -> Bool { switch c.value { case 0x2b, 0x207a, 0x208a, 0x2795, 0xfb29, 0xfe62, 0xff0b: return true; default: return false } }

    init() {}
    init(_ s: [String]) { (point, group, percent, plus, minus, exponent, infinity, nan) = (s[0], s[1], s[2], s[3], s[4], s[5], s[6], s[7]) }

    private func has(_ s: String, _ i: Int, anyCase: Bool = false) -> Int {
        var n = 0
        for c in s.unicodeScalars {
            guard i + n < text.count else { return 0 }
            let d = text[i + n]
            guard c == d || anyCase && c.isASCII && d.isASCII && c.value | 32 == d.value | 32 && c.properties.isAlphabetic else { return 0 }
            n += 1
        }
        return n
    }
    private func cash(_ i: Int) -> Int { var best = 0; for m in money { best = max(best, has(m, i, anyCase: true)) }; return best }
    private func digit(_ i: Int) -> Int? {
        let c = text[i]
        if c.value >= 48, c.value <= 57 { return Int(c.value - 48) }
        return c.isASCII || c.properties.numericType != .decimal ? nil : Int(c.properties.numericValue ?? 0)
    }

    /// The value, whether it is below nothing, and how many of its scalars were read.
    mutating func read(_ s: String) -> (value: Value, minus: Bool, end: Int, count: Int)? {
        text = Array(s.unicodeScalars)
        var i = 0
        while i < text.count, NumberReader.isSpace(text[i]) { i += 1 }
        guard i < text.count else { return nil }
        for (b, a, m) in [(minusBefore, minusAfter, true), (before, after, false)] {
            if m, !b.contains("("), lenient { continue }
            if let j = affix(b, i), !(lenient && j < text.count && NumberReader.isSpace(text[j])), let (v, k) = number(j), let e = affix(a, k) { return (v, m, e, text.count) }
        }
        guard lenient else { return nil }
        var isMinus = false, signed = false, paid = false, parted = false
        while i < text.count {
            if NumberReader.isSpace(text[i]) { i += 1; continue }
            if !signed, NumberReader.isMinus(text[i]) || has(minus, i) > 0 { signed = true; isMinus = true; i += max(1, has(minus, i)); continue }
            if !signed, NumberReader.isPlus(text[i]) || has(plus, i) > 0 { signed = true; i += max(1, has(plus, i)); continue }
            if !paid, case let n = cash(i), n > 0 { paid = true; i += n; continue }
            if !parted, wants("%"), case let n = max(has(percent, i), has("%", i)), n > 0 { parted = true; i += n; continue }
            if case let n = own(before, i), n > 0 { i += n; continue }
            break
        }
        guard case let (v, k)? = number(i) else { return nil }
        var end = k, at = k
        while at < text.count {
            if NumberReader.isSpace(text[at]) { at += 1; continue }
            var n = paid ? 0 : cash(at)
            if n > 0 { paid = true } else if !parted, wants("%") { n = max(has(percent, at), has("%", at)); parted = n > 0 }
            if n == 0 { n = own(after, at) }
            if n == 0 { break }
            at += n; end = at
        }
        return (v, isMinus, end, text.count)
    }
    private func wants(_ c: Character) -> Bool { before.contains(c) || after.contains(c) }
    /// The letters of what goes around a number, with no regard to the spaces.
    private func own(_ s: String, _ i: Int) -> Int { let t = s.trimmingCharacters(in: .whitespaces); return t.isEmpty || t.contains("¤") || t.contains("%") ? 0 : has(t, i) }
    private func affix(_ s: String, _ from: Int) -> Int? {
        var i = from
        for c in s.unicodeScalars {
            switch c {
            case "¤": let n = cash(i); if n == 0, !money.contains("") { return nil }; i += n; if i < text.count, text[i] == "\u{a0}", !s.unicodeScalars.contains("\u{a0}") { i += 1 }
            case "\u{a0}" where s.contains("¤"): if i < text.count, text[i] == c { i += 1 }
            case "%": let n = max(has(percent, i), has("%", i)); if n == 0 { return nil }; i += n
            case "-": guard i < text.count, NumberReader.isMinus(text[i]) || has(minus, i) > 0 else { return nil }; i += max(1, has(minus, i))
            case "+": guard i < text.count, NumberReader.isPlus(text[i]) || has(plus, i) > 0 else { return nil }; i += max(1, has(plus, i))
            default: guard i < text.count, text[i] == c else { return nil }; i += 1
            }
        }
        return i
    }

    /// ICU's way of telling groups from what follows: a group that can't be gives back what was read as it.
    private func number(_ start: Int) -> (Value, Int)? {
        if case let n = has(nan, start, anyCase: true), n > 0 { return (.nan, start + n) }
        if case let n = has(infinity, start), n > 0 { return (.infinite, start + n) }
        func same(_ s: String) -> Set<Unicode.Scalar>? { guard let c = s.unicodeScalars.first, s.unicodeScalars.count == 1 else { return nil }; return NumberReader.commas.contains(c) ? NumberReader.commas : NumberReader.periods.contains(c) ? NumberReader.periods : [c] }
        let points = same(point) ?? [], groups = same(group) ?? []
        func isGroup(_ c: Unicode.Scalar) -> Bool {
            func isOther(_ c: Unicode.Scalar) -> Bool { NumberReader.isSpace(c) || c == "'" || c == "’" || c == "‘" || c == "٬" }
            return groups.contains(c) || isOther(c) && (lenient || groups.first.map(isOther) ?? false) || lenient && (NumberReader.commas.contains(c) || NumberReader.periods.contains(c))
        }
        func isValid(_ kind: Int, _ n: Int, _ last: Bool) -> Bool {
            if lenient { return kind != 1 || n != 1 }
            switch kind { case 0: return last || n != 0 && n <= max(second, 1); case 1: return n == (last ? first : second); default: return true }
        }
        var i = start, digits: [UInt8] = [], any = false, places = 0, seenPoint: String?, seenGroup: String?
        // Where a group starts, what it comes after (0 nothing, 1 a group's sign, 2 the point) and how many digits it has.
        var now = (at: start, kind: 0, n: 0), was = (at: -1, kind: -1, n: -1), bad = false
        while i < text.count {
            if let d = digit(i) { any = true; digits.append(48 + UInt8(d)); now.n += 1; if seenPoint != nil { places += 1 }; i += 1; continue }
            var isPoint = false, grouped = false, wide = 1
            if seenPoint == nil, case let n = has(point, i), n > 0 { isPoint = true; seenPoint = point; wide = n }
            if let g = seenGroup, case let n = has(g, i), n > 0 { grouped = true; wide = n }
            if first > 0, seenGroup == nil, seenPoint == nil, case let n = has(group, i), n > 0 { grouped = true; seenGroup = group; wide = n }
            if !grouped, seenPoint == nil, points.contains(text[i]) { isPoint = true; seenPoint = String(text[i]) }
            if first > 0, seenGroup == nil, seenPoint == nil, isGroup(text[i]) { grouped = true; seenGroup = String(text[i]) }
            guard isPoint || grouped, !(now.kind == 2 && grouped) else { break }
            if !isValid(was.kind, was.n, false) || isPoint && !isValid(now.kind, now.n, true) { if !(grouped && now.n == 0), !lenient { bad = true }; break }
            if !lenient, now.n == 0, now.kind == 1 { break }
            was = now
            if isPoint { was.kind = -1 }
            if now.n != 0 { now.at = i }
            now.kind = grouped ? 1 : 2; now.n = 0
            i += wide
        }
        if now.kind != 2, now.n == 0 { i = now.at; now = was; was = (-1, 0, 1) }
        let before = isValid(was.kind, was.n, false), last = isValid(now.kind, now.n, true)
        if lenient {
            var drop = 0
            if !before { i = was.at; drop = was.n + now.n } else if !last, was.kind != 0 || was.n != 0 { i = now.at; drop = now.n }
            if drop > 0 { digits.removeLast(min(drop, digits.count)); places = max(0, places - drop) }
        } else if now.kind != 2, !before || !last { bad = true }
        guard any, !bad else { return nil }
        if places > 0 || now.kind == 2 { digits.insert(46, at: digits.count - places) }
        if i < text.count, case let n = has(exponent, i, anyCase: true), n > 0 {
            var j = i + n, e: [UInt8] = [101]
            if j < text.count { if NumberReader.isMinus(text[j]) { e.append(45); j += 1 } else if NumberReader.isPlus(text[j]) { j += 1 } }
            let from = j
            while j < text.count, let d = digit(j) { e.append(48 + UInt8(d)); j += 1 }
            if j > from { digits += e; i = j }
        }
        return (.digits(String(decoding: digits, as: UTF8.self)), i)
    }
}
extension NumberReader.Value {
    /// Swift takes neither `.5` nor `5.` as a number.
    private static func whole(_ s: String) -> String {
        var b = Array(s.utf8)
        if b.first == 46 { b.insert(48, at: 0) }
        if let i = b.firstIndex(of: 46), i + 1 == b.count || b[i + 1] == 101 { b.remove(at: i) }
        return String(decoding: b, as: UTF8.self)
    }
    func double(_ minus: Bool) -> Double {
        let d: Double
        switch self { case .digits(let s): d = Double(Self.whole(s)) ?? .nan; case .infinite: d = .infinity; case .nan: return .nan }
        return minus ? -d : d
    }
    func decimal(_ minus: Bool) -> Decimal? { if case .digits(let s) = self, var d = Decimal(string: Self.whole(s)) { if minus { d.negate() }; return d }; return nil }
    var hasPoint: Bool { if case .digits(let s) = self { return s.utf8.contains(46) }; return false }
}
