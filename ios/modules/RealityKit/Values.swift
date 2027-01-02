@_exported import Combine
@_exported import CoreGraphics
@_exported import Foundation
@_exported import simd

// Where things are, and how large: metres, with y upwards and z towards whoever looks.

func length(_ v: SIMD3<Float>) -> Float { simd_length(v) }
extension SIMD4<Float> { var three: SIMD3<Float> { SIMD3(x, y, z) } }
extension simd_float4x4 {
    func point(_ p: SIMD3<Float>) -> SIMD3<Float> { (self * SIMD4(p, 1)).three }
    func way(_ v: SIMD3<Float>) -> SIMD3<Float> { (self * SIMD4(v, 0)).three }
    /// What stands upright on a surface goes by the other way round.
    func normal(_ v: SIMD3<Float>) -> SIMD3<Float> { let n = (inverse.transpose * SIMD4(v, 0)).three, l = length(n); return l > 0 ? n / l : n }
}

public struct Transform: Component, Codable, Equatable, Sendable {
    public var scale: SIMD3<Float>, rotation: simd_quatf, translation: SIMD3<Float>
    public static let identity = Transform()
    public init(scale: SIMD3<Float> = SIMD3(1, 1, 1), rotation: simd_quatf = simd_quatf(ix: 0, iy: 0, iz: 0, r: 1), translation: SIMD3<Float> = SIMD3()) { (self.scale, self.rotation, self.translation) = (scale, rotation, translation) }
    /// Taken apart again: what isn't a length, a turn and a way is lost.
    public init(matrix m: simd_float4x4) {
        let (a, b, c) = (m.columns.0.three, m.columns.1.three, m.columns.2.three)
        var s = SIMD3(length(a), length(b), length(c))
        if simd_dot(simd_cross(a, b), c) < 0 { s.x = -s.x }
        let turn = simd_float3x3(s.x == 0 ? SIMD3(1, 0, 0) : a / s.x, s.y == 0 ? SIMD3(0, 1, 0) : b / s.y, s.z == 0 ? SIMD3(0, 0, 1) : c / s.z)
        self.init(scale: s, rotation: simd_quatf(turn).normalized, translation: m.columns.3.three)
    }
    /// About x, then y, then z
    public init(pitch x: Float = 0, yaw y: Float = 0, roll z: Float = 0) { self.init(rotation: simd_quatf(angle: y, axis: SIMD3(0, 1, 0)) * simd_quatf(angle: x, axis: SIMD3(1, 0, 0)) * simd_quatf(angle: z, axis: SIMD3(0, 0, 1))) }
    public var matrix: simd_float4x4 {
        get {
            let r = simd_float3x3(rotation)
            return simd_float4x4(SIMD4(r.columns.0 * scale.x, 0), SIMD4(r.columns.1 * scale.y, 0), SIMD4(r.columns.2 * scale.z, 0), SIMD4(translation, 1))
        }
        set { self = Transform(matrix: newValue) }
    }
    private enum CodingKeys: CodingKey { case scale, rotation, translation }
    public init(from d: any Decoder) throws { let c = try d.container(keyedBy: CodingKeys.self); self.init(scale: try c.decode(SIMD3<Float>.self, forKey: .scale), rotation: simd_quatf(vector: try c.decode(SIMD4<Float>.self, forKey: .rotation)), translation: try c.decode(SIMD3<Float>.self, forKey: .translation)) }
    public func encode(to e: any Encoder) throws { var c = e.container(keyedBy: CodingKeys.self); try c.encode(scale, forKey: .scale); try c.encode(rotation.vector, forKey: .rotation); try c.encode(translation, forKey: .translation) }
}

public struct BoundingBox: Equatable, Sendable {
    public var min: SIMD3<Float>, max: SIMD3<Float>
    public static let empty = BoundingBox()
    public init() { (min, max) = (SIMD3(repeating: .infinity), SIMD3(repeating: -.infinity)) }
    public init(min a: SIMD3<Float>, max b: SIMD3<Float>) { (min, max) = (a, b) }
    public var isEmpty: Bool { min.x > max.x || min.y > max.y || min.z > max.z }
    public var center: SIMD3<Float> { isEmpty ? SIMD3() : (min + max) * 0.5 }
    public var extents: SIMD3<Float> { isEmpty ? SIMD3() : max - min }
    public var boundingRadius: Float { length(extents) * 0.5 }
    public func contains(_ p: SIMD3<Float>) -> Bool { p.x >= min.x && p.y >= min.y && p.z >= min.z && p.x <= max.x && p.y <= max.y && p.z <= max.z }
    public func distanceSquared(toPoint p: SIMD3<Float>) -> Float { let d = simd_clamp(p, min, max) - p; return simd_dot(d, d) }
    public mutating func formUnion(_ p: SIMD3<Float>) { (min, max) = (simd_min(min, p), simd_max(max, p)) }
    public mutating func formUnion(_ b: BoundingBox) { if !b.isEmpty { (min, max) = (simd_min(min, b.min), simd_max(max, b.max)) } }
    public func union(_ p: SIMD3<Float>) -> BoundingBox { var b = self; b.formUnion(p); return b }
    public func union(_ o: BoundingBox) -> BoundingBox { var b = self; b.formUnion(o); return b }
    public func transformed(by m: float4x4) -> BoundingBox { var b = BoundingBox(); if !isEmpty { for p in corners { b.formUnion(m.point(p)) } }; return b }
    var corners: [SIMD3<Float>] { (0..<8).map { SIMD3($0 & 1 == 0 ? min.x : max.x, $0 & 2 == 0 ? min.y : max.y, $0 & 4 == 0 ? min.z : max.z) } }
}

/// What can be between two others of its kind.
public protocol AnimatableData: Sendable {}
protocol Blending: AnimatableData { func blended(_ to: Self, _ t: Float) -> Self; func added(_ to: Self) -> Self }
extension Float: AnimatableData, Blending { func blended(_ to: Float, _ t: Float) -> Float { self + (to - self) * t }; func added(_ to: Float) -> Float { self + to } }
extension Double: AnimatableData, Blending { func blended(_ to: Double, _ t: Float) -> Double { self + (to - self) * Double(t) }; func added(_ to: Double) -> Double { self + to } }
extension SIMD2<Float>: AnimatableData, Blending { func blended(_ to: Self, _ t: Float) -> Self { self + (to - self) * t }; func added(_ to: Self) -> Self { self + to } }
extension SIMD3<Float>: AnimatableData, Blending { func blended(_ to: Self, _ t: Float) -> Self { self + (to - self) * t }; func added(_ to: Self) -> Self { self + to } }
extension SIMD4<Float>: AnimatableData, Blending { func blended(_ to: Self, _ t: Float) -> Self { self + (to - self) * t }; func added(_ to: Self) -> Self { self + to } }
extension simd_quatf: AnimatableData, Blending { func blended(_ to: Self, _ t: Float) -> Self { simd_slerp(self, to, t) }; func added(_ to: Self) -> Self { self * to } }
extension Transform: AnimatableData, Blending {
    func blended(_ to: Transform, _ t: Float) -> Transform { Transform(scale: scale.blended(to.scale, t), rotation: rotation.blended(to.rotation, t), translation: translation.blended(to.translation, t)) }
    func added(_ to: Transform) -> Transform { Transform(matrix: matrix * to.matrix) }
}
/// How each joint stands to the one above it.
public struct JointTransforms: AnimatableData, Blending, RandomAccessCollection, MutableCollection, RangeReplaceableCollection, Equatable {
    public typealias Index = Int
    public typealias Element = Transform
    private var own: [Transform]
    public init() { own = [] }
    public init<S: Sequence>(_ s: S) where S.Element == Transform { own = Array(s) }
    public var startIndex: Int { 0 }
    public var endIndex: Int { own.count }
    public subscript(i: Int) -> Transform { get { own[i] } set { own[i] = newValue } }
    public mutating func replaceSubrange<C: Collection>(_ r: Range<Int>, with n: C) where C.Element == Transform { own.replaceSubrange(r, with: n) }
    func blended(_ to: Self, _ t: Float) -> Self { Self(zip(own, to.own).map { $0.blended($1, t) }) }
    func added(_ to: Self) -> Self { Self(zip(own, to.own).map { $0.added($1) }) }
}
public struct BlendShapeWeights: AnimatableData, Blending, RandomAccessCollection, MutableCollection, Equatable {
    public typealias Index = Int
    public typealias Element = Float
    private var own: [Float]
    public init() { own = [] }
    public init<S: Sequence>(_ s: S) where S.Element == Float { own = Array(s) }
    public var startIndex: Int { 0 }
    public var endIndex: Int { own.count }
    public subscript(i: Int) -> Float { get { own[i] } set { own[i] = newValue } }
    func blended(_ to: Self, _ t: Float) -> Self { Self(zip(own, to.own).map { $0.blended($1, t) }) }
    func added(_ to: Self) -> Self { Self(zip(own, to.own).map { $0 + $1 }) }
}
