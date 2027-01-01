@_spi(Modules) import UIKit
@_spi(Modules) import CoreGraphics

// What makes bodies move: pulls and pushes, what touches what, and what each pair then does to the other, over and over until all agree.
// The constants that SpriteKit shares with UIKit's dynamics were measured there.

/// One thing that two bodies have to keep to: along a line between two points of them, or in how they are turned
@MainActor struct Row {
    let a: SKPhysicsBody, b: SKPhysicsBody, along: Vec?, ra: Vec, rb: Vec, off: Double
    var bias = 0.0, low = -Double.infinity, high = Double.infinity, has = 0.0, isMotor = false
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
    /// Puts right where they are, not how fast.
    func settles() {
        guard soft == 0, !isMotor, !isNear else { return }
        let p = -mass * max(-30, min(30, off))
        if (p < 0 && low == 0) || (p > 0 && high == 0) { return }
        guard let u = along else { b.angle += b.loose * p; a.angle -= a.loose * p; return }
        b.at = b.at + u * (p * b.light); b.angle += b.loose * rb.cross(u) * p
        a.at = a.at - u * (p * a.light); a.angle -= a.loose * ra.cross(u) * p
    }
}

@MainActor @preconcurrency open class SKPhysicsWorld: NSObject, NSSecureCoding {
    override init() { super.init() }
    public required init?(coder c: NSCoder) { super.init(); if c.containsValue(forKey: "_gravity") { let g = c.decodeCGPoint(forKey: "_gravity"); gravity = CGVector(dx: g.x, dy: g.y) } }
    open func encode(with c: NSCoder) { c.encode(CGPoint(x: gravity.dx, y: gravity.dy), forKey: "_gravity") }
    nonisolated open class var supportsSecureCoding: Bool { true }
    /// In metres
    open var gravity = CGVector(dx: 0, dy: -9.8) { didSet { if gravity != oldValue { for b in bodies { b.wakes() } } } }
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
        for (k, m) in meets where m.a === b || m.b === b { meets[k] = nil; (m.a === b ? m.b : m.a).wakes(); if m.tells { gone.append(m) } }
    }

    // MARK: Steps
    static let step = 1.0 / 120
    /// How much room things have around them, how far they may be in one another, and how fast one has to come to bounce
    private static let skin = 1.7, slop = 2.3, bounces = 40.0
    private struct Key: Hashable { let a: ObjectIdentifier, b: ObjectIdentifier }
    /// Two that touch each other now
    private struct Meeting { let a: SKPhysicsBody, b: SKPhysicsBody, tells: Bool; var at: Vec, way: Vec, hit: Double, since: Int }
    private var meets: [Key: Meeting] = [:], gone: [Meeting] = [], count = 0, left = 0.0
    private struct Touch {
        let a: SKPhysicsBody, b: SKPhysicsBody, key: Key, part: Int, n: Vec, p: Vec, ra: Vec, rb: Vec, gap: Double, grip: Double
        /// What moves of each: one whose mask says so is hit by the other and doesn't give way.
        let la: Double, ia: Double, lb: Double, ib: Double
        var mass = 0.0, side = 0.0, back = 0.0, has = 0.0, rubs = 0.0
        init(_ a: SKPhysicsBody, _ b: SKPhysicsBody, _ k: Key, _ part: Int, _ n: Vec, _ p: Vec, _ gap: Double) {
            (self.a, self.b, key, self.part, self.n, self.p, self.gap) = (a, b, k, part, n, p, gap)
            (ra, rb, grip) = (p - a.at, p - b.at, (Double(a.friction) * Double(b.friction)).squareRoot())
            let (x, y) = (a.collisionBitMask & b.categoryBitMask != 0, b.collisionBitMask & a.categoryBitMask != 0)
            (la, ia, lb, ib) = (x ? a.light : 0, x ? a.loose : 0, y ? b.light : 0, y ? b.loose : 0)
            func mass(_ u: Vec) -> Double { let p = ra.cross(u), q = rb.cross(u), k = la + lb + ia * p * p + ib * q * q; return k > 0 ? 1 / k : 0 }
            (self.mass, side) = (mass(n), mass(Vec(-n.y, n.x)))
        }
        @MainActor var speed: Vec { b.speed(at: rb) - a.speed(at: ra) }
        @MainActor func gives(_ p: Vec) { b.v = b.v + p * lb; b.w += ib * rb.cross(p); a.v = a.v - p * la; a.w -= ia * ra.cross(p) }
    }
    private var last: [Key: [(part: Int, p: Vec, has: Double, rubs: Double)]] = [:]

    /// So many steps as fit into the time, and then who met whom is told.
    func goes(_ seconds: Double, _ s: SKScene) {
        guard !bodies.isEmpty else { return }
        left += seconds * Double(speed)
        let fields = fields(s)
        var n = 0
        while left >= Self.step - 1e-9, n < 120 { left -= Self.step; n += 1; go(Self.step, fields) }
        if n > 0 { for b in bodies { (b.push, b.torque) = (Vec(0, 0), 0) } }
        for b in bodies { b.shows() }
        tells()
    }
    private var news: [(SKPhysicsContact, Bool)] = []
    private func tells() {
        for m in gone { news.append((SKPhysicsContact(m.a, m.b, m.at, m.way, 0), false)) }
        gone = []
        let all = news
        news = []
        for (c, begins) in all { if begins { contactDelegate?.didBegin?(c) } else { contactDelegate?.didEnd?(c) } }
    }
    private func fields(_ s: SKScene) -> [SKFieldNode] { var all: [SKFieldNode] = []; s.each { if let f = $0 as? SKFieldNode, f.isEnabled, f.categoryBitMask != 0 { all.append(f) } }; return all }

    private func go(_ h: Double, _ fields: [SKFieldNode]) {
        count += 1
        let g = Vec(Double(gravity.dx), Double(gravity.dy)) * metre
        // A field that says so keeps the scene's gravity from those that it reaches.
        for b in bodies where !b.sleeps && (b.light > 0 || b.loose > 0) {
            var pull = b.affectedByGravity ? g : Vec(0, 0), push = b.push
            if !fields.isEmpty { for f in fields where f.categoryBitMask & b.fieldBitMask != 0 { if let p = f.pulls(b) { if f.isExclusive { (pull, push) = (Vec(0, 0), b.push) }; push = push + p } } }
            if b.light > 0 { b.v = (b.v + (pull + push * (b.light * metre)) * h) * (1 / (1 + h * Double(b.linearDamping))) }
            b.w = (b.w + b.torque * metre * metre * b.loose * h) / (1 + h * Double(b.angularDamping))
        }
        // Who may touch whom: from left to right, those whose rooms overlap
        let rooms = bodies.enumerated().map { i, b in (b, b.places(), b.isEdge ? Self.room(b) : (b.at.x - b.reach - 2, b.at.x + b.reach + 2, b.at.y - b.reach - 2, b.at.y + b.reach + 2), i) }.sorted { $0.2.0 < $1.2.0 }
        let tied = Set(joints.map { Key(a: ObjectIdentifier($0.bodyA), b: ObjectIdentifier($0.bodyB)) })
        var touches: [Touch] = [], now: [Key: Meeting] = [:]
        for i in rooms.indices {
            for k in rooms.indices.dropFirst(i + 1) {
                if rooms[k].2.0 > rooms[i].2.1 { break }
                guard rooms[k].2.2 <= rooms[i].2.3, rooms[i].2.2 <= rooms[k].2.3 else { continue }
                let (x, y) = rooms[i].3 < rooms[k].3 ? (rooms[i], rooms[k]) : (rooms[k], rooms[i]), a = x.0, b = y.0
                guard a.light + a.loose + b.light + b.loose > 0, !(a.isEdge && b.isEdge), !(a.isResting && b.isResting) || meets[Key(a: ObjectIdentifier(a), b: ObjectIdentifier(b))] != nil else { continue }
                let pushes = a.collisionBitMask & b.categoryBitMask != 0 || b.collisionBitMask & a.categoryBitMask != 0, tells = a.contactTestBitMask & b.categoryBitMask != 0 || b.contactTestBitMask & a.categoryBitMask != 0
                let key = Key(a: ObjectIdentifier(a), b: ObjectIdentifier(b))
                guard pushes || tells, !tied.contains(key), !tied.contains(Key(a: key.b, b: key.a)) else { continue }
                for (m, p) in x.1.enumerated() {
                    for (n, q) in y.1.enumerated() {
                        guard let t = World.contact(p.corners, p.radius, q.corners, q.radius), !t.points.isEmpty else { continue }
                        if now[key] == nil { now[key] = meets[key] ?? Meeting(a: a, b: b, tells: tells, at: t.points[0].0, way: t.n, hit: 0, since: count) }
                        guard pushes else { continue }
                        for (j, (at, gap)) in t.points.enumerated() {
                            var one = Touch(a, b, key, (m * 64 + n) * 2 + j, t.n, at, gap)
                            guard one.mass > 0 else { continue }
                            let v = t.n.dot(one.speed)
                            if v < -Self.bounces { one.back = -v * Double(max(a.restitution, b.restitution)) }
                            if let old = last[key]?.first(where: { $0.part == one.part && ($0.p - at).long < 8 }) { (one.has, one.rubs) = (old.has, old.rubs) }
                            touches.append(one)
                        }
                    }
                }
            }
        }
        for (k, m) in meets where now[k] == nil { if m.tells { news.append((SKPhysicsContact(m.a, m.b, m.at, m.way, 0), false)) }; m.a.wakes(); m.b.wakes() }
        // One that is awake wakes those that it touches.
        for m in now.values where m.a.sleeps != m.b.sleeps && m.since == count { m.a.wakes(); m.b.wakes() }
        touches.removeAll { $0.a.isResting && $0.b.isResting }
        var rows: [Row] = [], of: [(SKPhysicsJoint, Int)] = []
        for j in joints where !(j.bodyA.isResting && j.bodyB.isResting) {
            let own = j.rows(h)
            for (i, r) in own.enumerated() { var r = r; if j.had.count == own.count { r.has = max(r.low, min(r.high, j.had[i])) }; rows.append(r); of.append((j, i)) }
        }
        for r in rows { r.gives(r.has) }
        for t in touches { t.gives(t.n * t.has + Vec(-t.n.y, t.n.x) * t.rubs) }
        for _ in 0..<10 {
            for i in rows.indices { rows[i].solve() }
            for i in touches.indices {
                let t = touches[i], side = Vec(-t.n.y, t.n.x), most = t.grip * t.has
                let rubs = max(-most, min(most, t.rubs - t.side * side.dot(t.speed)))
                t.gives(side * (rubs - t.rubs))
                let has = max(0, t.has - t.mass * (t.n.dot(t.speed) - t.back))
                t.gives(t.n * (has - t.has))
                (touches[i].has, touches[i].rubs) = (has, rubs)
            }
        }
        for (i, r) in rows.enumerated() {
            let (j, k) = of[i]
            if k == 0 { j.had = []; (j.reactionForce, j.reactionTorque) = (.zero, 0) }
            j.had.append(r.has)
            if let u = r.along { j.reactionForce.dx += CGFloat(u.x * r.has / h / metre); j.reactionForce.dy += CGFloat(u.y * r.has / h / metre) } else { j.reactionTorque += CGFloat(r.has / h / metre / metre) }
        }
        last = [:]
        for t in touches { last[t.key, default: []].append((t.part, t.p, t.has, t.rubs)); now[t.key]?.hit += t.has }
        for (k, m) in now where m.since == count && m.tells { news.append((SKPhysicsContact(m.a, m.b, m.at, m.way, now[k]!.hit), true)) }
        meets = now.mapValues { var m = $0; m.hit = 0; return m }

        var was: [ObjectIdentifier: (Vec, Double)] = [:]
        for b in bodies where !b.isResting {
            was[ObjectIdentifier(b)] = (b.at, b.angle)
            let d = b.v * h, part = d.long > min(b.reach / 2, 4) ? free(b, d, rooms.map { ($0.0, $0.1, $0.2) }) : 1
            b.at = b.at + d * part
            b.angle += b.w * h * part
        }
        for _ in 0..<3 {
            for t in touches {
                func gone(_ b: SKPhysicsBody, _ r: Vec) -> Vec { guard let (p, a) = was[ObjectIdentifier(b)] else { return Vec(0, 0) }; return b.at - p + r.spun(b.angle - a) }
                let c = max(-30, min(0, 0.2 * (t.gap + t.n.dot(gone(t.b, t.rb) - gone(t.a, t.ra)) + Self.slop)))
                guard c < 0 else { continue }
                let p = t.n * (-c * t.mass)
                t.b.at = t.b.at + p * t.lb; t.b.angle += t.ib * t.rb.cross(p)
                t.a.at = t.a.at - p * t.la; t.a.angle -= t.ia * t.ra.cross(p)
            }
            for j in joints where !(j.bodyA.isResting && j.bodyB.isResting) { for r in j.rows(h) { r.settles() } }
        }
        rests(h)
    }
    private static func room(_ b: SKPhysicsBody) -> (Double, Double, Double, Double) {
        var r = (Double.infinity, -Double.infinity, Double.infinity, -Double.infinity)
        for p in b.places() { for c in p.corners { r = (min(r.0, c.x - 2), max(r.1, c.x + 2), min(r.2, c.y - 2), max(r.3, c.y + 2)) } }
        return r
    }
    /// How much of its way one that is fast can go before it is at something that it could get through with one step: what doesn't move, and for those that ask for it, all else.
    private func free(_ b: SKPhysicsBody, _ d: Vec, _ all: [(SKPhysicsBody, [SKPhysicsBody.Piece], (Double, Double, Double, Double))]) -> Double {
        var part = 1.0
        let mine = b.places(), (l, r, u, o) = (min(b.at.x, b.at.x + d.x) - b.reach, max(b.at.x, b.at.x + d.x) + b.reach, min(b.at.y, b.at.y + d.y) - b.reach, max(b.at.y, b.at.y + d.y) + b.reach)
        for (other, pieces, room) in all where other !== b && (b.usesPreciseCollisionDetection || other.usesPreciseCollisionDetection || other.light == 0) {
            guard room.0 <= r, room.1 >= l, room.2 <= o, room.3 >= u, b.collisionBitMask & other.categoryBitMask != 0 else { continue }
            let steps = max(1, Int((d.long / max(1, min(b.reach / 2, 4))).rounded(.up)))
            for q in pieces {
                for m in mine {
                    func hits(_ t: Double) -> Bool { World.contact(q.corners, q.radius, m.corners.map { $0 + d * t }, m.radius).map { c in !c.points.isEmpty && c.n.dot(d) < 0 } ?? false }
                    guard !hits(0), let s = (1...steps).first(where: { hits(Double($0) / Double(steps)) }) else { continue }
                    var (low, high) = (Double(s - 1) / Double(steps), Double(s) / Double(steps))
                    for _ in 0..<6 { let t = (low + high) / 2; if hits(t) { high = t } else { low = t } }
                    part = min(part, high)
                }
            }
        }
        return part
    }
    /// Those that hang together fall asleep together, once none of them has moved for half a second.
    private func rests(_ h: Double) {
        for b in bodies where !b.sleeps { b.still = b.light == 0 && b.loose == 0 || b.v.long < 1.5 && abs(b.w) < 0.035 ? b.still + h : 0 }
        var up: [ObjectIdentifier: ObjectIdentifier] = [:]
        func top(_ x: ObjectIdentifier) -> ObjectIdentifier { var x = x; while let y = up[x] { x = y }; return x }
        func tie(_ a: SKPhysicsBody, _ b: SKPhysicsBody) { guard a.light + a.loose > 0, b.light + b.loose > 0 else { return }; let (x, y) = (top(ObjectIdentifier(a)), top(ObjectIdentifier(b))); if x != y { up[x] = y } }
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
        return b.places().contains { p in World.contact(p.corners, p.radius, box, 0).map { $0.points.contains { $0.1 < -skin } } ?? false }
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
                        guard abs(k) > 1e-12, one.corners.count == 2 || k > 0 else { continue }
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
