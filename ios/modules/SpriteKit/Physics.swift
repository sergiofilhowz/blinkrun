@_spi(Modules) import UIKit
@_spi(Modules) import CoreGraphics

// What bodies are made of, how they are joined, and what an app is told when they meet. Solver.swift makes them move.

/// A metre of the physics in points: lengths and speeds are points for an app; gravity, forces and how large a body is count in metres, and masses in kilograms.
let metre = 150.0

@MainActor @preconcurrency open class SKPhysicsBody: NSObject, NSCopying, NSSecureCoding {
    /// One thing without a dent: a point with a radius, some corners with the inside to the left of each side, or an edge of two points.
    struct Piece {
        var corners: [Vec], radius = 0.0
        /// How far it reaches beyond its corners: what has sides keeps a little room around them, edges more.
        var skin: Double { switch corners.count { case 1: radius; case 2: 0.009 * metre; default: 0.001 * metre } }
    }
    /// The same from its middle
    private(set) var own: [Piece] = []
    /// Nothing moves it.
    var isStill: Bool { light == 0 && loose == 0 }
    /// As it was made, and as it is now that its node has another scale
    private var made: [Piece], from = CGSize(width: 1, height: 1)
    private(set) var pieces: [Piece], reach = 0.0, middle = Vec(0, 0)
    /// As Apple's files count them
    enum Form: Int {
        case circle = 1, rectangle, polygon, edge, chain, loop, compound
        var name: String { ["Circle", "Rectangle", "Polygon", "Edge", "EdgeChain", "EdgeLoop", "Compound"][rawValue - 1] }
    }
    let isEdge: Bool, form: Form
    private init(_ p: [Piece], _ f: Form, edge: Bool = false) {
        (made, pieces, isEdge, form) = (p, p, edge, f)
        super.init()
        weighs()
    }

    // MARK: Made of
    public convenience init(circleOfRadius r: CGFloat) { self.init(circleOfRadius: r, center: .zero) }
    public convenience init(circleOfRadius r: CGFloat, center: CGPoint) { self.init([Piece(corners: [Vec(center)], radius: Double(r))], .circle) }
    public convenience init(rectangleOf s: CGSize) { self.init(rectangleOf: s, center: .zero) }
    public convenience init(rectangleOf s: CGSize, center c: CGPoint) { self.init([Self.box(s, c)], .rectangle) }
    static func box(_ s: CGSize, _ c: CGPoint) -> Piece {
        let (w, h) = (s.width / 2, s.height / 2)
        return Piece(corners: [CGPoint(x: c.x - w, y: c.y - h), CGPoint(x: c.x + w, y: c.y - h), CGPoint(x: c.x + w, y: c.y + h), CGPoint(x: c.x - w, y: c.y + h)].map { Vec($0) })
    }
    public convenience init(polygonFrom p: CGPath) { self.init(Outlines.convex(Outlines.clean(p.stops().map { Vec($0) })).map { Piece(corners: $0) }, .polygon) }
    public convenience init(edgeFrom a: CGPoint, to b: CGPoint) { self.init([Piece(corners: [Vec(a), Vec(b)])], .edge, edge: true) }
    public convenience init(edgeChainFrom p: CGPath) { self.init(Self.chain(p.stops(), closed: false), .chain, edge: true) }
    public convenience init(edgeLoopFrom p: CGPath) { self.init(Self.chain(p.stops(), closed: true), .loop, edge: true) }
    public convenience init(edgeLoopFrom r: CGRect) { self.init(edgeLoopFrom: CGPath(rect: r, transform: nil)) }
    public convenience init(bodies all: [SKPhysicsBody]) { self.init(all.flatMap(\.pieces), .compound, edge: !all.isEmpty && all.allSatisfy(\.isEdge)) }
    public convenience init(texture t: SKTexture, size: CGSize) { self.init(texture: t, alphaThreshold: 0.5, size: size) }
    public convenience init(texture t: SKTexture, alphaThreshold a: Float, size: CGSize) { self.init(Outlines.of(t, over: a, size).map { Piece(corners: $0) }, .compound) }
    static func chain(_ p: [CGPoint], closed: Bool) -> [Piece] {
        var all = p
        if closed, let f = p.first, let l = p.last, hypot(f.x - l.x, f.y - l.y) > 1e-6 { all.append(f) }
        return zip(all, all.dropFirst()).filter { $0 != $1 }.map { Piece(corners: [Vec($0), Vec($1)]) }
    }
    public required init?(coder c: NSCoder) {
        let (p, f) = Self.pieces(c)
        (made, pieces, form, isEdge) = (p, p, f, [.edge, .chain, .loop].contains(f))
        super.init()
        weighs()
        read(c)
    }
    open func encode(with c: NSCoder) { write(c) }
    open override var classForKeyedArchiver: AnyClass? { PKPhysicsBody.self }
    open override var description: String { "<SKPhysicsBody> type:<\(form.name)> representedObject:[\(holder.map { "\($0)" } ?? "(null)")]" }
    nonisolated open class var supportsSecureCoding: Bool { true }
    open func copy(with zone: NSZone? = nil) -> Any {
        let b = SKPhysicsBody(made, form, edge: isEdge)
        (b.density, b.friction, b.restitution, b.linearDamping, b.angularDamping, b.charge) = (density, friction, restitution, linearDamping, angularDamping, charge)
        (b.isDynamic, b.allowsRotation, b.affectedByGravity, b.pinned, b.usesPreciseCollisionDetection) = (isDynamic, allowsRotation, affectedByGravity, pinned, usesPreciseCollisionDetection)
        (b.categoryBitMask, b.collisionBitMask, b.contactTestBitMask, b.fieldBitMask) = (categoryBitMask, collisionBitMask, contactTestBitMask, fieldBitMask)
        (b.v, b.w) = (v, w)
        return b
    }

    // MARK: What it is like
    private var slows = (friction: 0.2 as Float, restitution: 0.2 as Float, linear: 0.1 as Float, angular: 0.1 as Float, charge: 0 as Float)
    open var friction: CGFloat { get { CGFloat(slows.friction) } set { slows.friction = Float(newValue) } }
    open var restitution: CGFloat { get { CGFloat(slows.restitution) } set { slows.restitution = Float(newValue) } }
    open var linearDamping: CGFloat { get { CGFloat(slows.linear) } set { slows.linear = Float(newValue) } }
    open var angularDamping: CGFloat { get { CGFloat(slows.angular) } set { slows.angular = Float(newValue) } }
    open var charge: CGFloat { get { CGFloat(slows.charge) } set { slows.charge = Float(newValue) } }
    open var categoryBitMask: UInt32 = .max, collisionBitMask: UInt32 = .max, contactTestBitMask: UInt32 = 0, fieldBitMask: UInt32 = .max
    open var isDynamic = true { didSet { weighs(); wakes() } }
    open var allowsRotation = true { didSet { weighs() } }
    open var pinned = false { didSet { weighs() } }
    open var affectedByGravity = true { didSet { wakes() } }
    open var usesPreciseCollisionDetection = false
    /// Square metres, how dense it is and what it weighs, in four bytes each, of which the first is said as what follows from the other two.
    private var room: Float = 0, dense: Float = 1, heavy: Float = 0
    open var density: CGFloat { get { CGFloat(dense) } set { dense = Float(newValue); weighs() } }
    open var mass: CGFloat { get { CGFloat(heavy) } set { if room > 0 { dense = Float(newValue) / room; weighs(); heavy = Float(newValue) } } }
    open var area: CGFloat { dense > 0 ? mass / density : CGFloat(room) }
    /// How hard it is to turn when it is as dense as 1, in kilograms and points
    private var turning = 0.0
    /// The reciprocals of how heavy it is and of how hard to turn
    private(set) var light = 0.0, loose = 0.0
    private func weighs() {
        var (sum, x, y, round) = (0.0, 0.0, 0.0, 0.0)
        for p in pieces where !isEdge {
            if p.corners.count == 1 {
                let c = p.corners[0], r = Double(Float(p.radius / metre)) * metre, a = .pi * r * r
                sum += a; x += a * c.x; y += a * c.y; round += a * (p.radius * p.radius / 2 + c.dot(c))
            } else {
                for i in p.corners.indices {
                    let a = p.corners[i], b = p.corners[(i + 1) % p.corners.count], t = a.cross(b) / 2
                    sum += t; x += t * (a.x + b.x) / 3; y += t * (a.y + b.y) / 3
                    round += t * (a.dot(a) + a.dot(b) + b.dot(b)) / 6
                }
            }
        }
        let origin = at - middle.turned(cos(angle), sin(angle))
        middle = sum > 0 ? Vec(x / sum, y / sum) : Vec(0, 0)
        at = origin + middle.turned(cos(angle), sin(angle))
        room = switch (form, pieces.first) {
        case (.rectangle, let p?): Float((p.corners[1].x - p.corners[0].x) / metre) * Float((p.corners[2].y - p.corners[1].y) / metre)
        default: Float(sum / (metre * metre))
        }
        heavy = room * dense
        turning = (round - sum * middle.dot(middle)) / (metre * metre)
        own = pieces.map { p in Piece(corners: p.corners.map { $0 - middle }, radius: p.radius) }
        reach = own.flatMap { p in p.corners.map { $0.long + p.skin } }.max() ?? 0
        let moves = isDynamic && !isEdge && sum > 0 && density > 0
        light = moves && !pinned ? 1 / Double(mass) : 0
        loose = moves && allowsRotation ? 1 / max(1e-12, turning * Double(density)) : 0
    }

    // MARK: Where it is
    /// Its middle in the scene, how it is turned, and how fast both change
    var at = Vec(0, 0), angle = 0.0, v = Vec(0, 0), w = 0.0
    var push = Vec(0, 0), torque = 0.0, still = 0.0, sleeps = false
    fileprivate(set) weak var holder: SKNode?
    weak var world: SKPhysicsWorld?
    open var node: SKNode? { holder }
    open var joints: [SKPhysicsJoint] { world?.joints.filter { $0.bodyA === self || $0.bodyB === self } ?? [] }
    open var isResting: Bool { get { sleeps } set { if newValue { (sleeps, v, w) = (true, Vec(0, 0), 0) } else { wakes() } } }
    open var velocity: CGVector { get { CGVector(dx: v.x, dy: v.y) } set { v = Vec(Double(newValue.dx), Double(newValue.dy)); wakes() } }
    open var angularVelocity: CGFloat { get { CGFloat(w) } set { w = Double(newValue); wakes() } }
    func isLeft() { holder = nil }
    func wakes() { (sleeps, still) = (false, 0) }
    func belongs(to n: SKNode) { holder = n; from = CGSize(width: n.xScale, height: n.yScale); placed() }
    func enters(_ to: SKPhysicsWorld) { guard world !== to else { return }; leaves(); world = to; to.bodies.append(self); placed() }
    func leaves() { world?.forget(self); world = nil }
    /// On its way, of which a step has at most two metres and a quarter of a turn
    func goes(_ h: Double) {
        let d = v.long * h, a = abs(w) * h
        if d > 2 * metre { v = v * (2 * metre / d) }
        if a > .pi / 2 { w *= .pi / 2 / a }
        (at, angle) = (at + v * h, angle + w * h)
    }
    /// Its node was put somewhere.
    func placed() {
        guard let holder else { return }
        let t = holder.matrixToTop
        angle = Double(atan2(t.b, t.a))
        at = Vec(Double(t.tx), Double(t.ty)) + middle.turned(cos(angle), sin(angle))
        wakes()
    }
    /// Its node has another scale than when it was given to it.
    func grows() {
        guard let holder else { return }
        let (x, y) = (from.width == 0 ? 1 : Double(abs(holder.xScale / from.width)), from.height == 0 ? 1 : Double(abs(holder.yScale / from.height)))
        pieces = made.map { Piece(corners: $0.corners.map { Vec($0.x * x, $0.y * y) }, radius: $0.radius * max(x, y)) }
        weighs()
    }
    /// Says to the node where it is.
    func shows() {
        guard let n = holder, light > 0 || loose > 0, !sleeps else { return }
        let o = at - middle.turned(cos(angle), sin(angle)), up = n.parent.map { $0 is SKScene ? .identity : $0.matrixToTop } ?? .identity
        n.isLed = true
        defer { n.isLed = false }
        let p = CGPoint(x: o.x, y: o.y)
        n.position = up.isIdentity ? p : p.applying(up.inverted())
        if loose > 0 { n.zRotation = CGFloat((angle - (up.isIdentity ? 0 : Double(atan2(up.b, up.a)))).remainder(dividingBy: 2 * .pi)) }
    }
    func speed(at r: Vec) -> Vec { v + r.spun(w) }

    // MARK: Pushed
    private func pushes(_ f: () -> Void) { guard light > 0 || loose > 0 else { return }; f(); wakes() }
    open func applyForce(_ f: CGVector) { pushes { push = push + Vec(Double(f.dx), Double(f.dy)) } }
    open func applyForce(_ f: CGVector, at p: CGPoint) { pushes { let f = Vec(Double(f.dx), Double(f.dy)); push = push + f; torque += (Vec(p) - at).cross(f) / metre } }
    open func applyTorque(_ t: CGFloat) { pushes { torque += Double(t) } }
    open func applyImpulse(_ i: CGVector) { pushes { v = v + Vec(Double(i.dx), Double(i.dy)) * light } }
    open func applyImpulse(_ i: CGVector, at p: CGPoint) { pushes { let i = Vec(Double(i.dx), Double(i.dy)); v = v + i * light; w += (Vec(p) - at).cross(i) * loose } }
    open func applyAngularImpulse(_ i: CGFloat) { pushes { w += Double(i) * metre * metre * loose } }

    open func allContactedBodies() -> [SKPhysicsBody] { world?.touching(self) ?? [] }
    /// Its pieces where they are in the scene
    func places() -> [Piece] { let c = cos(angle), s = sin(angle); return pieces.map { p in Piece(corners: p.corners.map { at + ($0 - middle).turned(c, s) }, radius: p.radius) } }
    func has(_ p: Vec) -> Bool { !isEdge && places().contains { o in o.corners.count == 1 ? (p - o.corners[0]).long <= o.radius : o.corners.indices.allSatisfy { (o.corners[($0 + 1) % o.corners.count] - o.corners[$0]).cross(p - o.corners[$0]) >= 0 } } }
}

/// Of closed lines, pieces without a dent
enum Outlines {
    private static func side(_ a: Vec, _ b: Vec, _ c: Vec) -> Double { (b - a).cross(c - b) }
    static func area(_ p: [Vec]) -> Double { p.indices.reduce(0) { $0 + p[$1].cross(p[($1 + 1) % p.count]) } / 2 }
    /// Once around with the inside to the left, without points that say nothing
    static func clean(_ all: [Vec]) -> [Vec] {
        var p: [Vec] = []
        for q in all where p.last.map({ ($0 - q).long > 1e-6 }) ?? true { p.append(q) }
        while p.count > 1, (p[0] - p[p.count - 1]).long < 1e-6 { p.removeLast() }
        if area(p) < 0 { p.reverse() }
        var i = 0
        while p.count > 3, i < p.count { if abs(side(p[(i + p.count - 1) % p.count], p[i], p[(i + 1) % p.count])) < 1e-9 { p.remove(at: i) } else { i += 1 } }
        return p
    }
    static func convex(_ p: [Vec]) -> [[Vec]] {
        func whole(_ p: [Vec]) -> Bool { p.indices.allSatisfy { side(p[$0], p[($0 + 1) % p.count], p[($0 + 2) % p.count]) >= -1e-9 } }
        guard p.count > 3, !whole(p) else { return p.count > 2 ? [p] : [] }
        // Corner by corner that nothing else reaches into is cut off,
        var left = p, all: [[Vec]] = []
        while left.count > 3 {
            let n = left.count
            let ear = left.indices.first { i in
                let (a, b, c) = (left[(i + n - 1) % n], left[i], left[(i + 1) % n])
                guard side(a, b, c) > 1e-12 else { return false }
                return !left.contains { q in (q - a).long > 1e-9 && (q - b).long > 1e-9 && (q - c).long > 1e-9 && (b - a).cross(q - a) >= 0 && (c - b).cross(q - b) >= 0 && (a - c).cross(q - c) >= 0 }
            } ?? 0
            let t = [left[(ear + n - 1) % n], left[ear], left[(ear + 1) % n]]
            if area(t) > 1e-9 { all.append(t) }
            left.remove(at: ear)
        }
        all.append(left)
        // and those that share a side are one again where that makes no dent.
        var k = 0
        search: while k < all.count {
            for m in all.indices where m != k {
                let a = all[k], b = all[m]
                for i in a.indices {
                    guard let j = b.indices.first(where: { b[$0].x == a[(i + 1) % a.count].x && b[$0].y == a[(i + 1) % a.count].y && b[($0 + 1) % b.count].x == a[i].x && b[($0 + 1) % b.count].y == a[i].y }) else { continue }
                    let one = (0..<a.count).map { a[(i + 1 + $0) % a.count] } + (1..<(b.count - 1)).map { b[(j + 1 + $0) % b.count] }
                    if whole(one) { all[k] = one; all.remove(at: m); k = 0; continue search }
                }
            }
            k += 1
        }
        return all
    }
    /// What of a picture is more opaque than that, as large as `size` with its middle at zero. The outline runs from the middle of one px to the middle of the next, and lies where between two of them it is just so opaque.
    static func of(_ t: SKTexture, over limit: Float, _ size: CGSize) -> [[Vec]] {
        let (w, h, alpha) = t.cover(), least = Double(max(0.004, min(0.999, limit))) * 255
        guard w > 1, h > 1 else { return alpha.contains { Double($0) > least } ? [SKPhysicsBody.box(size, .zero).corners] : [] }
        // So many px to a step that there are no more than 96 on a side
        let s = max(1, (max(w, h) + 95) / 96), cols = (w - 1) / s + 1, rows = (h - 1) / s + 1, wide = cols + 2
        func px(_ x: Int) -> Int { min(w - 1, x * s) }
        func row(_ y: Int) -> Int { max(0, h - 1 - y * s) }
        func at(_ x: Int, _ y: Int) -> Double { x < 0 || y < 0 || x >= cols || y >= rows ? 0 : Double(alpha[row(y) * w + px(x)]) }
        func place(_ x: Int, _ y: Int) -> Vec {
            let (x, y) = (max(0, min(cols - 1, x)), max(0, min(rows - 1, y)))
            return Vec((Double(px(x)) + 0.5) / Double(w) * Double(size.width) - Double(size.width) / 2, (Double(h - 1 - row(y)) + 0.5) / Double(h) * Double(size.height) - Double(size.height) / 2)
        }
        // Around each four of them: where the line leaves what is there it comes back to where that began, with the inside to the left.
        var next: [Int: Int] = [:], points: [Int: Vec] = [:]
        for y in -1..<rows { for x in -1..<cols {
            let c = [(x, y), (x + 1, y), (x + 1, y + 1), (x, y + 1)], v = c.map { at($0.0, $0.1) }, on = v.map { $0 > least }
            if on[0] == on[1], on[1] == on[2], on[2] == on[3] { continue }
            func side(_ i: Int) -> Int {
                let (p, q) = (c[i], c[(i + 1) % 4]), id = ((min(p.1, q.1) + 1) * wide + min(p.0, q.0) + 1) * 2 + (p.0 == q.0 ? 1 : 0)
                if points[id] == nil { let (a, b) = (v[i], v[(i + 1) % 4]), (f, g) = (place(p.0, p.1), place(q.0, q.1)); points[id] = f + (g - f) * ((least - a) / (b - a)) }
                return id
            }
            let first = (0..<4).first { !on[$0] && on[($0 + 1) % 4] }!
            var began = 0
            for k in 0..<4 { let i = (first + k) % 4, (a, b) = (on[i], on[(i + 1) % 4]); if !a, b { began = side(i) } else if a, !b { next[side(i)] = began } }
        } }
        var all: [[Vec]] = []
        let k = max(Double(size.width) / Double(cols), Double(size.height) / Double(rows))
        for start in next.keys.sorted() {
            var line: [Vec] = [], id = start
            while let to = next.removeValue(forKey: id) { line.append(points[id]!); id = to }
            guard line.count > 2 else { continue }
            let p = simple(line, k * 0.15)
            // Holes go the other way around, and aren't seen.
            if p.count > 2, area(p) > 0.002 * Double(size.width * size.height) { all += convex(clean(p)) }
        }
        return all
    }
    /// The same line with fewer points, none of them further from it than that
    private static func simple(_ p: [Vec], _ most: Double) -> [Vec] {
        guard p.count > 3 else { return p }
        func half(_ a: Int, _ b: Int) -> [Vec] {
            let u = p[b % p.count] - p[a], l = u.long
            var (far, at) = (0.0, a)
            if b > a + 1 { for i in (a + 1)..<b { let d = l > 0 ? abs(u.cross(p[i] - p[a])) / l : (p[i] - p[a]).long; if d > far { (far, at) = (d, i) } } }
            return far > most ? half(a, at) + half(at, b) : [p[a]]
        }
        let m = p.indices.max { (p[$0] - p[0]).long < (p[$1] - p[0]).long }!
        return m == 0 ? p : half(0, m) + half(m, p.count)
    }
}

// MARK: Met

@MainActor @objc public protocol SKPhysicsContactDelegate: NSObjectProtocol {
    @objc optional func didBegin(_ contact: SKPhysicsContact)
    @objc optional func didEnd(_ contact: SKPhysicsContact)
}
@MainActor @preconcurrency open class SKPhysicsContact: NSObject {
    public let bodyA: SKPhysicsBody, bodyB: SKPhysicsBody
    /// In the scene; from the first to the second
    public let contactPoint: CGPoint, contactNormal: CGVector, collisionImpulse: CGFloat
    init(_ a: SKPhysicsBody, _ b: SKPhysicsBody, _ p: Vec, _ n: Vec, _ hit: Double) { (bodyA, bodyB, contactPoint, contactNormal, collisionImpulse) = (a, b, CGPoint(x: p.x, y: p.y), CGVector(dx: n.x, dy: n.y), CGFloat(hit)) }
}

// MARK: Joined

// The joints follow Box2D's too, altered: see the top of Solver.swift.

@MainActor @preconcurrency open class SKPhysicsJoint: NSObject, NSSecureCoding {
    open var bodyA: SKPhysicsBody, bodyB: SKPhysicsBody
    /// What holds it together now, as Apple's has it: in newtons
    open internal(set) var reactionForce = CGVector.zero, reactionTorque: CGFloat = 0
    /// Where it holds in the scene, and then on each of them as they were turned
    fileprivate let places: (CGPoint, CGPoint)
    fileprivate var ra = Vec(0, 0), rb = Vec(0, 0), turn = 0.0, long = 0.0
    /// What each of its rows had to do in the last step
    var had: [Double] = [], pull = Vec(0, 0)
    fileprivate init(_ a: SKPhysicsBody, _ b: SKPhysicsBody, _ p: CGPoint, _ q: CGPoint) { (bodyA, bodyB, places) = (a, b, (p, q)) }
    public required init?(coder: NSCoder) { unready("a joint of SpriteKit's physics out of an archive") }
    open func encode(with coder: NSCoder) { unready("a joint of SpriteKit's physics in an archive") }
    nonisolated open class var supportsSecureCoding: Bool { true }
    func begins() {
        func own(_ b: SKPhysicsBody, _ p: CGPoint) -> Vec { (Vec(p) - b.at).turned(cos(b.angle), -sin(b.angle)) }
        (ra, rb) = (own(bodyA, places.0), own(bodyB, places.1))
        turn = bodyB.angle - bodyA.angle
        long = (Vec(places.1) - Vec(places.0)).long
    }
    fileprivate var arms: (Vec, Vec) { (ra.turned(cos(bodyA.angle), sin(bodyA.angle)), rb.turned(cos(bodyB.angle), sin(bodyB.angle))) }
    /// From where it holds the first to where it holds the second
    fileprivate func apart(_ a: (Vec, Vec)) -> Vec { bodyB.at + a.1 - bodyA.at - a.0 }
    fileprivate func row(_ u: Vec?, _ a: (Vec, Vec), _ off: Double, springs: (Double, Double)? = nil, _ h: Double) -> Row { Row(bodyA, bodyB, u, a.0, a.1, off, springs, h) }
    /// What the two have to keep to now
    func rows(_ h: Double) -> [Row] { [] }
    fileprivate func held(_ a: (Vec, Vec), _ h: Double) -> [Row] {
        // Two ways along which neither changes what the other has done, so that one after the other is as good as both at once.
        let d = apart(a), k = -bodyA.loose * a.0.x * a.0.y - bodyB.loose * a.1.x * a.1.y, half = (bodyA.loose * (a.0.y * a.0.y - a.0.x * a.0.x) + bodyB.loose * (a.1.y * a.1.y - a.1.x * a.1.x)) / 2, t = atan2(k, half) / 2, u = Vec(cos(t), sin(t)), n = Vec(-u.y, u.x)
        return [u, n].map { u in var r = row(u, a, u.dot(d), h); r.isPair = true; return r }
    }
    /// Between two bounds: one that is not yet reached only slows what would get past it with this step.
    fileprivate func bound(_ u: Vec?, _ a: (Vec, Vec), _ at: Double, _ low: Double, _ high: Double, _ h: Double) -> [Row] {
        if high - low < 1e-9 { return [row(u, a, at - low, h)] }
        var r = at - low < high - at ? row(u, a, at - low, h) : row(u, a, at - high, h)
        if at - low < high - at { r.low = 0; if at > low { r.nears(at - low, h) } } else { r.high = 0; if at < high { r.nears(at - high, h) } }
        return [r]
    }
}
@MainActor @preconcurrency open class SKPhysicsJointPin: SKPhysicsJoint {
    open class func joint(withBodyA a: SKPhysicsBody, bodyB b: SKPhysicsBody, anchor p: CGPoint) -> SKPhysicsJointPin { SKPhysicsJointPin(a, b, p, p) }
    open var shouldEnableLimits = false, lowerAngleLimit: CGFloat = 0, upperAngleLimit: CGFloat = 0, frictionTorque: CGFloat = 0, rotationSpeed: CGFloat = 0
    override func rows(_ h: Double) -> [Row] {
        let a = arms
        var all = held(a, h)
        if shouldEnableLimits { all += bound(nil, a, bodyB.angle - bodyA.angle - turn, Double(min(lowerAngleLimit, upperAngleLimit)), Double(max(lowerAngleLimit, upperAngleLimit)), h) }
        if frictionTorque > 0 || rotationSpeed != 0 {
            var r = row(nil, a, 0, h)
            if frictionTorque > 0 { let most = Double(frictionTorque) * metre * metre * h; (r.low, r.high) = (-most, most) }
            r.bias = -Double(rotationSpeed)
            r.isMotor = true
            all.append(r)
        }
        return all
    }
}
@MainActor @preconcurrency open class SKPhysicsJointFixed: SKPhysicsJoint {
    open class func joint(withBodyA a: SKPhysicsBody, bodyB b: SKPhysicsBody, anchor p: CGPoint) -> SKPhysicsJointFixed { SKPhysicsJointFixed(a, b, p, p) }
    override func rows(_ h: Double) -> [Row] { let a = arms; return held(a, h) + [row(nil, a, bodyB.angle - bodyA.angle - turn, h)] }
}
@MainActor @preconcurrency open class SKPhysicsJointSpring: SKPhysicsJoint {
    open class func joint(withBodyA a: SKPhysicsBody, bodyB b: SKPhysicsBody, anchorA p: CGPoint, anchorB q: CGPoint) -> SKPhysicsJointSpring { SKPhysicsJointSpring(a, b, p, q) }
    /// How often a second it swings, and how soon that ends. Without the first it is a rod.
    open var frequency: CGFloat = 0, damping: CGFloat = 0
    override func rows(_ h: Double) -> [Row] { let a = arms, d = apart(a), l = d.long; return l < 1e-6 ? [] : [row(d * (1 / l), a, l - long, springs: frequency > 0 ? (Double(frequency), Double(damping)) : nil, h)] }
}
@MainActor @preconcurrency open class SKPhysicsJointLimit: SKPhysicsJoint {
    open class func joint(withBodyA a: SKPhysicsBody, bodyB b: SKPhysicsBody, anchorA p: CGPoint, anchorB q: CGPoint) -> SKPhysicsJointLimit { let j = SKPhysicsJointLimit(a, b, p, q); j.maxLength = hypot(q.x - p.x, q.y - p.y); return j }
    open var maxLength: CGFloat = 0
    override func rows(_ h: Double) -> [Row] {
        let a = arms, d = apart(a), l = d.long
        guard l > 1e-6 else { return [] }
        var r = row(d * (1 / l), a, l - Double(maxLength), h)
        r.high = 0
        if l < Double(maxLength) { r.nears(l - Double(maxLength), h) }
        return [r]
    }
}
@MainActor @preconcurrency open class SKPhysicsJointSliding: SKPhysicsJoint {
    private var axis = Vec(1, 0)
    open class func joint(withBodyA a: SKPhysicsBody, bodyB b: SKPhysicsBody, anchor p: CGPoint, axis: CGVector) -> SKPhysicsJointSliding {
        let j = SKPhysicsJointSliding(a, b, p, p), l = Double(hypot(axis.dx, axis.dy))
        if l > 0 { j.axis = Vec(Double(axis.dx) / l, Double(axis.dy) / l).turned(cos(a.angle), -sin(a.angle)) }
        return j
    }
    open var shouldEnableLimits = false, lowerDistanceLimit: CGFloat = 0, upperDistanceLimit: CGFloat = 0
    override func rows(_ h: Double) -> [Row] {
        let a = arms, d = apart(a), u = axis.turned(cos(bodyA.angle), sin(bodyA.angle)), n = Vec(-u.y, u.x), far = (d + a.0, a.1)
        var all = [row(n, far, n.dot(d), h), row(nil, a, bodyB.angle - bodyA.angle - turn, h)]
        if shouldEnableLimits { all += bound(u, far, u.dot(d), Double(min(lowerDistanceLimit, upperDistanceLimit)), Double(max(lowerDistanceLimit, upperDistanceLimit)), h) }
        return all
    }
}
