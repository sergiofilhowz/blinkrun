@_exported import Foundation
@_exported import UIKit

// The sums of GLKit are all here. What draws with OpenGL isn't: there is no OpenGL.

public let GLK_PI = Float.pi
public func GLKMathDegreesToRadians(_ d: Float) -> Float { d * (.pi / 180) }
public func GLKMathRadiansToDegrees(_ r: Float) -> Float { r * (180 / .pi) }

// MARK: Vectors

@_foreign public struct GLKVector2: Sendable {
    public var x: Float, y: Float
    public init() { (x, y) = (0, 0) }
    public init(x: Float, y: Float) { self.x = x; self.y = y }
    public init(v: (Float, Float)) { (x, y) = v }
    public var v: (Float, Float) { get { (x, y) } set { (x, y) = newValue } }
    public var s: Float { get { x } set { x = newValue } }; public var t: Float { get { y } set { y = newValue } }
    public init(s: Float, t: Float) { (x, y) = (s, t) }
    subscript(i: Int) -> Float { get { i == 0 ? x : y } set { switch i { case 0: x = newValue; default: y = newValue } } }
}
public func GLKVector2Make(_ x: Float, _ y: Float) -> GLKVector2 { GLKVector2(x: x, y: y) }
public func GLKVector2MakeWithArray(_ v: UnsafeMutablePointer<Float>) -> GLKVector2 { GLKVector2(x: v[0], y: v[1]) }
public func GLKVector2Negate(_ a: GLKVector2) -> GLKVector2 { GLKVector2(x: -a.x, y: -a.y) }
public func GLKVector2Add(_ a: GLKVector2, _ b: GLKVector2) -> GLKVector2 { GLKVector2(x: a.x + b.x, y: a.y + b.y) }
public func GLKVector2Subtract(_ a: GLKVector2, _ b: GLKVector2) -> GLKVector2 { GLKVector2(x: a.x - b.x, y: a.y - b.y) }
public func GLKVector2Multiply(_ a: GLKVector2, _ b: GLKVector2) -> GLKVector2 { GLKVector2(x: a.x * b.x, y: a.y * b.y) }
public func GLKVector2Divide(_ a: GLKVector2, _ b: GLKVector2) -> GLKVector2 { GLKVector2(x: a.x / b.x, y: a.y / b.y) }
public func GLKVector2AddScalar(_ a: GLKVector2, _ s: Float) -> GLKVector2 { GLKVector2(x: a.x + s, y: a.y + s) }
public func GLKVector2SubtractScalar(_ a: GLKVector2, _ s: Float) -> GLKVector2 { GLKVector2(x: a.x - s, y: a.y - s) }
public func GLKVector2MultiplyScalar(_ a: GLKVector2, _ s: Float) -> GLKVector2 { GLKVector2(x: a.x * s, y: a.y * s) }
public func GLKVector2DivideScalar(_ a: GLKVector2, _ s: Float) -> GLKVector2 { GLKVector2(x: a.x / s, y: a.y / s) }
public func GLKVector2Maximum(_ a: GLKVector2, _ b: GLKVector2) -> GLKVector2 { GLKVector2(x: a.x > b.x ? a.x : b.x, y: a.y > b.y ? a.y : b.y) }
public func GLKVector2Minimum(_ a: GLKVector2, _ b: GLKVector2) -> GLKVector2 { GLKVector2(x: a.x < b.x ? a.x : b.x, y: a.y < b.y ? a.y : b.y) }
public func GLKVector2AllEqualToVector2(_ a: GLKVector2, _ b: GLKVector2) -> Bool { a.x == b.x && a.y == b.y }
public func GLKVector2AllEqualToScalar(_ a: GLKVector2, _ s: Float) -> Bool { a.x == s && a.y == s }
public func GLKVector2AllGreaterThanVector2(_ a: GLKVector2, _ b: GLKVector2) -> Bool { a.x > b.x && a.y > b.y }
public func GLKVector2AllGreaterThanScalar(_ a: GLKVector2, _ s: Float) -> Bool { a.x > s && a.y > s }
public func GLKVector2AllGreaterThanOrEqualToVector2(_ a: GLKVector2, _ b: GLKVector2) -> Bool { a.x >= b.x && a.y >= b.y }
public func GLKVector2AllGreaterThanOrEqualToScalar(_ a: GLKVector2, _ s: Float) -> Bool { a.x >= s && a.y >= s }
public func GLKVector2DotProduct(_ a: GLKVector2, _ b: GLKVector2) -> Float { a.x * b.x + a.y * b.y }
public func GLKVector2Length(_ a: GLKVector2) -> Float { GLKVector2DotProduct(a, a).squareRoot() }
public func GLKVector2Distance(_ a: GLKVector2, _ b: GLKVector2) -> Float { GLKVector2Length(GLKVector2Subtract(b, a)) }
public func GLKVector2Normalize(_ a: GLKVector2) -> GLKVector2 { GLKVector2MultiplyScalar(a, 1 / GLKVector2Length(a)) }
public func GLKVector2Lerp(_ a: GLKVector2, _ b: GLKVector2, _ t: Float) -> GLKVector2 { GLKVector2(x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t) }
public func GLKVector2Project(_ a: GLKVector2, _ b: GLKVector2) -> GLKVector2 { GLKVector2MultiplyScalar(b, GLKVector2DotProduct(b, a) / GLKVector2DotProduct(b, b)) }
public func NSStringFromGLKVector2(_ v: GLKVector2) -> String { "{" + _words(v.x) + ", "  + _words(v.y) + "}" }

@_foreign public struct GLKVector3: Sendable {
    public var x: Float, y: Float, z: Float
    public init() { (x, y, z) = (0, 0, 0) }
    public init(x: Float, y: Float, z: Float) { self.x = x; self.y = y; self.z = z }
    public init(v: (Float, Float, Float)) { (x, y, z) = v }
    public var v: (Float, Float, Float) { get { (x, y, z) } set { (x, y, z) = newValue } }
    public var r: Float { get { x } set { x = newValue } }; public var g: Float { get { y } set { y = newValue } }; public var b: Float { get { z } set { z = newValue } }
    public init(r: Float, g: Float, b: Float) { (x, y, z) = (r, g, b) }
    public var s: Float { get { x } set { x = newValue } }; public var t: Float { get { y } set { y = newValue } }; public var p: Float { get { z } set { z = newValue } }
    public init(s: Float, t: Float, p: Float) { (x, y, z) = (s, t, p) }
    subscript(i: Int) -> Float { get { i == 0 ? x : i == 1 ? y : z } set { switch i { case 0: x = newValue; case 1: y = newValue; default: z = newValue } } }
}
public func GLKVector3Make(_ x: Float, _ y: Float, _ z: Float) -> GLKVector3 { GLKVector3(x: x, y: y, z: z) }
public func GLKVector3MakeWithArray(_ v: UnsafeMutablePointer<Float>) -> GLKVector3 { GLKVector3(x: v[0], y: v[1], z: v[2]) }
public func GLKVector3Negate(_ a: GLKVector3) -> GLKVector3 { GLKVector3(x: -a.x, y: -a.y, z: -a.z) }
public func GLKVector3Add(_ a: GLKVector3, _ b: GLKVector3) -> GLKVector3 { GLKVector3(x: a.x + b.x, y: a.y + b.y, z: a.z + b.z) }
public func GLKVector3Subtract(_ a: GLKVector3, _ b: GLKVector3) -> GLKVector3 { GLKVector3(x: a.x - b.x, y: a.y - b.y, z: a.z - b.z) }
public func GLKVector3Multiply(_ a: GLKVector3, _ b: GLKVector3) -> GLKVector3 { GLKVector3(x: a.x * b.x, y: a.y * b.y, z: a.z * b.z) }
public func GLKVector3Divide(_ a: GLKVector3, _ b: GLKVector3) -> GLKVector3 { GLKVector3(x: a.x / b.x, y: a.y / b.y, z: a.z / b.z) }
public func GLKVector3AddScalar(_ a: GLKVector3, _ s: Float) -> GLKVector3 { GLKVector3(x: a.x + s, y: a.y + s, z: a.z + s) }
public func GLKVector3SubtractScalar(_ a: GLKVector3, _ s: Float) -> GLKVector3 { GLKVector3(x: a.x - s, y: a.y - s, z: a.z - s) }
public func GLKVector3MultiplyScalar(_ a: GLKVector3, _ s: Float) -> GLKVector3 { GLKVector3(x: a.x * s, y: a.y * s, z: a.z * s) }
public func GLKVector3DivideScalar(_ a: GLKVector3, _ s: Float) -> GLKVector3 { GLKVector3(x: a.x / s, y: a.y / s, z: a.z / s) }
public func GLKVector3Maximum(_ a: GLKVector3, _ b: GLKVector3) -> GLKVector3 { GLKVector3(x: a.x > b.x ? a.x : b.x, y: a.y > b.y ? a.y : b.y, z: a.z > b.z ? a.z : b.z) }
public func GLKVector3Minimum(_ a: GLKVector3, _ b: GLKVector3) -> GLKVector3 { GLKVector3(x: a.x < b.x ? a.x : b.x, y: a.y < b.y ? a.y : b.y, z: a.z < b.z ? a.z : b.z) }
public func GLKVector3AllEqualToVector3(_ a: GLKVector3, _ b: GLKVector3) -> Bool { a.x == b.x && a.y == b.y && a.z == b.z }
public func GLKVector3AllEqualToScalar(_ a: GLKVector3, _ s: Float) -> Bool { a.x == s && a.y == s && a.z == s }
public func GLKVector3AllGreaterThanVector3(_ a: GLKVector3, _ b: GLKVector3) -> Bool { a.x > b.x && a.y > b.y && a.z > b.z }
public func GLKVector3AllGreaterThanScalar(_ a: GLKVector3, _ s: Float) -> Bool { a.x > s && a.y > s && a.z > s }
public func GLKVector3AllGreaterThanOrEqualToVector3(_ a: GLKVector3, _ b: GLKVector3) -> Bool { a.x >= b.x && a.y >= b.y && a.z >= b.z }
public func GLKVector3AllGreaterThanOrEqualToScalar(_ a: GLKVector3, _ s: Float) -> Bool { a.x >= s && a.y >= s && a.z >= s }
public func GLKVector3DotProduct(_ a: GLKVector3, _ b: GLKVector3) -> Float { a.x * b.x + a.y * b.y + a.z * b.z }
public func GLKVector3Length(_ a: GLKVector3) -> Float { GLKVector3DotProduct(a, a).squareRoot() }
public func GLKVector3Distance(_ a: GLKVector3, _ b: GLKVector3) -> Float { GLKVector3Length(GLKVector3Subtract(b, a)) }
public func GLKVector3Normalize(_ a: GLKVector3) -> GLKVector3 { GLKVector3MultiplyScalar(a, 1 / GLKVector3Length(a)) }
public func GLKVector3Lerp(_ a: GLKVector3, _ b: GLKVector3, _ t: Float) -> GLKVector3 { GLKVector3(x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t, z: a.z + (b.z - a.z) * t) }
public func GLKVector3Project(_ a: GLKVector3, _ b: GLKVector3) -> GLKVector3 { GLKVector3MultiplyScalar(b, GLKVector3DotProduct(b, a) / GLKVector3DotProduct(b, b)) }
public func GLKVector3CrossProduct(_ a: GLKVector3, _ b: GLKVector3) -> GLKVector3 { GLKVector3(x: a.y * b.z - a.z * b.y, y: a.z * b.x - a.x * b.z, z: a.x * b.y - a.y * b.x) }
public func NSStringFromGLKVector3(_ v: GLKVector3) -> String { "{" + _words(v.x) + ", "  + _words(v.y) + ", "  + _words(v.z) + "}" }

@_foreign public struct GLKVector4: Sendable {
    public var x: Float, y: Float, z: Float, w: Float
    public init() { (x, y, z, w) = (0, 0, 0, 0) }
    public init(x: Float, y: Float, z: Float, w: Float) { self.x = x; self.y = y; self.z = z; self.w = w }
    public init(v: (Float, Float, Float, Float)) { (x, y, z, w) = v }
    public var v: (Float, Float, Float, Float) { get { (x, y, z, w) } set { (x, y, z, w) = newValue } }
    public var r: Float { get { x } set { x = newValue } }; public var g: Float { get { y } set { y = newValue } }; public var b: Float { get { z } set { z = newValue } }; public var a: Float { get { w } set { w = newValue } }
    public init(r: Float, g: Float, b: Float, a: Float) { (x, y, z, w) = (r, g, b, a) }
    public var s: Float { get { x } set { x = newValue } }; public var t: Float { get { y } set { y = newValue } }; public var p: Float { get { z } set { z = newValue } }; public var q: Float { get { w } set { w = newValue } }
    public init(s: Float, t: Float, p: Float, q: Float) { (x, y, z, w) = (s, t, p, q) }
    subscript(i: Int) -> Float { get { i == 0 ? x : i == 1 ? y : i == 2 ? z : w } set { switch i { case 0: x = newValue; case 1: y = newValue; case 2: z = newValue; default: w = newValue } } }
}
public func GLKVector4Make(_ x: Float, _ y: Float, _ z: Float, _ w: Float) -> GLKVector4 { GLKVector4(x: x, y: y, z: z, w: w) }
public func GLKVector4MakeWithArray(_ v: UnsafeMutablePointer<Float>) -> GLKVector4 { GLKVector4(x: v[0], y: v[1], z: v[2], w: v[3]) }
public func GLKVector4MakeWithVector3(_ v: GLKVector3, _ w: Float) -> GLKVector4 { GLKVector4(x: v.x, y: v.y, z: v.z, w: w) }
public func GLKVector4Negate(_ a: GLKVector4) -> GLKVector4 { GLKVector4(x: -a.x, y: -a.y, z: -a.z, w: -a.w) }
public func GLKVector4Add(_ a: GLKVector4, _ b: GLKVector4) -> GLKVector4 { GLKVector4(x: a.x + b.x, y: a.y + b.y, z: a.z + b.z, w: a.w + b.w) }
public func GLKVector4Subtract(_ a: GLKVector4, _ b: GLKVector4) -> GLKVector4 { GLKVector4(x: a.x - b.x, y: a.y - b.y, z: a.z - b.z, w: a.w - b.w) }
public func GLKVector4Multiply(_ a: GLKVector4, _ b: GLKVector4) -> GLKVector4 { GLKVector4(x: a.x * b.x, y: a.y * b.y, z: a.z * b.z, w: a.w * b.w) }
public func GLKVector4Divide(_ a: GLKVector4, _ b: GLKVector4) -> GLKVector4 { GLKVector4(x: a.x / b.x, y: a.y / b.y, z: a.z / b.z, w: a.w / b.w) }
public func GLKVector4AddScalar(_ a: GLKVector4, _ s: Float) -> GLKVector4 { GLKVector4(x: a.x + s, y: a.y + s, z: a.z + s, w: a.w + s) }
public func GLKVector4SubtractScalar(_ a: GLKVector4, _ s: Float) -> GLKVector4 { GLKVector4(x: a.x - s, y: a.y - s, z: a.z - s, w: a.w - s) }
public func GLKVector4MultiplyScalar(_ a: GLKVector4, _ s: Float) -> GLKVector4 { GLKVector4(x: a.x * s, y: a.y * s, z: a.z * s, w: a.w * s) }
public func GLKVector4DivideScalar(_ a: GLKVector4, _ s: Float) -> GLKVector4 { GLKVector4(x: a.x / s, y: a.y / s, z: a.z / s, w: a.w / s) }
public func GLKVector4Maximum(_ a: GLKVector4, _ b: GLKVector4) -> GLKVector4 { GLKVector4(x: a.x > b.x ? a.x : b.x, y: a.y > b.y ? a.y : b.y, z: a.z > b.z ? a.z : b.z, w: a.w > b.w ? a.w : b.w) }
public func GLKVector4Minimum(_ a: GLKVector4, _ b: GLKVector4) -> GLKVector4 { GLKVector4(x: a.x < b.x ? a.x : b.x, y: a.y < b.y ? a.y : b.y, z: a.z < b.z ? a.z : b.z, w: a.w < b.w ? a.w : b.w) }
public func GLKVector4AllEqualToVector4(_ a: GLKVector4, _ b: GLKVector4) -> Bool { a.x == b.x && a.y == b.y && a.z == b.z && a.w == b.w }
public func GLKVector4AllEqualToScalar(_ a: GLKVector4, _ s: Float) -> Bool { a.x == s && a.y == s && a.z == s && a.w == s }
public func GLKVector4AllGreaterThanVector4(_ a: GLKVector4, _ b: GLKVector4) -> Bool { a.x > b.x && a.y > b.y && a.z > b.z && a.w > b.w }
public func GLKVector4AllGreaterThanScalar(_ a: GLKVector4, _ s: Float) -> Bool { a.x > s && a.y > s && a.z > s && a.w > s }
public func GLKVector4AllGreaterThanOrEqualToVector4(_ a: GLKVector4, _ b: GLKVector4) -> Bool { a.x >= b.x && a.y >= b.y && a.z >= b.z && a.w >= b.w }
public func GLKVector4AllGreaterThanOrEqualToScalar(_ a: GLKVector4, _ s: Float) -> Bool { a.x >= s && a.y >= s && a.z >= s && a.w >= s }
public func GLKVector4DotProduct(_ a: GLKVector4, _ b: GLKVector4) -> Float { a.x * b.x + a.y * b.y + a.z * b.z + a.w * b.w }
public func GLKVector4Length(_ a: GLKVector4) -> Float { GLKVector4DotProduct(a, a).squareRoot() }
public func GLKVector4Distance(_ a: GLKVector4, _ b: GLKVector4) -> Float { GLKVector4Length(GLKVector4Subtract(b, a)) }
public func GLKVector4Normalize(_ a: GLKVector4) -> GLKVector4 { GLKVector4MultiplyScalar(a, 1 / GLKVector4Length(a)) }
public func GLKVector4Lerp(_ a: GLKVector4, _ b: GLKVector4, _ t: Float) -> GLKVector4 { GLKVector4(x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t, z: a.z + (b.z - a.z) * t, w: a.w + (b.w - a.w) * t) }
public func GLKVector4Project(_ a: GLKVector4, _ b: GLKVector4) -> GLKVector4 { GLKVector4MultiplyScalar(b, GLKVector4DotProduct(b, a) / GLKVector4DotProduct(b, b)) }
public func GLKVector4CrossProduct(_ a: GLKVector4, _ b: GLKVector4) -> GLKVector4 { GLKVector4(x: a.y * b.z - a.z * b.y, y: a.z * b.x - a.x * b.z, z: a.x * b.y - a.y * b.x, w: 0) }
public func NSStringFromGLKVector4(_ v: GLKVector4) -> String { "{" + _words(v.x) + ", "  + _words(v.y) + ", "  + _words(v.z) + ", "  + _words(v.w) + "}" }

private func _words(_ f: Float) -> String { String(format: "%g", f) }

// MARK: Matrices, whose numbers stand column by column

@_foreign public struct GLKMatrix3: Sendable {
    public var m00: Float, m01: Float, m02: Float, m10: Float, m11: Float, m12: Float, m20: Float, m21: Float, m22: Float
    public init() { self.init(m00: 0, m01: 0, m02: 0, m10: 0, m11: 0, m12: 0, m20: 0, m21: 0, m22: 0) }
    public init(m00: Float, m01: Float, m02: Float, m10: Float, m11: Float, m12: Float, m20: Float, m21: Float, m22: Float) { self.m00 = m00; self.m01 = m01; self.m02 = m02; self.m10 = m10; self.m11 = m11; self.m12 = m12; self.m20 = m20; self.m21 = m21; self.m22 = m22 }
    public init(m: (Float, Float, Float, Float, Float, Float, Float, Float, Float)) { (m00, m01, m02, m10, m11, m12, m20, m21, m22) = m }
    public var m: (Float, Float, Float, Float, Float, Float, Float, Float, Float) { get { (m00, m01, m02, m10, m11, m12, m20, m21, m22) } set { (m00, m01, m02, m10, m11, m12, m20, m21, m22) = newValue } }
}
public let GLKMatrix3Identity = GLKMatrix3(m00: 1, m01: 0, m02: 0, m10: 0, m11: 1, m12: 0, m20: 0, m21: 0, m22: 1)
public func GLKMatrix3Make(_ m00: Float, _ m01: Float, _ m02: Float, _ m10: Float, _ m11: Float, _ m12: Float, _ m20: Float, _ m21: Float, _ m22: Float) -> GLKMatrix3 { GLKMatrix3(m00: m00, m01: m01, m02: m02, m10: m10, m11: m11, m12: m12, m20: m20, m21: m21, m22: m22) }
public func GLKMatrix3MakeAndTranspose(_ m00: Float, _ m01: Float, _ m02: Float, _ m10: Float, _ m11: Float, _ m12: Float, _ m20: Float, _ m21: Float, _ m22: Float) -> GLKMatrix3 { GLKMatrix3(m00: m00, m01: m10, m02: m20, m10: m01, m11: m11, m12: m21, m20: m02, m21: m12, m22: m22) }
public func GLKMatrix3MakeWithArray(_ v: UnsafeMutablePointer<Float>) -> GLKMatrix3 { GLKMatrix3(m00: v[0], m01: v[1], m02: v[2], m10: v[3], m11: v[4], m12: v[5], m20: v[6], m21: v[7], m22: v[8]) }
public func GLKMatrix3MakeWithArrayAndTranspose(_ v: UnsafeMutablePointer<Float>) -> GLKMatrix3 { GLKMatrix3Transpose(GLKMatrix3MakeWithArray(v)) }
public func GLKMatrix3MakeWithColumns(_ c0: GLKVector3, _ c1: GLKVector3, _ c2: GLKVector3) -> GLKMatrix3 { GLKMatrix3(m00: c0.x, m01: c0.y, m02: c0.z, m10: c1.x, m11: c1.y, m12: c1.z, m20: c2.x, m21: c2.y, m22: c2.z) }
public func GLKMatrix3MakeWithRows(_ r0: GLKVector3, _ r1: GLKVector3, _ r2: GLKVector3) -> GLKMatrix3 { GLKMatrix3(m00: r0.x, m01: r1.x, m02: r2.x, m10: r0.y, m11: r1.y, m12: r2.y, m20: r0.z, m21: r1.z, m22: r2.z) }
public func GLKMatrix3Transpose(_ a: GLKMatrix3) -> GLKMatrix3 { GLKMatrix3(m00: a.m00, m01: a.m10, m02: a.m20, m10: a.m01, m11: a.m11, m12: a.m21, m20: a.m02, m21: a.m12, m22: a.m22) }
public func GLKMatrix3Add(_ a: GLKMatrix3, _ b: GLKMatrix3) -> GLKMatrix3 { GLKMatrix3(m00: a.m00 + b.m00, m01: a.m01 + b.m01, m02: a.m02 + b.m02, m10: a.m10 + b.m10, m11: a.m11 + b.m11, m12: a.m12 + b.m12, m20: a.m20 + b.m20, m21: a.m21 + b.m21, m22: a.m22 + b.m22) }
public func GLKMatrix3Subtract(_ a: GLKMatrix3, _ b: GLKMatrix3) -> GLKMatrix3 { GLKMatrix3(m00: a.m00 - b.m00, m01: a.m01 - b.m01, m02: a.m02 - b.m02, m10: a.m10 - b.m10, m11: a.m11 - b.m11, m12: a.m12 - b.m12, m20: a.m20 - b.m20, m21: a.m21 - b.m21, m22: a.m22 - b.m22) }
public func GLKMatrix3Multiply(_ a: GLKMatrix3, _ b: GLKMatrix3) -> GLKMatrix3 {
    GLKMatrix3(m00: a.m00 * b.m00 + a.m10 * b.m01 + a.m20 * b.m02, m01: a.m01 * b.m00 + a.m11 * b.m01 + a.m21 * b.m02, m02: a.m02 * b.m00 + a.m12 * b.m01 + a.m22 * b.m02,
        m10: a.m00 * b.m10 + a.m10 * b.m11 + a.m20 * b.m12, m11: a.m01 * b.m10 + a.m11 * b.m11 + a.m21 * b.m12, m12: a.m02 * b.m10 + a.m12 * b.m11 + a.m22 * b.m12,
        m20: a.m00 * b.m20 + a.m10 * b.m21 + a.m20 * b.m22, m21: a.m01 * b.m20 + a.m11 * b.m21 + a.m21 * b.m22, m22: a.m02 * b.m20 + a.m12 * b.m21 + a.m22 * b.m22)
}
public func GLKMatrix3MultiplyVector3(_ a: GLKMatrix3, _ v: GLKVector3) -> GLKVector3 { GLKVector3(x: a.m00 * v.x + a.m10 * v.y + a.m20 * v.z, y: a.m01 * v.x + a.m11 * v.y + a.m21 * v.z, z: a.m02 * v.x + a.m12 * v.y + a.m22 * v.z) }
public func GLKMatrix3GetRow(_ a: GLKMatrix3, _ r: Int32) -> GLKVector3 { let t = GLKMatrix3Transpose(a); return GLKMatrix3GetColumn(t, r) }
public func GLKMatrix3GetColumn(_ a: GLKMatrix3, _ i: Int32) -> GLKVector3 { i == 0 ? GLKVector3(x: a.m00, y: a.m01, z: a.m02) : i == 1 ? GLKVector3(x: a.m10, y: a.m11, z: a.m12) : GLKVector3(x: a.m20, y: a.m21, z: a.m22) }
public func GLKMatrix3MakeScale(_ x: Float, _ y: Float, _ z: Float) -> GLKMatrix3 { GLKMatrix3(m00: x, m01: 0, m02: 0, m10: 0, m11: y, m12: 0, m20: 0, m21: 0, m22: z) }
public func GLKMatrix3Scale(_ m: GLKMatrix3, _ x: Float, _ y: Float, _ z: Float) -> GLKMatrix3 { GLKMatrix3Multiply(m, GLKMatrix3MakeScale(x, y, z)) }
public func GLKMatrix3ScaleWithVector3(_ m: GLKMatrix3, _ v: GLKVector3) -> GLKMatrix3 { GLKMatrix3Scale(m, v.x, v.y, v.z) }
public func GLKMatrix3ScaleWithVector4(_ m: GLKMatrix3, _ v: GLKVector4) -> GLKMatrix3 { GLKMatrix3Scale(m, v.x, v.y, v.z) }
public func GLKMatrix3MakeXRotation(_ r: Float) -> GLKMatrix3 { let c = cosf(r), s = sinf(r); return GLKMatrix3(m00: 1, m01: 0, m02: 0, m10: 0, m11: c, m12: s, m20: 0, m21: -s, m22: c) }
public func GLKMatrix3RotateX(_ m: GLKMatrix3, _ r: Float) -> GLKMatrix3 { GLKMatrix3Multiply(m, GLKMatrix3MakeXRotation(r)) }
public func GLKMatrix3MakeYRotation(_ r: Float) -> GLKMatrix3 { let c = cosf(r), s = sinf(r); return GLKMatrix3(m00: c, m01: 0, m02: -s, m10: 0, m11: 1, m12: 0, m20: s, m21: 0, m22: c) }
public func GLKMatrix3RotateY(_ m: GLKMatrix3, _ r: Float) -> GLKMatrix3 { GLKMatrix3Multiply(m, GLKMatrix3MakeYRotation(r)) }
public func GLKMatrix3MakeZRotation(_ r: Float) -> GLKMatrix3 { let c = cosf(r), s = sinf(r); return GLKMatrix3(m00: c, m01: s, m02: 0, m10: -s, m11: c, m12: 0, m20: 0, m21: 0, m22: 1) }
public func GLKMatrix3RotateZ(_ m: GLKMatrix3, _ r: Float) -> GLKMatrix3 { GLKMatrix3Multiply(m, GLKMatrix3MakeZRotation(r)) }
public func GLKMatrix3MakeRotation(_ r: Float, _ x: Float, _ y: Float, _ z: Float) -> GLKMatrix3 {
    let v = GLKVector3Normalize(GLKVector3(x: x, y: y, z: z)), c = cosf(r), p = 1 - c, s = sinf(r)
    return GLKMatrix3(m00: c + p * v.x * v.x, m01: p * v.x * v.y + v.z * s, m02: p * v.x * v.z - v.y * s, m10: p * v.x * v.y - v.z * s, m11: c + p * v.y * v.y, m12: p * v.y * v.z + v.x * s, m20: p * v.x * v.z + v.y * s, m21: p * v.y * v.z - v.x * s, m22: c + p * v.z * v.z)
}
public func GLKMatrix3Rotate(_ m: GLKMatrix3, _ r: Float, _ x: Float, _ y: Float, _ z: Float) -> GLKMatrix3 { GLKMatrix3Multiply(m, GLKMatrix3MakeRotation(r, x, y, z)) }
public func GLKMatrix3RotateWithVector3(_ m: GLKMatrix3, _ r: Float, _ v: GLKVector3) -> GLKMatrix3 { GLKMatrix3Rotate(m, r, v.x, v.y, v.z) }
public func GLKMatrix3MakeWithQuaternion(_ q: GLKQuaternion) -> GLKMatrix3 {
    let n = GLKQuaternionNormalize(q), x = n.x, y = n.y, z = n.z, w = n.w
    return GLKMatrix3(m00: 1 - 2 * (y * y + z * z), m01: 2 * (x * y + w * z), m02: 2 * (x * z - w * y), m10: 2 * (x * y - w * z), m11: 1 - 2 * (x * x + z * z), m12: 2 * (y * z + w * x), m20: 2 * (x * z + w * y), m21: 2 * (y * z - w * x), m22: 1 - 2 * (x * x + y * y))
}
public func GLKMatrix3Invert(_ a: GLKMatrix3, _ isInvertible: UnsafeMutablePointer<Bool>?) -> GLKMatrix3 {
    var m: [[Float]] = [[a.m00, a.m01, a.m02, 1, 0, 0], [a.m10, a.m11, a.m12, 0, 1, 0], [a.m20, a.m21, a.m22, 0, 0, 1]]
    guard _solve(&m) else { isInvertible?.pointee = false; return GLKMatrix3Identity }
    isInvertible?.pointee = true
    return GLKMatrix3(m00: m[0][3], m01: m[0][4], m02: m[0][5], m10: m[1][3], m11: m[1][4], m12: m[1][5], m20: m[2][3], m21: m[2][4], m22: m[2][5])
}
public func GLKMatrix3InvertAndTranspose(_ a: GLKMatrix3, _ isInvertible: UnsafeMutablePointer<Bool>?) -> GLKMatrix3 { GLKMatrix3Transpose(GLKMatrix3Invert(a, isInvertible)) }
public func NSStringFromGLKMatrix3(_ a: GLKMatrix3) -> String { "{" + (0..<3).map { NSStringFromGLKVector3(GLKMatrix3GetRow(a, $0)) }.joined(separator: ", ") + "}" }

@_foreign public struct GLKMatrix4: Sendable {
    public var m00: Float, m01: Float, m02: Float, m03: Float, m10: Float, m11: Float, m12: Float, m13: Float, m20: Float, m21: Float, m22: Float, m23: Float, m30: Float, m31: Float, m32: Float, m33: Float
    public init() { self.init(m00: 0, m01: 0, m02: 0, m03: 0, m10: 0, m11: 0, m12: 0, m13: 0, m20: 0, m21: 0, m22: 0, m23: 0, m30: 0, m31: 0, m32: 0, m33: 0) }
    public init(m00: Float, m01: Float, m02: Float, m03: Float, m10: Float, m11: Float, m12: Float, m13: Float, m20: Float, m21: Float, m22: Float, m23: Float, m30: Float, m31: Float, m32: Float, m33: Float) { self.m00 = m00; self.m01 = m01; self.m02 = m02; self.m03 = m03; self.m10 = m10; self.m11 = m11; self.m12 = m12; self.m13 = m13; self.m20 = m20; self.m21 = m21; self.m22 = m22; self.m23 = m23; self.m30 = m30; self.m31 = m31; self.m32 = m32; self.m33 = m33 }
    public init(m: (Float, Float, Float, Float, Float, Float, Float, Float, Float, Float, Float, Float, Float, Float, Float, Float)) { (m00, m01, m02, m03, m10, m11, m12, m13, m20, m21, m22, m23, m30, m31, m32, m33) = m }
    public var m: (Float, Float, Float, Float, Float, Float, Float, Float, Float, Float, Float, Float, Float, Float, Float, Float) { get { (m00, m01, m02, m03, m10, m11, m12, m13, m20, m21, m22, m23, m30, m31, m32, m33) } set { (m00, m01, m02, m03, m10, m11, m12, m13, m20, m21, m22, m23, m30, m31, m32, m33) = newValue } }
}
public let GLKMatrix4Identity = GLKMatrix4(m00: 1, m01: 0, m02: 0, m03: 0, m10: 0, m11: 1, m12: 0, m13: 0, m20: 0, m21: 0, m22: 1, m23: 0, m30: 0, m31: 0, m32: 0, m33: 1)
public func GLKMatrix4Make(_ m00: Float, _ m01: Float, _ m02: Float, _ m03: Float, _ m10: Float, _ m11: Float, _ m12: Float, _ m13: Float, _ m20: Float, _ m21: Float, _ m22: Float, _ m23: Float, _ m30: Float, _ m31: Float, _ m32: Float, _ m33: Float) -> GLKMatrix4 { GLKMatrix4(m00: m00, m01: m01, m02: m02, m03: m03, m10: m10, m11: m11, m12: m12, m13: m13, m20: m20, m21: m21, m22: m22, m23: m23, m30: m30, m31: m31, m32: m32, m33: m33) }
public func GLKMatrix4MakeAndTranspose(_ m00: Float, _ m01: Float, _ m02: Float, _ m03: Float, _ m10: Float, _ m11: Float, _ m12: Float, _ m13: Float, _ m20: Float, _ m21: Float, _ m22: Float, _ m23: Float, _ m30: Float, _ m31: Float, _ m32: Float, _ m33: Float) -> GLKMatrix4 { GLKMatrix4(m00: m00, m01: m10, m02: m20, m03: m30, m10: m01, m11: m11, m12: m21, m13: m31, m20: m02, m21: m12, m22: m22, m23: m32, m30: m03, m31: m13, m32: m23, m33: m33) }
public func GLKMatrix4MakeWithArray(_ v: UnsafeMutablePointer<Float>) -> GLKMatrix4 { GLKMatrix4(m00: v[0], m01: v[1], m02: v[2], m03: v[3], m10: v[4], m11: v[5], m12: v[6], m13: v[7], m20: v[8], m21: v[9], m22: v[10], m23: v[11], m30: v[12], m31: v[13], m32: v[14], m33: v[15]) }
public func GLKMatrix4MakeWithArrayAndTranspose(_ v: UnsafeMutablePointer<Float>) -> GLKMatrix4 { GLKMatrix4Transpose(GLKMatrix4MakeWithArray(v)) }
public func GLKMatrix4MakeWithColumns(_ c0: GLKVector4, _ c1: GLKVector4, _ c2: GLKVector4, _ c3: GLKVector4) -> GLKMatrix4 { GLKMatrix4(m00: c0.x, m01: c0.y, m02: c0.z, m03: c0.w, m10: c1.x, m11: c1.y, m12: c1.z, m13: c1.w, m20: c2.x, m21: c2.y, m22: c2.z, m23: c2.w, m30: c3.x, m31: c3.y, m32: c3.z, m33: c3.w) }
public func GLKMatrix4MakeWithRows(_ r0: GLKVector4, _ r1: GLKVector4, _ r2: GLKVector4, _ r3: GLKVector4) -> GLKMatrix4 { GLKMatrix4(m00: r0.x, m01: r1.x, m02: r2.x, m03: r3.x, m10: r0.y, m11: r1.y, m12: r2.y, m13: r3.y, m20: r0.z, m21: r1.z, m22: r2.z, m23: r3.z, m30: r0.w, m31: r1.w, m32: r2.w, m33: r3.w) }
public func GLKMatrix4Transpose(_ a: GLKMatrix4) -> GLKMatrix4 { GLKMatrix4(m00: a.m00, m01: a.m10, m02: a.m20, m03: a.m30, m10: a.m01, m11: a.m11, m12: a.m21, m13: a.m31, m20: a.m02, m21: a.m12, m22: a.m22, m23: a.m32, m30: a.m03, m31: a.m13, m32: a.m23, m33: a.m33) }
public func GLKMatrix4Add(_ a: GLKMatrix4, _ b: GLKMatrix4) -> GLKMatrix4 { GLKMatrix4(m00: a.m00 + b.m00, m01: a.m01 + b.m01, m02: a.m02 + b.m02, m03: a.m03 + b.m03, m10: a.m10 + b.m10, m11: a.m11 + b.m11, m12: a.m12 + b.m12, m13: a.m13 + b.m13, m20: a.m20 + b.m20, m21: a.m21 + b.m21, m22: a.m22 + b.m22, m23: a.m23 + b.m23, m30: a.m30 + b.m30, m31: a.m31 + b.m31, m32: a.m32 + b.m32, m33: a.m33 + b.m33) }
public func GLKMatrix4Subtract(_ a: GLKMatrix4, _ b: GLKMatrix4) -> GLKMatrix4 { GLKMatrix4(m00: a.m00 - b.m00, m01: a.m01 - b.m01, m02: a.m02 - b.m02, m03: a.m03 - b.m03, m10: a.m10 - b.m10, m11: a.m11 - b.m11, m12: a.m12 - b.m12, m13: a.m13 - b.m13, m20: a.m20 - b.m20, m21: a.m21 - b.m21, m22: a.m22 - b.m22, m23: a.m23 - b.m23, m30: a.m30 - b.m30, m31: a.m31 - b.m31, m32: a.m32 - b.m32, m33: a.m33 - b.m33) }
public func GLKMatrix4Multiply(_ a: GLKMatrix4, _ b: GLKMatrix4) -> GLKMatrix4 {
    GLKMatrix4(m00: a.m00 * b.m00 + a.m10 * b.m01 + a.m20 * b.m02 + a.m30 * b.m03, m01: a.m01 * b.m00 + a.m11 * b.m01 + a.m21 * b.m02 + a.m31 * b.m03, m02: a.m02 * b.m00 + a.m12 * b.m01 + a.m22 * b.m02 + a.m32 * b.m03, m03: a.m03 * b.m00 + a.m13 * b.m01 + a.m23 * b.m02 + a.m33 * b.m03,
        m10: a.m00 * b.m10 + a.m10 * b.m11 + a.m20 * b.m12 + a.m30 * b.m13, m11: a.m01 * b.m10 + a.m11 * b.m11 + a.m21 * b.m12 + a.m31 * b.m13, m12: a.m02 * b.m10 + a.m12 * b.m11 + a.m22 * b.m12 + a.m32 * b.m13, m13: a.m03 * b.m10 + a.m13 * b.m11 + a.m23 * b.m12 + a.m33 * b.m13,
        m20: a.m00 * b.m20 + a.m10 * b.m21 + a.m20 * b.m22 + a.m30 * b.m23, m21: a.m01 * b.m20 + a.m11 * b.m21 + a.m21 * b.m22 + a.m31 * b.m23, m22: a.m02 * b.m20 + a.m12 * b.m21 + a.m22 * b.m22 + a.m32 * b.m23, m23: a.m03 * b.m20 + a.m13 * b.m21 + a.m23 * b.m22 + a.m33 * b.m23,
        m30: a.m00 * b.m30 + a.m10 * b.m31 + a.m20 * b.m32 + a.m30 * b.m33, m31: a.m01 * b.m30 + a.m11 * b.m31 + a.m21 * b.m32 + a.m31 * b.m33, m32: a.m02 * b.m30 + a.m12 * b.m31 + a.m22 * b.m32 + a.m32 * b.m33, m33: a.m03 * b.m30 + a.m13 * b.m31 + a.m23 * b.m32 + a.m33 * b.m33)
}
public func GLKMatrix4MultiplyVector4(_ a: GLKMatrix4, _ v: GLKVector4) -> GLKVector4 { GLKVector4(x: a.m00 * v.x + a.m10 * v.y + a.m20 * v.z + a.m30 * v.w, y: a.m01 * v.x + a.m11 * v.y + a.m21 * v.z + a.m31 * v.w, z: a.m02 * v.x + a.m12 * v.y + a.m22 * v.z + a.m32 * v.w, w: a.m03 * v.x + a.m13 * v.y + a.m23 * v.z + a.m33 * v.w) }
public func GLKMatrix4GetRow(_ a: GLKMatrix4, _ r: Int32) -> GLKVector4 { let t = GLKMatrix4Transpose(a); return GLKMatrix4GetColumn(t, r) }
public func GLKMatrix4GetColumn(_ a: GLKMatrix4, _ i: Int32) -> GLKVector4 { i == 0 ? GLKVector4(x: a.m00, y: a.m01, z: a.m02, w: a.m03) : i == 1 ? GLKVector4(x: a.m10, y: a.m11, z: a.m12, w: a.m13) : i == 2 ? GLKVector4(x: a.m20, y: a.m21, z: a.m22, w: a.m23) : GLKVector4(x: a.m30, y: a.m31, z: a.m32, w: a.m33) }
public func GLKMatrix4MakeScale(_ x: Float, _ y: Float, _ z: Float) -> GLKMatrix4 { GLKMatrix4(m00: x, m01: 0, m02: 0, m03: 0, m10: 0, m11: y, m12: 0, m13: 0, m20: 0, m21: 0, m22: z, m23: 0, m30: 0, m31: 0, m32: 0, m33: 1) }
public func GLKMatrix4Scale(_ m: GLKMatrix4, _ x: Float, _ y: Float, _ z: Float) -> GLKMatrix4 { GLKMatrix4Multiply(m, GLKMatrix4MakeScale(x, y, z)) }
public func GLKMatrix4ScaleWithVector3(_ m: GLKMatrix4, _ v: GLKVector3) -> GLKMatrix4 { GLKMatrix4Scale(m, v.x, v.y, v.z) }
public func GLKMatrix4ScaleWithVector4(_ m: GLKMatrix4, _ v: GLKVector4) -> GLKMatrix4 { GLKMatrix4Scale(m, v.x, v.y, v.z) }
public func GLKMatrix4MakeXRotation(_ r: Float) -> GLKMatrix4 { let c = cosf(r), s = sinf(r); return GLKMatrix4(m00: 1, m01: 0, m02: 0, m03: 0, m10: 0, m11: c, m12: s, m13: 0, m20: 0, m21: -s, m22: c, m23: 0, m30: 0, m31: 0, m32: 0, m33: 1) }
public func GLKMatrix4RotateX(_ m: GLKMatrix4, _ r: Float) -> GLKMatrix4 { GLKMatrix4Multiply(m, GLKMatrix4MakeXRotation(r)) }
public func GLKMatrix4MakeYRotation(_ r: Float) -> GLKMatrix4 { let c = cosf(r), s = sinf(r); return GLKMatrix4(m00: c, m01: 0, m02: -s, m03: 0, m10: 0, m11: 1, m12: 0, m13: 0, m20: s, m21: 0, m22: c, m23: 0, m30: 0, m31: 0, m32: 0, m33: 1) }
public func GLKMatrix4RotateY(_ m: GLKMatrix4, _ r: Float) -> GLKMatrix4 { GLKMatrix4Multiply(m, GLKMatrix4MakeYRotation(r)) }
public func GLKMatrix4MakeZRotation(_ r: Float) -> GLKMatrix4 { let c = cosf(r), s = sinf(r); return GLKMatrix4(m00: c, m01: s, m02: 0, m03: 0, m10: -s, m11: c, m12: 0, m13: 0, m20: 0, m21: 0, m22: 1, m23: 0, m30: 0, m31: 0, m32: 0, m33: 1) }
public func GLKMatrix4RotateZ(_ m: GLKMatrix4, _ r: Float) -> GLKMatrix4 { GLKMatrix4Multiply(m, GLKMatrix4MakeZRotation(r)) }
public func GLKMatrix4MakeRotation(_ r: Float, _ x: Float, _ y: Float, _ z: Float) -> GLKMatrix4 {
    let v = GLKVector3Normalize(GLKVector3(x: x, y: y, z: z)), c = cosf(r), p = 1 - c, s = sinf(r)
    return GLKMatrix4(m00: c + p * v.x * v.x, m01: p * v.x * v.y + v.z * s, m02: p * v.x * v.z - v.y * s, m03: 0, m10: p * v.x * v.y - v.z * s, m11: c + p * v.y * v.y, m12: p * v.y * v.z + v.x * s, m13: 0, m20: p * v.x * v.z + v.y * s, m21: p * v.y * v.z - v.x * s, m22: c + p * v.z * v.z, m23: 0, m30: 0, m31: 0, m32: 0, m33: 1)
}
public func GLKMatrix4Rotate(_ m: GLKMatrix4, _ r: Float, _ x: Float, _ y: Float, _ z: Float) -> GLKMatrix4 { GLKMatrix4Multiply(m, GLKMatrix4MakeRotation(r, x, y, z)) }
public func GLKMatrix4RotateWithVector3(_ m: GLKMatrix4, _ r: Float, _ v: GLKVector3) -> GLKMatrix4 { GLKMatrix4Rotate(m, r, v.x, v.y, v.z) }
public func GLKMatrix4MakeWithQuaternion(_ q: GLKQuaternion) -> GLKMatrix4 {
    let n = GLKQuaternionNormalize(q), x = n.x, y = n.y, z = n.z, w = n.w
    return GLKMatrix4(m00: 1 - 2 * (y * y + z * z), m01: 2 * (x * y + w * z), m02: 2 * (x * z - w * y), m03: 0, m10: 2 * (x * y - w * z), m11: 1 - 2 * (x * x + z * z), m12: 2 * (y * z + w * x), m13: 0, m20: 2 * (x * z + w * y), m21: 2 * (y * z - w * x), m22: 1 - 2 * (x * x + y * y), m23: 0, m30: 0, m31: 0, m32: 0, m33: 1)
}
public func GLKMatrix4Invert(_ a: GLKMatrix4, _ isInvertible: UnsafeMutablePointer<Bool>?) -> GLKMatrix4 {
    var m: [[Float]] = [[a.m00, a.m01, a.m02, a.m03, 1, 0, 0, 0], [a.m10, a.m11, a.m12, a.m13, 0, 1, 0, 0], [a.m20, a.m21, a.m22, a.m23, 0, 0, 1, 0], [a.m30, a.m31, a.m32, a.m33, 0, 0, 0, 1]]
    guard _solve(&m) else { isInvertible?.pointee = false; return GLKMatrix4Identity }
    isInvertible?.pointee = true
    return GLKMatrix4(m00: m[0][4], m01: m[0][5], m02: m[0][6], m03: m[0][7], m10: m[1][4], m11: m[1][5], m12: m[1][6], m13: m[1][7], m20: m[2][4], m21: m[2][5], m22: m[2][6], m23: m[2][7], m30: m[3][4], m31: m[3][5], m32: m[3][6], m33: m[3][7])
}
public func GLKMatrix4InvertAndTranspose(_ a: GLKMatrix4, _ isInvertible: UnsafeMutablePointer<Bool>?) -> GLKMatrix4 { GLKMatrix4Transpose(GLKMatrix4Invert(a, isInvertible)) }
public func NSStringFromGLKMatrix4(_ a: GLKMatrix4) -> String { "{" + (0..<4).map { NSStringFromGLKVector4(GLKMatrix4GetRow(a, $0)) }.joined(separator: ", ") + "}" }

private func _solve(_ m: inout [[Float]]) -> Bool {
    let n = m.count
    for c in 0..<n {
        guard let p = (c..<n).max(by: { abs(m[$0][c]) < abs(m[$1][c]) }), m[p][c] != 0 else { return false }
        m.swapAt(c, p)
        let d = m[c][c]
        for k in 0..<2 * n { m[c][k] /= d }
        for r in 0..<n where r != c { let f = m[r][c]; if f != 0 { for k in 0..<2 * n { m[r][k] -= f * m[c][k] } } }
    }
    return true
}
public func GLKMatrix3MultiplyVector3Array(_ m: GLKMatrix3, _ v: UnsafeMutablePointer<GLKVector3>, _ n: Int) { for i in 0..<n { v[i] = GLKMatrix3MultiplyVector3(m, v[i]) } }
public func GLKMatrix4GetMatrix3(_ m: GLKMatrix4) -> GLKMatrix3 { GLKMatrix3(m00: m.m00, m01: m.m01, m02: m.m02, m10: m.m10, m11: m.m11, m12: m.m12, m20: m.m20, m21: m.m21, m22: m.m22) }
public func GLKMatrix4MakeTranslation(_ x: Float, _ y: Float, _ z: Float) -> GLKMatrix4 { var m = GLKMatrix4Identity; (m.m30, m.m31, m.m32) = (x, y, z); return m }
public func GLKMatrix4Translate(_ m: GLKMatrix4, _ x: Float, _ y: Float, _ z: Float) -> GLKMatrix4 { GLKMatrix4Multiply(m, GLKMatrix4MakeTranslation(x, y, z)) }
public func GLKMatrix4TranslateWithVector3(_ m: GLKMatrix4, _ v: GLKVector3) -> GLKMatrix4 { GLKMatrix4Translate(m, v.x, v.y, v.z) }
public func GLKMatrix4MultiplyVector3(_ m: GLKMatrix4, _ v: GLKVector3) -> GLKVector3 { let r = GLKMatrix4MultiplyVector4(m, GLKVector4(x: v.x, y: v.y, z: v.z, w: 0)); return GLKVector3(x: r.x, y: r.y, z: r.z) }
public func GLKMatrix4MultiplyVector3WithTranslation(_ m: GLKMatrix4, _ v: GLKVector3) -> GLKVector3 { let r = GLKMatrix4MultiplyVector4(m, GLKVector4(x: v.x, y: v.y, z: v.z, w: 1)); return GLKVector3(x: r.x, y: r.y, z: r.z) }
public func GLKMatrix4MultiplyAndProjectVector3(_ m: GLKMatrix4, _ v: GLKVector3) -> GLKVector3 { let r = GLKMatrix4MultiplyVector4(m, GLKVector4(x: v.x, y: v.y, z: v.z, w: 1)); return GLKVector3MultiplyScalar(GLKVector3(x: r.x, y: r.y, z: r.z), 1 / r.w) }
public func GLKMatrix4MakePerspective(_ fovy: Float, _ aspect: Float, _ near: Float, _ far: Float) -> GLKMatrix4 { let c = 1 / tanf(fovy / 2); var m = GLKMatrix4(); m.m00 = c / aspect; m.m11 = c; m.m22 = (far + near) / (near - far); m.m23 = -1; m.m32 = 2 * far * near / (near - far); return m }
public func GLKMatrix4MakeFrustum(_ l: Float, _ r: Float, _ b: Float, _ t: Float, _ near: Float, _ far: Float) -> GLKMatrix4 { var m = GLKMatrix4(); m.m00 = 2 * near / (r - l); m.m11 = 2 * near / (t - b); m.m20 = (r + l) / (r - l); m.m21 = (t + b) / (t - b); m.m22 = -(far + near) / (far - near); m.m23 = -1; m.m32 = -2 * far * near / (far - near); return m }
public func GLKMatrix4MakeOrtho(_ l: Float, _ r: Float, _ b: Float, _ t: Float, _ near: Float, _ far: Float) -> GLKMatrix4 { var m = GLKMatrix4Identity; m.m00 = 2 / (r - l); m.m11 = 2 / (t - b); m.m22 = -2 / (far - near); m.m30 = -(r + l) / (r - l); m.m31 = -(t + b) / (t - b); m.m32 = -(far + near) / (far - near); return m }
public func GLKMatrix4MakeLookAt(_ ex: Float, _ ey: Float, _ ez: Float, _ cx: Float, _ cy: Float, _ cz: Float, _ ux: Float, _ uy: Float, _ uz: Float) -> GLKMatrix4 {
    let e = GLKVector3(x: ex, y: ey, z: ez), n = GLKVector3Normalize(GLKVector3Subtract(e, GLKVector3(x: cx, y: cy, z: cz))), u = GLKVector3Normalize(GLKVector3CrossProduct(GLKVector3(x: ux, y: uy, z: uz), n)), v = GLKVector3CrossProduct(n, u)
    return GLKMatrix4(m00: u.x, m01: v.x, m02: n.x, m03: 0, m10: u.y, m11: v.y, m12: n.y, m13: 0, m20: u.z, m21: v.z, m22: n.z, m23: 0, m30: -GLKVector3DotProduct(u, e), m31: -GLKVector3DotProduct(v, e), m32: -GLKVector3DotProduct(n, e), m33: 1)
}
public func GLKMathProject(_ o: GLKVector3, _ model: GLKMatrix4, _ projection: GLKMatrix4, _ viewport: UnsafeMutablePointer<Int32>) -> GLKVector3 { let p = GLKMatrix4MultiplyAndProjectVector3(GLKMatrix4Multiply(projection, model), o); return GLKVector3(x: Float(viewport[0]) + Float(viewport[2]) * (p.x + 1) / 2, y: Float(viewport[1]) + Float(viewport[3]) * (p.y + 1) / 2, z: (p.z + 1) / 2) }
public func GLKMathUnproject(_ w: GLKVector3, _ model: GLKMatrix4, _ projection: GLKMatrix4, _ viewport: UnsafeMutablePointer<Int32>, _ ok: UnsafeMutablePointer<Bool>?) -> GLKVector3 {
    var can = false
    let i = GLKMatrix4Invert(GLKMatrix4Multiply(projection, model), &can)
    ok?.pointee = can
    return can ? GLKMatrix4MultiplyAndProjectVector3(i, GLKVector3(x: (w.x - Float(viewport[0])) / Float(viewport[2]) * 2 - 1, y: (w.y - Float(viewport[1])) / Float(viewport[3]) * 2 - 1, z: w.z * 2 - 1)) : GLKVector3()
}

// MARK: Turns

@_foreign public struct GLKQuaternion: Sendable {
    public var x: Float, y: Float, z: Float, w: Float
    public init() { (x, y, z, w) = (0, 0, 0, 0) }
    public init(x: Float, y: Float, z: Float, w: Float) { self.x = x; self.y = y; self.z = z; self.w = w }
    public init(v: GLKVector3, s: Float) { (x, y, z, w) = (v.x, v.y, v.z, s) }
    public init(q: (Float, Float, Float, Float)) { (x, y, z, w) = q }
    public var v: GLKVector3 { get { GLKVector3(x: x, y: y, z: z) } set { (x, y, z) = (newValue.x, newValue.y, newValue.z) } }
    public var s: Float { get { w } set { w = newValue } }
    public var q: (Float, Float, Float, Float) { get { (x, y, z, w) } set { (x, y, z, w) = newValue } }
}
public let GLKQuaternionIdentity = GLKQuaternion(x: 0, y: 0, z: 0, w: 1)
public func GLKQuaternionMake(_ x: Float, _ y: Float, _ z: Float, _ w: Float) -> GLKQuaternion { GLKQuaternion(x: x, y: y, z: z, w: w) }
public func GLKQuaternionMakeWithVector3(_ v: GLKVector3, _ s: Float) -> GLKQuaternion { GLKQuaternion(v: v, s: s) }
public func GLKQuaternionMakeWithArray(_ v: UnsafeMutablePointer<Float>) -> GLKQuaternion { GLKQuaternion(x: v[0], y: v[1], z: v[2], w: v[3]) }
public func GLKQuaternionMakeWithAngleAndAxis(_ r: Float, _ x: Float, _ y: Float, _ z: Float) -> GLKQuaternion { let s = sinf(r / 2); return GLKQuaternion(x: s * x, y: s * y, z: s * z, w: cosf(r / 2)) }
public func GLKQuaternionMakeWithAngleAndVector3Axis(_ r: Float, _ v: GLKVector3) -> GLKQuaternion { GLKQuaternionMakeWithAngleAndAxis(r, v.x, v.y, v.z) }
public func GLKQuaternionMakeWithMatrix4(_ m: GLKMatrix4) -> GLKQuaternion { GLKQuaternionMakeWithMatrix3(GLKMatrix4GetMatrix3(m)) }
public func GLKQuaternionMakeWithMatrix3(_ m: GLKMatrix3) -> GLKQuaternion {
    let t = m.m00 + m.m11 + m.m22
    if t > 0 { let s = (t + 1).squareRoot() * 2; return GLKQuaternion(x: (m.m12 - m.m21) / s, y: (m.m20 - m.m02) / s, z: (m.m01 - m.m10) / s, w: s / 4) }
    if m.m00 > m.m11 && m.m00 > m.m22 { let s = (1 + m.m00 - m.m11 - m.m22).squareRoot() * 2; return GLKQuaternion(x: s / 4, y: (m.m10 + m.m01) / s, z: (m.m20 + m.m02) / s, w: (m.m12 - m.m21) / s) }
    if m.m11 > m.m22 { let s = (1 + m.m11 - m.m00 - m.m22).squareRoot() * 2; return GLKQuaternion(x: (m.m10 + m.m01) / s, y: s / 4, z: (m.m21 + m.m12) / s, w: (m.m20 - m.m02) / s) }
    let s = (1 + m.m22 - m.m00 - m.m11).squareRoot() * 2
    return GLKQuaternion(x: (m.m20 + m.m02) / s, y: (m.m21 + m.m12) / s, z: s / 4, w: (m.m01 - m.m10) / s)
}
public func GLKQuaternionAngle(_ q: GLKQuaternion) -> Float { 2 * acosf(max(-1, min(1, GLKQuaternionNormalize(q).w))) }
public func GLKQuaternionAxis(_ q: GLKQuaternion) -> GLKVector3 { let n = GLKQuaternionNormalize(q), s = (1 - n.w * n.w).squareRoot(); return s < 1e-6 ? GLKVector3(x: 0, y: 0, z: 0) : GLKVector3(x: n.x / s, y: n.y / s, z: n.z / s) }
public func GLKQuaternionAdd(_ a: GLKQuaternion, _ b: GLKQuaternion) -> GLKQuaternion { GLKQuaternion(x: a.x + b.x, y: a.y + b.y, z: a.z + b.z, w: a.w + b.w) }
public func GLKQuaternionSubtract(_ a: GLKQuaternion, _ b: GLKQuaternion) -> GLKQuaternion { GLKQuaternion(x: a.x - b.x, y: a.y - b.y, z: a.z - b.z, w: a.w - b.w) }
public func GLKQuaternionMultiply(_ a: GLKQuaternion, _ b: GLKQuaternion) -> GLKQuaternion { GLKQuaternion(x: a.w * b.x + a.x * b.w + a.y * b.z - a.z * b.y, y: a.w * b.y + a.y * b.w + a.z * b.x - a.x * b.z, z: a.w * b.z + a.z * b.w + a.x * b.y - a.y * b.x, w: a.w * b.w - a.x * b.x - a.y * b.y - a.z * b.z) }
public func GLKQuaternionLength(_ q: GLKQuaternion) -> Float { (q.x * q.x + q.y * q.y + q.z * q.z + q.w * q.w).squareRoot() }
public func GLKQuaternionConjugate(_ q: GLKQuaternion) -> GLKQuaternion { GLKQuaternion(x: -q.x, y: -q.y, z: -q.z, w: q.w) }
public func GLKQuaternionInvert(_ q: GLKQuaternion) -> GLKQuaternion { let l = 1 / (q.x * q.x + q.y * q.y + q.z * q.z + q.w * q.w); return GLKQuaternion(x: -q.x * l, y: -q.y * l, z: -q.z * l, w: q.w * l) }
public func GLKQuaternionNormalize(_ q: GLKQuaternion) -> GLKQuaternion { let l = 1 / GLKQuaternionLength(q); return GLKQuaternion(x: q.x * l, y: q.y * l, z: q.z * l, w: q.w * l) }
public func GLKQuaternionRotateVector3(_ q: GLKQuaternion, _ v: GLKVector3) -> GLKVector3 { GLKQuaternionMultiply(GLKQuaternionMultiply(q, GLKQuaternion(v: v, s: 0)), GLKQuaternionInvert(q)).v }
public func GLKQuaternionRotateVector4(_ q: GLKQuaternion, _ v: GLKVector4) -> GLKVector4 { GLKVector4MakeWithVector3(GLKQuaternionRotateVector3(q, GLKVector3(x: v.x, y: v.y, z: v.z)), v.w) }
public func GLKQuaternionSlerp(_ a: GLKQuaternion, _ b: GLKQuaternion, _ t: Float) -> GLKQuaternion {
    var c = a.x * b.x + a.y * b.y + a.z * b.z + a.w * b.w, s: Float = 1
    if c < 0 { (c, s) = (-c, -1) }
    guard c < 0.9999 else { return GLKQuaternionNormalize(GLKQuaternion(x: a.x + (s * b.x - a.x) * t, y: a.y + (s * b.y - a.y) * t, z: a.z + (s * b.z - a.z) * t, w: a.w + (s * b.w - a.w) * t)) }
    let o = acosf(c), p = sinf((1 - t) * o) / sinf(o), q = s * sinf(t * o) / sinf(o)
    return GLKQuaternion(x: p * a.x + q * b.x, y: p * a.y + q * b.y, z: p * a.z + q * b.z, w: p * a.w + q * b.w)
}
public func NSStringFromGLKQuaternion(_ q: GLKQuaternion) -> String { NSStringFromGLKVector4(GLKVector4(x: q.x, y: q.y, z: q.z, w: q.w)) }

/// The matrices that are saved and put back
public final class GLKMatrixStack { fileprivate var all = [GLKMatrix4Identity] }
public func GLKMatrixStackCreate(_ a: CFAllocator?) -> Unmanaged<GLKMatrixStack>? { .passRetained(GLKMatrixStack()) }
public func GLKMatrixStackPush(_ s: GLKMatrixStack) { s.all.append(s.all.last!) }
public func GLKMatrixStackPop(_ s: GLKMatrixStack) { if s.all.count > 1 { s.all.removeLast() } }
public func GLKMatrixStackSize(_ s: GLKMatrixStack) -> Int32 { Int32(s.all.count) }
public func GLKMatrixStackLoadMatrix4(_ s: GLKMatrixStack, _ m: GLKMatrix4) { s.all[s.all.count - 1] = m }
public func GLKMatrixStackGetMatrix4(_ s: GLKMatrixStack) -> GLKMatrix4 { s.all.last! }
public func GLKMatrixStackMultiplyMatrix4(_ s: GLKMatrixStack, _ m: GLKMatrix4) { s.all[s.all.count - 1] = GLKMatrix4Multiply(s.all.last!, m) }
public func GLKMatrixStackTranslate(_ s: GLKMatrixStack, _ x: Float, _ y: Float, _ z: Float) { s.all[s.all.count - 1] = GLKMatrix4Translate(s.all.last!, x, y, z) }
public func GLKMatrixStackScale(_ s: GLKMatrixStack, _ x: Float, _ y: Float, _ z: Float) { s.all[s.all.count - 1] = GLKMatrix4Scale(s.all.last!, x, y, z) }
public func GLKMatrixStackRotate(_ s: GLKMatrixStack, _ r: Float, _ x: Float, _ y: Float, _ z: Float) { s.all[s.all.count - 1] = GLKMatrix4Rotate(s.all.last!, r, x, y, z) }

// MARK: What draws

@MainActor public protocol GLKViewDelegate: NSObjectProtocol { func glkView(_ v: GLKView, drawIn r: CGRect) }
open class GLKView: UIView {
    open weak var delegate: (any GLKViewDelegate)?
    open var drawableWidth: Int { Int(bounds.width * contentScaleFactor) }
    open var drawableHeight: Int { Int(bounds.height * contentScaleFactor) }
    open var enableSetNeedsDisplay = true
    open func bindDrawable() { unready("OpenGL") }
    open func display() { unready("OpenGL") }
    open func deleteDrawable() {}
    open override func draw(_ r: CGRect) { unready("OpenGL") }
}
open class GLKViewController: UIViewController, GLKViewDelegate {
    open var preferredFramesPerSecond = 30, isPaused = false
    open override func loadView() { view = GLKView() }
    open func glkView(_ v: GLKView, drawIn r: CGRect) {}
}
