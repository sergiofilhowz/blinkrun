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
    // What each of the vectors here writes out, number by number: twenty times as fast as going through them by their places.
    static func _map(_ a: Self, _ f: (Scalar) -> Scalar) -> Self
    static func _zip(_ a: Self, _ b: Self, _ f: (Scalar, Scalar) -> Scalar) -> Self
    static func _zip(_ a: Self, _ b: Self, _ c: Self, _ f: (Scalar, Scalar, Scalar) -> Scalar) -> Self
    static func _tell(_ a: Self, _ b: Self, _ f: (Scalar, Scalar) -> Bool) -> SIMDMask<MaskStorage>
    static func _choose(_ a: Self, _ b: Self, _ mask: SIMDMask<MaskStorage>) -> Self
    static func _all(_ a: Self, _ b: Self, _ f: (Scalar, Scalar) -> Bool) -> Bool
    static func _one(_ a: Scalar) -> Self
    func _fold(_ f: (Scalar, Scalar) -> Scalar) -> Scalar
}
extension SIMD {
    static func _map(_ a: Self, _ f: (Scalar) -> Scalar) -> Self { var made = a; for i in 0..<a.scalarCount { made[i] = f(a[i]) }; return made }
    static func _zip(_ a: Self, _ b: Self, _ f: (Scalar, Scalar) -> Scalar) -> Self { var made = a; for i in 0..<a.scalarCount { made[i] = f(a[i], b[i]) }; return made }
    static func _zip(_ a: Self, _ b: Self, _ c: Self, _ f: (Scalar, Scalar, Scalar) -> Scalar) -> Self { var made = a; for i in 0..<a.scalarCount { made[i] = f(a[i], b[i], c[i]) }; return made }
    static func _tell(_ a: Self, _ b: Self, _ f: (Scalar, Scalar) -> Bool) -> SIMDMask<MaskStorage> { var made = SIMDMask<MaskStorage>(); for i in 0..<a.scalarCount { made[i] = f(a[i], b[i]) }; return made }
    static func _choose(_ a: Self, _ b: Self, _ mask: SIMDMask<MaskStorage>) -> Self { var made = a; for i in 0..<a.scalarCount { if mask[i] { made[i] = b[i] } }; return made }
    static func _all(_ a: Self, _ b: Self, _ f: (Scalar, Scalar) -> Bool) -> Bool { for i in 0..<a.scalarCount { if !f(a[i], b[i]) { return false } }; return true }
    static func _one(_ a: Scalar) -> Self { var made = Self(); for i in 0..<made.scalarCount { made[i] = a }; return made }
    func _fold(_ f: (Scalar, Scalar) -> Scalar) -> Scalar { var made = self[0]; for i in 1..<scalarCount { made = f(made, self[i]) }; return made }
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
        a, b = ('Self' if k == 'v' else 'Scalar' for k in kind)
        body = {'vv': '_zip(a, b) { %s }' % made.format(a='$0', b='$1'), 'vs': '_map(a) { %s }' % made.format(a='$0', b='b'), 'sv': '_map(b) { %s }' % made.format(a='a', b='$0')}[kind]
        text.append(f'    static func {op} (a: {a}, b: {b}) -> Self {{ return {body} }}')
    for kind in kinds[:2]:
        b = 'Self' if kind[1] == 'v' else 'Scalar'
        text.append(f'    static func {op}= (a: inout Self, b: {b}) {{ a = a {op} b }}')
    return '\n'.join(text)


def masks(name, op):
    return f'''    static func {name} (a: SIMDMask, b: SIMDMask) -> SIMDMask {{ return SIMDMask(Storage._zip(a._storage, b._storage) {{ $0 {op} $1 }}) }}
    static func {name} (a: SIMDMask, b: Bool) -> SIMDMask {{ return a {name} _whole(b) }}
    static func {name} (a: Bool, b: SIMDMask) -> SIMDMask {{ return _whole(a) {name} b }}
    static func {name}= (a: inout SIMDMask, b: SIMDMask) {{ a = a {name} b }}
    static func {name}= (a: inout SIMDMask, b: Bool) {{ a = a {name} b }}'''


def compare(name, op):
    return f'''    static func {name} (a: Self, b: Self) -> SIMDMask<MaskStorage> {{ return _tell(a, b) {{ $0 {op} $1 }} }}
    static func {name} (a: Self, b: Scalar) -> SIMDMask<MaskStorage> {{ return _tell(a, a) {{ x, _ in x {op} b }} }}
    static func {name} (a: Scalar, b: Self) -> SIMDMask<MaskStorage> {{ return _tell(b, b) {{ x, _ in a {op} x }} }}'''


out.append(f'''
extension SIMD {{
    var indices: Range<Int> {{ return 0..<scalarCount }}
    init(repeating value: Scalar) {{ self = Self._one(value) }}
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
    static func == (a: Self, b: Self) -> Bool {{ return _all(a, b) {{ $0 == $1 }} }}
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
    mutating func replace(with other: Self, where mask: SIMDMask<MaskStorage>) {{ self = Self._choose(self, other, mask) }}
    mutating func replace(with other: Scalar, where mask: SIMDMask<MaskStorage>) {{ self = Self._choose(self, Self._one(other), mask) }}
    func replacing(with other: Self, where mask: SIMDMask<MaskStorage>) -> Self {{ var made = self; made.replace(with: other, where: mask); return made }}
    func replacing(with other: Scalar, where mask: SIMDMask<MaskStorage>) -> Self {{ var made = self; made.replace(with: other, where: mask); return made }}
}}
extension SIMD where Scalar: Comparable {{
{compare('.<', '<')}
{compare('.<=', '<=')}
{compare('.>', '>')}
{compare('.>=', '>=')}
    mutating func clamp(lowerBound: Self, upperBound: Self) {{ self = clamped(lowerBound: lowerBound, upperBound: upperBound) }}
    func clamped(lowerBound: Self, upperBound: Self) -> Self {{ return Self._zip(self, lowerBound, upperBound) {{ Swift.min(Swift.max($0, $1), $2) }} }}
    func min() -> Scalar {{ return _fold {{ $1 < $0 ? $1 : $0 }} }}
    func max() -> Scalar {{ return _fold {{ $1 > $0 ? $1 : $0 }} }}
}}
func pointwiseMin<T: SIMD>(_ a: T, _ b: T) -> T where T.Scalar: Comparable {{ return T._zip(a, b) {{ Swift.min($0, $1) }} }}
func pointwiseMax<T: SIMD>(_ a: T, _ b: T) -> T where T.Scalar: Comparable {{ return T._zip(a, b) {{ Swift.max($0, $1) }} }}''')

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
    var leadingZeroBitCount: Self {{ return Self._map(self) {{ Scalar($0.leadingZeroBitCount) }} }}
    var trailingZeroBitCount: Self {{ return Self._map(self) {{ Scalar($0.trailingZeroBitCount) }} }}
    var nonzeroBitCount: Self {{ return Self._map(self) {{ Scalar($0.nonzeroBitCount) }} }}
    static prefix func ~ (a: Self) -> Self {{ return _map(a) {{ ~$0 }} }}
    func wrappedSum() -> Scalar {{ return _fold {{ $0 &+ $1 }} }}
''' + '\n'.join(whole) + '\n}')

real = [binary(op, '{a} ' + op + ' {b}') for op in ['+', '-', '*', '/']]
out.append('extension SIMD where Scalar: FloatingPoint {\n' + f'''    static var zero: Self {{ return Self() }}
    static var one: Self {{ return Self(repeating: 1) }}
    static prefix func - (a: Self) -> Self {{ return _map(a) {{ -$0 }} }}
    func addingProduct(_ a: Self, _ b: Self) -> Self {{ return Self._zip(self, a, b) {{ $0.addingProduct($1, $2) }} }}
    func addingProduct(_ a: Scalar, _ b: Self) -> Self {{ return Self._zip(self, b) {{ $0.addingProduct(a, $1) }} }}
    func addingProduct(_ a: Self, _ b: Scalar) -> Self {{ return Self._zip(self, a) {{ $0.addingProduct($1, b) }} }}
    mutating func addProduct(_ a: Self, _ b: Self) {{ self = addingProduct(a, b) }}
    mutating func addProduct(_ a: Scalar, _ b: Self) {{ self = addingProduct(a, b) }}
    mutating func addProduct(_ a: Self, _ b: Scalar) {{ self = addingProduct(a, b) }}
    func squareRoot() -> Self {{ return Self._map(self) {{ $0.squareRoot() }} }}
    mutating func formSquareRoot() {{ self = squareRoot() }}
    func rounded(_ rule: FloatingPointRoundingRule) -> Self {{ return Self._map(self) {{ $0.rounded(rule) }} }}
    mutating func round(_ rule: FloatingPointRoundingRule) {{ self = rounded(rule) }}
    func sum() -> Scalar {{ return _fold {{ $0 + $1 }} }}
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
    static prefix func .! (a: SIMDMask) -> SIMDMask {{ return SIMDMask(Storage._map(a._storage) {{ ~$0 }}) }}
    // A bool as all the numbers of a mask have it
    static func _whole(_ a: Bool) -> SIMDMask {{ return SIMDMask(Storage._one(a ? -1 : 0)) }}
    static func _one(_ a: Bool) -> SIMDMask {{ return _whole(a) }}
{masks('.&', '&')}
{masks('.^', '^')}
{masks('.|', '|')}
}}
extension SIMDMask: Sendable where Storage: Sendable {{}}
func any<Storage: SIMD>(_ mask: SIMDMask<Storage>) -> Bool where Storage.Scalar: FixedWidthInteger, Storage.Scalar: SignedInteger {{ return !Storage._all(mask._storage, mask._storage) {{ a, _ in a >= 0 }} }}
func all<Storage: SIMD>(_ mask: SIMDMask<Storage>) -> Bool where Storage.Scalar: FixedWidthInteger, Storage.Scalar: SignedInteger {{ return Storage._all(mask._storage, mask._storage) {{ a, _ in a < 0 }} }}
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
    if n <= 4:
        names = NAMES[:n]
        out_of = lambda one: f'{v}(' + ', '.join(one(a) for a in names) + ')'
        fold = names[0]
        for a in names[1:]: fold = f'f({fold}, {a})'
        lines.append(f'''    static func _map(_ a: {v}, _ f: (Scalar) -> Scalar) -> {v} {{ return {out_of(lambda x: f"f(a.{x})")} }}
    static func _zip(_ a: {v}, _ b: {v}, _ f: (Scalar, Scalar) -> Scalar) -> {v} {{ return {out_of(lambda x: f"f(a.{x}, b.{x})")} }}
    static func _zip(_ a: {v}, _ b: {v}, _ c: {v}, _ f: (Scalar, Scalar, Scalar) -> Scalar) -> {v} {{ return {out_of(lambda x: f"f(a.{x}, b.{x}, c.{x})")} }}
    static func _tell(_ a: {v}, _ b: {v}, _ f: (Scalar, Scalar) -> Bool) -> SIMDMask<MaskStorage> {{ return SIMDMask(MaskStorage({", ".join(f"f(a.{x}, b.{x}) ? -1 : 0" for x in names)})) }}
    static func _choose(_ a: {v}, _ b: {v}, _ mask: SIMDMask<MaskStorage>) -> {v} {{ return {out_of(lambda x: f"mask._storage.{x} < 0 ? b.{x} : a.{x}")} }}
    static func _all(_ a: {v}, _ b: {v}, _ f: (Scalar, Scalar) -> Bool) -> Bool {{ return {" && ".join(f"f(a.{x}, b.{x})" for x in names)} }}
    static func _one(_ a: Scalar) -> {v} {{ return {out_of(lambda x: "a")} }}
    func _fold(_ f: (Scalar, Scalar) -> Scalar) -> Scalar {{ return {fold} }}''')
    else:
        half = f'SIMD{n // 2}<Scalar>'
        lines.append(f'''    static func _map(_ a: {v}, _ f: (Scalar) -> Scalar) -> {v} {{ return {v}(lowHalf: {half}._map(a.lowHalf, f), highHalf: {half}._map(a.highHalf, f)) }}
    static func _zip(_ a: {v}, _ b: {v}, _ f: (Scalar, Scalar) -> Scalar) -> {v} {{ return {v}(lowHalf: {half}._zip(a.lowHalf, b.lowHalf, f), highHalf: {half}._zip(a.highHalf, b.highHalf, f)) }}
    static func _zip(_ a: {v}, _ b: {v}, _ c: {v}, _ f: (Scalar, Scalar, Scalar) -> Scalar) -> {v} {{ return {v}(lowHalf: {half}._zip(a.lowHalf, b.lowHalf, c.lowHalf, f), highHalf: {half}._zip(a.highHalf, b.highHalf, c.highHalf, f)) }}
    static func _tell(_ a: {v}, _ b: {v}, _ f: (Scalar, Scalar) -> Bool) -> SIMDMask<MaskStorage> {{ return SIMDMask(MaskStorage(lowHalf: {half}._tell(a.lowHalf, b.lowHalf, f)._storage, highHalf: {half}._tell(a.highHalf, b.highHalf, f)._storage)) }}
    static func _choose(_ a: {v}, _ b: {v}, _ mask: SIMDMask<MaskStorage>) -> {v} {{ return {v}(lowHalf: {half}._choose(a.lowHalf, b.lowHalf, SIMDMask(mask._storage.lowHalf)), highHalf: {half}._choose(a.highHalf, b.highHalf, SIMDMask(mask._storage.highHalf))) }}
    static func _all(_ a: {v}, _ b: {v}, _ f: (Scalar, Scalar) -> Bool) -> Bool {{ return {half}._all(a.lowHalf, b.lowHalf, f) && {half}._all(a.highHalf, b.highHalf, f) }}
    static func _one(_ a: Scalar) -> {v} {{ let half = {half}._one(a); return {v}(lowHalf: half, highHalf: half) }}''')
    if n > 3:
        h = n // 2
        half = f'SIMD{h}<Scalar>'
        if n > 4:
            lines.append(f'    init(lowHalf: {half}, highHalf: {half}) {{ self.lowHalf = lowHalf; self.highHalf = highHalf }}')
            made = [('evenHalf', '2 * i'), ('oddHalf', '2 * i + 1')]
        else:
            lines.append(f'    init(lowHalf: {half}, highHalf: {half}) {{ x = lowHalf.x; y = lowHalf.y; z = highHalf.x; w = highHalf.y }}')
            for name, a, b in ('lowHalf', 'x', 'y'), ('highHalf', 'z', 'w'), ('evenHalf', 'x', 'z'), ('oddHalf', 'y', 'w'):
                lines.append(f'    var {name}: {half} {{ get {{ return SIMD2({a}, {b}) }} set {{ {a} = newValue.x; {b} = newValue.y }} }}')
            made = []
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
    def turned(how):
        if n <= 4: return '; '.join(f'{a} = ' + how.format(f'other.{a}') for a in NAMES[:n])
        return f'self.init(); for i in 0..<{n} {{ self[i] = ' + how.format('other[i]') + ' }'
    real, whole = 'BinaryFloatingPoint & SIMDScalar', 'FixedWidthInteger & SIMDScalar'
    lines.append(f'''extension {v} where Scalar: BinaryFloatingPoint {{
    init<Other: BinaryInteger & SIMDScalar>(_ other: {v}<Other>) {{ {turned('Scalar({})')} }}
    init<Other: {real}>(_ other: {v}<Other>) {{ {turned('Scalar({})')} }}
}}
extension {v} where Scalar: FixedWidthInteger {{
    init<Other: {whole}>(truncatingIfNeeded other: {v}<Other>) {{ {turned('Scalar(truncatingIfNeeded: {})')} }}
    init<Other: {whole}>(clamping other: {v}<Other>) {{ {turned('Scalar(clamping: {})')} }}
    init<Other: {real}>(_ other: {v}<Other>) {{ {turned('Scalar({})')} }}
    init<Other: {real}>(_ other: {v}<Other>, rounding rule: FloatingPointRoundingRule) {{ {turned('Scalar({}.rounded(rule))')} }}
}}''')
    out.append('\n'.join(lines))

open(os.path.join(HERE, 'Vectors.swift'), 'w').write('\n'.join(out) + '\n')
