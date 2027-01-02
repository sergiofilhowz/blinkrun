import simd
@_spi(Modules) import UIKit
@_spi(Modules) import CoreGraphics

// What a node has to keep to after everything else has moved it, and where bodies are pulled or slowed without being touched.

open class SKRange: NSObject, NSCopying, NSSecureCoding {
    open var lowerLimit: CGFloat, upperLimit: CGFloat
    public init(lowerLimit a: CGFloat, upperLimit b: CGFloat) { (lowerLimit, upperLimit) = (a, b) }
    public convenience init(lowerLimit a: CGFloat) { self.init(lowerLimit: a, upperLimit: .greatestFiniteMagnitude) }
    public convenience init(upperLimit b: CGFloat) { self.init(lowerLimit: -.greatestFiniteMagnitude, upperLimit: b) }
    public convenience init(constantValue v: CGFloat) { self.init(lowerLimit: v, upperLimit: v) }
    public convenience init(value v: CGFloat, variance d: CGFloat) { self.init(lowerLimit: v - d, upperLimit: v + d) }
    open class func withNoLimits() -> Self { SKRange(lowerLimit: -.greatestFiniteMagnitude, upperLimit: .greatestFiniteMagnitude) as! Self }
    public required convenience init?(coder c: NSCoder) { self.init(lowerLimit: CGFloat(c.decodeDouble(forKey: "_lowerLimit")), upperLimit: CGFloat(c.decodeDouble(forKey: "_upperLimit"))) }
    public func encode(with c: NSCoder) { c.encode(Double(lowerLimit), forKey: "_lowerLimit"); c.encode(Double(upperLimit), forKey: "_upperLimit") }
    public class var supportsSecureCoding: Bool { true }
    public func copy(with zone: NSZone? = nil) -> Any { SKRange(lowerLimit: lowerLimit, upperLimit: upperLimit) }
    func holds(_ v: CGFloat) -> CGFloat { max(lowerLimit, min(upperLimit, v)) }
}

@MainActor @preconcurrency open class SKConstraint: NSObject, NSCopying, NSSecureCoding {
    private enum Kind { case place(SKRange?, SKRange?), turn(SKRange), distance(SKRange, CGPoint, SKNode?), looks(SKRange, CGPoint, SKNode?) }
    private let kind: Kind
    open var enabled = true
    /// In whose space a place counts: that of the parent if nobody is said
    open var referenceNode: SKNode?
    private init(_ k: Kind) { kind = k }
    open class func positionX(_ r: SKRange) -> Self { SKConstraint(.place(r, nil)) as! Self }
    open class func positionY(_ r: SKRange) -> Self { SKConstraint(.place(nil, r)) as! Self }
    open class func positionX(_ x: SKRange, y: SKRange) -> Self { SKConstraint(.place(x, y)) as! Self }
    open class func zRotation(_ r: SKRange) -> Self { SKConstraint(.turn(r)) as! Self }
    open class func distance(_ r: SKRange, to n: SKNode) -> Self { SKConstraint(.distance(r, .zero, n)) as! Self }
    open class func distance(_ r: SKRange, to p: CGPoint) -> Self { SKConstraint(.distance(r, p, nil)) as! Self }
    open class func distance(_ r: SKRange, to p: CGPoint, in n: SKNode) -> Self { SKConstraint(.distance(r, p, n)) as! Self }
    open class func orient(to n: SKNode, offset r: SKRange) -> Self { SKConstraint(.looks(r, .zero, n)) as! Self }
    open class func orient(to p: CGPoint, offset r: SKRange) -> Self { SKConstraint(.looks(r, p, nil)) as! Self }
    open class func orient(to p: CGPoint, in n: SKNode, offset r: SKRange) -> Self { SKConstraint(.looks(r, p, n)) as! Self }
    public required init?(coder c: NSCoder) {
        func range(_ k: String) -> SKRange? { c.decodeObject(forKey: k) as? SKRange }
        switch Self.self {
        case is SKPositionConstraint.Type: kind = .place(range("_xRange"), range("_yRange"))
        case is SKDistanceConstraint.Type: kind = .distance(range("_distanceRange") ?? .withNoLimits(), c.decodeCGPoint(forKey: "_point"), c.decodeObject(forKey: "_node") as? SKNode)
        default: unready("a constraint of SpriteKit's out of an archive (\(Self.self))")
        }
        super.init()
        (enabled, referenceNode) = (!c.containsValue(forKey: "_enabled") || c.decodeBool(forKey: "_enabled"), c.decodeObject(forKey: "_referenceNode") as? SKNode)
    }
    open override var classForKeyedArchiver: AnyClass? { switch kind { case .place: SKPositionConstraint.self; case .distance: SKDistanceConstraint.self; default: super.classForKeyedArchiver } }
    open func encode(with c: NSCoder) {
        switch kind {
        case .place(let x, let y): c.encode(x as Any?, forKey: "_xRange"); c.encode(y as Any?, forKey: "_yRange")
        case .distance(let r, let p, let n): c.encode(r as Any?, forKey: "_distanceRange"); c.encode(p, forKey: "_point"); c.encode(n as Any?, forKey: "_node")
        default: unready("a constraint of SpriteKit's in an archive that turns a node")
        }
        c.encode(enabled, forKey: "_enabled"); c.encode(referenceNode as Any?, forKey: "_referenceNode")
    }
    nonisolated open class var supportsSecureCoding: Bool { true }
    open func copy(with zone: NSZone? = nil) -> Any { let c = SKConstraint(kind); (c.enabled, c.referenceNode) = (enabled, referenceNode); return c }

    func holds(_ n: SKNode) {
        guard enabled, let up = n.parent else { return }
        func there(_ p: CGPoint, _ of: SKNode?) -> CGPoint { (of ?? referenceNode).map { $0.convert(p, to: up) } ?? p }
        switch kind {
        case .place(let x, let y):
            var p = referenceNode.map { up.convert(n.position, to: $0) } ?? n.position
            if let x { p.x = x.holds(p.x) }
            if let y { p.y = y.holds(p.y) }
            n.position = there(p, nil)
        case .turn(let r): n.zRotation = r.holds(n.zRotation)
        case .distance(let r, let p, let of):
            let c = there(p, of), d = CGVector(dx: n.position.x - c.x, dy: n.position.y - c.y), l = hypot(d.dx, d.dy), to = r.holds(l)
            if to != l { n.position = l > 0 ? CGPoint(x: c.x + d.dx * to / l, y: c.y + d.dy * to / l) : CGPoint(x: c.x + to, y: c.y) }
        case .looks(let r, let p, let of):
            let c = there(p, of), a = atan2(c.y - n.position.y, c.x - n.position.x)
            var d = (n.zRotation - a).truncatingRemainder(dividingBy: 2 * .pi)
            if d > .pi { d -= 2 * .pi } else if d < -.pi { d += 2 * .pi }
            n.zRotation = a + r.holds(d)
        }
    }
}
open class SKReachConstraints: NSObject, NSSecureCoding {
    open var lowerAngleLimit: CGFloat, upperAngleLimit: CGFloat
    public init(lowerAngleLimit a: CGFloat, upperAngleLimit b: CGFloat) { (lowerAngleLimit, upperAngleLimit) = (a, b) }
    public required init?(coder c: NSCoder) { (lowerAngleLimit, upperAngleLimit) = (CGFloat(c.decodeDouble(forKey: "_lowerAngleLimit")), CGFloat(c.decodeDouble(forKey: "_upperAngleLimit"))) }
    public func encode(with c: NSCoder) { c.encode(Double(lowerAngleLimit), forKey: "_lowerAngleLimit"); c.encode(Double(upperAngleLimit), forKey: "_upperAngleLimit") }
    public class var supportsSecureCoding: Bool { true }
}

open class SKRegion: NSObject, NSCopying, NSSecureCoding {
    private let has: (CGPoint) -> Bool
    open private(set) var path: CGPath?
    private init(_ p: CGPath?, _ f: @escaping (CGPoint) -> Bool) { (path, has) = (p, f) }
    open class func infinite() -> Self { SKRegion(nil) { _ in true } as! Self }
    public convenience init(size s: CGSize) { self.init(path: CGPath(rect: CGRect(x: -s.width / 2, y: -s.height / 2, width: s.width, height: s.height), transform: nil)) }
    public convenience init(radius r: Float) { let r = CGFloat(r); self.init(path: CGPath(ellipseIn: CGRect(x: -r, y: -r, width: 2 * r, height: 2 * r), transform: nil)) }
    public convenience init(path p: CGPath) { self.init(p) { p.contains($0) } }
    public required init?(coder: NSCoder) { unready("a region of SpriteKit's out of an archive") }
    public func encode(with coder: NSCoder) { unready("a region of SpriteKit's in an archive") }
    public class var supportsSecureCoding: Bool { true }
    public func copy(with zone: NSZone? = nil) -> Any { SKRegion(path, has) }
    open func inverse() -> Self { let f = has; return SKRegion(nil) { !f($0) } as! Self }
    open func byUnion(with r: SKRegion) -> Self { let f = has; return SKRegion(nil) { f($0) || r.has($0) } as! Self }
    open func byDifference(from r: SKRegion) -> Self { let f = has; return SKRegion(nil) { f($0) && !r.has($0) } as! Self }
    open func byIntersection(with r: SKRegion) -> Self { let f = has; return SKRegion(nil) { f($0) && r.has($0) } as! Self }
    open func contains(_ p: CGPoint) -> Bool { has(p) }
}

public typealias SKFieldForceEvaluator = (vector_float3, vector_float3, Float, Float, TimeInterval) -> vector_float3

@MainActor @preconcurrency open class SKFieldNode: SKNode {
    private enum Kind { case none, drag, vortex, radial, linear(Vec), velocity(Vec), spring, electric, magnetic, own(SKFieldForceEvaluator) }
    private var kind = Kind.none
    private convenience init(_ k: Kind) { self.init(); kind = k }
    open var region: SKRegion?, strength: Float = 1, falloff: Float = 0, minimumRadius: Float = 1e-5, isEnabled = true, isExclusive = false, categoryBitMask: UInt32 = .max
    open var direction = vector_float3(0, 0, 0) { didSet { let d = Vec(Double(direction.x), Double(direction.y)); switch kind { case .linear: kind = .linear(d); case .velocity: kind = .velocity(d); default: break } } }
    open var smoothness: Float = 0, animationSpeed: Float = 0, texture: SKTexture?
    open class func dragField() -> SKFieldNode { SKFieldNode(.drag) }
    open class func vortexField() -> SKFieldNode { SKFieldNode(.vortex) }
    open class func radialGravityField() -> SKFieldNode { SKFieldNode(.radial) }
    open class func linearGravityField(withVector v: vector_float3) -> SKFieldNode { let f = SKFieldNode(.linear(Vec(0, 0))); f.direction = v; return f }
    open class func velocityField(withVector v: vector_float3) -> SKFieldNode { let f = SKFieldNode(.velocity(Vec(0, 0))); f.direction = v; return f }
    open class func velocityField(with t: SKTexture) -> SKFieldNode { unready("a field whose directions are in a texture") }
    open class func noiseField(withSmoothness s: CGFloat, animationSpeed a: CGFloat) -> SKFieldNode { unready("a field of noise (SKFieldNode.noiseField)") }
    open class func turbulenceField(withSmoothness s: CGFloat, animationSpeed a: CGFloat) -> SKFieldNode { unready("a field of noise (SKFieldNode.turbulenceField)") }
    open class func springField() -> SKFieldNode { SKFieldNode(.spring) }
    open class func electricField() -> SKFieldNode { SKFieldNode(.electric) }
    open class func magneticField() -> SKFieldNode { SKFieldNode(.magnetic) }
    open class func customField(evaluationBlock f: @escaping SKFieldForceEvaluator) -> SKFieldNode { SKFieldNode(.own(f)) }

    /// What it does to a body, in newtons. Nil where it doesn't reach.
    func pulls(_ b: SKPhysicsBody) -> Vec? {
        let t = matrixToTop, p = CGPoint(x: b.at.x, y: b.at.y).applying(t.inverted())
        if let region, !region.contains(p) { return nil }
        let d = Vec(Double(t.tx), Double(t.ty)) - b.at, far = max(d.long, Double(minimumRadius)) / metre, k = Double(strength) * (falloff == 0 ? 1 : pow(far, -Double(falloff))), m = Double(b.mass), v = b.v * (1 / metre), out = d.long > 1e-6 ? d * (1 / d.long) : Vec(0, 0)
        switch kind {
        case .none: return Vec(0, 0)
        case .drag: return v * -k
        case .vortex: return Vec(-out.y, out.x) * (k * m)
        case .radial: return out * (k * m)
        case .linear(let g): return g.turned(Double(cos(zRotation)), Double(sin(zRotation))) * (k * m)
        // Apple's makes the speed of a body be that of the field: as much as it takes with this step
        case .velocity(let to): return (to * k - v) * (m / SKPhysicsWorld.step)
        case .spring: return d * (k / metre)
        case .electric: return out * (-k * Double(b.charge))
        case .magnetic: return Vec(-v.y, v.x) * (k * Double(b.charge))
        case .own(let f): let r = f(vector_float3(Float(p.x), Float(p.y), 0), vector_float3(Float(b.v.x), Float(b.v.y), 0), Float(m), Float(b.charge), CACurrentMediaTime()); return Vec(Double(r.x), Double(r.y)) * Double(strength)
        }
    }
}

/// A light: its place and numbers are there, and nothing is lit by it.
@MainActor @preconcurrency open class SKLightNode: SKNode {
    open var isEnabled = true, lightColor = UIColor.white, ambientColor = UIColor.black, shadowColor = UIColor(white: 0, alpha: 0.5), falloff: CGFloat = 1, categoryBitMask: UInt32 = 1
}
