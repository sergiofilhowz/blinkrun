import UIKit

// Actions: what a node is to do, for how long, one after the other or together. They change the values of the node itself, picture by picture.

public class SCNAction: NSObject, NSCopying, NSSecureCoding {
    enum Kind {
        case wait, hide(Bool), remove, block((SCNNode) -> Void), custom((SCNNode, CGFloat) -> Void)
        case move(V3), moveTo(V3), turn(V3), turnTo(V3, short: Bool), around(V3, Float), toAxis(V4), scale(Float), scaleTo(Float), fade(CGFloat), fadeTo(CGFloat), fadeIn(CGFloat)
        case line([SCNAction]), group([SCNAction]), again(SCNAction, Int), forever(SCNAction), sound(SCNAudioSource, Bool)
    }
    let kind: Kind
    public var duration: TimeInterval, timingMode = SCNActionTimingMode.linear, timingFunction: SCNActionTimingFunction?, speed: CGFloat = 1
    init(_ kind: Kind, _ duration: TimeInterval = 0) { (self.kind, self.duration) = (kind, duration) }
    public required init?(coder: NSCoder) { unready("an action of SceneKit from an archive") }
    public func encode(with coder: NSCoder) { unready("an action of SceneKit in an archive") }
    public static var supportsSecureCoding: Bool { true }
    private func with(_ k: Kind) -> SCNAction { let a = SCNAction(k, duration); (a.timingMode, a.timingFunction, a.speed) = (timingMode, timingFunction, speed); return a }
    public func copy(with zone: NSZone? = nil) -> Any { with(kind) }
    public func reversed() -> SCNAction {
        switch kind {
        case .move(let v): with(.move(-v))
        case .turn(let v): with(.turn(-v))
        case .around(let v, let a): with(.around(v, -a))
        case .scale(let k): with(.scale(1 / k))
        case .fade(let k): with(.fade(-k))
        case .fadeIn(let to): with(.fadeIn(1 - to))
        case .hide(let on): with(.hide(!on))
        case .line(let all): with(.line(all.reversed().map { $0.reversed() }))
        case .group(let all): with(.group(all.map { $0.reversed() }))
        case .again(let a, let n): with(.again(a.reversed(), n))
        case .forever(let a): with(.forever(a.reversed()))
        default: with(kind)
        }
    }

    public class func move(by d: SCNVector3, duration t: TimeInterval) -> SCNAction { SCNAction(.move(V3(d)), t) }
    public class func moveBy(x: CGFloat, y: CGFloat, z: CGFloat, duration t: TimeInterval) -> SCNAction { move(by: SCNVector3(x, y, z), duration: t) }
    public class func move(to p: SCNVector3, duration t: TimeInterval) -> SCNAction { SCNAction(.moveTo(V3(p)), t) }
    public class func rotateBy(x: CGFloat, y: CGFloat, z: CGFloat, duration t: TimeInterval) -> SCNAction { SCNAction(.turn(V3(Float(x), Float(y), Float(z))), t) }
    public class func rotateTo(x: CGFloat, y: CGFloat, z: CGFloat, duration t: TimeInterval) -> SCNAction { rotateTo(x: x, y: y, z: z, duration: t, usesShortestUnitArc: false) }
    public class func rotateTo(x: CGFloat, y: CGFloat, z: CGFloat, duration t: TimeInterval, usesShortestUnitArc short: Bool) -> SCNAction { SCNAction(.turnTo(V3(Float(x), Float(y), Float(z)), short: short), t) }
    public class func rotate(by angle: CGFloat, around axis: SCNVector3, duration t: TimeInterval) -> SCNAction { SCNAction(.around(V3(axis), Float(angle)), t) }
    public class func rotate(toAxisAngle v: SCNVector4, duration t: TimeInterval) -> SCNAction { SCNAction(.toAxis(V4(v)), t) }
    public class func scale(by k: CGFloat, duration t: TimeInterval) -> SCNAction { SCNAction(.scale(Float(k)), t) }
    public class func scale(to k: CGFloat, duration t: TimeInterval) -> SCNAction { SCNAction(.scaleTo(Float(k)), t) }
    public class func fadeIn(duration t: TimeInterval) -> SCNAction { SCNAction(.fadeIn(1), t) }
    public class func fadeOut(duration t: TimeInterval) -> SCNAction { SCNAction(.fadeIn(0), t) }
    public class func fadeOpacity(by k: CGFloat, duration t: TimeInterval) -> SCNAction { SCNAction(.fade(k), t) }
    public class func fadeOpacity(to k: CGFloat, duration t: TimeInterval) -> SCNAction { SCNAction(.fadeTo(k), t) }
    public class func hide() -> SCNAction { SCNAction(.hide(true)) }
    public class func unhide() -> SCNAction { SCNAction(.hide(false)) }
    public class func sequence(_ all: [SCNAction]) -> SCNAction { SCNAction(.line(all), all.reduce(0) { $0 + $1.takes }) }
    public class func group(_ all: [SCNAction]) -> SCNAction { SCNAction(.group(all), all.map(\.takes).max() ?? 0) }
    public class func `repeat`(_ a: SCNAction, count n: Int) -> SCNAction { SCNAction(.again(a, n), a.takes * Double(n)) }
    public class func repeatForever(_ a: SCNAction) -> SCNAction { SCNAction(.forever(a), a.takes) }
    public class func wait(duration t: TimeInterval) -> SCNAction { SCNAction(.wait, t) }
    public class func wait(duration t: TimeInterval, withRange r: TimeInterval) -> SCNAction { SCNAction(.wait, max(0, t + Double.random(in: -0.5...0.5) * r)) }
    public class func removeFromParentNode() -> SCNAction { SCNAction(.remove) }
    public class func run(_ body: @escaping (SCNNode) -> Void) -> SCNAction { SCNAction(.block(body)) }
    public class func run(_ body: @escaping (SCNNode) -> Void, queue: DispatchQueue) -> SCNAction { nonisolated(unsafe) let run = body; return SCNAction(.block { n in nonisolated(unsafe) let n = n; queue.async { run(n) } }) }
    public class func customAction(duration t: TimeInterval, action: @escaping (SCNNode, CGFloat) -> Void) -> SCNAction { SCNAction(.custom(action), t) }
    public class func javaScriptAction(withScript s: String, duration t: TimeInterval) -> SCNAction { unready("an action of SceneKit in JavaScript") }
    public class func playAudio(_ s: SCNAudioSource, waitForCompletion wait: Bool) -> SCNAction { SCNAction(.sound(s, wait)) }

    /// How long it is under way, which goes by its speed.
    var takes: Double { speed > 0 ? duration / Double(speed) : duration }
    func eased(_ x: Double) -> Double {
        let y = switch timingMode { case .linear: x; case .easeIn: x * x * (2 - x); case .easeOut: 1 - (1 - x) * (1 - x) * (1 + x); case .easeInEaseOut: x * x * (3 - 2 * x) }
        return timingFunction.map { Double($0(Float(y))) } ?? y
    }
}

/// An action on its way on a node.
final class Doing {
    let action: SCNAction, key: String?, done: (() -> Void)?
    private var t = 0.0, came = 0.0, turn = 0, parts: [Doing] = [], from: Any?
    init(_ a: SCNAction, key: String? = nil, done: (() -> Void)? = nil) { (action, self.key, self.done) = (a, key, done) }

    /// Goes on for some seconds. Gives back those that are left when it is over, or nothing if it isn't.
    func go(_ outside: Double, _ n: SCNNode) -> Double? {
        let speed = Double(action.speed), dt = outside * speed
        guard let left = on(dt, n) else { return nil }
        return speed > 0 ? left / speed : 0
    }
    private func on(_ dt: Double, _ n: SCNNode) -> Double? {
        switch action.kind {
        case .line(let all):
            var left = dt
            while turn < all.count {
                if parts.isEmpty { parts = [Doing(all[turn])] }
                guard let more = parts[0].go(left, n) else { return nil }
                left = more; turn += 1; parts = []
            }
            return left
        case .group(let all):
            if turn == 0 { turn = 1; parts = all.map { Doing($0) } }
            t += dt
            parts = parts.filter { $0.go(dt, n) == nil }
            return parts.isEmpty ? max(0, t - action.duration) : nil
        case .again(let a, let many):
            var left = dt
            while turn < many {
                if parts.isEmpty { parts = [Doing(a)] }
                guard let more = parts[0].go(left, n) else { return nil }
                left = more; turn += 1; parts = []
            }
            return left
        case .forever(let a):
            var left = dt
            while true {
                if parts.isEmpty { parts = [Doing(a)] }
                guard let more = parts[0].go(left, n) else { return nil }
                parts = []
                // One that takes no time goes once for each picture.
                if more >= left { return nil }
                left = more
            }
        case .hide(let on): n.isHidden = on; return dt
        case .remove: n.removeFromParentNode(); return dt
        case .block(let body): body(n); return dt
        case .sound: unready("a sound of a scene")
        default: break
        }
        t += dt
        let whole = action.duration, x = whole > 0 ? min(1, t / whole) : 1, p = action.eased(x), step = Float(p - came), now = Float(p)
        func first<T>(_ v: @autoclosure () -> T) -> T { if from == nil { from = v() }; return from as! T }
        switch action.kind {
        case .custom(let body): body(n, CGFloat(min(t, whole)))
        case .move(let v): n.simdPosition += v * step
        case .moveTo(let to): let a = first(n.simdPosition); n.simdPosition = a + (to - a) * now
        case .turn(let v): n.simdEulerAngles += v * step
        case .turnTo(let to, let short):
            if short { let a = first(n.simdOrientation); n.simdOrientation = simd_slerp(a, Turn.quaternion(angles: to), now) }
            else { let a = first(n.simdEulerAngles); n.simdEulerAngles = a + (to - a) * now }
        case .around(let v, let angle): n.simdOrientation = Turn.quaternion(axis: V4(v, angle * step)) * n.simdOrientation
        case .toAxis(let to): let a = first(n.simdOrientation); n.simdOrientation = simd_slerp(a, Turn.quaternion(axis: to), now)
        case .scale(let k): let a = first(n.simdScale); n.simdScale = a + (a * k - a) * now
        case .scaleTo(let k): let a = first(n.simdScale); n.simdScale = a + (V3(repeating: k) - a) * now
        case .fade(let k): n.opacity += k * CGFloat(step)
        case .fadeTo(let to), .fadeIn(let to): let a = first(n.opacity); n.opacity = a + (to - a) * CGFloat(now)
        default: break
        }
        came = p
        return t >= whole ? t - whole : nil
    }
}

public protocol SCNActionable: NSObjectProtocol {
    func runAction(_ action: SCNAction)
    func runAction(_ action: SCNAction, completionHandler block: (() -> Void)?)
    func runAction(_ action: SCNAction, forKey key: String?)
    func runAction(_ action: SCNAction, forKey key: String?, completionHandler block: (() -> Void)?)
    var hasActions: Bool { get }
    func action(forKey key: String) -> SCNAction?
    func removeAction(forKey key: String)
    func removeAllActions()
    var actionKeys: [String] { get }
}
extension SCNNode: SCNActionable {
    public func runAction(_ a: SCNAction) { runAction(a, forKey: nil, completionHandler: nil) }
    public func runAction(_ a: SCNAction, completionHandler done: (() -> Void)?) { runAction(a, forKey: nil, completionHandler: done) }
    public func runAction(_ a: SCNAction, forKey key: String?) { runAction(a, forKey: key, completionHandler: nil) }
    public func runAction(_ a: SCNAction, forKey key: String?, completionHandler done: (() -> Void)?) {
        if let key { removeAction(forKey: key) }
        doing.append(Doing(a.copy() as! SCNAction, key: key, done: done))
        Clock.ask()
    }
    public var hasActions: Bool { !doing.isEmpty }
    public func action(forKey key: String) -> SCNAction? { doing.first { $0.key == key }?.action }
    public func removeAction(forKey key: String) { doing.removeAll { $0.key == key } }
    public func removeAllActions() { doing = [] }
    public var actionKeys: [String] { doing.compactMap(\.key) }
    func act(_ dt: Double) {
        for one in doing where one.go(dt, self) != nil {
            doing.removeAll { $0 === one }
            one.done?()
        }
    }
}
