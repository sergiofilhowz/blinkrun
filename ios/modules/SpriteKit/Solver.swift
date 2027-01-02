@_spi(Modules) import UIKit
@_spi(Modules) import CoreGraphics

// What makes bodies move: pulls and pushes, what touches what, and what each pair then does to the other, over and over until all agree.
// The constants that SpriteKit shares with UIKit's dynamics were measured there.
//
// This follows the source of Box2D 2.3, Copyright (c) 2006-2013 Erin Catto, whose licence is in THIRD_PARTY_NOTICES.md: the pairs of bodies, where they
// touch, how two points of one side are solved together, the joints, the order of an island, the time of impact and sleep. It is not the original
// software: it is written anew in Swift and altered, by what Apple's SpriteKit answers.

/// One thing that two bodies have to keep to: along a line between two points of them, or in how they are turned
@MainActor struct Row {
    let a: SKPhysicsBody, b: SKPhysicsBody, along: Vec?, ra: Vec, rb: Vec, off: Double
    /// `isPair`: one of two that hold a point together
    var bias = 0.0, low = -Double.infinity, high = Double.infinity, has = 0.0, isMotor = false, isPair = false
    private var mass = 0.0, soft = 0.0, isNear = false
    /// `off`: how far it is from what it is to be. `springs`: how often a second it swings, and how soon that ends.
    init(_ a: SKPhysicsBody, _ b: SKPhysicsBody, _ u: Vec?, _ ra: Vec, _ rb: Vec, _ off: Double, _ springs: (Double, Double)?, _ h: Double) {
        (self.a, self.b, along, self.ra, self.rb, self.off) = (a, b, u, ra, rb, off)
        var k = u.map { u in let p = ra.cross(u), q = rb.cross(u); return a.light + b.light + a.loose * p * p + b.loose * q * q } ?? a.loose + b.loose
        guard k > 0 else { return }
        if let (f, z) = springs {
            let m = 1 / k, w = 2 * .pi * f, d = 2 * m * z * w, s = m * w * w, g = h * (d + h * s)
            soft = g > 0 ? 1 / g : 0
            bias = off * h * s * soft
            k += soft
        }
        mass = 1 / k
    }
    /// A bound that is still so far away
    mutating func nears(_ gap: Double, _ h: Double) { (bias, isNear) = (gap / h, true) }
    private var now: Double { guard let u = along else { return b.w - a.w }; return u.dot(b.speed(at: rb) - a.speed(at: ra)) }
    func gives(_ p: Double) {
        guard let u = along else { b.w += b.loose * p; a.w -= a.loose * p; return }
        b.v = b.v + u * (p * b.light); b.w += b.loose * rb.cross(u) * p
        a.v = a.v - u * (p * a.light); a.w -= a.loose * ra.cross(u) * p
    }
    mutating func solve() {
        let was = has
        has = max(low, min(high, has - mass * (now + bias + soft * has)))
        gives(has - was)
    }
    /// Puts right where they are, not how fast, and says whether that was hardly needed.
    func settles() -> Bool {
        guard soft == 0, !isMotor, !isNear else { return true }
        let p = -mass * max(-30, min(30, off)), isFine = abs(off) <= (along == nil ? 0.0349 : SKPhysicsWorld.slop)
        if (p < 0 && low == 0) || (p > 0 && high == 0) { return true }
        guard let u = along else { b.angle += b.loose * p; a.angle -= a.loose * p; return isFine }
        b.at = b.at + u * (p * b.light); b.angle += b.loose * rb.cross(u) * p
        a.at = a.at - u * (p * a.light); a.angle -= a.loose * ra.cross(u) * p
        return isFine
    }
}

/// Where a body is: from its own space, whose origin is its middle, to the scene and back
struct Pose {
    let at: Vec, c: Double, s: Double
    init(_ p: Vec, _ a: Double) { (at, c, s) = (p, cos(a), sin(a)) }
    @MainActor init(_ b: SKPhysicsBody) { self.init(b.at, b.angle) }
    func place(_ p: Vec) -> Vec { at + p.turned(c, s) }
    func turn(_ p: Vec) -> Vec { p.turned(c, s) }
    func back(_ p: Vec) -> Vec { (p - at).turned(c, -s) }
    func unturn(_ p: Vec) -> Vec { p.turned(c, -s) }
}

/// Where a piece of one body lies against a piece of another, and what each does to the other there. As Erin Catto's Box2D does it, which Apple's physics is made from: that is how its numbers come out.
@MainActor struct Touch {
    struct Point { var own: Vec, id: Int, has = 0.0, rubs = 0.0, ra = Vec(0, 0), rb = Vec(0, 0), mass = 0.0, side = 0.0, back = 0.0 }
    /// Two points against each other, or points of one against a side of the other
    private enum Kind { case points, first, second }
    let a: SKPhysicsBody, b: SKPhysicsBody, part: Int
    private let kind: Kind, way: Vec, place: Vec, ra: Double, rb: Double
    var points: [Point] = [], key: (ObjectIdentifier, ObjectIdentifier)?
    /// What moves of each: one whose mask says so is hit by the other and doesn't give way, although the two are weighed as if both did.
    let la: Double, ia: Double, lb: Double, ib: Double
    private func weight(_ p: Double, _ q: Double) -> Double { a.light + b.light + a.loose * p * p + b.loose * q * q }
    /// In the scene, from the first to the second, and the first point between them
    private(set) var n = Vec(0, 1), middle = Vec(0, 0)
    private var k12 = 0.0, isPair = false

    init?(_ a: SKPhysicsBody, _ b: SKPhysicsBody, _ part: Int, _ p: SKPhysicsBody.Piece, _ q: SKPhysicsBody.Piece) {
        (self.a, self.b, self.part, ra, rb) = (a, b, part, p.skin, q.skin)
        let (x, y) = (a.collisionBitMask & b.categoryBitMask != 0, b.collisionBitMask & a.categoryBitMask != 0)
        (la, ia, lb, ib) = (x ? a.light : 0, x ? a.loose : 0, y ? b.light : 0, y ? b.loose : 0)
        let f = Pose(a), g = Pose(b), all = p.skin + q.skin
        if p.corners.count == 1, q.corners.count == 1 {
            guard (g.place(q.corners[0]) - f.place(p.corners[0])).long <= all else { return nil }
            (kind, way, place, points) = (.points, Vec(0, 0), p.corners[0], [Point(own: q.corners[0], id: 0)])
        } else if p.corners.count == 1 || q.corners.count == 1 {
            let isFirst = q.corners.count == 1, side = isFirst ? p.corners : q.corners, ball = isFirst ? q.corners[0] : p.corners[0], c = isFirst ? f.back(g.place(ball)) : g.back(f.place(ball))
            guard let (n, at) = Self.near(side, c, all) else { return nil }
            (kind, way, place, points) = (isFirst ? .first : .second, n, at, [Point(own: ball, id: 0)])
        } else {
            guard let (isFirst, n, at, all) = Self.faces(p.corners, f, q.corners, g, all) else { return nil }
            (kind, way, place, points) = (isFirst ? .first : .second, n, at, all)
        }
        moves()
    }
    /// What of a shape a round thing with its middle there lies on: which way that is, and a point of it
    private static func near(_ p: [Vec], _ c: Vec, _ r: Double) -> (Vec, Vec)? {
        var (most, i) = (-Double.infinity, 0)
        func out(_ i: Int) -> Vec { let e = p[(i + 1) % p.count] - p[i]; return Vec(e.y, -e.x) * (1 / max(e.long, 1e-12)) }
        if p.count > 2 { for k in p.indices { let s = out(k).dot(c - p[k]); if s > most { (most, i) = (s, k) } } } else if out(0).dot(c - p[0]) < 0 { i = 1 }
        if p.count > 2, most > r { return nil }
        let (u, v) = (p[i], p[(i + 1) % p.count])
        if p.count > 2, most < 1e-9 { return (out(i), (u + v) * 0.5) }
        for (x, y) in [(u, v), (v, u)] where (c - x).dot(y - x) <= 0 {
            let d = c - x, l = d.long
            return l > r ? nil : (l > 1e-9 ? d * (1 / l) : out(i), x)
        }
        return out(i).dot(c - u) > r ? nil : (out(i), u)
    }
    /// The side of one that the other lies on with one or two of its corners, cut to how wide it is
    private static func faces(_ p: [Vec], _ f: Pose, _ q: [Vec], _ g: Pose, _ r: Double) -> (Bool, Vec, Vec, [Point])? {
        func best(_ p: [Vec], _ f: Pose, _ q: [Vec], _ g: Pose) -> (Double, Int) {
            let q = q.map { f.back(g.place($0)) }
            var most = (-Double.infinity, 0)
            // Of the two sides of an edge it is the one where the middle of the other is.
            let middle = q.reduce(Vec(0, 0)) { $0 + $1 } * (1 / Double(q.count))
            for i in p.indices {
                let e = p[(i + 1) % p.count] - p[i], n = Vec(e.y, -e.x) * (1 / max(e.long, 1e-12))
                if p.count == 2, n.dot(middle - p[i]) < 0 { continue }
                let s = q.map { n.dot($0 - p[i]) }.min()!
                if s > most.0 { most = (s, i) }
            }
            return most
        }
        let (sa, ia) = best(p, f, q, g), (sb, ib) = best(q, g, p, f)
        // What comes to an edge is stopped already at twice the room that an edge has, and lies on the edge rather than the edge on it.
        let isEdge = min(p.count, q.count) == 2, r = isEdge ? 0.018 * metre : r
        guard max(sa, sb) <= r else { return nil }
        let isFirst = !isEdge ? sb <= sa + 0.0675 : p.count == 2 ? sb <= 0.98 * sa + 0.15 : sa > 0.98 * sb + 0.15, (one, x, other, y, i) = isFirst ? (p, f, q, g, ia) : (q, g, p, f, ib)
        let u = one[i], v = one[(i + 1) % one.count], e = (v - u) * (1 / max((v - u).long, 1e-12)), n = Vec(e.y, -e.x)
        let j = other.indices.min { i, j in
            func s(_ k: Int) -> Double { let e = other[(k + 1) % other.count] - other[k]; return n.dot(x.unturn(y.turn(Vec(e.y, -e.x)))) / max(e.long, 1e-12) }
            return s(i) < s(j)
        }!
        let t = (j + 1) % other.count
        var c = [(x.back(y.place(other[j])), i * 64 + j), (x.back(y.place(other[t])), i * 64 + t)]
        for (w, far, id) in [(e * -1, -e.dot(u) + (isEdge ? 0 : r), 1 << 16), (e, e.dot(v) + (isEdge ? 0 : r), 1 << 17)] {
            let (d0, d1) = (w.dot(c[0].0) - far, w.dot(c[1].0) - far)
            if d0 > 0, d1 > 0 { return nil }
            if d0 * d1 < 0 { let m = (c[0].0 + (c[1].0 - c[0].0) * (d0 / (d0 - d1)), id | (d0 > 0 ? c[0].1 : c[1].1)); c = d0 <= 0 ? [c[0], m] : [c[1], m] }
        }
        let own = c.filter { n.dot($0.0 - u) <= r }.map { Point(own: y.back(x.place($0.0)), id: $0.1 | (isFirst ? 0 : 1 << 18)) }
        return own.isEmpty ? nil : (isFirst, n, (u + v) * 0.5, own)
    }
    /// Where its points are as both are now, and how far apart they are there
    private func now(_ i: Int, _ f: Pose, _ g: Pose) -> (n: Vec, p: Vec, middle: Vec, gap: Double) {
        switch kind {
        case .points:
            let (u, v) = (f.place(place), g.place(points[0].own)), d = v - u, l = d.long, n = l > 1e-9 ? d * (1 / l) : Vec(1, 0)
            return (n, (u + v) * 0.5, (u + n * ra + v - n * rb) * 0.5, l - ra - rb)
        case .first, .second:
            let isFirst = kind == .first, (x, y) = isFirst ? (f, g) : (g, f), n = x.turn(way), c = y.place(points[i].own), d = n.dot(c - x.place(place)), (r, q) = isFirst ? (ra, rb) : (rb, ra)
            return (isFirst ? n : n * -1, c, c + n * ((r - d - q) * 0.5), d - ra - rb)
        }
    }
    mutating func moves() { let o = now(0, Pose(a), Pose(b)); (n, middle) = (o.n, o.middle) }

    // MARK: Agreeing
    private var speeds: (Int) -> Vec { { i in b.v + points[i].rb.spun(b.w) - a.v - points[i].ra.spun(a.w) } }
    private func gives(_ i: Int, _ p: Vec) { b.v = b.v + p * lb; b.w += ib * points[i].rb.cross(p); a.v = a.v - p * la; a.w -= ia * points[i].ra.cross(p) }
    /// How hard each point is to move, and how fast it is to leave
    mutating func readies() {
        let f = Pose(a), g = Pose(b), t = { Vec($0.y, -$0.x) }(now(0, f, g).n)
        for i in points.indices {
            let o = now(i, f, g)
            if i == 0 { (n, middle) = (o.n, o.middle) }
            (points[i].ra, points[i].rb) = (o.middle - a.at, o.middle - b.at)
            func mass(_ u: Vec) -> Double { let k = weight(points[i].ra.cross(u), points[i].rb.cross(u)); return k > 0 ? 1 / k : 0 }
            (points[i].mass, points[i].side) = (mass(n), mass(t))
            let v = n.dot(speeds(i))
            points[i].back = v < -SKPhysicsWorld.bounces ? -v * Double(max(a.restitution, b.restitution)) : 0
        }
        guard points.count == 2, points[0].mass > 0 else { return }
        let (p, q, r, s) = (points[0].ra.cross(n), points[0].rb.cross(n), points[1].ra.cross(n), points[1].rb.cross(n)), k1 = 1 / points[0].mass, k2 = 1 / points[1].mass
        k12 = a.light + b.light + a.loose * p * r + b.loose * q * s
        isPair = k1 * k1 < 1000 * (k1 * k2 - k12 * k12)
        if !isPair { points.removeLast() }
    }
    func warms() { for i in points.indices { gives(i, n * points[i].has + Vec(n.y, -n.x) * points[i].rubs) } }
    mutating func solve() {
        let t = Vec(n.y, -n.x), grip = (Double(a.friction) * Double(b.friction)).squareRoot()
        for i in points.indices {
            let most = grip * points[i].has, rubs = max(-most, min(most, points[i].rubs - points[i].side * t.dot(speeds(i))))
            gives(i, t * (rubs - points[i].rubs))
            points[i].rubs = rubs
        }
        func takes(_ x: [Double]) { for i in points.indices { gives(i, n * (x[i] - points[i].has)) }; for i in points.indices { points[i].has = x[i] } }
        guard isPair else {
            if points[0].mass > 0 { takes([max(0, points[0].has - points[0].mass * (n.dot(speeds(0)) - points[0].back))]) }
            return
        }
        // Both at once: each pushes or is left, whichever fits.
        let k1 = 1 / points[0].mass, k2 = 1 / points[1].mass, (h1, h2) = (points[0].has, points[1].has)
        let b1 = n.dot(speeds(0)) - points[0].back - k1 * h1 - k12 * h2, b2 = n.dot(speeds(1)) - points[1].back - k12 * h1 - k2 * h2, d = k1 * k2 - k12 * k12
        let x = -(k2 * b1 - k12 * b2) / d, y = -(k1 * b2 - k12 * b1) / d
        if x >= 0, y >= 0 { return takes([x, y]) }
        let u = -b1 / k1, v = -b2 / k2
        if u >= 0, k12 * u + b2 >= 0 { takes([u, 0]) } else if v >= 0, k12 * v + b1 >= 0 { takes([0, v]) } else if b1 >= 0, b2 >= 0 { takes([0, 0]) }
    }
    /// Takes a part of how deep they are in one another away, and says how deep that was.
    func settles(_ part: Double) -> Double {
        var most = 0.0
        for i in points.indices {
            let o = now(i, Pose(a), Pose(b)), c = max(-30, min(0, part * (o.gap + SKPhysicsWorld.slop)))
            most = min(most, o.gap)
            guard c < 0 else { continue }
            let p = o.p - a.at, q = o.p - b.at, u = p.cross(o.n), w = q.cross(o.n), k = weight(u, w)
            guard k > 0 else { continue }
            a.at = a.at - o.n * (-c / k * la); a.angle -= ia * u * (-c / k)
            b.at = b.at + o.n * (-c / k * lb); b.angle += ib * w * (-c / k)
        }
        return most
    }
}

@MainActor @preconcurrency open class SKPhysicsWorld: NSObject, NSSecureCoding {
    override init() { super.init() }
    public required init?(coder c: NSCoder) { super.init(); read(c) }
    open func encode(with c: NSCoder) { write(c) }
    open override var classForKeyedArchiver: AnyClass? { PKPhysicsWorld.self }
    nonisolated open class var supportsSecureCoding: Bool { true }
    /// In metres
    open var gravity = CGVector(dx: 0, dy: CGFloat(Float(-9.8))) { didSet { gravity = CGVector(dx: gravity.dx.short, dy: gravity.dy.short); if gravity != oldValue { for b in bodies { b.wakes() } } } }
    open var speed: CGFloat = 1
    open weak var contactDelegate: (any SKPhysicsContactDelegate)?
    weak var scene: SKScene?
    var bodies: [SKPhysicsBody] = []
    private(set) var joints: [SKPhysicsJoint] = []
    open func add(_ j: SKPhysicsJoint) {
        if j.bodyA.world !== self || j.bodyB.world !== self { breaks("Cannot add joint \(j) to world. Both bodies must be in a scene that the world belongs to") }
        guard !joints.contains(where: { $0 === j }) else { return }
        j.begins()
        joints.append(j)
        j.bodyA.wakes(); j.bodyB.wakes()
    }
    open func remove(_ j: SKPhysicsJoint) { joints.removeAll { $0 === j }; j.bodyA.wakes(); j.bodyB.wakes() }
    open func removeAllJoints() { for j in joints { remove(j) } }
    func forget(_ b: SKPhysicsBody) {
        bodies.removeAll { $0 === b }
        joints.removeAll { $0.bodyA === b || $0.bodyB === b }
        let id = ObjectIdentifier(b)
        known = known.filter { $0.a != id && $0.b != id }; last = last.filter { $0.key.a != id && $0.key.b != id }
        for (k, m) in meets where m.a === b || m.b === b { meets[k] = nil; (m.a === b ? m.b : m.a).wakes(); parted(k, m) }
    }

    // MARK: Steps
    static let step = 1.0 / 120
    /// How deep they may be in one another before they are pushed out, and how fast one has to come to bounce
    static let slop = 0.675, bounces = 25.0
    private struct Key: Hashable { let a: ObjectIdentifier, b: ObjectIdentifier }
    /// Two that touch each other now
    private struct Meeting { let a: SKPhysicsBody, b: SKPhysicsBody, tells: Bool, since: Int; var touch: Touch, hit = 0.0 }
    private var meets: [Key: Meeting] = [:], count = 0, left = 0.0
    /// Who has touched whom, and since then doesn't get through what stands still, however fast
    private var known: Set<Key> = []
    private var last: [Key: [Touch]] = [:]

    /// So many steps as fit into the time, and then who met whom is told.
    func goes(_ seconds: Double, _ s: SKScene) {
        guard !bodies.isEmpty else { return }
        left += seconds * Double(speed)
        let fields = fields(s)
        var n = 0
        // One that lacks a tenth is made as well.
        while left >= Self.step * 0.9, n < 120 { left -= Self.step; n += 1; go(Self.step, fields) }
        if n > 0 { for b in bodies { (b.push, b.torque) = (Vec(0, 0), 0) } }
        for b in bodies { b.shows() }
        tells()
    }
    /// What to tell. Where they touch is said as it is when it is told, or when they parted if that was before.
    private struct News { let key: Key, begins: Bool; var touch: Touch, hit: Double, isOver: Bool }
    private var news: [News] = []
    private func parted(_ k: Key, _ m: Meeting) {
        var t = m.touch
        t.moves()
        for i in news.indices where news[i].key == k && !news[i].isOver { news[i].touch = t; news[i].isOver = true }
        if m.tells { news.append(News(key: k, begins: false, touch: t, hit: 0, isOver: true)) }
    }
    private func tells() {
        let all = news.map { n in var n = n; if !n.isOver { if let m = meets[n.key] { n.touch = m.touch }; n.touch.moves() }; return n }
        news = []
        for n in all { let c = SKPhysicsContact(n.touch.a, n.touch.b, n.touch.middle, n.touch.n, n.hit); if n.begins { contactDelegate?.didBegin?(c) } else { contactDelegate?.didEnd?(c) } }
    }
    private func fields(_ s: SKScene) -> [SKFieldNode] { var all: [SKFieldNode] = []; s.each { if let f = $0 as? SKFieldNode, f.isEnabled, f.categoryBitMask != 0 { all.append(f) } }; return all }

    /// Who may touch whom: from left to right, those whose rooms overlap
    private func pairs(_ rooms: [(body: SKPhysicsBody, room: (Double, Double, Double, Double), at: Int)], _ f: (SKPhysicsBody, SKPhysicsBody, Key) -> Void) {
        let rooms = rooms.sorted { $0.room.0 < $1.room.0 }, tied = Set(joints.map { Key(a: ObjectIdentifier($0.bodyA), b: ObjectIdentifier($0.bodyB)) })
        for i in rooms.indices {
            for k in rooms.indices.dropFirst(i + 1) {
                if rooms[k].room.0 > rooms[i].room.1 { break }
                guard rooms[k].room.2 <= rooms[i].room.3, rooms[i].room.2 <= rooms[k].room.3 else { continue }
                let (x, y) = rooms[i].at < rooms[k].at ? (rooms[i].body, rooms[k].body) : (rooms[k].body, rooms[i].body)
                guard x.light + x.loose + y.light + y.loose > 0, !(x.isEdge && y.isEdge) else { continue }
                let key = Key(a: ObjectIdentifier(x), b: ObjectIdentifier(y))
                if tied.isEmpty || !tied.contains(key) && !tied.contains(Key(a: key.b, b: key.a)) { f(x, y, key) }
            }
        }
    }
    private static func pushes(_ a: SKPhysicsBody, _ b: SKPhysicsBody) -> Bool { a.collisionBitMask & b.categoryBitMask != 0 || b.collisionBitMask & a.categoryBitMask != 0 }
    private static func tells(_ a: SKPhysicsBody, _ b: SKPhysicsBody) -> Bool { a.contactTestBitMask & b.categoryBitMask != 0 || b.contactTestBitMask & a.categoryBitMask != 0 }

    /// From the youngest body on to what it touches, and from there on: first what stands still. Who is asked last is right about the most.
    private func ordered(_ all: [Touch]) -> [Touch] {
        guard all.count > 1 else { return all }
        var of: [ObjectIdentifier: [Int]] = [:], out: [Touch] = [], took = [Bool](repeating: false, count: all.count), been: Set<ObjectIdentifier> = []
        for (i, t) in all.enumerated() { of[ObjectIdentifier(t.a), default: []].append(i); of[ObjectIdentifier(t.b), default: []].append(i) }
        for b in bodies.reversed() where !b.isStill && of[ObjectIdentifier(b)] != nil {
            var next = [b]
            while let b = next.popLast() {
                guard been.insert(ObjectIdentifier(b)).inserted else { continue }
                let own = of[ObjectIdentifier(b)]!, other = { (i: Int) in all[i].a === b ? all[i].b : all[i].a }
                for i in own.filter({ other($0).isStill }) + own.filter({ !other($0).isStill }) where !took[i] { took[i] = true; out.append(all[i]); if !other(i).isStill { next.append(other(i)) } }
            }
        }
        return out
    }
    /// How hard the hardest point was hit
    private static func hit(_ all: some Sequence<Touch>) -> Double { all.reduce(0) { max($0, $1.points.reduce(0) { max($0, $1.has) }) } }

    private func go(_ h: Double, _ fields: [SKFieldNode]) {
        count += 1
        let g = Vec(Double(gravity.dx), Double(gravity.dy)) * metre
        // Who touches whom, as they lie now
        var touches: [Touch] = [], now: [Key: Meeting] = [:]
        pairs(bodies.enumerated().map { ($0.element, $0.element.isEdge ? Self.room($0.element) : ($0.element.at.x - $0.element.reach - 2, $0.element.at.x + $0.element.reach + 2, $0.element.at.y - $0.element.reach - 2, $0.element.at.y + $0.element.reach + 2), $0.offset) }) { a, b, key in
            guard !(a.sleeps && b.sleeps) || meets[key] != nil else { return }
            let pushes = Self.pushes(a, b), tells = Self.tells(a, b)
            guard pushes || tells else { return }
            for (m, p) in a.own.enumerated() {
                for (n, q) in b.own.enumerated() {
                    guard var t = Touch(a, b, m * 4096 + n, p, q) else { continue }
                    if now[key] == nil { now[key] = Meeting(a: a, b: b, tells: tells, since: meets[key]?.since ?? count, touch: t) }
                    guard pushes else { continue }
                    if let old = last[key]?.first(where: { $0.part == t.part }) { for i in t.points.indices { if let o = old.points.first(where: { $0.id == t.points[i].id }) { (t.points[i].has, t.points[i].rubs) = (o.has, o.rubs) } } }
                    t.key = (key.a, key.b)
                    touches.append(t)
                }
            }
        }
        for (k, m) in meets where now[k] == nil { parted(k, m); m.a.wakes(); m.b.wakes() }
        // One that is awake wakes those that it touches.
        for m in now.values where m.a.sleeps != m.b.sleeps && m.since == count { m.a.wakes(); m.b.wakes() }
        touches.removeAll { ($0.a.sleeps || $0.a.isStill) && ($0.b.sleeps || $0.b.isStill) }

        // A field that says so keeps the scene's gravity from those that it reaches.
        for b in bodies where !b.sleeps && (b.light > 0 || b.loose > 0) {
            var pull = b.affectedByGravity ? g : Vec(0, 0), push = Vec(0, 0)
            if !fields.isEmpty { for f in fields where f.categoryBitMask & b.fieldBitMask != 0 { if let p = f.pulls(b) { if f.isExclusive { (pull, push) = (Vec(0, 0), Vec(0, 0)) }; push = push + p } } }
            if b.light > 0 { b.v = (b.v + (pull + (push * metre + b.push) * b.light) * h) * (1 / (1 + h * Double(b.linearDamping))) }
            b.w = (b.w + b.torque * metre * metre * b.loose * h) / (1 + h * Double(b.angularDamping))
        }
        var rows: [Row] = [], of: [SKPhysicsJoint] = []
        for j in joints where !(j.bodyA.sleeps && j.bodyB.sleeps) {
            let own = j.rows(h)
            for (i, r) in own.enumerated() { var r = r; if j.had.count == own.count { r.has = r.isPair ? j.pull.dot(r.along!) : max(r.low, min(r.high, j.had[i])) }; rows.append(r); of.append(j) }
        }
        touches = ordered(touches)
        for i in touches.indices { touches[i].readies() }
        for t in touches { t.warms() }
        for r in rows { r.gives(r.has) }
        for _ in 0..<8 {
            for i in rows.indices { rows[i].solve() }
            for i in touches.indices { touches[i].solve() }
        }
        for j in joints { (j.had, j.pull, j.reactionForce, j.reactionTorque) = ([], Vec(0, 0), .zero, 0) }
        for (i, r) in rows.enumerated() {
            let j = of[i]
            j.had.append(r.has)
            guard let u = r.along else { j.reactionTorque += CGFloat(r.has / h / metre / metre); continue }
            if r.isPair { j.pull = j.pull + u * r.has }
            j.reactionForce.dx += CGFloat(u.x * r.has / h); j.reactionForce.dy += CGFloat(u.y * r.has / h)
        }

        var was: [ObjectIdentifier: Spot] = [:]
        for b in bodies where !b.sleeps && !b.isStill {
            was[ObjectIdentifier(b)] = Spot(b)
            b.goes(h)
        }
        for _ in 0..<3 {
            var most = 0.0, isFine = true
            for i in touches.indices { most = min(most, touches[i].settles(0.2)) }
            for j in joints where !(j.bodyA.sleeps && j.bodyB.sleeps) { for r in j.rows(h) { if !r.settles() { isFine = false } } }
            if most >= -3 * Self.slop - 1e-5, isFine { break }
        }
        last = [:]
        for t in touches { last[Key(a: t.key!.0, b: t.key!.1), default: []].append(t) }
        for (k, v) in last { now[k]?.hit = Self.hit(v) }
        for t in touches { known.insert(Key(a: t.key!.0, b: t.key!.1)) }
        stops(h, was, &now)
        for i in news.indices where !news[i].isOver { if let m = now[news[i].key] { news[i].hit = max(news[i].hit, m.hit) } }
        for (k, m) in now where m.since == count && m.tells { news.append(News(key: k, begins: true, touch: m.touch, hit: m.hit, isOver: false)) }
        meets = now
        rests(h)
    }

    // MARK: Before they are through
    /// Where one was and is within a step
    private struct Spot {
        var at: Vec, angle: Double, part = 0.0
        init(_ b: SKPhysicsBody) { (at, angle) = (b.at, b.angle) }
        /// Goes on to a part of the step at whose end `b` is.
        func there(_ b: SKPhysicsBody, _ t: Double) -> Pose { let k = part < 1 ? (t - part) / (1 - part) : 0; return Pose(at + (b.at - at) * k, angle + (b.angle - angle) * k) }
        mutating func goes(_ b: SKPhysicsBody, _ t: Double) { let k = part < 1 ? (t - part) / (1 - part) : 0; (at, angle, part) = (at + (b.at - at) * k, angle + (b.angle - angle) * k, t) }
    }
    /// What comes to something that stands still, or asks for it, is taken back to where it meets that and bounces from there for the rest of the step.
    private func stops(_ h: Double, _ was: [ObjectIdentifier: Spot], _ now: inout [Key: Meeting]) {
        var was = was, all: [(a: SKPhysicsBody, b: SKPhysicsBody, key: Key, often: Int, at: Double?)] = []
        func asks(_ b: SKPhysicsBody) -> Bool { b.usesPreciseCollisionDetection && !b.isStill }
        guard !was.isEmpty, bodies.contains(where: { asks($0) }) || !known.isEmpty else { return }
        pairs(bodies.enumerated().map { o in
            let b = o.element
            if b.isEdge { return (b, Self.room(b), o.offset) }
            let p = was[ObjectIdentifier(b)]?.at ?? b.at, r = b.reach + 2
            return (b, (min(p.x, b.at.x) - r, max(p.x, b.at.x) + r, min(p.y, b.at.y) - r, max(p.y, b.at.y) + r), o.offset)
        }) { a, b, key in
            guard Self.pushes(a, b), asks(a) || asks(b) || (a.isStill || b.isStill) && known.contains(key) else { return }
            all.append((a, b, key, 0, -1))
        }
        func spot(_ b: SKPhysicsBody) -> Spot { was[ObjectIdentifier(b)] ?? Spot(b) }
        for _ in 0..<(all.count * 8) {
            var first: (Int, Double)?
            for i in all.indices where all[i].often < 8 {
                let p = all[i]
                if p.at == -1 { all[i].at = meet(p.a, spot(p.a), p.b, spot(p.b)) }
                if let t = all[i].at, t < first?.1 ?? 1 { first = (i, t) }
            }
            guard let (i, t) = first else { return }
            all[i].often += 1
            let (a, b) = (all[i].a, all[i].b), moving = [a, b].filter { !$0.isStill }
            let ends = moving.map { ($0, $0.at, $0.angle, spot($0)) }
            for b in moving { var s = spot(b); s.goes(b, t); was[ObjectIdentifier(b)] = s; (b.at, b.angle) = (s.at, s.angle) }
            func touching(_ a: SKPhysicsBody, _ b: SKPhysicsBody) -> [Touch] { a.own.enumerated().flatMap { m, p in b.own.enumerated().compactMap { n, q in Touch(a, b, m * 4096 + n, p, q) } } }
            var touches = touching(a, b)
            guard !touches.isEmpty else { for (b, p, g, s) in ends { (b.at, b.angle) = (p, g); was[ObjectIdentifier(b)] = s }; all[i].at = nil; continue }
            let own = touches.count
            // What else they touch there that stands still is part of it.
            for p in all where p.key != all[i].key && (p.a.isStill && moving.contains { $0 === p.b } || p.b.isStill && moving.contains { $0 === p.a }) { touches += touching(p.a, p.b) }
            for _ in 0..<20 {
                var most = 0.0
                for i in touches.indices { most = min(most, touches[i].settles(0.75)) }
                if most >= -1.5 * Self.slop - 1e-5 { break }
            }
            for b in moving { was[ObjectIdentifier(b)]!.at = b.at; was[ObjectIdentifier(b)]!.angle = b.angle }
            for i in touches.indices { touches[i].readies() }
            for _ in 0..<8 { for i in touches.indices { touches[i].solve() } }
            for b in moving { b.goes(h * (1 - t)) }
            let hit = Self.hit(touches[..<own]), key = all[i].key
            if now[key] == nil { now[key] = Meeting(a: a, b: b, tells: Self.tells(a, b), since: count, touch: touches[0], hit: hit) } else { now[key]!.hit = max(now[key]!.hit, hit) }
            for k in all.indices where moving.contains(where: { $0 === all[k].a || $0 === all[k].b }) { all[k].at = -1 }
        }
    }
    /// At which part of the step one is as deep in the other as it may be, if it gets there and is still so at its end
    private func meet(_ a: SKPhysicsBody, _ p: Spot, _ b: SKPhysicsBody, _ q: Spot) -> Double? {
        var (p, q) = (p, q), best: Double?
        let from = max(p.part, q.part)
        guard from < 1 else { return nil }
        if p.part < from { p.goes(a, from) }
        if q.part < from { q.goes(b, from) }
        for one in a.own {
            for other in b.own {
                let deep = max(Self.slop, one.skin + other.skin - 3 * Self.slop), near = 0.25 * Self.slop
                var t = from
                search: for _ in 0..<20 {
                    let (d, n) = Self.apart(one, p.there(a, t), other, q.there(b, t))
                    guard d >= 0 else { break }
                    if d < deep + near {
                        // One that is so deep from the start, but not at the end, gets out by itself.
                        if t == from, Self.apart(one, p.there(a, 1), other, q.there(b, 1)).0 > deep + near { break }
                        best = min(best ?? 1, t)
                        break
                    }
                    func far(_ t: Double) -> Double { let (f, g) = (p.there(a, t), q.there(b, t)); return other.corners.map { n.dot(g.place($0)) }.min()! - one.corners.map { n.dot(f.place($0)) }.max()! }
                    var (low, high, s1, s2) = (t, 1.0, far(t), far(1))
                    if s2 > deep + near { break }
                    if s2 > deep - near { t = 1; continue }
                    for i in 0..<50 {
                        let m = i % 2 == 1 ? low + (deep - s1) * (high - low) / (s2 - s1) : (low + high) / 2, s = far(m)
                        if abs(s - deep) < near { t = m; continue search }
                        if s > deep { (low, s1) = (m, s) } else { (high, s2) = (m, s) }
                    }
                    break
                }
            }
        }
        return best
    }
    /// How far two are from each other without what lies around them, or less than nothing, and which way is from the first to the second
    private static func apart(_ a: SKPhysicsBody.Piece, _ f: Pose, _ b: SKPhysicsBody.Piece, _ g: Pose) -> (Double, Vec) {
        let (p, q) = (a.corners.map { f.place($0) }, b.corners.map { g.place($0) })
        func inside(_ c: Vec, _ p: [Vec]) -> Bool { p.count > 2 && p.indices.allSatisfy { (p[($0 + 1) % p.count] - p[$0]).cross(c - p[$0]) > 1e-9 } }
        var best = (Double.infinity, Vec(0, 1))
        func look(_ p: [Vec], _ q: [Vec], _ sign: Double) {
            for c in q {
                if inside(c, p) { best = (-1, best.1); return }
                for i in 0..<(p.count > 2 ? p.count : 1) {
                    let e = p[(i + 1) % p.count] - p[i], l = e.dot(e), d = c - p[i] - e * (l > 0 ? max(0, min(1, (c - p[i]).dot(e) / l)) : 0), r = d.long
                    if r < best.0 {
                        // One that only just touches: away from the side that it is on
                        let out = Vec(e.y, -e.x) * (1 / max(e.long, 1e-12)), middle = q.reduce(Vec(0, 0)) { $0 + $1 } * (1 / Double(q.count)) - p[i]
                        best = (r, r > 1e-9 ? d * (sign / r) : out * (p.count == 2 && out.dot(middle) < 0 ? -sign : sign))
                    }
                }
            }
        }
        look(p, q, 1); if best.0 >= 0 { look(q, p, -1) }
        if best.0 >= 0, p.count > 1, q.count > 1 {
            for i in 0..<(p.count > 2 ? p.count : 1) { for k in 0..<(q.count > 2 ? q.count : 1) {
                let (a, b, c, d) = (p[i], p[(i + 1) % p.count], q[k], q[(k + 1) % q.count])
                if (b - a).cross(c - a) * (b - a).cross(d - a) < 0, (d - c).cross(a - c) * (d - c).cross(b - c) < 0 { return (-1, best.1) }
            } }
        }
        return best
    }
    private static func room(_ b: SKPhysicsBody) -> (Double, Double, Double, Double) {
        var r = (Double.infinity, -Double.infinity, Double.infinity, -Double.infinity)
        for p in b.places() { for c in p.corners { r = (min(r.0, c.x - 2), max(r.1, c.x + 2), min(r.2, c.y - 2), max(r.3, c.y + 2)) } }
        return r
    }
    /// Those that hang together fall asleep together, once none of them has moved for half a second.
    private func rests(_ h: Double) {
        for b in bodies where !b.sleeps { b.still = b.isStill || b.v.long < 1.5 && abs(b.w) < 0.035 ? b.still + h : 0 }
        var up: [ObjectIdentifier: ObjectIdentifier] = [:]
        func top(_ x: ObjectIdentifier) -> ObjectIdentifier { var x = x; while let y = up[x] { x = y }; return x }
        // Also those that only share an edge: that is one that could move, too.
        func tie(_ a: SKPhysicsBody, _ b: SKPhysicsBody) { guard a.isDynamic, b.isDynamic else { return }; let (x, y) = (top(ObjectIdentifier(a)), top(ObjectIdentifier(b))); if x != y { up[x] = y } }
        for m in meets.values { tie(m.a, m.b) }
        for j in joints { tie(j.bodyA, j.bodyB) }
        var awake: Set<ObjectIdentifier> = []
        for b in bodies where b.light + b.loose > 0 && b.still < 0.5 { awake.insert(top(ObjectIdentifier(b))) }
        for b in bodies where b.light + b.loose > 0 {
            if awake.contains(top(ObjectIdentifier(b))) { b.sleeps = false } else if !b.sleeps { (b.sleeps, b.v, b.w) = (true, Vec(0, 0), 0); b.shows() }
        }
    }

    // MARK: Asked
    func touching(_ b: SKPhysicsBody) -> [SKPhysicsBody] { meets.values.compactMap { $0.a === b ? $0.b : $0.b === b ? $0.a : nil } }
    open func body(at p: CGPoint) -> SKPhysicsBody? { bodies.first { $0.has(Vec(p)) } }
    open func body(in r: CGRect) -> SKPhysicsBody? { bodies.first { Self.overlaps($0, r) } }
    open func enumerateBodies(at p: CGPoint, using f: (SKPhysicsBody, UnsafeMutablePointer<ObjCBool>) -> Void) { tell(bodies.filter { $0.has(Vec(p)) }, f) }
    open func enumerateBodies(in r: CGRect, using f: (SKPhysicsBody, UnsafeMutablePointer<ObjCBool>) -> Void) { tell(bodies.filter { Self.overlaps($0, r) }, f) }
    private func tell(_ all: [SKPhysicsBody], _ f: (SKPhysicsBody, UnsafeMutablePointer<ObjCBool>) -> Void) { var stop = ObjCBool(false); for b in all where !stop.boolValue { f(b, &stop) } }
    private static func overlaps(_ b: SKPhysicsBody, _ r: CGRect) -> Bool {
        let box = [CGPoint(x: r.minX, y: r.minY), CGPoint(x: r.maxX, y: r.minY), CGPoint(x: r.maxX, y: r.maxY), CGPoint(x: r.minX, y: r.maxY)].map { Vec($0) }
        let here = Pose(Vec(0, 0), 0), all = SKPhysicsBody.Piece(corners: box)
        return b.places().contains { apart($0, here, all, here).0 <= ($0.corners.count == 1 ? $0.radius : 0) }
    }
    open func body(alongRayStart a: CGPoint, end b: CGPoint) -> SKPhysicsBody? { hit(a, b).first?.0 }
    open func enumerateBodies(alongRayStart a: CGPoint, end b: CGPoint, using f: (SKPhysicsBody, CGPoint, CGVector, UnsafeMutablePointer<ObjCBool>) -> Void) {
        var stop = ObjCBool(false)
        for (o, t, n) in hit(a, b) where !stop.boolValue { f(o, CGPoint(x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t), CGVector(dx: n.x, dy: n.y), &stop) }
    }
    /// What a line meets on its way, the nearest first, with how far along it and which way is out there
    private func hit(_ a: CGPoint, _ b: CGPoint) -> [(SKPhysicsBody, Double, Vec)] {
        let p = Vec(a), d = Vec(b) - p
        return bodies.compactMap { o -> (SKPhysicsBody, Double, Vec)? in
            var best: (Double, Vec)?
            func take(_ t: Double, _ n: Vec) { if t >= 0, t <= 1, t < best?.0 ?? 2 { best = (t, n) } }
            for one in o.places() {
                if one.corners.count == 1 {
                    let m = p - one.corners[0], a = d.dot(d), b = m.dot(d), c = m.dot(m) - one.radius * one.radius, s = b * b - a * c
                    if a > 0, c > 0, s >= 0 { let t = (-b - s.squareRoot()) / a, n = m + d * t; take(t, n * (1 / max(n.long, 1e-9))) }
                } else {
                    for i in 0..<(one.corners.count == 2 ? 1 : one.corners.count) {
                        let q = one.corners[i], e = one.corners[(i + 1) % one.corners.count] - q, k = d.cross(e)
                        guard abs(k) > 1e-12, one.corners.count == 2 || k < 0 else { continue }
                        let t = (q - p).cross(e) / k, s = (q - p).cross(d) / k
                        if s >= 0, s <= 1 { let n = Vec(e.y, -e.x) * (1 / e.long); take(t, n.dot(d) > 0 ? n * -1 : n) }
                    }
                }
            }
            return best.map { (o, $0.0, $0.1) }
        }.sorted { $0.1 < $1.1 }
    }
    open func sampleFields(at p: SIMD3<Float>) -> SIMD3<Float> {
        guard let scene else { return .zero }
        let b = SKPhysicsBody(circleOfRadius: 1)
        b.mass = 1; b.charge = 1; b.at = Vec(Double(p.x), Double(p.y))
        let f = fields(scene).reduce(Vec(0, 0)) { $0 + ($1.pulls(b) ?? Vec(0, 0)) }
        return SIMD3(Float(f.x), Float(f.y), 0)
    }
    /// The outlines of all bodies, for who looks for a fault
    func draw(into list: DisplayList) {
        for b in bodies { for p in b.places() {
            let o: Outline = p.corners.count == 1 ? .ellipse(CGRect(x: p.corners[0].x - p.radius, y: p.corners[0].y - p.radius, width: 2 * p.radius, height: 2 * p.radius)) : { let q = CGMutablePath(); q.addLines(between: p.corners.map { CGPoint(x: $0.x, y: $0.y) }); if p.corners.count > 2 { q.closeSubpath() }; return .path(q) }()
            list.stroke(o, .color(CGColor(srgbRed: 0.5, green: 1, blue: 1, alpha: 1)), ListLine(1))
        } }
    }
}
