@_exported import CoreGraphics
@_exported import Foundation
@_exported import QuartzCore
@_exported import UIKit
@_exported import simd

// Places, turns and matrices. A matrix here has its rows where simd's has its columns, so the two hold the same sixteen numbers in the same order,
// and "a, then b" is a * b here and b * a there.

public struct SCNVector3: Sendable {
    public var x: Float, y: Float, z: Float
    public init() { (x, y, z) = (0, 0, 0) }
    public init(x: Float, y: Float, z: Float) { (self.x, self.y, self.z) = (x, y, z) }
    public init(_ x: Float, _ y: Float, _ z: Float) { self.init(x: x, y: y, z: z) }
    public init(_ x: CGFloat, _ y: CGFloat, _ z: CGFloat) { self.init(x: Float(x), y: Float(y), z: Float(z)) }
    public init(_ x: Double, _ y: Double, _ z: Double) { self.init(x: Float(x), y: Float(y), z: Float(z)) }
    public init(_ x: Int, _ y: Int, _ z: Int) { self.init(x: Float(x), y: Float(y), z: Float(z)) }
    public init(_ v: SIMD3<Float>) { self.init(x: v.x, y: v.y, z: v.z) }
    public init(_ v: SIMD3<Double>) { self.init(x: Float(v.x), y: Float(v.y), z: Float(v.z)) }
}
public struct SCNVector4: Sendable {
    public var x: Float, y: Float, z: Float, w: Float
    public init() { (x, y, z, w) = (0, 0, 0, 0) }
    public init(x: Float, y: Float, z: Float, w: Float) { (self.x, self.y, self.z, self.w) = (x, y, z, w) }
    public init(_ x: Float, _ y: Float, _ z: Float, _ w: Float) { self.init(x: x, y: y, z: z, w: w) }
    public init(_ x: CGFloat, _ y: CGFloat, _ z: CGFloat, _ w: CGFloat) { self.init(x: Float(x), y: Float(y), z: Float(z), w: Float(w)) }
    public init(_ x: Double, _ y: Double, _ z: Double, _ w: Double) { self.init(x: Float(x), y: Float(y), z: Float(z), w: Float(w)) }
    public init(_ x: Int, _ y: Int, _ z: Int, _ w: Int) { self.init(x: Float(x), y: Float(y), z: Float(z), w: Float(w)) }
    public init(_ v: SIMD4<Float>) { self.init(x: v.x, y: v.y, z: v.z, w: v.w) }
    public init(_ v: SIMD4<Double>) { self.init(x: Float(v.x), y: Float(v.y), z: Float(v.z), w: Float(v.w)) }
}
public typealias SCNQuaternion = SCNVector4
public typealias SCNFloat = Float
public struct SCNMatrix4: Sendable {
    public var m11: Float, m12: Float, m13: Float, m14: Float, m21: Float, m22: Float, m23: Float, m24: Float
    public var m31: Float, m32: Float, m33: Float, m34: Float, m41: Float, m42: Float, m43: Float, m44: Float
    public init() { self.init(simd_float4x4()) }
    public init(m11: Float, m12: Float, m13: Float, m14: Float, m21: Float, m22: Float, m23: Float, m24: Float, m31: Float, m32: Float, m33: Float, m34: Float, m41: Float, m42: Float, m43: Float, m44: Float) {
        (self.m11, self.m12, self.m13, self.m14, self.m21, self.m22, self.m23, self.m24) = (m11, m12, m13, m14, m21, m22, m23, m24)
        (self.m31, self.m32, self.m33, self.m34, self.m41, self.m42, self.m43, self.m44) = (m31, m32, m33, m34, m41, m42, m43, m44)
    }
    public init(_ m: simd_float4x4) {
        let (a, b, c, d) = m.columns
        self.init(m11: a.x, m12: a.y, m13: a.z, m14: a.w, m21: b.x, m22: b.y, m23: b.z, m24: b.w, m31: c.x, m32: c.y, m33: c.z, m34: c.w, m41: d.x, m42: d.y, m43: d.z, m44: d.w)
    }
    public init(_ m: simd_double4x4) { let c = m.columns; self.init(simd_float4x4(SIMD4<Float>(c.0), SIMD4<Float>(c.1), SIMD4<Float>(c.2), SIMD4<Float>(c.3))) }
}
public let SCNVector3Zero = SCNVector3(), SCNVector4Zero = SCNVector4(), SCNMatrix4Identity = SCNMatrix4(matrix_identity_float4x4)

extension SIMD3 where Scalar == Float { public init(_ v: SCNVector3) { self.init(v.x, v.y, v.z) } }
extension SIMD3 where Scalar == Double { public init(_ v: SCNVector3) { self.init(Double(v.x), Double(v.y), Double(v.z)) } }
extension SIMD4 where Scalar == Float { public init(_ v: SCNVector4) { self.init(v.x, v.y, v.z, v.w) } }
extension SIMD4 where Scalar == Double { public init(_ v: SCNVector4) { self.init(Double(v.x), Double(v.y), Double(v.z), Double(v.w)) } }
extension simd_float4x4 {
    public init(_ m: SCNMatrix4) { self.init(SIMD4<Float>(m.m11, m.m12, m.m13, m.m14), SIMD4<Float>(m.m21, m.m22, m.m23, m.m24), SIMD4<Float>(m.m31, m.m32, m.m33, m.m34), SIMD4<Float>(m.m41, m.m42, m.m43, m.m44)) }
}
extension simd_double4x4 {
    public init(_ m: SCNMatrix4) { let c = simd_float4x4(m).columns; self.init(SIMD4<Double>(c.0), SIMD4<Double>(c.1), SIMD4<Double>(c.2), SIMD4<Double>(c.3)) }
}

public func SCNVector3Make(_ x: Float, _ y: Float, _ z: Float) -> SCNVector3 { SCNVector3(x: x, y: y, z: z) }
public func SCNVector4Make(_ x: Float, _ y: Float, _ z: Float, _ w: Float) -> SCNVector4 { SCNVector4(x: x, y: y, z: z, w: w) }
public func SCNVector3EqualToVector3(_ a: SCNVector3, _ b: SCNVector3) -> Bool { a.x == b.x && a.y == b.y && a.z == b.z }
public func SCNVector4EqualToVector4(_ a: SCNVector4, _ b: SCNVector4) -> Bool { a.x == b.x && a.y == b.y && a.z == b.z && a.w == b.w }
public func SCNVector3ToFloat3(_ v: SCNVector3) -> SIMD3<Float> { SIMD3(v) }
public func SCNVector4ToFloat4(_ v: SCNVector4) -> SIMD4<Float> { SIMD4(v) }
public func SCNVector3FromFloat3(_ v: SIMD3<Float>) -> SCNVector3 { SCNVector3(v) }
public func SCNVector4FromFloat4(_ v: SIMD4<Float>) -> SCNVector4 { SCNVector4(v) }
public func SCNMatrix4ToMat4(_ m: SCNMatrix4) -> simd_float4x4 { simd_float4x4(m) }
public func SCNMatrix4FromMat4(_ m: simd_float4x4) -> SCNMatrix4 { SCNMatrix4(m) }

public func SCNMatrix4MakeTranslation(_ x: Float, _ y: Float, _ z: Float) -> SCNMatrix4 { SCNMatrix4(Mat.moved(SIMD3(x, y, z))) }
public func SCNMatrix4MakeScale(_ x: Float, _ y: Float, _ z: Float) -> SCNMatrix4 { SCNMatrix4(Mat.scaled(SIMD3(x, y, z))) }
public func SCNMatrix4MakeRotation(_ angle: Float, _ x: Float, _ y: Float, _ z: Float) -> SCNMatrix4 { SCNMatrix4(simd_float4x4(Turn.quaternion(axis: SIMD4(x, y, z, angle)))) }
public func SCNMatrix4Translate(_ m: SCNMatrix4, _ x: Float, _ y: Float, _ z: Float) -> SCNMatrix4 { var m = m; m.m41 += x; m.m42 += y; m.m43 += z; return m }
// What these two add is done before what the matrix does.
public func SCNMatrix4Scale(_ m: SCNMatrix4, _ x: Float, _ y: Float, _ z: Float) -> SCNMatrix4 { SCNMatrix4Mult(SCNMatrix4MakeScale(x, y, z), m) }
public func SCNMatrix4Rotate(_ m: SCNMatrix4, _ angle: Float, _ x: Float, _ y: Float, _ z: Float) -> SCNMatrix4 { SCNMatrix4Mult(SCNMatrix4MakeRotation(angle, x, y, z), m) }
public func SCNMatrix4Mult(_ a: SCNMatrix4, _ b: SCNMatrix4) -> SCNMatrix4 { SCNMatrix4(Mat.then(simd_float4x4(a), simd_float4x4(b))) }
public func SCNMatrix4Invert(_ m: SCNMatrix4) -> SCNMatrix4 {
    let a = simd_float4x4(m)
    guard a.determinant != 0 else { let n = V4(repeating: .nan); var out = SCNMatrix4(simd_float4x4(n, n, n, n)); out.m11 = .infinity; return out }
    return SCNMatrix4(Mat.back(a))
}
public func SCNMatrix4IsIdentity(_ m: SCNMatrix4) -> Bool { simd_float4x4(m) == matrix_identity_float4x4 }
public func SCNMatrix4EqualToMatrix4(_ a: SCNMatrix4, _ b: SCNMatrix4) -> Bool { simd_float4x4(a) == simd_float4x4(b) }

extension SCNVector3: _Structure {}
extension SCNVector4: _Structure {}
extension SCNMatrix4: _Structure {}
extension NSValue {
    public convenience init(scnVector3 v: SCNVector3) { self.init(holding: v) }
    public convenience init(scnVector4 v: SCNVector4) { self.init(holding: v) }
    public convenience init(scnMatrix4 m: SCNMatrix4) { self.init(holding: m) }
    public var scnVector3Value: SCNVector3 { held as? SCNVector3 ?? SCNVector3() }
    public var scnVector4Value: SCNVector4 { held as? SCNVector4 ?? SCNVector4() }
    public var scnMatrix4Value: SCNMatrix4 { held as? SCNMatrix4 ?? SCNMatrix4() }
}

typealias V3 = SIMD3<Float>
typealias V4 = SIMD4<Float>
typealias M4 = simd_float4x4
extension SIMD4 where Scalar == Float { var xyz: V3 { V3(x, y, z) } }

/// How a thing and its name are told.
func at(_ o: AnyObject) -> String { "0x" + String(Int(bitPattern: Unmanaged.passUnretained(o).toOpaque()), radix: 16) }
func called(_ name: String?) -> String { name.map { " '\($0)'" } ?? "" }

enum Mat {
    static func moved(_ v: V3) -> M4 { M4(V4(1, 0, 0, 0), V4(0, 1, 0, 0), V4(0, 0, 1, 0), V4(v, 1)) }
    static func scaled(_ v: V3) -> M4 { M4(V4(v.x, 0, 0, 0), V4(0, v.y, 0, 0), V4(0, 0, v.z, 0), V4(0, 0, 0, 1)) }
    static func of(_ m: M4, _ v: V4) -> V4 { let c = m.columns; return c.0 * v.x + c.1 * v.y + c.2 * v.z + c.3 * v.w }
    static func point(_ m: M4, _ p: V3) -> V3 { let v = of(m, V4(p, 1)); return v.w == 1 || v.w == 0 ? v.xyz : v.xyz / v.w }
    static func way(_ m: M4, _ p: V3) -> V3 { let c = m.columns; return (c.0 * p.x + c.1 * p.y + c.2 * p.z).xyz }
    /// First what a does, then what b does.
    static func then(_ a: M4, _ b: M4) -> M4 { let c = a.columns; return M4(of(b, c.0), of(b, c.1), of(b, c.2), of(b, c.3)) }
    /// What undoes it; a matrix that nothing undoes is given back as it is.
    static func back(_ m: M4) -> M4 {
        let (a, b, c, d) = m.columns
        if a.w == 0, b.w == 0, c.w == 0, d.w == 1 {
            let x = simd_cross(b.xyz, c.xyz), y = simd_cross(c.xyz, a.xyz), z = simd_cross(a.xyz, b.xyz), k = simd_dot(a.xyz, x)
            guard k != 0 else { return m }
            let p = x / k, q = y / k, r = z / k, t = d.xyz
            return M4(V4(p.x, q.x, r.x, 0), V4(p.y, q.y, r.y, 0), V4(p.z, q.z, r.z, 0), V4(-simd_dot(p, t), -simd_dot(q, t), -simd_dot(r, t), 1))
        }
        return m.determinant == 0 ? m : m.inverse
    }
    /// What the normals of a surface do when its points go through the matrix.
    static func normals(_ m: M4) -> simd_float3x3 {
        let (a, b, c, _) = m.columns, x = simd_cross(b.xyz, c.xyz), y = simd_cross(c.xyz, a.xyz), z = simd_cross(a.xyz, b.xyz), s: Float = simd_dot(a.xyz, x) < 0 ? -1 : 1
        return simd_float3x3(x * s, y * s, z * s)
    }
    static func made(_ p: V3, _ q: simd_quatf, _ s: V3) -> M4 { let r = simd_float3x3(q).columns; return M4(V4(r.0 * s.x, 0), V4(r.1 * s.y, 0), V4(r.2 * s.z, 0), V4(p, 1)) }
    /// Where it goes to, how it turns and how large it makes things. What it slants besides is left in the turn, which has no length of 1 then.
    static func parts(_ m: M4) -> (V3, simd_quatf, V3) {
        let (a, b, c, d) = m.columns
        var s = V3(simd_length(a.xyz), simd_length(b.xyz), simd_length(c.xyz))
        let room = simd_dot(simd_cross(a.xyz, b.xyz), c.xyz)
        if room == 0 { return (d.xyz, Turn.none, V3()) }
        if room < 0 { s = -s }
        return (d.xyz, Turn.of(a.xyz / s.x, b.xyz / s.y, c.xyz / s.z), s)
    }
}

/// The three ways to say a turn: a quaternion, an axis with an angle, and angles around x, y and z, of which x comes first and z last.
enum Turn {
    static let none = simd_quatf(ix: 0, iy: 0, iz: 0, r: 1)
    static func quaternion(axis v: V4) -> simd_quatf { let n = simd_length(v.xyz); return n == 0 ? none : simd_quatf(angle: v.w, axis: v.xyz / n) }
    static func quaternion(angles v: V3) -> simd_quatf { simd_quatf(angle: v.z, axis: V3(0, 0, 1)) * simd_quatf(angle: v.y, axis: V3(0, 1, 0)) * simd_quatf(angle: v.x, axis: V3(1, 0, 0)) }
    static func axis(_ q: simd_quatf) -> V4 {
        // Of one that is no turn the angle is no number, as on an iPhone.
        let w = abs(q.real) > 1 && abs(q.real) < 1.0001 ? (q.real < 0 ? -1 : 1) : q.real, n = (1 - w * w).squareRoot()
        return V4(n > 1e-6 ? q.imag / n : q.imag, 2 * acos(w))
    }
    /// The turn that brings the three ways of a room along these, which needn't stand upright on each other.
    static func of(_ a: V3, _ b: V3, _ c: V3) -> simd_quatf {
        let t = a.x + b.y + c.z
        if t > 0 { let w = (1 + t).squareRoot() / 2, k = 1 / (4 * w); return simd_quatf(ix: (b.z - c.y) * k, iy: (c.x - a.z) * k, iz: (a.y - b.x) * k, r: w) }
        if a.x >= b.y && a.x >= c.z { let x = max(0, 1 + a.x - b.y - c.z).squareRoot() / 2, k = 1 / (4 * x); return simd_quatf(ix: x, iy: (a.y + b.x) * k, iz: (c.x + a.z) * k, r: (b.z - c.y) * k) }
        if b.y >= c.z { let y = max(0, 1 + b.y - a.x - c.z).squareRoot() / 2, k = 1 / (4 * y); return simd_quatf(ix: (a.y + b.x) * k, iy: y, iz: (b.z + c.y) * k, r: (c.x - a.z) * k) }
        let z = max(0, 1 + c.z - a.x - b.y).squareRoot() / 2, k = 1 / (4 * z)
        return simd_quatf(ix: (c.x + a.z) * k, iy: (b.z + c.y) * k, iz: z, r: (a.y - b.x) * k)
    }
    static func angles(_ q: simd_quatf) -> V3 {
        let n = simd_length(q.vector), v = n == 0 ? none.vector : q.vector / n, (x, y, z, w) = (v.x, v.y, v.z, v.w), s = 2 * (w * y - x * z)
        // Straight up or down, an iPhone's angles go the other way.
        if abs(s) > 0.999999 { return V3(s < 0 ? 2 * atan2(x, w) : -2 * atan2(x, w), s < 0 ? .pi / 2 : -.pi / 2, 0) }
        return V3(atan2(2 * (w * x + y * z), 1 - 2 * (x * x + y * y)), asin(s), atan2(2 * (w * z + x * y), 1 - 2 * (y * y + z * z)))
    }
}
