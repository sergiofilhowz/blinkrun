// Written by numbers.py

@_native("rt.div_wide") func _divideWide(_ high: UInt64, _ low: UInt64, _ by: UInt64) -> (UInt64, UInt64)

@inline(never) func _overflow() -> Never { _trap("arithmetic overflow") }

@frozen struct Int128: FixedWidthInteger, SignedInteger, _ExpressibleByBuiltinIntegerLiteral, Codable {
    typealias IntegerLiteralType = Int128
    typealias Magnitude = UInt128
    typealias Stride = Int
    typealias Words = [UInt]
    init(_truncatingBits bits: UInt) { self.init(truncatingIfNeeded: bits) }
    var _low: UInt64, _high: UInt64
    init(_low: UInt64, _high: UInt64) { self._low = _low; self._high = _high }
    init() { _low = 0; _high = 0 }
    init(integerLiteral value: Int128) { self = value }
    init(_ value: Int128) { self = value }
    init<T: BinaryInteger>(_ source: T) {
        _low = source._lowWord
        _high = source._highWord
        if (source < (0 as T)) != (Int64(bitPattern: _high) < 0) { _trap("Not enough bits to represent the passed value") }
    }
    init<T: BinaryInteger>(truncatingIfNeeded source: T) { _low = source._lowWord; _high = source._highWord }
    init<T: BinaryInteger>(clamping source: T) {
        _low = source._lowWord
        _high = source._highWord
        if (source < (0 as T)) != (Int64(bitPattern: _high) < 0) { self = source < (0 as T) ? Self.min : Self.max }
    }
    init?<T: BinaryInteger>(exactly source: T) {
        _low = source._lowWord
        _high = source._highWord
        if (source < (0 as T)) != (Int64(bitPattern: _high) < 0) { return nil }
    }
    init<T: BinaryFloatingPoint>(_ source: T) {
        guard let made = Self(_whole: Double(source).rounded(.towardZero)) else { _trap("Double value cannot be converted to Int128 because it is either infinite or NaN, or not in its range") }
        self = made
    }
    init?<T: BinaryFloatingPoint>(exactly source: T) {
        let x = Double(source)
        guard x == x.rounded(.towardZero), let made = Self(_whole: x) else { return nil }
        self = made
    }
    init?(_whole x: Double) {
        if !x.isFinite || x >= 1.7014118346046923e+38 || x < -1.7014118346046923e+38 { return nil }
        let size = x.magnitude
        if size < 1.0 { self.init(); return }
        let bits = UInt128(_low: size.significandBitPattern | 1 << 52, _high: 0)
        let power = size.exponent - 52
        let whole = power < 0 ? bits >> (0 - power) : bits << power
        self.init(_low: whole._low, _high: whole._high)
        if x < 0.0 { self = 0 &- self }
    }
    init(bitPattern x: UInt128) { _low = x._low; _high = x._high }
    static var bitWidth: Int { return 128 }
    static var min: Int128 { return Int128(_low: 0, _high: 1 << 63) }
    static var max: Int128 { return Int128(_low: UInt64.max, _high: UInt64.max >> 1) }
    static var isSigned: Bool { return true }
    static func + (lhs: Int128, rhs: Int128) -> Int128 {
        let (made, over) = lhs.addingReportingOverflow(rhs)
        if over { _overflow() }
        return made
    }
    static func - (lhs: Int128, rhs: Int128) -> Int128 {
        let (made, over) = lhs.subtractingReportingOverflow(rhs)
        if over { _overflow() }
        return made
    }
    static func * (lhs: Int128, rhs: Int128) -> Int128 {
        let (made, over) = lhs.multipliedReportingOverflow(by: rhs)
        if over { _overflow() }
        return made
    }
    static func / (lhs: Int128, rhs: Int128) -> Int128 { return lhs.quotientAndRemainder(dividingBy: rhs).quotient }
    static func % (lhs: Int128, rhs: Int128) -> Int128 { return lhs.quotientAndRemainder(dividingBy: rhs).remainder }
    static func &+ (lhs: Int128, rhs: Int128) -> Int128 {
        let (low, carry) = lhs._low.addingReportingOverflow(rhs._low)
        return Int128(_low: low, _high: lhs._high &+ rhs._high &+ (carry ? 1 : 0))
    }
    static func &- (lhs: Int128, rhs: Int128) -> Int128 {
        let (low, borrow) = lhs._low.subtractingReportingOverflow(rhs._low)
        return Int128(_low: low, _high: lhs._high &- rhs._high &- (borrow ? 1 : 0))
    }
    static func &* (lhs: Int128, rhs: Int128) -> Int128 {
        let (high, low) = _multiplyWide(lhs._low, rhs._low)
        return Int128(_low: low, _high: high &+ lhs._low &* rhs._high &+ lhs._high &* rhs._low)
    }
    static func & (lhs: Int128, rhs: Int128) -> Int128 { return Int128(_low: lhs._low & rhs._low, _high: lhs._high & rhs._high) }
    static func | (lhs: Int128, rhs: Int128) -> Int128 { return Int128(_low: lhs._low | rhs._low, _high: lhs._high | rhs._high) }
    static func ^ (lhs: Int128, rhs: Int128) -> Int128 { return Int128(_low: lhs._low ^ rhs._low, _high: lhs._high ^ rhs._high) }
    static prefix func ~ (x: Int128) -> Int128 { return Int128(_low: ~x._low, _high: ~x._high) }
    static func &<< (lhs: Int128, rhs: Int128) -> Int128 {
        let n = rhs._low & 127
        if n == 0 { return lhs }
        if n >= 64 { return Int128(_low: 0, _high: lhs._low &<< (n - 64)) }
        return Int128(_low: lhs._low &<< n, _high: lhs._high &<< n | lhs._low &>> (64 - n))
    }
    static func &>> (lhs: Int128, rhs: Int128) -> Int128 {
        let n = rhs._low & 127
        if n == 0 { return lhs }
        let high = Int64(bitPattern: lhs._high)
        if n >= 64 { return Int128(_low: UInt64(truncatingIfNeeded: high &>> Int64(n - 64)), _high: UInt64(truncatingIfNeeded: high &>> 63)) }
        return Int128(_low: lhs._low &>> n | lhs._high &<< (64 - n), _high: UInt64(truncatingIfNeeded: high &>> Int64(n)))
    }
    static func == (lhs: Int128, rhs: Int128) -> Bool { return lhs._low == rhs._low && lhs._high == rhs._high }
    static func != (lhs: Int128, rhs: Int128) -> Bool { return lhs._low != rhs._low || lhs._high != rhs._high }
    static func < (lhs: Int128, rhs: Int128) -> Bool { return lhs._high == rhs._high ? lhs._low < rhs._low : Int64(bitPattern: lhs._high) < Int64(bitPattern: rhs._high) }
    static func <= (lhs: Int128, rhs: Int128) -> Bool { return !(rhs < lhs) }
    static func > (lhs: Int128, rhs: Int128) -> Bool { return rhs < lhs }
    static func >= (lhs: Int128, rhs: Int128) -> Bool { return !(lhs < rhs) }
    static func += (lhs: inout Int128, rhs: Int128) { lhs = lhs + rhs }
    static func -= (lhs: inout Int128, rhs: Int128) { lhs = lhs - rhs }
    static func *= (lhs: inout Int128, rhs: Int128) { lhs = lhs * rhs }
    static func /= (lhs: inout Int128, rhs: Int128) { lhs = lhs / rhs }
    static func %= (lhs: inout Int128, rhs: Int128) { lhs = lhs % rhs }
    static func &= (lhs: inout Int128, rhs: Int128) { lhs = lhs & rhs }
    static func |= (lhs: inout Int128, rhs: Int128) { lhs = lhs | rhs }
    static func ^= (lhs: inout Int128, rhs: Int128) { lhs = lhs ^ rhs }
    static func &<<= (lhs: inout Int128, rhs: Int128) { lhs = lhs &<< rhs }
    static func &>>= (lhs: inout Int128, rhs: Int128) { lhs = lhs &>> rhs }
    var nonzeroBitCount: Int { return _low.nonzeroBitCount + _high.nonzeroBitCount }
    var leadingZeroBitCount: Int { return _high == 0 ? 64 + _low.leadingZeroBitCount : _high.leadingZeroBitCount }
    var trailingZeroBitCount: Int { return _low == 0 ? 64 + _high.trailingZeroBitCount : _low.trailingZeroBitCount }
    var byteSwapped: Int128 { return Int128(_low: _high.byteSwapped, _high: _low.byteSwapped) }
    init(bigEndian value: Int128) { self = value.byteSwapped }
    init(littleEndian value: Int128) { self = value }
    var bigEndian: Int128 { return byteSwapped }
    var littleEndian: Int128 { return self }
    func addingReportingOverflow(_ rhs: Int128) -> (partialValue: Int128, overflow: Bool) {
        let made = self &+ rhs
        return (made, (self ^ made) & (rhs ^ made) < 0)
    }
    func subtractingReportingOverflow(_ rhs: Int128) -> (partialValue: Int128, overflow: Bool) {
        let made = self &- rhs
        return (made, (self ^ rhs) & (self ^ made) < 0)
    }

    func multipliedReportingOverflow(by rhs: Int128) -> (partialValue: Int128, overflow: Bool) {
        let (size, over) = magnitude.multipliedReportingOverflow(by: rhs.magnitude)
        let negative = (self < 0) != (rhs < 0)
        let made = Int128(_low: size._low, _high: size._high)
        if negative { return (0 &- made, over || size > UInt128(_low: 0, _high: 1 << 63)) }
        return (made, over || made < 0)
    }
    func quotientAndRemainder(dividingBy rhs: Int128) -> (quotient: Int128, remainder: Int128) {
        if rhs == -1 && self == Int128.min { _trap("Division results in overflow") }
        let (q, r) = magnitude.quotientAndRemainder(dividingBy: rhs.magnitude)
        let quotient = Int128(bitPattern: q), remainder = Int128(bitPattern: r)
        return ((self < 0) != (rhs < 0) ? 0 &- quotient : quotient, self < 0 ? 0 &- remainder : remainder)
    }
    func multipliedFullWidth(by other: Int128) -> (high: Int128, low: UInt128) {
        let (high, low) = magnitude.multipliedFullWidth(by: other.magnitude)
        if (self < 0) == (other < 0) { return (Int128(bitPattern: high), low) }
        return (Int128(bitPattern: ~high &+ (low == 0 ? 1 : 0)), 0 &- low)
    }
    var magnitude: UInt128 { return UInt128(bitPattern: self < 0 ? 0 &- self : self) }
    static prefix func - (x: Int128) -> Int128 { return 0 - x }
    func signum() -> Int128 { return self < 0 ? -1 : (self == 0 ? 0 : 1) }
    var _highWord: UInt64 { return _high }
    func dividedReportingOverflow(by rhs: Int128) -> (partialValue: Int128, overflow: Bool) {
        if rhs == 0 || (self == Int128.min && rhs == -1) { return (self, true) }
        return (self / rhs, false)
    }
    func remainderReportingOverflow(dividingBy rhs: Int128) -> (partialValue: Int128, overflow: Bool) {
        if rhs == 0 { return (self, true) }
        if self == Int128.min && rhs == -1 { return (0, true) }
        return (self % rhs, false)
    }
    var _lowWord: UInt64 { return _low }
    func hash(into hasher: inout Hasher) { hasher._feed(_low); hasher._feed(_high) }
    func advanced(by n: Int) -> Int128 { return self + Int128(n) }
    func distance(to other: Int128) -> Int { return Int(other - self) }
    var words: [UInt] { return [UInt(_low), UInt(_high)] }
    var description: String { return _wideText(self, 10, false) }
    init?(_ text: String) { self.init(text, radix: 10) }
    init?<S: StringProtocol>(_ text: S, radix: Int = 10) {
        guard let (size, negative) = _parseWide(String(text), radix) else { return nil }
        if size > (negative ? UInt128(_low: 0, _high: 1 << 63) : UInt128(bitPattern: Int128.max)) { return nil }
        self = negative ? 0 &- Int128(bitPattern: size) : Int128(bitPattern: size)
    }
    init(from decoder: any Decoder) throws { self = try decoder.singleValueContainer().decode(Int128.self) }
    func encode(to encoder: any Encoder) throws { var c = encoder.singleValueContainer(); try c.encode(self) }
}

@frozen struct UInt128: FixedWidthInteger, UnsignedInteger, _ExpressibleByBuiltinIntegerLiteral, Codable {
    typealias IntegerLiteralType = UInt128
    typealias Magnitude = UInt128
    typealias Stride = Int
    typealias Words = [UInt]
    init(_truncatingBits bits: UInt) { self.init(truncatingIfNeeded: bits) }
    var _low: UInt64, _high: UInt64
    init(_low: UInt64, _high: UInt64) { self._low = _low; self._high = _high }
    init() { _low = 0; _high = 0 }
    init(integerLiteral value: UInt128) { self = value }
    init(_ value: UInt128) { self = value }
    init<T: BinaryInteger>(_ source: T) {
        _low = source._lowWord
        _high = source._highWord
        if source < (0 as T) { _trap("Negative value is not representable") }
    }
    init<T: BinaryInteger>(truncatingIfNeeded source: T) { _low = source._lowWord; _high = source._highWord }
    init<T: BinaryInteger>(clamping source: T) {
        _low = source._lowWord
        _high = source._highWord
        if source < (0 as T) { self = 0 }
    }
    init?<T: BinaryInteger>(exactly source: T) {
        _low = source._lowWord
        _high = source._highWord
        if source < (0 as T) { return nil }
    }
    init<T: BinaryFloatingPoint>(_ source: T) {
        guard let made = Self(_whole: Double(source).rounded(.towardZero)) else { _trap("Double value cannot be converted to UInt128 because it is either infinite or NaN, or not in its range") }
        self = made
    }
    init?<T: BinaryFloatingPoint>(exactly source: T) {
        let x = Double(source)
        guard x == x.rounded(.towardZero), let made = Self(_whole: x) else { return nil }
        self = made
    }
    init?(_whole x: Double) {
        if !x.isFinite || x >= 3.402823669209385e+38 || x < 0.0 { return nil }
        let size = x.magnitude
        if size < 1.0 { self.init(); return }
        let bits = UInt128(_low: size.significandBitPattern | 1 << 52, _high: 0)
        let power = size.exponent - 52
        let whole = power < 0 ? bits >> (0 - power) : bits << power
        self.init(_low: whole._low, _high: whole._high)
    }
    init(bitPattern x: Int128) { _low = x._low; _high = x._high }
    static var bitWidth: Int { return 128 }
    static var min: UInt128 { return UInt128(_low: 0, _high: 0) }
    static var max: UInt128 { return UInt128(_low: UInt64.max, _high: UInt64.max) }
    static var isSigned: Bool { return false }
    static func + (lhs: UInt128, rhs: UInt128) -> UInt128 {
        let (made, over) = lhs.addingReportingOverflow(rhs)
        if over { _overflow() }
        return made
    }
    static func - (lhs: UInt128, rhs: UInt128) -> UInt128 {
        let (made, over) = lhs.subtractingReportingOverflow(rhs)
        if over { _overflow() }
        return made
    }
    static func * (lhs: UInt128, rhs: UInt128) -> UInt128 {
        let (made, over) = lhs.multipliedReportingOverflow(by: rhs)
        if over { _overflow() }
        return made
    }
    static func / (lhs: UInt128, rhs: UInt128) -> UInt128 { return lhs.quotientAndRemainder(dividingBy: rhs).quotient }
    static func % (lhs: UInt128, rhs: UInt128) -> UInt128 { return lhs.quotientAndRemainder(dividingBy: rhs).remainder }
    static func &+ (lhs: UInt128, rhs: UInt128) -> UInt128 {
        let (low, carry) = lhs._low.addingReportingOverflow(rhs._low)
        return UInt128(_low: low, _high: lhs._high &+ rhs._high &+ (carry ? 1 : 0))
    }
    static func &- (lhs: UInt128, rhs: UInt128) -> UInt128 {
        let (low, borrow) = lhs._low.subtractingReportingOverflow(rhs._low)
        return UInt128(_low: low, _high: lhs._high &- rhs._high &- (borrow ? 1 : 0))
    }
    static func &* (lhs: UInt128, rhs: UInt128) -> UInt128 {
        let (high, low) = _multiplyWide(lhs._low, rhs._low)
        return UInt128(_low: low, _high: high &+ lhs._low &* rhs._high &+ lhs._high &* rhs._low)
    }
    static func & (lhs: UInt128, rhs: UInt128) -> UInt128 { return UInt128(_low: lhs._low & rhs._low, _high: lhs._high & rhs._high) }
    static func | (lhs: UInt128, rhs: UInt128) -> UInt128 { return UInt128(_low: lhs._low | rhs._low, _high: lhs._high | rhs._high) }
    static func ^ (lhs: UInt128, rhs: UInt128) -> UInt128 { return UInt128(_low: lhs._low ^ rhs._low, _high: lhs._high ^ rhs._high) }
    static prefix func ~ (x: UInt128) -> UInt128 { return UInt128(_low: ~x._low, _high: ~x._high) }
    static func &<< (lhs: UInt128, rhs: UInt128) -> UInt128 {
        let n = rhs._low & 127
        if n == 0 { return lhs }
        if n >= 64 { return UInt128(_low: 0, _high: lhs._low &<< (n - 64)) }
        return UInt128(_low: lhs._low &<< n, _high: lhs._high &<< n | lhs._low &>> (64 - n))
    }
    static func &>> (lhs: UInt128, rhs: UInt128) -> UInt128 {
        let n = rhs._low & 127
        if n == 0 { return lhs }
        let high = lhs._high
        if n >= 64 { return UInt128(_low: UInt64(truncatingIfNeeded: high &>> UInt64(n - 64)), _high: 0) }
        return UInt128(_low: lhs._low &>> n | lhs._high &<< (64 - n), _high: UInt64(truncatingIfNeeded: high &>> UInt64(n)))
    }
    static func == (lhs: UInt128, rhs: UInt128) -> Bool { return lhs._low == rhs._low && lhs._high == rhs._high }
    static func != (lhs: UInt128, rhs: UInt128) -> Bool { return lhs._low != rhs._low || lhs._high != rhs._high }
    static func < (lhs: UInt128, rhs: UInt128) -> Bool { return lhs._high == rhs._high ? lhs._low < rhs._low : lhs._high < rhs._high }
    static func <= (lhs: UInt128, rhs: UInt128) -> Bool { return !(rhs < lhs) }
    static func > (lhs: UInt128, rhs: UInt128) -> Bool { return rhs < lhs }
    static func >= (lhs: UInt128, rhs: UInt128) -> Bool { return !(lhs < rhs) }
    static func += (lhs: inout UInt128, rhs: UInt128) { lhs = lhs + rhs }
    static func -= (lhs: inout UInt128, rhs: UInt128) { lhs = lhs - rhs }
    static func *= (lhs: inout UInt128, rhs: UInt128) { lhs = lhs * rhs }
    static func /= (lhs: inout UInt128, rhs: UInt128) { lhs = lhs / rhs }
    static func %= (lhs: inout UInt128, rhs: UInt128) { lhs = lhs % rhs }
    static func &= (lhs: inout UInt128, rhs: UInt128) { lhs = lhs & rhs }
    static func |= (lhs: inout UInt128, rhs: UInt128) { lhs = lhs | rhs }
    static func ^= (lhs: inout UInt128, rhs: UInt128) { lhs = lhs ^ rhs }
    static func &<<= (lhs: inout UInt128, rhs: UInt128) { lhs = lhs &<< rhs }
    static func &>>= (lhs: inout UInt128, rhs: UInt128) { lhs = lhs &>> rhs }
    var nonzeroBitCount: Int { return _low.nonzeroBitCount + _high.nonzeroBitCount }
    var leadingZeroBitCount: Int { return _high == 0 ? 64 + _low.leadingZeroBitCount : _high.leadingZeroBitCount }
    var trailingZeroBitCount: Int { return _low == 0 ? 64 + _high.trailingZeroBitCount : _low.trailingZeroBitCount }
    var byteSwapped: UInt128 { return UInt128(_low: _high.byteSwapped, _high: _low.byteSwapped) }
    init(bigEndian value: UInt128) { self = value.byteSwapped }
    init(littleEndian value: UInt128) { self = value }
    var bigEndian: UInt128 { return byteSwapped }
    var littleEndian: UInt128 { return self }
    func addingReportingOverflow(_ rhs: UInt128) -> (partialValue: UInt128, overflow: Bool) {
        let made = self &+ rhs
        return (made, made < self)
    }
    func subtractingReportingOverflow(_ rhs: UInt128) -> (partialValue: UInt128, overflow: Bool) {
        let made = self &- rhs
        return (made, self < rhs)
    }

    func multipliedReportingOverflow(by rhs: UInt128) -> (partialValue: UInt128, overflow: Bool) {
        let (high, low) = _multiplyWide(_low, rhs._low)
        let a = _multiplyWide(_low, rhs._high), b = _multiplyWide(_high, rhs._low)
        let (one, past) = high.addingReportingOverflow(a.1)
        let (two, over) = one.addingReportingOverflow(b.1)
        return (UInt128(_low: low, _high: two), past || over || a.0 != 0 || b.0 != 0 || (_high != 0 && rhs._high != 0))
    }
    func multipliedFullWidth(by other: UInt128) -> (high: UInt128, low: UInt128) {
        let (high, low) = _multiplyWide(_low, other._low)
        let a = _multiplyWide(_low, other._high), b = _multiplyWide(_high, other._low), c = _multiplyWide(_high, other._high)
        let middle = UInt128(_low: high, _high: 0) + UInt128(_low: a.1, _high: 0) + UInt128(_low: b.1, _high: 0)
        let top = UInt128(_low: c.1, _high: c.0) + UInt128(_low: a.0, _high: 0) + UInt128(_low: b.0, _high: 0) + UInt128(_low: middle._high, _high: 0)
        return (top, UInt128(_low: low, _high: middle._low))
    }
    func quotientAndRemainder(dividingBy rhs: UInt128) -> (quotient: UInt128, remainder: UInt128) {
        if rhs._high == 0 {
            if rhs._low == 0 { _trap("Division by zero") }
            if _high == 0 { return (UInt128(_low: _low / rhs._low, _high: 0), UInt128(_low: _low % rhs._low, _high: 0)) }
            let (low, rest) = _divideWide(_high % rhs._low, _low, rhs._low)
            return (UInt128(_low: low, _high: _high / rhs._low), UInt128(_low: rest, _high: 0))
        }
        if self < rhs { return (0, self) }
        // A first quotient by the top 64 bits of what divides, which is right or one too many
        let n = UInt64(rhs._high.leadingZeroBitCount)
        let by = (rhs &<< UInt128(_low: n, _high: 0))._high
        let half = self &>> 1
        var q = _divideWide(half._high, half._low, by).0 &>> (63 - n)
        if q != 0 { q -= 1 }
        var rest = self &- UInt128(_low: q, _high: 0) &* rhs
        if rest >= rhs { q += 1; rest = rest &- rhs }
        return (UInt128(_low: q, _high: 0), rest)
    }
    func dividingFullWidth(_ dividend: (high: UInt128, low: UInt128)) -> (quotient: UInt128, remainder: UInt128) {
        if self == 0 { _trap("Division by zero") }
        if dividend.high >= self { _trap("Quotient is not representable") }
        if _high == 0 {
            let (high, rest) = _divideWide(dividend.high._low, dividend.low._high, _low)
            let (low, left) = _divideWide(rest, dividend.low._low, _low)
            return (UInt128(_low: low, _high: high), UInt128(_low: left, _high: 0))
        }
        var rest = dividend.high, q = dividend.low
        for _ in 0..<128 {
            let past = rest._high >> 63 != 0
            rest = rest &<< 1 | q &>> 127
            q = q &<< 1
            if past || rest >= self { rest = rest &- self; q = q | 1 }
        }
        return (q, rest)
    }
    var magnitude: UInt128 { return self }
    var _highWord: UInt64 { return _high }
    func dividedReportingOverflow(by rhs: UInt128) -> (partialValue: UInt128, overflow: Bool) {
        if rhs == 0 { return (self, true) }
        return (self / rhs, false)
    }
    func remainderReportingOverflow(dividingBy rhs: UInt128) -> (partialValue: UInt128, overflow: Bool) {
        if rhs == 0 { return (self, true) }
        return (self % rhs, false)
    }
    var _lowWord: UInt64 { return _low }
    func hash(into hasher: inout Hasher) { hasher._feed(_low); hasher._feed(_high) }
    func advanced(by n: Int) -> UInt128 { return n < 0 ? self - UInt128(n.magnitude) : self + UInt128(n) }
    func distance(to other: UInt128) -> Int { return other < self ? 0 - Int(self - other) : Int(other - self) }
    var words: [UInt] { return [UInt(_low), UInt(_high)] }
    var description: String { return _wideText(self, 10, false) }
    init?(_ text: String) { self.init(text, radix: 10) }
    init?<S: StringProtocol>(_ text: S, radix: Int = 10) {
        guard let (size, negative) = _parseWide(String(text), radix) else { return nil }
        if negative && size != 0 { return nil }
        self = size
    }
    init(from decoder: any Decoder) throws { self = try decoder.singleValueContainer().decode(UInt128.self) }
    func encode(to encoder: any Encoder) throws { var c = encoder.singleValueContainer(); try c.encode(self) }
}

func _wideText<T: BinaryInteger>(_ x: T, _ radix: Int, _ uppercase: Bool) -> String {
    let negative = x < (0 as T)
    // As many digits at a time as a word holds
    var part = UInt64(radix), count = 1
    while true {
        let (more, over) = part.multipliedReportingOverflow(by: UInt64(radix))
        if over { break }
        part = more
        count += 1
    }
    var parts: [UInt64] = [], last: UInt64
    if x.bitWidth > 128 {
        var left = Array(x.words)
        if negative {
            var more = true
            for i in left.indices { (left[i], more) = (~left[i]).addingReportingOverflow(more ? 1 : 0) }
        }
        while let high = left.last, left.count > 1 || high >= UInt(part) {
            var rest: UInt = 0
            for i in left.indices.reversed() { (left[i], rest) = UInt(part).dividingFullWidth((rest, left[i])) }
            parts.append(UInt64(rest))
            while left.last == 0 { left.removeLast() }
        }
        last = UInt64(left.last ?? 0)
    } else {
        var left = UInt128(truncatingIfNeeded: x)
        if negative { left = 0 &- left }
        while left._high != 0 || left._low >= part {
            let (q, r) = left.quotientAndRemainder(dividingBy: UInt128(_low: part, _high: 0))
            parts.append(r._low)
            left = q
        }
        last = left._low
    }
    var out = _textOf(last, negative, radix, uppercase)
    for one in parts.reversed() {
        let text = _textOf(one, false, radix, uppercase)
        for _ in 0..<(count - text.utf8.count) { out += "0" }
        out += text
    }
    return out
}

func _parseWide(_ text: String, _ radix: Int) -> (UInt128, Bool)? {
    var value: UInt128 = 0
    var negative = false
    var digits = 0
    for (i, byte) in text.utf8.enumerated() {
        if i == 0 && (byte == 43 || byte == 45) {
            negative = byte == 45
            continue
        }
        let digit = _digitOf(byte)
        if digit >= radix { return nil }
        let (more, over) = value.multipliedReportingOverflow(by: UInt128(_low: UInt64(radix), _high: 0))
        let (sum, past) = more.addingReportingOverflow(UInt128(_low: UInt64(digit), _high: 0))
        if over || past { return nil }
        value = sum
        digits += 1
    }
    return digits == 0 ? nil : (value, negative)
}

// ---- between integers of which one isn't a word: the compiler calls these ----

func _wideTruncated<T: BinaryInteger, R: FixedWidthInteger>(_ x: T) -> R { return R(truncatingIfNeeded: x._lowWord) }
func _wideConverted<T: BinaryInteger, R: FixedWidthInteger>(_ x: T) -> R {
    let made = R(truncatingIfNeeded: x._lowWord)
    if _compareIntegers(made, x) != 0 {
        _trap(x < (0 as T) && !R.isSigned ? "Negative value is not representable" : "Not enough bits to represent the passed value")
    }
    return made
}
func _wideClamped<T: BinaryInteger, R: FixedWidthInteger>(_ x: T) -> R {
    let made = R(truncatingIfNeeded: x._lowWord)
    return _compareIntegers(made, x) == 0 ? made : (x < (0 as T) ? R.min : R.max)
}
func _wideReal<T: BinaryInteger, R: BinaryFloatingPoint>(_ x: T) -> R {
    let negative = x < (0 as T)
    var size = UInt128(truncatingIfNeeded: x)
    if negative { size = 0 &- size }
    var power = 0
    if size._high != 0 {
        // The top 64 bits, the last of which says whether anything was below
        power = 64 - size._high.leadingZeroBitCount
        let cut = size &<< UInt128(_low: UInt64(128 - power), _high: 0)
        size = size &>> UInt128(_low: UInt64(power), _high: 0)
        if cut != 0 { size = size | 1 }
    }
    let made = R(size._low) * R(_scale(1.0, power))
    return negative ? -made : made
}
