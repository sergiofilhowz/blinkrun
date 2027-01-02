// The protocols of numbers, and what all numbers share.

protocol CVarArg { var _varArg: (Int, UInt64) { get } }

protocol AdditiveArithmetic: Equatable {
    static var zero: Self { get }
    static func + (lhs: Self, rhs: Self) -> Self
    static func += (lhs: inout Self, rhs: Self)
    static func - (lhs: Self, rhs: Self) -> Self
    static func -= (lhs: inout Self, rhs: Self)
}
extension AdditiveArithmetic {
    static func += (lhs: inout Self, rhs: Self) { lhs = lhs + rhs }
    static func -= (lhs: inout Self, rhs: Self) { lhs = lhs - rhs }
    static prefix func + (x: Self) -> Self { return x }
}
extension AdditiveArithmetic where Self: ExpressibleByIntegerLiteral {
    static var zero: Self { return 0 }
}

protocol Numeric: AdditiveArithmetic, ExpressibleByIntegerLiteral {
    associatedtype Magnitude: Comparable, Numeric
    init?<T: BinaryInteger>(exactly source: T)
    var magnitude: Magnitude { get }
    static func * (lhs: Self, rhs: Self) -> Self
    static func *= (lhs: inout Self, rhs: Self)
}
extension Numeric {
    static func *= (lhs: inout Self, rhs: Self) { lhs = lhs * rhs }
}

protocol SignedNumeric: Numeric {
    static prefix func - (operand: Self) -> Self
    mutating func negate()
}
extension SignedNumeric {
    static prefix func - (operand: Self) -> Self {
        var result = operand
        result.negate()
        return result
    }
    mutating func negate() { self = 0 - self }
}
func abs<T: SignedNumeric & Comparable>(_ x: T) -> T {
    // What is its own size says it, a nothing below nothing too.
    if T.self == T.Magnitude.self { return unsafeBitCast(x.magnitude, to: T.self) }
    return x < (0 as T) ? -x : x
}

protocol Strideable<Stride>: Comparable {
    associatedtype Stride: Comparable, SignedNumeric
    func distance(to other: Self) -> Stride
    func advanced(by n: Stride) -> Self
}
extension Strideable {
    static func < (x: Self, y: Self) -> Bool { return x.distance(to: y) > 0 }
    static func == (x: Self, y: Self) -> Bool { return x.distance(to: y) == 0 }
}

protocol BinaryInteger: Hashable, Numeric, CustomStringConvertible, Strideable where Magnitude: BinaryInteger, Magnitude.Magnitude == Magnitude {
    associatedtype Words: RandomAccessCollection where Words.Element == UInt, Words.Index == Int
    static var isSigned: Bool { get }
    init?<T: BinaryFloatingPoint>(exactly source: T)
    init<T: BinaryFloatingPoint>(_ source: T)
    init<T: BinaryInteger>(_ source: T)
    init<T: BinaryInteger>(truncatingIfNeeded source: T)
    init<T: BinaryInteger>(clamping source: T)
    var words: Words { get }
    var bitWidth: Int { get }
    var trailingZeroBitCount: Int { get }
    static func / (lhs: Self, rhs: Self) -> Self
    static func /= (lhs: inout Self, rhs: Self)
    static func % (lhs: Self, rhs: Self) -> Self
    static func %= (lhs: inout Self, rhs: Self)
    static prefix func ~ (x: Self) -> Self
    static func & (lhs: Self, rhs: Self) -> Self
    static func &= (lhs: inout Self, rhs: Self)
    static func | (lhs: Self, rhs: Self) -> Self
    static func |= (lhs: inout Self, rhs: Self)
    static func ^ (lhs: Self, rhs: Self) -> Self
    static func ^= (lhs: inout Self, rhs: Self)
    static func >> <R: BinaryInteger>(lhs: Self, rhs: R) -> Self
    static func >>= <R: BinaryInteger>(lhs: inout Self, rhs: R)
    static func << <R: BinaryInteger>(lhs: Self, rhs: R) -> Self
    static func <<= <R: BinaryInteger>(lhs: inout Self, rhs: R)
    func quotientAndRemainder(dividingBy rhs: Self) -> (quotient: Self, remainder: Self)
    func isMultiple(of other: Self) -> Bool
    func signum() -> Self
    // Its lowest 128 bits
    var _lowWord: UInt64 { get }
    var _highWord: UInt64 { get }
}
extension BinaryInteger {
    var _lowWord: UInt64 { let all = words; return all.isEmpty ? 0 : UInt64(all[all.startIndex]) }
    var _highWord: UInt64 { let all = words; return all.count > 1 ? UInt64(all[all.startIndex + 1]) : (self < (0 as Self) ? UInt64.max : 0) }
    static func /= (lhs: inout Self, rhs: Self) { lhs = lhs / rhs }
    static func %= (lhs: inout Self, rhs: Self) { lhs = lhs % rhs }
    static func &= (lhs: inout Self, rhs: Self) { lhs = lhs & rhs }
    static func |= (lhs: inout Self, rhs: Self) { lhs = lhs | rhs }
    static func ^= (lhs: inout Self, rhs: Self) { lhs = lhs ^ rhs }
    init() { self = 0 }
    static func >> <R: BinaryInteger>(lhs: Self, rhs: R) -> Self { var made = lhs; made >>= rhs; return made }
    static func << <R: BinaryInteger>(lhs: Self, rhs: R) -> Self { var made = lhs; made <<= rhs; return made }
    static func & (lhs: Self, rhs: Self) -> Self { var made = lhs; made &= rhs; return made }
    static func | (lhs: Self, rhs: Self) -> Self { var made = lhs; made |= rhs; return made }
    static func ^ (lhs: Self, rhs: Self) -> Self { var made = lhs; made ^= rhs; return made }
    static func >>= <R: BinaryInteger>(lhs: inout Self, rhs: R) { lhs = lhs >> rhs }
    static func <<= <R: BinaryInteger>(lhs: inout Self, rhs: R) { lhs = lhs << rhs }
    func quotientAndRemainder(dividingBy rhs: Self) -> (quotient: Self, remainder: Self) { return (self / rhs, self % rhs) }
    func isMultiple(of other: Self) -> Bool { return other == 0 ? self == 0 : self % other == 0 }
    func distance(to other: Self) -> Int {
        let whole: Int?
        if !Self.isSigned {
            whole = self > other ? Int(exactly: self - other).map { 0 - $0 } : Int(exactly: other - self)
        } else if (self < (0 as Self)) == (other < (0 as Self)) {
            whole = Int(exactly: other - self)
        } else {
            let apart = Int(exactly: magnitude + other.magnitude)
            whole = self < (0 as Self) ? apart : apart.map { 0 - $0 }
        }
        guard let whole else { preconditionFailure("Distance is not representable in Int") }
        return whole
    }
    func advanced(by n: Int) -> Self {
        if !Self.isSigned { return n < 0 ? self - Self(n.magnitude) : self + Self(n) }
        if (self < (0 as Self)) == (n < 0) { return self + Self(n) }
        return magnitude < n.magnitude ? Self(Int(self) + n) : self + Self(n)
    }
    func signum() -> Self { return self == 0 ? 0 : (self < 0 ? 0 - 1 : 1) }
    var description: String { return String(self, radix: 10) }
    // Of two types of integers
    static func == <R: BinaryInteger>(lhs: Self, rhs: R) -> Bool { return _compareIntegers(lhs, rhs) == 0 }
    static func != <R: BinaryInteger>(lhs: Self, rhs: R) -> Bool { return _compareIntegers(lhs, rhs) != 0 }
    static func < <R: BinaryInteger>(lhs: Self, rhs: R) -> Bool { return _compareIntegers(lhs, rhs) < 0 }
    static func <= <R: BinaryInteger>(lhs: Self, rhs: R) -> Bool { return _compareIntegers(lhs, rhs) <= 0 }
    static func > <R: BinaryInteger>(lhs: Self, rhs: R) -> Bool { return _compareIntegers(lhs, rhs) > 0 }
    static func >= <R: BinaryInteger>(lhs: Self, rhs: R) -> Bool { return _compareIntegers(lhs, rhs) >= 0 }
}
func _compareIntegers<A: BinaryInteger, B: BinaryInteger>(_ a: A, _ b: B) -> Int {
    let low = a < (0 as A), other = b < (0 as B)
    if low != other { return low ? -1 : 1 }
    if a.bitWidth > 128 || b.bitWidth > 128 {
        // Of one sign, their words are in the order that they are, from the last.
        let x = Array(a.words), y = Array(b.words), rest: UInt = low ? .max : 0
        for i in (0 ..< Swift.max(x.count, y.count)).reversed() {
            let p = i < x.count ? x[i] : rest, q = i < y.count ? y[i] : rest
            if p != q { return p < q ? -1 : 1 }
        }
        return 0
    }
    if a.bitWidth > 64 || b.bitWidth > 64 {
        // Of one sign, their bits are in the order that they are.
        if a._highWord != b._highWord { return a._highWord < b._highWord ? -1 : 1 }
        return a._lowWord < b._lowWord ? -1 : (a._lowWord == b._lowWord ? 0 : 1)
    }
    if low {
        let x = Int64(truncatingIfNeeded: a), y = Int64(truncatingIfNeeded: b)
        return x < y ? -1 : (x == y ? 0 : 1)
    }
    let x = UInt64(truncatingIfNeeded: a), y = UInt64(truncatingIfNeeded: b)
    return x < y ? -1 : (x == y ? 0 : 1)
}

protocol SignedInteger: BinaryInteger, SignedNumeric {}
extension SignedInteger {
    static var isSigned: Bool { return true }
}
protocol UnsignedInteger: BinaryInteger {}
extension UnsignedInteger {
    static var isSigned: Bool { return false }
    var magnitude: Self { return self }
}

protocol FixedWidthInteger: BinaryInteger, LosslessStringConvertible where Magnitude: FixedWidthInteger & UnsignedInteger, Stride: FixedWidthInteger & SignedInteger {
    static var bitWidth: Int { get }
    static var max: Self { get }
    static var min: Self { get }
    func addingReportingOverflow(_ rhs: Self) -> (partialValue: Self, overflow: Bool)
    func subtractingReportingOverflow(_ rhs: Self) -> (partialValue: Self, overflow: Bool)
    func multipliedReportingOverflow(by rhs: Self) -> (partialValue: Self, overflow: Bool)
    func dividedReportingOverflow(by rhs: Self) -> (partialValue: Self, overflow: Bool)
    func remainderReportingOverflow(dividingBy rhs: Self) -> (partialValue: Self, overflow: Bool)
    func multipliedFullWidth(by other: Self) -> (high: Self, low: Magnitude)
    func dividingFullWidth(_ dividend: (high: Self, low: Magnitude)) -> (quotient: Self, remainder: Self)
    var nonzeroBitCount: Int { get }
    var leadingZeroBitCount: Int { get }
    init(_truncatingBits bits: UInt)
    init(bigEndian value: Self)
    init(littleEndian value: Self)
    var bigEndian: Self { get }
    var littleEndian: Self { get }
    var byteSwapped: Self { get }
    static func &>> (lhs: Self, rhs: Self) -> Self
    static func &>>= (lhs: inout Self, rhs: Self)
    static func &<< (lhs: Self, rhs: Self) -> Self
    static func &<<= (lhs: inout Self, rhs: Self)
    static func &+ (lhs: Self, rhs: Self) -> Self
    static func &- (lhs: Self, rhs: Self) -> Self
    static func &* (lhs: Self, rhs: Self) -> Self
}
extension FixedWidthInteger {
    var bitWidth: Int { return Self.bitWidth }
    static prefix func ~ (x: Self) -> Self { return 0 &- x &- 1 }
    static func &+ (lhs: Self, rhs: Self) -> Self { return lhs.addingReportingOverflow(rhs).partialValue }
    static func &- (lhs: Self, rhs: Self) -> Self { return lhs.subtractingReportingOverflow(rhs).partialValue }
    static func &* (lhs: Self, rhs: Self) -> Self { return lhs.multipliedReportingOverflow(by: rhs).partialValue }
    static func &>> (lhs: Self, rhs: Self) -> Self { var made = lhs; made &>>= rhs; return made }
    static func &<< (lhs: Self, rhs: Self) -> Self { var made = lhs; made &<<= rhs; return made }
    init<T: BinaryInteger>(truncatingIfNeeded source: T) {
        if Self.bitWidth <= 64 {
            self.init(_truncatingBits: UInt(source._lowWord))
            return
        }
        var made: Self = source < (0 as T) ? ~0 : 0, at = 0
        for word in source.words {
            if at >= Self.bitWidth { break }
            let bits = Self(_truncatingBits: source < (0 as T) ? ~word : word)
            made ^= at == 0 ? bits : bits &<< Self(_truncatingBits: UInt(at))
            at += 64
        }
        self = made
    }
    init<T: BinaryInteger>(clamping source: T) { self = source < Self.min ? Self.min : source > Self.max ? Self.max : Self(truncatingIfNeeded: source) }
    init(bigEndian value: Self) { self = value.byteSwapped }
    init(littleEndian value: Self) { self = value }
    var bigEndian: Self { return byteSwapped }
    var littleEndian: Self { return self }
    init?(_ description: String) { self.init(description, radix: 10) }
    init<T: BinaryFloatingPoint>(_ source: T) {
        guard let made = Self._without(Double(source)).whole else {
            preconditionFailure(source.isFinite ? "\(T.self) value cannot be converted to \(Self.self) because it is outside the representable range" : "\(T.self) value cannot be converted to \(Self.self) because it is either infinite or NaN")
        }
        self = made
    }
    init?<T: BinaryFloatingPoint>(exactly source: T) {
        guard case (let made?, true) = Self._without(Double(source)) else { return nil }
        self = made
    }
    // A real number without what comes after its point, and whether there was nothing there
    static func _without(_ x: Double) -> (whole: Self?, exact: Bool) {
        if x == 0 { return (0, true) }
        if !x.isFinite { return (nil, false) }
        let places = x.exponent
        if places < 0 { return (0, false) }
        if places >= Self.bitWidth { return (nil, false) }
        let digits = Magnitude(truncatingIfNeeded: x.significandBitPattern | 1 << 52)
        let size = places < 52 ? Magnitude(truncatingIfNeeded: (x.significandBitPattern | 1 << 52) >> UInt64(52 - places)) : digits << (places - 52)
        let exact = x.rounded(.towardZero) == x
        if x > 0 { return (Self(exactly: size), exact) }
        let made = Self(truncatingIfNeeded: 0 &- size)
        return (made < (0 as Self) ? made : nil, exact)
    }
    /// Apple's, which packages use as well: the place of the highest bit.
    func _binaryLogarithm() -> Int { precondition(self > (0 as Self)); return Self.bitWidth - 1 - leadingZeroBitCount }
    static func &+= (lhs: inout Self, rhs: Self) { lhs = lhs &+ rhs }
    static func &-= (lhs: inout Self, rhs: Self) { lhs = lhs &- rhs }
    static func &*= (lhs: inout Self, rhs: Self) { lhs = lhs &* rhs }
    static func &>> <R: BinaryInteger>(lhs: Self, rhs: R) -> Self { return lhs &>> Self(truncatingIfNeeded: rhs) }
    static func &<< <R: BinaryInteger>(lhs: Self, rhs: R) -> Self { return lhs &<< Self(truncatingIfNeeded: rhs) }
    static func &>>= <R: BinaryInteger>(lhs: inout Self, rhs: R) { lhs = lhs &>> rhs }
    static func &<<= <R: BinaryInteger>(lhs: inout Self, rhs: R) { lhs = lhs &<< rhs }
    static func >> <R: BinaryInteger>(lhs: Self, rhs: R) -> Self { return _shiftedRight(lhs, Int(clamping: rhs)) }
    static func << <R: BinaryInteger>(lhs: Self, rhs: R) -> Self { return _shiftedLeft(lhs, Int(clamping: rhs)) }
    @inline(__always) static func _shiftedRight(_ x: Self, _ n: Int) -> Self {
        if n >= 0 && n < Self.bitWidth { return x &>> Self(truncatingIfNeeded: n) }
        if n < 0 { return n <= 0 - Self.bitWidth ? 0 : x &<< Self(truncatingIfNeeded: 0 - n) }
        return x < (0 as Self) ? ~0 : 0
    }
    @inline(__always) static func _shiftedLeft(_ x: Self, _ n: Int) -> Self {
        if n >= 0 && n < Self.bitWidth { return x &<< Self(truncatingIfNeeded: n) }
        if n < 0 { return _shiftedRight(x, n == Int.min ? Int.max : 0 - n) }
        return 0
    }
    init?<S: StringProtocol>(_ text: S, radix: Int = 10) {
        if Self.bitWidth > 64 {
            guard let made = Self._parsed(String(text), radix) else { return nil }
            self = made
            return
        }
        guard let made = _parseInteger(String(text), radix, Self.isSigned) else { return nil }
        if made.negative {
            if made.value > UInt64(truncatingIfNeeded: Self.max) + 1 { return nil }
            self.init(truncatingIfNeeded: 0 &- made.value)
        } else {
            if made.value > UInt64(truncatingIfNeeded: Self.max) { return nil }
            self.init(truncatingIfNeeded: made.value)
        }
    }
    // One of more than 64 bits
    static func _parsed(_ text: String, _ radix: Int) -> Self? {
        var value: Self = 0, digits = 0, negative = false
        for (i, byte) in text.utf8.enumerated() {
            if i == 0 && (byte == 43 || byte == 45) {
                negative = byte == 45
                continue
            }
            let digit = _digitOf(byte)
            if digit >= radix { return nil }
            let (more, over) = value.multipliedReportingOverflow(by: Self(truncatingIfNeeded: radix))
            let one = Self(truncatingIfNeeded: digit)
            let (sum, past) = negative ? more.subtractingReportingOverflow(one) : more.addingReportingOverflow(one)
            if over || past { return nil }
            value = sum
            digits += 1
        }
        return digits == 0 ? nil : value
    }
    static func random(in range: Range<Self>) -> Self {
        var source = SystemRandomNumberGenerator()
        return random(in: range, using: &source)
    }
    static func random(in range: ClosedRange<Self>) -> Self {
        var source = SystemRandomNumberGenerator()
        return random(in: range, using: &source)
    }
    static func random<G: RandomNumberGenerator>(in range: Range<Self>, using source: inout G) -> Self {
        precondition(!range.isEmpty, "Can't get random value with an empty range")
        let span = Magnitude(truncatingIfNeeded: range.upperBound &- range.lowerBound)
        return Self(truncatingIfNeeded: Magnitude(truncatingIfNeeded: range.lowerBound) &+ source.next(upperBound: span))
    }
    static func random<G: RandomNumberGenerator>(in range: ClosedRange<Self>, using source: inout G) -> Self {
        let span = Magnitude(truncatingIfNeeded: range.upperBound &- range.lowerBound)
        if span == Magnitude.max { return Self(truncatingIfNeeded: source.next() as Magnitude) }
        return Self(truncatingIfNeeded: Magnitude(truncatingIfNeeded: range.lowerBound) &+ source.next(upperBound: span + 1))
    }
}
// What is ours, of up to 64 bits
extension FixedWidthInteger where Self: _ExpressibleByBuiltinIntegerLiteral {
    var _lowWord: UInt64 { return UInt64(truncatingIfNeeded: self) }
    var _highWord: UInt64 { return self < (0 as Self) ? UInt64.max : 0 }
    func multipliedFullWidth(by other: Self) -> (high: Self, low: Magnitude) {
        let whole = _multiplyWide(UInt64(truncatingIfNeeded: self), UInt64(truncatingIfNeeded: other))
        if Self.bitWidth < 64 {
            let product = Int64(truncatingIfNeeded: self) &* Int64(truncatingIfNeeded: other)
            return (Self(truncatingIfNeeded: product >> Int64(Self.bitWidth)), Magnitude(truncatingIfNeeded: product))
        }
        var high = whole.0
        if Self.isSigned {
            if self < 0 { high = high &- UInt64(truncatingIfNeeded: other) }
            if other < 0 { high = high &- UInt64(truncatingIfNeeded: self) }
        }
        return (Self(truncatingIfNeeded: high), Magnitude(truncatingIfNeeded: whole.1))
    }
    func dividingFullWidth(_ dividend: (high: Self, low: Magnitude)) -> (quotient: Self, remainder: Self) {
        precondition(self != 0, "Division by zero")
        if Self.bitWidth < 64 {
            let whole = Int64(truncatingIfNeeded: dividend.high) << Int64(Self.bitWidth) | Int64(truncatingIfNeeded: dividend.low)
            if !Self.isSigned {
                let by = UInt64(truncatingIfNeeded: self)
                let quotient = UInt64(bitPattern: whole) / by
                precondition(quotient <= UInt64(truncatingIfNeeded: Self.max), "Quotient is not representable")
                return (Self(truncatingIfNeeded: quotient), Self(truncatingIfNeeded: UInt64(bitPattern: whole) % by))
            }
            let by = Int64(truncatingIfNeeded: self)
            guard let quotient = Self(exactly: whole / by) else { preconditionFailure("Quotient is not representable") }
            return (quotient, Self(truncatingIfNeeded: whole % by))
        }
        var high = UInt64(truncatingIfNeeded: dividend.high), low = UInt64(truncatingIfNeeded: dividend.low)
        let down = dividend.high < 0
        if down {
            low = 0 &- low
            high = ~high &+ (low == 0 ? 1 : 0)
        }
        let by = UInt64(truncatingIfNeeded: magnitude)
        precondition(high < by, "Quotient is not representable")
        let (quotient, remainder) = _divideWide(high, low, by)
        if Self.isSigned {
            let other = down != (self < 0)
            precondition(quotient <= UInt64(Int64.max) + (other ? 1 : 0), "Quotient is not representable")
            return (Self(truncatingIfNeeded: other ? 0 &- quotient : quotient), Self(truncatingIfNeeded: down ? 0 &- remainder : remainder))
        }
        return (Self(truncatingIfNeeded: quotient), Self(truncatingIfNeeded: remainder))
    }
}
@_native("mul_wide") func _multiplyWide(_ a: UInt64, _ b: UInt64) -> (UInt64, UInt64)

func _parseInteger(_ text: String, _ radix: Int, _ signed: Bool) -> (value: UInt64, negative: Bool)? {
    var value: UInt64 = 0
    var negative = false
    var digits = 0
    for (i, byte) in text.utf8.enumerated() {
        if i == 0 && (byte == 43 || byte == 45) {
            negative = byte == 45
            continue
        }
        let digit = _digitOf(byte)
        if digit >= radix { return nil }
        let (more, over) = value.multipliedReportingOverflow(by: UInt64(radix))
        let (sum, past) = more.addingReportingOverflow(UInt64(digit))
        if over || past { return nil }
        value = sum
        digits += 1
    }
    if digits == 0 || (negative && !signed && value != 0) { return nil }
    return (value, negative)
}

func _digitOf(_ byte: UInt8) -> Int {
    if byte >= 48 && byte <= 57 { return Int(byte) - 48 }
    if byte >= 97 && byte <= 122 { return Int(byte) - 87 }
    if byte >= 65 && byte <= 90 { return Int(byte) - 55 }
    return 99
}

// ---- real numbers ----

@frozen enum FloatingPointSign: Int { case plus, minus }
@frozen enum FloatingPointClassification {
    case signalingNaN, quietNaN, negativeInfinity, negativeNormal, negativeSubnormal, negativeZero, positiveZero, positiveSubnormal, positiveNormal, positiveInfinity
}
enum FloatingPointRoundingRule { case toNearestOrAwayFromZero, toNearestOrEven, up, down, towardZero, awayFromZero }

protocol FloatingPoint: SignedNumeric, Strideable, Hashable where Magnitude == Self {
    associatedtype Exponent: SignedInteger
    init(sign: FloatingPointSign, exponent: Exponent, significand: Self)
    init(signOf: Self, magnitudeOf: Self)
    init<T: BinaryInteger>(_ value: T)
    static var radix: Int { get }
    static var nan: Self { get }
    static var signalingNaN: Self { get }
    static var infinity: Self { get }
    static var greatestFiniteMagnitude: Self { get }
    static var pi: Self { get }
    static var ulpOfOne: Self { get }
    static var leastNormalMagnitude: Self { get }
    static var leastNonzeroMagnitude: Self { get }
    var ulp: Self { get }
    var sign: FloatingPointSign { get }
    var exponent: Exponent { get }
    var significand: Self { get }
    static func / (lhs: Self, rhs: Self) -> Self
    static func /= (lhs: inout Self, rhs: Self)
    func remainder(dividingBy other: Self) -> Self
    func truncatingRemainder(dividingBy other: Self) -> Self
    func squareRoot() -> Self
    func addingProduct(_ lhs: Self, _ rhs: Self) -> Self
    static func minimum(_ x: Self, _ y: Self) -> Self
    static func maximum(_ x: Self, _ y: Self) -> Self
    mutating func round(_ rule: FloatingPointRoundingRule)
    var nextUp: Self { get }
    var nextDown: Self { get }
    var isNormal: Bool { get }
    var isFinite: Bool { get }
    var isZero: Bool { get }
    var isSubnormal: Bool { get }
    var isInfinite: Bool { get }
    var isNaN: Bool { get }
    var floatingPointClass: FloatingPointClassification { get }
}
extension FloatingPoint {
    func rounded(_ rule: FloatingPointRoundingRule) -> Self { var x = self; x.round(rule); return x }
    static func /= (lhs: inout Self, rhs: Self) { lhs = lhs / rhs }
    func rounded() -> Self { return rounded(.toNearestOrAwayFromZero) }
    mutating func round() { round(.toNearestOrAwayFromZero) }
}

protocol BinaryFloatingPoint: FloatingPoint, ExpressibleByFloatLiteral {
    associatedtype RawSignificand: UnsignedInteger & FixedWidthInteger
    associatedtype RawExponent: UnsignedInteger
    init(sign: FloatingPointSign, exponentBitPattern: RawExponent, significandBitPattern: RawSignificand)
    init<T: BinaryFloatingPoint>(_ value: T)
    init?<T: BinaryFloatingPoint>(exactly value: T)
    static var exponentBitCount: Int { get }
    static var significandBitCount: Int { get }
    var exponentBitPattern: RawExponent { get }
    var significandBitPattern: RawSignificand { get }
    var binade: Self { get }
    var significandWidth: Int { get }
}
extension BinaryFloatingPoint {
    static func random(in range: Range<Self>) -> Self {
        var source = SystemRandomNumberGenerator()
        return random(in: range, using: &source)
    }
    static func random(in range: ClosedRange<Self>) -> Self {
        var source = SystemRandomNumberGenerator()
        return random(in: range, using: &source)
    }
    static func random<G: RandomNumberGenerator>(in range: Range<Self>, using source: inout G) -> Self {
        precondition(!range.isEmpty, "Can't get random value with an empty range")
        let span = range.upperBound - range.lowerBound
        precondition(span.isFinite, "There is no uniform distribution on an infinite range")
        let past: RawSignificand = 1 << (significandBitCount + 1)
        let made = span * (Self(source.next() & (past - 1)) * (ulpOfOne / 2)) + range.lowerBound
        return made == range.upperBound ? random(in: range, using: &source) : made
    }
    static func random<G: RandomNumberGenerator>(in range: ClosedRange<Self>, using source: inout G) -> Self {
        let span = range.upperBound - range.lowerBound
        precondition(span.isFinite, "There is no uniform distribution on an infinite range")
        let past: RawSignificand = 1 << (significandBitCount + 1)
        let part = source.next(upperBound: past + 1)
        return part == past ? range.upperBound : span * (Self(part) * (ulpOfOne / 2)) + range.lowerBound
    }
}

func _fitsInteger(_ x: Double, _ least: Double, _ past: Double) -> Bool { return x >= least && x < past && x == _rounded(x, .towardZero) }
func _textOfNaN(_ negative: Bool, _ signaling: Bool, _ payload: UInt64) -> String {
    return (negative ? "-" : "") + (signaling ? "snan" : "nan") + (payload == 0 ? "" : "(0x" + String(payload, radix: 16) + ")")
}
func _rounded(_ x: Double, _ rule: FloatingPointRoundingRule) -> Double {
    switch rule {
    case .toNearestOrAwayFromZero:
        let whole = _trunc(x)
        if (x - whole).magnitude >= 0.5 { return whole + (x < 0 ? -1.0 : 1.0) }
        return whole
    case .toNearestOrEven: return _nearest(x)
    case .up: return _ceil(x)
    case .down: return _floor(x)
    case .towardZero: return _trunc(x)
    case .awayFromZero: return x < 0 ? _floor(x) : _ceil(x)
    }
}
@_native("fround") func _nearest(_ x: Double) -> Double
@_native("ffloor") func _floor(_ x: Double) -> Double
@_native("fceil") func _ceil(_ x: Double) -> Double
@_native("ftrunc") func _trunc(_ x: Double) -> Double
@_native("rt.scale") func _scale(_ x: Double, _ n: Int) -> Double
@_native("rt.fmod") func _fmod(_ x: Double, _ y: Double) -> Double
@_native("rt.remainder") func _ieeeRemainder(_ x: Double, _ y: Double) -> Double
@_native("rt.text_of_int") func _textOf(_ x: Int64) -> String
@_native("rt.text_of_uint") func _textOf(_ x: UInt64) -> String
@_native("rt.text_of_double") func _textOf(_ x: Double) -> String
@_native("rt.text_of_float") func _textOf(_ x: Float) -> String
@_native("rt.text_of_half") func _textOf(_ x: Float16) -> String
@_native("rt.text_radix") func _textOf(_ x: UInt64, _ negative: Bool, _ radix: Int, _ uppercase: Bool) -> String
@_native("rt.parse_real") func _readReal(_ text: String, _ bytes: Int, _ out: inout UInt64) -> Bool

// ---- yes and no ----

@frozen @_native("bool") struct Bool: Hashable, ExpressibleByBooleanLiteral, LosslessStringConvertible, Codable, CustomStringConvertible, CVarArg {
    var _varArg: (Int, UInt64) { return (0, self ? 1 : 0) }
    typealias BooleanLiteralType = Bool
    init() { self = false }
    @_native("same") init(booleanLiteral value: Bool)
    @_native("same") init(_ value: Bool)
    init?(_ text: String) {
        if text == "true" { self = true } else if text == "false" { self = false } else { return nil }
    }
    @_native("eq") static func == (a: Bool, b: Bool) -> Bool
    @_native("ne") static func != (a: Bool, b: Bool) -> Bool
    @_native("bool_not") static prefix func ! (a: Bool) -> Bool
    @_native("bool_and") static func && (lhs: Bool, rhs: @autoclosure () throws -> Bool) rethrows -> Bool
    @_native("bool_or") static func || (lhs: Bool, rhs: @autoclosure () throws -> Bool) rethrows -> Bool
    mutating func toggle() { self = !self }
    var description: String { return self ? "true" : "false" }
    func hash(into hasher: inout Hasher) { hasher._feed(self ? 1 : 0) }
    static func random() -> Bool { var source = SystemRandomNumberGenerator(); return random(using: &source) }
    static func random<G: RandomNumberGenerator>(using source: inout G) -> Bool { return (source.next() >> 17) & 1 == 0 }
    init(from decoder: any Decoder) throws { self = try decoder.singleValueContainer().decode(Bool.self) }
    func encode(to encoder: any Encoder) throws { var c = encoder.singleValueContainer(); try c.encode(self) }
}

// ---- chance ----

protocol RandomNumberGenerator { mutating func next() -> UInt64 }
extension RandomNumberGenerator {
    mutating func next<T: FixedWidthInteger & UnsignedInteger>() -> T {
        let low = next() as UInt64
        if T.bitWidth <= 64 { return T(truncatingIfNeeded: low) }
        return T(truncatingIfNeeded: UInt128(_low: low, _high: next()))
    }
    mutating func next<T: FixedWidthInteger & UnsignedInteger>(upperBound: T) -> T {
        precondition(upperBound != 0, "upperBound cannot be zero.")
        var made = (next() as T).multipliedFullWidth(by: upperBound)
        if made.low < T.Magnitude(truncatingIfNeeded: upperBound) {
            let least = T.Magnitude(truncatingIfNeeded: (0 &- upperBound) % upperBound)
            while made.low < least { made = (next() as T).multipliedFullWidth(by: upperBound) }
        }
        return made.high
    }
}
struct SystemRandomNumberGenerator: RandomNumberGenerator, Sendable {
    init() {}
    mutating func next() -> UInt64 { return _random() }
}
@_native("rt.random") func _random() -> UInt64
