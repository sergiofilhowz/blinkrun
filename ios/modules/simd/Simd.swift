// Vectors and matrices. The vectors are Swift's own; here are their other names, what is done with them, matrices of two, three and four
// columns, and quaternions.
import Foundation

public typealias simd_float2 = SIMD2<Float>; public typealias simd_float3 = SIMD3<Float>; public typealias simd_float4 = SIMD4<Float>
public typealias simd_double2 = SIMD2<Double>; public typealias simd_double3 = SIMD3<Double>; public typealias simd_double4 = SIMD4<Double>
public typealias simd_int2 = SIMD2<Int32>; public typealias simd_int3 = SIMD3<Int32>; public typealias simd_int4 = SIMD4<Int32>
public typealias simd_uint2 = SIMD2<UInt32>; public typealias simd_uint3 = SIMD3<UInt32>; public typealias simd_uint4 = SIMD4<UInt32>
public typealias simd_short2 = SIMD2<Int16>; public typealias simd_short3 = SIMD3<Int16>; public typealias simd_short4 = SIMD4<Int16>
public typealias simd_ushort2 = SIMD2<UInt16>; public typealias simd_ushort3 = SIMD3<UInt16>; public typealias simd_ushort4 = SIMD4<UInt16>
public typealias simd_char2 = SIMD2<Int8>; public typealias simd_char3 = SIMD3<Int8>; public typealias simd_char4 = SIMD4<Int8>
public typealias simd_uchar2 = SIMD2<UInt8>; public typealias simd_uchar3 = SIMD3<UInt8>; public typealias simd_uchar4 = SIMD4<UInt8>
public typealias simd_long2 = SIMD2<Int>; public typealias simd_long3 = SIMD3<Int>; public typealias simd_long4 = SIMD4<Int>
public typealias vector_float2 = SIMD2<Float>; public typealias vector_float3 = SIMD3<Float>; public typealias vector_float4 = SIMD4<Float>; public typealias vector_double2 = SIMD2<Double>; public typealias vector_double3 = SIMD3<Double>; public typealias vector_double4 = SIMD4<Double>; public typealias vector_int2 = SIMD2<Int32>; public typealias vector_int3 = SIMD3<Int32>; public typealias vector_int4 = SIMD4<Int32>; public typealias vector_uint2 = SIMD2<UInt32>; public typealias vector_uint3 = SIMD3<UInt32>; public typealias vector_uint4 = SIMD4<UInt32>
public typealias simd_packed_float2 = SIMD2<Float>; public typealias simd_packed_float4 = SIMD4<Float>

// MARK: Vectors

public func dot<V: SIMD>(_ a: V, _ b: V) -> V.Scalar where V.Scalar: FloatingPoint { (a * b).sum() }
public func length_squared<V: SIMD>(_ a: V) -> V.Scalar where V.Scalar: FloatingPoint { (a * a).sum() }
public func length<V: SIMD>(_ a: V) -> V.Scalar where V.Scalar: FloatingPoint { (a * a).sum().squareRoot() }
public func distance_squared<V: SIMD>(_ a: V, _ b: V) -> V.Scalar where V.Scalar: FloatingPoint { length_squared(a - b) }
public func distance<V: SIMD>(_ a: V, _ b: V) -> V.Scalar where V.Scalar: FloatingPoint { length(a - b) }
public func normalize<V: SIMD>(_ a: V) -> V where V.Scalar: FloatingPoint { a / length(a) }
public func project<V: SIMD>(_ a: V, _ b: V) -> V where V.Scalar: FloatingPoint { b * (dot(a, b) / dot(b, b)) }
public func reflect<V: SIMD>(_ a: V, n: V) -> V where V.Scalar: FloatingPoint { a - n * (2 * dot(a, n)) }
public func refract<V: SIMD>(_ a: V, n: V, eta: V.Scalar) -> V where V.Scalar: FloatingPoint { let d = dot(a, n), k = 1 - eta * eta * (1 - d * d); return k < 0 ? V() : a * eta - n * (eta * d + k.squareRoot()) }
public func mix<V: SIMD>(_ a: V, _ b: V, t: V) -> V where V.Scalar: FloatingPoint { a + (b - a) * t }
public func mix<V: SIMD>(_ a: V, _ b: V, t: V.Scalar) -> V where V.Scalar: FloatingPoint { a + (b - a) * t }
public func clamp<V: SIMD>(_ a: V, min low: V, max high: V) -> V where V.Scalar: FloatingPoint { a.clamped(lowerBound: low, upperBound: high) }
public func clamp<V: SIMD>(_ a: V, min low: V.Scalar, max high: V.Scalar) -> V where V.Scalar: FloatingPoint { a.clamped(lowerBound: V(repeating: low), upperBound: V(repeating: high)) }
public func step<V: SIMD>(_ a: V, edge: V) -> V where V.Scalar: FloatingPoint { V(repeating: 1).replacing(with: 0, where: a .< edge) }
public func smoothstep<V: SIMD>(_ a: V, edge0: V, edge1: V) -> V where V.Scalar: FloatingPoint { let t = ((a - edge0) / (edge1 - edge0)).clamped(lowerBound: V(repeating: 0), upperBound: V(repeating: 1)); return t * t * (V(repeating: 3) - t * 2) }
public func sign<V: SIMD>(_ a: V) -> V where V.Scalar: FloatingPoint { V(repeating: 0).replacing(with: 1, where: a .> 0).replacing(with: -1, where: a .< 0) }
public func fract<V: SIMD>(_ a: V) -> V where V.Scalar: FloatingPoint { a - a.rounded(.down) }
public func recip<V: SIMD>(_ a: V) -> V where V.Scalar: FloatingPoint { V(repeating: 1) / a }
public func abs<V: SIMD>(_ a: V) -> V where V.Scalar: FloatingPoint { a.replacing(with: V(repeating: 0) - a, where: a .< 0) }
public func min<V: SIMD>(_ a: V, _ b: V) -> V where V.Scalar: FloatingPoint { pointwiseMin(a, b) }
public func max<V: SIMD>(_ a: V, _ b: V) -> V where V.Scalar: FloatingPoint { pointwiseMax(a, b) }
public func floor<V: SIMD>(_ a: V) -> V where V.Scalar: FloatingPoint { a.rounded(.down) }
public func ceil<V: SIMD>(_ a: V) -> V where V.Scalar: FloatingPoint { a.rounded(.up) }
public func trunc<V: SIMD>(_ a: V) -> V where V.Scalar: FloatingPoint { a.rounded(.towardZero) }
public func reduce_add<V: SIMD>(_ a: V) -> V.Scalar where V.Scalar: FloatingPoint { a.sum() }
public func reduce_min<V: SIMD>(_ a: V) -> V.Scalar where V.Scalar: FloatingPoint { a.min() }
public func reduce_max<V: SIMD>(_ a: V) -> V.Scalar where V.Scalar: FloatingPoint { a.max() }
public func cross<T: FloatingPoint & SIMDScalar>(_ a: SIMD3<T>, _ b: SIMD3<T>) -> SIMD3<T> { SIMD3(a.y * b.z - a.z * b.y, a.z * b.x - a.x * b.z, a.x * b.y - a.y * b.x) }
public func cross<T: FloatingPoint & SIMDScalar>(_ a: SIMD2<T>, _ b: SIMD2<T>) -> SIMD3<T> { SIMD3(0, 0, a.x * b.y - a.y * b.x) }

// The same by C's names
public func simd_dot<V: SIMD>(_ a: V, _ b: V) -> V.Scalar where V.Scalar: FloatingPoint { dot(a, b) }
public func simd_length<V: SIMD>(_ a: V) -> V.Scalar where V.Scalar: FloatingPoint { length(a) }
public func simd_length_squared<V: SIMD>(_ a: V) -> V.Scalar where V.Scalar: FloatingPoint { length_squared(a) }
public func simd_distance<V: SIMD>(_ a: V, _ b: V) -> V.Scalar where V.Scalar: FloatingPoint { distance(a, b) }
public func simd_distance_squared<V: SIMD>(_ a: V, _ b: V) -> V.Scalar where V.Scalar: FloatingPoint { distance_squared(a, b) }
public func simd_normalize<V: SIMD>(_ a: V) -> V where V.Scalar: FloatingPoint { normalize(a) }
public func simd_fast_normalize<V: SIMD>(_ a: V) -> V where V.Scalar: FloatingPoint { normalize(a) }
public func simd_project<V: SIMD>(_ a: V, _ b: V) -> V where V.Scalar: FloatingPoint { project(a, b) }
public func simd_reflect<V: SIMD>(_ a: V, _ n: V) -> V where V.Scalar: FloatingPoint { reflect(a, n: n) }
public func simd_mix<V: SIMD>(_ a: V, _ b: V, _ t: V) -> V where V.Scalar: FloatingPoint { mix(a, b, t: t) }
public func simd_clamp<V: SIMD>(_ a: V, _ low: V, _ high: V) -> V where V.Scalar: FloatingPoint { clamp(a, min: low, max: high) }
public func simd_smoothstep<V: SIMD>(_ a: V, _ b: V, _ x: V) -> V where V.Scalar: FloatingPoint { smoothstep(x, edge0: a, edge1: b) }
public func simd_abs<V: SIMD>(_ a: V) -> V where V.Scalar: FloatingPoint { abs(a) }
public func simd_min<V: SIMD>(_ a: V, _ b: V) -> V where V.Scalar: FloatingPoint { pointwiseMin(a, b) }
public func simd_max<V: SIMD>(_ a: V, _ b: V) -> V where V.Scalar: FloatingPoint { pointwiseMax(a, b) }
public func simd_sign<V: SIMD>(_ a: V) -> V where V.Scalar: FloatingPoint { sign(a) }
public func simd_fract<V: SIMD>(_ a: V) -> V where V.Scalar: FloatingPoint { fract(a) }
public func simd_reduce_add<V: SIMD>(_ a: V) -> V.Scalar where V.Scalar: FloatingPoint { a.sum() }
public func simd_reduce_min<V: SIMD>(_ a: V) -> V.Scalar where V.Scalar: FloatingPoint { a.min() }
public func simd_reduce_max<V: SIMD>(_ a: V) -> V.Scalar where V.Scalar: FloatingPoint { a.max() }
public func simd_cross<T: FloatingPoint & SIMDScalar>(_ a: SIMD3<T>, _ b: SIMD3<T>) -> SIMD3<T> { cross(a, b) }
public func simd_cross<T: FloatingPoint & SIMDScalar>(_ a: SIMD2<T>, _ b: SIMD2<T>) -> SIMD3<T> { cross(a, b) }
public func simd_mix(_ a: Float, _ b: Float, _ t: Float) -> Float { a + (b - a) * t }
public func simd_mix(_ a: Double, _ b: Double, _ t: Double) -> Double { a + (b - a) * t }
public func simd_clamp(_ a: Float, _ low: Float, _ high: Float) -> Float { Swift.min(high, Swift.max(low, a)) }
public func simd_clamp(_ a: Double, _ low: Double, _ high: Double) -> Double { Swift.min(high, Swift.max(low, a)) }
public func simd_smoothstep(_ a: Float, _ b: Float, _ x: Float) -> Float { let t = simd_clamp((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t) }
public func simd_smoothstep(_ a: Double, _ b: Double, _ x: Double) -> Double { let t = simd_clamp((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t) }

// MARK: Matrices

/// What all that are as wide as high can do, whatever they are made of.
public protocol _Matrix: Equatable, CustomDebugStringConvertible, Sendable {
    associatedtype Column: SIMD where Column.Scalar: FloatingPoint
    static var _name: String { get }
    init()
    subscript(_ column: Int) -> Column { get set }
}
extension _Matrix {
    static var n: Int { Column.scalarCount }
    static func make(_ f: (Int) -> Column) -> Self { var m = Self(); for i in 0..<n { m[i] = f(i) }; return m }
    public init(_ k: Column.Scalar) { self.init(diagonal: Column(repeating: k)) }
    public init(diagonal d: Column) { self = Self.make { i in var c = Column(); c[i] = d[i]; return c } }
    public init(_ columns: [Column]) { precondition(columns.count == Self.n, "Requires array of \(Self.n) columns"); self = Self.make { columns[$0] } }
    public init(rows: [Column]) { self = Self(rows).transpose }
    public subscript(_ column: Int, _ row: Int) -> Column.Scalar { get { self[column][row] } set { var c = self[column]; c[row] = newValue; self[column] = c } }
    public var transpose: Self { Self.make { i in var c = Column(); for j in 0..<Self.n { c[j] = self[j][i] }; return c } }
    /// By elimination with the largest first
    private func solved() -> (own: Self, all: Column.Scalar) {
        var a = self, b = Self(1), d: Column.Scalar = 1
        for i in 0..<Self.n {
            let p = (i..<Self.n).max { Swift.abs(a[$0, i]) < Swift.abs(a[$1, i]) }!
            if a[p, i] == 0 { return (Self.make { _ in Column(repeating: .nan) }, 0) }
            if p != i { (a[p], a[i], b[p], b[i], d) = (a[i], a[p], b[i], b[p], -d) }
            let k = a[i, i]
            d *= k; a[i] = a[i] / k; b[i] = b[i] / k
            for j in 0..<Self.n where j != i { let f = a[j, i]; if f != 0 { a[j] = a[j] - a[i] * f; b[j] = b[j] - b[i] * f } }
        }
        return (b, d)
    }
    public var inverse: Self { solved().own }
    public var determinant: Column.Scalar { solved().all }
    public static func + (a: Self, b: Self) -> Self { make { a[$0] + b[$0] } }
    public static func - (a: Self, b: Self) -> Self { make { a[$0] - b[$0] } }
    public static prefix func - (a: Self) -> Self { make { Column() - a[$0] } }
    public static func * (k: Column.Scalar, a: Self) -> Self { make { a[$0] * k } }
    public static func * (a: Self, k: Column.Scalar) -> Self { make { a[$0] * k } }
    public static func * (a: Self, v: Column) -> Column { var r = Column(); for i in 0..<n { r = r + a[i] * v[i] }; return r }
    public static func * (v: Column, a: Self) -> Column { var r = Column(); for i in 0..<n { r[i] = (a[i] * v).sum() }; return r }
    public static func * (a: Self, b: Self) -> Self { make { a * b[$0] } }
    public static func += (a: inout Self, b: Self) { a = a + b }
    public static func -= (a: inout Self, b: Self) { a = a - b }
    public static func *= (a: inout Self, b: Self) { a = a * b }
    public static func *= (a: inout Self, k: Column.Scalar) { a = a * k }
    public static func == (a: Self, b: Self) -> Bool { (0..<n).allSatisfy { a[$0] == b[$0] } }
    public var debugDescription: String { "\(Self._name)([" + (0..<Self.n).map { i in "[" + (0..<Self.n).map { "\(self[i, $0])" }.joined(separator: ", ") + "]" }.joined(separator: ", ") + "])" }
}
public func simd_mul<M: _Matrix>(_ a: M, _ b: M) -> M { a * b }
public func simd_mul<M: _Matrix>(_ a: M, _ v: M.Column) -> M.Column { a * v }
public func simd_mul<M: _Matrix>(_ v: M.Column, _ a: M) -> M.Column { v * a }
public func simd_mul<M: _Matrix>(_ k: M.Column.Scalar, _ a: M) -> M { k * a }
public func simd_add<M: _Matrix>(_ a: M, _ b: M) -> M { a + b }
public func simd_sub<M: _Matrix>(_ a: M, _ b: M) -> M { a - b }
public func simd_inverse<M: _Matrix>(_ a: M) -> M { a.inverse }
public func simd_transpose<M: _Matrix>(_ a: M) -> M { a.transpose }
public func simd_determinant<M: _Matrix>(_ a: M) -> M.Column.Scalar { a.determinant }
public func simd_equal<M: _Matrix>(_ a: M, _ b: M) -> Bool { a == b }
public func simd_almost_equal_elements<M: _Matrix>(_ a: M, _ b: M, _ far: M.Column.Scalar) -> Bool { (0..<M.n).allSatisfy { (a[$0] - b[$0]).max() <= far && (a[$0] - b[$0]).min() >= -far } }
public func matrix_multiply<M: _Matrix>(_ a: M, _ b: M) -> M { a * b }
public func matrix_multiply<M: _Matrix>(_ a: M, _ v: M.Column) -> M.Column { a * v }
public func matrix_invert<M: _Matrix>(_ a: M) -> M { a.inverse }
public func matrix_transpose<M: _Matrix>(_ a: M) -> M { a.transpose }
public func matrix_determinant<M: _Matrix>(_ a: M) -> M.Column.Scalar { a.determinant }

public struct simd_float2x2: _Matrix {
    public static var _name: String { "simd_float2x2" }
    public var columns: (SIMD2<Float>, SIMD2<Float>)
    public init() { columns = (SIMD2<Float>(), SIMD2<Float>()) }
    public init(_ c0: SIMD2<Float>, _ c1: SIMD2<Float>) { columns = (c0, c1) }
    public init(columns c: (SIMD2<Float>, SIMD2<Float>)) { columns = c }
    public subscript(_ i: Int) -> SIMD2<Float> { get { switch i { case 0: columns.0; default: columns.1 } } set { switch i { case 0: columns.0 = newValue; default: columns.1 = newValue } } }
}
public typealias float2x2 = simd_float2x2; public typealias matrix_float2x2 = simd_float2x2
public func simd_matrix(_ c0: SIMD2<Float>, _ c1: SIMD2<Float>) -> simd_float2x2 { simd_float2x2(c0, c1) }
public let matrix_identity_float2x2 = simd_float2x2(1)
public struct simd_float3x3: _Matrix {
    public static var _name: String { "simd_float3x3" }
    public var columns: (SIMD3<Float>, SIMD3<Float>, SIMD3<Float>)
    public init() { columns = (SIMD3<Float>(), SIMD3<Float>(), SIMD3<Float>()) }
    public init(_ c0: SIMD3<Float>, _ c1: SIMD3<Float>, _ c2: SIMD3<Float>) { columns = (c0, c1, c2) }
    public init(columns c: (SIMD3<Float>, SIMD3<Float>, SIMD3<Float>)) { columns = c }
    public subscript(_ i: Int) -> SIMD3<Float> { get { switch i { case 0: columns.0; case 1: columns.1; default: columns.2 } } set { switch i { case 0: columns.0 = newValue; case 1: columns.1 = newValue; default: columns.2 = newValue } } }
}
public typealias float3x3 = simd_float3x3; public typealias matrix_float3x3 = simd_float3x3
public func simd_matrix(_ c0: SIMD3<Float>, _ c1: SIMD3<Float>, _ c2: SIMD3<Float>) -> simd_float3x3 { simd_float3x3(c0, c1, c2) }
public let matrix_identity_float3x3 = simd_float3x3(1)
public struct simd_float4x4: _Matrix {
    public static var _name: String { "simd_float4x4" }
    public var columns: (SIMD4<Float>, SIMD4<Float>, SIMD4<Float>, SIMD4<Float>)
    public init() { columns = (SIMD4<Float>(), SIMD4<Float>(), SIMD4<Float>(), SIMD4<Float>()) }
    public init(_ c0: SIMD4<Float>, _ c1: SIMD4<Float>, _ c2: SIMD4<Float>, _ c3: SIMD4<Float>) { columns = (c0, c1, c2, c3) }
    public init(columns c: (SIMD4<Float>, SIMD4<Float>, SIMD4<Float>, SIMD4<Float>)) { columns = c }
    public subscript(_ i: Int) -> SIMD4<Float> { get { switch i { case 0: columns.0; case 1: columns.1; case 2: columns.2; default: columns.3 } } set { switch i { case 0: columns.0 = newValue; case 1: columns.1 = newValue; case 2: columns.2 = newValue; default: columns.3 = newValue } } }
}
public typealias float4x4 = simd_float4x4; public typealias matrix_float4x4 = simd_float4x4
public func simd_matrix(_ c0: SIMD4<Float>, _ c1: SIMD4<Float>, _ c2: SIMD4<Float>, _ c3: SIMD4<Float>) -> simd_float4x4 { simd_float4x4(c0, c1, c2, c3) }
public let matrix_identity_float4x4 = simd_float4x4(1)
public typealias float2 = SIMD2<Float>; public typealias float3 = SIMD3<Float>; public typealias float4 = SIMD4<Float>
public struct simd_double2x2: _Matrix {
    public static var _name: String { "simd_double2x2" }
    public var columns: (SIMD2<Double>, SIMD2<Double>)
    public init() { columns = (SIMD2<Double>(), SIMD2<Double>()) }
    public init(_ c0: SIMD2<Double>, _ c1: SIMD2<Double>) { columns = (c0, c1) }
    public init(columns c: (SIMD2<Double>, SIMD2<Double>)) { columns = c }
    public subscript(_ i: Int) -> SIMD2<Double> { get { switch i { case 0: columns.0; default: columns.1 } } set { switch i { case 0: columns.0 = newValue; default: columns.1 = newValue } } }
}
public typealias double2x2 = simd_double2x2; public typealias matrix_double2x2 = simd_double2x2
public func simd_matrix(_ c0: SIMD2<Double>, _ c1: SIMD2<Double>) -> simd_double2x2 { simd_double2x2(c0, c1) }
public let matrix_identity_double2x2 = simd_double2x2(1)
public struct simd_double3x3: _Matrix {
    public static var _name: String { "simd_double3x3" }
    public var columns: (SIMD3<Double>, SIMD3<Double>, SIMD3<Double>)
    public init() { columns = (SIMD3<Double>(), SIMD3<Double>(), SIMD3<Double>()) }
    public init(_ c0: SIMD3<Double>, _ c1: SIMD3<Double>, _ c2: SIMD3<Double>) { columns = (c0, c1, c2) }
    public init(columns c: (SIMD3<Double>, SIMD3<Double>, SIMD3<Double>)) { columns = c }
    public subscript(_ i: Int) -> SIMD3<Double> { get { switch i { case 0: columns.0; case 1: columns.1; default: columns.2 } } set { switch i { case 0: columns.0 = newValue; case 1: columns.1 = newValue; default: columns.2 = newValue } } }
}
public typealias double3x3 = simd_double3x3; public typealias matrix_double3x3 = simd_double3x3
public func simd_matrix(_ c0: SIMD3<Double>, _ c1: SIMD3<Double>, _ c2: SIMD3<Double>) -> simd_double3x3 { simd_double3x3(c0, c1, c2) }
public let matrix_identity_double3x3 = simd_double3x3(1)
public struct simd_double4x4: _Matrix {
    public static var _name: String { "simd_double4x4" }
    public var columns: (SIMD4<Double>, SIMD4<Double>, SIMD4<Double>, SIMD4<Double>)
    public init() { columns = (SIMD4<Double>(), SIMD4<Double>(), SIMD4<Double>(), SIMD4<Double>()) }
    public init(_ c0: SIMD4<Double>, _ c1: SIMD4<Double>, _ c2: SIMD4<Double>, _ c3: SIMD4<Double>) { columns = (c0, c1, c2, c3) }
    public init(columns c: (SIMD4<Double>, SIMD4<Double>, SIMD4<Double>, SIMD4<Double>)) { columns = c }
    public subscript(_ i: Int) -> SIMD4<Double> { get { switch i { case 0: columns.0; case 1: columns.1; case 2: columns.2; default: columns.3 } } set { switch i { case 0: columns.0 = newValue; case 1: columns.1 = newValue; case 2: columns.2 = newValue; default: columns.3 = newValue } } }
}
public typealias double4x4 = simd_double4x4; public typealias matrix_double4x4 = simd_double4x4
public func simd_matrix(_ c0: SIMD4<Double>, _ c1: SIMD4<Double>, _ c2: SIMD4<Double>, _ c3: SIMD4<Double>) -> simd_double4x4 { simd_double4x4(c0, c1, c2, c3) }
public let matrix_identity_double4x4 = simd_double4x4(1)
public typealias double2 = SIMD2<Double>; public typealias double3 = SIMD3<Double>; public typealias double4 = SIMD4<Double>

// MARK: Turns

public struct simd_quatf: Equatable, CustomDebugStringConvertible, Sendable {
    /// i, j, k and the real part
    public var vector: SIMD4<Float>
    public init() { vector = SIMD4<Float>() }
    public init(vector v: SIMD4<Float>) { vector = v }
    public init(_ v: SIMD4<Float>) { vector = v }
    public init(ix: Float, iy: Float, iz: Float, r: Float) { vector = SIMD4<Float>(ix, iy, iz, r) }
    public init(real r: Float, imag i: SIMD3<Float>) { vector = SIMD4<Float>(i.x, i.y, i.z, r) }
    public init(angle a: Float, axis x: SIMD3<Float>) { self.init(real: cos(a / 2), imag: x * sin(a / 2)) }
    /// The shortest turn of one direction to the other
    public init(from a: SIMD3<Float>, to b: SIMD3<Float>) {
        let d = dot(a, b)
        if d > -1 + .ulpOfOne * 4 { let h = normalize(a + b); self.init(real: dot(a, h), imag: cross(a, h)); return }
        let other = Swift.abs(a.x) < 0.6 ? SIMD3<Float>(1, 0, 0) : SIMD3<Float>(0, 1, 0)
        self.init(real: 0, imag: normalize(cross(a, other)))
    }
    public init(_ m: simd_float3x3) {
        let (x, y, z) = m.columns, sum = x.x + y.y + z.z
        if sum >= 0 { let r = 2 * (sum + 1).squareRoot(); self.init(ix: (y.z - z.y) / r, iy: (z.x - x.z) / r, iz: (x.y - y.x) / r, r: r / 4) }
        else if x.x >= y.y, x.x >= z.z { let r = 2 * (1 - y.y - z.z + x.x).squareRoot(); self.init(ix: r / 4, iy: (x.y + y.x) / r, iz: (z.x + x.z) / r, r: (y.z - z.y) / r) }
        else if y.y >= z.z { let r = 2 * (1 - x.x - z.z + y.y).squareRoot(); self.init(ix: (x.y + y.x) / r, iy: r / 4, iz: (y.z + z.y) / r, r: (z.x - x.z) / r) }
        else { let r = 2 * (1 - x.x - y.y + z.z).squareRoot(); self.init(ix: (z.x + x.z) / r, iy: (y.z + z.y) / r, iz: r / 4, r: (x.y - y.x) / r) }
    }
    public init(_ m: simd_float4x4) { let c = m.columns; self.init(simd_float3x3(SIMD3<Float>(c.0.x, c.0.y, c.0.z), SIMD3<Float>(c.1.x, c.1.y, c.1.z), SIMD3<Float>(c.2.x, c.2.y, c.2.z))) }
    public var real: Float { get { vector.w } set { vector.w = newValue } }
    public var imag: SIMD3<Float> { get { SIMD3<Float>(vector.x, vector.y, vector.z) } set { vector = SIMD4<Float>(newValue.x, newValue.y, newValue.z, vector.w) } }
    public var angle: Float { 2 * atan2(simd_length(imag), real) }
    public var axis: SIMD3<Float> { simd_normalize(imag) }
    public var length: Float { simd_length(vector) }
    public var conjugate: Self { Self(real: real, imag: -imag) }
    public var inverse: Self { Self(conjugate.vector / simd_length_squared(vector)) }
    public var normalized: Self { Self(simd_normalize(vector)) }
    public func act(_ v: SIMD3<Float>) -> SIMD3<Float> { let t = 2 * cross(imag, v); return v + real * t + cross(imag, t) }
    public static func * (p: Self, q: Self) -> Self { Self(real: p.real * q.real - dot(p.imag, q.imag), imag: p.real * q.imag + q.real * p.imag + cross(p.imag, q.imag)) }
    public static func * (q: Self, k: Float) -> Self { Self(q.vector * k) }
    public static func * (k: Float, q: Self) -> Self { Self(q.vector * k) }
    public static func / (p: Self, q: Self) -> Self { p * q.inverse }
    public static func + (p: Self, q: Self) -> Self { Self(p.vector + q.vector) }
    public static func - (p: Self, q: Self) -> Self { Self(p.vector - q.vector) }
    public static prefix func - (q: Self) -> Self { Self(-q.vector) }
    public static func *= (p: inout Self, q: Self) { p = p * q }
    public var debugDescription: String { "simd_quatf(real: \(real), imag: \(imag))" }
    fileprivate static func between(_ p: Self, _ q: Self, _ t: Float) -> Self {
        let a = 2 * atan2(simd_length(p.vector - q.vector), simd_length(p.vector + q.vector))
        func part(_ x: Float) -> Float { x == 0 ? 1 : sin(x) / x }
        let k = 1 / part(a)
        return Self(simd_normalize(p.vector * (k * part((1 - t) * a) * (1 - t)) + q.vector * (k * part(t * a) * t)))
    }
}
extension simd_float3x3 {
    public init(_ q: simd_quatf) {
        let v = q.vector
        self.init(SIMD3<Float>(1 - 2 * (v.y * v.y + v.z * v.z), 2 * (v.x * v.y + v.z * v.w), 2 * (v.x * v.z - v.y * v.w)),
                  SIMD3<Float>(2 * (v.x * v.y - v.z * v.w), 1 - 2 * (v.z * v.z + v.x * v.x), 2 * (v.y * v.z + v.x * v.w)),
                  SIMD3<Float>(2 * (v.z * v.x + v.y * v.w), 2 * (v.y * v.z - v.x * v.w), 1 - 2 * (v.y * v.y + v.x * v.x)))
    }
}
extension simd_float4x4 { public init(_ q: simd_quatf) { let m = simd_float3x3(q).columns; self.init(SIMD4<Float>(m.0, 0), SIMD4<Float>(m.1, 0), SIMD4<Float>(m.2, 0), SIMD4<Float>(0, 0, 0, 1)) } }
public func simd_quaternion(_ x: Float, _ y: Float, _ z: Float, _ r: Float) -> simd_quatf { simd_quatf(ix: x, iy: y, iz: z, r: r) }
public func simd_quaternion(_ v: SIMD4<Float>) -> simd_quatf { simd_quatf(v) }
public func simd_quaternion(_ angle: Float, _ axis: SIMD3<Float>) -> simd_quatf { simd_quatf(angle: angle, axis: axis) }
public func simd_quaternion(_ from: SIMD3<Float>, _ to: SIMD3<Float>) -> simd_quatf { simd_quatf(from: from, to: to) }
public func simd_quaternion(_ m: simd_float3x3) -> simd_quatf { simd_quatf(m) }
public func simd_quaternion(_ m: simd_float4x4) -> simd_quatf { simd_quatf(m) }
public func simd_mul(_ p: simd_quatf, _ q: simd_quatf) -> simd_quatf { p * q }
public func simd_act(_ q: simd_quatf, _ v: SIMD3<Float>) -> SIMD3<Float> { q.act(v) }
public func simd_normalize(_ q: simd_quatf) -> simd_quatf { q.normalized }
public func simd_inverse(_ q: simd_quatf) -> simd_quatf { q.inverse }
public func simd_conjugate(_ q: simd_quatf) -> simd_quatf { q.conjugate }
public func simd_length(_ q: simd_quatf) -> Float { q.length }
public func simd_dot(_ p: simd_quatf, _ q: simd_quatf) -> Float { simd_dot(p.vector, q.vector) }
public func simd_angle(_ q: simd_quatf) -> Float { q.angle }
public func simd_axis(_ q: simd_quatf) -> SIMD3<Float> { q.axis }
public func simd_matrix3x3(_ q: simd_quatf) -> simd_float3x3 { simd_float3x3(q) }
public func simd_matrix4x4(_ q: simd_quatf) -> simd_float4x4 { simd_float4x4(q) }
/// Along the shorter way between the two
public func simd_slerp(_ p: simd_quatf, _ q: simd_quatf, _ t: Float) -> simd_quatf { simd_quatf.between(p, simd_dot(p, q) >= 0 ? q : -q, t) }
public func simd_slerp_longest(_ p: simd_quatf, _ q: simd_quatf, _ t: Float) -> simd_quatf { simd_quatf.between(p, simd_dot(p, q) >= 0 ? -q : q, t) }
public struct simd_quatd: Equatable, CustomDebugStringConvertible, Sendable {
    /// i, j, k and the real part
    public var vector: SIMD4<Double>
    public init() { vector = SIMD4<Double>() }
    public init(vector v: SIMD4<Double>) { vector = v }
    public init(_ v: SIMD4<Double>) { vector = v }
    public init(ix: Double, iy: Double, iz: Double, r: Double) { vector = SIMD4<Double>(ix, iy, iz, r) }
    public init(real r: Double, imag i: SIMD3<Double>) { vector = SIMD4<Double>(i.x, i.y, i.z, r) }
    public init(angle a: Double, axis x: SIMD3<Double>) { self.init(real: cos(a / 2), imag: x * sin(a / 2)) }
    /// The shortest turn of one direction to the other
    public init(from a: SIMD3<Double>, to b: SIMD3<Double>) {
        let d = dot(a, b)
        if d > -1 + .ulpOfOne * 4 { let h = normalize(a + b); self.init(real: dot(a, h), imag: cross(a, h)); return }
        let other = Swift.abs(a.x) < 0.6 ? SIMD3<Double>(1, 0, 0) : SIMD3<Double>(0, 1, 0)
        self.init(real: 0, imag: normalize(cross(a, other)))
    }
    public init(_ m: simd_double3x3) {
        let (x, y, z) = m.columns, sum = x.x + y.y + z.z
        if sum >= 0 { let r = 2 * (sum + 1).squareRoot(); self.init(ix: (y.z - z.y) / r, iy: (z.x - x.z) / r, iz: (x.y - y.x) / r, r: r / 4) }
        else if x.x >= y.y, x.x >= z.z { let r = 2 * (1 - y.y - z.z + x.x).squareRoot(); self.init(ix: r / 4, iy: (x.y + y.x) / r, iz: (z.x + x.z) / r, r: (y.z - z.y) / r) }
        else if y.y >= z.z { let r = 2 * (1 - x.x - z.z + y.y).squareRoot(); self.init(ix: (x.y + y.x) / r, iy: r / 4, iz: (y.z + z.y) / r, r: (z.x - x.z) / r) }
        else { let r = 2 * (1 - x.x - y.y + z.z).squareRoot(); self.init(ix: (z.x + x.z) / r, iy: (y.z + z.y) / r, iz: r / 4, r: (x.y - y.x) / r) }
    }
    public init(_ m: simd_double4x4) { let c = m.columns; self.init(simd_double3x3(SIMD3<Double>(c.0.x, c.0.y, c.0.z), SIMD3<Double>(c.1.x, c.1.y, c.1.z), SIMD3<Double>(c.2.x, c.2.y, c.2.z))) }
    public var real: Double { get { vector.w } set { vector.w = newValue } }
    public var imag: SIMD3<Double> { get { SIMD3<Double>(vector.x, vector.y, vector.z) } set { vector = SIMD4<Double>(newValue.x, newValue.y, newValue.z, vector.w) } }
    public var angle: Double { 2 * atan2(simd_length(imag), real) }
    public var axis: SIMD3<Double> { simd_normalize(imag) }
    public var length: Double { simd_length(vector) }
    public var conjugate: Self { Self(real: real, imag: -imag) }
    public var inverse: Self { Self(conjugate.vector / simd_length_squared(vector)) }
    public var normalized: Self { Self(simd_normalize(vector)) }
    public func act(_ v: SIMD3<Double>) -> SIMD3<Double> { let t = 2 * cross(imag, v); return v + real * t + cross(imag, t) }
    public static func * (p: Self, q: Self) -> Self { Self(real: p.real * q.real - dot(p.imag, q.imag), imag: p.real * q.imag + q.real * p.imag + cross(p.imag, q.imag)) }
    public static func * (q: Self, k: Double) -> Self { Self(q.vector * k) }
    public static func * (k: Double, q: Self) -> Self { Self(q.vector * k) }
    public static func / (p: Self, q: Self) -> Self { p * q.inverse }
    public static func + (p: Self, q: Self) -> Self { Self(p.vector + q.vector) }
    public static func - (p: Self, q: Self) -> Self { Self(p.vector - q.vector) }
    public static prefix func - (q: Self) -> Self { Self(-q.vector) }
    public static func *= (p: inout Self, q: Self) { p = p * q }
    public var debugDescription: String { "simd_quatd(real: \(real), imag: \(imag))" }
    fileprivate static func between(_ p: Self, _ q: Self, _ t: Double) -> Self {
        let a = 2 * atan2(simd_length(p.vector - q.vector), simd_length(p.vector + q.vector))
        func part(_ x: Double) -> Double { x == 0 ? 1 : sin(x) / x }
        let k = 1 / part(a)
        return Self(simd_normalize(p.vector * (k * part((1 - t) * a) * (1 - t)) + q.vector * (k * part(t * a) * t)))
    }
}
extension simd_double3x3 {
    public init(_ q: simd_quatd) {
        let v = q.vector
        self.init(SIMD3<Double>(1 - 2 * (v.y * v.y + v.z * v.z), 2 * (v.x * v.y + v.z * v.w), 2 * (v.x * v.z - v.y * v.w)),
                  SIMD3<Double>(2 * (v.x * v.y - v.z * v.w), 1 - 2 * (v.z * v.z + v.x * v.x), 2 * (v.y * v.z + v.x * v.w)),
                  SIMD3<Double>(2 * (v.z * v.x + v.y * v.w), 2 * (v.y * v.z - v.x * v.w), 1 - 2 * (v.y * v.y + v.x * v.x)))
    }
}
extension simd_double4x4 { public init(_ q: simd_quatd) { let m = simd_double3x3(q).columns; self.init(SIMD4<Double>(m.0, 0), SIMD4<Double>(m.1, 0), SIMD4<Double>(m.2, 0), SIMD4<Double>(0, 0, 0, 1)) } }
public func simd_quaternion(_ x: Double, _ y: Double, _ z: Double, _ r: Double) -> simd_quatd { simd_quatd(ix: x, iy: y, iz: z, r: r) }
public func simd_quaternion(_ v: SIMD4<Double>) -> simd_quatd { simd_quatd(v) }
public func simd_quaternion(_ angle: Double, _ axis: SIMD3<Double>) -> simd_quatd { simd_quatd(angle: angle, axis: axis) }
public func simd_quaternion(_ from: SIMD3<Double>, _ to: SIMD3<Double>) -> simd_quatd { simd_quatd(from: from, to: to) }
public func simd_quaternion(_ m: simd_double3x3) -> simd_quatd { simd_quatd(m) }
public func simd_quaternion(_ m: simd_double4x4) -> simd_quatd { simd_quatd(m) }
public func simd_mul(_ p: simd_quatd, _ q: simd_quatd) -> simd_quatd { p * q }
public func simd_act(_ q: simd_quatd, _ v: SIMD3<Double>) -> SIMD3<Double> { q.act(v) }
public func simd_normalize(_ q: simd_quatd) -> simd_quatd { q.normalized }
public func simd_inverse(_ q: simd_quatd) -> simd_quatd { q.inverse }
public func simd_conjugate(_ q: simd_quatd) -> simd_quatd { q.conjugate }
public func simd_length(_ q: simd_quatd) -> Double { q.length }
public func simd_dot(_ p: simd_quatd, _ q: simd_quatd) -> Double { simd_dot(p.vector, q.vector) }
public func simd_angle(_ q: simd_quatd) -> Double { q.angle }
public func simd_axis(_ q: simd_quatd) -> SIMD3<Double> { q.axis }
public func simd_matrix3x3(_ q: simd_quatd) -> simd_double3x3 { simd_double3x3(q) }
public func simd_matrix4x4(_ q: simd_quatd) -> simd_double4x4 { simd_double4x4(q) }
/// Along the shorter way between the two
public func simd_slerp(_ p: simd_quatd, _ q: simd_quatd, _ t: Double) -> simd_quatd { simd_quatd.between(p, simd_dot(p, q) >= 0 ? q : -q, t) }
public func simd_slerp_longest(_ p: simd_quatd, _ q: simd_quatd, _ t: Double) -> simd_quatd { simd_quatd.between(p, simd_dot(p, q) >= 0 ? -q : q, t) }
