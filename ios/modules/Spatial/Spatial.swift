@_exported import CoreGraphics
import Foundation
@_exported import simd

// Places, ways, sizes and turns in space, in whole numbers of a double's precision.

public protocol Primitive3D: Codable, Equatable, Sendable {
    static var zero: Self { get }
    static var infinity: Self { get }
    var isFinite: Bool { get }
    var isNaN: Bool { get }
    var isZero: Bool { get }
    func applying(_ t: AffineTransform3D) -> Self
    func applying(_ t: ProjectiveTransform3D) -> Self
    func applying(_ p: Pose3D) -> Self
    func unapplying(_ p: Pose3D) -> Self
    func applying(_ p: ScaledPose3D) -> Self
    func unapplying(_ p: ScaledPose3D) -> Self
}
extension Primitive3D {
    public func applying(_ p: Pose3D) -> Self { applying(AffineTransform3D(pose: p)) }
    public func unapplying(_ p: Pose3D) -> Self { applying(p.inverse) }
    public func applying(_ p: ScaledPose3D) -> Self { applying(AffineTransform3D(scaledPose: p)) }
    public func unapplying(_ p: ScaledPose3D) -> Self { applying(p.inverse) }
}
public protocol Translatable3D { func translated(by v: Vector3D) -> Self }
public protocol Rotatable3D { func rotated(by r: Rotation3D) -> Self; func rotated(by q: simd_quatd) -> Self }
extension Rotatable3D { public func rotated(by q: simd_quatd) -> Self { rotated(by: Rotation3D(quaternion: q)) } }
public protocol Scalable3D { func scaledBy(x: Double, y: Double, z: Double) -> Self; func scaled(by s: Size3D) -> Self; func uniformlyScaled(by s: Double) -> Self }
extension Scalable3D { public func scaled(by s: Size3D) -> Self { scaledBy(x: s.width, y: s.height, z: s.depth) }; public func uniformlyScaled(by s: Double) -> Self { scaledBy(x: s, y: s, z: s) } }
public protocol Shearable3D { func sheared(_ s: AxisWithFactors) -> Self }
public protocol Volumetric { var size: Size3D { get }; func contains(point: Point3D) -> Bool }

public struct Axis3D: OptionSet, Hashable, Sendable { public let rawValue: UInt32; public init(rawValue: UInt32) { self.rawValue = rawValue }; public static let x = Self(rawValue: 1), y = Self(rawValue: 2), z = Self(rawValue: 4) }
public enum AxisWithFactors: Hashable, Sendable {
    case xAxis(yShearFactor: Double, zShearFactor: Double), yAxis(xShearFactor: Double, zShearFactor: Double), zAxis(xShearFactor: Double, yShearFactor: Double)
    var matrix: simd_double3x3 {
        switch self {
        case .xAxis(let y, let z): simd_double3x3(SIMD3(1, 0, 0), SIMD3(y, 1, 0), SIMD3(z, 0, 1))
        case .yAxis(let x, let z): simd_double3x3(SIMD3(1, x, 0), SIMD3(0, 1, 0), SIMD3(0, z, 1))
        case .zAxis(let x, let y): simd_double3x3(SIMD3(1, 0, x), SIMD3(0, 1, y), SIMD3(0, 0, 1))
        }
    }
}

/// Three numbers, whatever they stand for
public protocol _Three: Hashable, Codable, Sendable { init(_ v: simd_double3); var vector: simd_double3 { get set } }
extension _Three {
    public var isFinite: Bool { vector.x.isFinite && vector.y.isFinite && vector.z.isFinite }
    public var isNaN: Bool { vector.x.isNaN || vector.y.isNaN || vector.z.isNaN }
    public var isZero: Bool { vector == simd_double3() }
    public static prefix func - (a: Self) -> Self { Self(-a.vector) }
    public static func * (a: Self, k: Double) -> Self { Self(a.vector * k) }
    public static func * (k: Double, a: Self) -> Self { Self(a.vector * k) }
    public static func / (a: Self, k: Double) -> Self { Self(a.vector / k) }
    public static func *= (a: inout Self, k: Double) { a.vector *= k }
    public static func /= (a: inout Self, k: Double) { a.vector /= k }
    public func isApproximatelyEqual(to o: Self, tolerance t: Double = Double.ulpOfOne.squareRoot()) -> Bool { let d = simd_abs(vector - o.vector); return d.x <= t && d.y <= t && d.z <= t }
}

public struct Point3D: _Three, Primitive3D, Translatable3D, Rotatable3D, Scalable3D, Shearable3D, ExpressibleByArrayLiteral {
    public var x: Double, y: Double, z: Double
    public static let zero = Point3D(), infinity = Point3D(x: Double.infinity, y: .infinity, z: .infinity), one = Point3D(x: 1, y: 1, z: 1)
    public init() { (x, y, z) = (0, 0, 0) }
    public init(x: Double = 0, y: Double = 0, z: Double = 0) { (self.x, self.y, self.z) = (x, y, z) }
    public init<F: BinaryFloatingPoint>(x: F, y: F, z: F) { self.init(x: Double(x), y: Double(y), z: Double(z)) }
    public init(_ v: simd_double3) { (x, y, z) = (v.x, v.y, v.z) }
    public init(_ v: simd_float3) { self.init(simd_double3(v)) }
    public init(_ v: Vector3D) { self.init(v.vector) }
    public init(_ s: Size3D) { self.init(s.vector) }
    public init(_ c: SphericalCoordinates3D) { let s = sin(c.inclination.radians) * c.radius; self.init(x: s * sin(c.azimuth.radians), y: cos(c.inclination.radians) * c.radius, z: s * cos(c.azimuth.radians)) }
    public init(arrayLiteral e: Double...) { self.init(x: e[0], y: e[1], z: e[2]) }
    public var vector: simd_double3 { get { simd_double3(x, y, z) } set { self = Self(newValue) } }
    public func distance(to o: Point3D) -> Double { simd_distance(vector, o.vector) }
    public func clamped(to r: Rect3D) -> Point3D { Point3D(simd_clamp(vector, r.min.vector, r.max.vector)) }
    public func applying(_ t: AffineTransform3D) -> Point3D { let v = t.matrix4x4 * simd_double4(vector, 1); return Point3D(x: v.x, y: v.y, z: v.z) }
    public func applying(_ t: ProjectiveTransform3D) -> Point3D { let v = t.matrix * simd_double4(vector, 1); return Point3D(x: v.x / v.w, y: v.y / v.w, z: v.z / v.w) }
    public func translated(by v: Vector3D) -> Point3D { self + v }
    public func rotated(by r: Rotation3D) -> Point3D { Point3D(r.quaternion.act(vector)) }
    public func rotated(by r: Rotation3D, around p: Point3D) -> Point3D { p + (self - p).rotated(by: r) }
    public func scaledBy(x: Double = 1, y: Double = 1, z: Double = 1) -> Point3D { Point3D(x: self.x * x, y: self.y * y, z: self.z * z) }
    public func sheared(_ s: AxisWithFactors) -> Point3D { Point3D(s.matrix * vector) }
    public static func + (a: Point3D, v: Vector3D) -> Point3D { Point3D(a.vector + v.vector) }
    public static func + (a: Point3D, v: Size3D) -> Point3D { Point3D(a.vector + v.vector) }
    public static func - (a: Point3D, v: Vector3D) -> Point3D { Point3D(a.vector - v.vector) }
    public static func - (a: Point3D, v: Size3D) -> Point3D { Point3D(a.vector - v.vector) }
    public static func - (a: Point3D, b: Point3D) -> Vector3D { Vector3D(a.vector - b.vector) }
    public static func += (a: inout Point3D, v: Vector3D) { a = a + v }
    public static func -= (a: inout Point3D, v: Vector3D) { a = a - v }
    public static func * (t: AffineTransform3D, p: Point3D) -> Point3D { p.applying(t) }
    public static func * (t: Pose3D, p: Point3D) -> Point3D { p.applying(t) }
}
extension Point3D: CustomStringConvertible { public var description: String { "(x: \(x), y: \(y), z: \(z))" } }

public struct Vector3D: _Three, Primitive3D, Rotatable3D, Scalable3D, Shearable3D, ExpressibleByArrayLiteral {
    public var x: Double, y: Double, z: Double
    public static let zero = Vector3D(), infinity = Vector3D(x: Double.infinity, y: .infinity, z: .infinity), one = Vector3D(x: 1, y: 1, z: 1), forward = Vector3D(x: 0, y: 0, z: 1), up = Vector3D(x: 0, y: 1, z: 0), right = Vector3D(x: 1, y: 0, z: 0)
    public init() { (x, y, z) = (0, 0, 0) }
    public init(x: Double = 0, y: Double = 0, z: Double = 0) { (self.x, self.y, self.z) = (x, y, z) }
    public init<F: BinaryFloatingPoint>(x: F, y: F, z: F) { self.init(x: Double(x), y: Double(y), z: Double(z)) }
    public init(_ v: simd_double3) { (x, y, z) = (v.x, v.y, v.z) }
    public init(_ v: simd_float3) { self.init(simd_double3(v)) }
    public init(_ p: Point3D) { self.init(p.vector) }
    public init(_ s: Size3D) { self.init(s.vector) }
    public init(_ a: RotationAxis3D) { self.init(a.vector) }
    public init(_ c: SphericalCoordinates3D) { self.init(Point3D(c)) }
    public init(arrayLiteral e: Double...) { self.init(x: e[0], y: e[1], z: e[2]) }
    public var vector: simd_double3 { get { simd_double3(x, y, z) } set { self = Self(newValue) } }
    public var length: Double { simd_length(vector) }
    public var lengthSquared: Double { simd_length_squared(vector) }
    public var normalized: Vector3D { length > 0 ? self / length : self }
    public mutating func normalize() { self = normalized }
    public func dot(_ o: Vector3D) -> Double { simd_dot(vector, o.vector) }
    public func cross(_ o: Vector3D) -> Vector3D { Vector3D(simd_cross(vector, o.vector)) }
    public func angle(to o: Vector3D) -> Angle2D { .radians(atan2(cross(o).length, dot(o))) }
    public func rotation(to o: Vector3D) -> Rotation3D { Rotation3D(quaternion: simd_quatd(from: normalized.vector, to: o.normalized.vector)) }
    public func projected(_ o: Vector3D) -> Vector3D { o * (dot(o) / o.lengthSquared) }
    public func reflected(_ n: Vector3D) -> Vector3D { self - n * (2 * dot(n)) }
    public func applying(_ t: AffineTransform3D) -> Vector3D { let v = t.matrix4x4 * simd_double4(vector, 0); return Vector3D(x: v.x, y: v.y, z: v.z) }
    public func applying(_ t: ProjectiveTransform3D) -> Vector3D { let v = t.matrix * simd_double4(vector, 0); return Vector3D(x: v.x, y: v.y, z: v.z) }
    public func rotated(by r: Rotation3D) -> Vector3D { Vector3D(r.quaternion.act(vector)) }
    public func scaledBy(x: Double = 1, y: Double = 1, z: Double = 1) -> Vector3D { Vector3D(x: self.x * x, y: self.y * y, z: self.z * z) }
    public func sheared(_ s: AxisWithFactors) -> Vector3D { Vector3D(s.matrix * vector) }
    public static func + (a: Vector3D, b: Vector3D) -> Vector3D { Vector3D(a.vector + b.vector) }
    public static func - (a: Vector3D, b: Vector3D) -> Vector3D { Vector3D(a.vector - b.vector) }
    public static func + (a: Vector3D, p: Point3D) -> Point3D { p + a }
    public static func + (a: Vector3D, s: Size3D) -> Vector3D { Vector3D(a.vector + s.vector) }
    public static func += (a: inout Vector3D, b: Vector3D) { a = a + b }
    public static func -= (a: inout Vector3D, b: Vector3D) { a = a - b }
    public static func * (t: AffineTransform3D, p: Vector3D) -> Vector3D { p.applying(t) }
    public static func * (t: Pose3D, p: Vector3D) -> Vector3D { p.applying(t) }
}
extension Vector3D: CustomStringConvertible { public var description: String { "(x: \(x), y: \(y), z: \(z))" } }

public struct Size3D: _Three, Primitive3D, Scalable3D, Rotatable3D, Shearable3D, Volumetric, ExpressibleByArrayLiteral {
    public var width: Double, height: Double, depth: Double
    public static let zero = Size3D(), infinity = Size3D(width: Double.infinity, height: .infinity, depth: .infinity), one = Size3D(width: 1, height: 1, depth: 1)
    public init() { (width, height, depth) = (0, 0, 0) }
    public init(width: Double = 0, height: Double = 0, depth: Double = 0) { (self.width, self.height, self.depth) = (width, height, depth) }
    public init<F: BinaryFloatingPoint>(width: F, height: F, depth: F) { self.init(width: Double(width), height: Double(height), depth: Double(depth)) }
    public init(_ v: simd_double3) { (width, height, depth) = (v.x, v.y, v.z) }
    public init(_ v: simd_float3) { self.init(simd_double3(v)) }
    public init(_ v: Vector3D) { self.init(v.vector) }
    public init(_ p: Point3D) { self.init(p.vector) }
    public init(_ s: CGSize, depth: Double = 0) { self.init(width: Double(s.width), height: Double(s.height), depth: depth) }
    public init(arrayLiteral e: Double...) { self.init(width: e[0], height: e[1], depth: e[2]) }
    public var vector: simd_double3 { get { simd_double3(width, height, depth) } set { self = Self(newValue) } }
    public var size: Size3D { self }
    public func contains(point p: Point3D) -> Bool { p.x >= 0 && p.y >= 0 && p.z >= 0 && p.x <= width && p.y <= height && p.z <= depth }
    public func contains(_ o: Size3D) -> Bool { o.width <= width && o.height <= height && o.depth <= depth }
    public func contains(anyOf p: [Point3D]) -> Bool { p.contains { contains(point: $0) } }
    public func intersection(_ o: Size3D) -> Size3D? { Size3D(simd_min(vector, o.vector)) }
    public func union(_ o: Size3D) -> Size3D { Size3D(simd_max(vector, o.vector)) }
    public func applying(_ t: AffineTransform3D) -> Size3D { Size3D(Vector3D(self).applying(t)) }
    public func applying(_ t: ProjectiveTransform3D) -> Size3D { Size3D(Vector3D(self).applying(t)) }
    public func rotated(by r: Rotation3D) -> Size3D { Size3D(Vector3D(self).rotated(by: r)) }
    public func scaledBy(x: Double = 1, y: Double = 1, z: Double = 1) -> Size3D { Size3D(width: width * x, height: height * y, depth: depth * z) }
    public func sheared(_ s: AxisWithFactors) -> Size3D { Size3D(s.matrix * vector) }
    public static func + (a: Size3D, b: Size3D) -> Size3D { Size3D(a.vector + b.vector) }
    public static func - (a: Size3D, b: Size3D) -> Size3D { Size3D(a.vector - b.vector) }
}
extension Size3D: CustomStringConvertible { public var description: String { "(width: \(width), height: \(height), depth: \(depth))" } }

public struct Rect3D: Hashable, Primitive3D, Translatable3D, Rotatable3D, Scalable3D, Shearable3D, Volumetric {
    public var origin: Point3D, size: Size3D
    public static let zero = Rect3D(), infinity = Rect3D(origin: Point3D(x: -Double.infinity, y: -.infinity, z: -.infinity), size: .infinity), infinite = infinity, null = Rect3D(origin: .infinity, size: .zero)
    public init() { (origin, size) = (.zero, .zero) }
    public init(origin: Point3D = .zero, size: Size3D = .zero) { (self.origin, self.size) = (origin, size) }
    public init(origin: Vector3D, size: Vector3D) { self.init(origin: Point3D(origin), size: Size3D(size)) }
    public init(x: Double, y: Double, z: Double, width: Double, height: Double, depth: Double) { self.init(origin: Point3D(x: x, y: y, z: z), size: Size3D(width: width, height: height, depth: depth)) }
    public init(center: Point3D, size: Size3D) { self.init(origin: center - size * 0.5, size: size) }
    public init(points: [Point3D]) { guard let f = points.first else { self = .null; return }; var (a, b) = (f.vector, f.vector); for p in points { (a, b) = (simd_min(a, p.vector), simd_max(b, p.vector)) }; self.init(origin: Point3D(a), size: Size3D(b - a)) }
    public var min: Point3D { origin }
    public var max: Point3D { origin + size }
    public var center: Point3D { origin + size * 0.5 }
    public var isNull: Bool { self == .null }
    public var isEmpty: Bool { isNull || size.width <= 0 || size.height <= 0 || size.depth <= 0 }
    public var isFinite: Bool { origin.isFinite && size.isFinite }
    public var isNaN: Bool { origin.isNaN || size.isNaN }
    public var isZero: Bool { self == .zero }
    public var cornerPoints: [Point3D] { let (a, b) = (min, max); return [a, Point3D(x: a.x, y: b.y, z: a.z), Point3D(x: b.x, y: b.y, z: a.z), Point3D(x: b.x, y: a.y, z: a.z), Point3D(x: a.x, y: a.y, z: b.z), Point3D(x: a.x, y: b.y, z: b.z), b, Point3D(x: b.x, y: a.y, z: b.z)] }
    public var standardized: Rect3D { Rect3D(points: [origin, origin + size]) }
    public var integral: Rect3D { let a = min.vector.rounded(.down), b = max.vector.rounded(.up); return Rect3D(origin: Point3D(a), size: Size3D(b - a)) }
    public func contains(point p: Point3D) -> Bool { let (a, b) = (min, max); return p.x >= a.x && p.y >= a.y && p.z >= a.z && p.x <= b.x && p.y <= b.y && p.z <= b.z }
    public func contains(_ p: Point3D) -> Bool { contains(point: p) }
    public func contains(_ r: Rect3D) -> Bool { contains(point: r.min) && contains(point: r.max) }
    public func contains(anyOf p: [Point3D]) -> Bool { p.contains { contains(point: $0) } }
    public func intersects(_ r: Rect3D) -> Bool { intersection(r) != nil }
    public func intersection(_ r: Rect3D) -> Rect3D? { let a = simd_max(min.vector, r.min.vector), b = simd_min(max.vector, r.max.vector); return a.x <= b.x && a.y <= b.y && a.z <= b.z ? Rect3D(origin: Point3D(a), size: Size3D(b - a)) : nil }
    public func union(_ r: Rect3D) -> Rect3D { isNull ? r : r.isNull ? self : Rect3D(points: [min, max, r.min, r.max]) }
    public mutating func formUnion(_ r: Rect3D) { self = union(r) }
    public mutating func formIntersection(_ r: Rect3D) -> Bool { if let i = intersection(r) { self = i; return true }; return false }
    public func insetBy(dXYZ d: Size3D) -> Rect3D { Rect3D(origin: origin + d, size: size - d * 2) }
    public func insetBy(dx: Double, dy: Double, dz: Double) -> Rect3D { insetBy(dXYZ: Size3D(width: dx, height: dy, depth: dz)) }
    public func offsetBy(dXYZ d: Vector3D) -> Rect3D { Rect3D(origin: origin + d, size: size) }
    public func offsetBy(dx: Double, dy: Double, dz: Double) -> Rect3D { offsetBy(dXYZ: Vector3D(x: dx, y: dy, z: dz)) }
    public func applying(_ t: AffineTransform3D) -> Rect3D { Rect3D(points: cornerPoints.map { $0.applying(t) }) }
    public func applying(_ t: ProjectiveTransform3D) -> Rect3D { Rect3D(points: cornerPoints.map { $0.applying(t) }) }
    public func translated(by v: Vector3D) -> Rect3D { offsetBy(dXYZ: v) }
    public func rotated(by r: Rotation3D) -> Rect3D { Rect3D(points: cornerPoints.map { $0.rotated(by: r) }) }
    public func scaledBy(x: Double = 1, y: Double = 1, z: Double = 1) -> Rect3D { Rect3D(origin: origin.scaledBy(x: x, y: y, z: z), size: size.scaledBy(x: x, y: y, z: z)) }
    public func sheared(_ s: AxisWithFactors) -> Rect3D { Rect3D(points: cornerPoints.map { $0.sheared(s) }) }
}
extension Rect3D: CustomStringConvertible { public var description: String { "(origin: \(origin), size: \(size))" } }

// MARK: Turns

public struct Angle2D: Hashable, Codable, Comparable, Sendable {
    public var radians: Double
    public var degrees: Double { get { radians * 180 / .pi } set { radians = newValue * .pi / 180 } }
    public static let zero = Angle2D()
    public init() { radians = 0 }
    public init(radians: Double) { self.radians = radians }
    public init(degrees: Double) { radians = degrees * .pi / 180 }
    public init<F: BinaryFloatingPoint>(radians r: F) { radians = Double(r) }
    public init<F: BinaryFloatingPoint>(degrees d: F) { radians = Double(d) * .pi / 180 }
    public static func radians(_ r: Double) -> Angle2D { Angle2D(radians: r) }
    public static func degrees(_ d: Double) -> Angle2D { Angle2D(degrees: d) }
    public var normalized: Angle2D { Angle2D(radians: atan2(Foundation.sin(radians), Foundation.cos(radians))) }
    public static func < (a: Angle2D, b: Angle2D) -> Bool { a.radians < b.radians }
    public static prefix func - (a: Angle2D) -> Angle2D { Angle2D(radians: -a.radians) }
    public static func + (a: Angle2D, b: Angle2D) -> Angle2D { Angle2D(radians: a.radians + b.radians) }
    public static func - (a: Angle2D, b: Angle2D) -> Angle2D { Angle2D(radians: a.radians - b.radians) }
    public static func * (a: Angle2D, k: Double) -> Angle2D { Angle2D(radians: a.radians * k) }
    public static func * (k: Double, a: Angle2D) -> Angle2D { a * k }
    public static func / (a: Angle2D, k: Double) -> Angle2D { Angle2D(radians: a.radians / k) }
    public static func += (a: inout Angle2D, b: Angle2D) { a = a + b }
    public func isApproximatelyEqual(to o: Angle2D, tolerance t: Angle2D = Angle2D(radians: Double.ulpOfOne.squareRoot())) -> Bool { abs(radians - o.radians) <= t.radians }
}
public func sin(_ a: Angle2D) -> Double { Foundation.sin(a.radians) }
public func cos(_ a: Angle2D) -> Double { Foundation.cos(a.radians) }
public func tan(_ a: Angle2D) -> Double { Foundation.tan(a.radians) }

public struct RotationAxis3D: _Three, ExpressibleByArrayLiteral {
    public var x: Double, y: Double, z: Double
    public static let zero = Self(), x = Self(x: 1, y: 0, z: 0), y = Self(x: 0, y: 1, z: 0), z = Self(x: 0, y: 0, z: 1), xy = Self(simd_normalize(simd_double3(1, 1, 0))), yz = Self(simd_normalize(simd_double3(0, 1, 1))), xz = Self(simd_normalize(simd_double3(1, 0, 1))), xyz = Self(simd_normalize(simd_double3(1, 1, 1)))
    public init() { (x, y, z) = (0, 0, 0) }
    public init(x: Double = 0, y: Double = 0, z: Double = 0) { (self.x, self.y, self.z) = (x, y, z) }
    public init(_ v: simd_double3) { (x, y, z) = (v.x, v.y, v.z) }
    public init(_ v: simd_float3) { self.init(simd_double3(v)) }
    public init(_ v: Vector3D) { self.init(v.vector) }
    public init(arrayLiteral e: Double...) { self.init(x: e[0], y: e[1], z: e[2]) }
    public var vector: simd_double3 { get { simd_double3(x, y, z) } set { self = Self(newValue) } }
}
public struct EulerAngles: Hashable, Sendable {
    public enum Order: Hashable, Sendable { case xyz, zxy; public static let pitchYawRoll = Order.xyz }
    public var angles: simd_double3, order: Order
    public init(angles: simd_double3, order: Order) { (self.angles, self.order) = (angles, order) }
    public init(x: Angle2D, y: Angle2D, z: Angle2D, order: Order) { self.init(angles: simd_double3(x.radians, y.radians, z.radians), order: order) }
}
public struct Rotation3D: Hashable, Codable, Sendable {
    public var quaternion: simd_quatd
    public static let identity = Rotation3D()
    public init() { quaternion = simd_quatd(ix: 0, iy: 0, iz: 0, r: 1) }
    public init(quaternion q: simd_quatd) { quaternion = q }
    public init(_ q: simd_quatd) { quaternion = q }
    public init(_ q: simd_quatf) { quaternion = simd_quatd(ix: Double(q.vector.x), iy: Double(q.vector.y), iz: Double(q.vector.z), r: Double(q.vector.w)) }
    public init(angle a: Angle2D, axis: RotationAxis3D) { quaternion = axis.isZero ? simd_quatd(ix: 0, iy: 0, iz: 0, r: 1) : simd_quatd(angle: a.radians, axis: simd_normalize(axis.vector)) }
    public init(eulerAngles e: EulerAngles) {
        let x = simd_quatd(angle: e.angles.x, axis: simd_double3(1, 0, 0)), y = simd_quatd(angle: e.angles.y, axis: simd_double3(0, 1, 0)), z = simd_quatd(angle: e.angles.z, axis: simd_double3(0, 0, 1))
        quaternion = e.order == .xyz ? x * y * z : z * x * y
    }
    public init(forward f: Vector3D, up u: Vector3D = .up) { let z = simd_normalize(f.vector), x = simd_normalize(simd_cross(u.vector, z)); quaternion = simd_quatd(simd_double3x3(x, simd_cross(z, x), z)).normalized }
    public init(position p: Point3D, target t: Point3D, up u: Vector3D = .up) { self.init(forward: t - p, up: u) }
    public var vector: simd_double4 { get { quaternion.vector } set { quaternion = simd_quatd(vector: newValue) } }
    public var angle: Angle2D { get { .radians(quaternion.angle) } set { self = Rotation3D(angle: newValue, axis: axis) } }
    public var axis: RotationAxis3D { get { let v = quaternion.imag; return simd_length(v) > 0 ? RotationAxis3D(simd_normalize(v)) : .zero } set { self = Rotation3D(angle: angle, axis: newValue) } }
    public var inverse: Rotation3D { Rotation3D(quaternion: quaternion.inverse) }
    public mutating func invert() { self = inverse }
    public var isIdentity: Bool { self == .identity }
    public var isFinite: Bool { let v = vector; return v.x.isFinite && v.y.isFinite && v.z.isFinite && v.w.isFinite }
    public func eulerAngles(order: EulerAngles.Order) -> EulerAngles {
        let m = simd_double3x3(quaternion), (a, b, c) = (m.columns.0, m.columns.1, m.columns.2)
        return order == .xyz ? EulerAngles(angles: simd_double3(atan2(-c.y, c.z), asin(Swift.max(-1, Swift.min(1, c.x))), atan2(-b.x, a.x)), order: order) : EulerAngles(angles: simd_double3(asin(Swift.max(-1, Swift.min(1, b.z))), atan2(-a.z, c.z), atan2(-b.x, b.y)), order: order)
    }
    public func dot(_ o: Rotation3D) -> Double { simd_dot(vector, o.vector) }
    public func rotated(by r: Rotation3D) -> Rotation3D { r * self }
    public static func * (a: Rotation3D, b: Rotation3D) -> Rotation3D { Rotation3D(quaternion: a.quaternion * b.quaternion) }
    public static func *= (a: inout Rotation3D, b: Rotation3D) { a = a * b }
    public static func == (a: Rotation3D, b: Rotation3D) -> Bool { a.vector == b.vector }
    public func hash(into h: inout Hasher) { h.combine(vector) }
    public enum SlerpPath: Hashable, Sendable { case automatic, shortest, longest }
    public static func slerp(from a: Rotation3D, to b: Rotation3D, t: Double, along p: SlerpPath = .automatic) -> Rotation3D { Rotation3D(quaternion: p == .longest ? simd_slerp_longest(a.quaternion, b.quaternion, t) : simd_slerp(a.quaternion, b.quaternion, t)) }
    public static func nlerp(from a: Rotation3D, to b: Rotation3D, t: Double) -> Rotation3D { let v = a.vector + (simd_dot(a.vector, b.vector) < 0 ? -b.vector - a.vector : b.vector - a.vector) * t; return Rotation3D(quaternion: simd_quatd(vector: simd_normalize(v))) }
    public func isApproximatelyEqual(to o: Rotation3D, tolerance t: Double = Double.ulpOfOne.squareRoot()) -> Bool { 1 - abs(dot(o)) <= t }
    public init(from d: any Decoder) throws { quaternion = simd_quatd(vector: try simd_double4(from: d)) }
    public func encode(to e: any Encoder) throws { try vector.encode(to: e) }
}

// MARK: Ways of moving all of a space

public struct AffineTransform3D: Hashable, Sendable {
    public var matrix4x4: simd_double4x4
    public static let identity = AffineTransform3D()
    public init() { matrix4x4 = matrix_identity_double4x4 }
    private init(_ m: simd_double3x3, _ t: simd_double3) { matrix4x4 = simd_double4x4(simd_double4(m.columns.0, 0), simd_double4(m.columns.1, 0), simd_double4(m.columns.2, 0), simd_double4(t, 1)) }
    public init(_ m: simd_double4x4) { matrix4x4 = m }
    public init(_ m: simd_float4x4) { let c = m.columns; matrix4x4 = simd_double4x4(simd_double4(c.0), simd_double4(c.1), simd_double4(c.2), simd_double4(c.3)) }
    public init(truncating m: simd_double4x4) { matrix4x4 = m }
    public init(scale s: Size3D = .one, rotation r: Rotation3D = .identity, translation t: Vector3D = .zero) { let m = simd_double3x3(r.quaternion); self.init(simd_double3x3(m.columns.0 * s.width, m.columns.1 * s.height, m.columns.2 * s.depth), t.vector) }
    public init(shear s: AxisWithFactors) { self.init(s.matrix, simd_double3()) }
    public init(pose p: Pose3D) { self.init(rotation: p.rotation, translation: Vector3D(p.position)) }
    public init(scaledPose p: ScaledPose3D) { self.init(scale: Size3D(width: p.scale, height: p.scale, depth: p.scale), rotation: p.rotation, translation: Vector3D(p.position)) }
    public var translation: Vector3D { get { let c = matrix4x4.columns.3; return Vector3D(x: c.x, y: c.y, z: c.z) } set { matrix4x4.columns.3 = simd_double4(newValue.vector, 1) } }
    private var turn: simd_double3x3 { let c = matrix4x4.columns; return simd_double3x3(simd_double3(c.0.x, c.0.y, c.0.z), simd_double3(c.1.x, c.1.y, c.1.z), simd_double3(c.2.x, c.2.y, c.2.z)) }
    public var scale: Size3D { let c = turn.columns; return Size3D(simd_double3(simd_length(c.0), simd_length(c.1), simd_length(c.2))) }
    public var rotation: Rotation3D? { let c = turn.columns, s = scale; guard s.width > 0, s.height > 0, s.depth > 0 else { return nil }; return Rotation3D(quaternion: simd_quatd(simd_double3x3(c.0 / s.width, c.1 / s.height, c.2 / s.depth)).normalized) }
    public var inverse: AffineTransform3D? { matrix4x4.determinant == 0 ? nil : AffineTransform3D(matrix4x4.inverse) }
    public var isInvertible: Bool { matrix4x4.determinant != 0 }
    public var isIdentity: Bool { self == .identity }
    public var isTranslation: Bool { turn == matrix_identity_double3x3 }
    public var isUniform: Bool { let s = scale; return abs(s.width - s.height) < 1e-8 && abs(s.width - s.depth) < 1e-8 }
    public func concatenating(_ o: AffineTransform3D) -> AffineTransform3D { AffineTransform3D(o.matrix4x4 * matrix4x4) }
    public static func * (a: AffineTransform3D, b: AffineTransform3D) -> AffineTransform3D { AffineTransform3D(a.matrix4x4 * b.matrix4x4) }
    public static func *= (a: inout AffineTransform3D, b: AffineTransform3D) { a = a * b }
    public static func == (a: Self, b: Self) -> Bool { a.matrix4x4 == b.matrix4x4 }
    public func hash(into h: inout Hasher) { let c = matrix4x4.columns; h.combine(c.0); h.combine(c.1); h.combine(c.2); h.combine(c.3) }
    public mutating func translate(by v: Vector3D) { self = translated(by: v) }
    public mutating func rotate(by r: Rotation3D) { self = rotated(by: r) }
    public mutating func scale(by s: Size3D) { self = scaled(by: s) }
    public func isApproximatelyEqual(to o: Self, tolerance t: Double = Double.ulpOfOne.squareRoot()) -> Bool { let a = matrix4x4.columns, b = o.matrix4x4.columns; return [a.0 - b.0, a.1 - b.1, a.2 - b.2, a.3 - b.3].allSatisfy { simd_reduce_max(simd_abs($0)) <= t } }
}
extension AffineTransform3D: Translatable3D, Rotatable3D, Scalable3D, Shearable3D {
    public func translated(by v: Vector3D) -> Self { AffineTransform3D(translation: v) * self }
    public func rotated(by r: Rotation3D) -> Self { AffineTransform3D(rotation: r) * self }
    public func scaledBy(x: Double = 1, y: Double = 1, z: Double = 1) -> Self { AffineTransform3D(scale: Size3D(width: x, height: y, depth: z)) * self }
    public func sheared(_ s: AxisWithFactors) -> Self { AffineTransform3D(shear: s) * self }
}
extension AffineTransform3D: Codable {
    public init(from d: any Decoder) throws { var c = try d.unkeyedContainer(); matrix4x4 = simd_double4x4(try c.decode(simd_double4.self), try c.decode(simd_double4.self), try c.decode(simd_double4.self), try c.decode(simd_double4.self)) }
    public func encode(to e: any Encoder) throws { var c = e.unkeyedContainer(); let m = matrix4x4.columns; for v in [m.0, m.1, m.2, m.3] { try c.encode(v) } }
}
public struct ProjectiveTransform3D: Equatable, Sendable {
    public var matrix: simd_double4x4
    public static let identity = ProjectiveTransform3D()
    public init() { matrix = matrix_identity_double4x4 }
    public init(_ m: simd_double4x4) { matrix = m }
    public init(_ m: simd_float4x4) { matrix = AffineTransform3D(m).matrix4x4 }
    public init(_ t: AffineTransform3D) { matrix = t.matrix4x4 }
    public init(scale s: Size3D = .one, rotation r: Rotation3D = .identity, translation t: Vector3D = .zero) { matrix = AffineTransform3D(scale: s, rotation: r, translation: t).matrix4x4 }
    public init(fovyRadians f: Double, aspectRatio a: Double, nearZ n: Double, farZ z: Double) { let y = 1 / Foundation.tan(f / 2), q = z / (n - z); matrix = simd_double4x4(simd_double4(y / a, 0, 0, 0), simd_double4(0, y, 0, 0), simd_double4(0, 0, q, -1), simd_double4(0, 0, q * n, 0)) }
    public var inverse: ProjectiveTransform3D? { matrix.determinant == 0 ? nil : ProjectiveTransform3D(matrix.inverse) }
    public var isIdentity: Bool { self == .identity }
    public func concatenating(_ o: Self) -> Self { Self(o.matrix * matrix) }
    public static func * (a: Self, b: Self) -> Self { Self(a.matrix * b.matrix) }
}
public struct Pose3D: Hashable, Codable, Sendable {
    public var position: Point3D, rotation: Rotation3D
    public static let identity = Pose3D()
    public init() { (position, rotation) = (.zero, .identity) }
    public init(position: Point3D = .zero, rotation: Rotation3D = .identity) { (self.position, self.rotation) = (position, rotation) }
    public init(position: simd_double3, rotation: simd_quatd) { self.init(position: Point3D(position), rotation: Rotation3D(quaternion: rotation)) }
    public init(forward f: Vector3D, up u: Vector3D = .up) { self.init(position: .zero, rotation: Rotation3D(forward: f, up: u)) }
    public init(position p: Point3D = .zero, target t: Point3D, up u: Vector3D = .up) { self.init(position: p, rotation: Rotation3D(position: p, target: t, up: u)) }
    public init?(_ m: simd_double4x4) { self.init(transform: AffineTransform3D(m)) }
    public init?(_ m: simd_float4x4) { self.init(transform: AffineTransform3D(m)) }
    public init?(transform t: AffineTransform3D) { guard t.scale.isApproximatelyEqual(to: .one, tolerance: 1e-4), let r = t.rotation else { return nil }; self.init(position: Point3D(t.translation), rotation: r) }
    public var matrix: simd_double4x4 { AffineTransform3D(pose: self).matrix4x4 }
    public var isIdentity: Bool { self == .identity }
    public var inverse: Pose3D { let r = rotation.inverse; return Pose3D(position: Point3D(-Vector3D(position).rotated(by: r)), rotation: r) }
    public func concatenating(_ o: Pose3D) -> Pose3D { o * self }
    public static func * (a: Pose3D, b: Pose3D) -> Pose3D { Pose3D(position: a.position + Vector3D(b.position).rotated(by: a.rotation), rotation: a.rotation * b.rotation) }
    public static func *= (a: inout Pose3D, b: Pose3D) { a = a * b }
    public static func * (a: AffineTransform3D, p: Pose3D) -> AffineTransform3D { a * AffineTransform3D(pose: p) }
    public func isApproximatelyEqual(to o: Self, tolerance t: Double = Double.ulpOfOne.squareRoot()) -> Bool { position.isApproximatelyEqual(to: o.position, tolerance: t) && rotation.isApproximatelyEqual(to: o.rotation, tolerance: t) }
}
extension Pose3D: Translatable3D, Rotatable3D { public func translated(by v: Vector3D) -> Self { Pose3D(position: position + v, rotation: rotation) }; public func rotated(by r: Rotation3D) -> Self { Pose3D(position: position.rotated(by: r), rotation: r * rotation) } }
public struct ScaledPose3D: Hashable, Codable, Sendable {
    public var position: Point3D, rotation: Rotation3D, scale: Double
    public static let identity = ScaledPose3D()
    public init() { (position, rotation, scale) = (.zero, .identity, 1) }
    public init(position: Point3D = .zero, rotation: Rotation3D = .identity, scale: Double = 1) { (self.position, self.rotation, self.scale) = (position, rotation, scale) }
    public init(pose p: Pose3D, scale: Double = 1) { self.init(position: p.position, rotation: p.rotation, scale: scale) }
    public var matrix: simd_double4x4 { AffineTransform3D(scaledPose: self).matrix4x4 }
    public var inverse: ScaledPose3D { let r = rotation.inverse; return ScaledPose3D(position: Point3D(-Vector3D(position).rotated(by: r) / scale), rotation: r, scale: 1 / scale) }
    public static func * (a: ScaledPose3D, b: ScaledPose3D) -> ScaledPose3D { ScaledPose3D(position: a.position + Vector3D(b.position).rotated(by: a.rotation) * a.scale, rotation: a.rotation * b.rotation, scale: a.scale * b.scale) }
    public func concatenating(_ o: Self) -> Self { o * self }
}

public struct Ray3D: Hashable, Codable, Sendable {
    public var origin: Point3D, direction: Vector3D
    public init() { (origin, direction) = (.zero, .zero) }
    public init(origin: Point3D = .zero, direction: Vector3D = .zero) { (self.origin, self.direction) = (origin, direction.normalized) }
    public init(origin: simd_double3, direction: simd_double3) { self.init(origin: Point3D(origin), direction: Vector3D(direction)) }
    public func intersects(_ r: Rect3D) -> Bool {
        var (near, far) = (0.0, Double.infinity)
        let (o, d, a, b) = (origin.vector, direction.vector, r.min.vector, r.max.vector)
        for i in 0..<3 {
            if d[i] == 0 { if o[i] < a[i] || o[i] > b[i] { return false }; continue }
            let (x, y) = ((a[i] - o[i]) / d[i], (b[i] - o[i]) / d[i])
            (near, far) = (Swift.max(near, Swift.min(x, y)), Swift.min(far, Swift.max(x, y)))
        }
        return near <= far
    }
    public func applying(_ t: AffineTransform3D) -> Ray3D { Ray3D(origin: origin.applying(t), direction: direction.applying(t)) }
    public func applying(_ p: Pose3D) -> Ray3D { applying(AffineTransform3D(pose: p)) }
}
/// How far, how much down from straight up, and how far round
public struct SphericalCoordinates3D: Hashable, Codable, Sendable {
    public var radius: Double, inclination: Angle2D, azimuth: Angle2D
    public init() { (radius, inclination, azimuth) = (0, .zero, .zero) }
    public init(radius: Double = 0, inclination: Angle2D = .zero, azimuth: Angle2D = .zero) { (self.radius, self.inclination, self.azimuth) = (radius, inclination, azimuth) }
    public init(_ p: Point3D) { let r = Vector3D(p).length; self.init(radius: r, inclination: .radians(r > 0 ? acos(p.y / r) : 0), azimuth: .radians(atan2(p.x, p.z))) }
    public init(_ v: Vector3D) { self.init(Point3D(v)) }
}
extension SIMD3<Double> { public init(_ p: Point3D) { self = p.vector }; public init(_ v: Vector3D) { self = v.vector }; public init(_ s: Size3D) { self = s.vector } }
extension SIMD3<Float> { public init(_ p: Point3D) { self.init(p.vector) }; public init(_ v: Vector3D) { self.init(v.vector) }; public init(_ s: Size3D) { self.init(s.vector) } }
extension simd_quatd { public init(_ r: Rotation3D) { self = r.quaternion } }
