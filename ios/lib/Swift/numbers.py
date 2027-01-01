"""Writes Integers.swift, Floats.swift and Wide.swift: what each type of number has, said once here."""
import os

HERE = os.path.dirname(os.path.abspath(__file__))
INTS = [('Int', 64, True), ('UInt', 64, False), ('Int8', 8, True), ('UInt8', 8, False), ('Int16', 16, True), ('UInt16', 16, False),
        ('Int32', 32, True), ('UInt32', 32, False), ('Int64', 64, True), ('UInt64', 64, False)]
# A `Float16` goes by way of a `Double`, which holds all that could decide its last digit.
FUSED = ['@_native("fused") func addingProduct(_ lhs: {name}, _ rhs: {name}) -> {name}',
         'func addingProduct(_ lhs: {name}, _ rhs: {name}) -> {name} {{ return {name}(Double(self).addingProduct(Double(lhs), Double(rhs))) }}']
FLOATS = [('Double', 64, 'UInt64', 11, 52), ('Float', 32, 'UInt32', 8, 23), ('Float16', 16, 'UInt16', 5, 10), ('CGFloat', 64, 'UInt64', 11, 52)]

out = ['// Written by numbers.py', '']
for name, bits, signed in INTS:
    layout = ('i' if signed else 'u') + str(bits)
    other = ('U' + name) if signed else name[1:]
    least = -(1 << (bits - 1)) if signed else 0
    most = (1 << (bits - 1)) - 1 if signed else (1 << bits) - 1
    magnitude = 'UInt' + name[3:] if signed else name
    out.append(f'''@frozen @_native("{layout}") struct {name}: FixedWidthInteger, {'SignedInteger' if signed else 'UnsignedInteger'}, _ExpressibleByBuiltinIntegerLiteral, CVarArg, Codable {{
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
    func advanced(by n: Int) -> {name} {{ return {('self + n' if name == 'Int' else 'self + ' + name + '(n)' if bits == 64 else name + '(Int(self) + n)') if signed else 'n < 0 ? self - ' + name + '(0 - n) : self + ' + name + '(n)'} }}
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
        out.append('''    init(bitPattern pointer: OpaquePointer?) { self = %s(bitPattern: _bits(pointer, %s.self)) }
    init<P: _Pointer>(bitPattern pointer: P?) { self = %s(bitPattern: _bits(pointer, %s.self)) }''' % ((name, other) * 2))
    out.append('}\n')
out.append('\nfunc numericCast<T: BinaryInteger, U: BinaryInteger>(_ x: T) -> U { return U(x) }\n')
open(os.path.join(HERE, 'Integers.swift'), 'w').write('\n'.join(out))

out = ['// Written by numbers.py', '']
for name, bits, pattern, exponent, fraction in FLOATS:
    layout = 'f' + str(bits)
    others = '\n'.join(f'    @_native("convert_float") init(_ value: {one[0]})' for one in FLOATS if one[0] != name)
    coded = {'CGFloat': 'Double', 'Float16': 'Float'}.get(name, name)
    bias = (1 << (exponent - 1)) - 1
    greatest = {64: '1.7976931348623157e308', 32: '3.4028234663852886e38', 16: '65504.0'}[bits]
    normal = {64: '2.2250738585072014e-308', 32: '1.1754943508222875e-38', 16: '6.103515625e-05'}[bits]
    least = '4.9406564584124654e-324' if bits == 64 else '1.401298464324817e-45'
    ulp = {64: '2.220446049250313e-16', 32: '1.1920928955078125e-07', 16: '0.0009765625'}[bits]
    out.append(f'''@frozen @_native("{layout}") struct {name}: BinaryFloatingPoint, LosslessStringConvertible, CustomDebugStringConvertible, {'TextOutputStreamable, ' if name != 'CGFloat' else ''}{'CVarArg, ' if bits > 16 else ''}Codable, _ExpressibleByBuiltinIntegerLiteral {{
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
{others}
    @_native("zero") init()
    @_native("from_int") init<T: BinaryInteger>(_ source: T)
    @_native("convert_float") init<T: BinaryFloatingPoint>(_ source: T)
    @_native("{'from_bits' if bits > 16 else 'same'}") init(bitPattern: {pattern})
    @_native("{'to_bits' if bits > 16 else 'same'}") var bitPattern: {pattern} {{ get }}
    init?<T: BinaryInteger>(exactly source: T) {{
        let made = {name}(source)
        if T(exactly: made) != source {{ return nil }}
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
    init(nan payload: {pattern}, signaling: Bool) {{
        precondition(payload < {1 << (fraction - 2)}, "NaN payload is not encodable.")
        self.init(bitPattern: {name}.infinity.bitPattern | (signaling ? {1 << (fraction - 2)} : {1 << (fraction - 1)}) | payload)
    }}
    static var radix: Int {{ return 2 }}
    static var nan: {name} {{ return {name}(bitPattern: {hex(((1 << exponent) - 1) << fraction | 1 << (fraction - 1))}) }}
    static var signalingNaN: {name} {{ return {name}(bitPattern: {hex(((1 << exponent) - 1) << fraction | 1 << (fraction - 2))}) }}
    static var infinity: {name} {{ return {name}(bitPattern: {hex(((1 << exponent) - 1) << fraction)}) }}
    static var greatestFiniteMagnitude: {name} {{ return {greatest} }}
    static var leastNormalMagnitude: {name} {{ return {normal} }}
    static var leastNonzeroMagnitude: {name} {{ return {name}(bitPattern: 1) }}
    static var ulpOfOne: {name} {{ return {ulp} }}
    static var pi: {name} {{ return { {64: '3.141592653589793', 32: '3.1415925', 16: '3.140625'}[bits]} }}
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
    {FUSED[name == 'Float16'].format(name=name)}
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
        return ({name}(bitPattern: magnitude.bitPattern ^ 1) - magnitude).magnitude
    }}
    var binade: {name} {{ return isFinite ? {name}(sign: sign, exponent: exponent, significand: 1) : {name}.nan }}
    var significandWidth: Int {{
        if isNormal {{ return significandBitPattern == 0 ? 0 : {fraction} - significandBitPattern.trailingZeroBitCount }}
        if !isSubnormal {{ return -1 }}
        return {bits - 1} - significandBitPattern.trailingZeroBitCount - significandBitPattern.leadingZeroBitCount
    }}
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
    var isSignalingNaN: Bool {{ return isNaN && bitPattern & {1 << (fraction - 1)} == 0 }}
    var isCanonical: Bool {{ return true }}
    var floatingPointClass: FloatingPointClassification {{
        if isNaN {{ return isSignalingNaN ? .signalingNaN : .quietNaN }}
        if isInfinite {{ return sign == .minus ? .negativeInfinity : .positiveInfinity }}
        if isZero {{ return sign == .minus ? .negativeZero : .positiveZero }}
        if isSubnormal {{ return sign == .minus ? .negativeSubnormal : .positiveSubnormal }}
        return sign == .minus ? .negativeNormal : .positiveNormal
    }}
    func hash(into hasher: inout Hasher) {{ hasher._feed(UInt64((self == 0 ? 0 : self).bitPattern)) }}
    func advanced(by n: {name}) -> {name} {{ return self + n }}
    func distance(to other: {name}) -> {name} {{ return other - self }}
    func write<Target: TextOutputStream>(to target: inout Target) {{ target.write(description) }}
    var description: String {{ return {'_textOf(Double(self))' if bits == 64 else '_textOf(self)'} }}
    var debugDescription: String {{ return isNaN ? _textOfNaN(sign == .minus, isSignalingNaN, UInt64(significandBitPattern & {(1 << (fraction - 2)) - 1})) : description }}
    init?(_ text: String) {{
        var bits: UInt64 = 0
        guard _readReal(text, {bits // 8}, &bits) else {{ return nil }}
        self.init(bitPattern: {pattern}(truncatingIfNeeded: bits))
    }}
    init?<S: StringProtocol>(_ text: S) {{ self.init(String(text)) }}
{'    var _varArg: (Int, UInt64) { return (1, Double(self).bitPattern) }' if bits > 16 else ''}
    init(from decoder: any Decoder) throws {{ self = {name}(try decoder.singleValueContainer().decode({coded}.self)) }}
    func encode(to encoder: any Encoder) throws {{ var c = encoder.singleValueContainer(); try c.encode({'self' if name == coded else coded + '(self)'}) }}''')

    if name == 'CGFloat':
        out.append('''    var native: Double { return Double(self) }''')
    out.append('}\n')
open(os.path.join(HERE, 'Floats.swift'), 'w').write('\n'.join(out))

WIDE = [('Int128', True), ('UInt128', False)]
out = ['// Written by numbers.py', '',
       '@_native("rt.div_wide") func _divideWide(_ high: UInt64, _ low: UInt64, _ by: UInt64) -> (UInt64, UInt64)', '',
       '@inline(never) func _overflow() -> Never { _trap("arithmetic overflow") }', '']
for name, signed in WIDE:
    other = 'UInt128' if signed else 'Int128'
    word = 'Int64' if signed else 'UInt64'
    top = 'Int64(bitPattern: %s)' if signed else '%s'
    out.append(f"""@frozen struct {name}: FixedWidthInteger, {'SignedInteger' if signed else 'UnsignedInteger'}, _ExpressibleByBuiltinIntegerLiteral, Codable {{
    typealias IntegerLiteralType = {name}
    typealias Magnitude = UInt128
    typealias Stride = Int
    typealias Words = [UInt]
    init(_truncatingBits bits: UInt) {{ self.init(truncatingIfNeeded: bits) }}
    var _low: UInt64, _high: UInt64
    init(_low: UInt64, _high: UInt64) {{ self._low = _low; self._high = _high }}
    init() {{ _low = 0; _high = 0 }}
    init(integerLiteral value: {name}) {{ self = value }}
    init(_ value: {name}) {{ self = value }}
    init<T: BinaryInteger>(_ source: T) {{
        _low = source._lowWord
        _high = source._highWord
        if {'(source < (0 as T)) != (Int64(bitPattern: _high) < 0)' if signed else 'source < (0 as T)'} {{ _trap({'"Not enough bits to represent the passed value"' if signed else '"Negative value is not representable"'}) }}
    }}
    init<T: BinaryInteger>(truncatingIfNeeded source: T) {{ _low = source._lowWord; _high = source._highWord }}
    init<T: BinaryInteger>(clamping source: T) {{
        _low = source._lowWord
        _high = source._highWord
        {'if (source < (0 as T)) != (Int64(bitPattern: _high) < 0) { self = source < (0 as T) ? Self.min : Self.max }' if signed else 'if source < (0 as T) { self = 0 }'}
    }}
    init?<T: BinaryInteger>(exactly source: T) {{
        _low = source._lowWord
        _high = source._highWord
        if {'(source < (0 as T)) != (Int64(bitPattern: _high) < 0)' if signed else 'source < (0 as T)'} {{ return nil }}
    }}
    init<T: BinaryFloatingPoint>(_ source: T) {{
        guard let made = Self(_whole: Double(source).rounded(.towardZero)) else {{ _trap("Double value cannot be converted to {name} because it is either infinite or NaN, or not in its range") }}
        self = made
    }}
    init?<T: BinaryFloatingPoint>(exactly source: T) {{
        let x = Double(source)
        guard x == x.rounded(.towardZero), let made = Self(_whole: x) else {{ return nil }}
        self = made
    }}
    init?(_whole x: Double) {{
        if !x.isFinite || x >= {'1.7014118346046923e+38' if signed else '3.402823669209385e+38'} || x < {'-1.7014118346046923e+38' if signed else '0.0'} {{ return nil }}
        let size = x.magnitude
        if size < 1.0 {{ self.init(); return }}
        let bits = UInt128(_low: size.significandBitPattern | 1 << 52, _high: 0)
        let power = size.exponent - 52
        let whole = power < 0 ? bits >> (0 - power) : bits << power
        self.init(_low: whole._low, _high: whole._high)
        {'if x < 0.0 { self = 0 &- self }' if signed else ''}
    }}
    init(bitPattern x: {other}) {{ _low = x._low; _high = x._high }}
    static var bitWidth: Int {{ return 128 }}
    static var min: {name} {{ return {name}(_low: 0, _high: {'1 << 63' if signed else '0'}) }}
    static var max: {name} {{ return {name}(_low: UInt64.max, _high: {'UInt64.max >> 1' if signed else 'UInt64.max'}) }}
    static var isSigned: Bool {{ return {'true' if signed else 'false'} }}
    static func + (lhs: {name}, rhs: {name}) -> {name} {{
        let (made, over) = lhs.addingReportingOverflow(rhs)
        if over {{ _overflow() }}
        return made
    }}
    static func - (lhs: {name}, rhs: {name}) -> {name} {{
        let (made, over) = lhs.subtractingReportingOverflow(rhs)
        if over {{ _overflow() }}
        return made
    }}
    static func * (lhs: {name}, rhs: {name}) -> {name} {{
        let (made, over) = lhs.multipliedReportingOverflow(by: rhs)
        if over {{ _overflow() }}
        return made
    }}
    static func / (lhs: {name}, rhs: {name}) -> {name} {{ return lhs.quotientAndRemainder(dividingBy: rhs).quotient }}
    static func % (lhs: {name}, rhs: {name}) -> {name} {{ return lhs.quotientAndRemainder(dividingBy: rhs).remainder }}
    static func &+ (lhs: {name}, rhs: {name}) -> {name} {{
        let (low, carry) = lhs._low.addingReportingOverflow(rhs._low)
        return {name}(_low: low, _high: lhs._high &+ rhs._high &+ (carry ? 1 : 0))
    }}
    static func &- (lhs: {name}, rhs: {name}) -> {name} {{
        let (low, borrow) = lhs._low.subtractingReportingOverflow(rhs._low)
        return {name}(_low: low, _high: lhs._high &- rhs._high &- (borrow ? 1 : 0))
    }}
    static func &* (lhs: {name}, rhs: {name}) -> {name} {{
        let (high, low) = _multiplyWide(lhs._low, rhs._low)
        return {name}(_low: low, _high: high &+ lhs._low &* rhs._high &+ lhs._high &* rhs._low)
    }}
    static func & (lhs: {name}, rhs: {name}) -> {name} {{ return {name}(_low: lhs._low & rhs._low, _high: lhs._high & rhs._high) }}
    static func | (lhs: {name}, rhs: {name}) -> {name} {{ return {name}(_low: lhs._low | rhs._low, _high: lhs._high | rhs._high) }}
    static func ^ (lhs: {name}, rhs: {name}) -> {name} {{ return {name}(_low: lhs._low ^ rhs._low, _high: lhs._high ^ rhs._high) }}
    static prefix func ~ (x: {name}) -> {name} {{ return {name}(_low: ~x._low, _high: ~x._high) }}
    static func &<< (lhs: {name}, rhs: {name}) -> {name} {{
        let n = rhs._low & 127
        if n == 0 {{ return lhs }}
        if n >= 64 {{ return {name}(_low: 0, _high: lhs._low &<< (n - 64)) }}
        return {name}(_low: lhs._low &<< n, _high: lhs._high &<< n | lhs._low &>> (64 - n))
    }}
    static func &>> (lhs: {name}, rhs: {name}) -> {name} {{
        let n = rhs._low & 127
        if n == 0 {{ return lhs }}
        let high = {'Int64(bitPattern: lhs._high)' if signed else 'lhs._high'}
        if n >= 64 {{ return {name}(_low: UInt64(truncatingIfNeeded: high &>> {word}(n - 64)), _high: {'UInt64(truncatingIfNeeded: high &>> 63)' if signed else '0'}) }}
        return {name}(_low: lhs._low &>> n | lhs._high &<< (64 - n), _high: UInt64(truncatingIfNeeded: high &>> {word}(n)))
    }}
    static func == (lhs: {name}, rhs: {name}) -> Bool {{ return lhs._low == rhs._low && lhs._high == rhs._high }}
    static func != (lhs: {name}, rhs: {name}) -> Bool {{ return lhs._low != rhs._low || lhs._high != rhs._high }}
    static func < (lhs: {name}, rhs: {name}) -> Bool {{ return lhs._high == rhs._high ? lhs._low < rhs._low : {top % 'lhs._high'} < {top % 'rhs._high'} }}
    static func <= (lhs: {name}, rhs: {name}) -> Bool {{ return !(rhs < lhs) }}
    static func > (lhs: {name}, rhs: {name}) -> Bool {{ return rhs < lhs }}
    static func >= (lhs: {name}, rhs: {name}) -> Bool {{ return !(lhs < rhs) }}
    static func += (lhs: inout {name}, rhs: {name}) {{ lhs = lhs + rhs }}
    static func -= (lhs: inout {name}, rhs: {name}) {{ lhs = lhs - rhs }}
    static func *= (lhs: inout {name}, rhs: {name}) {{ lhs = lhs * rhs }}
    static func /= (lhs: inout {name}, rhs: {name}) {{ lhs = lhs / rhs }}
    static func %= (lhs: inout {name}, rhs: {name}) {{ lhs = lhs % rhs }}
    static func &= (lhs: inout {name}, rhs: {name}) {{ lhs = lhs & rhs }}
    static func |= (lhs: inout {name}, rhs: {name}) {{ lhs = lhs | rhs }}
    static func ^= (lhs: inout {name}, rhs: {name}) {{ lhs = lhs ^ rhs }}
    static func &<<= (lhs: inout {name}, rhs: {name}) {{ lhs = lhs &<< rhs }}
    static func &>>= (lhs: inout {name}, rhs: {name}) {{ lhs = lhs &>> rhs }}
    var nonzeroBitCount: Int {{ return _low.nonzeroBitCount + _high.nonzeroBitCount }}
    var leadingZeroBitCount: Int {{ return _high == 0 ? 64 + _low.leadingZeroBitCount : _high.leadingZeroBitCount }}
    var trailingZeroBitCount: Int {{ return _low == 0 ? 64 + _high.trailingZeroBitCount : _low.trailingZeroBitCount }}
    var byteSwapped: {name} {{ return {name}(_low: _high.byteSwapped, _high: _low.byteSwapped) }}
    init(bigEndian value: {name}) {{ self = value.byteSwapped }}
    init(littleEndian value: {name}) {{ self = value }}
    var bigEndian: {name} {{ return byteSwapped }}
    var littleEndian: {name} {{ return self }}
    func addingReportingOverflow(_ rhs: {name}) -> (partialValue: {name}, overflow: Bool) {{
        let made = self &+ rhs
        return (made, {'(self ^ made) & (rhs ^ made) < 0' if signed else 'made < self'})
    }}
    func subtractingReportingOverflow(_ rhs: {name}) -> (partialValue: {name}, overflow: Bool) {{
        let made = self &- rhs
        return (made, {'(self ^ rhs) & (self ^ made) < 0' if signed else 'self < rhs'})
    }}
""")
    if signed:
        out.append(f"""    func multipliedReportingOverflow(by rhs: Int128) -> (partialValue: Int128, overflow: Bool) {{
        let (size, over) = magnitude.multipliedReportingOverflow(by: rhs.magnitude)
        let negative = (self < 0) != (rhs < 0)
        let made = Int128(_low: size._low, _high: size._high)
        if negative {{ return (0 &- made, over || size > UInt128(_low: 0, _high: 1 << 63)) }}
        return (made, over || made < 0)
    }}
    func quotientAndRemainder(dividingBy rhs: Int128) -> (quotient: Int128, remainder: Int128) {{
        if rhs == -1 && self == Int128.min {{ _trap("Division results in overflow") }}
        let (q, r) = magnitude.quotientAndRemainder(dividingBy: rhs.magnitude)
        let quotient = Int128(bitPattern: q), remainder = Int128(bitPattern: r)
        return ((self < 0) != (rhs < 0) ? 0 &- quotient : quotient, self < 0 ? 0 &- remainder : remainder)
    }}
    func multipliedFullWidth(by other: Int128) -> (high: Int128, low: UInt128) {{
        let (high, low) = magnitude.multipliedFullWidth(by: other.magnitude)
        if (self < 0) == (other < 0) {{ return (Int128(bitPattern: high), low) }}
        return (Int128(bitPattern: ~high &+ (low == 0 ? 1 : 0)), 0 &- low)
    }}
    var magnitude: UInt128 {{ return UInt128(bitPattern: self < 0 ? 0 &- self : self) }}
    static prefix func - (x: Int128) -> Int128 {{ return 0 - x }}
    func signum() -> Int128 {{ return self < 0 ? -1 : (self == 0 ? 0 : 1) }}
    var _highWord: UInt64 {{ return _high }}""")
    else:
        out.append(f"""    func multipliedReportingOverflow(by rhs: UInt128) -> (partialValue: UInt128, overflow: Bool) {{
        let (high, low) = _multiplyWide(_low, rhs._low)
        let a = _multiplyWide(_low, rhs._high), b = _multiplyWide(_high, rhs._low)
        let (one, past) = high.addingReportingOverflow(a.1)
        let (two, over) = one.addingReportingOverflow(b.1)
        return (UInt128(_low: low, _high: two), past || over || a.0 != 0 || b.0 != 0 || (_high != 0 && rhs._high != 0))
    }}
    func multipliedFullWidth(by other: UInt128) -> (high: UInt128, low: UInt128) {{
        let (high, low) = _multiplyWide(_low, other._low)
        let a = _multiplyWide(_low, other._high), b = _multiplyWide(_high, other._low), c = _multiplyWide(_high, other._high)
        let middle = UInt128(_low: high, _high: 0) + UInt128(_low: a.1, _high: 0) + UInt128(_low: b.1, _high: 0)
        let top = UInt128(_low: c.1, _high: c.0) + UInt128(_low: a.0, _high: 0) + UInt128(_low: b.0, _high: 0) + UInt128(_low: middle._high, _high: 0)
        return (top, UInt128(_low: low, _high: middle._low))
    }}
    func quotientAndRemainder(dividingBy rhs: UInt128) -> (quotient: UInt128, remainder: UInt128) {{
        if rhs._high == 0 {{
            if rhs._low == 0 {{ _trap("Division by zero") }}
            if _high == 0 {{ return (UInt128(_low: _low / rhs._low, _high: 0), UInt128(_low: _low % rhs._low, _high: 0)) }}
            let (low, rest) = _divideWide(_high % rhs._low, _low, rhs._low)
            return (UInt128(_low: low, _high: _high / rhs._low), UInt128(_low: rest, _high: 0))
        }}
        if self < rhs {{ return (0, self) }}
        // A first quotient by the top 64 bits of what divides, which is right or one too many
        let n = UInt64(rhs._high.leadingZeroBitCount)
        let by = (rhs &<< UInt128(_low: n, _high: 0))._high
        let half = self &>> 1
        var q = _divideWide(half._high, half._low, by).0 &>> (63 - n)
        if q != 0 {{ q -= 1 }}
        var rest = self &- UInt128(_low: q, _high: 0) &* rhs
        if rest >= rhs {{ q += 1; rest = rest &- rhs }}
        return (UInt128(_low: q, _high: 0), rest)
    }}
    func dividingFullWidth(_ dividend: (high: UInt128, low: UInt128)) -> (quotient: UInt128, remainder: UInt128) {{
        if self == 0 {{ _trap("Division by zero") }}
        if dividend.high >= self {{ _trap("Quotient is not representable") }}
        if _high == 0 {{
            let (high, rest) = _divideWide(dividend.high._low, dividend.low._high, _low)
            let (low, left) = _divideWide(rest, dividend.low._low, _low)
            return (UInt128(_low: low, _high: high), UInt128(_low: left, _high: 0))
        }}
        var rest = dividend.high, q = dividend.low
        for _ in 0..<128 {{
            let past = rest._high >> 63 != 0
            rest = rest &<< 1 | q &>> 127
            q = q &<< 1
            if past || rest >= self {{ rest = rest &- self; q = q | 1 }}
        }}
        return (q, rest)
    }}
    var magnitude: UInt128 {{ return self }}
    var _highWord: UInt64 {{ return _high }}""")
    out.append(f"""    func dividedReportingOverflow(by rhs: {name}) -> (partialValue: {name}, overflow: Bool) {{
        if rhs == 0{' || (self == Int128.min && rhs == -1)' if signed else ''} {{ return (self, true) }}
        return (self / rhs, false)
    }}
    func remainderReportingOverflow(dividingBy rhs: {name}) -> (partialValue: {name}, overflow: Bool) {{
        if rhs == 0 {{ return (self, true) }}
        {'if self == Int128.min && rhs == -1 { return (0, true) }' if signed else ''}
        return (self % rhs, false)
    }}
    var _lowWord: UInt64 {{ return _low }}
    func hash(into hasher: inout Hasher) {{ hasher._feed(_low); hasher._feed(_high) }}
    func advanced(by n: Int) -> {name} {{ return {'self + Int128(n)' if signed else 'n < 0 ? self - UInt128(n.magnitude) : self + UInt128(n)'} }}
    func distance(to other: {name}) -> Int {{ return {'Int(other - self)' if signed else 'other < self ? 0 - Int(self - other) : Int(other - self)'} }}
    var words: [UInt] {{ return [UInt(_low), UInt(_high)] }}
    var description: String {{ return _wideText(self, 10, false) }}
    init?(_ text: String) {{ self.init(text, radix: 10) }}
    init?<S: StringProtocol>(_ text: S, radix: Int = 10) {{
        guard let (size, negative) = _parseWide(String(text), radix) else {{ return nil }}
        {'if size > (negative ? UInt128(_low: 0, _high: 1 << 63) : UInt128(bitPattern: Int128.max)) { return nil }' if signed else 'if negative && size != 0 { return nil }'}
        self = {'negative ? 0 &- Int128(bitPattern: size) : Int128(bitPattern: size)' if signed else 'size'}
    }}
    init(from decoder: any Decoder) throws {{ self = try decoder.singleValueContainer().decode({name}.self) }}
    func encode(to encoder: any Encoder) throws {{ var c = encoder.singleValueContainer(); try c.encode(self) }}
}}
""")
out.append("""func _wideText<T: BinaryInteger>(_ x: T, _ radix: Int, _ uppercase: Bool) -> String {
    let negative = x < (0 as T)
    var left = UInt128(truncatingIfNeeded: x)
    if negative { left = 0 &- left }
    // As many digits at a time as a word holds
    var part = UInt64(radix), count = 1
    while true {
        let (more, over) = part.multipliedReportingOverflow(by: UInt64(radix))
        if over { break }
        part = more
        count += 1
    }
    var parts: [UInt64] = []
    while left._high != 0 || left._low >= part {
        let (q, r) = left.quotientAndRemainder(dividingBy: UInt128(_low: part, _high: 0))
        parts.append(r._low)
        left = q
    }
    var out = _textOf(left._low, negative, radix, uppercase)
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
""")
open(os.path.join(HERE, 'Wide.swift'), 'w').write('\n'.join(line for line in '\n'.join(out).split('\n') if line.strip() or not line))
