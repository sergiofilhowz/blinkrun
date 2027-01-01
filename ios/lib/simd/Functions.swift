// What `simd` says of vectors of any size: the names of C's headers (`simd_dot`) and those of Swift (`dot`). Each is written for all sizes at once;
// what comes out is what the processor of an iPhone makes, to the last bit, which is why a product and a sum are one step here and two there.
import Darwin

/// Float, Double and Float16
public protocol _SIMDReal: BinaryFloatingPoint, SIMDScalar, LosslessStringConvertible, Codable {
    /// One over it and over its root, as the processor estimates them and how far its steps then bring them
    var _recip: Self { get }
    var _rsqrt: Self { get }
    var _fastRecip: Self { get }
    var _fastRsqrt: Self { get }
    /// The last one before 1
    static var _belowOne: Self { get }
    static func _sincos(_ x: Self) -> (Self, Self)
    static func _atan2(_ y: Self, _ x: Self) -> Self
}

// MARK: Estimates

// ARM says to the bit what these two instructions give: eight bits of the answer, from eight of the number.
private func estimatedRecip(_ bits: Int) -> Int { let a = (256 + bits) * 2 + 1; return ((1 << 19) / a + 1) / 2 & 255 }
private func estimatedRsqrt(_ bits: Int, odd: Bool) -> Int {
    // 0.25 ..< 0.5 in 512ths, or 0.5 ..< 1 in 256ths
    let a = odd ? (128 + bits / 2) * 2 + 1 : (256 + bits) / 2 * 4 + 2
    var b = Int((268435456.0 / Double(a)).squareRoot()) - 1
    while a * (b + 1) * (b + 1) < 1 << 28 { b += 1 }
    return (b + 1) / 2 & 255
}
private let recips: [UInt8] = (0..<256).map { UInt8(estimatedRecip($0)) }
private let rsqrts: [UInt8] = (0..<512).map { UInt8(estimatedRsqrt($0 & 255, odd: $0 < 256)) }

extension Float: _SIMDReal {
    private var recipStart: Float {
        let b = bitPattern, e = Int(b >> 23 & 255), sign = b & 0x8000_0000
        if e == 0 || e >= 253 { return Float(estimating: 1 / Double(self), or: self) }
        return Float(bitPattern: sign | UInt32(253 - e) << 23 | UInt32(recips[Int(b >> 15 & 255)]) << 15)
    }
    /// What lies at the ends of the numbers goes the long way.
    private init(estimating v: Double, or x: Float) { self = x.isNaN ? .nan : Float(v) }
    private var rsqrtStart: Float {
        let b = bitPattern, e = Int(b >> 23 & 255)
        if b >> 31 == 1 || e == 0 || e == 255 { return self == 0 ? 1 / self : isInfinite && self > 0 ? 0 : self < 0 || isNaN ? .nan : Float(1 / Double(self).squareRoot()) }
        return Float(bitPattern: UInt32((380 - e) / 2) << 23 | UInt32(rsqrts[Int(b >> 15 & 255) + (e & 1 == 1 ? 0 : 256)]) << 15)
    }
    public var _fastRecip: Float { let r = recipStart; return self == 0 || isInfinite ? r : r * Float(2).addingProduct(-self, r) }
    public var _recip: Float { let r = _fastRecip; return self == 0 || isInfinite ? r : r * Float(2).addingProduct(-self, r) }
    public var _fastRsqrt: Float { let r = rsqrtStart; return self == 0 || isInfinite ? r : r * (Float(3).addingProduct(-self, r * r) / 2) }
    public var _rsqrt: Float { let r = _fastRsqrt; return self == 0 || isInfinite ? r : r * (Float(3).addingProduct(-self, r * r) / 2) }
    public static var _belowOne: Float { 0x1.fffffep-1 }
    public static func _sincos(_ x: Float) -> (Float, Float) { (sin(x), cos(x)) }
    public static func _atan2(_ y: Float, _ x: Float) -> Float { atan2(y, x) }
}
extension Double: _SIMDReal {
    private var recipStart: Double {
        let b = bitPattern, e = Int(b >> 52 & 2047)
        if e == 0 || e >= 2045 { return 1 / self }
        return Double(bitPattern: b & 1 << 63 | UInt64(2045 - e) << 52 | UInt64(recips[Int(b >> 44 & 255)]) << 44)
    }
    private var rsqrtStart: Double {
        let b = bitPattern, e = Int(b >> 52 & 2047)
        if b >> 63 == 1 || e == 0 || e == 2047 { return self == 0 ? 1 / self : isInfinite && self > 0 ? 0 : 1 / squareRoot() }
        return Double(bitPattern: UInt64((3068 - e) / 2) << 52 | UInt64(rsqrts[Int(b >> 44 & 255) + (e & 1 == 1 ? 0 : 256)]) << 44)
    }
    public var _fastRecip: Double { var r = recipStart; if self == 0 || isInfinite { return r }; for _ in 0..<2 { r *= 2.0.addingProduct(-self, r) }; return r }
    public var _recip: Double { let r = _fastRecip; return self == 0 || isInfinite ? r : r * 2.0.addingProduct(-self, r) }
    public var _fastRsqrt: Double { var r = rsqrtStart; if self == 0 || isInfinite { return r }; for _ in 0..<2 { r *= 3.0.addingProduct(-self, r * r) / 2 }; return r }
    public var _rsqrt: Double { let r = _fastRsqrt; return self == 0 || isInfinite ? r : r * (3.0.addingProduct(-self, r * r) / 2) }
    public static var _belowOne: Double { 0x1.fffffffffffffp-1 }
    public static func _sincos(_ x: Double) -> (Double, Double) { (sin(x), cos(x)) }
    public static func _atan2(_ y: Double, _ x: Double) -> Double { atan2(y, x) }
}
extension Float16: _SIMDReal {
    public var _fastRecip: Float16 { 1 / self }
    public var _recip: Float16 { 1 / self }
    public var _fastRsqrt: Float16 { Float16(1 / Float(self).squareRoot()) }
    public var _rsqrt: Float16 { Float16(1 / Float(self).squareRoot()) }
    public static var _belowOne: Float16 { 0x1.ffcp-1 }
    public static func _sincos(_ x: Float16) -> (Float16, Float16) { (Float16(sin(Float(x))), Float16(cos(Float(x)))) }
    public static func _atan2(_ y: Float16, _ x: Float16) -> Float16 { Float16(atan2(Float(y), Float(x))) }
}

// MARK: Of each number by itself

@inline(__always) public func simd_min<V: SIMD>(_ x: V, _ y: V) -> V where V.Scalar: _SIMDReal { V._zip(x, y) { V.Scalar.minimum($0, $1) } }
@inline(__always) public func simd_max<V: SIMD>(_ x: V, _ y: V) -> V where V.Scalar: _SIMDReal { V._zip(x, y) { V.Scalar.maximum($0, $1) } }
@inline(__always) public func simd_min<V: SIMD>(_ x: V, _ y: V) -> V where V.Scalar: FixedWidthInteger { V._zip(x, y) { $1 < $0 ? $1 : $0 } }
@inline(__always) public func simd_max<V: SIMD>(_ x: V, _ y: V) -> V where V.Scalar: FixedWidthInteger { V._zip(x, y) { $1 > $0 ? $1 : $0 } }
public func simd_min<T: _SIMDReal>(_ x: T, _ y: T) -> T { T.minimum(x, y) }
public func simd_max<T: _SIMDReal>(_ x: T, _ y: T) -> T { T.maximum(x, y) }
public func simd_min<T: FixedWidthInteger>(_ x: T, _ y: T) -> T { Swift.min(x, y) }
public func simd_max<T: FixedWidthInteger>(_ x: T, _ y: T) -> T { Swift.max(x, y) }
@inline(__always) public func min<V: SIMD>(_ x: V, _ y: V) -> V where V.Scalar: _SIMDReal { simd_min(x, y) }
@inline(__always) public func max<V: SIMD>(_ x: V, _ y: V) -> V where V.Scalar: _SIMDReal { simd_max(x, y) }
@inline(__always) public func min<V: SIMD>(_ x: V, _ y: V) -> V where V.Scalar: FixedWidthInteger { simd_min(x, y) }
@inline(__always) public func max<V: SIMD>(_ x: V, _ y: V) -> V where V.Scalar: FixedWidthInteger { simd_max(x, y) }
@inline(__always) public func min<V: SIMD>(_ x: V, _ y: V.Scalar) -> V where V.Scalar: _SIMDReal { simd_min(x, V(repeating: y)) }
@inline(__always) public func max<V: SIMD>(_ x: V, _ y: V.Scalar) -> V where V.Scalar: _SIMDReal { simd_max(x, V(repeating: y)) }
@inline(__always) public func min<V: SIMD>(_ x: V, _ y: V.Scalar) -> V where V.Scalar: FixedWidthInteger { simd_min(x, V(repeating: y)) }
@inline(__always) public func max<V: SIMD>(_ x: V, _ y: V.Scalar) -> V where V.Scalar: FixedWidthInteger { simd_max(x, V(repeating: y)) }
@inline(__always) public func fmin<V: SIMD>(_ x: V, _ y: V) -> V where V.Scalar: _SIMDReal { simd_min(x, y) }
@inline(__always) public func fmax<V: SIMD>(_ x: V, _ y: V) -> V where V.Scalar: _SIMDReal { simd_max(x, y) }

@inline(__always) public func simd_clamp<V: SIMD>(_ x: V, _ min: V, _ max: V) -> V where V.Scalar: _SIMDReal { simd_min(simd_max(x, min), max) }
@inline(__always) public func simd_clamp<V: SIMD>(_ x: V, _ min: V, _ max: V) -> V where V.Scalar: FixedWidthInteger { simd_min(simd_max(x, min), max) }
public func simd_clamp<T: _SIMDReal>(_ x: T, _ min: T, _ max: T) -> T { simd_min(simd_max(x, min), max) }
public func simd_clamp<T: FixedWidthInteger>(_ x: T, _ min: T, _ max: T) -> T { simd_min(simd_max(x, min), max) }
@inline(__always) public func clamp<V: SIMD>(_ x: V, min: V, max: V) -> V where V.Scalar: _SIMDReal { simd_clamp(x, min, max) }
@inline(__always) public func clamp<V: SIMD>(_ x: V, min: V, max: V) -> V where V.Scalar: FixedWidthInteger { simd_clamp(x, min, max) }
@inline(__always) public func clamp<V: SIMD>(_ x: V, min: V.Scalar, max: V.Scalar) -> V where V.Scalar: _SIMDReal { simd_clamp(x, V(repeating: min), V(repeating: max)) }
@inline(__always) public func clamp<V: SIMD>(_ x: V, min: V.Scalar, max: V.Scalar) -> V where V.Scalar: FixedWidthInteger { simd_clamp(x, V(repeating: min), V(repeating: max)) }
@inline(__always) public func simd_saturate<V: SIMD>(_ x: V) -> V where V.Scalar: _SIMDReal { simd_clamp(x, V(), V(repeating: 1)) }
public func simd_saturate<T: _SIMDReal>(_ x: T) -> T { simd_clamp(x, 0, 1) }

@inline(__always) public func simd_abs<V: SIMD>(_ x: V) -> V where V.Scalar: _SIMDReal { V._map(x) { abs($0) } }
@inline(__always) public func simd_abs<V: SIMD>(_ x: V) -> V where V.Scalar: FixedWidthInteger & SignedInteger { V._map(x) { $0 < 0 ? 0 &- $0 : $0 } }
@inline(__always) public func abs<V: SIMD>(_ x: V) -> V where V.Scalar: _SIMDReal { V._map(x) { Swift.abs($0) } }
@inline(__always) public func abs<V: SIMD>(_ x: V) -> V where V.Scalar: FixedWidthInteger & SignedInteger { simd_abs(x) }
@inline(__always) public func fabs<V: SIMD>(_ x: V) -> V where V.Scalar: _SIMDReal { simd_abs(x) }

public func simd_sign<T: _SIMDReal>(_ x: T) -> T { x < 0 ? -1 : x > 0 ? 1 : 0 }
@inline(__always) public func simd_sign<V: SIMD>(_ x: V) -> V where V.Scalar: _SIMDReal { V._map(x) { simd_sign($0) } }
@inline(__always) public func sign<V: SIMD>(_ x: V) -> V where V.Scalar: _SIMDReal { simd_sign(x) }
public func sign<T: _SIMDReal>(_ x: T) -> T { simd_sign(x) }
@inline(__always) public func simd_recip<T: _SIMDReal>(_ x: T) -> T { x._recip }
@inline(__always) public func simd_precise_recip<T: _SIMDReal>(_ x: T) -> T { x._recip }
@inline(__always) public func simd_fast_recip<T: _SIMDReal>(_ x: T) -> T { x._fastRecip }
@inline(__always) public func simd_recip<V: SIMD>(_ x: V) -> V where V.Scalar: _SIMDReal { V._map(x) { $0._recip } }
@inline(__always) public func simd_precise_recip<V: SIMD>(_ x: V) -> V where V.Scalar: _SIMDReal { V._map(x) { $0._recip } }
@inline(__always) public func simd_fast_recip<V: SIMD>(_ x: V) -> V where V.Scalar: _SIMDReal { V._map(x) { $0._fastRecip } }
@inline(__always) public func recip<V: SIMD>(_ x: V) -> V where V.Scalar: _SIMDReal { simd_recip(x) }
public func recip<T: _SIMDReal>(_ x: T) -> T { x._recip }
@inline(__always) public func simd_rsqrt<T: _SIMDReal>(_ x: T) -> T { x._rsqrt }
@inline(__always) public func simd_precise_rsqrt<T: _SIMDReal>(_ x: T) -> T { x._rsqrt }
@inline(__always) public func simd_fast_rsqrt<T: _SIMDReal>(_ x: T) -> T { x._fastRsqrt }
@inline(__always) public func simd_rsqrt<V: SIMD>(_ x: V) -> V where V.Scalar: _SIMDReal { V._map(x) { $0._rsqrt } }
@inline(__always) public func simd_precise_rsqrt<V: SIMD>(_ x: V) -> V where V.Scalar: _SIMDReal { V._map(x) { $0._rsqrt } }
@inline(__always) public func simd_fast_rsqrt<V: SIMD>(_ x: V) -> V where V.Scalar: _SIMDReal { V._map(x) { $0._fastRsqrt } }
@inline(__always) public func rsqrt<V: SIMD>(_ x: V) -> V where V.Scalar: _SIMDReal { simd_rsqrt(x) }
public func rsqrt<T: _SIMDReal>(_ x: T) -> T { x._rsqrt }

@inline(__always) public func ceil<V: SIMD>(_ x: V) -> V where V.Scalar: _SIMDReal { x.rounded(.up) }
@inline(__always) public func floor<V: SIMD>(_ x: V) -> V where V.Scalar: _SIMDReal { x.rounded(.down) }
@inline(__always) public func trunc<V: SIMD>(_ x: V) -> V where V.Scalar: _SIMDReal { x.rounded(.towardZero) }
@inline(__always) public func sqrt<V: SIMD>(_ x: V) -> V where V.Scalar: _SIMDReal { x.squareRoot() }
public func simd_fract<T: _SIMDReal>(_ x: T) -> T { T.minimum(x - x.rounded(.down), T._belowOne) }
@inline(__always) public func simd_fract<V: SIMD>(_ x: V) -> V where V.Scalar: _SIMDReal { V._map(x) { simd_fract($0) } }
@inline(__always) public func fract<V: SIMD>(_ x: V) -> V where V.Scalar: _SIMDReal { simd_fract(x) }
public func fract<T: _SIMDReal>(_ x: T) -> T { simd_fract(x) }

// The edge comes first in C and last in Swift.
public func simd_step<T: _SIMDReal>(_ edge: T, _ x: T) -> T { x < edge ? 0 : 1 }
@inline(__always) public func simd_step<V: SIMD>(_ edge: V, _ x: V) -> V where V.Scalar: _SIMDReal { V._zip(edge, x) { simd_step($0, $1) } }
@inline(__always) public func step<V: SIMD>(_ x: V, edge: V) -> V where V.Scalar: _SIMDReal { simd_step(edge, x) }
public func step<T: _SIMDReal>(_ x: T, edge: T) -> T { simd_step(edge, x) }
public func simd_smoothstep<T: _SIMDReal>(_ edge0: T, _ edge1: T, _ x: T) -> T { let t = simd_saturate((x - edge0) / (edge1 - edge0)); return t * t * T(3).addingProduct(-2, t) }
@inline(__always) public func simd_smoothstep<V: SIMD>(_ edge0: V, _ edge1: V, _ x: V) -> V where V.Scalar: _SIMDReal { V._zip(edge0, edge1, x) { simd_smoothstep($0, $1, $2) } }
@inline(__always) public func smoothstep<V: SIMD>(_ x: V, edge0: V, edge1: V) -> V where V.Scalar: _SIMDReal { simd_smoothstep(edge0, edge1, x) }
public func smoothstep<T: _SIMDReal>(_ x: T, edge0: T, edge1: T) -> T { simd_smoothstep(edge0, edge1, x) }

public func simd_mix<T: _SIMDReal>(_ x: T, _ y: T, _ t: T) -> T { x.addingProduct(t, y - x) }
@inline(__always) public func simd_mix<V: SIMD>(_ x: V, _ y: V, _ t: V) -> V where V.Scalar: _SIMDReal { V._zip(x, y, t) { simd_mix($0, $1, $2) } }
@inline(__always) public func mix<V: SIMD>(_ x: V, _ y: V, t: V) -> V where V.Scalar: _SIMDReal { simd_mix(x, y, t) }
@inline(__always) public func mix<V: SIMD>(_ x: V, _ y: V, t: V.Scalar) -> V where V.Scalar: _SIMDReal { V._zip(x, y) { simd_mix($0, $1, t) } }
public func mix<T: _SIMDReal>(_ x: T, _ y: T, t: T) -> T { simd_mix(x, y, t) }
public func simd_muladd<T: _SIMDReal>(_ x: T, _ y: T, _ z: T) -> T { z.addingProduct(x, y) }
@inline(__always) public func simd_muladd<V: SIMD>(_ x: V, _ y: V, _ z: V) -> V where V.Scalar: _SIMDReal { V._zip(x, y, z) { $2.addingProduct($0, $1) } }
@inline(__always) public func simd_add<V: SIMD>(_ x: V, _ y: V) -> V where V.Scalar: _SIMDReal { x + y }
@inline(__always) public func simd_sub<V: SIMD>(_ x: V, _ y: V) -> V where V.Scalar: _SIMDReal { x - y }

/// The bits of `y` where those of `mask` are set, or `y` where its first bit is
@inline(__always) public func simd_select<V: SIMD>(_ x: V, _ y: V, _ mask: V.MaskStorage) -> V { V._choose(x, y, SIMDMask(mask)) }

// MARK: Of all numbers together

@inline(__always) public func simd_reduce_min<V: SIMD>(_ x: V) -> V.Scalar where V.Scalar: _SIMDReal { x._fold { V.Scalar.minimum($0, $1) } }
@inline(__always) public func simd_reduce_max<V: SIMD>(_ x: V) -> V.Scalar where V.Scalar: _SIMDReal { x._fold { V.Scalar.maximum($0, $1) } }
@inline(__always) public func simd_reduce_min<V: SIMD>(_ x: V) -> V.Scalar where V.Scalar: FixedWidthInteger { x.min() }
@inline(__always) public func simd_reduce_max<V: SIMD>(_ x: V) -> V.Scalar where V.Scalar: FixedWidthInteger { x.max() }
@inline(__always) public func simd_reduce_add<V: SIMD>(_ x: V) -> V.Scalar where V.Scalar: FixedWidthInteger { x.wrappedSum() }
@inline(__always) public func simd_reduce_add<T: _SIMDReal>(_ x: SIMD2<T>) -> T { x.x + x.y }
@inline(__always) public func simd_reduce_add<T: _SIMDReal>(_ x: SIMD3<T>) -> T { x.x + x.y + x.z }
@inline(__always) public func simd_reduce_add<T: _SIMDReal>(_ x: SIMD4<T>) -> T { (x.x + x.y) + (x.z + x.w) }
@inline(__always) public func simd_reduce_add<T: _SIMDReal>(_ x: SIMD8<T>) -> T { simd_reduce_add(x.lowHalf + x.highHalf) }
@inline(__always) public func simd_reduce_add<T: _SIMDReal>(_ x: SIMD16<T>) -> T { simd_reduce_add(x.lowHalf + x.highHalf) }
@inline(__always) public func reduce_min<V: SIMD>(_ x: V) -> V.Scalar where V.Scalar: _SIMDReal { simd_reduce_min(x) }
@inline(__always) public func reduce_max<V: SIMD>(_ x: V) -> V.Scalar where V.Scalar: _SIMDReal { simd_reduce_max(x) }
@inline(__always) public func reduce_min<V: SIMD>(_ x: V) -> V.Scalar where V.Scalar: FixedWidthInteger { x.min() }
@inline(__always) public func reduce_max<V: SIMD>(_ x: V) -> V.Scalar where V.Scalar: FixedWidthInteger { x.max() }
@inline(__always) public func reduce_add<V: SIMD>(_ x: V) -> V.Scalar where V.Scalar: FixedWidthInteger { x.wrappedSum() }
@inline(__always) public func simd_any<V: SIMD>(_ x: V) -> Bool where V.Scalar: FixedWidthInteger & SignedInteger { !V._all(x, x) { a, _ in a >= 0 } }
@inline(__always) public func simd_all<V: SIMD>(_ x: V) -> Bool where V.Scalar: FixedWidthInteger & SignedInteger { V._all(x, x) { a, _ in a < 0 } }
@inline(__always) public func simd_equal<V: SIMD>(_ x: V, _ y: V) -> Bool { x == y }
