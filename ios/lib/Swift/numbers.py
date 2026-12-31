"""Writes Integers.swift and Floats.swift: what each type of number has, said once here."""
import os

HERE = os.path.dirname(os.path.abspath(__file__))
INTS = [('Int', 64, True), ('UInt', 64, False), ('Int8', 8, True), ('UInt8', 8, False), ('Int16', 16, True), ('UInt16', 16, False),
        ('Int32', 32, True), ('UInt32', 32, False), ('Int64', 64, True), ('UInt64', 64, False)]
FLOATS = [('Double', 64, 'UInt64', 11, 52), ('Float', 32, 'UInt32', 8, 23), ('CGFloat', 64, 'UInt64', 11, 52)]

out = ['// Written by numbers.py', '']
for name, bits, signed in INTS:
    layout = ('i' if signed else 'u') + str(bits)
    other = ('U' + name) if signed else name[1:]
    least = -(1 << (bits - 1)) if signed else 0
    most = (1 << (bits - 1)) - 1 if signed else (1 << bits) - 1
    magnitude = 'UInt' + name[3:] if signed else name
    out.append(f'''@frozen @_native("{layout}") struct {name}: FixedWidthInteger, {'SignedInteger' if signed else 'UnsignedInteger'}, _ExpressibleByBuiltinIntegerLiteral, CVarArg {{
    typealias IntegerLiteralType = {name}
    typealias Magnitude = {magnitude}
    typealias Stride = Int
    typealias Words = [UInt]
    @_native("same") init(integerLiteral value: {name})
    @_native("same") init(_ value: {name})
    @_native("zero") init()
    @_native("convert") init<T: BinaryInteger>(_ source: T)
    @_native("from_float") init<T: BinaryFloatingPoint>(_ source: T)
    @_native("truncate") init<T: BinaryInteger>(truncatingIfNeeded source: T)
    @_native("clamp") init<T: BinaryInteger>(clamping source: T)
    init?<T: BinaryInteger>(exactly source: T) {{
        let made = {name}(truncatingIfNeeded: source)
        if made != source || (made < 0) != (source < 0) {{ return nil }}
        self = made
    }}
    init?<T: BinaryFloatingPoint>(exactly source: T) {{
        if !_fitsInteger(Double(source), {float(least)!r}, {float(1 << (bits - 1) if signed else 1 << bits)!r}) {{ return nil }}
        self.init(source)
    }}
    init(_truncatingBits bits: UInt) {{ self.init(truncatingIfNeeded: bits) }}
    static var bitWidth: Int {{ return {bits} }}
    static var min: {name} {{ return {least} }}
    static var max: {name} {{ return {most} }}
    static var isSigned: Bool {{ return {'true' if signed else 'false'} }}
    @_native("add") static func + (lhs: {name}, rhs: {name}) -> {name}
    @_native("sub") static func - (lhs: {name}, rhs: {name}) -> {name}
    @_native("mul") static func * (lhs: {name}, rhs: {name}) -> {name}
    @_native("div") static func / (lhs: {name}, rhs: {name}) -> {name}
    @_native("rem") static func % (lhs: {name}, rhs: {name}) -> {name}
    @_native("wrap_add") static func &+ (lhs: {name}, rhs: {name}) -> {name}
    @_native("wrap_sub") static func &- (lhs: {name}, rhs: {name}) -> {name}
    @_native("wrap_mul") static func &* (lhs: {name}, rhs: {name}) -> {name}
    @_native("and") static func & (lhs: {name}, rhs: {name}) -> {name}
    @_native("or") static func | (lhs: {name}, rhs: {name}) -> {name}
    @_native("xor") static func ^ (lhs: {name}, rhs: {name}) -> {name}
    @_native("not") static prefix func ~ (x: {name}) -> {name}
    @_native("shl") static func &<< (lhs: {name}, rhs: {name}) -> {name}
    @_native("shr") static func &>> (lhs: {name}, rhs: {name}) -> {name}
    @_native("eq") static func == (lhs: {name}, rhs: {name}) -> Bool
    @_native("ne") static func != (lhs: {name}, rhs: {name}) -> Bool
    @_native("lt") static func < (lhs: {name}, rhs: {name}) -> Bool
    @_native("le") static func <= (lhs: {name}, rhs: {name}) -> Bool
    @_native("gt") static func > (lhs: {name}, rhs: {name}) -> Bool
    @_native("ge") static func >= (lhs: {name}, rhs: {name}) -> Bool
    @inline(__always) static func += (lhs: inout {name}, rhs: {name}) {{ lhs = lhs + rhs }}
    @inline(__always) static func -= (lhs: inout {name}, rhs: {name}) {{ lhs = lhs - rhs }}
    @inline(__always) static func *= (lhs: inout {name}, rhs: {name}) {{ lhs = lhs * rhs }}
    @inline(__always) static func /= (lhs: inout {name}, rhs: {name}) {{ lhs = lhs / rhs }}
    @inline(__always) static func %= (lhs: inout {name}, rhs: {name}) {{ lhs = lhs % rhs }}
    @inline(__always) static func &= (lhs: inout {name}, rhs: {name}) {{ lhs = lhs & rhs }}
    @inline(__always) static func |= (lhs: inout {name}, rhs: {name}) {{ lhs = lhs | rhs }}
    @inline(__always) static func ^= (lhs: inout {name}, rhs: {name}) {{ lhs = lhs ^ rhs }}
    @inline(__always) static func &<<= (lhs: inout {name}, rhs: {name}) {{ lhs = lhs &<< rhs }}
    @inline(__always) static func &>>= (lhs: inout {name}, rhs: {name}) {{ lhs = lhs &>> rhs }}
    @_native("popcount") var nonzeroBitCount: Int {{ get }}
    @_native("clz") var leadingZeroBitCount: Int {{ get }}
    @_native("ctz") var trailingZeroBitCount: Int {{ get }}
    @_native("byteswap") var byteSwapped: {name} {{ get }}
    @_native("add_flag") func addingReportingOverflow(_ rhs: {name}) -> (partialValue: {name}, overflow: Bool)
    @_native("sub_flag") func subtractingReportingOverflow(_ rhs: {name}) -> (partialValue: {name}, overflow: Bool)
    @_native("mul_flag") func multipliedReportingOverflow(by rhs: {name}) -> (partialValue: {name}, overflow: Bool)
    func dividedReportingOverflow(by rhs: {name}) -> (partialValue: {name}, overflow: Bool) {{
        if rhs == 0 {{ return (self, true) }}
        {'if self == ' + name + '.min && rhs == -1 { return (self, true) }' if signed else ''}
        return (self / rhs, false)
    }}
    func remainderReportingOverflow(dividingBy rhs: {name}) -> (partialValue: {name}, overflow: Bool) {{
        if rhs == 0 {{ return (self, true) }}
        {'if self == ' + name + '.min && rhs == -1 { return (0, true) }' if signed else ''}
        return (self % rhs, false)
    }}
    var magnitude: {magnitude} {{ {'return ' + magnitude + '(truncatingIfNeeded: self < 0 ? 0 &- self : self)' if signed else 'return self'} }}
    func hash(into hasher: inout Hasher) {{ hasher._feed(UInt64(truncatingIfNeeded: self)) }}
    func advanced(by n: Int) -> {name} {{ return {'self + ' + name + '(n)' if signed else 'n < 0 ? self - ' + name + '(0 - n) : self + ' + name + '(n)'} }}
    func distance(to other: {name}) -> Int {{ return {'Int(other) - Int(self)' if signed else 'other < self ? 0 - Int(self - other) : Int(other - self)'} }}
    var words: [UInt] {{ return [UInt(truncatingIfNeeded: self)] }}
    var description: String {{ return {'_textOf(Int64(self))' if signed else '_textOf(UInt64(self))'} }}
    init?(_ text: String) {{ self.init(text, radix: 10) }}
    var _varArg: (Int, UInt64) {{ return (0, UInt64(truncatingIfNeeded: self)) }}
    init(from decoder: any Decoder) throws {{ self = try decoder.singleValueContainer().decode({name}.self) }}
    func encode(to encoder: any Encoder) throws {{ var c = encoder.singleValueContainer(); try c.encode(self) }}''')
    if bits > 8:
        out.append(f'''    init(bigEndian value: {name}) {{ self = value.byteSwapped }}
    init(littleEndian value: {name}) {{ self = value }}
    var bigEndian: {name} {{ return byteSwapped }}
    var littleEndian: {name} {{ return self }}''')
    else:
        out.append(f'''    init(bigEndian value: {name}) {{ self = value }}
    init(littleEndian value: {name}) {{ self = value }}
    var bigEndian: {name} {{ return self }}
    var littleEndian: {name} {{ return self }}''')
    if signed:
        out.append(f'''    @_native("neg") static prefix func - (x: {name}) -> {name}
    func signum() -> {name} {{ return self < 0 ? -1 : (self == 0 ? 0 : 1) }}''')
    out.append(f'''    @_native("same_bits") init(bitPattern x: {other})''')
    if name in ('Int', 'UInt'):
        out.append('''    init(bitPattern pointer: UnsafeRawPointer?) { self = %s(bitPattern: _bits(pointer, %s.self)) }
    init(bitPattern pointer: UnsafeMutableRawPointer?) { self = %s(bitPattern: _bits(pointer, %s.self)) }
    init<P>(bitPattern pointer: UnsafePointer<P>?) { self = %s(bitPattern: _bits(pointer, %s.self)) }
    init<P>(bitPattern pointer: UnsafeMutablePointer<P>?) { self = %s(bitPattern: _bits(pointer, %s.self)) }''' % ((name, other) * 4))
    out.append('}\n')
open(os.path.join(HERE, 'Integers.swift'), 'w').write('\n'.join(out))

out = ['// Written by numbers.py', '']
for name, bits, pattern, exponent, fraction in FLOATS:
    layout = 'f' + str(bits)
    bias = (1 << (exponent - 1)) - 1
    greatest = '1.7976931348623157e308' if bits == 64 else '3.4028234663852886e38'
    normal = '2.2250738585072014e-308' if bits == 64 else '1.1754943508222875e-38'
    least = '4.9406564584124654e-324' if bits == 64 else '1.401298464324817e-45'
    ulp = '2.220446049250313e-16' if bits == 64 else '1.1920928955078125e-07'
    out.append(f'''@frozen @_native("{layout}") struct {name}: BinaryFloatingPoint, LosslessStringConvertible, CustomDebugStringConvertible, CVarArg, Codable {{
    typealias FloatLiteralType = {name}
    typealias IntegerLiteralType = {name}
    typealias RawExponent = UInt
    typealias RawSignificand = {pattern}
    typealias Exponent = Int
    typealias Magnitude = {name}
    typealias Stride = {name}
    typealias NativeType = Double
    @_native("same") init(floatLiteral value: {name})
    @_native("same") init(integerLiteral value: {name})
    @_native("same") init(_ value: {name})
    @_native("zero") init()
    @_native("from_int") init<T: BinaryInteger>(_ source: T)
    @_native("convert_float") init<T: BinaryFloatingPoint>(_ source: T)
    @_native("from_bits") init(bitPattern: {pattern})
    @_native("to_bits") var bitPattern: {pattern} {{ get }}
    init?<T: BinaryInteger>(exactly source: T) {{
        let made = {name}(source)
        if !_fitsInteger(Double(made), -9223372036854775808.0, 18446744073709551616.0) || T(made) != source {{ return nil }}
        self = made
    }}
    init?<T: BinaryFloatingPoint>(exactly source: T) {{
        let made = {name}(source)
        if T(made) != source {{ return nil }}
        self = made
    }}
    init(sign: FloatingPointSign, exponentBitPattern: UInt, significandBitPattern: {pattern}) {{
        self.init(bitPattern: ((sign == .minus ? 1 : 0) as {pattern}) << {bits - 1} | {pattern}(exponentBitPattern) << {fraction} | significandBitPattern)
    }}
    init(sign: FloatingPointSign, exponent: Int, significand: {name}) {{
        self = {name}(_scale(Double(significand), exponent))
        if sign == .minus {{ self = -self }}
    }}
    init(signOf: {name}, magnitudeOf: {name}) {{ self = signOf.sign == magnitudeOf.sign ? magnitudeOf : -magnitudeOf }}
    init(nan payload: {pattern}, signaling: Bool) {{ self = {name}.nan }}
    static var radix: Int {{ return 2 }}
    static var nan: {name} {{ return {name}(bitPattern: {hex(((1 << exponent) - 1) << fraction | 1 << (fraction - 1))}) }}
    static var signalingNaN: {name} {{ return {name}(bitPattern: {hex(((1 << exponent) - 1) << fraction | 1 << (fraction - 2))}) }}
    static var infinity: {name} {{ return {name}(bitPattern: {hex(((1 << exponent) - 1) << fraction)}) }}
    static var greatestFiniteMagnitude: {name} {{ return {greatest} }}
    static var leastNormalMagnitude: {name} {{ return {normal} }}
    static var leastNonzeroMagnitude: {name} {{ return {name}(bitPattern: 1) }}
    static var ulpOfOne: {name} {{ return {ulp} }}
    static var pi: {name} {{ return {'3.141592653589793' if bits == 64 else '3.1415925'} }}
    static var exponentBitCount: Int {{ return {exponent} }}
    static var significandBitCount: Int {{ return {fraction} }}
    @_native("fadd") static func + (lhs: {name}, rhs: {name}) -> {name}
    @_native("fsub") static func - (lhs: {name}, rhs: {name}) -> {name}
    @_native("fmul") static func * (lhs: {name}, rhs: {name}) -> {name}
    @_native("fdiv") static func / (lhs: {name}, rhs: {name}) -> {name}
    @_native("fneg") static prefix func - (x: {name}) -> {name}
    @_native("feq") static func == (lhs: {name}, rhs: {name}) -> Bool
    @_native("fne") static func != (lhs: {name}, rhs: {name}) -> Bool
    @_native("flt") static func < (lhs: {name}, rhs: {name}) -> Bool
    @_native("fle") static func <= (lhs: {name}, rhs: {name}) -> Bool
    @_native("fgt") static func > (lhs: {name}, rhs: {name}) -> Bool
    @_native("fge") static func >= (lhs: {name}, rhs: {name}) -> Bool
    @inline(__always) static func += (lhs: inout {name}, rhs: {name}) {{ lhs = lhs + rhs }}
    @inline(__always) static func -= (lhs: inout {name}, rhs: {name}) {{ lhs = lhs - rhs }}
    @inline(__always) static func *= (lhs: inout {name}, rhs: {name}) {{ lhs = lhs * rhs }}
    @inline(__always) static func /= (lhs: inout {name}, rhs: {name}) {{ lhs = lhs / rhs }}
    @_native("fsqrt") func squareRoot() -> {name}
    @_native("fabs") var magnitude: {name} {{ get }}
    @_native("fmin") static func minimum(_ x: {name}, _ y: {name}) -> {name}
    @_native("fmax") static func maximum(_ x: {name}, _ y: {name}) -> {name}
    mutating func formSquareRoot() {{ self = squareRoot() }}
    mutating func negate() {{ self = -self }}
    func remainder(dividingBy other: {name}) -> {name} {{ return {name}(_ieeeRemainder(Double(self), Double(other))) }}
    func truncatingRemainder(dividingBy other: {name}) -> {name} {{ return {name}(_fmod(Double(self), Double(other))) }}
    mutating func formRemainder(dividingBy other: {name}) {{ self = remainder(dividingBy: other) }}
    mutating func formTruncatingRemainder(dividingBy other: {name}) {{ self = truncatingRemainder(dividingBy: other) }}
    func addingProduct(_ lhs: {name}, _ rhs: {name}) -> {name} {{ return {name}(_fma(Double(lhs), Double(rhs), Double(self))) }}
    mutating func addProduct(_ lhs: {name}, _ rhs: {name}) {{ self = addingProduct(lhs, rhs) }}
    func rounded(_ rule: FloatingPointRoundingRule) -> {name} {{ return {name}(_rounded(Double(self), rule)) }}
    mutating func round(_ rule: FloatingPointRoundingRule) {{ self = rounded(rule) }}
    var sign: FloatingPointSign {{ return bitPattern >> {bits - 1} == 0 ? .plus : .minus }}
    var exponentBitPattern: UInt {{ return UInt(bitPattern >> {fraction}) & {(1 << exponent) - 1} }}
    var significandBitPattern: {pattern} {{ return bitPattern & {(1 << fraction) - 1} }}
    var exponent: Int {{
        if self == 0 {{ return Int.min }}
        if !isFinite {{ return Int.max }}
        if exponentBitPattern == 0 {{ return {1 - bias - fraction} + ({bits - 1} - significandBitPattern.leadingZeroBitCount) }}
        return Int(exponentBitPattern) - {bias}
    }}
    var significand: {name} {{
        if self == 0 || !isFinite {{ return magnitude }}
        return {name}(_scale(Double(magnitude), 0 - exponent))
    }}
    var ulp: {name} {{
        if !isFinite {{ return .nan }}
        if exponentBitPattern == 0 {{ return .leastNonzeroMagnitude }}
        return {name}(bitPattern: magnitude.bitPattern + 1) - magnitude
    }}
    var binade: {name} {{ return {name}(sign: sign, exponent: exponent, significand: 1) }}
    var significandWidth: Int {{ return significandBitPattern == 0 ? 0 : {fraction} - significandBitPattern.trailingZeroBitCount }}
    var nextUp: {name} {{
        if isNaN || self == .infinity {{ return self }}
        if self == 0 {{ return .leastNonzeroMagnitude }}
        return {name}(bitPattern: self < 0 ? bitPattern - 1 : bitPattern + 1)
    }}
    var nextDown: {name} {{ return -(-self).nextUp }}
    func isEqual(to other: {name}) -> Bool {{ return self == other }}
    func isLess(than other: {name}) -> Bool {{ return self < other }}
    func isLessThanOrEqualTo(_ other: {name}) -> Bool {{ return self <= other }}
    func isTotallyOrdered(belowOrEqualTo other: {name}) -> Bool {{ return self <= other }}
    var isNormal: Bool {{ return isFinite && exponentBitPattern != 0 }}
    var isFinite: Bool {{ return exponentBitPattern != {(1 << exponent) - 1} }}
    var isZero: Bool {{ return self == 0 }}
    var isSubnormal: Bool {{ return exponentBitPattern == 0 && significandBitPattern != 0 }}
    var isInfinite: Bool {{ return magnitude == .infinity }}
    var isNaN: Bool {{ return self != self }}
    var isSignalingNaN: Bool {{ return false }}
    var isCanonical: Bool {{ return true }}
    var floatingPointClass: FloatingPointClassification {{
        if isNaN {{ return .quietNaN }}
        if isInfinite {{ return sign == .minus ? .negativeInfinity : .positiveInfinity }}
        if isZero {{ return sign == .minus ? .negativeZero : .positiveZero }}
        if isSubnormal {{ return sign == .minus ? .negativeSubnormal : .positiveSubnormal }}
        return sign == .minus ? .negativeNormal : .positiveNormal
    }}
    func hash(into hasher: inout Hasher) {{ hasher._feed(UInt64((self == 0 ? 0 : self).bitPattern)) }}
    func advanced(by n: {name}) -> {name} {{ return self + n }}
    func distance(to other: {name}) -> {name} {{ return other - self }}
    var description: String {{ return {'_textOf(Double(self))' if bits == 64 else '_textOf(self)'} }}
    var debugDescription: String {{ return description }}
    init?(_ text: String) {{
        guard let value = _parseDouble(text) else {{ return nil }}
        self = {name}(value)
    }}
    init?<S: StringProtocol>(_ text: S) {{ self.init(String(text)) }}
    var _varArg: (Int, UInt64) {{ return (1, Double(self).bitPattern) }}
    init(from decoder: any Decoder) throws {{ self = {name}(try decoder.singleValueContainer().decode({name if name != 'CGFloat' else 'Double'}.self)) }}
    func encode(to encoder: any Encoder) throws {{ var c = encoder.singleValueContainer(); try c.encode({'self' if name != 'CGFloat' else 'Double(self)'}) }}''')
    if name == 'CGFloat':
        out.append('''    var native: Double { return Double(self) }''')
    out.append('}\n')
open(os.path.join(HERE, 'Floats.swift'), 'w').write('\n'.join(out))
