// Written by simd.py
import Darwin

/// A turn in space, as four numbers: `ix`, `iy`, `iz` and the real one last
@frozen public struct simd_quatf: Equatable, CustomDebugStringConvertible, Sendable {
    public var vector: SIMD4<Float>
    public init() { vector = SIMD4<Float>() }
    public init(vector: SIMD4<Float>) { self.vector = vector }
    public init(ix: Float, iy: Float, iz: Float, r: Float) { vector = SIMD4<Float>(ix, iy, iz, r) }
    public init(real: Float, imag: SIMD3<Float>) { vector = SIMD4<Float>(imag, real) }
    public init(angle: Float, axis: SIMD3<Float>) { self = simd_quaternion(angle, axis) }
    public init(from: SIMD3<Float>, to: SIMD3<Float>) { self = simd_quaternion(from, to) }
    public init(_ rotationMatrix: simd_float3x3) { self = simd_quaternion(rotationMatrix) }
    public init(_ rotationMatrix: simd_float4x4) { self = simd_quaternion(rotationMatrix) }
    public var real: Float { get { vector.w } set { vector.w = newValue } }
    public var imag: SIMD3<Float> { get { simd_imag(self) } set { vector = SIMD4<Float>(newValue, vector.w) } }
    public var angle: Float { simd_angle(self) }
    public var axis: SIMD3<Float> { simd_axis(self) }
    public var conjugate: simd_quatf { simd_conjugate(self) }
    public var inverse: simd_quatf { simd_inverse(self) }
    public var normalized: simd_quatf { simd_normalize(self) }
    public var length: Float { simd_length(self) }
    public func act(_ vector: SIMD3<Float>) -> SIMD3<Float> { simd_act(self, vector) }
    public var debugDescription: String { "simd_quatf(real: \(real), imag: \(imag))" }
    public static func == (x: simd_quatf, y: simd_quatf) -> Bool { x.vector == y.vector }
    public static func + (x: simd_quatf, y: simd_quatf) -> simd_quatf { simd_quatf(vector: x.vector + y.vector) }
    public static func - (x: simd_quatf, y: simd_quatf) -> simd_quatf { simd_quatf(vector: x.vector - y.vector) }
    public static prefix func - (x: simd_quatf) -> simd_quatf { simd_quatf(vector: -x.vector) }
    public static func * (x: simd_quatf, y: simd_quatf) -> simd_quatf { simd_mul(x, y) }
    public static func * (x: simd_quatf, a: Float) -> simd_quatf { simd_quatf(vector: a * x.vector) }
    public static func * (a: Float, x: simd_quatf) -> simd_quatf { simd_quatf(vector: a * x.vector) }
    public static func / (x: simd_quatf, y: simd_quatf) -> simd_quatf { simd_mul(x, simd_inverse(y)) }
    public static func / (x: simd_quatf, a: Float) -> simd_quatf { simd_quatf(vector: x.vector / a) }
    public static func += (x: inout simd_quatf, y: simd_quatf) { x = x + y }
    public static func -= (x: inout simd_quatf, y: simd_quatf) { x = x - y }
    public static func *= (x: inout simd_quatf, y: simd_quatf) { x = x * y }
    public static func *= (x: inout simd_quatf, a: Float) { x = x * a }
    public static func /= (x: inout simd_quatf, y: simd_quatf) { x = x / y }
    public static func /= (x: inout simd_quatf, a: Float) { x = x / a }
}
public func simd_quaternion(_ ix: Float, _ iy: Float, _ iz: Float, _ r: Float) -> simd_quatf { simd_quatf(ix: ix, iy: iy, iz: iz, r: r) }
public func simd_quaternion(_ xyzr: SIMD4<Float>) -> simd_quatf { simd_quatf(vector: xyzr) }
public func simd_quaternion(_ angle: Float, _ axis: SIMD3<Float>) -> simd_quatf { let (s, c) = Float._sincos(angle / 2); return simd_quatf(vector: SIMD4<Float>(s * axis, c)) }
/// Between two of length 1 that are less than a quarter of a turn apart
private func near(_ from: SIMD3<Float>, _ to: SIMD3<Float>) -> simd_quatf { let half = simd_normalize(from + to); return simd_quatf(vector: SIMD4<Float>(simd_cross(from, half), simd_dot(from, half))) }
public func simd_quaternion(_ from: SIMD3<Float>, _ to: SIMD3<Float>) -> simd_quatf {
    if simd_dot(from, to) >= 0 { return near(from, to) }
    // Further apart it goes by way of what is in the middle.
    var half = from + to
    if simd_length_squared(half) <= Float.ulpOfOne {
        // Half a turn, about any axis that is square to it
        let a = simd_abs(from)
        if a.x <= a.y, a.x <= a.z { half = SIMD3<Float>(1, 0, 0) } else if a.y <= a.z { half = SIMD3<Float>(0, 1, 0) } else { half = SIMD3<Float>(0, 0, 1) }
        return simd_quatf(vector: SIMD4<Float>(simd_normalize(simd_cross(from, half)), 0))
    }
    half = simd_normalize(half)
    return simd_mul(near(from, half), near(half, to))
}
public func simd_quaternion(_ m: simd_float3x3) -> simd_quatf {
    let (a, b, c) = m.columns, trace = a.x + b.y + c.z
    if trace >= 0 { let r = 2 * (1 + trace).squareRoot(), i = simd_recip(r); return simd_quatf(ix: i * (b.z - c.y), iy: i * (c.x - a.z), iz: i * (a.y - b.x), r: r / 4) }
    if a.x >= b.y, a.x >= c.z { let r = 2 * (1 - b.y - c.z + a.x).squareRoot(), i = simd_recip(r); return simd_quatf(ix: r / 4, iy: i * (a.y + b.x), iz: i * (a.z + c.x), r: i * (b.z - c.y)) }
    if b.y >= c.z { let r = 2 * (1 - a.x - c.z + b.y).squareRoot(), i = simd_recip(r); return simd_quatf(ix: i * (a.y + b.x), iy: r / 4, iz: i * (b.z + c.y), r: i * (c.x - a.z)) }
    let r = 2 * (1 - a.x - b.y + c.z).squareRoot(), i = simd_recip(r)
    return simd_quatf(ix: i * (a.z + c.x), iy: i * (b.z + c.y), iz: r / 4, r: i * (a.y - b.x))
}
public func simd_quaternion(_ m: simd_float4x4) -> simd_quatf { let (a, b, c, _) = m.columns; return simd_quaternion(simd_float3x3(SIMD3<Float>(a.x, a.y, a.z), SIMD3<Float>(b.x, b.y, b.z), SIMD3<Float>(c.x, c.y, c.z))) }
@inline(__always) public func simd_real(_ q: simd_quatf) -> Float { q.vector.w }
@inline(__always) public func simd_imag(_ q: simd_quatf) -> SIMD3<Float> { SIMD3<Float>(q.vector.x, q.vector.y, q.vector.z) }
public func simd_angle(_ q: simd_quatf) -> Float { 2 * Float._atan2(simd_length(simd_imag(q)), q.vector.w) }
public func simd_axis(_ q: simd_quatf) -> SIMD3<Float> { simd_normalize(simd_imag(q)) }
public func simd_add(_ p: simd_quatf, _ q: simd_quatf) -> simd_quatf { p + q }
public func simd_sub(_ p: simd_quatf, _ q: simd_quatf) -> simd_quatf { p - q }
public func simd_mul(_ q: simd_quatf, _ a: Float) -> simd_quatf { q * a }
public func simd_mul(_ a: Float, _ q: simd_quatf) -> simd_quatf { q * a }
public func simd_mul(_ p: simd_quatf, _ q: simd_quatf) -> simd_quatf {
    let p = p.vector, q = q.vector
    var v = p.x * SIMD4<Float>(q.w, -q.z, q.y, -q.x)
    v = v.addingProduct(p.y, SIMD4<Float>(q.z, q.w, -q.x, -q.y))
    v = v.addingProduct(p.z, SIMD4<Float>(-q.y, q.x, q.w, -q.z))
    return simd_quatf(vector: v.addingProduct(p.w, q))
}
public func simd_negate(_ q: simd_quatf) -> simd_quatf { -q }
public func simd_conjugate(_ q: simd_quatf) -> simd_quatf { let v = q.vector; return simd_quatf(vector: SIMD4<Float>(-v.x, -v.y, -v.z, v.w)) }
public func simd_inverse(_ q: simd_quatf) -> simd_quatf { simd_conjugate(q) * simd_recip(simd_length_squared(q.vector)) }
public func simd_dot(_ p: simd_quatf, _ q: simd_quatf) -> Float { simd_dot(p.vector, q.vector) }
public func simd_length(_ q: simd_quatf) -> Float { simd_length(q.vector) }
public func simd_normalize(_ q: simd_quatf) -> simd_quatf {
    let n = simd_length_squared(q.vector)
    return n == 0 ? simd_quatf(ix: 0, iy: 0, iz: 0, r: 1) : q * simd_rsqrt(n)
}
public func simd_act(_ q: simd_quatf, _ v: SIMD3<Float>) -> SIMD3<Float> {
    let i = simd_imag(q), t = 2 * simd_cross(i, v)
    return v.addingProduct(q.vector.w, t) + simd_cross(i, t)
}
public func dot(_ p: simd_quatf, _ q: simd_quatf) -> Float { simd_dot(p, q) }
public func length(_ q: simd_quatf) -> Float { simd_length(q) }
public func normalize(_ q: simd_quatf) -> simd_quatf { simd_normalize(q) }
public func simd_log(_ q: simd_quatf) -> simd_quatf {
    let n = simd_length(q), a = simd_angle(q) / 2
    return simd_quatf(real: log(n), imag: a == 0 ? SIMD3<Float>() : a * simd_axis(q))
}
public func simd_exp(_ q: simd_quatf) -> simd_quatf {
    let i = simd_imag(q), a = simd_length(i), (s, c) = Float._sincos(a)
    return exp(q.vector.w) * simd_quatf(real: c, imag: a == 0 ? SIMD3<Float>() : s * simd_normalize(i))
}
public func log(_ q: simd_quatf) -> simd_quatf { simd_log(q) }
public func exp(_ q: simd_quatf) -> simd_quatf { simd_exp(q) }
private func apart(_ p: simd_quatf, _ q: simd_quatf) -> Float { 2 * Float._atan2(simd_length(p - q), simd_length(p + q)) }
private func sinc(_ x: Float) -> Float { x == 0 ? 1 : sin(x) / x }
private func between(_ p: simd_quatf, _ q: simd_quatf, _ t: Float) -> simd_quatf {
    let s = 1 - t, a = apart(p, q), r = simd_recip(sinc(a))
    return simd_normalize(simd_quatf(vector: (sinc(s * a) * r * s * p.vector).addingProduct(sinc(t * a) * r * t, q.vector)))
}
public func simd_slerp(_ p: simd_quatf, _ q: simd_quatf, _ t: Float) -> simd_quatf { between(p, simd_dot(p, q) >= 0 ? q : -q, t) }
public func simd_slerp_longest(_ p: simd_quatf, _ q: simd_quatf, _ t: Float) -> simd_quatf { between(p, simd_dot(p, q) >= 0 ? -q : q, t) }
public func simd_bezier(_ a: simd_quatf, _ b: simd_quatf, _ c: simd_quatf, _ d: simd_quatf, _ t: Float) -> simd_quatf {
    let p = between(a, b, t), q = between(b, c, t), r = between(c, d, t)
    return between(between(p, q, t), between(q, r, t), t)
}
private func bent(_ a: simd_quatf, _ b: simd_quatf, _ c: simd_quatf) -> simd_quatf {
    let l = simd_log(simd_mul(simd_conjugate(b), c)), r = simd_log(simd_mul(simd_conjugate(b), a))
    return simd_mul(b, simd_exp((l + r) * -0.25))
}
public func simd_spline(_ a: simd_quatf, _ b: simd_quatf, _ c: simd_quatf, _ d: simd_quatf, _ t: Float) -> simd_quatf {
    between(between(b, c, t), between(bent(a, b, c), bent(b, c, d), t), 2 * t * (1 - t))
}
public func simd_matrix3x3(_ q: simd_quatf) -> simd_float3x3 { simd_float3x3(q) }
public func simd_matrix4x4(_ q: simd_quatf) -> simd_float4x4 { simd_float4x4(q) }
extension simd_float3x3 {
    public init(_ q: simd_quatf) {
        let m = simd_float4x4(q), (a, b, c, _) = m.columns
        self.init(SIMD3<Float>(a.x, a.y, a.z), SIMD3<Float>(b.x, b.y, b.z), SIMD3<Float>(c.x, c.y, c.z))
    }
}
extension simd_float4x4 {
    public init(_ q: simd_quatf) {
        let v = q.vector, x = v.x, y = v.y, z = v.z, w = v.w
        self.init(SIMD4<Float>(Float(1).addingProduct(-2, (z * z).addingProduct(y, y)), 2 * (z * w).addingProduct(x, y), 2 * (-(y * w)).addingProduct(x, z), 0),
                  SIMD4<Float>(2 * (-(z * w)).addingProduct(x, y), Float(1).addingProduct(-2, (x * x).addingProduct(z, z)), 2 * (x * w).addingProduct(y, z), 0),
                  SIMD4<Float>(2 * (y * w).addingProduct(z, x), 2 * (-(x * w)).addingProduct(y, z), Float(1).addingProduct(-2, (x * x).addingProduct(y, y)), 0),
                  SIMD4<Float>(0, 0, 0, 1))
    }
}
/// A turn in space, as four numbers: `ix`, `iy`, `iz` and the real one last
@frozen public struct simd_quatd: Equatable, CustomDebugStringConvertible, Sendable {
    public var vector: SIMD4<Double>
    public init() { vector = SIMD4<Double>() }
    public init(vector: SIMD4<Double>) { self.vector = vector }
    public init(ix: Double, iy: Double, iz: Double, r: Double) { vector = SIMD4<Double>(ix, iy, iz, r) }
    public init(real: Double, imag: SIMD3<Double>) { vector = SIMD4<Double>(imag, real) }
    public init(angle: Double, axis: SIMD3<Double>) { self = simd_quaternion(angle, axis) }
    public init(from: SIMD3<Double>, to: SIMD3<Double>) { self = simd_quaternion(from, to) }
    public init(_ rotationMatrix: simd_double3x3) { self = simd_quaternion(rotationMatrix) }
    public init(_ rotationMatrix: simd_double4x4) { self = simd_quaternion(rotationMatrix) }
    public var real: Double { get { vector.w } set { vector.w = newValue } }
    public var imag: SIMD3<Double> { get { simd_imag(self) } set { vector = SIMD4<Double>(newValue, vector.w) } }
    public var angle: Double { simd_angle(self) }
    public var axis: SIMD3<Double> { simd_axis(self) }
    public var conjugate: simd_quatd { simd_conjugate(self) }
    public var inverse: simd_quatd { simd_inverse(self) }
    public var normalized: simd_quatd { simd_normalize(self) }
    public var length: Double { simd_length(self) }
    public func act(_ vector: SIMD3<Double>) -> SIMD3<Double> { simd_act(self, vector) }
    public var debugDescription: String { "simd_quatd(real: \(real), imag: \(imag))" }
    public static func == (x: simd_quatd, y: simd_quatd) -> Bool { x.vector == y.vector }
    public static func + (x: simd_quatd, y: simd_quatd) -> simd_quatd { simd_quatd(vector: x.vector + y.vector) }
    public static func - (x: simd_quatd, y: simd_quatd) -> simd_quatd { simd_quatd(vector: x.vector - y.vector) }
    public static prefix func - (x: simd_quatd) -> simd_quatd { simd_quatd(vector: -x.vector) }
    public static func * (x: simd_quatd, y: simd_quatd) -> simd_quatd { simd_mul(x, y) }
    public static func * (x: simd_quatd, a: Double) -> simd_quatd { simd_quatd(vector: a * x.vector) }
    public static func * (a: Double, x: simd_quatd) -> simd_quatd { simd_quatd(vector: a * x.vector) }
    public static func / (x: simd_quatd, y: simd_quatd) -> simd_quatd { simd_mul(x, simd_inverse(y)) }
    public static func / (x: simd_quatd, a: Double) -> simd_quatd { simd_quatd(vector: x.vector / a) }
    public static func += (x: inout simd_quatd, y: simd_quatd) { x = x + y }
    public static func -= (x: inout simd_quatd, y: simd_quatd) { x = x - y }
    public static func *= (x: inout simd_quatd, y: simd_quatd) { x = x * y }
    public static func *= (x: inout simd_quatd, a: Double) { x = x * a }
    public static func /= (x: inout simd_quatd, y: simd_quatd) { x = x / y }
    public static func /= (x: inout simd_quatd, a: Double) { x = x / a }
}
public func simd_quaternion(_ ix: Double, _ iy: Double, _ iz: Double, _ r: Double) -> simd_quatd { simd_quatd(ix: ix, iy: iy, iz: iz, r: r) }
public func simd_quaternion(_ xyzr: SIMD4<Double>) -> simd_quatd { simd_quatd(vector: xyzr) }
public func simd_quaternion(_ angle: Double, _ axis: SIMD3<Double>) -> simd_quatd { let (s, c) = Double._sincos(angle / 2); return simd_quatd(vector: SIMD4<Double>(s * axis, c)) }
/// Between two of length 1 that are less than a quarter of a turn apart
private func near(_ from: SIMD3<Double>, _ to: SIMD3<Double>) -> simd_quatd { let half = simd_normalize(from + to); return simd_quatd(vector: SIMD4<Double>(simd_cross(from, half), simd_dot(from, half))) }
public func simd_quaternion(_ from: SIMD3<Double>, _ to: SIMD3<Double>) -> simd_quatd {
    if simd_dot(from, to) >= 0 { return near(from, to) }
    // Further apart it goes by way of what is in the middle.
    var half = from + to
    if simd_length_squared(half) <= Double.ulpOfOne {
        // Half a turn, about any axis that is square to it
        let a = simd_abs(from)
        if a.x <= a.y, a.x <= a.z { half = SIMD3<Double>(1, 0, 0) } else if a.y <= a.z { half = SIMD3<Double>(0, 1, 0) } else { half = SIMD3<Double>(0, 0, 1) }
        return simd_quatd(vector: SIMD4<Double>(simd_normalize(simd_cross(from, half)), 0))
    }
    half = simd_normalize(half)
    return simd_mul(near(from, half), near(half, to))
}
public func simd_quaternion(_ m: simd_double3x3) -> simd_quatd {
    let (a, b, c) = m.columns, trace = a.x + b.y + c.z
    if trace >= 0 { let r = 2 * (1 + trace).squareRoot(), i = simd_recip(r); return simd_quatd(ix: i * (b.z - c.y), iy: i * (c.x - a.z), iz: i * (a.y - b.x), r: r / 4) }
    if a.x >= b.y, a.x >= c.z { let r = 2 * (1 - b.y - c.z + a.x).squareRoot(), i = simd_recip(r); return simd_quatd(ix: r / 4, iy: i * (a.y + b.x), iz: i * (a.z + c.x), r: i * (b.z - c.y)) }
    if b.y >= c.z { let r = 2 * (1 - a.x - c.z + b.y).squareRoot(), i = simd_recip(r); return simd_quatd(ix: i * (a.y + b.x), iy: r / 4, iz: i * (b.z + c.y), r: i * (c.x - a.z)) }
    let r = 2 * (1 - a.x - b.y + c.z).squareRoot(), i = simd_recip(r)
    return simd_quatd(ix: i * (a.z + c.x), iy: i * (b.z + c.y), iz: r / 4, r: i * (a.y - b.x))
}
public func simd_quaternion(_ m: simd_double4x4) -> simd_quatd { let (a, b, c, _) = m.columns; return simd_quaternion(simd_double3x3(SIMD3<Double>(a.x, a.y, a.z), SIMD3<Double>(b.x, b.y, b.z), SIMD3<Double>(c.x, c.y, c.z))) }
@inline(__always) public func simd_real(_ q: simd_quatd) -> Double { q.vector.w }
@inline(__always) public func simd_imag(_ q: simd_quatd) -> SIMD3<Double> { SIMD3<Double>(q.vector.x, q.vector.y, q.vector.z) }
public func simd_angle(_ q: simd_quatd) -> Double { 2 * Double._atan2(simd_length(simd_imag(q)), q.vector.w) }
public func simd_axis(_ q: simd_quatd) -> SIMD3<Double> { simd_normalize(simd_imag(q)) }
public func simd_add(_ p: simd_quatd, _ q: simd_quatd) -> simd_quatd { p + q }
public func simd_sub(_ p: simd_quatd, _ q: simd_quatd) -> simd_quatd { p - q }
public func simd_mul(_ q: simd_quatd, _ a: Double) -> simd_quatd { q * a }
public func simd_mul(_ a: Double, _ q: simd_quatd) -> simd_quatd { q * a }
public func simd_mul(_ p: simd_quatd, _ q: simd_quatd) -> simd_quatd {
    let p = p.vector, q = q.vector
    var v = p.x * SIMD4<Double>(q.w, -q.z, q.y, -q.x)
    v = v.addingProduct(p.y, SIMD4<Double>(q.z, q.w, -q.x, -q.y))
    v = v.addingProduct(p.z, SIMD4<Double>(-q.y, q.x, q.w, -q.z))
    return simd_quatd(vector: v.addingProduct(p.w, q))
}
public func simd_negate(_ q: simd_quatd) -> simd_quatd { -q }
public func simd_conjugate(_ q: simd_quatd) -> simd_quatd { let v = q.vector; return simd_quatd(vector: SIMD4<Double>(-v.x, -v.y, -v.z, v.w)) }
public func simd_inverse(_ q: simd_quatd) -> simd_quatd { simd_conjugate(q) * simd_recip(simd_length_squared(q.vector)) }
public func simd_dot(_ p: simd_quatd, _ q: simd_quatd) -> Double { simd_dot(p.vector, q.vector) }
public func simd_length(_ q: simd_quatd) -> Double { simd_length(q.vector) }
public func simd_normalize(_ q: simd_quatd) -> simd_quatd {
    let n = simd_length_squared(q.vector)
    return n == 0 ? simd_quatd(ix: 0, iy: 0, iz: 0, r: 1) : q * simd_rsqrt(n)
}
public func simd_act(_ q: simd_quatd, _ v: SIMD3<Double>) -> SIMD3<Double> {
    let i = simd_imag(q), t = 2 * simd_cross(i, v)
    return v.addingProduct(q.vector.w, t) + simd_cross(i, t)
}
public func dot(_ p: simd_quatd, _ q: simd_quatd) -> Double { simd_dot(p, q) }
public func length(_ q: simd_quatd) -> Double { simd_length(q) }
public func normalize(_ q: simd_quatd) -> simd_quatd { simd_normalize(q) }
public func simd_log(_ q: simd_quatd) -> simd_quatd {
    let n = simd_length(q), a = simd_angle(q) / 2
    return simd_quatd(real: log(n), imag: a == 0 ? SIMD3<Double>() : a * simd_axis(q))
}
public func simd_exp(_ q: simd_quatd) -> simd_quatd {
    let i = simd_imag(q), a = simd_length(i), (s, c) = Double._sincos(a)
    return exp(q.vector.w) * simd_quatd(real: c, imag: a == 0 ? SIMD3<Double>() : s * simd_normalize(i))
}
public func log(_ q: simd_quatd) -> simd_quatd { simd_log(q) }
public func exp(_ q: simd_quatd) -> simd_quatd { simd_exp(q) }
private func apart(_ p: simd_quatd, _ q: simd_quatd) -> Double { 2 * Double._atan2(simd_length(p - q), simd_length(p + q)) }
private func sinc(_ x: Double) -> Double { x == 0 ? 1 : sin(x) / x }
private func between(_ p: simd_quatd, _ q: simd_quatd, _ t: Double) -> simd_quatd {
    let s = 1 - t, a = apart(p, q), r = simd_recip(sinc(a))
    return simd_normalize(simd_quatd(vector: (sinc(s * a) * r * s * p.vector).addingProduct(sinc(t * a) * r * t, q.vector)))
}
public func simd_slerp(_ p: simd_quatd, _ q: simd_quatd, _ t: Double) -> simd_quatd { between(p, simd_dot(p, q) >= 0 ? q : -q, t) }
public func simd_slerp_longest(_ p: simd_quatd, _ q: simd_quatd, _ t: Double) -> simd_quatd { between(p, simd_dot(p, q) >= 0 ? -q : q, t) }
public func simd_bezier(_ a: simd_quatd, _ b: simd_quatd, _ c: simd_quatd, _ d: simd_quatd, _ t: Double) -> simd_quatd {
    let p = between(a, b, t), q = between(b, c, t), r = between(c, d, t)
    return between(between(p, q, t), between(q, r, t), t)
}
private func bent(_ a: simd_quatd, _ b: simd_quatd, _ c: simd_quatd) -> simd_quatd {
    let l = simd_log(simd_mul(simd_conjugate(b), c)), r = simd_log(simd_mul(simd_conjugate(b), a))
    return simd_mul(b, simd_exp((l + r) * -0.25))
}
public func simd_spline(_ a: simd_quatd, _ b: simd_quatd, _ c: simd_quatd, _ d: simd_quatd, _ t: Double) -> simd_quatd {
    between(between(b, c, t), between(bent(a, b, c), bent(b, c, d), t), 2 * t * (1 - t))
}
public func simd_matrix3x3(_ q: simd_quatd) -> simd_double3x3 { simd_double3x3(q) }
public func simd_matrix4x4(_ q: simd_quatd) -> simd_double4x4 { simd_double4x4(q) }
extension simd_double3x3 {
    public init(_ q: simd_quatd) {
        let m = simd_double4x4(q), (a, b, c, _) = m.columns
        self.init(SIMD3<Double>(a.x, a.y, a.z), SIMD3<Double>(b.x, b.y, b.z), SIMD3<Double>(c.x, c.y, c.z))
    }
}
extension simd_double4x4 {
    public init(_ q: simd_quatd) {
        let v = q.vector, x = v.x, y = v.y, z = v.z, w = v.w
        self.init(SIMD4<Double>(Double(1).addingProduct(-2, (z * z).addingProduct(y, y)), 2 * (z * w).addingProduct(x, y), 2 * (-(y * w)).addingProduct(x, z), 0),
                  SIMD4<Double>(2 * (-(z * w)).addingProduct(x, y), Double(1).addingProduct(-2, (x * x).addingProduct(z, z)), 2 * (x * w).addingProduct(y, z), 0),
                  SIMD4<Double>(2 * (y * w).addingProduct(z, x), 2 * (-(x * w)).addingProduct(y, z), Double(1).addingProduct(-2, (x * x).addingProduct(y, y)), 0),
                  SIMD4<Double>(0, 0, 0, 1))
    }
}
