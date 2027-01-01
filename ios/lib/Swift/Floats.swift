// Written by numbers.py

@frozen @_native("f64") struct Double: BinaryFloatingPoint, LosslessStringConvertible, CustomDebugStringConvertible, TextOutputStreamable, CVarArg, Codable, _ExpressibleByBuiltinIntegerLiteral {
    typealias FloatLiteralType = Double
    typealias IntegerLiteralType = Double
    typealias RawExponent = UInt
    typealias RawSignificand = UInt64
    typealias Exponent = Int
    typealias Magnitude = Double
    typealias Stride = Double
    typealias NativeType = Double
    @_native("same") init(floatLiteral value: Double)
    @_native("same") init(integerLiteral value: Double)
    @_native("same") init(_ value: Double)
    @_native("convert_float") init(_ value: Float)
    @_native("convert_float") init(_ value: Float16)
    @_native("convert_float") init(_ value: CGFloat)
    @_native("zero") init()
    @_native("from_int") init<T: BinaryInteger>(_ source: T)
    @_native("convert_float") init<T: BinaryFloatingPoint>(_ source: T)
    @_native("from_bits") init(bitPattern: UInt64)
    @_native("to_bits") var bitPattern: UInt64 { get }
    init?<T: BinaryInteger>(exactly source: T) {
        let made = Double(source)
        if !_fitsInteger(Double(made), -9223372036854775808.0, 18446744073709551616.0) || T(made) != source { return nil }
        self = made
    }
    init?<T: BinaryFloatingPoint>(exactly source: T) {
        let made = Double(source)
        if T(made) != source { return nil }
        self = made
    }
    init(sign: FloatingPointSign, exponentBitPattern: UInt, significandBitPattern: UInt64) {
        self.init(bitPattern: ((sign == .minus ? 1 : 0) as UInt64) << 63 | UInt64(exponentBitPattern) << 52 | significandBitPattern)
    }
    init(sign: FloatingPointSign, exponent: Int, significand: Double) {
        self = Double(_scale(Double(significand), exponent))
        if sign == .minus { self = -self }
    }
    init(signOf: Double, magnitudeOf: Double) { self = signOf.sign == magnitudeOf.sign ? magnitudeOf : -magnitudeOf }
    init(nan payload: UInt64, signaling: Bool) {
        precondition(payload < 1125899906842624, "NaN payload is not encodable.")
        self.init(bitPattern: Double.infinity.bitPattern | (signaling ? 1125899906842624 : 2251799813685248) | payload)
    }
    static var radix: Int { return 2 }
    static var nan: Double { return Double(bitPattern: 0x7ff8000000000000) }
    static var signalingNaN: Double { return Double(bitPattern: 0x7ff4000000000000) }
    static var infinity: Double { return Double(bitPattern: 0x7ff0000000000000) }
    static var greatestFiniteMagnitude: Double { return 1.7976931348623157e308 }
    static var leastNormalMagnitude: Double { return 2.2250738585072014e-308 }
    static var leastNonzeroMagnitude: Double { return Double(bitPattern: 1) }
    static var ulpOfOne: Double { return 2.220446049250313e-16 }
    static var pi: Double { return 3.141592653589793 }
    static var exponentBitCount: Int { return 11 }
    static var significandBitCount: Int { return 52 }
    @_native("fadd") static func + (lhs: Double, rhs: Double) -> Double
    @_native("fsub") static func - (lhs: Double, rhs: Double) -> Double
    @_native("fmul") static func * (lhs: Double, rhs: Double) -> Double
    @_native("fdiv") static func / (lhs: Double, rhs: Double) -> Double
    @_native("fneg") static prefix func - (x: Double) -> Double
    @_native("feq") static func == (lhs: Double, rhs: Double) -> Bool
    @_native("fne") static func != (lhs: Double, rhs: Double) -> Bool
    @_native("flt") static func < (lhs: Double, rhs: Double) -> Bool
    @_native("fle") static func <= (lhs: Double, rhs: Double) -> Bool
    @_native("fgt") static func > (lhs: Double, rhs: Double) -> Bool
    @_native("fge") static func >= (lhs: Double, rhs: Double) -> Bool
    @inline(__always) static func += (lhs: inout Double, rhs: Double) { lhs = lhs + rhs }
    @inline(__always) static func -= (lhs: inout Double, rhs: Double) { lhs = lhs - rhs }
    @inline(__always) static func *= (lhs: inout Double, rhs: Double) { lhs = lhs * rhs }
    @inline(__always) static func /= (lhs: inout Double, rhs: Double) { lhs = lhs / rhs }
    @_native("fsqrt") func squareRoot() -> Double
    @_native("fabs") var magnitude: Double { get }
    @_native("fmin") static func minimum(_ x: Double, _ y: Double) -> Double
    @_native("fmax") static func maximum(_ x: Double, _ y: Double) -> Double
    mutating func formSquareRoot() { self = squareRoot() }
    mutating func negate() { self = -self }
    func remainder(dividingBy other: Double) -> Double { return Double(_ieeeRemainder(Double(self), Double(other))) }
    func truncatingRemainder(dividingBy other: Double) -> Double { return Double(_fmod(Double(self), Double(other))) }
    mutating func formRemainder(dividingBy other: Double) { self = remainder(dividingBy: other) }
    mutating func formTruncatingRemainder(dividingBy other: Double) { self = truncatingRemainder(dividingBy: other) }
    func addingProduct(_ lhs: Double, _ rhs: Double) -> Double { return Double(_fma(Double(lhs), Double(rhs), Double(self))) }
    mutating func addProduct(_ lhs: Double, _ rhs: Double) { self = addingProduct(lhs, rhs) }
    func rounded(_ rule: FloatingPointRoundingRule) -> Double { return Double(_rounded(Double(self), rule)) }
    mutating func round(_ rule: FloatingPointRoundingRule) { self = rounded(rule) }
    var sign: FloatingPointSign { return bitPattern >> 63 == 0 ? .plus : .minus }
    var exponentBitPattern: UInt { return UInt(bitPattern >> 52) & 2047 }
    var significandBitPattern: UInt64 { return bitPattern & 4503599627370495 }
    var exponent: Int {
        if self == 0 { return Int.min }
        if !isFinite { return Int.max }
        if exponentBitPattern == 0 { return -1074 + (63 - significandBitPattern.leadingZeroBitCount) }
        return Int(exponentBitPattern) - 1023
    }
    var significand: Double {
        if self == 0 || !isFinite { return magnitude }
        return Double(_scale(Double(magnitude), 0 - exponent))
    }
    var ulp: Double {
        if !isFinite { return .nan }
        if exponentBitPattern == 0 { return .leastNonzeroMagnitude }
        return (Double(bitPattern: magnitude.bitPattern ^ 1) - magnitude).magnitude
    }
    var binade: Double { return isFinite ? Double(sign: sign, exponent: exponent, significand: 1) : Double.nan }
    var significandWidth: Int {
        if isNormal { return significandBitPattern == 0 ? 0 : 52 - significandBitPattern.trailingZeroBitCount }
        if !isSubnormal { return -1 }
        return 63 - significandBitPattern.trailingZeroBitCount - significandBitPattern.leadingZeroBitCount
    }
    var nextUp: Double {
        if isNaN || self == .infinity { return self }
        if self == 0 { return .leastNonzeroMagnitude }
        return Double(bitPattern: self < 0 ? bitPattern - 1 : bitPattern + 1)
    }
    var nextDown: Double { return -(-self).nextUp }
    func isEqual(to other: Double) -> Bool { return self == other }
    func isLess(than other: Double) -> Bool { return self < other }
    func isLessThanOrEqualTo(_ other: Double) -> Bool { return self <= other }
    func isTotallyOrdered(belowOrEqualTo other: Double) -> Bool { return self <= other }
    var isNormal: Bool { return isFinite && exponentBitPattern != 0 }
    var isFinite: Bool { return exponentBitPattern != 2047 }
    var isZero: Bool { return self == 0 }
    var isSubnormal: Bool { return exponentBitPattern == 0 && significandBitPattern != 0 }
    var isInfinite: Bool { return magnitude == .infinity }
    var isNaN: Bool { return self != self }
    var isSignalingNaN: Bool { return isNaN && bitPattern & 2251799813685248 == 0 }
    var isCanonical: Bool { return true }
    var floatingPointClass: FloatingPointClassification {
        if isNaN { return isSignalingNaN ? .signalingNaN : .quietNaN }
        if isInfinite { return sign == .minus ? .negativeInfinity : .positiveInfinity }
        if isZero { return sign == .minus ? .negativeZero : .positiveZero }
        if isSubnormal { return sign == .minus ? .negativeSubnormal : .positiveSubnormal }
        return sign == .minus ? .negativeNormal : .positiveNormal
    }
    func hash(into hasher: inout Hasher) { hasher._feed(UInt64((self == 0 ? 0 : self).bitPattern)) }
    func advanced(by n: Double) -> Double { return self + n }
    func distance(to other: Double) -> Double { return other - self }
    func write<Target: TextOutputStream>(to target: inout Target) { target.write(description) }
    var description: String { return _textOf(Double(self)) }
    var debugDescription: String { return isNaN ? _textOfNaN(sign == .minus, isSignalingNaN, UInt64(significandBitPattern & 1125899906842623)) : description }
    init?(_ text: String) {
        var bits: UInt64 = 0
        guard _readReal(text, 8, &bits) else { return nil }
        self.init(bitPattern: UInt64(truncatingIfNeeded: bits))
    }
    init?<S: StringProtocol>(_ text: S) { self.init(String(text)) }
    var _varArg: (Int, UInt64) { return (1, Double(self).bitPattern) }
    init(from decoder: any Decoder) throws { self = Double(try decoder.singleValueContainer().decode(Double.self)) }
    func encode(to encoder: any Encoder) throws { var c = encoder.singleValueContainer(); try c.encode(self) }
}

@frozen @_native("f32") struct Float: BinaryFloatingPoint, LosslessStringConvertible, CustomDebugStringConvertible, TextOutputStreamable, CVarArg, Codable, _ExpressibleByBuiltinIntegerLiteral {
    typealias FloatLiteralType = Float
    typealias IntegerLiteralType = Float
    typealias RawExponent = UInt
    typealias RawSignificand = UInt32
    typealias Exponent = Int
    typealias Magnitude = Float
    typealias Stride = Float
    typealias NativeType = Double
    @_native("same") init(floatLiteral value: Float)
    @_native("same") init(integerLiteral value: Float)
    @_native("same") init(_ value: Float)
    @_native("convert_float") init(_ value: Double)
    @_native("convert_float") init(_ value: Float16)
    @_native("convert_float") init(_ value: CGFloat)
    @_native("zero") init()
    @_native("from_int") init<T: BinaryInteger>(_ source: T)
    @_native("convert_float") init<T: BinaryFloatingPoint>(_ source: T)
    @_native("from_bits") init(bitPattern: UInt32)
    @_native("to_bits") var bitPattern: UInt32 { get }
    init?<T: BinaryInteger>(exactly source: T) {
        let made = Float(source)
        if !_fitsInteger(Double(made), -9223372036854775808.0, 18446744073709551616.0) || T(made) != source { return nil }
        self = made
    }
    init?<T: BinaryFloatingPoint>(exactly source: T) {
        let made = Float(source)
        if T(made) != source { return nil }
        self = made
    }
    init(sign: FloatingPointSign, exponentBitPattern: UInt, significandBitPattern: UInt32) {
        self.init(bitPattern: ((sign == .minus ? 1 : 0) as UInt32) << 31 | UInt32(exponentBitPattern) << 23 | significandBitPattern)
    }
    init(sign: FloatingPointSign, exponent: Int, significand: Float) {
        self = Float(_scale(Double(significand), exponent))
        if sign == .minus { self = -self }
    }
    init(signOf: Float, magnitudeOf: Float) { self = signOf.sign == magnitudeOf.sign ? magnitudeOf : -magnitudeOf }
    init(nan payload: UInt32, signaling: Bool) {
        precondition(payload < 2097152, "NaN payload is not encodable.")
        self.init(bitPattern: Float.infinity.bitPattern | (signaling ? 2097152 : 4194304) | payload)
    }
    static var radix: Int { return 2 }
    static var nan: Float { return Float(bitPattern: 0x7fc00000) }
    static var signalingNaN: Float { return Float(bitPattern: 0x7fa00000) }
    static var infinity: Float { return Float(bitPattern: 0x7f800000) }
    static var greatestFiniteMagnitude: Float { return 3.4028234663852886e38 }
    static var leastNormalMagnitude: Float { return 1.1754943508222875e-38 }
    static var leastNonzeroMagnitude: Float { return Float(bitPattern: 1) }
    static var ulpOfOne: Float { return 1.1920928955078125e-07 }
    static var pi: Float { return 3.1415925 }
    static var exponentBitCount: Int { return 8 }
    static var significandBitCount: Int { return 23 }
    @_native("fadd") static func + (lhs: Float, rhs: Float) -> Float
    @_native("fsub") static func - (lhs: Float, rhs: Float) -> Float
    @_native("fmul") static func * (lhs: Float, rhs: Float) -> Float
    @_native("fdiv") static func / (lhs: Float, rhs: Float) -> Float
    @_native("fneg") static prefix func - (x: Float) -> Float
    @_native("feq") static func == (lhs: Float, rhs: Float) -> Bool
    @_native("fne") static func != (lhs: Float, rhs: Float) -> Bool
    @_native("flt") static func < (lhs: Float, rhs: Float) -> Bool
    @_native("fle") static func <= (lhs: Float, rhs: Float) -> Bool
    @_native("fgt") static func > (lhs: Float, rhs: Float) -> Bool
    @_native("fge") static func >= (lhs: Float, rhs: Float) -> Bool
    @inline(__always) static func += (lhs: inout Float, rhs: Float) { lhs = lhs + rhs }
    @inline(__always) static func -= (lhs: inout Float, rhs: Float) { lhs = lhs - rhs }
    @inline(__always) static func *= (lhs: inout Float, rhs: Float) { lhs = lhs * rhs }
    @inline(__always) static func /= (lhs: inout Float, rhs: Float) { lhs = lhs / rhs }
    @_native("fsqrt") func squareRoot() -> Float
    @_native("fabs") var magnitude: Float { get }
    @_native("fmin") static func minimum(_ x: Float, _ y: Float) -> Float
    @_native("fmax") static func maximum(_ x: Float, _ y: Float) -> Float
    mutating func formSquareRoot() { self = squareRoot() }
    mutating func negate() { self = -self }
    func remainder(dividingBy other: Float) -> Float { return Float(_ieeeRemainder(Double(self), Double(other))) }
    func truncatingRemainder(dividingBy other: Float) -> Float { return Float(_fmod(Double(self), Double(other))) }
    mutating func formRemainder(dividingBy other: Float) { self = remainder(dividingBy: other) }
    mutating func formTruncatingRemainder(dividingBy other: Float) { self = truncatingRemainder(dividingBy: other) }
    func addingProduct(_ lhs: Float, _ rhs: Float) -> Float { return Float(_fma(Double(lhs), Double(rhs), Double(self))) }
    mutating func addProduct(_ lhs: Float, _ rhs: Float) { self = addingProduct(lhs, rhs) }
    func rounded(_ rule: FloatingPointRoundingRule) -> Float { return Float(_rounded(Double(self), rule)) }
    mutating func round(_ rule: FloatingPointRoundingRule) { self = rounded(rule) }
    var sign: FloatingPointSign { return bitPattern >> 31 == 0 ? .plus : .minus }
    var exponentBitPattern: UInt { return UInt(bitPattern >> 23) & 255 }
    var significandBitPattern: UInt32 { return bitPattern & 8388607 }
    var exponent: Int {
        if self == 0 { return Int.min }
        if !isFinite { return Int.max }
        if exponentBitPattern == 0 { return -149 + (31 - significandBitPattern.leadingZeroBitCount) }
        return Int(exponentBitPattern) - 127
    }
    var significand: Float {
        if self == 0 || !isFinite { return magnitude }
        return Float(_scale(Double(magnitude), 0 - exponent))
    }
    var ulp: Float {
        if !isFinite { return .nan }
        if exponentBitPattern == 0 { return .leastNonzeroMagnitude }
        return (Float(bitPattern: magnitude.bitPattern ^ 1) - magnitude).magnitude
    }
    var binade: Float { return isFinite ? Float(sign: sign, exponent: exponent, significand: 1) : Float.nan }
    var significandWidth: Int {
        if isNormal { return significandBitPattern == 0 ? 0 : 23 - significandBitPattern.trailingZeroBitCount }
        if !isSubnormal { return -1 }
        return 31 - significandBitPattern.trailingZeroBitCount - significandBitPattern.leadingZeroBitCount
    }
    var nextUp: Float {
        if isNaN || self == .infinity { return self }
        if self == 0 { return .leastNonzeroMagnitude }
        return Float(bitPattern: self < 0 ? bitPattern - 1 : bitPattern + 1)
    }
    var nextDown: Float { return -(-self).nextUp }
    func isEqual(to other: Float) -> Bool { return self == other }
    func isLess(than other: Float) -> Bool { return self < other }
    func isLessThanOrEqualTo(_ other: Float) -> Bool { return self <= other }
    func isTotallyOrdered(belowOrEqualTo other: Float) -> Bool { return self <= other }
    var isNormal: Bool { return isFinite && exponentBitPattern != 0 }
    var isFinite: Bool { return exponentBitPattern != 255 }
    var isZero: Bool { return self == 0 }
    var isSubnormal: Bool { return exponentBitPattern == 0 && significandBitPattern != 0 }
    var isInfinite: Bool { return magnitude == .infinity }
    var isNaN: Bool { return self != self }
    var isSignalingNaN: Bool { return isNaN && bitPattern & 4194304 == 0 }
    var isCanonical: Bool { return true }
    var floatingPointClass: FloatingPointClassification {
        if isNaN { return isSignalingNaN ? .signalingNaN : .quietNaN }
        if isInfinite { return sign == .minus ? .negativeInfinity : .positiveInfinity }
        if isZero { return sign == .minus ? .negativeZero : .positiveZero }
        if isSubnormal { return sign == .minus ? .negativeSubnormal : .positiveSubnormal }
        return sign == .minus ? .negativeNormal : .positiveNormal
    }
    func hash(into hasher: inout Hasher) { hasher._feed(UInt64((self == 0 ? 0 : self).bitPattern)) }
    func advanced(by n: Float) -> Float { return self + n }
    func distance(to other: Float) -> Float { return other - self }
    func write<Target: TextOutputStream>(to target: inout Target) { target.write(description) }
    var description: String { return _textOf(self) }
    var debugDescription: String { return isNaN ? _textOfNaN(sign == .minus, isSignalingNaN, UInt64(significandBitPattern & 2097151)) : description }
    init?(_ text: String) {
        var bits: UInt64 = 0
        guard _readReal(text, 4, &bits) else { return nil }
        self.init(bitPattern: UInt32(truncatingIfNeeded: bits))
    }
    init?<S: StringProtocol>(_ text: S) { self.init(String(text)) }
    var _varArg: (Int, UInt64) { return (1, Double(self).bitPattern) }
    init(from decoder: any Decoder) throws { self = Float(try decoder.singleValueContainer().decode(Float.self)) }
    func encode(to encoder: any Encoder) throws { var c = encoder.singleValueContainer(); try c.encode(self) }
}

@frozen @_native("f16") struct Float16: BinaryFloatingPoint, LosslessStringConvertible, CustomDebugStringConvertible, TextOutputStreamable, Codable, _ExpressibleByBuiltinIntegerLiteral {
    typealias FloatLiteralType = Float16
    typealias IntegerLiteralType = Float16
    typealias RawExponent = UInt
    typealias RawSignificand = UInt16
    typealias Exponent = Int
    typealias Magnitude = Float16
    typealias Stride = Float16
    typealias NativeType = Double
    @_native("same") init(floatLiteral value: Float16)
    @_native("same") init(integerLiteral value: Float16)
    @_native("same") init(_ value: Float16)
    @_native("convert_float") init(_ value: Double)
    @_native("convert_float") init(_ value: Float)
    @_native("convert_float") init(_ value: CGFloat)
    @_native("zero") init()
    @_native("from_int") init<T: BinaryInteger>(_ source: T)
    @_native("convert_float") init<T: BinaryFloatingPoint>(_ source: T)
    @_native("same") init(bitPattern: UInt16)
    @_native("same") var bitPattern: UInt16 { get }
    init?<T: BinaryInteger>(exactly source: T) {
        let made = Float16(source)
        if !_fitsInteger(Double(made), -9223372036854775808.0, 18446744073709551616.0) || T(made) != source { return nil }
        self = made
    }
    init?<T: BinaryFloatingPoint>(exactly source: T) {
        let made = Float16(source)
        if T(made) != source { return nil }
        self = made
    }
    init(sign: FloatingPointSign, exponentBitPattern: UInt, significandBitPattern: UInt16) {
        self.init(bitPattern: ((sign == .minus ? 1 : 0) as UInt16) << 15 | UInt16(exponentBitPattern) << 10 | significandBitPattern)
    }
    init(sign: FloatingPointSign, exponent: Int, significand: Float16) {
        self = Float16(_scale(Double(significand), exponent))
        if sign == .minus { self = -self }
    }
    init(signOf: Float16, magnitudeOf: Float16) { self = signOf.sign == magnitudeOf.sign ? magnitudeOf : -magnitudeOf }
    init(nan payload: UInt16, signaling: Bool) {
        precondition(payload < 256, "NaN payload is not encodable.")
        self.init(bitPattern: Float16.infinity.bitPattern | (signaling ? 256 : 512) | payload)
    }
    static var radix: Int { return 2 }
    static var nan: Float16 { return Float16(bitPattern: 0x7e00) }
    static var signalingNaN: Float16 { return Float16(bitPattern: 0x7d00) }
    static var infinity: Float16 { return Float16(bitPattern: 0x7c00) }
    static var greatestFiniteMagnitude: Float16 { return 65504.0 }
    static var leastNormalMagnitude: Float16 { return 6.103515625e-05 }
    static var leastNonzeroMagnitude: Float16 { return Float16(bitPattern: 1) }
    static var ulpOfOne: Float16 { return 0.0009765625 }
    static var pi: Float16 { return 3.140625 }
    static var exponentBitCount: Int { return 5 }
    static var significandBitCount: Int { return 10 }
    @_native("fadd") static func + (lhs: Float16, rhs: Float16) -> Float16
    @_native("fsub") static func - (lhs: Float16, rhs: Float16) -> Float16
    @_native("fmul") static func * (lhs: Float16, rhs: Float16) -> Float16
    @_native("fdiv") static func / (lhs: Float16, rhs: Float16) -> Float16
    @_native("fneg") static prefix func - (x: Float16) -> Float16
    @_native("feq") static func == (lhs: Float16, rhs: Float16) -> Bool
    @_native("fne") static func != (lhs: Float16, rhs: Float16) -> Bool
    @_native("flt") static func < (lhs: Float16, rhs: Float16) -> Bool
    @_native("fle") static func <= (lhs: Float16, rhs: Float16) -> Bool
    @_native("fgt") static func > (lhs: Float16, rhs: Float16) -> Bool
    @_native("fge") static func >= (lhs: Float16, rhs: Float16) -> Bool
    @inline(__always) static func += (lhs: inout Float16, rhs: Float16) { lhs = lhs + rhs }
    @inline(__always) static func -= (lhs: inout Float16, rhs: Float16) { lhs = lhs - rhs }
    @inline(__always) static func *= (lhs: inout Float16, rhs: Float16) { lhs = lhs * rhs }
    @inline(__always) static func /= (lhs: inout Float16, rhs: Float16) { lhs = lhs / rhs }
    @_native("fsqrt") func squareRoot() -> Float16
    @_native("fabs") var magnitude: Float16 { get }
    @_native("fmin") static func minimum(_ x: Float16, _ y: Float16) -> Float16
    @_native("fmax") static func maximum(_ x: Float16, _ y: Float16) -> Float16
    mutating func formSquareRoot() { self = squareRoot() }
    mutating func negate() { self = -self }
    func remainder(dividingBy other: Float16) -> Float16 { return Float16(_ieeeRemainder(Double(self), Double(other))) }
    func truncatingRemainder(dividingBy other: Float16) -> Float16 { return Float16(_fmod(Double(self), Double(other))) }
    mutating func formRemainder(dividingBy other: Float16) { self = remainder(dividingBy: other) }
    mutating func formTruncatingRemainder(dividingBy other: Float16) { self = truncatingRemainder(dividingBy: other) }
    func addingProduct(_ lhs: Float16, _ rhs: Float16) -> Float16 { return Float16(_fma(Double(lhs), Double(rhs), Double(self))) }
    mutating func addProduct(_ lhs: Float16, _ rhs: Float16) { self = addingProduct(lhs, rhs) }
    func rounded(_ rule: FloatingPointRoundingRule) -> Float16 { return Float16(_rounded(Double(self), rule)) }
    mutating func round(_ rule: FloatingPointRoundingRule) { self = rounded(rule) }
    var sign: FloatingPointSign { return bitPattern >> 15 == 0 ? .plus : .minus }
    var exponentBitPattern: UInt { return UInt(bitPattern >> 10) & 31 }
    var significandBitPattern: UInt16 { return bitPattern & 1023 }
    var exponent: Int {
        if self == 0 { return Int.min }
        if !isFinite { return Int.max }
        if exponentBitPattern == 0 { return -24 + (15 - significandBitPattern.leadingZeroBitCount) }
        return Int(exponentBitPattern) - 15
    }
    var significand: Float16 {
        if self == 0 || !isFinite { return magnitude }
        return Float16(_scale(Double(magnitude), 0 - exponent))
    }
    var ulp: Float16 {
        if !isFinite { return .nan }
        if exponentBitPattern == 0 { return .leastNonzeroMagnitude }
        return (Float16(bitPattern: magnitude.bitPattern ^ 1) - magnitude).magnitude
    }
    var binade: Float16 { return isFinite ? Float16(sign: sign, exponent: exponent, significand: 1) : Float16.nan }
    var significandWidth: Int {
        if isNormal { return significandBitPattern == 0 ? 0 : 10 - significandBitPattern.trailingZeroBitCount }
        if !isSubnormal { return -1 }
        return 15 - significandBitPattern.trailingZeroBitCount - significandBitPattern.leadingZeroBitCount
    }
    var nextUp: Float16 {
        if isNaN || self == .infinity { return self }
        if self == 0 { return .leastNonzeroMagnitude }
        return Float16(bitPattern: self < 0 ? bitPattern - 1 : bitPattern + 1)
    }
    var nextDown: Float16 { return -(-self).nextUp }
    func isEqual(to other: Float16) -> Bool { return self == other }
    func isLess(than other: Float16) -> Bool { return self < other }
    func isLessThanOrEqualTo(_ other: Float16) -> Bool { return self <= other }
    func isTotallyOrdered(belowOrEqualTo other: Float16) -> Bool { return self <= other }
    var isNormal: Bool { return isFinite && exponentBitPattern != 0 }
    var isFinite: Bool { return exponentBitPattern != 31 }
    var isZero: Bool { return self == 0 }
    var isSubnormal: Bool { return exponentBitPattern == 0 && significandBitPattern != 0 }
    var isInfinite: Bool { return magnitude == .infinity }
    var isNaN: Bool { return self != self }
    var isSignalingNaN: Bool { return isNaN && bitPattern & 512 == 0 }
    var isCanonical: Bool { return true }
    var floatingPointClass: FloatingPointClassification {
        if isNaN { return isSignalingNaN ? .signalingNaN : .quietNaN }
        if isInfinite { return sign == .minus ? .negativeInfinity : .positiveInfinity }
        if isZero { return sign == .minus ? .negativeZero : .positiveZero }
        if isSubnormal { return sign == .minus ? .negativeSubnormal : .positiveSubnormal }
        return sign == .minus ? .negativeNormal : .positiveNormal
    }
    func hash(into hasher: inout Hasher) { hasher._feed(UInt64((self == 0 ? 0 : self).bitPattern)) }
    func advanced(by n: Float16) -> Float16 { return self + n }
    func distance(to other: Float16) -> Float16 { return other - self }
    func write<Target: TextOutputStream>(to target: inout Target) { target.write(description) }
    var description: String { return _textOf(self) }
    var debugDescription: String { return isNaN ? _textOfNaN(sign == .minus, isSignalingNaN, UInt64(significandBitPattern & 255)) : description }
    init?(_ text: String) {
        var bits: UInt64 = 0
        guard _readReal(text, 2, &bits) else { return nil }
        self.init(bitPattern: UInt16(truncatingIfNeeded: bits))
    }
    init?<S: StringProtocol>(_ text: S) { self.init(String(text)) }

    init(from decoder: any Decoder) throws { self = Float16(try decoder.singleValueContainer().decode(Float.self)) }
    func encode(to encoder: any Encoder) throws { var c = encoder.singleValueContainer(); try c.encode(Float(self)) }
}

@frozen @_native("f64") struct CGFloat: BinaryFloatingPoint, LosslessStringConvertible, CustomDebugStringConvertible, CVarArg, Codable, _ExpressibleByBuiltinIntegerLiteral {
    typealias FloatLiteralType = CGFloat
    typealias IntegerLiteralType = CGFloat
    typealias RawExponent = UInt
    typealias RawSignificand = UInt64
    typealias Exponent = Int
    typealias Magnitude = CGFloat
    typealias Stride = CGFloat
    typealias NativeType = Double
    @_native("same") init(floatLiteral value: CGFloat)
    @_native("same") init(integerLiteral value: CGFloat)
    @_native("same") init(_ value: CGFloat)
    @_native("convert_float") init(_ value: Double)
    @_native("convert_float") init(_ value: Float)
    @_native("convert_float") init(_ value: Float16)
    @_native("zero") init()
    @_native("from_int") init<T: BinaryInteger>(_ source: T)
    @_native("convert_float") init<T: BinaryFloatingPoint>(_ source: T)
    @_native("from_bits") init(bitPattern: UInt64)
    @_native("to_bits") var bitPattern: UInt64 { get }
    init?<T: BinaryInteger>(exactly source: T) {
        let made = CGFloat(source)
        if !_fitsInteger(Double(made), -9223372036854775808.0, 18446744073709551616.0) || T(made) != source { return nil }
        self = made
    }
    init?<T: BinaryFloatingPoint>(exactly source: T) {
        let made = CGFloat(source)
        if T(made) != source { return nil }
        self = made
    }
    init(sign: FloatingPointSign, exponentBitPattern: UInt, significandBitPattern: UInt64) {
        self.init(bitPattern: ((sign == .minus ? 1 : 0) as UInt64) << 63 | UInt64(exponentBitPattern) << 52 | significandBitPattern)
    }
    init(sign: FloatingPointSign, exponent: Int, significand: CGFloat) {
        self = CGFloat(_scale(Double(significand), exponent))
        if sign == .minus { self = -self }
    }
    init(signOf: CGFloat, magnitudeOf: CGFloat) { self = signOf.sign == magnitudeOf.sign ? magnitudeOf : -magnitudeOf }
    init(nan payload: UInt64, signaling: Bool) {
        precondition(payload < 1125899906842624, "NaN payload is not encodable.")
        self.init(bitPattern: CGFloat.infinity.bitPattern | (signaling ? 1125899906842624 : 2251799813685248) | payload)
    }
    static var radix: Int { return 2 }
    static var nan: CGFloat { return CGFloat(bitPattern: 0x7ff8000000000000) }
    static var signalingNaN: CGFloat { return CGFloat(bitPattern: 0x7ff4000000000000) }
    static var infinity: CGFloat { return CGFloat(bitPattern: 0x7ff0000000000000) }
    static var greatestFiniteMagnitude: CGFloat { return 1.7976931348623157e308 }
    static var leastNormalMagnitude: CGFloat { return 2.2250738585072014e-308 }
    static var leastNonzeroMagnitude: CGFloat { return CGFloat(bitPattern: 1) }
    static var ulpOfOne: CGFloat { return 2.220446049250313e-16 }
    static var pi: CGFloat { return 3.141592653589793 }
    static var exponentBitCount: Int { return 11 }
    static var significandBitCount: Int { return 52 }
    @_native("fadd") static func + (lhs: CGFloat, rhs: CGFloat) -> CGFloat
    @_native("fsub") static func - (lhs: CGFloat, rhs: CGFloat) -> CGFloat
    @_native("fmul") static func * (lhs: CGFloat, rhs: CGFloat) -> CGFloat
    @_native("fdiv") static func / (lhs: CGFloat, rhs: CGFloat) -> CGFloat
    @_native("fneg") static prefix func - (x: CGFloat) -> CGFloat
    @_native("feq") static func == (lhs: CGFloat, rhs: CGFloat) -> Bool
    @_native("fne") static func != (lhs: CGFloat, rhs: CGFloat) -> Bool
    @_native("flt") static func < (lhs: CGFloat, rhs: CGFloat) -> Bool
    @_native("fle") static func <= (lhs: CGFloat, rhs: CGFloat) -> Bool
    @_native("fgt") static func > (lhs: CGFloat, rhs: CGFloat) -> Bool
    @_native("fge") static func >= (lhs: CGFloat, rhs: CGFloat) -> Bool
    @inline(__always) static func += (lhs: inout CGFloat, rhs: CGFloat) { lhs = lhs + rhs }
    @inline(__always) static func -= (lhs: inout CGFloat, rhs: CGFloat) { lhs = lhs - rhs }
    @inline(__always) static func *= (lhs: inout CGFloat, rhs: CGFloat) { lhs = lhs * rhs }
    @inline(__always) static func /= (lhs: inout CGFloat, rhs: CGFloat) { lhs = lhs / rhs }
    @_native("fsqrt") func squareRoot() -> CGFloat
    @_native("fabs") var magnitude: CGFloat { get }
    @_native("fmin") static func minimum(_ x: CGFloat, _ y: CGFloat) -> CGFloat
    @_native("fmax") static func maximum(_ x: CGFloat, _ y: CGFloat) -> CGFloat
    mutating func formSquareRoot() { self = squareRoot() }
    mutating func negate() { self = -self }
    func remainder(dividingBy other: CGFloat) -> CGFloat { return CGFloat(_ieeeRemainder(Double(self), Double(other))) }
    func truncatingRemainder(dividingBy other: CGFloat) -> CGFloat { return CGFloat(_fmod(Double(self), Double(other))) }
    mutating func formRemainder(dividingBy other: CGFloat) { self = remainder(dividingBy: other) }
    mutating func formTruncatingRemainder(dividingBy other: CGFloat) { self = truncatingRemainder(dividingBy: other) }
    func addingProduct(_ lhs: CGFloat, _ rhs: CGFloat) -> CGFloat { return CGFloat(_fma(Double(lhs), Double(rhs), Double(self))) }
    mutating func addProduct(_ lhs: CGFloat, _ rhs: CGFloat) { self = addingProduct(lhs, rhs) }
    func rounded(_ rule: FloatingPointRoundingRule) -> CGFloat { return CGFloat(_rounded(Double(self), rule)) }
    mutating func round(_ rule: FloatingPointRoundingRule) { self = rounded(rule) }
    var sign: FloatingPointSign { return bitPattern >> 63 == 0 ? .plus : .minus }
    var exponentBitPattern: UInt { return UInt(bitPattern >> 52) & 2047 }
    var significandBitPattern: UInt64 { return bitPattern & 4503599627370495 }
    var exponent: Int {
        if self == 0 { return Int.min }
        if !isFinite { return Int.max }
        if exponentBitPattern == 0 { return -1074 + (63 - significandBitPattern.leadingZeroBitCount) }
        return Int(exponentBitPattern) - 1023
    }
    var significand: CGFloat {
        if self == 0 || !isFinite { return magnitude }
        return CGFloat(_scale(Double(magnitude), 0 - exponent))
    }
    var ulp: CGFloat {
        if !isFinite { return .nan }
        if exponentBitPattern == 0 { return .leastNonzeroMagnitude }
        return (CGFloat(bitPattern: magnitude.bitPattern ^ 1) - magnitude).magnitude
    }
    var binade: CGFloat { return isFinite ? CGFloat(sign: sign, exponent: exponent, significand: 1) : CGFloat.nan }
    var significandWidth: Int {
        if isNormal { return significandBitPattern == 0 ? 0 : 52 - significandBitPattern.trailingZeroBitCount }
        if !isSubnormal { return -1 }
        return 63 - significandBitPattern.trailingZeroBitCount - significandBitPattern.leadingZeroBitCount
    }
    var nextUp: CGFloat {
        if isNaN || self == .infinity { return self }
        if self == 0 { return .leastNonzeroMagnitude }
        return CGFloat(bitPattern: self < 0 ? bitPattern - 1 : bitPattern + 1)
    }
    var nextDown: CGFloat { return -(-self).nextUp }
    func isEqual(to other: CGFloat) -> Bool { return self == other }
    func isLess(than other: CGFloat) -> Bool { return self < other }
    func isLessThanOrEqualTo(_ other: CGFloat) -> Bool { return self <= other }
    func isTotallyOrdered(belowOrEqualTo other: CGFloat) -> Bool { return self <= other }
    var isNormal: Bool { return isFinite && exponentBitPattern != 0 }
    var isFinite: Bool { return exponentBitPattern != 2047 }
    var isZero: Bool { return self == 0 }
    var isSubnormal: Bool { return exponentBitPattern == 0 && significandBitPattern != 0 }
    var isInfinite: Bool { return magnitude == .infinity }
    var isNaN: Bool { return self != self }
    var isSignalingNaN: Bool { return isNaN && bitPattern & 2251799813685248 == 0 }
    var isCanonical: Bool { return true }
    var floatingPointClass: FloatingPointClassification {
        if isNaN { return isSignalingNaN ? .signalingNaN : .quietNaN }
        if isInfinite { return sign == .minus ? .negativeInfinity : .positiveInfinity }
        if isZero { return sign == .minus ? .negativeZero : .positiveZero }
        if isSubnormal { return sign == .minus ? .negativeSubnormal : .positiveSubnormal }
        return sign == .minus ? .negativeNormal : .positiveNormal
    }
    func hash(into hasher: inout Hasher) { hasher._feed(UInt64((self == 0 ? 0 : self).bitPattern)) }
    func advanced(by n: CGFloat) -> CGFloat { return self + n }
    func distance(to other: CGFloat) -> CGFloat { return other - self }
    func write<Target: TextOutputStream>(to target: inout Target) { target.write(description) }
    var description: String { return _textOf(Double(self)) }
    var debugDescription: String { return isNaN ? _textOfNaN(sign == .minus, isSignalingNaN, UInt64(significandBitPattern & 1125899906842623)) : description }
    init?(_ text: String) {
        var bits: UInt64 = 0
        guard _readReal(text, 8, &bits) else { return nil }
        self.init(bitPattern: UInt64(truncatingIfNeeded: bits))
    }
    init?<S: StringProtocol>(_ text: S) { self.init(String(text)) }
    var _varArg: (Int, UInt64) { return (1, Double(self).bitPattern) }
    init(from decoder: any Decoder) throws { self = CGFloat(try decoder.singleValueContainer().decode(Double.self)) }
    func encode(to encoder: any Encoder) throws { var c = encoder.singleValueContainer(); try c.encode(Double(self)) }
    var native: Double { return Double(self) }
}
