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
    static prefix func - (operand: Self) -> Self { return 0 - operand }
    mutating func negate() { self = -self }
}
func abs<T: SignedNumeric & Comparable>(_ x: T) -> T { return x < (0 as T) ? -x : x }

protocol Strideable<Stride>: Comparable {
    associatedtype Stride: Comparable, SignedNumeric
    func distance(to other: Self) -> Stride
    func advanced(by n: Stride) -> Self
}

protocol BinaryInteger: Hashable, Numeric, CustomStringConvertible, Strideable where Magnitude: BinaryInteger, Magnitude.Magnitude == Magnitude, Stride == Int {
    associatedtype Words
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
}
extension BinaryInteger {
    static func /= (lhs: inout Self, rhs: Self) { lhs = lhs / rhs }
    static func %= (lhs: inout Self, rhs: Self) { lhs = lhs % rhs }
    static func &= (lhs: inout Self, rhs: Self) { lhs = lhs & rhs }
    static func |= (lhs: inout Self, rhs: Self) { lhs = lhs | rhs }
    static func ^= (lhs: inout Self, rhs: Self) { lhs = lhs ^ rhs }
    static func >>= <R: BinaryInteger>(lhs: inout Self, rhs: R) { lhs = lhs >> rhs }
    static func <<= <R: BinaryInteger>(lhs: inout Self, rhs: R) { lhs = lhs << rhs }
    func quotientAndRemainder(dividingBy rhs: Self) -> (quotient: Self, remainder: Self) { return (self / rhs, self % rhs) }
    func isMultiple(of other: Self) -> Bool { return other == 0 ? self == 0 : self % other == 0 }
    func signum() -> Self { return self == 0 ? 0 : (self < 0 ? 0 - 1 : 1) }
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

protocol FixedWidthInteger: BinaryInteger, LosslessStringConvertible, Codable where Magnitude: FixedWidthInteger & UnsignedInteger {
    static var bitWidth: Int { get }
    static var max: Self { get }
    static var min: Self { get }
    func addingReportingOverflow(_ rhs: Self) -> (partialValue: Self, overflow: Bool)
    func subtractingReportingOverflow(_ rhs: Self) -> (partialValue: Self, overflow: Bool)
    func multipliedReportingOverflow(by rhs: Self) -> (partialValue: Self, overflow: Bool)
    func dividedReportingOverflow(by rhs: Self) -> (partialValue: Self, overflow: Bool)
    func remainderReportingOverflow(dividingBy rhs: Self) -> (partialValue: Self, overflow: Bool)
    var nonzeroBitCount: Int { get }
    var leadingZeroBitCount: Int { get }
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
    static func &+= (lhs: inout Self, rhs: Self) { lhs = lhs &+ rhs }
    static func &-= (lhs: inout Self, rhs: Self) { lhs = lhs &- rhs }
    static func &*= (lhs: inout Self, rhs: Self) { lhs = lhs &* rhs }
    static func &>> <R: BinaryInteger>(lhs: Self, rhs: R) -> Self { return lhs &>> Self(truncatingIfNeeded: rhs) }
    static func &<< <R: BinaryInteger>(lhs: Self, rhs: R) -> Self { return lhs &<< Self(truncatingIfNeeded: rhs) }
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
    init?<S: StringProtocol>(_ text: S, radix: Int = 10) {
        guard let made = _parseInteger(String(text), radix, Self.isSigned) else { return nil }
        if made.negative {
            if made.value > UInt64(truncatingIfNeeded: Self.max) + 1 { return nil }
            self.init(truncatingIfNeeded: 0 &- made.value)
        } else {
            if made.value > UInt64(truncatingIfNeeded: Self.max) { return nil }
            self.init(truncatingIfNeeded: made.value)
        }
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
        let span = UInt64(truncatingIfNeeded: range.upperBound &- range.lowerBound)
        return range.lowerBound &+ Self(truncatingIfNeeded: source.next(upperBound: Self.bitWidth == 64 ? span : span & ((1 << UInt64(Self.bitWidth)) - 1)))
    }
    static func random<G: RandomNumberGenerator>(in range: ClosedRange<Self>, using source: inout G) -> Self {
        let span = UInt64(truncatingIfNeeded: range.upperBound &- range.lowerBound)
        let part = Self.bitWidth == 64 ? span : span & ((1 << UInt64(Self.bitWidth)) - 1)
        if part == UInt64.max { return Self(truncatingIfNeeded: source.next()) }
        return range.lowerBound &+ Self(truncatingIfNeeded: source.next(upperBound: part + 1))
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
        var digit = 99
        if byte >= 48 && byte <= 57 { digit = Int(byte) - 48 }
        else if byte >= 97 && byte <= 122 { digit = Int(byte) - 87 }
        else if byte >= 65 && byte <= 90 { digit = Int(byte) - 55 }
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
    func rounded(_ rule: FloatingPointRoundingRule) -> Self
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
    static func /= (lhs: inout Self, rhs: Self) { lhs = lhs / rhs }
    func rounded() -> Self { return rounded(.toNearestOrAwayFromZero) }
    mutating func round() { round(.toNearestOrAwayFromZero) }
}

protocol BinaryFloatingPoint: FloatingPoint, ExpressibleByFloatLiteral, CustomStringConvertible, CVarArg {
    associatedtype RawSignificand: UnsignedInteger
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
        let part = Double(source.next() >> 11) * 1.1102230246251565e-16
        return range.lowerBound + (range.upperBound - range.lowerBound) * Self(part)
    }
    static func random<G: RandomNumberGenerator>(in range: ClosedRange<Self>, using source: inout G) -> Self {
        let part = Double(source.next() >> 11) * 1.1102230246251568e-16
        return range.lowerBound + (range.upperBound - range.lowerBound) * Self(part)
    }
}

func _fitsInteger(_ x: Double, _ least: Double, _ past: Double) -> Bool { return x >= least && x < past && x == _rounded(x, .towardZero) }
func _rounded(_ x: Double, _ rule: FloatingPointRoundingRule) -> Double {
    switch rule {
    case .toNearestOrAwayFromZero:
        let whole = _fround(x, 3)
        if (x - whole).magnitude >= 0.5 { return whole + (x < 0 ? -1.0 : 1.0) }
        return whole
    case .toNearestOrEven: return _fround(x, 0)
    case .up: return _fround(x, 2)
    case .down: return _fround(x, 1)
    case .towardZero: return _fround(x, 3)
    case .awayFromZero: return _fround(x, x < 0 ? 1 : 2)
    }
}
@_native("rt.round") func _fround(_ x: Double, _ mode: Int) -> Double
@_native("rt.scale") func _scale(_ x: Double, _ n: Int) -> Double
@_native("rt.fmod") func _fmod(_ x: Double, _ y: Double) -> Double
@_native("rt.remainder") func _ieeeRemainder(_ x: Double, _ y: Double) -> Double
@_native("rt.fma") func _fma(_ x: Double, _ y: Double, _ z: Double) -> Double
@_native("rt.text_of_int") func _textOf(_ x: Int64) -> String
@_native("rt.text_of_uint") func _textOf(_ x: UInt64) -> String
@_native("rt.text_of_double") func _textOf(_ x: Double) -> String
@_native("rt.text_of_float") func _textOf(_ x: Float) -> String
@_native("rt.text_radix") func _textOf(_ x: UInt64, _ negative: Bool, _ radix: Int, _ uppercase: Bool) -> String
@_native("rt.parse_double") func _readDouble(_ text: String, _ out: inout Double) -> Bool
func _parseDouble(_ text: String) -> Double? {
    var out = 0.0
    return _readDouble(text, &out) ? out : nil
}

// ---- yes and no ----

@frozen @_native("bool") struct Bool: Hashable, ExpressibleByBooleanLiteral, LosslessStringConvertible, Codable, CustomStringConvertible {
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
    static func random() -> Bool { var source = SystemRandomNumberGenerator(); return source.next() & 1 == 1 }
    static func random<G: RandomNumberGenerator>(using source: inout G) -> Bool { return source.next() & 1 == 1 }
    init(from decoder: any Decoder) throws { self = try decoder.singleValueContainer().decode(Bool.self) }
    func encode(to encoder: any Encoder) throws { var c = encoder.singleValueContainer(); try c.encode(self) }
}

// ---- chance ----

protocol RandomNumberGenerator { mutating func next() -> UInt64 }
extension RandomNumberGenerator {
    mutating func next<T: FixedWidthInteger & UnsignedInteger>() -> T { return T(truncatingIfNeeded: next() as UInt64) }
    mutating func next<T: FixedWidthInteger & UnsignedInteger>(upperBound: T) -> T {
        let bound = UInt64(truncatingIfNeeded: upperBound)
        return T(truncatingIfNeeded: _multiplyWide(next() as UInt64, bound).0)
    }
}
struct SystemRandomNumberGenerator: RandomNumberGenerator, Sendable {
    init() {}
    mutating func next() -> UInt64 { return _random() }
}
@_native("rt.random") func _random() -> UInt64
