"""Writes Vectors.swift: the vectors of a fixed number of numbers, `SIMD2`…`SIMD64`."""
import os

HERE = os.path.dirname(os.path.abspath(__file__))
out = ['''// Written by simd.py

protocol SIMDStorage {
    associatedtype Scalar: Codable, Hashable
    var scalarCount: Int { get }
    init()
    subscript(index: Int) -> Scalar { get set }
}
extension SIMDStorage {
    static var scalarCount: Int { return Self().scalarCount }
}
// In Swift the storage of its vectors says that it is `Codable` and `Hashable`.
protocol SIMDScalar: BitwiseCopyable, Codable, Hashable {
    associatedtype SIMDMaskScalar: SIMDScalar, FixedWidthInteger, SignedInteger where SIMDMaskScalar.SIMDMaskScalar == SIMDMaskScalar
    static var _zero: Self { get }
}
protocol SIMD<Scalar>: SIMDStorage, Codable, Hashable, CustomStringConvertible, CustomDebugStringConvertible, ExpressibleByArrayLiteral {
    associatedtype MaskStorage: SIMD where MaskStorage.Scalar: FixedWidthInteger, MaskStorage.Scalar: SignedInteger
}
''']

MASKS = [('Int8', 'Int8'), ('UInt8', 'Int8'), ('Int16', 'Int16'), ('UInt16', 'Int16'), ('Int32', 'Int32'), ('UInt32', 'Int32'), ('Int64', 'Int64'),
         ('UInt64', 'Int64'), ('Int', 'Int'), ('UInt', 'Int'), ('Float16', 'Int16'), ('Float', 'Int32'), ('Double', 'Int64')]
for name, mask in MASKS:
    out.append(f'extension {name}: SIMDScalar {{ typealias SIMDMaskScalar = {mask}; static var _zero: {name} {{ return 0 }} }}')


def each(line, indent='        '):
    return f'{indent}var made = Self()\n{indent}for i in 0..<made.scalarCount {{ {line} }}\n{indent}return made'


def binary(op, made, kinds=('vv', 'vs', 'sv')):
    text = []
    for kind in kinds:
        a = 'Self' if kind[0] == 'v' else 'Scalar'
        b = 'Self' if kind[1] == 'v' else 'Scalar'
        x = 'a[i]' if kind[0] == 'v' else 'a'
        y = 'b[i]' if kind[1] == 'v' else 'b'
        text.append(f'    static func {op} (a: {a}, b: {b}) -> Self {{\n' + each(f'made[i] = {made.format(a=x, b=y)}') + '\n    }')
    for kind in kinds[:2]:
        b = 'Self' if kind[1] == 'v' else 'Scalar'
        text.append(f'    static func {op}= (a: inout Self, b: {b}) {{ a = a {op} b }}')
    return '\n'.join(text)


def compare(name, op):
    text = []
    for a, b, x, y in [('Self', 'Self', 'a[i]', 'b[i]'), ('Self', 'Scalar', 'a[i]', 'b'), ('Scalar', 'Self', 'a', 'b[i]')]:
        text.append(f'''    static func {name} (a: {a}, b: {b}) -> SIMDMask<MaskStorage> {{
        var made = SIMDMask<MaskStorage>()
        for i in 0..<made.scalarCount {{ made[i] = {x} {op} {y} }}
        return made
    }}''')
    return '\n'.join(text)


out.append(f'''
extension SIMD {{
    var indices: Range<Int> {{ return 0..<scalarCount }}
    init(repeating value: Scalar) {{
        self.init()
        for i in 0..<scalarCount {{ self[i] = value }}
    }}
    init(arrayLiteral scalars: Scalar...) {{ self.init(scalars) }}
    init<S: Sequence>(_ scalars: S) where S.Element == Scalar {{
        self.init()
        var index = 0
        for scalar in scalars {{
            if index == scalarCount {{ fatalError("Too many elements in sequence.") }}
            self[index] = scalar
            index += 1
        }}
        if index < scalarCount {{ fatalError("Not enough elements in sequence.") }}
    }}
    static func == (a: Self, b: Self) -> Bool {{
        for i in 0..<a.scalarCount {{ if a[i] != b[i] {{ return false }} }}
        return true
    }}
    func hash(into hasher: inout Hasher) {{ for i in 0..<scalarCount {{ hasher.combine(self[i]) }} }}
    func encode(to encoder: any Encoder) throws {{
        var container = encoder.unkeyedContainer()
        for i in 0..<scalarCount {{ try container.encode(self[i]) }}
    }}
    init(from decoder: any Decoder) throws {{
        self.init()
        var container = try decoder.unkeyedContainer()
        guard container.count == scalarCount else {{
            throw DecodingError.dataCorrupted(DecodingError.Context(codingPath: decoder.codingPath, debugDescription: "Expected vector with exactly \\(scalarCount) elements."))
        }}
        for i in 0..<scalarCount {{ self[i] = try container.decode(Scalar.self) }}
    }}
    var description: String {{
        var text = "\\(Self.self)("
        for i in 0..<scalarCount {{ text += (i == 0 ? "" : ", ") + "\\(self[i])" }}
        return text + ")"
    }}
    var debugDescription: String {{ return description }}
{compare('.==', '==')}
{compare('.!=', '!=')}
    mutating func replace(with other: Self, where mask: SIMDMask<MaskStorage>) {{ for i in 0..<scalarCount {{ if mask[i] {{ self[i] = other[i] }} }} }}
    mutating func replace(with other: Scalar, where mask: SIMDMask<MaskStorage>) {{ for i in 0..<scalarCount {{ if mask[i] {{ self[i] = other }} }} }}
    func replacing(with other: Self, where mask: SIMDMask<MaskStorage>) -> Self {{ var made = self; made.replace(with: other, where: mask); return made }}
    func replacing(with other: Scalar, where mask: SIMDMask<MaskStorage>) -> Self {{ var made = self; made.replace(with: other, where: mask); return made }}
}}
extension SIMD where Scalar: Comparable {{
{compare('.<', '<')}
{compare('.<=', '<=')}
{compare('.>', '>')}
{compare('.>=', '>=')}
    mutating func clamp(lowerBound: Self, upperBound: Self) {{ self = clamped(lowerBound: lowerBound, upperBound: upperBound) }}
    func clamped(lowerBound: Self, upperBound: Self) -> Self {{
        var made = self
        for i in 0..<scalarCount {{ made[i] = Swift.min(Swift.max(self[i], lowerBound[i]), upperBound[i]) }}
        return made
    }}
    func min() -> Scalar {{
        var least = self[0]
        for i in 1..<scalarCount {{ if self[i] < least {{ least = self[i] }} }}
        return least
    }}
    func max() -> Scalar {{
        var most = self[0]
        for i in 1..<scalarCount {{ if self[i] > most {{ most = self[i] }} }}
        return most
    }}
}}
func pointwiseMin<T: SIMD>(_ a: T, _ b: T) -> T where T.Scalar: Comparable {{
    var made = a
    for i in 0..<a.scalarCount {{ made[i] = Swift.min(a[i], b[i]) }}
    return made
}}
func pointwiseMax<T: SIMD>(_ a: T, _ b: T) -> T where T.Scalar: Comparable {{
    var made = a
    for i in 0..<a.scalarCount {{ made[i] = Swift.max(a[i], b[i]) }}
    return made
}}''')

whole = [binary(op, '{a} ' + op + ' {b}') for op in ['&', '^', '|', '&<<', '&>>', '&+', '&-', '&*', '/', '%']]
out.append('extension SIMD where Scalar: FixedWidthInteger {\n' + f'''    static var zero: Self {{ return Self() }}
    static var one: Self {{ return Self(repeating: 1) }}
    static func random<T: RandomNumberGenerator>(in range: Range<Scalar>, using generator: inout T) -> Self {{
{each('made[i] = Scalar.random(in: range, using: &generator)')}
    }}
    static func random(in range: Range<Scalar>) -> Self {{ var g = SystemRandomNumberGenerator(); return random(in: range, using: &g) }}
    static func random<T: RandomNumberGenerator>(in range: ClosedRange<Scalar>, using generator: inout T) -> Self {{
{each('made[i] = Scalar.random(in: range, using: &generator)')}
    }}
    static func random(in range: ClosedRange<Scalar>) -> Self {{ var g = SystemRandomNumberGenerator(); return random(in: range, using: &g) }}
    var leadingZeroBitCount: Self {{
{each('made[i] = Scalar(self[i].leadingZeroBitCount)')}
    }}
    var trailingZeroBitCount: Self {{
{each('made[i] = Scalar(self[i].trailingZeroBitCount)')}
    }}
    var nonzeroBitCount: Self {{
{each('made[i] = Scalar(self[i].nonzeroBitCount)')}
    }}
    static prefix func ~ (a: Self) -> Self {{
{each('made[i] = ~a[i]')}
    }}
    func wrappedSum() -> Scalar {{
        var sum: Scalar = 0
        for i in 0..<scalarCount {{ sum = sum &+ self[i] }}
        return sum
    }}
''' + '\n'.join(whole) + '\n}')

real = [binary(op, '{a} ' + op + ' {b}') for op in ['+', '-', '*', '/']]
out.append('extension SIMD where Scalar: FloatingPoint {\n' + f'''    static var zero: Self {{ return Self() }}
    static var one: Self {{ return Self(repeating: 1) }}
    static prefix func - (a: Self) -> Self {{
{each('made[i] = -a[i]')}
    }}
    func addingProduct(_ a: Self, _ b: Self) -> Self {{
{each('made[i] = self[i].addingProduct(a[i], b[i])')}
    }}
    func addingProduct(_ a: Scalar, _ b: Self) -> Self {{ return addingProduct(Self(repeating: a), b) }}
    func addingProduct(_ a: Self, _ b: Scalar) -> Self {{ return addingProduct(a, Self(repeating: b)) }}
    mutating func addProduct(_ a: Self, _ b: Self) {{ self = addingProduct(a, b) }}
    mutating func addProduct(_ a: Scalar, _ b: Self) {{ self = addingProduct(a, b) }}
    mutating func addProduct(_ a: Self, _ b: Scalar) {{ self = addingProduct(a, b) }}
    func squareRoot() -> Self {{
{each('made[i] = self[i].squareRoot()')}
    }}
    mutating func formSquareRoot() {{ self = squareRoot() }}
    func rounded(_ rule: FloatingPointRoundingRule) -> Self {{
{each('made[i] = self[i].rounded(rule)')}
    }}
    mutating func round(_ rule: FloatingPointRoundingRule) {{ self = rounded(rule) }}
    func sum() -> Scalar {{
        var sum = self[0]
        for i in 1..<scalarCount {{ sum += self[i] }}
        return sum
    }}
''' + '\n'.join(real) + '\n}')

out.append(f'''extension SIMD where Scalar: BinaryFloatingPoint, Scalar.RawSignificand: FixedWidthInteger {{
    static func random<T: RandomNumberGenerator>(in range: Range<Scalar>, using generator: inout T) -> Self {{
{each('made[i] = Scalar.random(in: range, using: &generator)')}
    }}
    static func random(in range: Range<Scalar>) -> Self {{ var g = SystemRandomNumberGenerator(); return random(in: range, using: &g) }}
    static func random<T: RandomNumberGenerator>(in range: ClosedRange<Scalar>, using generator: inout T) -> Self {{
{each('made[i] = Scalar.random(in: range, using: &generator)')}
    }}
    static func random(in range: ClosedRange<Scalar>) -> Self {{ var g = SystemRandomNumberGenerator(); return random(in: range, using: &g) }}
}}

@frozen struct SIMDMask<Storage: SIMD>: SIMD where Storage.Scalar: FixedWidthInteger, Storage.Scalar: SignedInteger {{
    typealias MaskStorage = Storage
    typealias Scalar = Bool
    typealias ArrayLiteralElement = Bool
    var _storage: Storage
    init() {{ _storage = Storage() }}
    init(_ other: Storage) {{ _storage = other }}
    var scalarCount: Int {{ return _storage.scalarCount }}
    subscript(index: Int) -> Bool {{
        get {{ return _storage[index] < 0 }}
        set {{ _storage[index] = newValue ? -1 : 0 }}
    }}
    static func random<T: RandomNumberGenerator>(using generator: inout T) -> SIMDMask {{
{each('made[i] = Bool.random(using: &generator)')}
    }}
    static func random() -> SIMDMask {{ var g = SystemRandomNumberGenerator(); return random(using: &g) }}
    static prefix func .! (a: SIMDMask) -> SIMDMask {{
{each('made[i] = !a[i]')}
    }}
{binary('.&', '{a} && {b}')}
{binary('.^', '{a} != {b}')}
{binary('.|', '{a} || {b}')}
}}
extension SIMDMask: Sendable where Storage: Sendable {{}}
func any<Storage>(_ mask: SIMDMask<Storage>) -> Bool {{
    for i in 0..<mask.scalarCount {{ if mask[i] {{ return true }} }}
    return false
}}
func all<Storage>(_ mask: SIMDMask<Storage>) -> Bool {{
    for i in 0..<mask.scalarCount {{ if !mask[i] {{ return false }} }}
    return true
}}
''')

NAMES = ['x', 'y', 'z', 'w']
for n in [2, 3, 4, 8, 16, 32, 64]:
    v = f'SIMD{n}'
    lines = [f'@frozen @_vector struct {v}<Scalar: SIMDScalar>: SIMD where Scalar: Codable, Scalar: Hashable {{',
             f'    typealias MaskStorage = {v}<Scalar.SIMDMaskScalar>',
             '    typealias ArrayLiteralElement = Scalar',
             f'    var scalarCount: Int {{ return {n} }}',
             f'    static var scalarCount: Int {{ return {n} }}']
    if n <= 4:
        names = NAMES[:n]
        lines += [f'    var {a}: Scalar' for a in names]
        lines.append('    init() { ' + '; '.join(f'{a} = Scalar._zero' for a in names) + ' }')
        sets = '; '.join(f'self.{a} = {a}' for a in names)
        lines.append('    init(_ ' + ', _ '.join(f'{a}: Scalar' for a in names) + ') { ' + sets + ' }')
        lines.append('    init(' + ', '.join(f'{a}: Scalar' for a in names) + ') { ' + sets + ' }')
        if n == 3:
            lines.append('    init(_ xy: SIMD2<Scalar>, _ z: Scalar) { x = xy.x; y = xy.y; self.z = z }')
        if n == 4:
            lines.append('    init(_ xyz: SIMD3<Scalar>, _ w: Scalar) { x = xyz.x; y = xyz.y; z = xyz.z; self.w = w }')
        lines.append('    subscript(index: Int) -> Scalar {')
        lines.append('        get {\n            switch index {')
        lines += [f'            case {i}: return {a}' for i, a in enumerate(names)]
        lines.append('            default: fatalError("Index out of range")\n            }\n        }')
        lines.append('        set {\n            switch index {')
        lines += [f'            case {i}: {a} = newValue' for i, a in enumerate(names)]
        lines.append('            default: fatalError("Index out of range")\n            }\n        }')
        lines.append('    }')
    else:
        h = n // 2
        lines.append(f'    var lowHalf: SIMD{h}<Scalar>\n    var highHalf: SIMD{h}<Scalar>')
        lines.append(f'    init() {{ lowHalf = SIMD{h}(); highHalf = SIMD{h}() }}')
        if n <= 16:
            args = ', '.join(f'_ v{i}: Scalar' for i in range(n))
            low = ', '.join(f'v{i}' for i in range(h))
            high = ', '.join(f'v{i}' for i in range(h, n))
            lines.append(f'    init({args}) {{ lowHalf = SIMD{h}({low}); highHalf = SIMD{h}({high}) }}')
        lines.append(f'''    subscript(index: Int) -> Scalar {{
        get {{ return index < {h} ? lowHalf[index] : highHalf[index - {h}] }}
        set {{ if index < {h} {{ lowHalf[index] = newValue }} else {{ highHalf[index - {h}] = newValue }} }}
    }}''')
    if n > 3:
        h = n // 2
        half = f'SIMD{h}<Scalar>'
        lines.append(f'''    init(lowHalf: {half}, highHalf: {half}) {{
        self.init()
        for i in 0..<{h} {{ self[i] = lowHalf[i]; self[i + {h}] = highHalf[i] }}
    }}''')
        made = [('evenHalf', '2 * i'), ('oddHalf', '2 * i + 1')]
        if n == 4:
            made = [('lowHalf', 'i'), ('highHalf', f'i + {h}')] + made
        for name, at in made:
            lines.append(f'''    var {name}: {half} {{
        get {{
            var made = {half}()
            for i in 0..<{h} {{ made[i] = self[{at}] }}
            return made
        }}
        set {{ for i in 0..<{h} {{ self[{at}] = newValue[i] }} }}
    }}''')
    if n == 2:
        pass
    for m in [2, 3, 4, 8, 16, 32, 64]:
        lines.append(f'''    subscript<Index: FixedWidthInteger & SIMDScalar>(index: SIMD{m}<Index>) -> SIMD{m}<Scalar> {{
        var made = SIMD{m}<Scalar>()
        for i in 0..<{m} {{ made[i] = self[Int(index[i]) & {n - 1 if n != 3 else 3}] }}
        return made
    }}''')
    lines.append('}')
    lines.append(f'extension {v}: Sendable where Scalar: Sendable {{}}')
    lines.append(f'''extension {v} where Scalar: BinaryFloatingPoint {{
    init<Other: BinaryInteger & SIMDScalar>(_ other: {v}<Other>) {{
        self.init()
        for i in 0..<{n} {{ self[i] = Scalar(other[i]) }}
    }}
    init<Other: BinaryFloatingPoint & SIMDScalar>(_ other: {v}<Other>) {{
        self.init()
        for i in 0..<{n} {{ self[i] = Scalar(other[i]) }}
    }}
}}
extension {v} where Scalar: FixedWidthInteger {{
    init<Other: FixedWidthInteger & SIMDScalar>(truncatingIfNeeded other: {v}<Other>) {{
        self.init()
        for i in 0..<{n} {{ self[i] = Scalar(truncatingIfNeeded: other[i]) }}
    }}
    init<Other: FixedWidthInteger & SIMDScalar>(clamping other: {v}<Other>) {{
        self.init()
        for i in 0..<{n} {{ self[i] = Scalar(clamping: other[i]) }}
    }}
    init<Other: BinaryFloatingPoint & SIMDScalar>(_ other: {v}<Other>) {{
        self.init()
        for i in 0..<{n} {{ self[i] = Scalar(other[i]) }}
    }}
    init<Other: BinaryFloatingPoint & SIMDScalar>(_ other: {v}<Other>, rounding rule: FloatingPointRoundingRule) {{
        self.init()
        for i in 0..<{n} {{ self[i] = Scalar(other[i].rounded(rule)) }}
    }}
}}''')
    out.append('\n'.join(lines))

open(os.path.join(HERE, 'Vectors.swift'), 'w').write('\n'.join(out) + '\n')
