// Written by numbers.py

@frozen @_native("i64") struct Int: FixedWidthInteger, SignedInteger, _ExpressibleByBuiltinIntegerLiteral, CVarArg {
    typealias IntegerLiteralType = Int
    typealias Magnitude = UInt
    typealias Stride = Int
    typealias Words = [UInt]
    @_native("same") init(integerLiteral value: Int)
    @_native("same") init(_ value: Int)
    @_native("zero") init()
    @_native("convert") init<T: BinaryInteger>(_ source: T)
    @_native("from_float") init<T: BinaryFloatingPoint>(_ source: T)
    @_native("truncate") init<T: BinaryInteger>(truncatingIfNeeded source: T)
    @_native("clamp") init<T: BinaryInteger>(clamping source: T)
    init?<T: BinaryInteger>(exactly source: T) {
        let made = Int(truncatingIfNeeded: source)
        if made != source || (made < 0) != (source < 0) { return nil }
        self = made
    }
    init?<T: BinaryFloatingPoint>(exactly source: T) {
        if !_fitsInteger(Double(source), -9.223372036854776e+18, 9.223372036854776e+18) { return nil }
        self.init(source)
    }
    init(_truncatingBits bits: UInt) { self.init(truncatingIfNeeded: bits) }
    static var bitWidth: Int { return 64 }
    static var min: Int { return -9223372036854775808 }
    static var max: Int { return 9223372036854775807 }
    static var isSigned: Bool { return true }
    @_native("add") static func + (lhs: Int, rhs: Int) -> Int
    @_native("sub") static func - (lhs: Int, rhs: Int) -> Int
    @_native("mul") static func * (lhs: Int, rhs: Int) -> Int
    @_native("div") static func / (lhs: Int, rhs: Int) -> Int
    @_native("rem") static func % (lhs: Int, rhs: Int) -> Int
    @_native("wrap_add") static func &+ (lhs: Int, rhs: Int) -> Int
    @_native("wrap_sub") static func &- (lhs: Int, rhs: Int) -> Int
    @_native("wrap_mul") static func &* (lhs: Int, rhs: Int) -> Int
    @_native("and") static func & (lhs: Int, rhs: Int) -> Int
    @_native("or") static func | (lhs: Int, rhs: Int) -> Int
    @_native("xor") static func ^ (lhs: Int, rhs: Int) -> Int
    @_native("not") static prefix func ~ (x: Int) -> Int
    @_native("shl") static func &<< (lhs: Int, rhs: Int) -> Int
    @_native("shr") static func &>> (lhs: Int, rhs: Int) -> Int
    @_native("eq") static func == (lhs: Int, rhs: Int) -> Bool
    @_native("ne") static func != (lhs: Int, rhs: Int) -> Bool
    @_native("lt") static func < (lhs: Int, rhs: Int) -> Bool
    @_native("le") static func <= (lhs: Int, rhs: Int) -> Bool
    @_native("gt") static func > (lhs: Int, rhs: Int) -> Bool
    @_native("ge") static func >= (lhs: Int, rhs: Int) -> Bool
    @inline(__always) static func += (lhs: inout Int, rhs: Int) { lhs = lhs + rhs }
    @inline(__always) static func -= (lhs: inout Int, rhs: Int) { lhs = lhs - rhs }
    @inline(__always) static func *= (lhs: inout Int, rhs: Int) { lhs = lhs * rhs }
    @inline(__always) static func /= (lhs: inout Int, rhs: Int) { lhs = lhs / rhs }
    @inline(__always) static func %= (lhs: inout Int, rhs: Int) { lhs = lhs % rhs }
    @inline(__always) static func &= (lhs: inout Int, rhs: Int) { lhs = lhs & rhs }
    @inline(__always) static func |= (lhs: inout Int, rhs: Int) { lhs = lhs | rhs }
    @inline(__always) static func ^= (lhs: inout Int, rhs: Int) { lhs = lhs ^ rhs }
    @inline(__always) static func &<<= (lhs: inout Int, rhs: Int) { lhs = lhs &<< rhs }
    @inline(__always) static func &>>= (lhs: inout Int, rhs: Int) { lhs = lhs &>> rhs }
    @_native("popcount") var nonzeroBitCount: Int { get }
    @_native("clz") var leadingZeroBitCount: Int { get }
    @_native("ctz") var trailingZeroBitCount: Int { get }
    @_native("byteswap") var byteSwapped: Int { get }
    @_native("add_flag") func addingReportingOverflow(_ rhs: Int) -> (partialValue: Int, overflow: Bool)
    @_native("sub_flag") func subtractingReportingOverflow(_ rhs: Int) -> (partialValue: Int, overflow: Bool)
    @_native("mul_flag") func multipliedReportingOverflow(by rhs: Int) -> (partialValue: Int, overflow: Bool)
    func dividedReportingOverflow(by rhs: Int) -> (partialValue: Int, overflow: Bool) {
        if rhs == 0 { return (self, true) }
        if self == Int.min && rhs == -1 { return (self, true) }
        return (self / rhs, false)
    }
    func remainderReportingOverflow(dividingBy rhs: Int) -> (partialValue: Int, overflow: Bool) {
        if rhs == 0 { return (self, true) }
        if self == Int.min && rhs == -1 { return (0, true) }
        return (self % rhs, false)
    }
    var magnitude: UInt { return UInt(truncatingIfNeeded: self < 0 ? 0 &- self : self) }
    func hash(into hasher: inout Hasher) { hasher._feed(UInt64(truncatingIfNeeded: self)) }
    func advanced(by n: Int) -> Int { return self + Int(n) }
    func distance(to other: Int) -> Int { return Int(other) - Int(self) }
    var words: [UInt] { return [UInt(truncatingIfNeeded: self)] }
    var description: String { return _textOf(Int64(self)) }
    init?(_ text: String) { self.init(text, radix: 10) }
    var _varArg: (Int, UInt64) { return (0, UInt64(truncatingIfNeeded: self)) }
    init(from decoder: any Decoder) throws { self = try decoder.singleValueContainer().decode(Int.self) }
    func encode(to encoder: any Encoder) throws { var c = encoder.singleValueContainer(); try c.encode(self) }
    init(bigEndian value: Int) { self = value.byteSwapped }
    init(littleEndian value: Int) { self = value }
    var bigEndian: Int { return byteSwapped }
    var littleEndian: Int { return self }
    @_native("neg") static prefix func - (x: Int) -> Int
    func signum() -> Int { return self < 0 ? -1 : (self == 0 ? 0 : 1) }
    @_native("same_bits") init(bitPattern x: UInt)
    init(bitPattern pointer: OpaquePointer?) { self = Int(bitPattern: _bits(pointer, UInt.self)) }
    init(bitPattern pointer: UnsafeRawPointer?) { self = Int(bitPattern: _bits(pointer, UInt.self)) }
    init(bitPattern pointer: UnsafeMutableRawPointer?) { self = Int(bitPattern: _bits(pointer, UInt.self)) }
    init<P>(bitPattern pointer: UnsafePointer<P>?) { self = Int(bitPattern: _bits(pointer, UInt.self)) }
    init<P>(bitPattern pointer: UnsafeMutablePointer<P>?) { self = Int(bitPattern: _bits(pointer, UInt.self)) }
}

@frozen @_native("u64") struct UInt: FixedWidthInteger, UnsignedInteger, _ExpressibleByBuiltinIntegerLiteral, CVarArg {
    typealias IntegerLiteralType = UInt
    typealias Magnitude = UInt
    typealias Stride = Int
    typealias Words = [UInt]
    @_native("same") init(integerLiteral value: UInt)
    @_native("same") init(_ value: UInt)
    @_native("zero") init()
    @_native("convert") init<T: BinaryInteger>(_ source: T)
    @_native("from_float") init<T: BinaryFloatingPoint>(_ source: T)
    @_native("truncate") init<T: BinaryInteger>(truncatingIfNeeded source: T)
    @_native("clamp") init<T: BinaryInteger>(clamping source: T)
    init?<T: BinaryInteger>(exactly source: T) {
        let made = UInt(truncatingIfNeeded: source)
        if made != source || (made < 0) != (source < 0) { return nil }
        self = made
    }
    init?<T: BinaryFloatingPoint>(exactly source: T) {
        if !_fitsInteger(Double(source), 0.0, 1.8446744073709552e+19) { return nil }
        self.init(source)
    }
    init(_truncatingBits bits: UInt) { self.init(truncatingIfNeeded: bits) }
    static var bitWidth: Int { return 64 }
    static var min: UInt { return 0 }
    static var max: UInt { return 18446744073709551615 }
    static var isSigned: Bool { return false }
    @_native("add") static func + (lhs: UInt, rhs: UInt) -> UInt
    @_native("sub") static func - (lhs: UInt, rhs: UInt) -> UInt
    @_native("mul") static func * (lhs: UInt, rhs: UInt) -> UInt
    @_native("div") static func / (lhs: UInt, rhs: UInt) -> UInt
    @_native("rem") static func % (lhs: UInt, rhs: UInt) -> UInt
    @_native("wrap_add") static func &+ (lhs: UInt, rhs: UInt) -> UInt
    @_native("wrap_sub") static func &- (lhs: UInt, rhs: UInt) -> UInt
    @_native("wrap_mul") static func &* (lhs: UInt, rhs: UInt) -> UInt
    @_native("and") static func & (lhs: UInt, rhs: UInt) -> UInt
    @_native("or") static func | (lhs: UInt, rhs: UInt) -> UInt
    @_native("xor") static func ^ (lhs: UInt, rhs: UInt) -> UInt
    @_native("not") static prefix func ~ (x: UInt) -> UInt
    @_native("shl") static func &<< (lhs: UInt, rhs: UInt) -> UInt
    @_native("shr") static func &>> (lhs: UInt, rhs: UInt) -> UInt
    @_native("eq") static func == (lhs: UInt, rhs: UInt) -> Bool
    @_native("ne") static func != (lhs: UInt, rhs: UInt) -> Bool
    @_native("lt") static func < (lhs: UInt, rhs: UInt) -> Bool
    @_native("le") static func <= (lhs: UInt, rhs: UInt) -> Bool
    @_native("gt") static func > (lhs: UInt, rhs: UInt) -> Bool
    @_native("ge") static func >= (lhs: UInt, rhs: UInt) -> Bool
    @inline(__always) static func += (lhs: inout UInt, rhs: UInt) { lhs = lhs + rhs }
    @inline(__always) static func -= (lhs: inout UInt, rhs: UInt) { lhs = lhs - rhs }
    @inline(__always) static func *= (lhs: inout UInt, rhs: UInt) { lhs = lhs * rhs }
    @inline(__always) static func /= (lhs: inout UInt, rhs: UInt) { lhs = lhs / rhs }
    @inline(__always) static func %= (lhs: inout UInt, rhs: UInt) { lhs = lhs % rhs }
    @inline(__always) static func &= (lhs: inout UInt, rhs: UInt) { lhs = lhs & rhs }
    @inline(__always) static func |= (lhs: inout UInt, rhs: UInt) { lhs = lhs | rhs }
    @inline(__always) static func ^= (lhs: inout UInt, rhs: UInt) { lhs = lhs ^ rhs }
    @inline(__always) static func &<<= (lhs: inout UInt, rhs: UInt) { lhs = lhs &<< rhs }
    @inline(__always) static func &>>= (lhs: inout UInt, rhs: UInt) { lhs = lhs &>> rhs }
    @_native("popcount") var nonzeroBitCount: Int { get }
    @_native("clz") var leadingZeroBitCount: Int { get }
    @_native("ctz") var trailingZeroBitCount: Int { get }
    @_native("byteswap") var byteSwapped: UInt { get }
    @_native("add_flag") func addingReportingOverflow(_ rhs: UInt) -> (partialValue: UInt, overflow: Bool)
    @_native("sub_flag") func subtractingReportingOverflow(_ rhs: UInt) -> (partialValue: UInt, overflow: Bool)
    @_native("mul_flag") func multipliedReportingOverflow(by rhs: UInt) -> (partialValue: UInt, overflow: Bool)
    func dividedReportingOverflow(by rhs: UInt) -> (partialValue: UInt, overflow: Bool) {
        if rhs == 0 { return (self, true) }
        
        return (self / rhs, false)
    }
    func remainderReportingOverflow(dividingBy rhs: UInt) -> (partialValue: UInt, overflow: Bool) {
        if rhs == 0 { return (self, true) }
        
        return (self % rhs, false)
    }
    var magnitude: UInt { return self }
    func hash(into hasher: inout Hasher) { hasher._feed(UInt64(truncatingIfNeeded: self)) }
    func advanced(by n: Int) -> UInt { return n < 0 ? self - UInt(0 - n) : self + UInt(n) }
    func distance(to other: UInt) -> Int { return other < self ? 0 - Int(self - other) : Int(other - self) }
    var words: [UInt] { return [UInt(truncatingIfNeeded: self)] }
    var description: String { return _textOf(UInt64(self)) }
    init?(_ text: String) { self.init(text, radix: 10) }
    var _varArg: (Int, UInt64) { return (0, UInt64(truncatingIfNeeded: self)) }
    init(from decoder: any Decoder) throws { self = try decoder.singleValueContainer().decode(UInt.self) }
    func encode(to encoder: any Encoder) throws { var c = encoder.singleValueContainer(); try c.encode(self) }
    init(bigEndian value: UInt) { self = value.byteSwapped }
    init(littleEndian value: UInt) { self = value }
    var bigEndian: UInt { return byteSwapped }
    var littleEndian: UInt { return self }
    @_native("same_bits") init(bitPattern x: Int)
    init(bitPattern pointer: OpaquePointer?) { self = UInt(bitPattern: _bits(pointer, Int.self)) }
    init(bitPattern pointer: UnsafeRawPointer?) { self = UInt(bitPattern: _bits(pointer, Int.self)) }
    init(bitPattern pointer: UnsafeMutableRawPointer?) { self = UInt(bitPattern: _bits(pointer, Int.self)) }
    init<P>(bitPattern pointer: UnsafePointer<P>?) { self = UInt(bitPattern: _bits(pointer, Int.self)) }
    init<P>(bitPattern pointer: UnsafeMutablePointer<P>?) { self = UInt(bitPattern: _bits(pointer, Int.self)) }
}

@frozen @_native("i8") struct Int8: FixedWidthInteger, SignedInteger, _ExpressibleByBuiltinIntegerLiteral, CVarArg {
    typealias IntegerLiteralType = Int8
    typealias Magnitude = UInt8
    typealias Stride = Int
    typealias Words = [UInt]
    @_native("same") init(integerLiteral value: Int8)
    @_native("same") init(_ value: Int8)
    @_native("zero") init()
    @_native("convert") init<T: BinaryInteger>(_ source: T)
    @_native("from_float") init<T: BinaryFloatingPoint>(_ source: T)
    @_native("truncate") init<T: BinaryInteger>(truncatingIfNeeded source: T)
    @_native("clamp") init<T: BinaryInteger>(clamping source: T)
    init?<T: BinaryInteger>(exactly source: T) {
        let made = Int8(truncatingIfNeeded: source)
        if made != source || (made < 0) != (source < 0) { return nil }
        self = made
    }
    init?<T: BinaryFloatingPoint>(exactly source: T) {
        if !_fitsInteger(Double(source), -128.0, 128.0) { return nil }
        self.init(source)
    }
    init(_truncatingBits bits: UInt) { self.init(truncatingIfNeeded: bits) }
    static var bitWidth: Int { return 8 }
    static var min: Int8 { return -128 }
    static var max: Int8 { return 127 }
    static var isSigned: Bool { return true }
    @_native("add") static func + (lhs: Int8, rhs: Int8) -> Int8
    @_native("sub") static func - (lhs: Int8, rhs: Int8) -> Int8
    @_native("mul") static func * (lhs: Int8, rhs: Int8) -> Int8
    @_native("div") static func / (lhs: Int8, rhs: Int8) -> Int8
    @_native("rem") static func % (lhs: Int8, rhs: Int8) -> Int8
    @_native("wrap_add") static func &+ (lhs: Int8, rhs: Int8) -> Int8
    @_native("wrap_sub") static func &- (lhs: Int8, rhs: Int8) -> Int8
    @_native("wrap_mul") static func &* (lhs: Int8, rhs: Int8) -> Int8
    @_native("and") static func & (lhs: Int8, rhs: Int8) -> Int8
    @_native("or") static func | (lhs: Int8, rhs: Int8) -> Int8
    @_native("xor") static func ^ (lhs: Int8, rhs: Int8) -> Int8
    @_native("not") static prefix func ~ (x: Int8) -> Int8
    @_native("shl") static func &<< (lhs: Int8, rhs: Int8) -> Int8
    @_native("shr") static func &>> (lhs: Int8, rhs: Int8) -> Int8
    @_native("eq") static func == (lhs: Int8, rhs: Int8) -> Bool
    @_native("ne") static func != (lhs: Int8, rhs: Int8) -> Bool
    @_native("lt") static func < (lhs: Int8, rhs: Int8) -> Bool
    @_native("le") static func <= (lhs: Int8, rhs: Int8) -> Bool
    @_native("gt") static func > (lhs: Int8, rhs: Int8) -> Bool
    @_native("ge") static func >= (lhs: Int8, rhs: Int8) -> Bool
    @inline(__always) static func += (lhs: inout Int8, rhs: Int8) { lhs = lhs + rhs }
    @inline(__always) static func -= (lhs: inout Int8, rhs: Int8) { lhs = lhs - rhs }
    @inline(__always) static func *= (lhs: inout Int8, rhs: Int8) { lhs = lhs * rhs }
    @inline(__always) static func /= (lhs: inout Int8, rhs: Int8) { lhs = lhs / rhs }
    @inline(__always) static func %= (lhs: inout Int8, rhs: Int8) { lhs = lhs % rhs }
    @inline(__always) static func &= (lhs: inout Int8, rhs: Int8) { lhs = lhs & rhs }
    @inline(__always) static func |= (lhs: inout Int8, rhs: Int8) { lhs = lhs | rhs }
    @inline(__always) static func ^= (lhs: inout Int8, rhs: Int8) { lhs = lhs ^ rhs }
    @inline(__always) static func &<<= (lhs: inout Int8, rhs: Int8) { lhs = lhs &<< rhs }
    @inline(__always) static func &>>= (lhs: inout Int8, rhs: Int8) { lhs = lhs &>> rhs }
    @_native("popcount") var nonzeroBitCount: Int { get }
    @_native("clz") var leadingZeroBitCount: Int { get }
    @_native("ctz") var trailingZeroBitCount: Int { get }
    @_native("byteswap") var byteSwapped: Int8 { get }
    @_native("add_flag") func addingReportingOverflow(_ rhs: Int8) -> (partialValue: Int8, overflow: Bool)
    @_native("sub_flag") func subtractingReportingOverflow(_ rhs: Int8) -> (partialValue: Int8, overflow: Bool)
    @_native("mul_flag") func multipliedReportingOverflow(by rhs: Int8) -> (partialValue: Int8, overflow: Bool)
    func dividedReportingOverflow(by rhs: Int8) -> (partialValue: Int8, overflow: Bool) {
        if rhs == 0 { return (self, true) }
        if self == Int8.min && rhs == -1 { return (self, true) }
        return (self / rhs, false)
    }
    func remainderReportingOverflow(dividingBy rhs: Int8) -> (partialValue: Int8, overflow: Bool) {
        if rhs == 0 { return (self, true) }
        if self == Int8.min && rhs == -1 { return (0, true) }
        return (self % rhs, false)
    }
    var magnitude: UInt8 { return UInt8(truncatingIfNeeded: self < 0 ? 0 &- self : self) }
    func hash(into hasher: inout Hasher) { hasher._feed(UInt64(truncatingIfNeeded: self)) }
    func advanced(by n: Int) -> Int8 { return self + Int8(n) }
    func distance(to other: Int8) -> Int { return Int(other) - Int(self) }
    var words: [UInt] { return [UInt(truncatingIfNeeded: self)] }
    var description: String { return _textOf(Int64(self)) }
    init?(_ text: String) { self.init(text, radix: 10) }
    var _varArg: (Int, UInt64) { return (0, UInt64(truncatingIfNeeded: self)) }
    init(from decoder: any Decoder) throws { self = try decoder.singleValueContainer().decode(Int8.self) }
    func encode(to encoder: any Encoder) throws { var c = encoder.singleValueContainer(); try c.encode(self) }
    init(bigEndian value: Int8) { self = value }
    init(littleEndian value: Int8) { self = value }
    var bigEndian: Int8 { return self }
    var littleEndian: Int8 { return self }
    @_native("neg") static prefix func - (x: Int8) -> Int8
    func signum() -> Int8 { return self < 0 ? -1 : (self == 0 ? 0 : 1) }
    @_native("same_bits") init(bitPattern x: UInt8)
}

@frozen @_native("u8") struct UInt8: FixedWidthInteger, UnsignedInteger, _ExpressibleByBuiltinIntegerLiteral, CVarArg {
    typealias IntegerLiteralType = UInt8
    typealias Magnitude = UInt8
    typealias Stride = Int
    typealias Words = [UInt]
    @_native("same") init(integerLiteral value: UInt8)
    @_native("same") init(_ value: UInt8)
    @_native("zero") init()
    @_native("convert") init<T: BinaryInteger>(_ source: T)
    @_native("from_float") init<T: BinaryFloatingPoint>(_ source: T)
    @_native("truncate") init<T: BinaryInteger>(truncatingIfNeeded source: T)
    @_native("clamp") init<T: BinaryInteger>(clamping source: T)
    init?<T: BinaryInteger>(exactly source: T) {
        let made = UInt8(truncatingIfNeeded: source)
        if made != source || (made < 0) != (source < 0) { return nil }
        self = made
    }
    init?<T: BinaryFloatingPoint>(exactly source: T) {
        if !_fitsInteger(Double(source), 0.0, 256.0) { return nil }
        self.init(source)
    }
    init(_truncatingBits bits: UInt) { self.init(truncatingIfNeeded: bits) }
    static var bitWidth: Int { return 8 }
    static var min: UInt8 { return 0 }
    static var max: UInt8 { return 255 }
    static var isSigned: Bool { return false }
    @_native("add") static func + (lhs: UInt8, rhs: UInt8) -> UInt8
    @_native("sub") static func - (lhs: UInt8, rhs: UInt8) -> UInt8
    @_native("mul") static func * (lhs: UInt8, rhs: UInt8) -> UInt8
    @_native("div") static func / (lhs: UInt8, rhs: UInt8) -> UInt8
    @_native("rem") static func % (lhs: UInt8, rhs: UInt8) -> UInt8
    @_native("wrap_add") static func &+ (lhs: UInt8, rhs: UInt8) -> UInt8
    @_native("wrap_sub") static func &- (lhs: UInt8, rhs: UInt8) -> UInt8
    @_native("wrap_mul") static func &* (lhs: UInt8, rhs: UInt8) -> UInt8
    @_native("and") static func & (lhs: UInt8, rhs: UInt8) -> UInt8
    @_native("or") static func | (lhs: UInt8, rhs: UInt8) -> UInt8
    @_native("xor") static func ^ (lhs: UInt8, rhs: UInt8) -> UInt8
    @_native("not") static prefix func ~ (x: UInt8) -> UInt8
    @_native("shl") static func &<< (lhs: UInt8, rhs: UInt8) -> UInt8
    @_native("shr") static func &>> (lhs: UInt8, rhs: UInt8) -> UInt8
    @_native("eq") static func == (lhs: UInt8, rhs: UInt8) -> Bool
    @_native("ne") static func != (lhs: UInt8, rhs: UInt8) -> Bool
    @_native("lt") static func < (lhs: UInt8, rhs: UInt8) -> Bool
    @_native("le") static func <= (lhs: UInt8, rhs: UInt8) -> Bool
    @_native("gt") static func > (lhs: UInt8, rhs: UInt8) -> Bool
    @_native("ge") static func >= (lhs: UInt8, rhs: UInt8) -> Bool
    @inline(__always) static func += (lhs: inout UInt8, rhs: UInt8) { lhs = lhs + rhs }
    @inline(__always) static func -= (lhs: inout UInt8, rhs: UInt8) { lhs = lhs - rhs }
    @inline(__always) static func *= (lhs: inout UInt8, rhs: UInt8) { lhs = lhs * rhs }
    @inline(__always) static func /= (lhs: inout UInt8, rhs: UInt8) { lhs = lhs / rhs }
    @inline(__always) static func %= (lhs: inout UInt8, rhs: UInt8) { lhs = lhs % rhs }
    @inline(__always) static func &= (lhs: inout UInt8, rhs: UInt8) { lhs = lhs & rhs }
    @inline(__always) static func |= (lhs: inout UInt8, rhs: UInt8) { lhs = lhs | rhs }
    @inline(__always) static func ^= (lhs: inout UInt8, rhs: UInt8) { lhs = lhs ^ rhs }
    @inline(__always) static func &<<= (lhs: inout UInt8, rhs: UInt8) { lhs = lhs &<< rhs }
    @inline(__always) static func &>>= (lhs: inout UInt8, rhs: UInt8) { lhs = lhs &>> rhs }
    @_native("popcount") var nonzeroBitCount: Int { get }
    @_native("clz") var leadingZeroBitCount: Int { get }
    @_native("ctz") var trailingZeroBitCount: Int { get }
    @_native("byteswap") var byteSwapped: UInt8 { get }
    @_native("add_flag") func addingReportingOverflow(_ rhs: UInt8) -> (partialValue: UInt8, overflow: Bool)
    @_native("sub_flag") func subtractingReportingOverflow(_ rhs: UInt8) -> (partialValue: UInt8, overflow: Bool)
    @_native("mul_flag") func multipliedReportingOverflow(by rhs: UInt8) -> (partialValue: UInt8, overflow: Bool)
    func dividedReportingOverflow(by rhs: UInt8) -> (partialValue: UInt8, overflow: Bool) {
        if rhs == 0 { return (self, true) }
        
        return (self / rhs, false)
    }
    func remainderReportingOverflow(dividingBy rhs: UInt8) -> (partialValue: UInt8, overflow: Bool) {
        if rhs == 0 { return (self, true) }
        
        return (self % rhs, false)
    }
    var magnitude: UInt8 { return self }
    func hash(into hasher: inout Hasher) { hasher._feed(UInt64(truncatingIfNeeded: self)) }
    func advanced(by n: Int) -> UInt8 { return n < 0 ? self - UInt8(0 - n) : self + UInt8(n) }
    func distance(to other: UInt8) -> Int { return other < self ? 0 - Int(self - other) : Int(other - self) }
    var words: [UInt] { return [UInt(truncatingIfNeeded: self)] }
    var description: String { return _textOf(UInt64(self)) }
    init?(_ text: String) { self.init(text, radix: 10) }
    var _varArg: (Int, UInt64) { return (0, UInt64(truncatingIfNeeded: self)) }
    init(from decoder: any Decoder) throws { self = try decoder.singleValueContainer().decode(UInt8.self) }
    func encode(to encoder: any Encoder) throws { var c = encoder.singleValueContainer(); try c.encode(self) }
    init(bigEndian value: UInt8) { self = value }
    init(littleEndian value: UInt8) { self = value }
    var bigEndian: UInt8 { return self }
    var littleEndian: UInt8 { return self }
    @_native("same_bits") init(bitPattern x: Int8)
}

@frozen @_native("i16") struct Int16: FixedWidthInteger, SignedInteger, _ExpressibleByBuiltinIntegerLiteral, CVarArg {
    typealias IntegerLiteralType = Int16
    typealias Magnitude = UInt16
    typealias Stride = Int
    typealias Words = [UInt]
    @_native("same") init(integerLiteral value: Int16)
    @_native("same") init(_ value: Int16)
    @_native("zero") init()
    @_native("convert") init<T: BinaryInteger>(_ source: T)
    @_native("from_float") init<T: BinaryFloatingPoint>(_ source: T)
    @_native("truncate") init<T: BinaryInteger>(truncatingIfNeeded source: T)
    @_native("clamp") init<T: BinaryInteger>(clamping source: T)
    init?<T: BinaryInteger>(exactly source: T) {
        let made = Int16(truncatingIfNeeded: source)
        if made != source || (made < 0) != (source < 0) { return nil }
        self = made
    }
    init?<T: BinaryFloatingPoint>(exactly source: T) {
        if !_fitsInteger(Double(source), -32768.0, 32768.0) { return nil }
        self.init(source)
    }
    init(_truncatingBits bits: UInt) { self.init(truncatingIfNeeded: bits) }
    static var bitWidth: Int { return 16 }
    static var min: Int16 { return -32768 }
    static var max: Int16 { return 32767 }
    static var isSigned: Bool { return true }
    @_native("add") static func + (lhs: Int16, rhs: Int16) -> Int16
    @_native("sub") static func - (lhs: Int16, rhs: Int16) -> Int16
    @_native("mul") static func * (lhs: Int16, rhs: Int16) -> Int16
    @_native("div") static func / (lhs: Int16, rhs: Int16) -> Int16
    @_native("rem") static func % (lhs: Int16, rhs: Int16) -> Int16
    @_native("wrap_add") static func &+ (lhs: Int16, rhs: Int16) -> Int16
    @_native("wrap_sub") static func &- (lhs: Int16, rhs: Int16) -> Int16
    @_native("wrap_mul") static func &* (lhs: Int16, rhs: Int16) -> Int16
    @_native("and") static func & (lhs: Int16, rhs: Int16) -> Int16
    @_native("or") static func | (lhs: Int16, rhs: Int16) -> Int16
    @_native("xor") static func ^ (lhs: Int16, rhs: Int16) -> Int16
    @_native("not") static prefix func ~ (x: Int16) -> Int16
    @_native("shl") static func &<< (lhs: Int16, rhs: Int16) -> Int16
    @_native("shr") static func &>> (lhs: Int16, rhs: Int16) -> Int16
    @_native("eq") static func == (lhs: Int16, rhs: Int16) -> Bool
    @_native("ne") static func != (lhs: Int16, rhs: Int16) -> Bool
    @_native("lt") static func < (lhs: Int16, rhs: Int16) -> Bool
    @_native("le") static func <= (lhs: Int16, rhs: Int16) -> Bool
    @_native("gt") static func > (lhs: Int16, rhs: Int16) -> Bool
    @_native("ge") static func >= (lhs: Int16, rhs: Int16) -> Bool
    @inline(__always) static func += (lhs: inout Int16, rhs: Int16) { lhs = lhs + rhs }
    @inline(__always) static func -= (lhs: inout Int16, rhs: Int16) { lhs = lhs - rhs }
    @inline(__always) static func *= (lhs: inout Int16, rhs: Int16) { lhs = lhs * rhs }
    @inline(__always) static func /= (lhs: inout Int16, rhs: Int16) { lhs = lhs / rhs }
    @inline(__always) static func %= (lhs: inout Int16, rhs: Int16) { lhs = lhs % rhs }
    @inline(__always) static func &= (lhs: inout Int16, rhs: Int16) { lhs = lhs & rhs }
    @inline(__always) static func |= (lhs: inout Int16, rhs: Int16) { lhs = lhs | rhs }
    @inline(__always) static func ^= (lhs: inout Int16, rhs: Int16) { lhs = lhs ^ rhs }
    @inline(__always) static func &<<= (lhs: inout Int16, rhs: Int16) { lhs = lhs &<< rhs }
    @inline(__always) static func &>>= (lhs: inout Int16, rhs: Int16) { lhs = lhs &>> rhs }
    @_native("popcount") var nonzeroBitCount: Int { get }
    @_native("clz") var leadingZeroBitCount: Int { get }
    @_native("ctz") var trailingZeroBitCount: Int { get }
    @_native("byteswap") var byteSwapped: Int16 { get }
    @_native("add_flag") func addingReportingOverflow(_ rhs: Int16) -> (partialValue: Int16, overflow: Bool)
    @_native("sub_flag") func subtractingReportingOverflow(_ rhs: Int16) -> (partialValue: Int16, overflow: Bool)
    @_native("mul_flag") func multipliedReportingOverflow(by rhs: Int16) -> (partialValue: Int16, overflow: Bool)
    func dividedReportingOverflow(by rhs: Int16) -> (partialValue: Int16, overflow: Bool) {
        if rhs == 0 { return (self, true) }
        if self == Int16.min && rhs == -1 { return (self, true) }
        return (self / rhs, false)
    }
    func remainderReportingOverflow(dividingBy rhs: Int16) -> (partialValue: Int16, overflow: Bool) {
        if rhs == 0 { return (self, true) }
        if self == Int16.min && rhs == -1 { return (0, true) }
        return (self % rhs, false)
    }
    var magnitude: UInt16 { return UInt16(truncatingIfNeeded: self < 0 ? 0 &- self : self) }
    func hash(into hasher: inout Hasher) { hasher._feed(UInt64(truncatingIfNeeded: self)) }
    func advanced(by n: Int) -> Int16 { return self + Int16(n) }
    func distance(to other: Int16) -> Int { return Int(other) - Int(self) }
    var words: [UInt] { return [UInt(truncatingIfNeeded: self)] }
    var description: String { return _textOf(Int64(self)) }
    init?(_ text: String) { self.init(text, radix: 10) }
    var _varArg: (Int, UInt64) { return (0, UInt64(truncatingIfNeeded: self)) }
    init(from decoder: any Decoder) throws { self = try decoder.singleValueContainer().decode(Int16.self) }
    func encode(to encoder: any Encoder) throws { var c = encoder.singleValueContainer(); try c.encode(self) }
    init(bigEndian value: Int16) { self = value.byteSwapped }
    init(littleEndian value: Int16) { self = value }
    var bigEndian: Int16 { return byteSwapped }
    var littleEndian: Int16 { return self }
    @_native("neg") static prefix func - (x: Int16) -> Int16
    func signum() -> Int16 { return self < 0 ? -1 : (self == 0 ? 0 : 1) }
    @_native("same_bits") init(bitPattern x: UInt16)
}

@frozen @_native("u16") struct UInt16: FixedWidthInteger, UnsignedInteger, _ExpressibleByBuiltinIntegerLiteral, CVarArg {
    typealias IntegerLiteralType = UInt16
    typealias Magnitude = UInt16
    typealias Stride = Int
    typealias Words = [UInt]
    @_native("same") init(integerLiteral value: UInt16)
    @_native("same") init(_ value: UInt16)
    @_native("zero") init()
    @_native("convert") init<T: BinaryInteger>(_ source: T)
    @_native("from_float") init<T: BinaryFloatingPoint>(_ source: T)
    @_native("truncate") init<T: BinaryInteger>(truncatingIfNeeded source: T)
    @_native("clamp") init<T: BinaryInteger>(clamping source: T)
    init?<T: BinaryInteger>(exactly source: T) {
        let made = UInt16(truncatingIfNeeded: source)
        if made != source || (made < 0) != (source < 0) { return nil }
        self = made
    }
    init?<T: BinaryFloatingPoint>(exactly source: T) {
        if !_fitsInteger(Double(source), 0.0, 65536.0) { return nil }
        self.init(source)
    }
    init(_truncatingBits bits: UInt) { self.init(truncatingIfNeeded: bits) }
    static var bitWidth: Int { return 16 }
    static var min: UInt16 { return 0 }
    static var max: UInt16 { return 65535 }
    static var isSigned: Bool { return false }
    @_native("add") static func + (lhs: UInt16, rhs: UInt16) -> UInt16
    @_native("sub") static func - (lhs: UInt16, rhs: UInt16) -> UInt16
    @_native("mul") static func * (lhs: UInt16, rhs: UInt16) -> UInt16
    @_native("div") static func / (lhs: UInt16, rhs: UInt16) -> UInt16
    @_native("rem") static func % (lhs: UInt16, rhs: UInt16) -> UInt16
    @_native("wrap_add") static func &+ (lhs: UInt16, rhs: UInt16) -> UInt16
    @_native("wrap_sub") static func &- (lhs: UInt16, rhs: UInt16) -> UInt16
    @_native("wrap_mul") static func &* (lhs: UInt16, rhs: UInt16) -> UInt16
    @_native("and") static func & (lhs: UInt16, rhs: UInt16) -> UInt16
    @_native("or") static func | (lhs: UInt16, rhs: UInt16) -> UInt16
    @_native("xor") static func ^ (lhs: UInt16, rhs: UInt16) -> UInt16
    @_native("not") static prefix func ~ (x: UInt16) -> UInt16
    @_native("shl") static func &<< (lhs: UInt16, rhs: UInt16) -> UInt16
    @_native("shr") static func &>> (lhs: UInt16, rhs: UInt16) -> UInt16
    @_native("eq") static func == (lhs: UInt16, rhs: UInt16) -> Bool
    @_native("ne") static func != (lhs: UInt16, rhs: UInt16) -> Bool
    @_native("lt") static func < (lhs: UInt16, rhs: UInt16) -> Bool
    @_native("le") static func <= (lhs: UInt16, rhs: UInt16) -> Bool
    @_native("gt") static func > (lhs: UInt16, rhs: UInt16) -> Bool
    @_native("ge") static func >= (lhs: UInt16, rhs: UInt16) -> Bool
    @inline(__always) static func += (lhs: inout UInt16, rhs: UInt16) { lhs = lhs + rhs }
    @inline(__always) static func -= (lhs: inout UInt16, rhs: UInt16) { lhs = lhs - rhs }
    @inline(__always) static func *= (lhs: inout UInt16, rhs: UInt16) { lhs = lhs * rhs }
    @inline(__always) static func /= (lhs: inout UInt16, rhs: UInt16) { lhs = lhs / rhs }
    @inline(__always) static func %= (lhs: inout UInt16, rhs: UInt16) { lhs = lhs % rhs }
    @inline(__always) static func &= (lhs: inout UInt16, rhs: UInt16) { lhs = lhs & rhs }
    @inline(__always) static func |= (lhs: inout UInt16, rhs: UInt16) { lhs = lhs | rhs }
    @inline(__always) static func ^= (lhs: inout UInt16, rhs: UInt16) { lhs = lhs ^ rhs }
    @inline(__always) static func &<<= (lhs: inout UInt16, rhs: UInt16) { lhs = lhs &<< rhs }
    @inline(__always) static func &>>= (lhs: inout UInt16, rhs: UInt16) { lhs = lhs &>> rhs }
    @_native("popcount") var nonzeroBitCount: Int { get }
    @_native("clz") var leadingZeroBitCount: Int { get }
    @_native("ctz") var trailingZeroBitCount: Int { get }
    @_native("byteswap") var byteSwapped: UInt16 { get }
    @_native("add_flag") func addingReportingOverflow(_ rhs: UInt16) -> (partialValue: UInt16, overflow: Bool)
    @_native("sub_flag") func subtractingReportingOverflow(_ rhs: UInt16) -> (partialValue: UInt16, overflow: Bool)
    @_native("mul_flag") func multipliedReportingOverflow(by rhs: UInt16) -> (partialValue: UInt16, overflow: Bool)
    func dividedReportingOverflow(by rhs: UInt16) -> (partialValue: UInt16, overflow: Bool) {
        if rhs == 0 { return (self, true) }
        
        return (self / rhs, false)
    }
    func remainderReportingOverflow(dividingBy rhs: UInt16) -> (partialValue: UInt16, overflow: Bool) {
        if rhs == 0 { return (self, true) }
        
        return (self % rhs, false)
    }
    var magnitude: UInt16 { return self }
    func hash(into hasher: inout Hasher) { hasher._feed(UInt64(truncatingIfNeeded: self)) }
    func advanced(by n: Int) -> UInt16 { return n < 0 ? self - UInt16(0 - n) : self + UInt16(n) }
    func distance(to other: UInt16) -> Int { return other < self ? 0 - Int(self - other) : Int(other - self) }
    var words: [UInt] { return [UInt(truncatingIfNeeded: self)] }
    var description: String { return _textOf(UInt64(self)) }
    init?(_ text: String) { self.init(text, radix: 10) }
    var _varArg: (Int, UInt64) { return (0, UInt64(truncatingIfNeeded: self)) }
    init(from decoder: any Decoder) throws { self = try decoder.singleValueContainer().decode(UInt16.self) }
    func encode(to encoder: any Encoder) throws { var c = encoder.singleValueContainer(); try c.encode(self) }
    init(bigEndian value: UInt16) { self = value.byteSwapped }
    init(littleEndian value: UInt16) { self = value }
    var bigEndian: UInt16 { return byteSwapped }
    var littleEndian: UInt16 { return self }
    @_native("same_bits") init(bitPattern x: Int16)
}

@frozen @_native("i32") struct Int32: FixedWidthInteger, SignedInteger, _ExpressibleByBuiltinIntegerLiteral, CVarArg {
    typealias IntegerLiteralType = Int32
    typealias Magnitude = UInt32
    typealias Stride = Int
    typealias Words = [UInt]
    @_native("same") init(integerLiteral value: Int32)
    @_native("same") init(_ value: Int32)
    @_native("zero") init()
    @_native("convert") init<T: BinaryInteger>(_ source: T)
    @_native("from_float") init<T: BinaryFloatingPoint>(_ source: T)
    @_native("truncate") init<T: BinaryInteger>(truncatingIfNeeded source: T)
    @_native("clamp") init<T: BinaryInteger>(clamping source: T)
    init?<T: BinaryInteger>(exactly source: T) {
        let made = Int32(truncatingIfNeeded: source)
        if made != source || (made < 0) != (source < 0) { return nil }
        self = made
    }
    init?<T: BinaryFloatingPoint>(exactly source: T) {
        if !_fitsInteger(Double(source), -2147483648.0, 2147483648.0) { return nil }
        self.init(source)
    }
    init(_truncatingBits bits: UInt) { self.init(truncatingIfNeeded: bits) }
    static var bitWidth: Int { return 32 }
    static var min: Int32 { return -2147483648 }
    static var max: Int32 { return 2147483647 }
    static var isSigned: Bool { return true }
    @_native("add") static func + (lhs: Int32, rhs: Int32) -> Int32
    @_native("sub") static func - (lhs: Int32, rhs: Int32) -> Int32
    @_native("mul") static func * (lhs: Int32, rhs: Int32) -> Int32
    @_native("div") static func / (lhs: Int32, rhs: Int32) -> Int32
    @_native("rem") static func % (lhs: Int32, rhs: Int32) -> Int32
    @_native("wrap_add") static func &+ (lhs: Int32, rhs: Int32) -> Int32
    @_native("wrap_sub") static func &- (lhs: Int32, rhs: Int32) -> Int32
    @_native("wrap_mul") static func &* (lhs: Int32, rhs: Int32) -> Int32
    @_native("and") static func & (lhs: Int32, rhs: Int32) -> Int32
    @_native("or") static func | (lhs: Int32, rhs: Int32) -> Int32
    @_native("xor") static func ^ (lhs: Int32, rhs: Int32) -> Int32
    @_native("not") static prefix func ~ (x: Int32) -> Int32
    @_native("shl") static func &<< (lhs: Int32, rhs: Int32) -> Int32
    @_native("shr") static func &>> (lhs: Int32, rhs: Int32) -> Int32
    @_native("eq") static func == (lhs: Int32, rhs: Int32) -> Bool
    @_native("ne") static func != (lhs: Int32, rhs: Int32) -> Bool
    @_native("lt") static func < (lhs: Int32, rhs: Int32) -> Bool
    @_native("le") static func <= (lhs: Int32, rhs: Int32) -> Bool
    @_native("gt") static func > (lhs: Int32, rhs: Int32) -> Bool
    @_native("ge") static func >= (lhs: Int32, rhs: Int32) -> Bool
    @inline(__always) static func += (lhs: inout Int32, rhs: Int32) { lhs = lhs + rhs }
    @inline(__always) static func -= (lhs: inout Int32, rhs: Int32) { lhs = lhs - rhs }
    @inline(__always) static func *= (lhs: inout Int32, rhs: Int32) { lhs = lhs * rhs }
    @inline(__always) static func /= (lhs: inout Int32, rhs: Int32) { lhs = lhs / rhs }
    @inline(__always) static func %= (lhs: inout Int32, rhs: Int32) { lhs = lhs % rhs }
    @inline(__always) static func &= (lhs: inout Int32, rhs: Int32) { lhs = lhs & rhs }
    @inline(__always) static func |= (lhs: inout Int32, rhs: Int32) { lhs = lhs | rhs }
    @inline(__always) static func ^= (lhs: inout Int32, rhs: Int32) { lhs = lhs ^ rhs }
    @inline(__always) static func &<<= (lhs: inout Int32, rhs: Int32) { lhs = lhs &<< rhs }
    @inline(__always) static func &>>= (lhs: inout Int32, rhs: Int32) { lhs = lhs &>> rhs }
    @_native("popcount") var nonzeroBitCount: Int { get }
    @_native("clz") var leadingZeroBitCount: Int { get }
    @_native("ctz") var trailingZeroBitCount: Int { get }
    @_native("byteswap") var byteSwapped: Int32 { get }
    @_native("add_flag") func addingReportingOverflow(_ rhs: Int32) -> (partialValue: Int32, overflow: Bool)
    @_native("sub_flag") func subtractingReportingOverflow(_ rhs: Int32) -> (partialValue: Int32, overflow: Bool)
    @_native("mul_flag") func multipliedReportingOverflow(by rhs: Int32) -> (partialValue: Int32, overflow: Bool)
    func dividedReportingOverflow(by rhs: Int32) -> (partialValue: Int32, overflow: Bool) {
        if rhs == 0 { return (self, true) }
        if self == Int32.min && rhs == -1 { return (self, true) }
        return (self / rhs, false)
    }
    func remainderReportingOverflow(dividingBy rhs: Int32) -> (partialValue: Int32, overflow: Bool) {
        if rhs == 0 { return (self, true) }
        if self == Int32.min && rhs == -1 { return (0, true) }
        return (self % rhs, false)
    }
    var magnitude: UInt32 { return UInt32(truncatingIfNeeded: self < 0 ? 0 &- self : self) }
    func hash(into hasher: inout Hasher) { hasher._feed(UInt64(truncatingIfNeeded: self)) }
    func advanced(by n: Int) -> Int32 { return self + Int32(n) }
    func distance(to other: Int32) -> Int { return Int(other) - Int(self) }
    var words: [UInt] { return [UInt(truncatingIfNeeded: self)] }
    var description: String { return _textOf(Int64(self)) }
    init?(_ text: String) { self.init(text, radix: 10) }
    var _varArg: (Int, UInt64) { return (0, UInt64(truncatingIfNeeded: self)) }
    init(from decoder: any Decoder) throws { self = try decoder.singleValueContainer().decode(Int32.self) }
    func encode(to encoder: any Encoder) throws { var c = encoder.singleValueContainer(); try c.encode(self) }
    init(bigEndian value: Int32) { self = value.byteSwapped }
    init(littleEndian value: Int32) { self = value }
    var bigEndian: Int32 { return byteSwapped }
    var littleEndian: Int32 { return self }
    @_native("neg") static prefix func - (x: Int32) -> Int32
    func signum() -> Int32 { return self < 0 ? -1 : (self == 0 ? 0 : 1) }
    @_native("same_bits") init(bitPattern x: UInt32)
}

@frozen @_native("u32") struct UInt32: FixedWidthInteger, UnsignedInteger, _ExpressibleByBuiltinIntegerLiteral, CVarArg {
    typealias IntegerLiteralType = UInt32
    typealias Magnitude = UInt32
    typealias Stride = Int
    typealias Words = [UInt]
    @_native("same") init(integerLiteral value: UInt32)
    @_native("same") init(_ value: UInt32)
    @_native("zero") init()
    @_native("convert") init<T: BinaryInteger>(_ source: T)
    @_native("from_float") init<T: BinaryFloatingPoint>(_ source: T)
    @_native("truncate") init<T: BinaryInteger>(truncatingIfNeeded source: T)
    @_native("clamp") init<T: BinaryInteger>(clamping source: T)
    init?<T: BinaryInteger>(exactly source: T) {
        let made = UInt32(truncatingIfNeeded: source)
        if made != source || (made < 0) != (source < 0) { return nil }
        self = made
    }
    init?<T: BinaryFloatingPoint>(exactly source: T) {
        if !_fitsInteger(Double(source), 0.0, 4294967296.0) { return nil }
        self.init(source)
    }
    init(_truncatingBits bits: UInt) { self.init(truncatingIfNeeded: bits) }
    static var bitWidth: Int { return 32 }
    static var min: UInt32 { return 0 }
    static var max: UInt32 { return 4294967295 }
    static var isSigned: Bool { return false }
    @_native("add") static func + (lhs: UInt32, rhs: UInt32) -> UInt32
    @_native("sub") static func - (lhs: UInt32, rhs: UInt32) -> UInt32
    @_native("mul") static func * (lhs: UInt32, rhs: UInt32) -> UInt32
    @_native("div") static func / (lhs: UInt32, rhs: UInt32) -> UInt32
    @_native("rem") static func % (lhs: UInt32, rhs: UInt32) -> UInt32
    @_native("wrap_add") static func &+ (lhs: UInt32, rhs: UInt32) -> UInt32
    @_native("wrap_sub") static func &- (lhs: UInt32, rhs: UInt32) -> UInt32
    @_native("wrap_mul") static func &* (lhs: UInt32, rhs: UInt32) -> UInt32
    @_native("and") static func & (lhs: UInt32, rhs: UInt32) -> UInt32
    @_native("or") static func | (lhs: UInt32, rhs: UInt32) -> UInt32
    @_native("xor") static func ^ (lhs: UInt32, rhs: UInt32) -> UInt32
    @_native("not") static prefix func ~ (x: UInt32) -> UInt32
    @_native("shl") static func &<< (lhs: UInt32, rhs: UInt32) -> UInt32
    @_native("shr") static func &>> (lhs: UInt32, rhs: UInt32) -> UInt32
    @_native("eq") static func == (lhs: UInt32, rhs: UInt32) -> Bool
    @_native("ne") static func != (lhs: UInt32, rhs: UInt32) -> Bool
    @_native("lt") static func < (lhs: UInt32, rhs: UInt32) -> Bool
    @_native("le") static func <= (lhs: UInt32, rhs: UInt32) -> Bool
    @_native("gt") static func > (lhs: UInt32, rhs: UInt32) -> Bool
    @_native("ge") static func >= (lhs: UInt32, rhs: UInt32) -> Bool
    @inline(__always) static func += (lhs: inout UInt32, rhs: UInt32) { lhs = lhs + rhs }
    @inline(__always) static func -= (lhs: inout UInt32, rhs: UInt32) { lhs = lhs - rhs }
    @inline(__always) static func *= (lhs: inout UInt32, rhs: UInt32) { lhs = lhs * rhs }
    @inline(__always) static func /= (lhs: inout UInt32, rhs: UInt32) { lhs = lhs / rhs }
    @inline(__always) static func %= (lhs: inout UInt32, rhs: UInt32) { lhs = lhs % rhs }
    @inline(__always) static func &= (lhs: inout UInt32, rhs: UInt32) { lhs = lhs & rhs }
    @inline(__always) static func |= (lhs: inout UInt32, rhs: UInt32) { lhs = lhs | rhs }
    @inline(__always) static func ^= (lhs: inout UInt32, rhs: UInt32) { lhs = lhs ^ rhs }
    @inline(__always) static func &<<= (lhs: inout UInt32, rhs: UInt32) { lhs = lhs &<< rhs }
    @inline(__always) static func &>>= (lhs: inout UInt32, rhs: UInt32) { lhs = lhs &>> rhs }
    @_native("popcount") var nonzeroBitCount: Int { get }
    @_native("clz") var leadingZeroBitCount: Int { get }
    @_native("ctz") var trailingZeroBitCount: Int { get }
    @_native("byteswap") var byteSwapped: UInt32 { get }
    @_native("add_flag") func addingReportingOverflow(_ rhs: UInt32) -> (partialValue: UInt32, overflow: Bool)
    @_native("sub_flag") func subtractingReportingOverflow(_ rhs: UInt32) -> (partialValue: UInt32, overflow: Bool)
    @_native("mul_flag") func multipliedReportingOverflow(by rhs: UInt32) -> (partialValue: UInt32, overflow: Bool)
    func dividedReportingOverflow(by rhs: UInt32) -> (partialValue: UInt32, overflow: Bool) {
        if rhs == 0 { return (self, true) }
        
        return (self / rhs, false)
    }
    func remainderReportingOverflow(dividingBy rhs: UInt32) -> (partialValue: UInt32, overflow: Bool) {
        if rhs == 0 { return (self, true) }
        
        return (self % rhs, false)
    }
    var magnitude: UInt32 { return self }
    func hash(into hasher: inout Hasher) { hasher._feed(UInt64(truncatingIfNeeded: self)) }
    func advanced(by n: Int) -> UInt32 { return n < 0 ? self - UInt32(0 - n) : self + UInt32(n) }
    func distance(to other: UInt32) -> Int { return other < self ? 0 - Int(self - other) : Int(other - self) }
    var words: [UInt] { return [UInt(truncatingIfNeeded: self)] }
    var description: String { return _textOf(UInt64(self)) }
    init?(_ text: String) { self.init(text, radix: 10) }
    var _varArg: (Int, UInt64) { return (0, UInt64(truncatingIfNeeded: self)) }
    init(from decoder: any Decoder) throws { self = try decoder.singleValueContainer().decode(UInt32.self) }
    func encode(to encoder: any Encoder) throws { var c = encoder.singleValueContainer(); try c.encode(self) }
    init(bigEndian value: UInt32) { self = value.byteSwapped }
    init(littleEndian value: UInt32) { self = value }
    var bigEndian: UInt32 { return byteSwapped }
    var littleEndian: UInt32 { return self }
    @_native("same_bits") init(bitPattern x: Int32)
}

@frozen @_native("i64") struct Int64: FixedWidthInteger, SignedInteger, _ExpressibleByBuiltinIntegerLiteral, CVarArg {
    typealias IntegerLiteralType = Int64
    typealias Magnitude = UInt64
    typealias Stride = Int
    typealias Words = [UInt]
    @_native("same") init(integerLiteral value: Int64)
    @_native("same") init(_ value: Int64)
    @_native("zero") init()
    @_native("convert") init<T: BinaryInteger>(_ source: T)
    @_native("from_float") init<T: BinaryFloatingPoint>(_ source: T)
    @_native("truncate") init<T: BinaryInteger>(truncatingIfNeeded source: T)
    @_native("clamp") init<T: BinaryInteger>(clamping source: T)
    init?<T: BinaryInteger>(exactly source: T) {
        let made = Int64(truncatingIfNeeded: source)
        if made != source || (made < 0) != (source < 0) { return nil }
        self = made
    }
    init?<T: BinaryFloatingPoint>(exactly source: T) {
        if !_fitsInteger(Double(source), -9.223372036854776e+18, 9.223372036854776e+18) { return nil }
        self.init(source)
    }
    init(_truncatingBits bits: UInt) { self.init(truncatingIfNeeded: bits) }
    static var bitWidth: Int { return 64 }
    static var min: Int64 { return -9223372036854775808 }
    static var max: Int64 { return 9223372036854775807 }
    static var isSigned: Bool { return true }
    @_native("add") static func + (lhs: Int64, rhs: Int64) -> Int64
    @_native("sub") static func - (lhs: Int64, rhs: Int64) -> Int64
    @_native("mul") static func * (lhs: Int64, rhs: Int64) -> Int64
    @_native("div") static func / (lhs: Int64, rhs: Int64) -> Int64
    @_native("rem") static func % (lhs: Int64, rhs: Int64) -> Int64
    @_native("wrap_add") static func &+ (lhs: Int64, rhs: Int64) -> Int64
    @_native("wrap_sub") static func &- (lhs: Int64, rhs: Int64) -> Int64
    @_native("wrap_mul") static func &* (lhs: Int64, rhs: Int64) -> Int64
    @_native("and") static func & (lhs: Int64, rhs: Int64) -> Int64
    @_native("or") static func | (lhs: Int64, rhs: Int64) -> Int64
    @_native("xor") static func ^ (lhs: Int64, rhs: Int64) -> Int64
    @_native("not") static prefix func ~ (x: Int64) -> Int64
    @_native("shl") static func &<< (lhs: Int64, rhs: Int64) -> Int64
    @_native("shr") static func &>> (lhs: Int64, rhs: Int64) -> Int64
    @_native("eq") static func == (lhs: Int64, rhs: Int64) -> Bool
    @_native("ne") static func != (lhs: Int64, rhs: Int64) -> Bool
    @_native("lt") static func < (lhs: Int64, rhs: Int64) -> Bool
    @_native("le") static func <= (lhs: Int64, rhs: Int64) -> Bool
    @_native("gt") static func > (lhs: Int64, rhs: Int64) -> Bool
    @_native("ge") static func >= (lhs: Int64, rhs: Int64) -> Bool
    @inline(__always) static func += (lhs: inout Int64, rhs: Int64) { lhs = lhs + rhs }
    @inline(__always) static func -= (lhs: inout Int64, rhs: Int64) { lhs = lhs - rhs }
    @inline(__always) static func *= (lhs: inout Int64, rhs: Int64) { lhs = lhs * rhs }
    @inline(__always) static func /= (lhs: inout Int64, rhs: Int64) { lhs = lhs / rhs }
    @inline(__always) static func %= (lhs: inout Int64, rhs: Int64) { lhs = lhs % rhs }
    @inline(__always) static func &= (lhs: inout Int64, rhs: Int64) { lhs = lhs & rhs }
    @inline(__always) static func |= (lhs: inout Int64, rhs: Int64) { lhs = lhs | rhs }
    @inline(__always) static func ^= (lhs: inout Int64, rhs: Int64) { lhs = lhs ^ rhs }
    @inline(__always) static func &<<= (lhs: inout Int64, rhs: Int64) { lhs = lhs &<< rhs }
    @inline(__always) static func &>>= (lhs: inout Int64, rhs: Int64) { lhs = lhs &>> rhs }
    @_native("popcount") var nonzeroBitCount: Int { get }
    @_native("clz") var leadingZeroBitCount: Int { get }
    @_native("ctz") var trailingZeroBitCount: Int { get }
    @_native("byteswap") var byteSwapped: Int64 { get }
    @_native("add_flag") func addingReportingOverflow(_ rhs: Int64) -> (partialValue: Int64, overflow: Bool)
    @_native("sub_flag") func subtractingReportingOverflow(_ rhs: Int64) -> (partialValue: Int64, overflow: Bool)
    @_native("mul_flag") func multipliedReportingOverflow(by rhs: Int64) -> (partialValue: Int64, overflow: Bool)
    func dividedReportingOverflow(by rhs: Int64) -> (partialValue: Int64, overflow: Bool) {
        if rhs == 0 { return (self, true) }
        if self == Int64.min && rhs == -1 { return (self, true) }
        return (self / rhs, false)
    }
    func remainderReportingOverflow(dividingBy rhs: Int64) -> (partialValue: Int64, overflow: Bool) {
        if rhs == 0 { return (self, true) }
        if self == Int64.min && rhs == -1 { return (0, true) }
        return (self % rhs, false)
    }
    var magnitude: UInt64 { return UInt64(truncatingIfNeeded: self < 0 ? 0 &- self : self) }
    func hash(into hasher: inout Hasher) { hasher._feed(UInt64(truncatingIfNeeded: self)) }
    func advanced(by n: Int) -> Int64 { return self + Int64(n) }
    func distance(to other: Int64) -> Int { return Int(other) - Int(self) }
    var words: [UInt] { return [UInt(truncatingIfNeeded: self)] }
    var description: String { return _textOf(Int64(self)) }
    init?(_ text: String) { self.init(text, radix: 10) }
    var _varArg: (Int, UInt64) { return (0, UInt64(truncatingIfNeeded: self)) }
    init(from decoder: any Decoder) throws { self = try decoder.singleValueContainer().decode(Int64.self) }
    func encode(to encoder: any Encoder) throws { var c = encoder.singleValueContainer(); try c.encode(self) }
    init(bigEndian value: Int64) { self = value.byteSwapped }
    init(littleEndian value: Int64) { self = value }
    var bigEndian: Int64 { return byteSwapped }
    var littleEndian: Int64 { return self }
    @_native("neg") static prefix func - (x: Int64) -> Int64
    func signum() -> Int64 { return self < 0 ? -1 : (self == 0 ? 0 : 1) }
    @_native("same_bits") init(bitPattern x: UInt64)
}

@frozen @_native("u64") struct UInt64: FixedWidthInteger, UnsignedInteger, _ExpressibleByBuiltinIntegerLiteral, CVarArg {
    typealias IntegerLiteralType = UInt64
    typealias Magnitude = UInt64
    typealias Stride = Int
    typealias Words = [UInt]
    @_native("same") init(integerLiteral value: UInt64)
    @_native("same") init(_ value: UInt64)
    @_native("zero") init()
    @_native("convert") init<T: BinaryInteger>(_ source: T)
    @_native("from_float") init<T: BinaryFloatingPoint>(_ source: T)
    @_native("truncate") init<T: BinaryInteger>(truncatingIfNeeded source: T)
    @_native("clamp") init<T: BinaryInteger>(clamping source: T)
    init?<T: BinaryInteger>(exactly source: T) {
        let made = UInt64(truncatingIfNeeded: source)
        if made != source || (made < 0) != (source < 0) { return nil }
        self = made
    }
    init?<T: BinaryFloatingPoint>(exactly source: T) {
        if !_fitsInteger(Double(source), 0.0, 1.8446744073709552e+19) { return nil }
        self.init(source)
    }
    init(_truncatingBits bits: UInt) { self.init(truncatingIfNeeded: bits) }
    static var bitWidth: Int { return 64 }
    static var min: UInt64 { return 0 }
    static var max: UInt64 { return 18446744073709551615 }
    static var isSigned: Bool { return false }
    @_native("add") static func + (lhs: UInt64, rhs: UInt64) -> UInt64
    @_native("sub") static func - (lhs: UInt64, rhs: UInt64) -> UInt64
    @_native("mul") static func * (lhs: UInt64, rhs: UInt64) -> UInt64
    @_native("div") static func / (lhs: UInt64, rhs: UInt64) -> UInt64
    @_native("rem") static func % (lhs: UInt64, rhs: UInt64) -> UInt64
    @_native("wrap_add") static func &+ (lhs: UInt64, rhs: UInt64) -> UInt64
    @_native("wrap_sub") static func &- (lhs: UInt64, rhs: UInt64) -> UInt64
    @_native("wrap_mul") static func &* (lhs: UInt64, rhs: UInt64) -> UInt64
    @_native("and") static func & (lhs: UInt64, rhs: UInt64) -> UInt64
    @_native("or") static func | (lhs: UInt64, rhs: UInt64) -> UInt64
    @_native("xor") static func ^ (lhs: UInt64, rhs: UInt64) -> UInt64
    @_native("not") static prefix func ~ (x: UInt64) -> UInt64
    @_native("shl") static func &<< (lhs: UInt64, rhs: UInt64) -> UInt64
    @_native("shr") static func &>> (lhs: UInt64, rhs: UInt64) -> UInt64
    @_native("eq") static func == (lhs: UInt64, rhs: UInt64) -> Bool
    @_native("ne") static func != (lhs: UInt64, rhs: UInt64) -> Bool
    @_native("lt") static func < (lhs: UInt64, rhs: UInt64) -> Bool
    @_native("le") static func <= (lhs: UInt64, rhs: UInt64) -> Bool
    @_native("gt") static func > (lhs: UInt64, rhs: UInt64) -> Bool
    @_native("ge") static func >= (lhs: UInt64, rhs: UInt64) -> Bool
    @inline(__always) static func += (lhs: inout UInt64, rhs: UInt64) { lhs = lhs + rhs }
    @inline(__always) static func -= (lhs: inout UInt64, rhs: UInt64) { lhs = lhs - rhs }
    @inline(__always) static func *= (lhs: inout UInt64, rhs: UInt64) { lhs = lhs * rhs }
    @inline(__always) static func /= (lhs: inout UInt64, rhs: UInt64) { lhs = lhs / rhs }
    @inline(__always) static func %= (lhs: inout UInt64, rhs: UInt64) { lhs = lhs % rhs }
    @inline(__always) static func &= (lhs: inout UInt64, rhs: UInt64) { lhs = lhs & rhs }
    @inline(__always) static func |= (lhs: inout UInt64, rhs: UInt64) { lhs = lhs | rhs }
    @inline(__always) static func ^= (lhs: inout UInt64, rhs: UInt64) { lhs = lhs ^ rhs }
    @inline(__always) static func &<<= (lhs: inout UInt64, rhs: UInt64) { lhs = lhs &<< rhs }
    @inline(__always) static func &>>= (lhs: inout UInt64, rhs: UInt64) { lhs = lhs &>> rhs }
    @_native("popcount") var nonzeroBitCount: Int { get }
    @_native("clz") var leadingZeroBitCount: Int { get }
    @_native("ctz") var trailingZeroBitCount: Int { get }
    @_native("byteswap") var byteSwapped: UInt64 { get }
    @_native("add_flag") func addingReportingOverflow(_ rhs: UInt64) -> (partialValue: UInt64, overflow: Bool)
    @_native("sub_flag") func subtractingReportingOverflow(_ rhs: UInt64) -> (partialValue: UInt64, overflow: Bool)
    @_native("mul_flag") func multipliedReportingOverflow(by rhs: UInt64) -> (partialValue: UInt64, overflow: Bool)
    func dividedReportingOverflow(by rhs: UInt64) -> (partialValue: UInt64, overflow: Bool) {
        if rhs == 0 { return (self, true) }
        
        return (self / rhs, false)
    }
    func remainderReportingOverflow(dividingBy rhs: UInt64) -> (partialValue: UInt64, overflow: Bool) {
        if rhs == 0 { return (self, true) }
        
        return (self % rhs, false)
    }
    var magnitude: UInt64 { return self }
    func hash(into hasher: inout Hasher) { hasher._feed(UInt64(truncatingIfNeeded: self)) }
    func advanced(by n: Int) -> UInt64 { return n < 0 ? self - UInt64(0 - n) : self + UInt64(n) }
    func distance(to other: UInt64) -> Int { return other < self ? 0 - Int(self - other) : Int(other - self) }
    var words: [UInt] { return [UInt(truncatingIfNeeded: self)] }
    var description: String { return _textOf(UInt64(self)) }
    init?(_ text: String) { self.init(text, radix: 10) }
    var _varArg: (Int, UInt64) { return (0, UInt64(truncatingIfNeeded: self)) }
    init(from decoder: any Decoder) throws { self = try decoder.singleValueContainer().decode(UInt64.self) }
    func encode(to encoder: any Encoder) throws { var c = encoder.singleValueContainer(); try c.encode(self) }
    init(bigEndian value: UInt64) { self = value.byteSwapped }
    init(littleEndian value: UInt64) { self = value }
    var bigEndian: UInt64 { return byteSwapped }
    var littleEndian: UInt64 { return self }
    @_native("same_bits") init(bitPattern x: Int64)
}


func numericCast<T: BinaryInteger, U: BinaryInteger>(_ x: T) -> U { return U(x) }
