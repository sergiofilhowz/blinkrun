"""Writes Names.swift, Lengths.swift, Matrices.swift and Quaternions.swift: what of `simd` is there for each size and each kind of number."""
import os
HERE = os.path.dirname(os.path.abspath(__file__))
XYZW = 'xyzw'
MADE = '// Written by simd.py\n'


def write(name, parts): open(os.path.join(HERE, name), 'w').write('\n'.join(parts) + '\n')


# MARK: The names of C
out = [MADE]
kinds = dict(char='Int8', uchar='UInt8', short='Int16', ushort='UInt16', int='Int32', uint='UInt32', long='Int', ulong='UInt', half='Float16', float='Float', double='Double')
size = dict(char=1, uchar=1, short=2, ushort=2, half=2, int=4, uint=4, float=4, long=8, ulong=8, double=8)
for c, t in kinds.items():
    names = [f'simd_{c}1 = {t}'] + [f'simd_{c}{n} = SIMD{n}<{t}>' for n in (2, 3, 4, 8, 16, 32, 64) if n <= 4 or n * size[c] <= 64] + [f'vector_{c}{n} = SIMD{n}<{t}>' for n in (2, 3, 4, 8, 16, 32) if n <= 4 or n * size[c] <= 64]
    out.append('\n'.join(f'public typealias {x}' for x in names))
for c in 'float', 'double', 'int', 'uint': out.append('; '.join(f'public typealias {c}{n} = SIMD{n}<{kinds[c]}>' for n in (2, 3, 4)))
out.append('public typealias simd_bool = Bool')
for c, t in kinds.items():
    # `simd_make_float4(xyz, w)`: whatever comes first fills it, and what isn't said is nothing.
    v = lambda n: t if n == 1 else f'SIMD{n}<{t}>'
    of = lambda a, n: [a] if n == 1 else [f'{a}.{x}' for x in XYZW[:n]]
    ways = {2: [(1, 1), (2,), (3,), (4,), (1,)], 3: [(1, 1, 1), (2, 1), (1, 2), (3,), (2,), (4,), (1,)], 4: [(1, 1, 1, 1), (2, 1, 1), (1, 2, 1), (1, 1, 2), (2, 2), (3, 1), (1, 3), (4,), (3,), (2,), (1,)]}
    for n, all in ways.items():
        for w in all:
            args = ', '.join(f'_ {"abcd"[i]}: {v(m)}' for i, m in enumerate(w))
            parts = sum([of('abcd'[i], m) for i, m in enumerate(w)], [])[:n]
            # One number alone goes into all of them, but a vector's numbers only once.
            parts += [('0' if w != (1,) else '0')] * (n - len(parts))
            out.append(f'@inline(__always) public func simd_make_{c}{n}({args}) -> SIMD{n}<{t}> {{ SIMD{n}({", ".join(parts)}) }}')
    if c in ('float', 'double', 'int', 'uint', 'short', 'ushort', 'half', 'long', 'ulong', 'char', 'uchar'):
        # From one kind of number to another: a real number loses what comes after the point, and stays within an integer's bounds as the processor does it.
        for n in 2, 3, 4:
            for c2, t2 in kinds.items():
                if c in ('char', 'uchar', 'half', 'long', 'ulong', 'short', 'ushort') and c2 not in ('float', 'double', 'int', 'uint', c): continue
                x = f'SIMD{n}<{t2}>'
                if t2 == t: body = 'x'
                elif c in ('float', 'double', 'half'): body = f'SIMD{n}<{t}>(x)'
                elif c2 in ('float', 'double', 'half'): body = f'SIMD{n}<{t}>({", ".join(f"_whole(x.{a})" for a in XYZW[:n])})'
                else: body = f'SIMD{n}<{t}>(truncatingIfNeeded: x)'
                out.append(f'@inline(__always) public func simd_{c}(_ x: {x}) -> SIMD{n}<{t}> {{ {body} }}')
out.append("""@inline(__always) func _whole<T: BinaryFloatingPoint, I: FixedWidthInteger>(_ x: T) -> I { x.isNaN ? 0 : x >= T(I.max) ? .max : x <= T(I.min) ? .min : I(x) }""")
for c, t in ('float', 'Float'), ('double', 'Double'):
    i = dict(float='Int32', double='Int64')[c]; u = 'U' + i
    for n in 2, 3, 4: out.append(f'''@inline(__always) public func simd_bitselect(_ x: SIMD{n}<{t}>, _ y: SIMD{n}<{t}>, _ mask: SIMD{n}<{i}>) -> SIMD{n}<{t}> {{ SIMD{n}({", ".join(f"{t}(bitPattern: x.{a}.bitPattern & ~{u}(bitPattern: mask.{a}) | y.{a}.bitPattern & {u}(bitPattern: mask.{a}))" for a in XYZW[:n])}) }}''')
write('Names.swift', out)

# MARK: Lengths
out = [MADE]
ONES = [('simd_length_squared', 'simd_dot(x, x)'), ('simd_norm_one', 'simd_reduce_add(simd_abs(x))'), ('simd_norm_inf', 'simd_reduce_max(simd_abs(x))')]
for n in 2, 3, 4, 8, 16:
    v = f'SIMD{n}<T>'
    def put(name, args, gives, body): out.append(f'@inline(__always) public func {name}<T: _SIMDReal>({args}) -> {gives} {{ {body} }}')
    two = f'_ x: {v}, _ y: {v}'
    put('simd_dot', two, 'T', 'simd_reduce_add(x * y)')
    for name, body in ONES: put(name, f'_ x: {v}', 'T', body)
    for p in '', 'precise_', 'fast_':
        root = 'simd_length_squared(x).squareRoot()' if p != 'fast_' else 'simd_length_squared(x).squareRoot()'
        put(f'simd_{p}length', f'_ x: {v}', 'T', root)
        put(f'simd_{p}distance', two, 'T', f'simd_{p}length(x - y)')
        put(f'simd_{p}normalize', f'_ x: {v}', v, f'x * simd_{p or "precise_"}rsqrt(simd_length_squared(x))')
        put(f'simd_{p}project', two, v, f'simd_dot(x, y) * simd_{p or "precise_"}recip(simd_length_squared(y)) * y')
    put('simd_distance_squared', two, 'T', 'simd_length_squared(x - y)')
    if n <= 4:
        put('simd_reflect', f'_ x: {v}, _ n: {v}', v, 'let d = -2 * simd_dot(x, n); return x.addingProduct(d, n)')
        put('simd_refract', f'_ x: {v}, _ n: {v}, _ eta: T', v, f'let d = simd_dot(x, n), k = T(1).addingProduct(-(eta * eta), T(1).addingProduct(-d, d)); return k >= 0 ? (eta * x).addingProduct(-(k.squareRoot().addingProduct(eta, d)), n) : {v}()')
    if n <= 4:
        for name, args, gives, call in [
            ('dot', two, 'T', 'simd_dot(x, y)'), ('length', f'_ x: {v}', 'T', 'simd_length(x)'), ('length_squared', f'_ x: {v}', 'T', 'simd_length_squared(x)'), ('norm_one', f'_ x: {v}', 'T', 'simd_norm_one(x)'),
            ('norm_inf', f'_ x: {v}', 'T', 'simd_norm_inf(x)'), ('distance', two, 'T', 'simd_distance(x, y)'), ('distance_squared', two, 'T', 'simd_distance_squared(x, y)'), ('normalize', f'_ x: {v}', v, 'simd_normalize(x)'),
            ('project', two, v, 'simd_project(x, y)'), ('reflect', f'_ x: {v}, n: {v}', v, 'simd_reflect(x, n)'), ('refract', f'_ x: {v}, n: {v}, eta: T', v, 'simd_refract(x, n, eta)'), ('reduce_add', f'_ x: {v}', 'T', 'simd_reduce_add(x)')]:
            put(name, args, gives, call)
    i = lambda f: f'{v}._all(x, y) {{ {f} }}'
    put('simd_almost_equal_elements', f'{two}, _ tolerance: T', 'Bool', i('abs($0 - $1) <= tolerance'))
    put('simd_almost_equal_elements_relative', f'{two}, _ tolerance: T', 'Bool', i('abs($0 - $1) <= tolerance * abs($0)'))
for p in 'simd_', '':
    out.append(f"""@inline(__always) public func {p}cross<T: _SIMDReal>(_ x: SIMD3<T>, _ y: SIMD3<T>) -> SIMD3<T> {{
    SIMD3((-(x.z * y.y)).addingProduct(x.y, y.z), (-(x.x * y.z)).addingProduct(x.z, y.x), (-(x.y * y.x)).addingProduct(x.x, y.y))
}}
@inline(__always) public func {p}cross<T: _SIMDReal>(_ x: SIMD2<T>, _ y: SIMD2<T>) -> SIMD3<T> {{ SIMD3(0, 0, (-(x.y * y.x)).addingProduct(x.x, y.y)) }}""")
write('Lengths.swift', out)

# MARK: Matrices
out = [MADE]
for c, t in ('float', 'Float'), ('double', 'Double'):
    half = []
    for a in 2, 3, 4:
        for b in 2, 3, 4:
            # `a` columns of `b` numbers
            m, col, row = f'simd_{c}{a}x{b}', f'SIMD{b}<{t}>', f'SIMD{a}<{t}>'
            at = range(a); under = range(b)
            cols = lambda f: ', '.join(f(i) for i in at)
            turned = f'simd_{c}{b}x{a}'
            whole = f'columns: ({cols(lambda i: f"c{i}")})'
            vector = 'x.columns.0 * y.x'
            for i in list(at)[1:]: vector = f'({vector}).addingProduct(x.columns.{i}, y.{XYZW[i]})'
            one = lambda f: ', '.join(f'{col}({", ".join(f(i, j) for j in under)})' for i in at)
            out.append(f"""public typealias {c}{a}x{b} = {m}
public typealias matrix_{c}{a}x{b} = {m}
@frozen public struct {m}: Equatable, CustomDebugStringConvertible, Sendable {{
    public var columns: ({cols(lambda i: col)})
    public init() {{ columns = ({cols(lambda i: col + "()")}) }}
    public init(columns: ({cols(lambda i: col)})) {{ self.columns = columns }}
    public init(_ {", _ ".join(f"c{i}: {col}" for i in at)}) {{ columns = ({cols(lambda i: f"c{i}")}) }}
    public init(_ scalar: {t}) {{ self.init(diagonal: SIMD{min(a, b)}(repeating: scalar)) }}
    public init(diagonal: SIMD{min(a, b)}<{t}>) {{ columns = ({one(lambda i, j: f"diagonal.{XYZW[i]}" if i == j else "0")}) }}
    public init(_ columns: [{col}]) {{ precondition(columns.count == {a}, "Requires array of {a} vectors"); self.columns = ({cols(lambda i: f"columns[{i}]")}) }}
    public init(rows: [{row}]) {{ precondition(rows.count == {b}, "Requires array of {b} vectors"); columns = ({one(lambda i, j: f"rows[{j}].{XYZW[i]}")}) }}
    public init(_ cmatrix: {m}) {{ self = cmatrix }}
    public subscript(column: Int) -> {col} {{
        get {{ switch column {{ {"; ".join(f"case {i}: return columns.{i}" for i in at)}; default: preconditionFailure("Column index out of range") }} }}
        set {{ switch column {{ {"; ".join(f"case {i}: columns.{i} = newValue" for i in at)}; default: preconditionFailure("Column index out of range") }} }}
    }}
    public subscript(column: Int, row: Int) -> {t} {{ get {{ self[column][row] }} set {{ self[column][row] = newValue }} }}
    public var transpose: {turned} {{ simd_transpose(self) }}
    public var debugDescription: String {{ "{m}([" + [{cols(lambda i: f"columns.{i}")}].map {{ v in "[" + (0..<{b}).map {{ "\\(v[$0])" }}.joined(separator: ", ") + "]" }}.joined(separator: ", ") + "])" }}
    public static func == (x: {m}, y: {m}) -> Bool {{ {" && ".join(f"x.columns.{i} == y.columns.{i}" for i in at)} }}
    public static prefix func - (x: {m}) -> {m} {{ {m}({cols(lambda i: f"-x.columns.{i}")}) }}
    @inline(__always) public static func + (x: {m}, y: {m}) -> {m} {{ {m}({cols(lambda i: f"x.columns.{i} + y.columns.{i}")}) }}
    @inline(__always) public static func - (x: {m}, y: {m}) -> {m} {{ {m}({cols(lambda i: f"x.columns.{i} - y.columns.{i}")}) }}
    public static func += (x: inout {m}, y: {m}) {{ x = x + y }}
    public static func -= (x: inout {m}, y: {m}) {{ x = x - y }}
    @inline(__always) public static func * (a: {t}, x: {m}) -> {m} {{ {m}({cols(lambda i: f"a * x.columns.{i}")}) }}
    @inline(__always) public static func * (x: {m}, a: {t}) -> {m} {{ a * x }}
    public static func *= (x: inout {m}, a: {t}) {{ x = a * x }}
    @inline(__always) public static func * (x: {m}, y: {row}) -> {col} {{ {vector} }}
    @inline(__always) public static func * (x: {col}, y: {m}) -> {row} {{ y.transpose * x }}""")
            for k in 2, 3, 4:
                y, r = f'simd_{c}{k}x{a}', f'simd_{c}{k}x{b}'
                out.append(f'    @inline(__always) public static func * (x: {m}, y: {y}) -> {r} {{ {r}({", ".join(f"x * y.columns.{i}" for i in range(k))}) }}')
                half.append(f'@inline(__always) public func simd_mul(_ x: {m}, _ y: {y}) -> {r} {{ x * y }}\n@inline(__always) public func matrix_multiply(_ x: {m}, _ y: {y}) -> {r} {{ x * y }}')
            out.append(f'    public static func *= (x: inout {m}, y: simd_{c}{a}x{a}) {{ x = x * y }}')
            if a == b: out.append('    public var inverse: %s { simd_inverse(self) }\n    public var determinant: %s { simd_determinant(self) }' % (m, t))
            out.append('}')
            half.append(f"""@inline(__always) public func simd_transpose(_ x: {m}) -> {turned} {{ {turned}({", ".join(f"{row}({', '.join(f'x.columns.{i}.{XYZW[j]}' for i in at)})" for j in under)}) }}
@inline(__always) public func matrix_transpose(_ x: {m}) -> {turned} {{ simd_transpose(x) }}
@inline(__always) public func simd_mul(_ x: {m}, _ y: {row}) -> {col} {{ x * y }}
@inline(__always) public func simd_mul(_ x: {col}, _ y: {m}) -> {row} {{ x * y }}
@inline(__always) public func simd_mul(_ a: {t}, _ x: {m}) -> {m} {{ a * x }}
@inline(__always) public func matrix_multiply(_ x: {m}, _ y: {row}) -> {col} {{ x * y }}
@inline(__always) public func matrix_scale(_ a: {t}, _ x: {m}) -> {m} {{ a * x }}
@inline(__always) public func simd_add(_ x: {m}, _ y: {m}) -> {m} {{ x + y }}
@inline(__always) public func simd_sub(_ x: {m}, _ y: {m}) -> {m} {{ x - y }}
@inline(__always) public func simd_linear_combination(_ a: {t}, _ x: {m}, _ b: {t}, _ y: {m}) -> {m} {{ {m}({cols(lambda i: f"(b * y.columns.{i}).addingProduct(a, x.columns.{i})")}) }}
public func simd_equal(_ x: {m}, _ y: {m}) -> Bool {{ x == y }}
public func simd_almost_equal_elements(_ x: {m}, _ y: {m}, _ tolerance: {t}) -> Bool {{ {" && ".join(f"simd_almost_equal_elements(x.columns.{i}, y.columns.{i}, tolerance)" for i in at)} }}
public func simd_almost_equal_elements_relative(_ x: {m}, _ y: {m}, _ tolerance: {t}) -> Bool {{ {" && ".join(f"simd_almost_equal_elements_relative(x.columns.{i}, y.columns.{i}, tolerance)" for i in at)} }}
public func simd_matrix({", ".join(f"_ c{i}: {col}" for i in at)}) -> {m} {{ {m}({cols(lambda i: f"c{i}")}) }}
public func simd_matrix_from_rows({", ".join(f"_ r{j}: {row}" for j in under)}) -> {m} {{ {m}({one(lambda i, j: f"r{j}.{XYZW[i]}")}) }}""")
            if a == b:
                half.append(f'public func simd_diagonal_matrix(_ x: {row}) -> {m} {{ {m}(diagonal: x) }}\npublic let matrix_identity_{c}{a}x{a} = {m}(1)\npublic func matrix_invert(_ x: {m}) -> {m} {{ simd_inverse(x) }}\npublic func matrix_determinant(_ x: {m}) -> {t} {{ simd_determinant(x) }}')
    out += half
    out.append(f"""@inline(__always) private func less(_ a: {t}, _ b: {t}, _ c: {t}, _ d: {t}) -> {t} {{ (-(c * d)).addingProduct(a, b) }}
public func simd_determinant(_ m: simd_{c}2x2) -> {t} {{ less(m.columns.0.x, m.columns.1.y, m.columns.0.y, m.columns.1.x) }}
public func simd_determinant(_ m: simd_{c}3x3) -> {t} {{ simd_dot(m.columns.0, simd_cross(m.columns.1, m.columns.2)) }}
public func simd_determinant(_ m: simd_{c}4x4) -> {t} {{
    let (a, b, c, d) = m.columns
    let s0 = less(a.x, b.y, b.x, a.y), s1 = less(a.x, b.z, b.x, a.z), s2 = less(a.x, b.w, b.x, a.w), s3 = less(a.y, b.z, b.y, a.z), s4 = less(a.y, b.w, b.y, a.w), s5 = less(a.z, b.w, b.z, a.w)
    let c5 = less(c.z, d.w, d.z, c.w), c4 = less(c.y, d.w, d.y, c.w), c3 = less(c.y, d.z, d.y, c.z), c2 = less(c.x, d.w, d.x, c.w), c1 = less(c.x, d.z, d.x, c.z), c0 = less(c.x, d.y, d.x, c.y)
    return s0 * c5 - s1 * c4 + s2 * c3 + s3 * c2 - s4 * c1 + s5 * c0
}}
// One that has no inverse gives what dividing by nothing does.
public func simd_inverse(_ m: simd_{c}2x2) -> simd_{c}2x2 {{
    let r = 1 / simd_determinant(m), (a, b) = m.columns
    return simd_{c}2x2(SIMD2(b.y * r, -a.y * r), SIMD2(-b.x * r, a.x * r))
}}
public func simd_inverse(_ m: simd_{c}3x3) -> simd_{c}3x3 {{
    let (a, b, c) = m.columns, x = simd_cross(b, c), y = simd_cross(c, a), z = simd_cross(a, b), r = 1 / simd_dot(a, x)
    return simd_transpose(simd_{c}3x3(x * r, y * r, z * r))
}}
public func simd_inverse(_ m: simd_{c}4x4) -> simd_{c}4x4 {{
    let (a, b, c, d) = m.columns
    let s0 = less(a.x, b.y, b.x, a.y), s1 = less(a.x, b.z, b.x, a.z), s2 = less(a.x, b.w, b.x, a.w), s3 = less(a.y, b.z, b.y, a.z), s4 = less(a.y, b.w, b.y, a.w), s5 = less(a.z, b.w, b.z, a.w)
    let c5 = less(c.z, d.w, d.z, c.w), c4 = less(c.y, d.w, d.y, c.w), c3 = less(c.y, d.z, d.y, c.z), c2 = less(c.x, d.w, d.x, c.w), c1 = less(c.x, d.z, d.x, c.z), c0 = less(c.x, d.y, d.x, c.y)
    let r = 1 / (s0 * c5 - s1 * c4 + s2 * c3 + s3 * c2 - s4 * c1 + s5 * c0)
    return simd_{c}4x4(
        SIMD4(b.y * c5 - b.z * c4 + b.w * c3, -a.y * c5 + a.z * c4 - a.w * c3, d.y * s5 - d.z * s4 + d.w * s3, -c.y * s5 + c.z * s4 - c.w * s3) * r,
        SIMD4(-b.x * c5 + b.z * c2 - b.w * c1, a.x * c5 - a.z * c2 + a.w * c1, -d.x * s5 + d.z * s2 - d.w * s1, c.x * s5 - c.z * s2 + c.w * s1) * r,
        SIMD4(b.x * c4 - b.y * c2 + b.w * c0, -a.x * c4 + a.y * c2 - a.w * c0, d.x * s4 - d.y * s2 + d.w * s0, -c.x * s4 + c.y * s2 - c.w * s0) * r,
        SIMD4(-b.x * c3 + b.y * c1 - b.z * c0, a.x * c3 - a.y * c1 + a.z * c0, -d.x * s3 + d.y * s1 - d.z * s0, c.x * s3 - c.y * s1 + c.z * s0) * r)
}}""")
write('Matrices.swift', out)

# MARK: Quaternions
out = [MADE + 'import Darwin\n']
for c, t, q in ('float', 'Float', 'simd_quatf'), ('double', 'Double', 'simd_quatd'):
    v3, v4 = f'SIMD3<{t}>', f'SIMD4<{t}>'
    out.append(f"""/// A turn in space, as four numbers: `ix`, `iy`, `iz` and the real one last
@frozen public struct {q}: Equatable, CustomDebugStringConvertible, Sendable {{
    public var vector: {v4}
    public init() {{ vector = {v4}() }}
    public init(vector: {v4}) {{ self.vector = vector }}
    public init(ix: {t}, iy: {t}, iz: {t}, r: {t}) {{ vector = {v4}(ix, iy, iz, r) }}
    public init(real: {t}, imag: {v3}) {{ vector = {v4}(imag, real) }}
    public init(angle: {t}, axis: {v3}) {{ self = simd_quaternion(angle, axis) }}
    public init(from: {v3}, to: {v3}) {{ self = simd_quaternion(from, to) }}
    public init(_ rotationMatrix: simd_{c}3x3) {{ self = simd_quaternion(rotationMatrix) }}
    public init(_ rotationMatrix: simd_{c}4x4) {{ self = simd_quaternion(rotationMatrix) }}
    public var real: {t} {{ get {{ vector.w }} set {{ vector.w = newValue }} }}
    public var imag: {v3} {{ get {{ simd_imag(self) }} set {{ vector = {v4}(newValue, vector.w) }} }}
    public var angle: {t} {{ simd_angle(self) }}
    public var axis: {v3} {{ simd_axis(self) }}
    public var conjugate: {q} {{ simd_conjugate(self) }}
    public var inverse: {q} {{ simd_inverse(self) }}
    public var normalized: {q} {{ simd_normalize(self) }}
    public var length: {t} {{ simd_length(self) }}
    public func act(_ vector: {v3}) -> {v3} {{ simd_act(self, vector) }}
    public var debugDescription: String {{ "{q}(real: \\(real), imag: \\(imag))" }}
    public static func == (x: {q}, y: {q}) -> Bool {{ x.vector == y.vector }}
    public static func + (x: {q}, y: {q}) -> {q} {{ {q}(vector: x.vector + y.vector) }}
    public static func - (x: {q}, y: {q}) -> {q} {{ {q}(vector: x.vector - y.vector) }}
    public static prefix func - (x: {q}) -> {q} {{ {q}(vector: -x.vector) }}
    public static func * (x: {q}, y: {q}) -> {q} {{ simd_mul(x, y) }}
    public static func * (x: {q}, a: {t}) -> {q} {{ {q}(vector: a * x.vector) }}
    public static func * (a: {t}, x: {q}) -> {q} {{ {q}(vector: a * x.vector) }}
    public static func / (x: {q}, y: {q}) -> {q} {{ simd_mul(x, simd_inverse(y)) }}
    public static func / (x: {q}, a: {t}) -> {q} {{ {q}(vector: x.vector / a) }}
    public static func += (x: inout {q}, y: {q}) {{ x = x + y }}
    public static func -= (x: inout {q}, y: {q}) {{ x = x - y }}
    public static func *= (x: inout {q}, y: {q}) {{ x = x * y }}
    public static func *= (x: inout {q}, a: {t}) {{ x = x * a }}
    public static func /= (x: inout {q}, y: {q}) {{ x = x / y }}
    public static func /= (x: inout {q}, a: {t}) {{ x = x / a }}
}}
public func simd_quaternion(_ ix: {t}, _ iy: {t}, _ iz: {t}, _ r: {t}) -> {q} {{ {q}(ix: ix, iy: iy, iz: iz, r: r) }}
public func simd_quaternion(_ xyzr: {v4}) -> {q} {{ {q}(vector: xyzr) }}
public func simd_quaternion(_ angle: {t}, _ axis: {v3}) -> {q} {{ let (s, c) = {t}._sincos(angle / 2); return {q}(vector: {v4}(s * axis, c)) }}
/// Between two of length 1 that are less than a quarter of a turn apart
private func near(_ from: {v3}, _ to: {v3}) -> {q} {{ let half = simd_normalize(from + to); return {q}(vector: {v4}(simd_cross(from, half), simd_dot(from, half))) }}
public func simd_quaternion(_ from: {v3}, _ to: {v3}) -> {q} {{
    if simd_dot(from, to) >= 0 {{ return near(from, to) }}
    // Further apart it goes by way of what is in the middle.
    var half = from + to
    if simd_length_squared(half) <= {t}.ulpOfOne {{
        // Half a turn, about any axis that is square to it
        let a = simd_abs(from)
        if a.x <= a.y, a.x <= a.z {{ half = {v3}(1, 0, 0) }} else if a.y <= a.z {{ half = {v3}(0, 1, 0) }} else {{ half = {v3}(0, 0, 1) }}
        return {q}(vector: {v4}(simd_normalize(simd_cross(from, half)), 0))
    }}
    half = simd_normalize(half)
    return simd_mul(near(from, half), near(half, to))
}}
public func simd_quaternion(_ m: simd_{c}3x3) -> {q} {{
    let (a, b, c) = m.columns, trace = a.x + b.y + c.z
    if trace >= 0 {{ let r = 2 * (1 + trace).squareRoot(), i = simd_recip(r); return {q}(ix: i * (b.z - c.y), iy: i * (c.x - a.z), iz: i * (a.y - b.x), r: r / 4) }}
    if a.x >= b.y, a.x >= c.z {{ let r = 2 * (1 - b.y - c.z + a.x).squareRoot(), i = simd_recip(r); return {q}(ix: r / 4, iy: i * (a.y + b.x), iz: i * (a.z + c.x), r: i * (b.z - c.y)) }}
    if b.y >= c.z {{ let r = 2 * (1 - a.x - c.z + b.y).squareRoot(), i = simd_recip(r); return {q}(ix: i * (a.y + b.x), iy: r / 4, iz: i * (b.z + c.y), r: i * (c.x - a.z)) }}
    let r = 2 * (1 - a.x - b.y + c.z).squareRoot(), i = simd_recip(r)
    return {q}(ix: i * (a.z + c.x), iy: i * (b.z + c.y), iz: r / 4, r: i * (a.y - b.x))
}}
public func simd_quaternion(_ m: simd_{c}4x4) -> {q} {{ let (a, b, c, _) = m.columns; return simd_quaternion(simd_{c}3x3({v3}(a.x, a.y, a.z), {v3}(b.x, b.y, b.z), {v3}(c.x, c.y, c.z))) }}
@inline(__always) public func simd_real(_ q: {q}) -> {t} {{ q.vector.w }}
@inline(__always) public func simd_imag(_ q: {q}) -> {v3} {{ {v3}(q.vector.x, q.vector.y, q.vector.z) }}
public func simd_angle(_ q: {q}) -> {t} {{ 2 * {t}._atan2(simd_length(simd_imag(q)), q.vector.w) }}
public func simd_axis(_ q: {q}) -> {v3} {{ simd_normalize(simd_imag(q)) }}
public func simd_add(_ p: {q}, _ q: {q}) -> {q} {{ p + q }}
public func simd_sub(_ p: {q}, _ q: {q}) -> {q} {{ p - q }}
public func simd_mul(_ q: {q}, _ a: {t}) -> {q} {{ q * a }}
public func simd_mul(_ a: {t}, _ q: {q}) -> {q} {{ q * a }}
public func simd_mul(_ p: {q}, _ q: {q}) -> {q} {{
    let p = p.vector, q = q.vector
    var v = p.x * {v4}(q.w, -q.z, q.y, -q.x)
    v = v.addingProduct(p.y, {v4}(q.z, q.w, -q.x, -q.y))
    v = v.addingProduct(p.z, {v4}(-q.y, q.x, q.w, -q.z))
    return {q}(vector: v.addingProduct(p.w, q))
}}
public func simd_negate(_ q: {q}) -> {q} {{ -q }}
public func simd_conjugate(_ q: {q}) -> {q} {{ let v = q.vector; return {q}(vector: {v4}(-v.x, -v.y, -v.z, v.w)) }}
public func simd_inverse(_ q: {q}) -> {q} {{ simd_conjugate(q) * simd_recip(simd_length_squared(q.vector)) }}
public func simd_dot(_ p: {q}, _ q: {q}) -> {t} {{ simd_dot(p.vector, q.vector) }}
public func simd_length(_ q: {q}) -> {t} {{ simd_length(q.vector) }}
public func simd_normalize(_ q: {q}) -> {q} {{
    let n = simd_length_squared(q.vector)
    return n == 0 ? {q}(ix: 0, iy: 0, iz: 0, r: 1) : q * simd_rsqrt(n)
}}
public func simd_act(_ q: {q}, _ v: {v3}) -> {v3} {{
    let i = simd_imag(q), t = 2 * simd_cross(i, v)
    return v.addingProduct(q.vector.w, t) + simd_cross(i, t)
}}
public func dot(_ p: {q}, _ q: {q}) -> {t} {{ simd_dot(p, q) }}
public func length(_ q: {q}) -> {t} {{ simd_length(q) }}
public func normalize(_ q: {q}) -> {q} {{ simd_normalize(q) }}
public func simd_log(_ q: {q}) -> {q} {{
    let n = simd_length(q), a = simd_angle(q) / 2
    return {q}(real: log(n), imag: a == 0 ? {v3}() : a * simd_axis(q))
}}
public func simd_exp(_ q: {q}) -> {q} {{
    let i = simd_imag(q), a = simd_length(i), (s, c) = {t}._sincos(a)
    return exp(q.vector.w) * {q}(real: c, imag: a == 0 ? {v3}() : s * simd_normalize(i))
}}
public func log(_ q: {q}) -> {q} {{ simd_log(q) }}
public func exp(_ q: {q}) -> {q} {{ simd_exp(q) }}
private func apart(_ p: {q}, _ q: {q}) -> {t} {{ 2 * {t}._atan2(simd_length(p - q), simd_length(p + q)) }}
private func sinc(_ x: {t}) -> {t} {{ x == 0 ? 1 : sin(x) / x }}
private func between(_ p: {q}, _ q: {q}, _ t: {t}) -> {q} {{
    let s = 1 - t, a = apart(p, q), r = simd_recip(sinc(a))
    return simd_normalize({q}(vector: (sinc(s * a) * r * s * p.vector).addingProduct(sinc(t * a) * r * t, q.vector)))
}}
public func simd_slerp(_ p: {q}, _ q: {q}, _ t: {t}) -> {q} {{ between(p, simd_dot(p, q) >= 0 ? q : -q, t) }}
public func simd_slerp_longest(_ p: {q}, _ q: {q}, _ t: {t}) -> {q} {{ between(p, simd_dot(p, q) >= 0 ? -q : q, t) }}
public func simd_bezier(_ a: {q}, _ b: {q}, _ c: {q}, _ d: {q}, _ t: {t}) -> {q} {{
    let p = between(a, b, t), q = between(b, c, t), r = between(c, d, t)
    return between(between(p, q, t), between(q, r, t), t)
}}
private func bent(_ a: {q}, _ b: {q}, _ c: {q}) -> {q} {{
    let l = simd_log(simd_mul(simd_conjugate(b), c)), r = simd_log(simd_mul(simd_conjugate(b), a))
    return simd_mul(b, simd_exp((l + r) * -0.25))
}}
public func simd_spline(_ a: {q}, _ b: {q}, _ c: {q}, _ d: {q}, _ t: {t}) -> {q} {{
    between(between(b, c, t), between(bent(a, b, c), bent(b, c, d), t), 2 * t * (1 - t))
}}
public func simd_matrix3x3(_ q: {q}) -> simd_{c}3x3 {{ simd_{c}3x3(q) }}
public func simd_matrix4x4(_ q: {q}) -> simd_{c}4x4 {{ simd_{c}4x4(q) }}
extension simd_{c}3x3 {{
    public init(_ q: {q}) {{
        let m = simd_{c}4x4(q), (a, b, c, _) = m.columns
        self.init({v3}(a.x, a.y, a.z), {v3}(b.x, b.y, b.z), {v3}(c.x, c.y, c.z))
    }}
}}
extension simd_{c}4x4 {{
    public init(_ q: {q}) {{
        let v = q.vector, x = v.x, y = v.y, z = v.z, w = v.w
        self.init({v4}({t}(1).addingProduct(-2, (z * z).addingProduct(y, y)), 2 * (z * w).addingProduct(x, y), 2 * (-(y * w)).addingProduct(x, z), 0),
                  {v4}(2 * (-(z * w)).addingProduct(x, y), {t}(1).addingProduct(-2, (x * x).addingProduct(z, z)), 2 * (x * w).addingProduct(y, z), 0),
                  {v4}(2 * (y * w).addingProduct(z, x), 2 * (-(x * w)).addingProduct(y, z), {t}(1).addingProduct(-2, (x * x).addingProduct(y, y)), 0),
                  {v4}(0, 0, 0, 1))
    }}
}}""")
write('Quaternions.swift', out)
