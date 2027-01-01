import CoreGraphics

// A world of rigid things on a plane, for UIDynamicAnimator: what falls, swings, slides and hits what else is there. Lengths are points, and the time goes in steps of 1/120 s.
// The numbers are fitted to where Apple's simulator has the same things a tenth of a second after the other.

@_spi(Modules) public struct Vec {
    public var x = 0.0, y = 0.0
    public init(_ x: Double, _ y: Double) { (self.x, self.y) = (x, y) }
    public init(_ p: CGPoint) { (x, y) = (Double(p.x), Double(p.y)) }
    public static func + (a: Vec, b: Vec) -> Vec { Vec(a.x + b.x, a.y + b.y) }
    public static func - (a: Vec, b: Vec) -> Vec { Vec(a.x - b.x, a.y - b.y) }
    public static func * (a: Vec, k: Double) -> Vec { Vec(a.x * k, a.y * k) }
    public func dot(_ b: Vec) -> Double { x * b.x + y * b.y }
    public func cross(_ b: Vec) -> Double { x * b.y - y * b.x }
    public var long: Double { (x * x + y * y).squareRoot() }
    public func turned(_ c: Double, _ s: Double) -> Vec { Vec(c * x - s * y, s * x + c * y) }
    /// What a turn about the middle does to it
    public func spun(_ w: Double) -> Vec { Vec(-w * y, w * x) }
}

final class Body {
    var at: Vec, angle: Double, v = Vec(0, 0), spin = 0.0
    /// Around its middle, one after the other with the inside to the right; a single point with a radius is a circle.
    var corners: [Vec] = [], radius = 0.0, area: CGSize
    var friction = 0.2, bounce = 0.2, density = 1.0, resists = 0.1, resistsTurn = 0.1, charge = 0.0, isHeld = false, turns = true
    /// The reciprocals of how heavy it is and of how hard to turn. What is 100 by 100 points and as dense as usual weighs 1.
    var light = 0.0, loose = 0.0
    var push = Vec(0, 0), torque = 0.0, rests = 0.0
    fileprivate(set) var world: [Vec] = []
    init(at p: Vec, angle a: Double, size: CGSize) { (at, angle, area) = (p, a, size) }
    var weight: Double { max(1e-9, density * Double(area.width * area.height) / 10_000) }
    func weigh() {
        light = isHeld ? 0 : 1 / weight
        let w = Double(area.width), h = Double(area.height)
        loose = isHeld || !turns ? 0 : 12 / (weight * max(1e-9, w * w + h * h))
    }
    fileprivate func places() { let c = cos(angle), s = sin(angle); world = corners.map { at + $0.turned(c, s) } }
    func speed(at r: Vec) -> Vec { v + r.spun(spin) }
    fileprivate func kick(_ p: Vec, at r: Vec) { v = v + p * light; spin += loose * r.cross(p) }
}

/// One thing that two bodies, or a body and a place, have to keep to: along a line between two points of them, or in how they are turned.
struct Tie {
    let a: Body?, b: Body
    /// Nil for one of turns
    var along: Vec?, ra = Vec(0, 0), rb = Vec(0, 0)
    var mass = 0.0, soft = 0.0, bias = 0.0, low = -Double.infinity, high = Double.infinity, has = 0.0
    /// `off`: how far it is from what it is to be. `springs`: how often a second it swings, and how soon that ends.
    init(_ a: Body?, _ b: Body, along u: Vec?, _ ra: Vec, _ rb: Vec, off: Double, springs: (Double, Double)? = nil) {
        (self.a, self.b, along, self.ra, self.rb) = (a, b, u, ra, rb)
        var k = u.map { u in let p = ra.cross(u), q = rb.cross(u); return (a?.light ?? 0) + b.light + (a?.loose ?? 0) * p * p + b.loose * q * q } ?? (a?.loose ?? 0) + b.loose
        guard k > 0 else { return }
        if let (f, z) = springs {
            let m = 1 / k, w = 2 * .pi * f, h = World.step, d = 2 * m * z * w, s = m * w * w, g = h * (d + h * s)
            soft = g > 0 ? 1 / g : 0
            bias = off * h * s * soft
            k += soft
        } else { bias = off * 0.2 / World.step }
        mass = 1 / k
    }
    private var now: Double { guard let u = along else { return b.spin - (a?.spin ?? 0) }; return u.dot(b.speed(at: rb) - (a?.speed(at: ra) ?? Vec(0, 0))) }
    fileprivate func gives(_ p: Double) { if let u = along { b.kick(u * p, at: rb); a?.kick(u * -p, at: ra) } else { b.spin += b.loose * p; if let a { a.spin -= a.loose * p } } }
    fileprivate mutating func solve() {
        let was = has
        has = max(low, min(high, has - mass * (now + bias + soft * has)))
        gives(has - was)
    }
}

/// An edge that nothing goes through
struct Edge { let a: Vec, b: Vec, owner: ObjectIdentifier, name: AnyHashable?, part: Int }

@_spi(Modules) public final class World {
    static let step = 1.0 / 120
    /// How much room things have around them, and how far they may be in one another.
    private static let skin = 1.7, slop = 2.3
    struct Pair: Hashable { let owner: ObjectIdentifier, a: ObjectIdentifier, b: ObjectIdentifier?, name: AnyHashable?, part: Int }
    private struct Touch { let a: Body?, b: Body, n: Vec, p: Vec, ra: Vec, rb: Vec, gap: Double; var mass = 0.0, side = 0.0, back = 0.0, has = 0.0, rubs = 0.0; let grip: Double }
    private var last: [Pair: [(Vec, Double, Double)]] = [:]
    /// Those that touch each other now
    private(set) var meets: [Pair: CGPoint] = [:]

    func go(_ all: [Body], ties: [Tie], edges: [Edge], pairs: [(Body, Body, ObjectIdentifier)], of edged: [(Body, ObjectIdentifier)]) {
        let h = Self.step
        for b in all { b.weigh(); b.v = (b.v + b.push * (b.light * h)) * (1 / (1 + h * b.resists)); b.spin = (b.spin + b.torque * b.loose * h) / (1 + h * b.resistsTurn); b.places() }
        var touches: [(Pair, Int, Touch)] = [], now: [Pair: CGPoint] = [:]
        func meet(_ key: Pair, _ a: Body?, _ b: Body, _ m: (n: Vec, points: [(Vec, Double)])?) {
            guard let m, !m.points.isEmpty else { return }
            now[key] = CGPoint(x: m.points[0].0.x, y: m.points[0].0.y)
            for (i, (p, gap)) in m.points.enumerated() {
                let ra = a.map { p - $0.at } ?? Vec(0, 0), rb = p - b.at, t = Vec(-m.n.y, m.n.x)
                func mass(_ u: Vec) -> Double { let p = ra.cross(u), q = rb.cross(u), k = (a?.light ?? 0) + b.light + (a?.loose ?? 0) * p * p + b.loose * q * q; return k > 0 ? 1 / k : 0 }
                var one = Touch(a: a, b: b, n: m.n, p: p, ra: ra, rb: rb, gap: gap, grip: (b.friction * (a?.friction ?? 0.2)).squareRoot())
                (one.mass, one.side) = (mass(m.n), mass(t))
                let v = m.n.dot(b.speed(at: rb) - (a?.speed(at: ra) ?? Vec(0, 0)))
                if v < -40 { one.back = -v * max(b.bounce, a?.bounce ?? 0.2) }
                if let was = last[key], let old = was.min(by: { ($0.0 - p).long < ($1.0 - p).long }), (old.0 - p).long < 8, was.count == m.points.count { (one.has, one.rubs) = (old.1, old.2) }
                touches.append((key, i, one))
            }
        }
        for (b, owner) in edged { for e in edges where e.owner == owner { meet(Pair(owner: owner, a: ObjectIdentifier(b), b: nil, name: e.name, part: e.part), nil, b, Self.contact([e.a, e.b], 0, b.world, b.radius)) } }
        for (a, b, owner) in pairs where a.light + b.light > 0 { meet(Pair(owner: owner, a: ObjectIdentifier(a), b: ObjectIdentifier(b), name: nil, part: 0), a, b, Self.contact(a.world, a.radius, b.world, b.radius)) }
        var ties = ties
        for t in touches.map(\.2) { let p = t.n * t.has + Vec(-t.n.y, t.n.x) * t.rubs; t.b.kick(p, at: t.rb); t.a?.kick(p * -1, at: t.ra) }
        for _ in 0..<10 {
            for i in ties.indices { ties[i].solve() }
            for i in touches.indices {
                var t = touches[i].2
                let side = Vec(-t.n.y, t.n.x)
                func speed() -> Vec { t.b.speed(at: t.rb) - (t.a?.speed(at: t.ra) ?? Vec(0, 0)) }
                let rubbed = t.rubs, most = t.grip * t.has
                t.rubs = max(-most, min(most, t.rubs - t.side * side.dot(speed())))
                t.b.kick(side * (t.rubs - rubbed), at: t.rb); t.a?.kick(side * (rubbed - t.rubs), at: t.ra)
                let was = t.has
                t.has = max(0, t.has - t.mass * (t.n.dot(speed()) - t.back))
                t.b.kick(t.n * (t.has - was), at: t.rb); t.a?.kick(t.n * (was - t.has), at: t.ra)
                touches[i].2 = t
            }
        }
        last = [:]
        for (k, _, t) in touches { last[k, default: []].append((t.p, t.has, t.rubs)) }
        meets = now
        // A fast one doesn't get through an edge: it stops at it, and bounces with the next step.
        var moved: [ObjectIdentifier: (Vec, Double)] = [:]
        for b in all where b.light > 0 {
            var part = 1.0
            let d = b.v * h
            if d.long > 2 {
                for (one, owner) in edged where one === b { for e in edges where e.owner == owner {
                    let along = e.b - e.a, wide = along.long
                    guard wide > 0 else { continue }
                    var n = Vec(-along.y, along.x) * (1 / wide)
                    if n.dot(b.at - e.a) < 0 { n = n * -1 }
                    let falls = n.dot(d)
                    guard falls < 0 else { continue }
                    for c in b.world {
                        let far = n.dot(c - e.a) - b.radius - 1.2
                        guard far >= 0, far + falls < 0 else { continue }
                        let t = far / -falls, x = (c + d * t - e.a).dot(along) / wide
                        if x >= 0, x <= wide { part = min(part, t) }
                    }
                } }
            }
            moved[ObjectIdentifier(b)] = (b.at, b.angle)
            b.at = b.at + d * part
            b.angle += b.spin * h * part
        }
        // What is too far in one another is pushed apart.
        for _ in 0..<3 {
            for (_, _, t) in touches {
                func gone(_ b: Body, _ r: Vec) -> Vec { guard let (p, a) = moved[ObjectIdentifier(b)] else { return Vec(0, 0) }; return b.at - p + r.spun(b.angle - a) }
                let gap = t.gap + t.n.dot(gone(t.b, t.rb) - (t.a.map { gone($0, t.ra) } ?? Vec(0, 0))), c = max(-30, min(0, 0.2 * (gap + Self.slop)))
                guard c < 0 else { continue }
                let p = t.n * (-c * t.mass)
                t.b.at = t.b.at + p * t.b.light; t.b.angle += t.b.loose * t.rb.cross(p)
                if let a = t.a { a.at = a.at - p * a.light; a.angle -= a.loose * t.ra.cross(p) }
            }
        }
        for b in all { b.rests = b.light == 0 || b.v.long < 1.5 && abs(b.spin) < 0.035 ? b.rests + h : 0 }
    }

    // MARK: Where two of them touch
    /// The way out of the first for the second, and up to two points with how far they are from each other. Nil for those that are apart.
    public static func contact(_ a: [Vec], _ ra: Double, _ b: [Vec], _ rb: Double) -> (n: Vec, points: [(Vec, Double)])? {
        if b.count == 1 || a.count == 1 {
            if a.count == 1, b.count > 1 { return contact(b, rb, a, ra).map { ($0.n * -1, $0.points) } }
            let c = b[0], r = ra + rb
            var near = a[0], inside = a.count > 2
            if a.count > 1 {
                var far = Double.infinity
                for i in a.indices {
                    let p = a[i], e = a[(i + 1) % a.count] - p, l = e.dot(e), q = p + e * (l > 0 ? max(0, min(1, (c - p).dot(e) / l)) : 0), d = (c - q).long
                    if d < far { (far, near) = (d, q) }
                    if e.cross(c - p) < 0 { inside = false }
                }
            }
            let d = c - near, l = d.long, gap = (inside ? -l : l) - r - skin
            guard gap < 0, l > 1e-9 else { return nil }
            let n = d * ((inside ? -1 : 1) / l)
            return (n, [(c - n * rb, gap)])
        }
        func best(_ a: [Vec], _ b: [Vec]) -> (Double, Int) {
            var most = (-Double.infinity, 0)
            for i in a.indices {
                let e = a[(i + 1) % a.count] - a[i], l = e.long
                guard l > 0 else { continue }
                let n = Vec(e.y / l, -e.x / l), s = b.map { n.dot($0 - a[i]) }.min()!
                if s > most.0 { most = (s, i) }
            }
            return most
        }
        let (sa, ia) = best(a, b), (sb, ib) = best(b, a)
        guard max(sa, sb) < skin else { return nil }
        // The side of the one that shows further out of the other is the one to lie on.
        let turned = sb > sa + 0.1, one = turned ? b : a, other = turned ? a : b, i = turned ? ib : ia
        let p = one[i], q = one[(i + 1) % one.count], e = (q - p) * (1 / (q - p).long), n = Vec(e.y, -e.x)
        let j = other.indices.min { i, j in func s(_ k: Int) -> Double { let e = other[(k + 1) % other.count] - other[k], l = max(e.long, 1e-9); return n.dot(Vec(e.y / l, -e.x / l)) }; return s(i) < s(j) }!
        var c = [other[j], other[(j + 1) % other.count]]
        for (u, far) in [(e, e.dot(q)), (e * -1, (e * -1).dot(p))] {
            let d0 = u.dot(c[0]) - far, d1 = u.dot(c[1]) - far
            if d0 > 0, d1 > 0 { return nil }
            if d0 > 0 { c[0] = c[0] + (c[1] - c[0]) * (d0 / (d0 - d1)) } else if d1 > 0 { c[1] = c[1] + (c[0] - c[1]) * (d1 / (d1 - d0)) }
        }
        let points = c.map { ($0, n.dot($0 - p) - skin) }.filter { $0.1 < 0 }
        return points.isEmpty ? nil : (turned ? n * -1 : n, points)
    }
}
