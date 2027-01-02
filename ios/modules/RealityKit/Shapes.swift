// What a thing is to a ray, a finger and another thing: a few simple bodies, each bulging outwards.

@MainActor @preconcurrency public final class ShapeResource: Resource, Equatable {
    enum Kind { case box(SIMD3<Float>), ball, pill(Float), points([SIMD3<Float>]), sheet([SIMD3<Float>]), many([ShapeResource]) }
    let kind: Kind, round: Float, place: simd_float4x4, back: simd_float4x4
    nonisolated init(_ k: Kind, round r: Float = 0, at m: simd_float4x4 = matrix_identity_float4x4) { (kind, round, place, back) = (k, r, m, m.inverse) }
    public nonisolated static func == (a: ShapeResource, b: ShapeResource) -> Bool { a === b }

    public static func generateBox(size s: SIMD3<Float>) -> ShapeResource { ShapeResource(.box(s * 0.5)) }
    public static func generateBox(width w: Float, height h: Float, depth d: Float) -> ShapeResource { generateBox(size: SIMD3(w, h, d)) }
    public static func generateSphere(radius r: Float) -> ShapeResource { ShapeResource(.ball, round: r) }
    /// Its height goes from end to end.
    public static func generateCapsule(height h: Float, radius r: Float) -> ShapeResource { ShapeResource(.pill(max(0, h / 2 - r)), round: r) }
    public static func generateConvex(from p: [SIMD3<Float>]) async throws -> ShapeResource { ShapeResource(.points(p)) }
    public static func generateConvex(from m: MeshResource) -> ShapeResource { ShapeResource(.points(Array(Set(m.triangles)))) }
    public static func generateConvex(from m: MeshResource) async throws -> ShapeResource { ShapeResource(.points(Array(Set(m.triangles)))) }
    public static func generateStaticMesh(positions p: [SIMD3<Float>], faceIndices i: [UInt16]) async throws -> ShapeResource { ShapeResource(.sheet(i.map { p[Int($0)] })) }
    public static func generateStaticMesh(from m: MeshResource) async throws -> ShapeResource { ShapeResource(.sheet(m.triangles)) }
    public static func generateCompound(from all: [ShapeResource]) -> ShapeResource { ShapeResource(.many(all)) }
    public func offsetBy(rotation: simd_quatf = simd_quatf(ix: 0, iy: 0, iz: 0, r: 1), translation: SIMD3<Float> = SIMD3()) -> ShapeResource { ShapeResource(kind, round: round, at: Transform(rotation: rotation, translation: translation).matrix * place) }
    public func offsetBy(transform t: Transform) -> ShapeResource { ShapeResource(kind, round: round, at: t.matrix * place) }

    /// Its parts, each bulging outwards, with the way from the part to whoever asks
    private func parts(_ m: simd_float4x4) -> [Bulge] {
        let m = m * place
        switch kind {
        case .many(let all): return all.flatMap { $0.parts(m) }
        case .sheet(let p): return stride(from: 0, to: p.count - 2, by: 3).map { Bulge(.points([p[$0], p[$0 + 1], p[$0 + 2]]), 0, m) }
        default: return [Bulge(kind, round, m)]
        }
    }
    func bulges(_ m: simd_float4x4) -> [Bulge] { parts(m) }
    public var bounds: BoundingBox { var b = BoundingBox(); for p in parts(matrix_identity_float4x4) { b.formUnion(p.box) }; return b }

    var volume: Float {
        switch kind {
        case .box(let s): s.x * s.y * s.z * 8
        case .ball: 4 / 3 * .pi * round * round * round
        case .pill(let h): .pi * round * round * (2 * h + 4 / 3 * round)
        case .many(let all): all.reduce(0) { $0 + $1.volume }
        case .points, .sheet: { let e = bounds.extents; return e.x * e.y * e.z }()
        }
    }
    /// How hard it is to turn, for a mass of 1
    var inertia: SIMD3<Float> {
        if case .ball = kind { return SIMD3(repeating: 0.4 * round * round) }
        let e = bounds.extents, q = e * e
        return SIMD3(q.y + q.z, q.x + q.z, q.x + q.y) / 12
    }
}

/// A body without a hollow, somewhere: it is known by how far it goes in each direction.
@MainActor struct Bulge {
    let kind: ShapeResource.Kind, round: Float, m: simd_float4x4, back: simd_float4x4
    private(set) var box: BoundingBox
    init(_ k: ShapeResource.Kind, _ r: Float, _ m: simd_float4x4) {
        (kind, round, self.m, back, box) = (k, r, m, m.inverse, BoundingBox())
        let lo = SIMD3(far(SIMD3(-1, 0, 0)).x, far(SIMD3(0, -1, 0)).y, far(SIMD3(0, 0, -1)).z), hi = SIMD3(far(SIMD3(1, 0, 0)).x, far(SIMD3(0, 1, 0)).y, far(SIMD3(0, 0, 1)).z)
        box = BoundingBox(min: lo, max: hi)
    }
    /// Its farthest point in a direction
    func far(_ d: SIMD3<Float>) -> SIMD3<Float> {
        let v = (m.transpose * SIMD4(d, 0)).three
        var p = SIMD3<Float>()
        switch kind {
        case .box(let s): p = SIMD3(v.x < 0 ? -s.x : s.x, v.y < 0 ? -s.y : s.y, v.z < 0 ? -s.z : s.z)
        case .pill(let h): p.y = v.y < 0 ? -h : h
        case .points(let all): var most = -Float.infinity; for q in all { let k = simd_dot(q, v); if k > most { (most, p) = (k, q) } }
        default: break
        }
        if round > 0 { let l = length(v); if l > 0 { p += v / l * round } }
        return m.point(p)
    }

    /// Where a ray comes in, as a part of `d`, and what stands upright there; from inside there is no such place.
    func hit(_ o: SIMD3<Float>, _ d: SIMD3<Float>) -> (Float, SIMD3<Float>)? {
        let p = back.point(o), v = back.way(d)
        func ball(_ c: SIMD3<Float>) -> (Float, SIMD3<Float>)? {
            let w = p - c, a = simd_dot(v, v), b = simd_dot(w, v), k = simd_dot(w, w) - round * round, e = b * b - a * k
            guard k > 0, e >= 0, a > 0 else { return nil }
            let t = (-b - e.squareRoot()) / a
            return t >= 0 && t <= 1 ? (t, (w + v * t) / round) : nil
        }
        var found: (Float, SIMD3<Float>)?
        switch kind {
        case .ball: found = ball(SIMD3())
        case .pill(let h):
            for c in [-h, h] { if let f = ball(SIMD3(0, c, 0)), f.0 < found?.0 ?? 2 { found = f } }
            let a = v.x * v.x + v.z * v.z, b = p.x * v.x + p.z * v.z, k = p.x * p.x + p.z * p.z - round * round, e = b * b - a * k
            if a > 0, e >= 0, k > 0 { let t = (-b - e.squareRoot()) / a, q = p + v * t; if t >= 0, t <= 1, abs(q.y) <= h, t < found?.0 ?? 2 { found = (t, SIMD3(q.x, 0, q.z) / round) } }
        case .box(let s):
            var near: Float = -1, far: Float = 1, side = SIMD3<Float>()
            for i in 0..<3 {
                if v[i] == 0 { if abs(p[i]) > s[i] { return nil }; continue }
                let a = (-s[i] - p[i]) / v[i], b = (s[i] - p[i]) / v[i], (x, y) = a < b ? (a, b) : (b, a)
                if x > near { near = x; side = SIMD3(); side[i] = v[i] > 0 ? -1 : 1 }
                far = min(far, y)
            }
            if near >= 0, near <= far { found = (near, side) }
        case .points(let all) where all.count == 3:
            let e = all[1] - all[0], f = all[2] - all[0], q = simd_cross(v, f), det = simd_dot(e, q)
            guard det > 0 else { return nil }
            let w = p - all[0], x = simd_dot(w, q) / det, r = simd_cross(w, e), y = simd_dot(v, r) / det, t = simd_dot(f, r) / det
            if x >= 0, y >= 0, x + y <= 1, t >= 0, t <= 1 { found = (t, simd_cross(e, f)) }
        default: return sweep(nil, o, d)
        }
        return found.map { t, n in (t, m.normal(n)) }
    }

    /// How far another body, or a point, can go before it is at this one: closer and closer by planes between the two (Gilbert, Johnson, Keerthi; van den Bergen's way for what moves).
    func sweep(_ o: Bulge?, _ from: SIMD3<Float>, _ d: SIMD3<Float>) -> (Float, SIMD3<Float>)? {
        func most(_ v: SIMD3<Float>) -> SIMD3<Float> { o.map { far(v) - $0.far(-v) } ?? far(v) }
        var t: Float = 0, x = from, n = SIMD3<Float>(), v = x - most(SIMD3(0, 1, 0)), all: [SIMD3<Float>] = []
        let small = max(1e-12, simd_dot(box.extents, box.extents) * 1e-10)
        for _ in 0..<64 {
            guard simd_dot(v, v) > small else { return t > 0 || o != nil ? (t, length(n) > 0 ? simd_normalize(n) : -simd_normalize(d)) : nil }
            let p = most(v), w = x - p, vw = simd_dot(v, w)
            if vw > 0 {
                let vd = simd_dot(v, d)
                if vd >= 0 { return nil }
                t -= vw / vd
                if t > 1 { return nil }
                x = from + d * t
                n = v
            }
            if !all.contains(p) { all.append(p) }
            let near = Self.nearest(all.map { x - $0 })
            (v, all) = (near.0, near.1.map { all[$0] })
            if all.count == 4 { return (t, length(n) > 0 ? simd_normalize(n) : -simd_normalize(d)) }
        }
        return simd_dot(v, v) < small * 1e4 ? (t, length(n) > 0 ? simd_normalize(n) : SIMD3(0, 1, 0)) : nil
    }
    /// Whether two bodies have a place in common; where they meet, more or less.
    func touches(_ o: Bulge) -> SIMD3<Float>? {
        let (a, b) = (box, o.box)
        guard a.min.x <= b.max.x, a.min.y <= b.max.y, a.min.z <= b.max.z, b.min.x <= a.max.x, b.min.y <= a.max.y, b.min.z <= a.max.z else { return nil }
        var v = m.columns.3.three - o.m.columns.3.three, all: [SIMD3<Float>] = []
        if length(v) == 0 { v = SIMD3(0, 1, 0) }
        for _ in 0..<32 {
            let p = far(-v) - o.far(v)
            // A plane is between them.
            if simd_dot(p, v) > 0 { return nil }
            if all.contains(p) { break }
            all.append(p)
            let near = Self.nearest(all)
            (v, all) = (near.0, near.1.map { all[$0] })
            if all.count == 4 || simd_dot(v, v) < 1e-12 { break }
        }
        let c = BoundingBox(min: simd_max(a.min, b.min), max: simd_min(a.max, b.max))
        return c.center
    }
    /// Of up to four points the nearest place to nothing between them, and which of them it takes
    static func nearest(_ p: [SIMD3<Float>]) -> (SIMD3<Float>, [Int]) {
        var best = (SIMD3<Float>(), [Int]()), least = Float.infinity
        for set in 1..<(1 << p.count) {
            let i = (0..<p.count).filter { set >> $0 & 1 == 1 }, a = p[i[0]]
            var q = a
            switch i.count {
            case 2:
                let e = p[i[1]] - a, k = simd_dot(e, e)
                guard k > 0 else { continue }
                let s = -simd_dot(a, e) / k
                guard s > 0, s < 1 else { continue }
                q = a + e * s
            case 3:
                let e = p[i[1]] - a, f = p[i[2]] - a, ee = simd_dot(e, e), ff = simd_dot(f, f), ef = simd_dot(e, f), ae = -simd_dot(a, e), af = -simd_dot(a, f), det = ee * ff - ef * ef
                guard det > 0 else { continue }
                let s = (ae * ff - af * ef) / det, r = (af * ee - ae * ef) / det
                guard s > 0, r > 0, s + r < 1 else { continue }
                q = a + e * s + f * r
            case 4:
                let m = simd_float3x3(p[i[1]] - a, p[i[2]] - a, p[i[3]] - a)
                guard abs(m.determinant) > 1e-18 else { continue }
                let s = m.inverse * -a
                guard s.x > 0, s.y > 0, s.z > 0, s.x + s.y + s.z < 1 else { continue }
                q = SIMD3()
            default: break
            }
            let k = simd_dot(q, q)
            if k < least { (least, best) = (k, (q, i)) }
        }
        return best
    }
}

public struct CollisionCastHit { public let entity: Entity, position: SIMD3<Float>, normal: SIMD3<Float>, distance: Float; public var triangleHit: TriangleHit? { nil }; public struct TriangleHit: Sendable { public let faceIndex: Int, uv: SIMD2<Float> } }
public enum CollisionCastQueryType: Hashable, Sendable { case nearest, all, any }

extension Scene {
    private func cast(_ q: CollisionCastQueryType, _ mask: CollisionGroup, _ e: Entity?, _ d: SIMD3<Float>, _ one: (Bulge) -> (Float, SIMD3<Float>, SIMD3<Float>)?) -> [CollisionCastHit] {
        var out: [(Float, CollisionCastHit)] = []
        let back = e?.world.inverse ?? matrix_identity_float4x4
        for (body, c) in colliders where !c.filter.group.isDisjoint(with: mask) {
            var best: (Float, SIMD3<Float>, SIMD3<Float>)?
            for s in c.shapes { for b in s.bulges(body.world) { if let f = one(b), f.0 < best?.0 ?? .infinity { best = f } } }
            if let (t, p, n) = best { out.append((t, CollisionCastHit(entity: body, position: back.point(p), normal: back.normal(n), distance: length(back.way(d)) * t))) }
        }
        out.sort { $0.0 < $1.0 }
        return q == .all ? out.map(\.1) : out.prefix(1).map(\.1)
    }
    public func raycast(origin o: SIMD3<Float>, direction d: SIMD3<Float>, length l: Float = 100, query q: CollisionCastQueryType = .all, mask m: CollisionGroup = .all, relativeTo e: Entity? = nil) -> [CollisionCastHit] { length(d) > 0 ? raycast(from: o, to: o + simd_normalize(d) * l, query: q, mask: m, relativeTo: e) : [] }
    public func raycast(from a: SIMD3<Float>, to b: SIMD3<Float>, query q: CollisionCastQueryType = .all, mask m: CollisionGroup = .all, relativeTo e: Entity? = nil) -> [CollisionCastHit] {
        let (a, b) = e.map { ($0.convert(position: a, to: nil), $0.convert(position: b, to: nil)) } ?? (a, b), d = b - a
        return cast(q, m, e, d) { s in s.hit(a, d).map { ($0.0, a + d * $0.0, $0.1) } }
    }
    public func convexCast(convexShape s: ShapeResource, fromPosition a: SIMD3<Float>, fromOrientation x: simd_quatf, toPosition b: SIMD3<Float>, toOrientation y: simd_quatf, query q: CollisionCastQueryType = .all, mask m: CollisionGroup = .all, relativeTo e: Entity? = nil) -> [CollisionCastHit] {
        let to = e?.world ?? matrix_identity_float4x4, from = to.point(a), d = to.point(b) - from
        let moving = s.bulges(Transform(rotation: Transform(matrix: to).rotation * x).matrix)
        return cast(q, m, e, d) { one in
            var best: (Float, SIMD3<Float>, SIMD3<Float>)?
            for p in moving { if let (t, n) = one.sweep(p, from, d), t < best?.0 ?? .infinity { best = (t, from + d * t + p.far(-n), n) } }
            return best
        }
    }
}
