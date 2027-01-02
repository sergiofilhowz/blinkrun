// `String(format:)`, with C's rules and Objective-C's %@.

extension String {
    public init(format: String, _ args: any CVarArg...) { self = Formatted.text(format, args, nil) }
    public init(format: String, arguments: [any CVarArg]) { self = Formatted.text(format, arguments, nil) }
    public init(format: String, locale: Locale?, _ args: any CVarArg...) { self = Formatted.text(format, args, locale) }
    public init(format: String, locale: Locale?, arguments: [any CVarArg]) { self = Formatted.text(format, arguments, locale) }
    public static func localizedStringWithFormat(_ format: String, _ args: any CVarArg...) -> String { Formatted.text(format, args, .current) }
}
extension NSString {
    public class func localizedStringWithFormat(_ format: NSString, _ args: any CVarArg...) -> Self { self.init(string: Formatted.text(format as String, args, .current)) }
}
// On an iPhone these go to `%@` as the objects that they bridge to.
extension String: @retroactive CVarArg { public var _cVarArgEncoding: [Int] { [] }; public var _varArg: (Int, UInt64) { lentWord(self) } }
extension NSObject: CVarArg { public var _cVarArgEncoding: [Int] { [] }; public var _varArg: (Int, UInt64) { lentWord(self) } }
extension Data: CVarArg { public var _cVarArgEncoding: [Int] { [] }; public var _varArg: (Int, UInt64) { lentWord(self) } }
extension Date: CVarArg { public var _cVarArgEncoding: [Int] { [] }; public var _varArg: (Int, UInt64) { lentWord(self) } }
extension URL: CVarArg { public var _cVarArgEncoding: [Int] { [] }; public var _varArg: (Int, UInt64) { lentWord(self) } }
extension UUID: CVarArg { public var _cVarArgEncoding: [Int] { [] }; public var _varArg: (Int, UInt64) { lentWord(self) } }
extension Decimal: CVarArg { public var _cVarArgEncoding: [Int] { [] }; public var _varArg: (Int, UInt64) { lentWord(self) } }
extension CGFloat: CVarArg { public var _cVarArgEncoding: [Int] { [] } }
extension Array: @retroactive CVarArg { public var _cVarArgEncoding: [Int] { [] }; public var _varArg: (Int, UInt64) { lentWord(self) } }
extension Dictionary: @retroactive CVarArg { public var _cVarArgEncoding: [Int] { [] }; public var _varArg: (Int, UInt64) { lentWord(self) } }
extension Set: @retroactive CVarArg { public var _cVarArgEncoding: [Int] { [] }; public var _varArg: (Int, UInt64) { lentWord(self) } }
private func lentWord(_ v: Any) -> (Int, UInt64) {
    guard let object = boxed(v) else { unready("\(type(of: v)) as an argument of C's") }
    _Lent.add(object)
    return (0, UInt64(UInt(bitPattern: Unmanaged.passUnretained(object).toOpaque())))
}
/// One of a `va_list`, of which only the format knows what it is
private struct Word: CVarArg { var bits: UInt64; var _varArg: (Int, UInt64) { (0, bits) }; var _cVarArgEncoding: [Int] { [Int(truncatingIfNeeded: bits)] } }

enum Formatted {
    struct Spec {
        var left = false, plus = false, space = false, alternate = false, zeros = false
        var width = 0, precision: Int?, size = 8
    }

    static func text(_ format: String, _ args: [any CVarArg], _ locale: Locale?, _ list: CVaListPointer? = nil) -> String {
        var format = format
        // Out of a table of rules
        if !Plurals.rules.isEmpty, let rule = Plurals.rules[format] {
            let words = list.flatMap { UnsafePointer<UInt64>(bitPattern: $0._address) }
            format = Plurals.open(format, rule, locale) { k in
                guard let v = words.map({ Word(bits: $0[k]) as any CVarArg }) ?? (k < args.count ? args[k] : nil) else { return 0 }
                return (v as? any BinaryFloatingPoint).map { Double($0) } ?? (v as? NSNumber)?.doubleValue ?? Double(whole(v, 8).signed)
            }
        }
        return format.withUTF8 { f in
            guard f.contains(37) else { return String(decoding: f, as: UTF8.self) }
            var out: [UInt8] = [], i = 0, next = 0, objects: [Range<Int>] = []
            out.reserveCapacity(f.count + args.count * 8)
            let n = f.count
            func number() -> Int? {
                guard i < n, f[i] >= 48, f[i] <= 57 else { return nil }
                var v = 0
                while i < n, f[i] >= 48, f[i] <= 57 { v = v * 10 + Int(f[i] - 48); i += 1 }
                return v
            }
            let words = list.flatMap { UnsafePointer<UInt64>(bitPattern: $0._address) }
            func arg(_ k: Int) -> (any CVarArg)? { words.map { Word(bits: $0[k]) } ?? (k < args.count ? args[k] : nil) }
            func take() -> (any CVarArg)? { defer { next += 1 }; return arg(next) }
            while i < n {
                if f[i] != 37 { let from = i; while i < n, f[i] != 37 { i += 1 }; out += f[from..<i]; continue }
                i += 1
                var s = Spec(), which: Int?
                // `%2$@` takes the second.
                let back = i
                if let k = number(), i < n, f[i] == 36, k > 0 { which = k - 1; i += 1 } else { i = back }
                flags: while i < n {
                    switch f[i] {
                    case 45: s.left = true
                    case 43: s.plus = true
                    case 32: s.space = true
                    case 35: s.alternate = true
                    case 48: s.zeros = true
                    default: break flags
                    }
                    i += 1
                }
                func star() -> Int { i += 1; let back = i; if let k = number(), i < n, f[i] == 36 { i += 1; return arg(k - 1).map { Int(whole($0, words == nil ? 8 : 4).signed) } ?? 0 }; i = back; return take().map { Int(whole($0, 8).signed) } ?? 0 }
                if i < n, f[i] == 42 { s.width = star(); if s.width < 0 { s.left = true; s.width = -s.width } } else { s.width = number() ?? 0 }
                if i < n, f[i] == 46 {
                    i += 1
                    if i < n, f[i] == 42 { let p = star(); s.precision = p < 0 ? nil : p } else { s.precision = number() ?? 0 }
                }
                s.size = 4
                size: while i < n {
                    switch f[i] {
                    case 104: s.size = s.size == 2 ? 1 : 2
                    case 108, 113, 106, 122, 116, 76: s.size = 8
                    default: break size
                    }
                    i += 1
                }
                guard i < n else { break }
                let c = f[i]
                i += 1
                // What asks for nothing takes nothing.
                guard c >= 64, "@dDiuUxXoOpcCsSfFeEgGaA".utf8.contains(c) else { out.append(c); continue }
                let given = which.map { arg($0) } ?? take()
                guard let given else { continue }
                switch c {
                // An object takes no width.
                case 64: let from = out.count; out += shown(given, locale).utf8; if locale != nil { objects.append(from..<out.count) }
                case 100, 105, 68: let v = whole(given, s.size); integer(v.signed.magnitude, v.signed < 0, 10, false, s, locale, &out)
                case 117, 85: integer(whole(given, s.size).unsigned, nil, 10, false, s, locale, &out)
                case 120: integer(whole(given, s.size).unsigned, nil, 16, false, s, nil, &out)
                case 88: integer(whole(given, s.size).unsigned, nil, 16, true, s, nil, &out)
                case 111, 79: integer(whole(given, s.size).unsigned, nil, 8, false, s, nil, &out)
                case 112: s.alternate = true; integer(pointer(given), nil, 16, false, s, nil, &out)
                case 99: let v = UInt8(truncatingIfNeeded: whole(given, 4).unsigned); pad(v == 0 ? [] : Array(String(Character(Unicode.Scalar(v))).utf8), s, &out)
                case 67: pad(Array(String(Character(Unicode.Scalar(UInt32(truncatingIfNeeded: whole(given, 4).unsigned)) ?? "\u{FFFD}")).utf8), s, &out)
                case 102, 70, 101, 69, 103, 71, 97, 65: real(double(given), c, s, locale, &out)
                case 115, 83:
                    var bytes: [UInt8] = []
                    let at = UInt(pointer(given))
                    if at == 0 { bytes = Array("(null)".utf8.prefix(s.precision ?? 6)) }
                    else if c == 115, let p = UnsafePointer<UInt8>(bitPattern: at) { var k = 0; while p[k] != 0, k < s.precision ?? .max { bytes.append(p[k]); k += 1 } }
                    else if let p = UnsafePointer<UInt16>(bitPattern: at) { var u: [UInt16] = [], k = 0; while p[k] != 0, k < s.precision ?? .max { u.append(p[k]); k += 1 }; bytes = Array(String(decoding: u, as: UTF16.self).utf8) }
                    s.precision = nil
                    pad(bytes, s, &out)
                default: out.append(c)
                }
            }
            // In the words of a place, what goes the other way than they do is kept apart from them.
            if !objects.isEmpty, out.contains(where: { $0 >= 0xD6 }) {
                let apart = Apart([String(decoding: out, as: UTF8.self)])
                if apart != .nothing { for r in objects.reversed() { out.replaceSubrange(r, with: apart.holds(String(decoding: out[r], as: UTF8.self)).utf8) } }
            }
            return String(decoding: out, as: UTF8.self)
        }
    }

    static func shown(_ v: Any, _ locale: Locale?) -> String {
        if let s = v as? String { return s }
        if let w = v as? Word { return UnsafeRawPointer(bitPattern: UInt(w.bits)).map { shown(Unmanaged<NSObject>.fromOpaque($0).takeUnretainedValue(), locale) } ?? "(null)" }
        if let n = v as? NSNumber { return n.description(withLocale: locale) }
        return boxed(v)?.description ?? "\(v)"
    }
    private static func whole(_ v: any CVarArg, _ size: Int) -> (signed: Int64, unsigned: UInt64) {
        let raw: Int64
        switch v {
        case let v as Word: raw = Int64(bitPattern: v.bits)
        case let v as Int: raw = Int64(v)
        case let v as Int32: raw = Int64(v)
        case let v as Int64: raw = v
        case let v as UInt: raw = Int64(bitPattern: UInt64(v))
        case let v as UInt32: raw = Int64(v)
        case let v as UInt64: raw = Int64(bitPattern: v)
        case let v as UInt8: raw = Int64(v)
        case let v as Int8: raw = Int64(v)
        case let v as UInt16: raw = Int64(v)
        case let v as Int16: raw = Int64(v)
        case let v as Bool: raw = v ? 1 : 0
        case let v as NSNumber: raw = v.int64Value
        default: raw = Int64(bitPattern: pointer(v))
        }
        switch size {
        case 1: return (Int64(Int8(truncatingIfNeeded: raw)), UInt64(UInt8(truncatingIfNeeded: raw)))
        case 2: return (Int64(Int16(truncatingIfNeeded: raw)), UInt64(UInt16(truncatingIfNeeded: raw)))
        case 4: return (Int64(Int32(truncatingIfNeeded: raw)), UInt64(UInt32(truncatingIfNeeded: raw)))
        default: return (raw, UInt64(bitPattern: raw))
        }
    }
    private static func double(_ v: any CVarArg) -> Double {
        switch v {
        case let v as Word: return Double(bitPattern: v.bits)
        case let v as Double: return v
        case let v as Float: return Double(v)
        case let v as CGFloat: return v.native
        case let v as NSNumber: return v.doubleValue
        // C would read what isn't there; what comes out is 0 more often than not.
        default: return 0
        }
    }
    private static func pointer(_ v: any CVarArg) -> UInt64 {
        switch v {
        case let v as Word: return v.bits
        case let v as OpaquePointer: return UInt64(UInt(bitPattern: v))
        case let v as UnsafePointer<CChar>: return UInt64(UInt(bitPattern: v))
        case let v as UnsafePointer<UInt8>: return UInt64(UInt(bitPattern: v))
        case let v as UnsafeMutablePointer<CChar>: return UInt64(UInt(bitPattern: v))
        case let v as Int: return UInt64(bitPattern: Int64(v))
        case let v as UInt: return UInt64(v)
        case let v as NSObject: return UInt64(UInt(bitPattern: ObjectIdentifier(v)))
        default: unready("a pointer of \(type(of: v)) in String(format:)")
        }
    }

    private static func pad(_ text: [UInt8], _ s: Spec, _ out: inout [UInt8], zeros at: Int? = nil) {
        // C counts bytes; for text, Foundation counts UTF-16 units.
        let have = text.reduce(0) { $1 & 0xC0 == 0x80 ? $0 : $0 + ($1 >= 0xF0 ? 2 : 1) }, room = s.width - have
        if room <= 0 { out += text; return }
        if s.left { out += text; out += [UInt8](repeating: 32, count: room) }
        else if let at { out += text[..<at]; out += [UInt8](repeating: 48, count: room); out += text[at...] }
        else { out += [UInt8](repeating: 32, count: room); out += text }
    }
    private static func integer(_ v: UInt64, _ minus: Bool?, _ radix: UInt64, _ upper: Bool, _ s: Spec, _ locale: Locale?, _ out: inout [UInt8]) {
        if let w = locale?.held.wholes, radix == 10 {
            // As a number of the language's: zeros are digits as any other, and are grouped too.
            let least = max(s.precision ?? 1, s.zeros ? s.width : 0)
            func put(_ out: inout [UInt8]) {
                if minus == true { out += w.minus } else if minus != nil, s.plus { out += w.plus }
                if v != 0 || least > 0 { w.put(v, least: least, &out) }
            }
            if s.width == 0 { return put(&out) }
            var text: [UInt8] = []
            put(&text)
            return pad(text, s, &out)
        }
        var digits: [UInt8] = [], left = v
        while left > 0 { let d = UInt8(left % radix); digits.append(upper ? upperHex(d) : lowerHex(d)); left /= radix }
        while digits.count < s.precision ?? 1 { digits.append(48) }
        if s.alternate, radix == 8, digits.last != 48 { digits.append(48) }
        var text: [UInt8] = minus == true ? [45] : minus != nil && s.plus ? [43] : minus != nil && s.space ? [32] : []
        if s.alternate, radix == 16, v != 0 || s.precision == nil && !upper && minus == nil && v == 0 && s.size == 4 && false { text += [48, upper ? 88 : 120] }
        let at = text.count
        text += digits.reversed()
        pad(text, s, &out, zeros: s.zeros && s.precision == nil ? at : nil)
    }
    private static func grouped(_ digits: [UInt8], _ l: LocaleData) -> [UInt8] {
        let w = l.wholes
        var layout = NumberLayout(), out: [UInt8] = []
        (layout.first, layout.second, layout.group, layout.leastGrouped, layout.least) = (w.first, w.second, l.symbols[1], w.leastGrouped, digits.count)
        layout.digits = w.digits
        var n = NumberDigits(0)
        (n.digits, n.point) = (digits.map { $0 - 48 }, digits.count)
        layout.put(n, &out)
        return out
    }
    private static func signed(_ sign: [UInt8], _ l: LocaleData) -> [UInt8] { sign == [45] ? l.wholes.minus : sign == [43] ? l.wholes.plus : [] }
    private static func real(_ v: Double, _ c: UInt8, _ s: Spec, _ locale: Locale?, _ out: inout [UInt8]) {
        let l = c | 32 == 97 ? nil : locale?.held
        var sign: [UInt8] = v.isNaN ? [] : v.sign == .minus ? [45] : s.plus ? [43] : s.space ? [32] : []
        let upper = c < 97 || l != nil
        if let l { sign = signed(sign, l) }
        guard v.isFinite else { if let l { return pad(sign + Array(l.symbols[v.isNaN ? 7 : 6].utf8), s, &out) }; return pad(sign + Array((v.isNaN ? upper ? "NAN" : "nan" : upper ? "INF" : "inf").utf8), s, &out) }
        var text = sign
        let a = v.magnitude
        if let l, c | 32 == 102 || v != 0 && c | 32 == 101 {
            // The language's own way rounds what is written with the fewest digits: 1.005 is 1.00.
            var d = NumberDigits(a)
            let p = s.precision ?? 6
            if c | 32 == 102 { d.round(fraction: p, .halfEven) } else { d.round(keep: p + 1, .halfEven) }
            func digit(_ i: Int) -> UInt8 { 48 + (i >= 0 && i < d.digits.count ? d.digits[i] : 0) }
            let e = c | 32 == 101 ? d.point - 1 : 0
            if c | 32 == 101 { d.point = 1 }
            text += grouped(d.point > 0 ? (0..<d.point).map(digit) : [48], l)
            if p > 0 { text += Array(l.symbols[0].utf8) + l.ownDigits((0..<p).map { digit(d.point + $0) }) }
            if c | 32 == 101 { text += power(e, true) }
            return pad(text, s, &out)
        }
        switch c | 32 {
        case 102:
            let (whole, part) = Digits.fixed(a, s.precision ?? 6)
            text += whole
            if !part.isEmpty || s.alternate { text += point(locale) + part }
        case 101: text += exponent(a, s.precision ?? 6, s.alternate, locale, upper)
        case 103:
            let p = max(1, s.precision ?? 6)
            var (digits, e) = l == nil ? Digits.significant(a, p) : ([48], 0)
            if l != nil, a != 0 { var d = NumberDigits(a); d.round(keep: p, .halfEven); (digits, e) = (d.digits.map { 48 + $0 }, d.point - 1) }
            var kept = digits
            if !s.alternate { while kept.count > 1, kept.last == 48 { kept.removeLast() } }
            /// In the language's digits
            func own(_ d: [UInt8]) -> [UInt8] { l.map { $0.ownDigits(d) } ?? d }
            if a == 0 { text += own([48]); if s.alternate { text += point(locale) + own([UInt8](repeating: 48, count: p - 1)) } }
            else if e < -4 || e >= p, l == nil || e < 0 || a != (Double("1e\(p)") ?? 0) { text += own([kept[0]]); if kept.count > 1 { text += point(locale) + own(Array(kept[1...])) }; text += power(e, upper) }
            else if e < 0 { text += own([48]) + point(locale) + own([UInt8](repeating: 48, count: -e - 1) + kept) }
            else {
                let whole = Array(kept.prefix(e + 1)) + [UInt8](repeating: 48, count: max(0, e + 1 - kept.count))
                text += l.map { grouped(whole, $0) } ?? whole
                if kept.count > e + 1 { text += point(locale) + own(Array(kept[(e + 1)...])) }
            }
        default: text += hexadecimal(a, s.precision, upper).flatMap { $0 == 46 ? point(locale) : [$0] }
        }
        pad(text, s, &out, zeros: s.zeros && l == nil ? sign.count + (c | 32 == 97 ? 2 : 0) : nil)
    }
    private static func point(_ locale: Locale?) -> [UInt8] { locale.map { Array(($0.decimalSeparator ?? ".").utf8) } ?? [46] }
    private static func power(_ e: Int, _ upper: Bool) -> [UInt8] { [upper ? 69 : 101, e < 0 ? 45 : 43] + (abs(e) < 10 ? [48] : []) + Array(String(abs(e)).utf8) }
    private static func exponent(_ v: Double, _ p: Int, _ dot: Bool, _ locale: Locale?, _ upper: Bool) -> [UInt8] {
        let (digits, e) = v == 0 ? ([UInt8](repeating: 48, count: p + 1), 0) : Digits.significant(v, p + 1)
        var out: [UInt8] = [digits[0]]
        if p > 0 || dot { out += point(locale); out += digits[1...] }
        return out + power(e, upper)
    }
    private static func hexadecimal(_ v: Double, _ precision: Int?, _ upper: Bool) -> [UInt8] {
        var bits = v == 0 ? 0 : v.significand.significandBitPattern, lead: UInt64 = v == 0 ? 0 : 1
        let e = v == 0 ? 0 : Int(v.exponent)
        var digits = 13
        if let precision {
            if precision < 13 {
                let drop = UInt64(4 * (13 - precision)), all = lead << 52 | bits, half = UInt64(1) << (drop - 1), rest = all & (1 << drop - 1)
                var kept = all >> drop
                if rest > half || rest == half && kept & 1 == 1 { kept += 1 }
                (lead, bits) = ((kept << drop) >> 52, kept << drop & (1 << 52 - 1))
            }
            digits = precision
        } else { while digits > 0, bits >> UInt64(4 * (13 - digits)) & 15 == 0 { digits -= 1 } }
        var out: [UInt8] = [48, upper ? 88 : 120, 48 + UInt8(lead)]
        if digits > 0 { out.append(46); for i in 0..<digits { let d = i < 13 ? UInt8(bits >> UInt64(48 - 4 * i) & 15) : 0; out.append(upper ? upperHex(d) : lowerHex(d)) } }
        return out + [upper ? 80 : 112, e < 0 ? 45 : 43] + Array(String(abs(e)).utf8)
    }
}

/// The digits of a Double, exactly as many as asked for, rounded from its whole value with ties to even.
enum Digits {
    private static let powers: [UInt64] = { var all: [UInt64] = [1]; while all.count < 20 { all.append(all.last! * 10) }; return all }()

    static func fixed(_ v: Double, _ places: Int) -> (whole: [UInt8], part: [UInt8]) {
        let e = Int(v.exponentBitPattern) - 1075, m = v.isNormal ? v.significandBitPattern | 1 << 52 : v.significandBitPattern
        // m · 10^places fits in 128 bits, and so does what is left over.
        if places < 19, e <= 10, e > -118 {
            var (high, low) = m.multipliedFullWidth(by: powers[places])
            if e >= 0 {
                if high >> UInt64(max(0, 63 - e)) == 0, e == 0 || high == 0 && low >> UInt64(64 - e) == 0 { if e > 0 { low <<= UInt64(e) }; if high == 0 { return split(low, places) } }
            } else {
                let k = UInt64(-e)
                let q: UInt64, over: Bool, tie: Bool
                if k < 64 {
                    if high >> k != 0 { return slow(v, places) }
                    let rest = low & (1 << k - 1), half = UInt64(1) << (k - 1)
                    q = high << (64 - k) | low >> k; over = rest > half; tie = rest == half
                } else if k == 64 { q = high; over = low > 1 << 63; tie = low == 1 << 63 } else {
                    let k = k - 64, rest = high & (1 << k - 1), half = UInt64(1) << (k - 1)
                    q = high >> k; over = rest > half || rest == half && low > 0; tie = rest == half && low == 0
                }
                high = q
                if over || tie && q & 1 == 1 { high += 1 }
                return split(high, places)
            }
        }
        return slow(v, places)
    }
    private static func split(_ v: UInt64, _ places: Int) -> ([UInt8], [UInt8]) {
        var digits: [UInt8] = [], left = v
        while left > 0 || digits.count <= places { digits.append(48 + UInt8(left % 10)); left /= 10 }
        digits.reverse()
        return (Array(digits[..<(digits.count - places)]), Array(digits[(digits.count - places)...]))
    }
    private static func slow(_ v: Double, _ places: Int) -> ([UInt8], [UInt8]) {
        var (digits, point) = all(v)
        round(&digits, &point, to: point + places)
        if point < 0 { digits = [UInt8](repeating: 48, count: -point) + digits; point = 0 }
        while digits.count < point + places { digits.append(48) }
        let whole = Array(digits[..<point])
        return (whole.isEmpty ? [48] : whole, Array(digits[point..<(point + places)]))
    }
    /// `n` digits and the power of ten of the first.
    static func significant(_ v: Double, _ n: Int) -> ([UInt8], Int) {
        guard v != 0 else { return ([UInt8](repeating: 48, count: n), 0) }
        var (digits, point) = all(v)
        round(&digits, &point, to: n)
        while digits.count < n { digits.append(48) }
        return (digits, point - 1)
    }
    private static func round(_ digits: inout [UInt8], _ point: inout Int, to n: Int) {
        guard n < digits.count else { return }
        guard n >= 0 else { digits = []; point = 0; return }
        let up = digits[n] > 53 || digits[n] == 53 && (digits[(n + 1)...].contains { $0 != 48 } || n > 0 && digits[n - 1] & 1 == 1)
        digits.removeSubrange(n...)
        guard up else { return }
        var i = n - 1
        while i >= 0, digits[i] == 57 { digits[i] = 48; i -= 1 }
        if i >= 0 { digits[i] += 1 } else { digits.insert(49, at: 0); point += 1 }
    }
    /// Every digit that it has, and how many of them are before the point.
    private static func all(_ v: Double) -> ([UInt8], Int) {
        guard v != 0 else { return ([], 0) }
        var e = Int(v.exponentBitPattern) - 1075, m = v.isNormal ? v.significandBitPattern | 1 << 52 : v.significandBitPattern
        if !v.isNormal { e += 1 }
        let even = m.trailingZeroBitCount
        m >>= UInt64(even); e += even
        // Limbs of nine digits, the smallest first: m · 2^e, or m · 5^-e with the point moved.
        var limbs: [UInt64] = []
        while m > 0 { limbs.append(m % 1_000_000_000); m /= 1_000_000_000 }
        func times(_ k: UInt64) { var carry: UInt64 = 0; for i in limbs.indices { let t = limbs[i] * k + carry; limbs[i] = t % 1_000_000_000; carry = t / 1_000_000_000 }; if carry > 0 { limbs.append(carry) } }
        var n = abs(e)
        if e > 0 { while n >= 29 { times(1 << 29); n -= 29 }; times(1 << UInt64(n)) } else { while n >= 12 { times(244_140_625); n -= 12 }; var k: UInt64 = 1; for _ in 0..<n { k *= 5 }; times(k) }
        var digits: [UInt8] = []
        for limb in limbs.reversed() { var part = [UInt8](repeating: 48, count: 9), l = limb, i = 8; while l > 0 { part[i] += UInt8(l % 10); l /= 10; i -= 1 }; digits += part }
        let zeros = digits.firstIndex { $0 != 48 } ?? 0
        digits.removeFirst(zeros)
        let point = digits.count - (e < 0 ? -e : 0)
        while digits.last == 48 { digits.removeLast() }
        return (digits, point)
    }
}

// MARK: The log

public func NSLog(_ format: String, _ args: any CVarArg...) { log(Formatted.text(format, args, nil)) }
public func NSLogv(_ format: String, _ args: CVaListPointer) { log(Formatted.text(format, [], nil, args)) }
/// A moment as it is in front of a line of the log: `2026-12-31 23:59:59.999`
public func _logged(_ d: Date) -> String {
    let at = Calendar(identifier: .gregorian).dateComponents([.year, .month, .day, .hour, .minute, .second, .nanosecond], from: d)
    func two(_ n: Int?) -> String { String(n! + 100).dropFirst().description }
    return "\(at.year!)-\(two(at.month))-\(two(at.day)) \(two(at.hour)):\(two(at.minute)):\(two(at.second)).\(String(at.nanosecond! / 1_000_000 + 1000).dropFirst())"
}
/// One write for a line, so that those of others don't get into it
private func log(_ text: String) {
    if text.isEmpty { return }
    var thread: UInt64 = 0
    pthread_threadid_np(nil, &thread)
    let day = _logged(Date())
    var line = "\(day) \(ProcessInfo.processInfo.processName)[\(getpid()):\(thread)] \(text)"
    if !line.hasSuffix("\n") { line += "\n" }
    line.withUTF8 { _ = write(2, $0.baseAddress, $0.count) }
}
