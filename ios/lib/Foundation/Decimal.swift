/// A number written with digits: up to 38 of them, that is 128 bits, and a power of ten.
public struct Decimal: SignedNumeric, Strideable, Comparable, Hashable, Codable, CustomStringConvertible, ExpressibleByFloatLiteral, Sendable {
    var mantissa: UInt128 = 0
    var power: Int32 = 0
    var minus = false
    /// Not a number, which Apple marks as a minus zero.
    private(set) var nan = false

    public enum RoundingMode: UInt, Sendable { case plain, down, up, bankers }
    public enum CalculationError: UInt, Sendable { case noError, lossOfPrecision, underflow, overflow, divideByZero }

    public init() {}
    init(_ mantissa: UInt128, _ power: Int, _ minus: Bool) {
        guard power <= 127, power >= -128 else { nan = true; return }
        (self.mantissa, self.power, self.minus) = (mantissa, Int32(power), minus && mantissa != 0)
    }
    /// From more than fits: what is too much goes, rounded.
    private init(high: UInt128, low: UInt128, _ power: Int, _ minus: Bool) {
        var (h, l, p) = (high, low, power), last = 0, below = false
        while h > 0 {
            below = below || last != 0
            let (q, r) = h.quotientAndRemainder(dividingBy: 10)
            let (q2, r2) = UInt128(10).dividingFullWidth((r, l))
            (h, l, last, p) = (q, q2, Int(r2), p + 1)
        }
        if last > 5 || last == 5 { if l == .max { l = l / 10 + 1; p += 1 } else { l += 1 } }
        while p < -128, l > 0 { l /= 10; p += 1 }
        self.init(l, p, minus)
        compact()
    }
    private mutating func compact() {
        if mantissa == 0 { power = 0; return }
        while mantissa % 10 == 0, power < 127 { mantissa /= 10; power += 1 }
    }
    public static var nan: Decimal { var d = Decimal(); d.nan = true; return d }
    public static var quietNaN: Decimal { nan }
    public static let pi = Decimal(31415926535897932384626433832795028841, -37, false)
    public static let greatestFiniteMagnitude = Decimal(.max, 127, false), leastNormalMagnitude = Decimal(1, -127, false), leastNonzeroMagnitude = Decimal(1, -127, false), leastFiniteMagnitude = Decimal(.max, 127, true)
    public static let zero = Decimal()
    public static var radix: Int { 10 }

    public init<T: BinaryInteger>(_ v: T) { self.init(UInt128(v.magnitude), 0, v < 0) }
    public init?<T: BinaryInteger>(exactly v: T) { guard let m = UInt128(exactly: v.magnitude) else { return nil }; self.init(m, 0, v < 0) }
    public init(integerLiteral v: Int) { self.init(v) }
    public init(floatLiteral v: Double) { self.init(v) }
    /// The way that Apple does it, which gives 3.140000000000000512 for 3.14.
    public init(_ value: Double) {
        guard !value.isNaN else { self = .nan; return }
        precondition(!value.isInfinite, "Decimal does not yet fully adopt FloatingPoint")
        guard value != 0 else { self.init(); return }
        var v = value.magnitude, p = 0
        while v < 0x1p64 { guard p > -128 else { self = .nan; return }; v *= 10; p -= 1 }
        while v >= 0x1p64 { guard p < 127 else { self = .nan; return }; v /= 10; p += 1 }
        self.init(UInt128(UInt64(v)), p, value < 0)
        compact()
    }
    public init(sign: FloatingPointSign, exponent: Int, significand: Decimal) { self.init(significand.mantissa, Int(significand.power) + exponent, (sign == .minus) != significand.minus) }
    public init(signOf s: Decimal, magnitudeOf m: Decimal) { self.init(m.mantissa, Int(m.power), s.minus) }
    public init?(string: String, locale: Locale? = nil) {
        guard let (d, _) = Decimal.read(string.utf8, point: locale?.decimalSeparator.flatMap { $0.utf8.first } ?? 46) else { return nil }
        self = d
    }
    /// What there is of a number at the start, and how many bytes it took.
    static func read<C: Collection>(_ all: C, point: UInt8 = 46) -> (Decimal, Int)? where C.Element == UInt8 {
        var i = all.startIndex, minus = false, m: UInt128 = 0, p = 0, any = false, dot = false
        while i < all.endIndex, all[i] == 32 || all[i] >= 9 && all[i] <= 13 { i = all.index(after: i) }
        if i < all.endIndex, all[i] == 45 || all[i] == 43 { minus = all[i] == 45; i = all.index(after: i) }
        while i < all.endIndex {
            let c = all[i]
            if c == point, !dot { dot = true } else if c >= 48, c <= 57 {
                any = true
                // Digits beyond those that fit are dropped.
                if m <= (UInt128.max - 9) / 10 { m = m * 10 + UInt128(c - 48); if dot { p -= 1 } } else if !dot { p += 1 }
            } else { break }
            i = all.index(after: i)
        }
        guard any else { return nil }
        if i < all.endIndex, all[i] | 32 == 101 {
            var j = all.index(after: i), down = false, e = 0, digits = false
            if j < all.endIndex, all[j] == 45 || all[j] == 43 { down = all[j] == 45; j = all.index(after: j) }
            while j < all.endIndex, all[j] >= 48, all[j] <= 57 { digits = true; e = min(e * 10 + Int(all[j] - 48), 9999); j = all.index(after: j) }
            if digits { p += down ? -e : e; i = j }
        }
        var d = Decimal(high: 0, low: m, p, minus)
        d.compact()
        return (d, all.distance(from: all.startIndex, to: i))
    }

    public var isNaN: Bool { nan }
    public var isZero: Bool { mantissa == 0 && !nan }
    public var isFinite: Bool { !nan }
    public var isInfinite: Bool { false }
    public var isSignMinus: Bool { minus }
    public var isNormal: Bool { !isZero && !nan }
    public var isSignaling: Bool { false }
    public var sign: FloatingPointSign { minus ? .minus : .plus }
    public var exponent: Int { Int(power) }
    public var significand: Decimal { Decimal(mantissa, 0, false) }
    public var magnitude: Decimal { Decimal(mantissa, Int(power), false) }
    public var ulp: Decimal { nan ? .nan : Decimal(1, Int(power), false) }
    public var nextUp: Decimal { self + ulp }
    public var nextDown: Decimal { self - ulp }
    public func isEqual(to o: Decimal) -> Bool { self == o }
    public func isLess(than o: Decimal) -> Bool { self < o }

    /// Both to one power, as low as fits.
    private static func aligned(_ a: Decimal, _ b: Decimal) -> (UInt128, UInt128, Int) {
        if a.power == b.power { return (a.mantissa, b.mantissa, Int(a.power)) }
        if a.power < b.power { let (y, x, p) = aligned(b, a); return (x, y, p) }
        var (x, y, p, q) = (a.mantissa, b.mantissa, Int(a.power), Int(b.power))
        if x == 0 { return (0, y, q) }
        while p > q, x <= .max / 10 { x *= 10; p -= 1 }
        var last: UInt128 = 0
        while q < p { (y, last) = y.quotientAndRemainder(dividingBy: 10); q += 1; if y == 0, q < p { last = 0; break } }
        return (x, last >= 5 ? y + 1 : y, p)
    }
    public static func + (a: Decimal, b: Decimal) -> Decimal {
        if a.nan || b.nan { return .nan }
        let (x, y, p) = aligned(a, b)
        if a.minus == b.minus { let (s, over) = x.addingReportingOverflow(y); return Decimal(high: over ? 1 : 0, low: s, p, a.minus) }
        return x >= y ? Decimal(high: 0, low: x - y, p, a.minus) : Decimal(high: 0, low: y - x, p, b.minus)
    }
    public static func - (a: Decimal, b: Decimal) -> Decimal { a + -b }
    public static prefix func - (a: Decimal) -> Decimal { var a = a; a.negate(); return a }
    public mutating func negate() { minus = !minus && mantissa != 0 }
    public static func * (a: Decimal, b: Decimal) -> Decimal {
        if a.nan || b.nan { return .nan }
        let (h, l) = a.mantissa.multipliedFullWidth(by: b.mantissa)
        return Decimal(high: h, low: l, Int(a.power) + Int(b.power), a.minus != b.minus)
    }
    public static func / (a: Decimal, b: Decimal) -> Decimal {
        if a.nan || b.nan || b.mantissa == 0 { return .nan }
        // 38 digits more, and then what fits.
        let ten38: UInt128 = 100_000_000_000_000_000_000_000_000_000_000_000_000
        let (h, l) = a.mantissa.multipliedFullWidth(by: ten38)
        let (q1, r) = h.quotientAndRemainder(dividingBy: b.mantissa)
        let (q2, _) = b.mantissa.dividingFullWidth((r, l))
        var (high, low, p) = (q1, q2, Int(a.power) - Int(b.power) - 38)
        while high > 0 { let (q, r) = high.quotientAndRemainder(dividingBy: 10); (high, low, p) = (q, UInt128(10).dividingFullWidth((r, low)).quotient, p + 1) }
        return Decimal(high: 0, low: low, p, a.minus != b.minus)
    }
    public static func += (a: inout Decimal, b: Decimal) { a = a + b }
    public static func -= (a: inout Decimal, b: Decimal) { a = a - b }
    public static func *= (a: inout Decimal, b: Decimal) { a = a * b }
    public static func /= (a: inout Decimal, b: Decimal) { a = a / b }
    public static func == (a: Decimal, b: Decimal) -> Bool { a.nan || b.nan ? a.nan && b.nan : order(a, b) == 0 }
    public static func < (a: Decimal, b: Decimal) -> Bool { a.nan || b.nan ? a.nan && !b.nan : order(a, b) < 0 }
    private static func order(_ a: Decimal, _ b: Decimal) -> Int {
        if a.minus != b.minus { return a.minus ? -1 : 1 }
        // One that has no digits left for the other's power is either nothing or far larger.
        var (x, y, p, q) = (a.mantissa, b.mantissa, a.power, b.power)
        while p > q, x > 0 { if x > .max / 10 { return a.minus ? -1 : 1 }; x *= 10; p -= 1 }
        while q > p, y > 0 { if y > .max / 10 { return a.minus ? 1 : -1 }; y *= 10; q -= 1 }
        return x == y ? 0 : (x < y) != a.minus ? -1 : 1
    }
    public func hash(into h: inout Hasher) { var d = self; d.compact(); h.combine(d.mantissa); h.combine(d.power); h.combine(d.minus) }
    public func distance(to o: Decimal) -> Decimal { o - self }
    public func advanced(by n: Decimal) -> Decimal { self + n }

    func rounded(_ scale: Int, _ mode: RoundingMode) -> Decimal {
        let drop = -scale - Int(power)
        guard drop > 0, !nan, mantissa != 0 else { return self }
        var m = mantissa, last: UInt128 = 0, below = false
        for _ in 0..<drop { below = below || last != 0; (m, last) = m.quotientAndRemainder(dividingBy: 10); if m == 0, last == 0 { break } }
        let up: Bool
        switch mode {
        case .plain: up = last >= 5
        case .down: up = minus && (last > 0 || below)
        case .up: up = !minus && (last > 0 || below)
        case .bankers: up = last > 5 || last == 5 && (below || m % 2 == 1)
        }
        var d = Decimal(up ? m + 1 : m, -scale, minus)
        d.compact()
        return d
    }

    /// Its digits, and how many of them are before the point.
    var digits: ([UInt8], Int) { mantissa == 0 ? ([], 0) : { let all = Array(String(mantissa).utf8); return (all, all.count + Int(power)) }() }
    public var description: String {
        if nan { return "NaN" }
        let (all, point) = digits
        if all.isEmpty { return "0" }
        var out: [UInt8] = minus ? [45] : []
        if point <= 0 { out += [48, 46] + [UInt8](repeating: 48, count: -point) + all }
        else if point >= all.count { out += all + [UInt8](repeating: 48, count: point - all.count) }
        else { out += all[..<point] + [46] + all[point...] }
        while power < 0, out.last == 48 { out.removeLast() }
        if out.last == 46 { out.removeLast() }
        return String(decoding: out, as: UTF8.self)
    }
    public var doubleValue: Double { nan ? .nan : (minus ? -1 : 1) * (Double("\(mantissa)e\(power)") ?? .nan) }
    private var whole: UInt128 {
        var m = mantissa, p = power
        while p < 0, m > 0 { m /= 10; p += 1 }
        while p > 0 { m = m.multipliedReportingOverflow(by: 10).partialValue; p -= 1 }
        return m
    }
    var int64: Int64 { let w = Int64(truncatingIfNeeded: whole); return nan ? 0 : minus ? 0 &- w : w }
    var uint64: UInt64 { let w = UInt64(truncatingIfNeeded: whole); return nan ? 0 : minus ? 0 &- w : w }

    private enum Keys: String, CodingKey { case exponent, length, isNegative, isCompact, mantissa }
    public init(from decoder: any Decoder) throws {
        if let own = decoder as? any DecimalDecoder { self = try own.decimal(); return }
        let all = try decoder.container(keyedBy: Keys.self), minus = try all.decode(Bool.self, forKey: .isNegative)
        var parts = try all.nestedUnkeyedContainer(forKey: .mantissa), m: UInt128 = 0
        for i in 0..<8 { m |= UInt128(try parts.decode(UInt16.self)) << UInt128(16 * i) }
        self.init(m, try all.decode(Int.self, forKey: .exponent), minus)
    }
    public func encode(to encoder: any Encoder) throws {
        if let own = encoder as? any DecimalEncoder { return try own.write(self) }
        var all = encoder.container(keyedBy: Keys.self)
        try all.encode(power, forKey: .exponent)
        try all.encode((128 - mantissa.leadingZeroBitCount + 15) / 16, forKey: .length)
        try all.encode(minus, forKey: .isNegative)
        try all.encode(true, forKey: .isCompact)
        var parts = all.nestedUnkeyedContainer(forKey: .mantissa)
        for i in 0..<8 { try parts.encode(UInt16(truncatingIfNeeded: mantissa >> UInt128(16 * i))) }
    }
}
/// A coder that has a way of its own to write one: JSON does it as a number.
protocol DecimalDecoder { func decimal() throws -> Decimal }
protocol DecimalEncoder { func write(_ d: Decimal) throws }

public func pow(_ x: Decimal, _ y: Int) -> Decimal {
    var out: Decimal = 1, base = x, n = abs(y)
    while n > 0 { if n & 1 == 1 { out *= base }; n >>= 1; if n > 0 { base *= base } }
    return y < 0 ? 1 / out : out
}
public func NSDecimalRound(_ out: UnsafeMutablePointer<Decimal>, _ v: UnsafePointer<Decimal>, _ scale: Int, _ mode: Decimal.RoundingMode) { out.pointee = v.pointee.rounded(scale, mode) }
public func NSDecimalCompare(_ a: UnsafePointer<Decimal>, _ b: UnsafePointer<Decimal>) -> ComparisonResult { a.pointee < b.pointee ? .orderedAscending : a.pointee == b.pointee ? .orderedSame : .orderedDescending }
public func NSDecimalString(_ v: UnsafePointer<Decimal>, _ locale: Any?) -> String { v.pointee.description }

open class NSDecimalNumber: NSNumber, @unchecked Sendable {
    public override init(decimal: Decimal) { super.init(decimal: decimal) }
    public convenience init(string: String?) { self.init(decimal: Decimal(string: string ?? "") ?? .nan) }
    public convenience init(string: String?, locale: Any?) { self.init(decimal: Decimal(string: string ?? "", locale: locale as? Locale) ?? .nan) }
    public convenience init(mantissa: UInt64, exponent: Int16, isNegative: Bool) { self.init(decimal: Decimal(UInt128(mantissa), Int(exponent), isNegative)) }
    public required convenience init(integerLiteral v: Int) { self.init(decimal: Decimal(v)) }
    public required convenience init(floatLiteral v: Double) { self.init(decimal: Decimal(v)) }
    public required convenience init(booleanLiteral v: Bool) { self.init(decimal: v ? 1 : 0) }
    public required convenience init(bytes: UnsafeRawPointer, objCType type: UnsafePointer<Int8>) { self.init(decimal: NSNumber(bytes: bytes, objCType: type).decimalValue) }
    public required convenience init?(coder: NSCoder) { guard let s = coder.decodeText("NS.decimal") else { return nil }; self.init(string: s) }
    open override func encode(with coder: NSCoder) { coder.encode(description, forKey: "NS.decimal") }
    public class var zero: NSDecimalNumber { NSDecimalNumber(decimal: 0) }
    public class var one: NSDecimalNumber { NSDecimalNumber(decimal: 1) }
    public class var notANumber: NSDecimalNumber { NSDecimalNumber(decimal: .nan) }
    open func adding(_ o: NSDecimalNumber) -> NSDecimalNumber { NSDecimalNumber(decimal: decimalValue + o.decimalValue) }
    open func subtracting(_ o: NSDecimalNumber) -> NSDecimalNumber { NSDecimalNumber(decimal: decimalValue - o.decimalValue) }
    open func multiplying(by o: NSDecimalNumber) -> NSDecimalNumber { NSDecimalNumber(decimal: decimalValue * o.decimalValue) }
    open func dividing(by o: NSDecimalNumber) -> NSDecimalNumber { NSDecimalNumber(decimal: decimalValue / o.decimalValue) }
    open func raising(toPower n: Int) -> NSDecimalNumber { NSDecimalNumber(decimal: pow(decimalValue, n)) }
    open func multiplying(byPowerOf10 n: Int16) -> NSDecimalNumber { NSDecimalNumber(decimal: decimalValue * Decimal(1, Int(n), false)) }
    open func rounding(accordingToBehavior b: NSDecimalNumberHandler?) -> NSDecimalNumber { b.map { NSDecimalNumber(decimal: decimalValue.rounded(Int($0.scale), $0.mode)) } ?? self }
}
open class NSDecimalNumberHandler: NSObject {
    let mode: Decimal.RoundingMode, scale: Int16
    public init(roundingMode: Decimal.RoundingMode, scale: Int16, raiseOnExactness: Bool, raiseOnOverflow: Bool, raiseOnUnderflow: Bool, raiseOnDivideByZero: Bool) { (mode, self.scale) = (roundingMode, scale) }
}
