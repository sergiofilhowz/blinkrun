import UIKit
import AVFAudio

// What a node is told to do over some time: the recipe, which many nodes may be given, and how far one of them is with it.

@_foreign public enum SKActionTimingMode: Int, Sendable { case linear, easeIn, easeOut, easeInEaseOut }
public typealias SKActionTimingFunction = (Float) -> Float

/// A number that a node has and an action changes
enum Part { case x, y, turn, wide, high, width, height, alpha, speed, mix, red, green, blue, clear, strength, falloff, mass, charge, volume, rate, pan, reverb, obstruction, occlusion }

@MainActor @preconcurrency open class SKAction: NSObject, NSCopying, NSSecureCoding {
    enum Kind {
        /// So much more of each in the end; so many times as much; or this much. Nil for those that stay.
        case adds([(Part, CGFloat)]), times([(Part, CGFloat)]), sets([(Part, CGFloat?)])
        case turns(CGFloat), waits(Double, CGFloat), all([SKAction]), each([SKAction]), again(SKAction, Int?)
        case once((SKNode) -> Void), goesOn((SKNode, CGFloat) -> Void), pushes((SKNode, CGFloat) -> Void)
        case colours(UIColor, CGFloat?), pictures([SKTexture], resize: Bool, restore: Bool), path(CGPath, offset: Bool, orient: Bool, back: Bool)
        case child(String, SKAction), sound(String, waits: Bool), hides(Bool), leaves, nothing
    }
    let kind: Kind, back: Kind?
    private var seconds: TimeInterval
    init(_ k: Kind, _ d: TimeInterval = 0, back: Kind? = nil) { (kind, seconds, self.back) = (k, d, back); super.init() }
    public convenience override init() { self.init(.nothing) }
    public required init?(coder c: NSCoder) { (kind, seconds) = Self.read(Self.self, c); back = nil; super.init(); timingMode = SKActionTimingMode(rawValue: c.decodeInteger(forKey: "_timingMode")) ?? .linear }
    open func encode(with c: NSCoder) { write(c) }
    open override var classForKeyedArchiver: AnyClass? { called.1 ?? super.classForKeyedArchiver }
    open override var description: String { "<\(called.0): 0x\(String(UInt(bitPattern: Unmanaged.passUnretained(self).toOpaque()), radix: 16))>" }
    nonisolated open class var supportsSecureCoding: Bool { true }
    public convenience init?(named: String) { unready("an action of Xcode's editor (\(named))") }
    public convenience init?(named: String, duration: TimeInterval) { unready("an action of Xcode's editor (\(named))") }
    public convenience init?(named: String, from: URL) { unready("an action of Xcode's editor (\(named))") }

    open var timingMode = SKActionTimingMode.linear, speed: CGFloat = 1
    open var timingFunction: SKActionTimingFunction = { $0 } { didSet { isOwn = true } }
    private var isOwn = false
    open var duration: TimeInterval {
        get {
            switch kind {
            case .all(let a): a.map { $0.duration / Double(max($0.speed, 1e-9)) }.max() ?? 0
            case .each(let a): a.reduce(0) { $0 + $1.duration / Double(max($1.speed, 1e-9)) }
            case .again(let a, let n): a.duration * Double(n ?? 0)
            default: seconds
            }
        }
        set { seconds = newValue }
    }
    open func copy(with zone: NSZone? = nil) -> Any { same(kind, back) }
    private func same(_ k: Kind, _ b: Kind?) -> SKAction {
        let a = SKAction(k, seconds, back: b)
        (a.timingMode, a.speed) = (timingMode, speed)
        if isOwn { a.timingFunction = timingFunction }
        return a
    }
    /// How far it is after a part of its time
    func eased(_ t: CGFloat) -> CGFloat {
        if isOwn { return CGFloat(timingFunction(Float(t))) }
        switch timingMode { case .linear: return t; case .easeIn: return t * t * (2 - t); case .easeOut: return t * (1 + t - t * t); case .easeInEaseOut: return t * t * (3 - 2 * t) }
    }
    /// What can't be taken back does nothing, for as long, except that to fade takes no time then either.
    open func reversed() -> SKAction {
        switch kind {
        case .adds(let all): same(.adds(all.map { ($0.0, -$0.1) }), nil)
        case .times(let all): same(.times(all.map { ($0.0, $0.1 == 0 ? 0 : 1 / $0.1) }), nil)
        case .sets(let all) where all.first?.0 == .alpha: SKAction(.nothing)
        case .sets, .turns, .colours: same(back ?? .waits(seconds, 0), back == nil ? nil : kind)
        case .all(let all): same(.all(all.map { $0.reversed() }), nil)
        case .each(let all): same(.each(all.reversed().map { $0.reversed() }), nil)
        case .again(let a, let n): same(.again(a.reversed(), n), nil)
        case .child(let n, let a): same(.child(n, a.reversed()), nil)
        case .pictures(let all, let resize, let restore): same(.pictures(all.reversed(), resize: resize, restore: restore), nil)
        case .path(let p, let offset, let orient, let back): same(.path(p, offset: offset, orient: orient, back: !back), nil)
        case .hides(let on): same(.hides(!on), nil)
        default: same(kind, nil)
        }
    }

    // MARK: Where
    open class func move(by v: CGVector, duration d: TimeInterval) -> SKAction { SKAction(.adds([(.x, v.dx), (.y, v.dy)]), d) }
    open class func moveBy(x: CGFloat, y: CGFloat, duration d: TimeInterval) -> SKAction { SKAction(.adds([(.x, x), (.y, y)]), d) }
    open class func move(to p: CGPoint, duration d: TimeInterval) -> SKAction { SKAction(.sets([(.x, p.x), (.y, p.y)]), d) }
    open class func moveTo(x: CGFloat, duration d: TimeInterval) -> SKAction { SKAction(.sets([(.x, x)]), d) }
    open class func moveTo(y: CGFloat, duration d: TimeInterval) -> SKAction { SKAction(.sets([(.y, y)]), d) }
    open class func rotate(byAngle a: CGFloat, duration d: TimeInterval) -> SKAction { SKAction(.adds([(.turn, a)]), d) }
    open class func rotate(toAngle a: CGFloat, duration d: TimeInterval) -> SKAction { SKAction(.sets([(.turn, a)]), d) }
    open class func rotate(toAngle a: CGFloat, duration d: TimeInterval, shortestUnitArc s: Bool) -> SKAction { SKAction(s ? .turns(a) : .sets([(.turn, a)]), d) }
    open class func scale(by s: CGFloat, duration d: TimeInterval) -> SKAction { scaleX(by: s, y: s, duration: d) }
    open class func scaleX(by x: CGFloat, y: CGFloat, duration d: TimeInterval) -> SKAction { SKAction(.times([(.wide, x), (.high, y)]), d) }
    open class func scale(to s: CGFloat, duration d: TimeInterval) -> SKAction { scaleX(to: s, y: s, duration: d) }
    open class func scaleX(to x: CGFloat, y: CGFloat, duration d: TimeInterval) -> SKAction { SKAction(.sets([(.wide, x), (.high, y)]), d) }
    open class func scaleX(to x: CGFloat, duration d: TimeInterval) -> SKAction { SKAction(.sets([(.wide, x)]), d) }
    open class func scaleY(to y: CGFloat, duration d: TimeInterval) -> SKAction { SKAction(.sets([(.high, y)]), d) }
    /// As large as this, by its scale
    open class func scale(to s: CGSize, duration d: TimeInterval) -> SKAction {
        var from: (CGFloat, CGFloat)?
        return SKAction(.goesOn { n, t in
            guard let n = n as? SKSpriteNode, n.base.width != 0, n.base.height != 0 else { return }
            let a = from ?? (n.xScale, n.yScale), k = d > 0 ? t / CGFloat(d) : 1
            from = k >= 1 ? nil : a
            (n.xScale, n.yScale) = (a.0 + (s.width / n.base.width - a.0) * k, a.1 + (s.height / n.base.height - a.1) * k)
        }, d)
    }
    open class func resize(byWidth w: CGFloat, height h: CGFloat, duration d: TimeInterval) -> SKAction { SKAction(.adds([(.width, w), (.height, h)]), d) }
    open class func resize(toWidth w: CGFloat, height h: CGFloat, duration d: TimeInterval) -> SKAction { SKAction(.sets([(.width, w), (.height, h)]), d) }
    open class func resize(toWidth w: CGFloat, duration d: TimeInterval) -> SKAction { SKAction(.sets([(.width, w)]), d) }
    open class func resize(toHeight h: CGFloat, duration d: TimeInterval) -> SKAction { SKAction(.sets([(.height, h)]), d) }
    open class func follow(_ p: CGPath, duration d: TimeInterval) -> SKAction { follow(p, asOffset: true, orientToPath: true, duration: d) }
    open class func follow(_ p: CGPath, asOffset o: Bool, orientToPath t: Bool, duration d: TimeInterval) -> SKAction { SKAction(.path(p, offset: o, orient: t, back: false), d) }
    open class func follow(_ p: CGPath, speed: CGFloat) -> SKAction { follow(p, asOffset: true, orientToPath: true, speed: speed) }
    open class func follow(_ p: CGPath, asOffset o: Bool, orientToPath t: Bool, speed: CGFloat) -> SKAction { follow(p, asOffset: o, orientToPath: t, duration: speed > 0 ? TimeInterval(Trail(p).long / speed) : 0) }

    // MARK: How it looks
    open class func fadeIn(withDuration d: TimeInterval) -> SKAction { SKAction(.sets([(.alpha, 1)]), d) }
    open class func fadeOut(withDuration d: TimeInterval) -> SKAction { SKAction(.sets([(.alpha, 0)]), d) }
    open class func fadeAlpha(by a: CGFloat, duration d: TimeInterval) -> SKAction { SKAction(.adds([(.alpha, a)]), d) }
    open class func fadeAlpha(to a: CGFloat, duration d: TimeInterval) -> SKAction { SKAction(.sets([(.alpha, a)]), d) }
    open class func hide() -> SKAction { SKAction(.hides(true)) }
    open class func unhide() -> SKAction { SKAction(.hides(false)) }
    open class func colorize(with c: UIColor, colorBlendFactor f: CGFloat, duration d: TimeInterval) -> SKAction { SKAction(.colours(c, f), d) }
    open class func colorize(withColorBlendFactor f: CGFloat, duration d: TimeInterval) -> SKAction { SKAction(.sets([(.mix, f)]), d) }
    open class func setTexture(_ t: SKTexture) -> SKAction { setTexture(t, resize: false) }
    open class func setTexture(_ t: SKTexture, resize: Bool) -> SKAction { SKAction(.once { ($0 as? SKSpriteNode)?.shows(t, resize: resize) }) }
    open class func setNormalTexture(_ t: SKTexture) -> SKAction { setNormalTexture(t, resize: false) }
    open class func setNormalTexture(_ t: SKTexture, resize: Bool) -> SKAction { SKAction(.once { ($0 as? SKSpriteNode)?.normalTexture = t }) }
    open class func animate(with all: [SKTexture], timePerFrame t: TimeInterval) -> SKAction { animate(with: all, timePerFrame: t, resize: false, restore: false) }
    open class func animate(with all: [SKTexture], timePerFrame t: TimeInterval, resize: Bool, restore: Bool) -> SKAction { SKAction(.pictures(all, resize: resize, restore: restore), t * Double(all.count)) }
    open class func animate(withNormalTextures all: [SKTexture], timePerFrame t: TimeInterval) -> SKAction { wait(forDuration: t * Double(all.count)) }
    open class func animate(withNormalTextures all: [SKTexture], timePerFrame t: TimeInterval, resize: Bool, restore: Bool) -> SKAction { wait(forDuration: t * Double(all.count)) }
    open class func warp(to: SKWarpGeometry, duration: TimeInterval) -> SKAction? { unready("a node that is bent (SKWarpGeometry)") }
    open class func animate(withWarps: [SKWarpGeometry], times: [NSNumber]) -> SKAction? { unready("a node that is bent (SKWarpGeometry)") }
    open class func animate(withWarps: [SKWarpGeometry], times: [NSNumber], restore: Bool) -> SKAction? { unready("a node that is bent (SKWarpGeometry)") }

    // MARK: One with others
    open class func group(_ all: [SKAction]) -> SKAction { SKAction(.all(all.map { $0.copy() as! SKAction })) }
    open class func sequence(_ all: [SKAction]) -> SKAction { SKAction(.each(all.map { $0.copy() as! SKAction })) }
    open class func `repeat`(_ a: SKAction, count: Int) -> SKAction { SKAction(.again(a.copy() as! SKAction, count)) }
    open class func repeatForever(_ a: SKAction) -> SKAction { SKAction(.again(a.copy() as! SKAction, nil)) }
    open class func wait(forDuration d: TimeInterval) -> SKAction { SKAction(.waits(d, 0), d) }
    open class func wait(forDuration d: TimeInterval, withRange r: TimeInterval) -> SKAction { SKAction(.waits(d, CGFloat(r)), d) }
    open class func run(_ a: SKAction, onChildWithName n: String) -> SKAction { SKAction(.child(n, a.copy() as! SKAction)) }
    open class func speed(by s: CGFloat, duration d: TimeInterval) -> SKAction { SKAction(.adds([(.speed, s)]), d) }
    open class func speed(to s: CGFloat, duration d: TimeInterval) -> SKAction { SKAction(.sets([(.speed, s)]), d) }
    open class func removeFromParent() -> SKAction { SKAction(.leaves) }
    open class func run(_ f: @escaping () -> Void) -> SKAction { SKAction(.once { _ in f() }) }
    open class func run(_ f: @escaping () -> Void, queue q: DispatchQueue) -> SKAction { SKAction(.once { _ in q.async { f() } }) }
    open class func perform(_ s: Selector, onTarget o: Any) -> SKAction { SKAction(.once { _ in _ = (o as? NSObject)?.perform(s) }) }
    open class func customAction(withDuration d: TimeInterval, actionBlock f: @escaping (SKNode, CGFloat) -> Void) -> SKAction { SKAction(.goesOn(f), d) }
    open class func reach(to: CGPoint, rootNode: SKNode, duration: TimeInterval) -> SKAction { unready("limbs that reach for something (SKAction.reach)") }
    open class func reach(to: CGPoint, rootNode: SKNode, velocity: CGFloat) -> SKAction { unready("limbs that reach for something (SKAction.reach)") }
    open class func reach(to: SKNode, rootNode: SKNode, duration: TimeInterval) -> SKAction { unready("limbs that reach for something (SKAction.reach)") }
    open class func reach(to: SKNode, rootNode: SKNode, velocity: CGFloat) -> SKAction { unready("limbs that reach for something (SKAction.reach)") }

    // MARK: Pushes
    open class func applyForce(_ f: CGVector, duration d: TimeInterval) -> SKAction { SKAction(.pushes { n, _ in n.body?.applyForce(f) }, d) }
    open class func applyForce(_ f: CGVector, at p: CGPoint, duration d: TimeInterval) -> SKAction { SKAction(.pushes { n, _ in n.body?.applyForce(f, at: n.scene.map { s in n.convert(p, to: s) } ?? p) }, d) }
    open class func applyTorque(_ t: CGFloat, duration d: TimeInterval) -> SKAction { SKAction(.pushes { n, _ in n.body?.applyTorque(t) }, d) }
    open class func applyImpulse(_ i: CGVector, duration d: TimeInterval) -> SKAction { SKAction(.pushes { n, k in n.body?.applyImpulse(CGVector(dx: i.dx * k, dy: i.dy * k)) }, d) }
    open class func applyImpulse(_ i: CGVector, at p: CGPoint, duration d: TimeInterval) -> SKAction { SKAction(.pushes { n, k in n.body?.applyImpulse(CGVector(dx: i.dx * k, dy: i.dy * k), at: n.scene.map { s in n.convert(p, to: s) } ?? p) }, d) }
    open class func applyAngularImpulse(_ i: CGFloat, duration d: TimeInterval) -> SKAction { SKAction(.pushes { n, k in n.body?.applyAngularImpulse(i * k) }, d) }
    open class func changeCharge(to v: Float, duration d: TimeInterval) -> SKAction { SKAction(.sets([(.charge, CGFloat(v))]), d) }
    open class func changeCharge(by v: Float, duration d: TimeInterval) -> SKAction { SKAction(.adds([(.charge, CGFloat(v))]), d) }
    open class func changeMass(to v: Float, duration d: TimeInterval) -> SKAction { SKAction(.sets([(.mass, CGFloat(v))]), d) }
    open class func changeMass(by v: Float, duration d: TimeInterval) -> SKAction { SKAction(.adds([(.mass, CGFloat(v))]), d) }
    open class func strength(to v: Float, duration d: TimeInterval) -> SKAction { SKAction(.sets([(.strength, CGFloat(v))]), d) }
    open class func strength(by v: Float, duration d: TimeInterval) -> SKAction { SKAction(.adds([(.strength, CGFloat(v))]), d) }
    open class func falloff(to v: Float, duration d: TimeInterval) -> SKAction { SKAction(.sets([(.falloff, CGFloat(v))]), d) }
    open class func falloff(by v: Float, duration d: TimeInterval) -> SKAction { SKAction(.adds([(.falloff, CGFloat(v))]), d) }

    // MARK: Sounds
    open class func playSoundFileNamed(_ n: String, waitForCompletion w: Bool) -> SKAction { SKAction(.sound(n, waits: w)) }
    open class func play() -> SKAction { SKAction(.once { ($0 as? SKAudioNode)?.plays(true) }) }
    open class func pause() -> SKAction { SKAction(.once { ($0 as? SKAudioNode)?.plays(false) }) }
    open class func stop() -> SKAction { SKAction(.once { ($0 as? SKAudioNode)?.plays(false, stops: true) }) }
    open class func changeVolume(to v: Float, duration d: TimeInterval) -> SKAction { SKAction(.sets([(.volume, CGFloat(v))]), d) }
    open class func changeVolume(by v: Float, duration d: TimeInterval) -> SKAction { SKAction(.adds([(.volume, CGFloat(v))]), d) }
    open class func changePlaybackRate(to v: Float, duration d: TimeInterval) -> SKAction { SKAction(.sets([(.rate, CGFloat(v))]), d) }
    open class func changePlaybackRate(by v: Float, duration d: TimeInterval) -> SKAction { SKAction(.adds([(.rate, CGFloat(v))]), d) }
    open class func changeReverb(to v: Float, duration d: TimeInterval) -> SKAction { SKAction(.sets([(.reverb, CGFloat(v))]), d) }
    open class func changeReverb(by v: Float, duration d: TimeInterval) -> SKAction { SKAction(.adds([(.reverb, CGFloat(v))]), d) }
    open class func changeObstruction(to v: Float, duration d: TimeInterval) -> SKAction { SKAction(.sets([(.obstruction, CGFloat(v))]), d) }
    open class func changeObstruction(by v: Float, duration d: TimeInterval) -> SKAction { SKAction(.adds([(.obstruction, CGFloat(v))]), d) }
    open class func changeOcclusion(to v: Float, duration d: TimeInterval) -> SKAction { SKAction(.sets([(.occlusion, CGFloat(v))]), d) }
    open class func changeOcclusion(by v: Float, duration d: TimeInterval) -> SKAction { SKAction(.adds([(.occlusion, CGFloat(v))]), d) }
    open class func stereoPan(to v: Float, duration d: TimeInterval) -> SKAction { SKAction(.sets([(.pan, CGFloat(v))]), d) }
    open class func stereoPan(by v: Float, duration d: TimeInterval) -> SKAction { SKAction(.adds([(.pan, CGFloat(v))]), d) }
}

extension SKNode {
    subscript(_ p: Part) -> CGFloat {
        get {
            switch p {
            case .x: return position.x
            case .y: return position.y
            case .turn: return zRotation
            case .wide: return xScale
            case .high: return yScale
            case .alpha: return alpha
            case .speed: return speed
            case .mass: return body?.mass ?? 0
            case .charge: return body?.charge ?? 0
            case .strength: return CGFloat((self as? SKFieldNode)?.strength ?? 0)
            case .falloff: return CGFloat((self as? SKFieldNode)?.falloff ?? 0)
            case .width: return (self as? SKSpriteNode)?.size.width ?? 0
            case .height: return (self as? SKSpriteNode)?.size.height ?? 0
            case .mix: return dyed?.1 ?? 0
            case .red: return rgba.0
            case .green: return rgba.1
            case .blue: return rgba.2
            case .clear: return rgba.3
            default: return (self as? SKAudioNode)?.levels[p] ?? (p == .volume || p == .rate ? 1 : 0)
            }
        }
        set {
            switch p {
            case .x: position.x = newValue
            case .y: position.y = newValue
            case .turn: zRotation = newValue
            case .wide: xScale = newValue
            case .high: yScale = newValue
            case .alpha: alpha = newValue
            case .speed: paces(newValue)
            case .mass: body?.mass = newValue
            case .charge: body?.charge = newValue
            case .strength: (self as? SKFieldNode)?.strength = Float(newValue)
            case .falloff: (self as? SKFieldNode)?.falloff = Float(newValue)
            case .width: (self as? SKSpriteNode)?.size.width = newValue
            case .height: (self as? SKSpriteNode)?.size.height = newValue
            case .mix: if let d = dyed { dyed = (d.0, newValue) }
            case .red, .green, .blue, .clear: var c = rgba; switch p { case .red: c.0 = newValue; case .green: c.1 = newValue; case .blue: c.2 = newValue; default: c.3 = newValue }; if let d = dyed { dyed = (UIColor(red: c.0, green: c.1, blue: c.2, alpha: c.3), d.1) }
            default: (self as? SKAudioNode)?.levels[p] = newValue
            }
        }
    }
    /// The colour that a sprite or a label is mixed with, and how much of it
    private var dyed: (UIColor, CGFloat)? {
        get { (self as? SKSpriteNode).map { ($0.color, $0.colorBlendFactor) } ?? (self as? SKLabelNode).map { ($0.color ?? .white, $0.colorBlendFactor) } }
        set { guard let (c, f) = newValue else { return }; if let s = self as? SKSpriteNode { (s.color, s.colorBlendFactor) = (c, f) } else if let l = self as? SKLabelNode { (l.color, l.colorBlendFactor) = (c, f) } }
    }
    private var rgba: (CGFloat, CGFloat, CGFloat, CGFloat) { dyed?.0.cgColor.parts ?? (1, 1, 1, 1) }
}
extension CGColor {
    /// Red, green, blue and how opaque, between 0 and 1
    var parts: (CGFloat, CGFloat, CGFloat, CGFloat) { var (r, g, b, a): (CGFloat, CGFloat, CGFloat, CGFloat) = (0, 0, 0, 0); UIColor(cgColor: self).getRed(&r, green: &g, blue: &b, alpha: &a); return (r, g, b, a) }
}

/// A path as a line that one goes along
struct Trail {
    private(set) var points: [CGPoint] = [], at: [CGFloat] = []
    var long: CGFloat { at.last ?? 0 }
    init(_ p: CGPath) { points = p.stops(71); for i in points.indices { at.append(i == 0 ? 0 : at[i - 1] + hypot(points[i].x - points[i - 1].x, points[i].y - points[i - 1].y)) } }
    /// Where it is after a part of it, and which way it goes there
    func place(_ k: CGFloat) -> (CGPoint, CGFloat) {
        guard points.count > 1 else { return (points.first ?? .zero, 0) }
        let s = max(0, min(1, k)) * long, i = max(1, min(points.count - 1, at.firstIndex { $0 >= s } ?? points.count - 1)), a = points[i - 1], b = points[i], w = at[i] - at[i - 1], t = w > 0 ? (s - at[i - 1]) / w : 0
        return (CGPoint(x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t), atan2(b.y - a.y, b.x - a.x))
    }
}
extension CGPath {
    /// The points that it goes through, with each curve as so many short lines
    func stops(_ n: Int = 24) -> [CGPoint] {
        var all: [CGPoint] = [], first = CGPoint.zero
        applyWithBlock { e in
            let p = e.pointee.points, a = all.last ?? .zero
            func bend(_ f: (CGFloat, CGFloat) -> CGPoint) { for i in 1...n { let t = CGFloat(i) / CGFloat(n); all.append(f(t, 1 - t)) } }
            switch e.pointee.type {
            case .moveToPoint: first = p[0]; all.append(p[0])
            case .addLineToPoint: all.append(p[0])
            case .addQuadCurveToPoint: let (b, c) = (p[0], p[1]); bend { t, s in CGPoint(x: s * s * a.x + 2 * s * t * b.x + t * t * c.x, y: s * s * a.y + 2 * s * t * b.y + t * t * c.y) }
            case .addCurveToPoint:
                let (b, c, d) = (p[0], p[1], p[2])
                bend { t, s in let (i, j, k, l) = (s * s * s, 3 * s * s * t, 3 * s * t * t, t * t * t); return CGPoint(x: i * a.x + j * b.x + k * c.x + l * d.x, y: i * a.y + j * b.y + k * c.y + l * d.y) }
            case .closeSubpath: if a != first { all.append(first) }
            @unknown default: break
            }
        }
        return all
    }
}

/// How far a node is with an action
@MainActor final class Running {
    let action: SKAction, key: String?, done: (() -> Void)?
    var isOver = false
    private var isNew = true, long = 0.0, at = 0.0, was: CGFloat = 0, parts: [(Part, from: CGFloat, by: CGFloat)] = [], adds = false
    private var inner: [Running] = [], turn = 0, trail: Trail?, start = CGPoint.zero, first: SKTexture?, shown = -1
    init(_ a: SKAction, _ key: String?, _ done: (() -> Void)?) { (action, self.key, self.done) = (a.copy() as! SKAction, key, done) }
    /// With the picture after it was told to, it begins; with each one more it goes on. Not nil once it is over.
    func go(_ n: SKNode, _ seconds: Double) -> Double? { let s = isNew ? 0 : seconds; return step(n, s) }
    /// What is left of the time once it is over, and nil before
    private func step(_ n: SKNode, _ seconds: Double) -> Double? {
        let quick = Double(action.speed)
        if isNew { isNew = false; begin(n) }
        if quick <= 0 { return nil }
        let s = seconds * quick
        switch action.kind {
        case .all(let all):
            if inner.isEmpty { inner = all.map { Running($0, nil, nil) } }
            var left = s
            for r in inner where !r.isOver { if let l = r.step(n, s) { r.isOver = true; left = min(left, l) } }
            return inner.allSatisfy(\.isOver) ? left / quick : nil
        case .each(let all):
            var left = s
            while turn < all.count {
                if inner.isEmpty { inner = [Running(all[turn], nil, nil)] }
                guard let l = inner[0].step(n, left) else { return nil }
                if isOver { return 0 }
                (left, turn, inner) = (l, turn + 1, [])
                // The next one begins with time that is left, or with the next picture.
                if left <= 0, turn < all.count { return nil }
            }
            return left / quick
        case .again(let a, let count):
            var left = s
            while count.map({ turn < $0 }) ?? true {
                if inner.isEmpty { inner = [Running(a, nil, nil)] }
                guard let l = inner[0].step(n, left) else { return nil }
                let still = l >= left
                (left, turn, inner) = (l, turn + 1, [])
                // What takes no time is done once with each picture, if it is done for ever.
                if isOver { return 0 }
                if count == nil && still || left <= 0 && turn != count { return nil }
            }
            return left / quick
        default: break
        }
        // How fast a node is changes by the time of its scene, not by its own.
        let own = parts.first?.0 == .speed && n.rate > 0 ? n.rate : 1
        at += s / own
        let k: CGFloat = long > 0 ? CGFloat(min(1, at / long)) : 1
        change(n, action.eased(k), k)
        return at >= long ? max(0, at - long) * own / quick : nil
    }
    private func begin(_ n: SKNode) {
        long = action.duration
        func from(_ all: [(Part, CGFloat)], _ by: (CGFloat, CGFloat) -> CGFloat) { parts = all.map { let v = n[$0.0]; return ($0.0, v, by(v, $0.1)) } }
        switch action.kind {
        case .adds(let all): adds = true; from(all) { $1 }
        case .times(let all): adds = true; from(all) { $0 * $1 - $0 }
        case .sets(let all): from(all.compactMap { p, v in v.map { (p, $0) } }) { $1 - $0 }
        // The short way to an angle begins at the one that is as much as where it is now, and ends at just that angle.
        case .turns(let a): n.zRotation = a - (a - n.zRotation).remainder(dividingBy: 2 * .pi); from([(.turn, a)]) { $1 - $0 }
        case .colours(let c, let f): let p = c.cgColor.parts; from([(.red, p.0), (.green, p.1), (.blue, p.2), (.clear, p.3)] + (f.map { [(.mix, $0)] } ?? [])) { $1 - $0 }
        case .waits(let d, let r): long = max(0, d + Double(r) * Double.random(in: -0.5...0.5))
        case .path(let p, _, _, _): (trail, start) = (Trail(p), n.position)
        case .pictures: first = (n as? SKSpriteNode)?.texture
        case .sound(let name, let waits): long = Sounds.play(name, waits: waits)
        case .child(let name, let a): n.childNode(withName: name)?.run(a)
        default: break
        }
    }
    private func change(_ n: SKNode, _ k: CGFloat, _ t: CGFloat) {
        switch action.kind {
        case .adds, .times, .sets, .turns, .colours:
            for (p, from, by) in parts { if adds { let d = by * (k - was); if d != 0 { n[p] += d } } else { n[p] = from + by * k } }
        case .once(let f): f(n)
        case .hides(let on): n.isHidden = on
        case .leaves: n.removeFromParent()
        case .goesOn(let f): f(n, CGFloat(min(at, long)))
        case .pushes(let f): f(n, k - was)
        // As with Apple's it stays where the last picture before its end had it.
        case .path(_, let offset, let orient, let back):
            guard t < 1 || long <= 0, let (p, way) = trail?.place(back ? 1 - k : k) else { break }
            let from = offset ? trail?.points.first.map { back ? trail!.points.last ?? $0 : $0 } ?? .zero : .zero
            n.position = offset ? CGPoint(x: start.x + p.x - (back ? from.x : 0), y: start.y + p.y - (back ? from.y : 0)) : p
            if orient, at > 0 { n.zRotation = way - .pi / 2 }
        case .pictures(let all, let resize, let restore):
            guard let s = n as? SKSpriteNode, !all.isEmpty else { break }
            let i = min(all.count - 1, Int(k * CGFloat(all.count) + 1e-6))
            if i != shown { shown = i; s.shows(all[i], resize: resize) }
            if t >= 1, restore, let first { s.shows(first, resize: resize) }
        default: break
        }
        was = k
    }
}
/// Sounds of the app's that an action plays
@MainActor enum Sounds {
    private static var all: [AVAudioPlayer] = []
    static func play(_ name: String, waits: Bool) -> Double {
        let dot = name.lastIndex(of: "."), base = dot.map { String(name[..<$0]) } ?? name, kind = dot.map { String(name[name.index(after: $0)...]) } ?? "caf"
        guard let u = Bundle.main.url(forResource: base, withExtension: kind), let p = try? AVAudioPlayer(contentsOf: u) else { breaks("Resource \(name) can not be found in the main bundle") }
        all.removeAll { !$0.isPlaying }
        all.append(p)
        p.play()
        return waits ? p.duration : 0
    }
}
