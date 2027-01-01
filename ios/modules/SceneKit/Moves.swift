@_spi(Modules) import QuartzCore
import UIKit

// What moves: animations that are given to a thing by a name, changes of a transaction, and how what is shown at a time comes of them. A thing
// keeps the values that it will have; what is shown lies over them only while a picture is made or somebody asks for the presentation.

/// How far something that goes evenly has come.
@objc public enum SCNActionTimingMode: Int, Sendable { case linear, easeIn, easeOut, easeInEaseOut }
public typealias SCNActionTimingFunction = (Float) -> Float
public class SCNTimingFunction: NSObject {
    let ca: CAMediaTimingFunction
    public init(caMediaTimingFunction f: CAMediaTimingFunction) { ca = f }
    public init(timingMode m: SCNActionTimingMode) { ca = CAMediaTimingFunction(name: [.linear, .easeIn, .easeOut, .easeInEaseOut][m.rawValue]) }
}

public protocol SCNAnimationProtocol: NSObjectProtocol {}
extension CAAnimation: SCNAnimationProtocol {}
public typealias SCNAnimationDidStartBlock = (SCNAnimation, any SCNAnimatable) -> Void
public typealias SCNAnimationDidStopBlock = (SCNAnimation, any SCNAnimatable, Bool) -> Void
public typealias SCNAnimationEventBlock = (any SCNAnimationProtocol, Any, Bool) -> Void
public class SCNAnimationEvent: NSObject {
    let time: CGFloat, block: SCNAnimationEventBlock
    public init(keyTime t: CGFloat, block: @escaping SCNAnimationEventBlock) { (time, self.block) = (t, block) }
}
open class SCNAnimation: NSObject, SCNAnimationProtocol, NSCopying, NSSecureCoding {
    let ca: CAAnimation
    public init(caAnimation a: CAAnimation) {
        ca = a.copy() as! CAAnimation
        let d = a.delegate
        super.init()
        isRemovedOnCompletion = ca.isRemovedOnCompletion
        if d != nil { animationDidStart = { _, _ in d?.animationDidStart(a) }; animationDidStop = { _, _, whole in d?.animationDidStop(a, finished: whole) } }
    }
    public convenience init(named name: String) { self.init(contentsOf: Bundle.main.url(forResource: name, withExtension: nil) ?? URL(fileURLWithPath: name)) }
    public init(contentsOf url: URL) { unready("a file with an animation of SceneKit (\(url.lastPathComponent))") }
    public required init?(coder: NSCoder) { unready("an animation of SceneKit from an archive") }
    public func encode(with coder: NSCoder) { unready("an animation of SceneKit in an archive") }
    public static var supportsSecureCoding: Bool { true }
    open func copy(with zone: NSZone? = nil) -> Any {
        let a = SCNAnimation(caAnimation: ca)
        (a.animationDidStart, a.animationDidStop, a.animationEvents, a.blendInDuration, a.blendOutDuration, a.isAppliedOnCompletion, a.usesSceneTimeBase, a.startDelay, a.isRemovedOnCompletion) = (animationDidStart, animationDidStop, animationEvents, blendInDuration, blendOutDuration, isAppliedOnCompletion, usesSceneTimeBase, startDelay, isRemovedOnCompletion)
        return a
    }
    open var duration: TimeInterval { get { ca.duration } set { ca.duration = newValue } }
    open var keyPath: String? { get { (ca as? CAPropertyAnimation)?.keyPath } set { (ca as? CAPropertyAnimation)?.keyPath = newValue } }
    open var timingFunction: SCNTimingFunction { get { SCNTimingFunction(caMediaTimingFunction: ca.timingFunction ?? CAMediaTimingFunction(name: .linear)) } set { ca.timingFunction = newValue.ca } }
    open var repeatCount: CGFloat { get { CGFloat(ca.repeatCount) } set { ca.repeatCount = Float(newValue) } }
    open var autoreverses: Bool { get { ca.autoreverses } set { ca.autoreverses = newValue } }
    open var timeOffset: TimeInterval { get { ca.timeOffset } set { ca.timeOffset = newValue } }
    open var fillsForward: Bool { get { ca.fillMode == .forwards || ca.fillMode == .both } set { ca.fillMode = newValue ? fillsBackward ? .both : .forwards : fillsBackward ? .backwards : .removed } }
    open var fillsBackward: Bool { get { ca.fillMode == .backwards || ca.fillMode == .both } set { ca.fillMode = newValue ? fillsForward ? .both : .backwards : fillsForward ? .forwards : .removed } }
    open var isAdditive: Bool { get { (ca as? CAPropertyAnimation)?.isAdditive ?? false } set { (ca as? CAPropertyAnimation)?.isAdditive = newValue } }
    open var isCumulative: Bool { get { (ca as? CAPropertyAnimation)?.isCumulative ?? false } set { (ca as? CAPropertyAnimation)?.isCumulative = newValue } }
    open var startDelay: TimeInterval = 0, blendInDuration: TimeInterval = 0, blendOutDuration: TimeInterval = 0, isRemovedOnCompletion = true, isAppliedOnCompletion = false, usesSceneTimeBase = false
    open var animationDidStart: SCNAnimationDidStartBlock?, animationDidStop: SCNAnimationDidStopBlock?, animationEvents: [SCNAnimationEvent]?
}
extension CAAnimation {
    public convenience init(scnAnimation a: SCNAnimation) { unready("a CAAnimation made of an SCNAnimation") }
    public var usesSceneTimeBase: Bool { get { false } set { if newValue { unready("an animation that goes by the time of its scene") } } }
}
public class SCNAnimationPlayer: NSObject, SCNAnimatable, NSCopying {
    public let animation: SCNAnimation
    public var speed: CGFloat = 1 { didSet { if speed != oldValue { settle(at: Clock.now, oldValue) } } }
    public var blendFactor: CGFloat = 1 { didSet { if blendFactor != 1 && blendFactor != 0 { unready("an animation that is mixed with others by a part") }; Clock.ask() } }
    public var paused = false { didSet { if paused != oldValue { settle(at: Clock.now, oldValue ? 0 : speed) } } }
    /// Its own clock: where it stood when its speed was last changed. It begins with the first picture after it was given to something.
    private var stood = 0.0, since: Double?
    fileprivate var begun = false, seen = 0.0
    public init(animation a: SCNAnimation) { animation = a }
    public convenience init(named n: String) { self.init(animation: SCNAnimation(named: n)) }
    public func copy(with zone: NSZone? = nil) -> Any { let p = SCNAnimationPlayer(animation: animation.copy() as! SCNAnimation); (p.speed, p.paused) = (speed, paused); return p }
    private func settle(at t: Double, _ was: CGFloat) { if let since { stood += (t - since) * Double(was) }; since = since == nil ? nil : t; Clock.ask() }
    public func play() { if since != nil, !animation.ca.goes(after: stood) { (stood, since) = (0, nil) }; paused = false; Clock.ask() }
    public func pause() { paused = true }
    public func stop() { stop(withBlendOutDuration: 0) }
    public func stop(withBlendOutDuration d: TimeInterval) { owner?.drop(self, whole: false) }
    fileprivate weak var owner: _Movable?
    fileprivate func clock(_ t: Double) -> Double {
        if since == nil { since = animation.ca.beginTime > 0 ? max(t, animation.ca.beginTime) : t }
        return stood + (t - since!) * (paused ? 0 : Double(speed)) - animation.startDelay
    }
    // A player moves nothing of its own but its speed.
    public func addAnimation(_ a: any SCNAnimationProtocol, forKey key: String?) { unready("an animation of an animation's player") }
    public func addAnimationPlayer(_ p: SCNAnimationPlayer, forKey key: String?) { unready("an animation of an animation's player") }
    public func removeAllAnimations() {}
    public func removeAllAnimations(withBlendOutDuration d: CGFloat) {}
    public func removeAnimation(forKey key: String) {}
    public func removeAnimation(forKey key: String, blendOutDuration d: CGFloat) {}
    public var animationKeys: [String] { [] }
    public func animationPlayer(forKey key: String) -> SCNAnimationPlayer? { nil }
}
public protocol SCNAnimatable: NSObjectProtocol {
    func addAnimation(_ animation: any SCNAnimationProtocol, forKey key: String?)
    func addAnimationPlayer(_ player: SCNAnimationPlayer, forKey key: String?)
    func removeAllAnimations()
    func removeAllAnimations(withBlendOutDuration duration: CGFloat)
    func removeAnimation(forKey key: String)
    func removeAnimation(forKey key: String, blendOutDuration duration: CGFloat)
    var animationKeys: [String] { get }
    func animationPlayer(forKey key: String) -> SCNAnimationPlayer?
}
extension SCNAnimatable {
    public func animation(forKey key: String) -> CAAnimation? { animationPlayer(forKey: key)?.animation.ca }
    public func pauseAnimation(forKey key: String) { animationPlayer(forKey: key)?.paused = true }
    public func resumeAnimation(forKey key: String) { animationPlayer(forKey: key)?.paused = false }
    public func setAnimationSpeed(_ speed: CGFloat, forKey key: String) { animationPlayer(forKey: key)?.speed = speed }
    public func isAnimationPaused(forKey key: String) -> Bool { animationPlayer(forKey: key)?.paused ?? false }
    public func removeAnimation(forKey key: String, fadeOutDuration d: CGFloat) { removeAnimation(forKey: key, blendOutDuration: d) }
}

/// The time of the last picture, and who wants another one.
enum Clock {
    nonisolated(unsafe) static var now = 0.0
    /// Who draws; one that is gone says no.
    nonisolated(unsafe) static var views: [() -> Bool] = []
    nonisolated(unsafe) private static var isAsked = false
    /// Something looks different from now on. A scene may be changed on any thread, a view is only told on the main one.
    static func ask() {
        if Thread.isMainThread { views.removeAll { !$0() }; return }
        if isAsked { return }
        isAsked = true
        DispatchQueue.main.async { isAsked = false; ask() }
    }
}

/// A value that is seen: another one asks for another picture.
@propertyWrapper public struct Seen<T> {
    public var wrappedValue: T { didSet { if !Putting.on { Clock.ask() } } }
    public init(wrappedValue: T) { self.wrappedValue = wrappedValue }
}

/// A thing with values that can move.
open class _Movable: NSObject, SCNAnimatable {
    private var players: [(key: String, player: SCNAnimationPlayer)] = []
    /// What a transaction changed, from what was seen to what there is now.
    private var changes: [(name: String, from: Any, begun: Double?, duration: Double, timing: CAMediaTimingFunction)] = []
    final var isMoving: Bool { !players.isEmpty || !changes.isEmpty }
    public override init() { super.init() }

    /// A value by its name, and another one put in its place without more ado.
    func look(_ key: String) -> Any? { nil }
    func show(_ v: Any, _ key: String) {}
    /// Whose value it is that a path ends with, and how that one calls it.
    func way(_ path: String) -> (_Movable, String)? { look(path) == nil ? nil : (self, path) }

    /// Every setter of a value that moves says what was there. `old` is only asked for in a transaction that takes time.
    @inline(__always) final func changed(_ name: String, _ old: @autoclosure () -> Any) {
        if Putting.on { return }
        if SCNTransaction.takesTime { begin(name, old()) }
        Clock.ask()
    }
    private func begin(_ name: String, _ old: Any) {
        let from = changes.contains { $0.name == name } ? shown(name, in: old) : old
        changes.removeAll { $0.name == name }
        changes.append((name, from, nil, SCNTransaction.animationDuration, SCNTransaction.timing))
    }
    private func shown(_ name: String, in old: Any) -> Any {
        guard let c = changes.first(where: { $0.name == name }), let begun = c.begun else { return old }
        return mixed(c.from, old, c.timing.at(min(1, max(0, (Clock.now - begun) / c.duration))))
    }

    public func addAnimation(_ a: any SCNAnimationProtocol, forKey key: String?) { addAnimationPlayer(SCNAnimationPlayer(animation: a as? SCNAnimation ?? SCNAnimation(caAnimation: a as! CAAnimation)), forKey: key) }
    public func addAnimationPlayer(_ p: SCNAnimationPlayer, forKey key: String?) {
        let key = key ?? "anim-\(ObjectIdentifier(p).hashValue)"
        removeAnimation(forKey: key)
        if let old = p.owner, old !== self { old.players.removeAll { $0.player === p } }
        p.owner = self
        players.append((key, p))
        Clock.ask()
    }
    public func removeAllAnimations() { for p in players { drop(p.player, whole: false) } }
    public func removeAllAnimations(withBlendOutDuration d: CGFloat) { removeAllAnimations() }
    public func removeAnimation(forKey key: String) { for p in players where p.key == key { drop(p.player, whole: false) } }
    public func removeAnimation(forKey key: String, blendOutDuration d: CGFloat) { removeAnimation(forKey: key) }
    public var animationKeys: [String] { players.map(\.key) }
    public func animationPlayer(forKey key: String) -> SCNAnimationPlayer? { players.first { $0.key == key }?.player }
    fileprivate func drop(_ p: SCNAnimationPlayer, whole: Bool) {
        guard let i = players.firstIndex(where: { $0.player === p }) else { return }
        players.remove(at: i)
        if p.begun { p.animation.animationDidStop?(p.animation, self, whole) }
        Clock.ask()
    }
    /// Those of a thing that goes to another one, as with a copy of a node.
    final func take(movesOf o: _Movable) { for (k, p) in o.players { addAnimationPlayer(p.copy() as! SCNAnimationPlayer, forKey: k) } }

    /// Puts what is seen at a time in the place of the values, and adds to `back` what puts the values there again.
    final func enact(_ t: Double, _ back: inout [() -> Void]) {
        guard isMoving else { return }
        func put(_ path: String, _ v: Any) {
            guard let (o, name) = way(path), let was = o.look(name) else { return }
            back.append { Putting.quietly { o.show(was, name) } }
            Putting.quietly { o.show(v, name) }
        }
        for i in changes.indices {
            if changes[i].begun == nil { changes[i].begun = t }
            let c = changes[i]
            if let to = look(c.name) { put(c.name, mixed(c.from, to, c.timing.at(min(1, max(0, (t - c.begun!) / c.duration))))) }
        }
        for (_, p) in players { p.animation.ca.beginTime = 0; p.animation.ca.say(at: p.clock(t), { path in way(path).flatMap { $0.look($1) } }, put) }
    }
    /// Lets go of what is over, and says what began and ended.
    final func settle(_ t: Double) {
        guard isMoving else { return }
        changes.removeAll { $0.begun.map { t - $0 } ?? 0 >= $0.duration }
        for (_, p) in players {
            let now = p.clock(t), a = p.animation
            if !p.begun, now >= 0 { p.begun = true; a.animationDidStart?(a, self) }
            if let events = a.animationEvents, a.duration > 0 {
                let from = p.seen / a.duration, to = now / a.duration
                for e in events where now > p.seen { let k = Double(e.time), turn = (to - k).rounded(.down); if turn + k > from || from == 0 && k == 0, turn >= 0 { e.block(a, self, false) } }
            }
            p.seen = max(0, now)
            guard now > 0, !a.ca.goes(after: now) else { continue }
            if a.isAppliedOnCompletion { a.ca.say(at: a.duration.nextDown * max(1, Double(a.repeatCount)), { path in way(path).flatMap { $0.look($1) } }) { path, v in if let (o, n) = way(path) { o.show(v, n) } } }
            if a.isRemovedOnCompletion { drop(p, whole: true) }
        }
    }
}
/// While something is only put there to be seen, or brought back, nobody is told.
enum Putting {
    nonisolated(unsafe) static var on = false
    static func quietly(_ body: () -> Void) { let was = on; on = true; body(); on = was }
}
extension CAMediaTimingFunction { func at(_ x: Double) -> Double { bow(Double(points.0), Double(points.1), Double(points.2), Double(points.3), at: x) } }

// MARK: Values between two others

func mixed(_ a: Any, _ b: Any, _ t: Double) -> Any {
    if let a = a as? any Mixable { return a.mixed(b, t) }
    if let a = tint(a), let b = tint(b) { return UIColor(red: CGFloat(a.x + (b.x - a.x) * Float(t)), green: CGFloat(a.y + (b.y - a.y) * Float(t)), blue: CGFloat(a.z + (b.z - a.z) * Float(t)), alpha: CGFloat(a.w + (b.w - a.w) * Float(t))) }
    if let a = number(a), let b = number(b) { return a + (b - a) * t }
    return t < 1 && t <= 0 ? a : b
}
func number(_ v: Any) -> Double? { switch v { case let n as CGFloat: Double(n); case let n as Double: n; case let n as Float: Double(n); case let n as Int: Double(n); case let n as NSNumber: n.doubleValue; default: nil } }
/// A colour as it is said, in sRGB, without a picture or anything else that may take its place. Where it is only numbers (`raw`) those of light stay as they are.
func tint(_ v: Any?, raw: Bool = false) -> V4? {
    switch v {
    case let c as UIColor:
        if raw, let n = c.cgColor.colorSpace?.name, n == CGColorSpace.linearSRGB || n == CGColorSpace.extendedLinearSRGB, let p = c.cgColor.components, p.count == 4 { return V4(Float(p[0]), Float(p[1]), Float(p[2]), Float(p[3])) }
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        c.getRed(&r, green: &g, blue: &b, alpha: &a)
        return V4(Float(r), Float(g), Float(b), Float(a))
    case let c as CGColor: return tint(UIColor(cgColor: c), raw: raw)
    default: return nil
    }
}
/// What was said of a place, a turn or a matrix, as it comes: itself, in an NSValue, or as Core Animation's.
func unpacked(_ v: Any) -> Any {
    switch v {
    case let n as NSNumber: n
    case let n as NSValue: n.held
    case let t as CATransform3D: M4([t.m11, t.m12, t.m13, t.m14], [t.m21, t.m22, t.m23, t.m24], [t.m31, t.m32, t.m33, t.m34], [t.m41, t.m42, t.m43, t.m44].map { $0 })
    default: v
    }
}
extension M4 { init(_ a: [CGFloat], _ b: [CGFloat], _ c: [CGFloat], _ d: [CGFloat]) { func v(_ n: [CGFloat]) -> V4 { V4(Float(n[0]), Float(n[1]), Float(n[2]), Float(n[3])) }; self.init(v(a), v(b), v(c), v(d)) } }
extension SCNVector3: Mixable {
    @_spi(Modules) public func mixed(_ o: Any, _ t: Double) -> Any { guard let o = unpacked(o) as? SCNVector3 else { return self }; return SCNVector3(V3(self) + (V3(o) - V3(self)) * Float(t)) }
    @_spi(Modules) public func added(_ o: Any) -> Any { guard let o = unpacked(o) as? SCNVector3 else { return self }; return SCNVector3(V3(self) + V3(o)) }
}
extension SCNVector4: Mixable {
    @_spi(Modules) public func mixed(_ o: Any, _ t: Double) -> Any { guard let o = unpacked(o) as? SCNVector4 else { return self }; return SCNVector4(V4(self) + (V4(o) - V4(self)) * Float(t)) }
    @_spi(Modules) public func added(_ o: Any) -> Any { guard let o = unpacked(o) as? SCNVector4 else { return self }; return SCNVector4(V4(self) + V4(o)) }
}
extension SCNMatrix4: Mixable {
    @_spi(Modules) public func mixed(_ o: Any, _ t: Double) -> Any {
        guard let o = unpacked(o) as? SCNMatrix4 else { return self }
        let (p, q, s) = Mat.parts(M4(self)), (x, y, z) = Mat.parts(M4(o)), k = Float(t)
        return SCNMatrix4(Mat.made(p + (x - p) * k, simd_slerp(q, y, k), s + (z - s) * k))
    }
    @_spi(Modules) public func added(_ o: Any) -> Any { guard let o = unpacked(o) as? SCNMatrix4 else { return self }; return SCNMatrix4Mult(o, self) }
}
extension NSValue: Mixable {
    @_spi(Modules) public func mixed(_ o: Any, _ t: Double) -> Any { if self is NSNumber { return number(self)! + ((number(o) ?? number(self)!) - number(self)!) * t }; return (held as? any Mixable)?.mixed(unpacked(o), t) ?? o }
    @_spi(Modules) public func added(_ o: Any) -> Any { if self is NSNumber { return number(self)! + (number(o) ?? 0) }; return (held as? any Mixable)?.added(unpacked(o)) ?? o }
}
/// A turn goes along the shorter way around.
struct Turned: Mixable {
    let q: simd_quatf
    init(_ q: simd_quatf) { self.q = q }
    func mixed(_ o: Any, _ t: Double) -> Any { (o as? Turned).map { Turned(simd_slerp(q, $0.q, Float(t))) } ?? self }
    func added(_ o: Any) -> Any { (o as? Turned).map { Turned($0.q * q) } ?? self }
}

// MARK: Transactions

public class SCNTransaction: NSObject {
    private struct Open { var duration: Double?, timing: CAMediaTimingFunction?, still: Bool?, done: (() -> Void)?, values: [String: Any] = [:] }
    nonisolated(unsafe) private static var stack: [Open] = []
    nonisolated(unsafe) private static var plain = Open()
    /// Whether what is changed now gets to its new value in some time.
    nonisolated(unsafe) fileprivate(set) static var takesTime = false
    private static func change(_ body: (inout Open) -> Void) { if stack.isEmpty { body(&plain) } else { body(&stack[stack.count - 1]) }; takesTime = animationDuration > 0 && !disableActions }
    private static func said<T>(_ k: KeyPath<Open, T?>) -> T? { stack.last { $0[keyPath: k] != nil }?[keyPath: k] ?? plain[keyPath: k] }
    public class func begin() { stack.append(Open()); change { _ in } }
    public class func commit() {
        guard !stack.isEmpty else { return }
        let time = takesTime ? animationDuration : 0, one = stack.removeLast()
        change { _ in }
        guard let done = one.done else { return }
        nonisolated(unsafe) let end = done
        DispatchQueue.main.asyncAfter(deadline: .now() + time) { end() }
    }
    public class func flush() { while !stack.isEmpty { commit() } }
    public class func lock() {}
    public class func unlock() {}
    /// A quarter of a second in one that was begun, and nothing outside.
    public class var animationDuration: TimeInterval { get { said(\.duration) ?? (stack.isEmpty ? 0 : 0.25) } set { change { $0.duration = newValue } } }
    public class var animationTimingFunction: CAMediaTimingFunction? { get { said(\.timing) } set { change { $0.timing = newValue } } }
    static var timing: CAMediaTimingFunction { animationTimingFunction ?? CAMediaTimingFunction(name: .easeInEaseOut) }
    public class var disableActions: Bool { get { said(\.still) ?? false } set { change { $0.still = newValue } } }
    public class var completionBlock: (() -> Void)? { get { stack.last?.done ?? plain.done } set { change { $0.done = newValue } } }
    public class func setValue(_ v: Any?, forKey key: String) { change { $0.values[key] = v } }
    public class func value(forKey key: String) -> Any? { (stack.last ?? plain).values[key] }
}
