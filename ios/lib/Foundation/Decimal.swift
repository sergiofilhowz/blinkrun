/// A number written with digits: up to 38 of them, that is 128 bits, and a power of ten.
@_foreign("NSDecimal") public struct Decimal: SignedNumeric, Strideable, Comparable, Hashable, Codable, CustomStringConvertible, ExpressibleByFloatLiteral, Sendable {
    var mantissa: UInt128 = 0
    var power: Int32 = 0
    var minus = false
    /// Not a number, which Apple marks as a minus zero.
    private(set) var nan = false

    @_foreign("NSRoundingMode") public enum RoundingMode: UInt, Sendable { case plain, down, up, bankers }
    @_foreign("NSCalculationError") public enum CalculationError: UInt, Sendable { case noError, lossOfPrecision, underflow, overflow, divideByZero }

    public init() {}
    init(_ mantissa: UInt128, _ power: Int, _ minus: Bool) {
        guard power <= 127, power >= -128 else { nan = true; return }
        (self.mantissa, self.power, self.minus) = (mantissa, Int32(power), minus && mantissa != 0)
    }
    /// From more than fits: the digits that are too much go, whatever they are.
    private init(high: UInt128, low: UInt128, _ power: Int, _ minus: Bool) {
        var (h, l, p) = (high, low, power)
        while h > 0 {
            let (q, r) = h.quotientAndRemainder(dividingBy: 10)
            (h, l, p) = (q, UInt128(10).dividingFullWidth((r, l)).quotient, p + 1)
        }
        self.init(l, p, minus)
        compact()
    }
    mutating func compact() {
        if mantissa == 0 { power = 0; return }
        while mantissa % 10 == 0, power < 127 { mantissa /= 10; power += 1 }
    }
    public static var nan: Decimal { var d = Decimal(); d.nan = true; return d }
    public static var quietNaN: Decimal { nan }
    public static let pi = Decimal(314159265358979323846264338327950288419, -38, false)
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
        let b = string.utf8
        let point: UInt8 = locale?.decimalSeparator.flatMap { $0.utf8.first } ?? 46
        guard let (d, _) = Decimal.read(b, point: point) else {
            // What starts as a number would and isn't one is nothing, as Apple's has it.
            guard let c = b.first, [32, 45, 43, 69, 101, point].contains(c) || c >= 9 && c <= 13 else { return nil }
            self = 0
            return
        }
        if d.isNaN { return nil }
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
                if m < UInt128.max / 10 || m == UInt128.max / 10 && c <= 53 { m = m * 10 + UInt128(c - 48); if dot { p -= 1 } } else if !dot { p += 1 }
            } else { break }
            i = all.index(after: i)
        }
        guard any else { return nil }
        if i < all.endIndex, all[i] | 32 == 101 {
            var j = all.index(after: i), down = false, e = 0, digits = false
            if j < all.endIndex, all[j] == 45 || all[j] == 43 { down = all[j] == 45; j = all.index(after: j) }
            while j < all.endIndex, all[j] >= 48, all[j] <= 57 { digits = true; e = min(e * 10 + Int(all[j] - 48), 9999); j = all.index(after: j) }
            if digits { p += down ? -e : e; i = j }
            if m != 0, p > 127 || p < -128 { return (.nan, all.distance(from: all.startIndex, to: i)) }
        }
        var d = Decimal(high: 0, low: m, p, minus)
        d.compact()
        return (d, all.distance(from: all.startIndex, to: i))
    }

    public var isNaN: Bool { nan }
    public var isZero: Bool { mantissa == 0 && !nan }
    public var isFinite: Bool { !nan }
    public var isInfinite: Bool { false }
    public var isSignMinus: Bool { minus || nan }
    public var isNormal: Bool { !isZero && !nan }
    public var isSignaling: Bool { false }
    public var sign: FloatingPointSign { isSignMinus ? .minus : .plus }
    public var exponent: Int { Int(power) }
    public var significand: Decimal { Decimal(mantissa, 0, false) }
    public var magnitude: Decimal { nan ? self : Decimal(mantissa, Int(power), false) }
    /// What the last of the digits that fit is worth.
    public var ulp: Decimal {
        if nan || mantissa == 0 { return nan ? .nan : .leastNonzeroMagnitude }
        var m = mantissa, p = Int(power)
        while m <= .max / 10, p > -128 { m *= 10; p -= 1 }
        return Decimal(1, p, false)
    }
    public var nextUp: Decimal { self + ulp }
    public var nextDown: Decimal { self - ulp }
    public func isEqual(to o: Decimal) -> Bool { self == o }
    public func isLess(than o: Decimal) -> Bool { self < o }

    /// Both to one power, as low as fits.
    static func aligned(_ a: Decimal, _ b: Decimal) -> (UInt128, UInt128, Int) {
        if a.power == b.power { return (a.mantissa, b.mantissa, Int(a.power)) }
        if a.power < b.power { let (y, x, p) = aligned(b, a); return (x, y, p) }
        var (x, y, p, q) = (a.mantissa, b.mantissa, Int(a.power), Int(b.power))
        if x == 0 { return (0, y, q) }
        while p > q, x <= .max / 10 { x *= 10; p -= 1 }
        while q < p, y > 0 { y /= 10; q += 1 }
        return (x, y, p)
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
        if a.mantissa == 0 { return Decimal() }
        // 38 digits more, and then what fits. A power above 0 becomes digits first, when all of it fits.
        var (m, p) = (a.mantissa, Int(a.power))
        while p > 0, m <= .max / 10 { m *= 10; p -= 1 }
        if p > 0 { (m, p) = (a.mantissa, Int(a.power)) }
        let ten38: UInt128 = 100_000_000_000_000_000_000_000_000_000_000_000_000
        let (h, l) = m.multipliedFullWidth(by: ten38)
        let (q1, r) = h.quotientAndRemainder(dividingBy: b.mantissa)
        let (q2, _) = b.mantissa.dividingFullWidth((r, l))
        return Decimal(high: q1, low: q2, p - Int(b.power) - 38, a.minus != b.minus)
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
    /// One power of ten at a time, as Apple's: 1.005 gives 1.0050000000000001.
    public var doubleValue: Double {
        if nan { return .nan }
        var v = 0.0, shift: UInt128 = 128, p = power
        while shift > 0 { shift -= 16; v = v * 65536 + Double(UInt16(truncatingIfNeeded: mantissa >> shift)) }
        while p < 0 { v /= 10; p += 1 }
        while p > 0 { v *= 10; p -= 1 }
        return minus ? -v : v
    }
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
public func NSDecimalString(_ v: UnsafePointer<Decimal>, _ locale: Any?) -> String { v.pointee.said(locale) }
public func NSDecimalCopy(_ to: UnsafeMutablePointer<Decimal>, _ from: UnsafePointer<Decimal>) { to.pointee = from.pointee }
public func NSDecimalCompact(_ v: UnsafeMutablePointer<Decimal>) { v.pointee.compact() }
public func NSDecimalIsNotANumber(_ v: UnsafePointer<Decimal>) -> Bool { v.pointee.isNaN }
@discardableResult public func NSDecimalAdd(_ out: UnsafeMutablePointer<Decimal>, _ a: UnsafePointer<Decimal>, _ b: UnsafePointer<Decimal>, _ mode: Decimal.RoundingMode) -> Decimal.CalculationError { out.pointee.take(Worked.add(a.pointee, b.pointee)) }
@discardableResult public func NSDecimalSubtract(_ out: UnsafeMutablePointer<Decimal>, _ a: UnsafePointer<Decimal>, _ b: UnsafePointer<Decimal>, _ mode: Decimal.RoundingMode) -> Decimal.CalculationError { out.pointee.take(Worked.add(a.pointee, -b.pointee)) }
@discardableResult public func NSDecimalMultiply(_ out: UnsafeMutablePointer<Decimal>, _ a: UnsafePointer<Decimal>, _ b: UnsafePointer<Decimal>, _ mode: Decimal.RoundingMode) -> Decimal.CalculationError { out.pointee.take(Worked.multiply(a.pointee, b.pointee)) }
@discardableResult public func NSDecimalDivide(_ out: UnsafeMutablePointer<Decimal>, _ a: UnsafePointer<Decimal>, _ b: UnsafePointer<Decimal>, _ mode: Decimal.RoundingMode) -> Decimal.CalculationError { out.pointee.take(Worked.divide(a.pointee, b.pointee)) }
@discardableResult public func NSDecimalPower(_ out: UnsafeMutablePointer<Decimal>, _ a: UnsafePointer<Decimal>, _ n: Int, _ mode: Decimal.RoundingMode) -> Decimal.CalculationError { out.pointee.take(Worked.power(a.pointee, n)) }
@discardableResult public func NSDecimalMultiplyByPowerOf10(_ out: UnsafeMutablePointer<Decimal>, _ a: UnsafePointer<Decimal>, _ n: Int16, _ mode: Decimal.RoundingMode) -> Decimal.CalculationError { out.pointee.take(Worked.shift(a.pointee, Int(n))) }
/// Gives both the same power. What doesn't fit then goes from the one with the larger number of digits.
@discardableResult public func NSDecimalNormalize(_ a: UnsafeMutablePointer<Decimal>, _ b: UnsafeMutablePointer<Decimal>, _ mode: Decimal.RoundingMode) -> Decimal.CalculationError {
    guard !a.pointee.isNaN, !b.pointee.isNaN else { return .overflow }
    let (x, y, p) = Decimal.aligned(a.pointee, b.pointee), was = (a.pointee, b.pointee)
    (a.pointee.mantissa, a.pointee.power, b.pointee.mantissa, b.pointee.power) = (x, Int32(p), y, Int32(p))
    return a.pointee == was.0 && b.pointee == was.1 ? .noError : .lossOfPrecision
}

/// What came of a calculation, and what was wrong with it
struct Worked {
    var out: Decimal, error = Decimal.CalculationError.noError
    private init(_ d: Decimal, _ e: Decimal.CalculationError = .overflow) { out = d; error = d.isNaN ? e : .noError }
    static func add(_ a: Decimal, _ b: Decimal) -> Worked { Worked(a + b) }
    static func multiply(_ a: Decimal, _ b: Decimal) -> Worked {
        let p = Int(a.power) + Int(b.power)
        // A power has eight bits, and nobody looks whether one is too low: 1e-127 times itself is 100.
        guard p < -128, !a.isNaN, !b.isNaN else { return Worked(a * b) }
        var one = a, other = b
        (one.power, other.power) = (Int32(Int8(truncatingIfNeeded: p)), 0)
        return Worked(one * other)
    }
    static func divide(_ a: Decimal, _ b: Decimal) -> Worked { Worked(a / b, a.isNaN || b.isNaN ? .overflow : b.isZero ? .divideByZero : a.power < b.power ? .underflow : .overflow) }
    static func shift(_ a: Decimal, _ n: Int) -> Worked { Worked(a.isNaN ? a : Decimal(a.mantissa, Int(a.power) + n, a.minus), a.isNaN || n > 0 ? .overflow : .underflow) }
    static func power(_ a: Decimal, _ n: Int) -> Worked {
        var out = Worked(1), base = Worked(a), k = abs(n)
        while k > 0 {
            if k & 1 == 1 { out = multiply(out.out, base.out) }
            k >>= 1
            if k > 0 { base = multiply(base.out, base.out) }
        }
        return n < 0 ? divide(1, out.out) : out
    }
}
extension Decimal {
    fileprivate mutating func take(_ w: Worked) -> CalculationError { self = w.out; return w.error }
    /// With the point of a language
    fileprivate func said(_ locale: Any?) -> String { (locale as? Locale)?.decimalSeparator.map { $0 == "." ? description : description.replacingOccurrences(of: ".", with: $0) } ?? description }
}

open class NSDecimalNumber: NSNumber, @unchecked Sendable {
    public override init(decimal: Decimal) { super.init(decimal: decimal) }
    override init(kind: Character, bits: UInt64) { super.init(decimal: NSNumber(kind: kind, bits: bits).decimalValue) }
    public convenience init(string: String?) { self.init(string: string, locale: nil) }
    public convenience init(string: String?, locale: Any?) { let s = string ?? ""; self.init(decimal: s.utf8.allSatisfy { $0 == 32 } ? .nan : Decimal(string: s, locale: locale as? Locale) ?? .nan) }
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
    public class var maximum: NSDecimalNumber { NSDecimalNumber(decimal: .greatestFiniteMagnitude) }
    public class var minimum: NSDecimalNumber { NSDecimalNumber(decimal: .leastFiniteMagnitude) }
    /// What the calculations without a behaviour of their own go by
    public class var defaultBehavior: any NSDecimalNumberBehaviors { get { usual ?? NSDecimalNumberHandler.default } set { usual = newValue } }
    nonisolated(unsafe) private static var usual: (any NSDecimalNumberBehaviors)?
    /// Rounded as a behaviour has it, which is asked too what to do about a fault. Without any it's rounded to a whole number.
    private func done(_ name: String, _ w: Worked, _ other: NSDecimalNumber?, _ b: (any NSDecimalNumberBehaviors)?) -> NSDecimalNumber {
        if w.error != .noError { return b?.exceptionDuringOperation(Selector(name), error: w.error, leftOperand: self, rightOperand: other) ?? .notANumber }
        let scale = b?.scale() ?? 0
        return NSDecimalNumber(decimal: scale == .max ? w.out : w.out.rounded(Int(scale), b?.roundingMode() ?? .plain))
    }
    open func adding(_ o: NSDecimalNumber) -> NSDecimalNumber { adding(o, withBehavior: Self.defaultBehavior) }
    open func subtracting(_ o: NSDecimalNumber) -> NSDecimalNumber { subtracting(o, withBehavior: Self.defaultBehavior) }
    open func multiplying(by o: NSDecimalNumber) -> NSDecimalNumber { multiplying(by: o, withBehavior: Self.defaultBehavior) }
    open func dividing(by o: NSDecimalNumber) -> NSDecimalNumber { dividing(by: o, withBehavior: Self.defaultBehavior) }
    open func raising(toPower n: Int) -> NSDecimalNumber { raising(toPower: n, withBehavior: Self.defaultBehavior) }
    open func multiplying(byPowerOf10 n: Int16) -> NSDecimalNumber { multiplying(byPowerOf10: n, withBehavior: Self.defaultBehavior) }
    open func adding(_ o: NSDecimalNumber, withBehavior b: (any NSDecimalNumberBehaviors)?) -> NSDecimalNumber { done("decimalNumberByAdding:withBehavior:", .add(decimalValue, o.decimalValue), o, b) }
    open func subtracting(_ o: NSDecimalNumber, withBehavior b: (any NSDecimalNumberBehaviors)?) -> NSDecimalNumber { done("decimalNumberBySubtracting:withBehavior:", .add(decimalValue, -o.decimalValue), o, b) }
    open func multiplying(by o: NSDecimalNumber, withBehavior b: (any NSDecimalNumberBehaviors)?) -> NSDecimalNumber { done("decimalNumberByMultiplyingBy:withBehavior:", .multiply(decimalValue, o.decimalValue), o, b) }
    open func dividing(by o: NSDecimalNumber, withBehavior b: (any NSDecimalNumberBehaviors)?) -> NSDecimalNumber { done("decimalNumberByDividingBy:withBehavior:", .divide(decimalValue, o.decimalValue), o, b) }
    open func raising(toPower n: Int, withBehavior b: (any NSDecimalNumberBehaviors)?) -> NSDecimalNumber { done("decimalNumberByRaisingToPower:withBehavior:", .power(decimalValue, n), nil, b) }
    open func multiplying(byPowerOf10 n: Int16, withBehavior b: (any NSDecimalNumberBehaviors)?) -> NSDecimalNumber { done("decimalNumberByMultiplyingByPowerOf10:withBehavior:", .shift(decimalValue, Int(n)), nil, b) }
    open func rounding(accordingToBehavior b: (any NSDecimalNumberBehaviors)?) -> NSDecimalNumber { done("decimalNumberByRoundingAccordingToBehavior:", .add(decimalValue, 0), nil, b) }
}
/// How a number is rounded, and what comes of one that can't be
public protocol NSDecimalNumberBehaviors {
    func roundingMode() -> NSDecimalNumber.RoundingMode
    func scale() -> Int16
    func exceptionDuringOperation(_ operation: Selector, error: NSDecimalNumber.CalculationError, leftOperand: NSDecimalNumber, rightOperand: NSDecimalNumber?) -> NSDecimalNumber?
}
extension NSDecimalNumber { public typealias RoundingMode = Decimal.RoundingMode; public typealias CalculationError = Decimal.CalculationError }
open class NSDecimalNumberHandler: NSObject, NSDecimalNumberBehaviors, NSCoding, @unchecked Sendable {
    public required init?(coder c: NSCoder) { unready("an NSDecimalNumberHandler from an archive") }
    open func encode(with c: NSCoder) { unready("an NSDecimalNumberHandler in an archive") as Void }
    private let mode: Decimal.RoundingMode, places: Int16, raises: Set<Decimal.CalculationError>
    /// Digits that go are no reason to raise, whatever is asked for.
    public init(roundingMode: Decimal.RoundingMode, scale: Int16, raiseOnExactness: Bool, raiseOnOverflow: Bool, raiseOnUnderflow: Bool, raiseOnDivideByZero: Bool) {
        (mode, places) = (roundingMode, scale)
        raises = Set((raiseOnOverflow ? [.overflow] : []) + (raiseOnUnderflow ? [.underflow] : []) + (raiseOnDivideByZero ? [.divideByZero] : []))
    }
    open class var `default`: NSDecimalNumberHandler { NSDecimalNumberHandler(roundingMode: .plain, scale: .max, raiseOnExactness: false, raiseOnOverflow: true, raiseOnUnderflow: true, raiseOnDivideByZero: true) }
    open func roundingMode() -> Decimal.RoundingMode { mode }
    open func scale() -> Int16 { places }
    open func exceptionDuringOperation(_ operation: Selector, error: Decimal.CalculationError, leftOperand: NSDecimalNumber, rightOperand: NSDecimalNumber?) -> NSDecimalNumber? {
        guard raises.contains(error) else { return .notANumber }
        switch error {
        case .divideByZero: _raise(.decimalNumberDivideByZeroException, "NSDecimalNumber divide by zero exception")
        case .underflow: _raise(.decimalNumberUnderflowException, "NSDecimalNumber underflow exception")
        default: _raise(.decimalNumberOverflowException, "NSDecimalNumber overflow exception")
        }
    }
}

// What the number is made of, as C has it
extension Decimal {
    public typealias _Parts = (UInt16, UInt16, UInt16, UInt16, UInt16, UInt16, UInt16, UInt16)
    public var _mantissa: _Parts {
        get { let m = mantissa; func p(_ i: Int) -> UInt16 { UInt16(truncatingIfNeeded: m >> (i * 16)) }; return (p(0), p(1), p(2), p(3), p(4), p(5), p(6), p(7)) }
        set { mantissa = Self.whole(newValue) }
    }
    public var _exponent: Int32 { get { power } set { power = newValue } }
    /// How many of the parts are more than nothing. Not a number is one of none with a minus.
    public var _length: UInt32 { UInt32((128 - mantissa.leadingZeroBitCount + 15) / 16) }
    public var _isNegative: UInt32 { get { minus || isNaN ? 1 : 0 } set { minus = newValue != 0 && mantissa != 0 } }
    public var _isCompact: UInt32 { mantissa == 0 || mantissa % 10 != 0 ? 1 : 0 }
    public init(_exponent: Int32, _length: UInt32, _isNegative: UInt32, _isCompact: UInt32, _reserved: UInt32, _mantissa: _Parts) {
        if _length == 0 && _isNegative != 0 { self = .nan; return }
        let whole = Self.whole(_mantissa)
        self.init(whole, Int(_exponent), _isNegative != 0)
    }
    private static func whole(_ p: _Parts) -> UInt128 { [p.0, p.1, p.2, p.3, p.4, p.5, p.6, p.7].reversed().reduce(0) { $0 << 16 | UInt128($1) } }
    public var floatingPointClass: FloatingPointClassification { isNaN ? .quietNaN : mantissa == 0 ? .positiveZero : minus ? .negativeNormal : .positiveNormal }
}
