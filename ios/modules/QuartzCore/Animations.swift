import CoreGraphics

@_foreign public struct CAMediaTimingFillMode: NamedText, Hashable, Sendable { public let rawValue: String; public static let removed = Self(rawValue: "removed"), forwards = Self(rawValue: "forwards"), backwards = Self(rawValue: "backwards"), both = Self(rawValue: "both") }
@_foreign public struct CAMediaTimingFunctionName: NamedText, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let linear = Self(rawValue: "linear"), easeIn = Self(rawValue: "easeIn"), easeOut = Self(rawValue: "easeOut"), easeInEaseOut = Self(rawValue: "easeInEaseOut"), `default` = Self(rawValue: "default")
}
public final class CAMediaTimingFunction: NSObject, @unchecked Sendable {
    public let points: (Float, Float, Float, Float)
    public init(controlPoints a: Float, _ b: Float, _ c: Float, _ d: Float) { points = (a, b, c, d) }
    public convenience init(name: CAMediaTimingFunctionName) {
        switch name {
        case .easeIn: self.init(controlPoints: 0.42, 0, 1, 1)
        case .easeOut: self.init(controlPoints: 0, 0, 0.58, 1)
        case .easeInEaseOut: self.init(controlPoints: 0.42, 0, 0.58, 1)
        case .default: self.init(controlPoints: 0.25, 0.1, 0.25, 1)
        default: self.init(controlPoints: 0, 0, 1, 1)
        }
    }
    public override func isEqual(_ other: Any?) -> Bool { (other as? CAMediaTimingFunction).map { $0.points == points } ?? false }
    public override var description: String { let n: [(CAMediaTimingFunctionName, String)] = [(.linear, "linear"), (.easeIn, "easeIn"), (.easeOut, "easeOut"), (.easeInEaseOut, "easeInEaseOut"), (.default, "default")]; return n.first { CAMediaTimingFunction(name: $0.0).points == points }?.1 ?? "(\(points.0), \(points.1), \(points.2), \(points.3))" }
    public override var hash: Int { [points.0, points.1, points.2, points.3].hashValue }
}

public protocol CAAnimationDelegate: AnyObject {
    func animationDidStart(_ animation: CAAnimation)
    func animationDidStop(_ animation: CAAnimation, finished: Bool)
}
extension CAAnimationDelegate {
    public func animationDidStart(_ animation: CAAnimation) {}
    public func animationDidStop(_ animation: CAAnimation, finished: Bool) {}
}

@_foreign public struct CAFrameRateRange: Equatable, Sendable {
    public var minimum: Float, maximum: Float, __preferred: Float
    public var preferred: Float? { get { __preferred == 0 ? nil : __preferred } set { __preferred = newValue ?? 0 } }
    public init() { self = .default }
    public init(minimum: Float, maximum: Float, preferred: Float? = nil) { (self.minimum, self.maximum, __preferred) = (minimum, maximum, preferred ?? 0) }
    public static let `default` = CAFrameRateRange(minimum: 0, maximum: 0, preferred: 0)
}

public protocol CAMediaTiming {
    var beginTime: CFTimeInterval { get set }
    var duration: CFTimeInterval { get set }
    var speed: Float { get set }
    var timeOffset: CFTimeInterval { get set }
    var repeatCount: Float { get set }
    var repeatDuration: CFTimeInterval { get set }
    var autoreverses: Bool { get set }
    var fillMode: CAMediaTimingFillMode { get set }
}
extension CAAnimation: CAMediaTiming {}
extension CALayer: @preconcurrency CAMediaTiming {}

open class CAAnimation: NSObject, NSCopying, CAAction, @unchecked Sendable {
    open var timingFunction: CAMediaTimingFunction?, delegate: (any CAAnimationDelegate)?, isRemovedOnCompletion = true, preferredFrameRateRange = CAFrameRateRange.default
    /// For what is in a scene of SceneKit: how long it takes to come in, and to go.
    open var fadeInDuration: CGFloat = 0, fadeOutDuration: CGFloat = 0
    open var beginTime: CFTimeInterval = 0, duration: CFTimeInterval = 0, speed: Float = 1, timeOffset: CFTimeInterval = 0, repeatCount: Float = 0, repeatDuration: CFTimeInterval = 0, autoreverses = false, fillMode = CAMediaTimingFillMode.removed
    /// Says how far it is, in the place of the clock.
    @_spi(Modules) public var meter: Meter?
    /// The same for a place that goes across by one and down by another.
    @_spi(Modules) public var axes: (Meter, Meter)?
    /// Who takes it in the place of the layer, to make something else of it.
    @_spi(Modules) public var taken: ((CALayer, CAAnimation) -> Void)?
    /// Counts those that were said at once, until all of them are over.
    @_spi(Modules) public var tally: Tally?
    var crowd: CATransaction.Crowd?
    /// It was set going since the last picture; its delegate heard that it began, as which of all.
    var isNew = false, hasBegun = false, turn = 0
    func starts() { if !hasBegun { hasBegun = true; delegate?.animationDidStart(self); tally?.goes() } }
    /// The transaction that it was set going in hears of it before its delegate: measured.
    func leaves() { let c = crowd; crowd = nil; c?.leaves() }
    func stops(_ whole: Bool) { leaves(); starts(); delegate?.animationDidStop(self, finished: whole); tally?.leaves(whole) }
    /// Where a finger finds what moves: where it is going, or where it is seen, and there either it and what is in it, or it alone.
    @_spi(Modules) public enum Reach: Int, Sendable { case going, seen, alone }
    @_spi(Modules) public var reach = Reach.going
    /// It begins with the value that there was, though another movement hasn't got there yet.
    @_spi(Modules) public var jumps = false
    public override init() { super.init() }
    public required init?(coder: NSCoder) { super.init(); take(from: coder) }
    open class func defaultValue(forKey key: String) -> Any? { Self().value(forKey: key) }
    open func shouldArchiveValue(forKey key: String) -> Bool { true }
    public func run(forKey event: String, object: Any, arguments: [AnyHashable: Any]?) { guard let l = object as? CALayer else { return }; if let taken { taken(l, self) } else { l.add(self, forKey: event) } }
    /// A layer keeps a copy, as it does on an iPhone.
    func copied() -> CAAnimation { let new = Self(); fill(new); return new }
    open func copy(with zone: NSZone?) -> Any { copied() }
    func fill(_ to: CAAnimation) {
        (to.timingFunction, to.delegate, to.isRemovedOnCompletion, to.preferredFrameRateRange) = (timingFunction, delegate, isRemovedOnCompletion, preferredFrameRateRange)
        (to.beginTime, to.duration, to.speed, to.timeOffset, to.repeatCount, to.repeatDuration, to.autoreverses, to.fillMode) = (beginTime, duration, speed, timeOffset, repeatCount, repeatDuration, autoreverses, fillMode)
        (to.meter, to.axes, to.taken, to.tally) = (meter, axes, taken, tally)
        (to.reach, to.jumps, to.fadeInDuration, to.fadeOutDuration) = (reach, jumps, fadeInDuration, fadeOutDuration)
    }
}
/// Those that were said at once: calls it when the last of them is over, and says whether that one came to its end: measured.
@_spi(Modules) public final class Tally: @unchecked Sendable {
    private var open = 0, whole = true, done: ((Bool) -> Void)?
    public private(set) var isUsed = false
    public init(_ f: @escaping (Bool) -> Void) { done = f }
    func lands() { open += 1; isUsed = true }
    /// The first of them begins
    public var begins: (() -> Void)?
    func goes() { let f = begins; begins = nil; f?() }
    func leaves(_ whole: Bool) { open -= 1; self.whole = whole; if open == 0 { says() } }
    private func says() { nonisolated(unsafe) let f = done, w = whole; done = nil; if let f { DispatchQueue.main.async { f(w) } } }
}
/// Something that says by itself how far its animations are: an animator, which may be held, turned round, or moved by a finger.
/// It knows what it changed, and what that was before.
@_spi(Modules) open class Meter: @unchecked Sendable {
    public init() {}
    /// From 0 to 1, and beyond for one that swings
    open var part: Double { 1 }
    open var isMoving: Bool { false }
    private var held: [(layer: CALayer, key: String)] = [], was: [() -> Void] = [], keys: [(layer: CALayer, key: String)] = []
    public var isEmpty: Bool { held.isEmpty && was.isEmpty }
    func holds(_ l: CALayer, _ key: String) { held.append((l, key)) }
    /// No screen shows that layer, so that nothing in it moves. Once that is so of all that it moves, it is at its end.
    func lets(_ l: CALayer, _ key: String) { held.removeAll { $0.layer === l && $0.key == key }; if held.isEmpty { lost() } }
    /// Another has come in its place: nothing ends by that, but it isn't waited for any more.
    func yields(_ l: CALayer, _ key: String) { held.removeAll { $0.layer === l && $0.key == key } }
    @_spi(Modules) public final var isAway: Bool { held.isEmpty }
    open func lost() {}
    /// What brings back something that was changed. The layers tell of theirs themselves.
    public func keep(_ back: @escaping () -> Void) { was.append(back) }
    func changes(_ l: CALayer, _ key: String, from old: Any?) { keys.append((l, key)); keep { l.show(old, key) } }
    private var aims: [() -> Void] = []
    private static func still(_ all: [() -> Void]) { CATransaction.begin(); CATransaction.setDisableActions(true); for one in all { one() }; CATransaction.commit() }
    /// Nothing moves any more, and all is as it is seen now. What it was to be is still known.
    @MainActor public func stops() {
        var all: [(layer: CALayer, key: String)] = [], seen: [() -> Void] = []
        for one in keys where !all.contains(where: { $0.layer === one.layer && $0.key == one.key }) { all.append(one) }
        for (l, key) in all { let v = l.asShown().shown(key), aim = l.shown(key); seen.append { l.show(v, key) }; aims.append { l.show(aim, key) } }
        lets()
        Self.still(seen)
    }
    private func lets() { let held = held; self.held = []; for (l, key) in held where l.animation(forKey: key)?.meter === self { l.removeAnimation(forKey: key) } }
    /// It is over: all is as it was before, as it will be, or as it is seen now.
    @MainActor public func ends(at p: Double?) {
        if p == nil, !held.isEmpty { stops() }
        lets()
        Self.still(p == 0 ? was.reversed() : p == nil ? [] : aims)
        (was, keys, aims) = ([], [], [])
    }
}
extension CAAnimation {
    /// What it changes, by name
    var names: [String] { (self as? CAPropertyAnimation)?.keyPath.map { [$0] } ?? (self as? CAAnimationGroup)?.animations?.flatMap(\.names) ?? [] }
}
/// What a value is that nobody said
protocol Nought { init() }
extension CGFloat: Nought {}
extension Double: Nought {}
extension Float: Nought {}
extension Int: Nought {}
extension Bool: Nought {}
extension CGPoint: Nought {}
extension CGSize: Nought {}
extension CGRect: Nought {}
open class CAPropertyAnimation: CAAnimation, @unchecked Sendable {
    open var keyPath: String?, isAdditive = false, isCumulative = false, valueFunction: CAValueFunction?
    public convenience init(keyPath: String?) { self.init(); self.keyPath = keyPath }
    override func fill(_ to: CAAnimation) { super.fill(to); let to = to as! CAPropertyAnimation; (to.keyPath, to.isAdditive, to.isCumulative, to.valueFunction) = (keyPath, isAdditive, isCumulative, valueFunction) }
}
open class CABasicAnimation: CAPropertyAnimation, @unchecked Sendable {
    open var fromValue: Any?, toValue: Any?, byValue: Any?
    override func fill(_ to: CAAnimation) { super.fill(to); let to = to as! CABasicAnimation; (to.fromValue, to.toValue, to.byValue) = (fromValue, toValue, byValue) }
}
open class CASpringAnimation: CABasicAnimation, @unchecked Sendable {
    open var mass: CGFloat = 1, stiffness: CGFloat = 100, damping: CGFloat = 10, initialVelocity: CGFloat = 0, allowsOverdamping = false
    /// By how long it seems to take, and how far it swings: 0 is one that just doesn't, 1 one that never stops, and less than 0 one that creeps.
    public convenience init(perceptualDuration d: CFTimeInterval, bounce b: CGFloat) {
        self.init()
        let w = 2 * .pi / d
        (stiffness, damping) = (w * w, 2 * w * (b < 0 ? 1 / (1 + b) : 1 - b))
    }
    open var perceptualDuration: CFTimeInterval { 2 * .pi / (stiffness / mass).squareRoot() }
    open var bounce: CGFloat { let z = damping / (2 * (stiffness * mass).squareRoot()); return z > 1 ? 1 / z - 1 : 1 - z }
    /// Until less than a thousandth is left of the way: one that swings by its bounds, any other looked at every tenth of a second.
    open var settlingDuration: CFTimeInterval {
        guard stiffness > 0, damping > 0, mass > 0 else { return .infinity }
        let w = (stiffness / mass).squareRoot(), z = damping / (2 * (stiffness * mass).squareRoot())
        if z < 1 { return log(1000 * (1 + abs(z * w - initialVelocity) / (w * (1 - z * z).squareRoot()))) / (z * w) }
        var t = 0.1
        while t < 1000, abs(1 - springs(t, mass: mass, stiffness: stiffness, damping: damping, push: initialVelocity, over: allowsOverdamping)) >= 0.001 { t += 0.1 }
        return t
    }
    override func fill(_ to: CAAnimation) { super.fill(to); let to = to as! CASpringAnimation; (to.mass, to.stiffness, to.damping, to.initialVelocity, to.allowsOverdamping) = (mass, stiffness, damping, initialVelocity, allowsOverdamping) }
}
@_foreign public struct CAAnimationCalculationMode: NamedText, Hashable, Sendable { public let rawValue: String; public static let linear = Self(rawValue: "linear"), discrete = Self(rawValue: "discrete"), paced = Self(rawValue: "paced"), cubic = Self(rawValue: "cubic"), cubicPaced = Self(rawValue: "cubicPaced") }
open class CAKeyframeAnimation: CAPropertyAnimation, @unchecked Sendable {
    open var values: [Any]?, keyTimes: [NSNumber]?, timingFunctions: [CAMediaTimingFunction]?, calculationMode = CAAnimationCalculationMode.linear, path: CGPath?, rotationMode: CAAnimationRotationMode?
    /// How tight the curve is at each of the values, how sharp its corner there is, and to which side it leans.
    open var tensionValues: [NSNumber]?, continuityValues: [NSNumber]?, biasValues: [NSNumber]?
    override func fill(_ to: CAAnimation) { super.fill(to); let to = to as! CAKeyframeAnimation; (to.values, to.keyTimes, to.timingFunctions, to.calculationMode, to.path, to.rotationMode) = (values, keyTimes, timingFunctions, calculationMode, path, rotationMode); (to.tensionValues, to.continuityValues, to.biasValues) = (tensionValues, continuityValues, biasValues) }
}
open class CAAnimationGroup: CAAnimation, @unchecked Sendable {
    open var animations: [CAAnimation]?
    override func fill(_ to: CAAnimation) { super.fill(to); (to as! CAAnimationGroup).animations = animations?.map { $0.copied() } }
}
@_foreign public struct CATransitionType: NamedText, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public static let fade = Self(rawValue: "fade"), moveIn = Self(rawValue: "moveIn"), push = Self(rawValue: "push"), reveal = Self(rawValue: "reveal")
    /// How UIKit turns a view over.
    @_spi(Modules) public static let flip = Self(rawValue: "oglFlip"), curl = Self(rawValue: "pageCurl"), uncurl = Self(rawValue: "pageUnCurl")
}
@_foreign public struct CATransitionSubtype: NamedText, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public static let fromRight = Self(rawValue: "fromRight"), fromLeft = Self(rawValue: "fromLeft"), fromTop = Self(rawValue: "fromTop"), fromBottom = Self(rawValue: "fromBottom") }
public let kCATransition = "transition"
/// From what a layer showed to what it shows now.
open class CATransition: CAAnimation, @unchecked Sendable {
    open var type = CATransitionType.fade, subtype: CATransitionSubtype?, startProgress: Float = 0, endProgress: Float = 1
    /// What it showed, in the space of its superlayer, and the part of its own space that was drawn on.
    var before: DisplayList?, drawn = CGRect.zero
    override func fill(_ to: CAAnimation) { super.fill(to); let to = to as! CATransition; (to.type, to.subtype, to.startProgress, to.endProgress, to.before, to.drawn) = (type, subtype, startProgress, endProgress, before, drawn) }
    func keeps(_ l: CALayer) { Frame.asSeen { let b = DisplayList(); l.write(into: b, scale: CALayer.lastScale); (before, drawn) = (b, l.extent) } }
}

public final class CATransaction: NSObject {
    private struct Open { var still: Bool?, duration: CFTimeInterval?, timing: CAMediaTimingFunction?, all = Crowd(), isOwn = true, own: [String: Any] = [:] }
    /// What was set going in one, and in those within it: once all of that is over, or taken out again, its end is told.
    final class Crowd: @unchecked Sendable {
        var done: (() -> Void)?, within: Crowd?
        private var open = 1
        func lands() { open += 1 }
        /// One in which nothing moves tells its end in the next turn of the loop, and not while it is closed: measured.
        func leaves(closed: Bool = false) {
            open -= 1
            guard open == 0 else { return }
            if closed, done != nil { Frame.after(0) { self.ends() } } else { ends() }
        }
        private func ends() { let f = done; done = nil; f?(); within?.leaves() }
    }
    static var crowd: Crowd? { guard let c = stack.last?.all else { return nil }; c.lands(); return c }
    nonisolated(unsafe) private static var stack: [Open] = []
    private static let own = NSRecursiveLock()
    public class func lock() { own.lock() }
    public class func unlock() { own.unlock() }
    /// What is said outside of any holds until the end of the turn of the loop.
    private static func change(_ body: (inout Open) -> Void) { if stack.isEmpty { stack.append(Open(isOwn: false)); Frame.ask() }; body(&stack[stack.count - 1]) }
    private static var isOpen: Bool { stack.contains(where: \.isOwn) }
    static func turns() { if stack.first?.isOwn == false { stack.removeFirst().all.leaves(closed: true) } }
    public class func begin() { let one = Open(); if let c = crowd { one.all.within = c }; stack.append(one) }
    public class func commit() {
        guard stack.last?.isOwn == true else { return turns() }
        stack.removeLast().all.leaves(closed: true)
        if isLate, !isOpen { flush() }
    }
    /// Within one that is open it waits until that is closed. Who is to hear of what begins does so after this.
    public class func flush() { isLate = isOpen; if !isLate { turns(); Frame.now(hears: false) } }
    nonisolated(unsafe) private static var isLate = false
    public class func setDisableActions(_ on: Bool) { change { $0.still = on } }
    public class func disableActions() -> Bool { stack.last { $0.still != nil }?.still ?? false }
    public class func setAnimationDuration(_ d: CFTimeInterval) { change { $0.duration = d } }
    public class func animationDuration() -> CFTimeInterval { stack.last { $0.duration != nil }?.duration ?? 0.25 }
    public class func setAnimationTimingFunction(_ f: CAMediaTimingFunction?) { change { $0.timing = f } }
    public class func animationTimingFunction() -> CAMediaTimingFunction? { stack.last { $0.timing != nil }?.timing }
    public class func setCompletionBlock(_ done: (() -> Void)?) { change { $0.all.done = done } }
    public class func completionBlock() -> (() -> Void)? { stack.last?.all.done }
    /// The same by their names.
    public override class func value(forKey key: String) -> Any? {
        switch key {
        case kCATransactionAnimationDuration: return NSNumber(value: animationDuration())
        case kCATransactionDisableActions: return NSNumber(value: disableActions())
        case kCATransactionAnimationTimingFunction: return animationTimingFunction()
        case kCATransactionCompletionBlock: return completionBlock()
        default: return stack.last { $0.own[key] != nil }?.own[key]
        }
    }
    public class func setValue(_ v: Any?, forKey key: String) {
        switch key {
        case kCATransactionAnimationDuration: setAnimationDuration(number(v) ?? 0)
        case kCATransactionDisableActions: setDisableActions(number(v) ?? 0 != 0)
        case kCATransactionAnimationTimingFunction: setAnimationTimingFunction(v as? CAMediaTimingFunction)
        case kCATransactionCompletionBlock: setCompletionBlock(v as? () -> Void)
        default: change { $0.own[key] = v }
        }
    }
}

/// Beats 60 times a second on the run loop it is added to.
public final class CADisplayLink: NSObject, @unchecked Sendable {
    private var target: AnyObject?, selector: Selector, timer: Timer?
    public private(set) var timestamp: CFTimeInterval = 0, duration: CFTimeInterval = 1 / 60
    /// A screen shows a picture each 60th of a second. Who asks for fewer hears of every second one, or third.
    private var every: Double {
        let range = preferredFrameRateRange, wanted = preferredFramesPerSecond > 0 ? Double(preferredFramesPerSecond) : Double(range.preferred ?? range.maximum)
        return wanted > 0 ? max(1, (60 / wanted).rounded()) : 1
    }
    public var targetTimestamp: CFTimeInterval { timestamp + duration * every }
    public var isPaused = false, preferredFrameRateRange = CAFrameRateRange.default, preferredFramesPerSecond = 0
    public init(target: Any, selector: Selector) { (self.target, self.selector) = (target as AnyObject, selector) }
    public func add(to loop: RunLoop, forMode mode: RunLoop.Mode) {
        // It goes with the screen, whose pictures are at whole 60ths: one that comes late is told when it was due, and one that was missed is not made up for.
        let now = CACurrentMediaTime(), first = ((now * 60).rounded(.down) + 1) / 60
        let timer = self.timer ?? Timer(fire: Date(timeIntervalSinceNow: first - now), interval: duration, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self, let target = self.target, !self.isPaused else { return }
                let due = (CACurrentMediaTime() * 60 + 0.05).rounded(.down)
                guard due - (self.timestamp * 60).rounded() >= self.every else { return }
                self.timestamp = due / 60
                self.selector.send(to: target, self)
            }
        }
        self.timer = timer
        loop.add(timer, forMode: mode)
    }
    public func remove(from loop: RunLoop, forMode mode: RunLoop.Mode) { timer?.invalidate(); timer = nil }
    public func invalidate() { timer?.invalidate(); (timer, target) = (nil, nil) }
}

@MainActor @preconcurrency open class CAShapeLayer: CALayer, @unchecked Sendable {
    open var path: CGPath?, fillRule = CAShapeLayerFillRule.nonZero
    // It has the colours of the device and is no grey, as Apple's.
    open var fillColor: CGColor? = CGColor(colorSpace: CGColorSpaceCreateDeviceRGB(), components: [0, 0, 0, 1]) { didSet { if fillColor != oldValue { turned("fillColor", oldValue) } } }
    open var strokeColor: CGColor? { didSet { if strokeColor != oldValue { turned("strokeColor", oldValue) } } }
    open var strokeStart: CGFloat = 0 { didSet { if strokeStart != oldValue { turned("strokeStart", oldValue) } } }
    open var strokeEnd: CGFloat = 1 { didSet { if strokeEnd != oldValue { turned("strokeEnd", oldValue) } } }
    open var lineWidth: CGFloat = 1 { didSet { if lineWidth != oldValue { turned("lineWidth", oldValue) } } }
    override var movesAlone: Set<String> { super.movesAlone.union(["fillColor", "strokeColor", "strokeStart", "strokeEnd", "lineWidth", "miterLimit", "lineDashPhase"]) }
    override func shown(_ key: String) -> Any? {
        switch key {
        case "path": path
        case "fillColor": fillColor
        case "strokeColor": strokeColor
        case "strokeStart": strokeStart
        case "strokeEnd": strokeEnd
        case "lineWidth": lineWidth
        case "miterLimit": miterLimit
        case "lineDashPhase": lineDashPhase
        case "lineDashPattern": lineDashPattern
        default: super.shown(key)
        }
    }
    override func show(_ v: Any?, _ key: String) {
        func n(_ change: (CGFloat) -> Void) { if let d = number(v) { change(CGFloat(d)) } }
        switch key {
        case "path": path = v as! CGPath?
        case "fillColor": fillColor = v as! CGColor?
        case "strokeColor": strokeColor = v as! CGColor?
        case "strokeStart": n { strokeStart = $0 }
        case "strokeEnd": n { strokeEnd = $0 }
        case "lineWidth": n { lineWidth = $0 }
        case "miterLimit": n { miterLimit = $0 }
        case "lineDashPhase": n { lineDashPhase = $0 }
        case "lineDashPattern": lineDashPattern = (v as? [Any])?.compactMap { number($0).map { NSNumber(value: $0) } }
        default: super.show(v, key)
        }
    }
    override func take(from o: CALayer) {
        super.take(from: o)
        guard let o = o as? CAShapeLayer else { return }
        (path, fillColor, fillRule, strokeColor, strokeStart, strokeEnd, lineWidth) = (o.path, o.fillColor, o.fillRule, o.strokeColor, o.strokeStart, o.strokeEnd, o.lineWidth)
        (miterLimit, lineCap, lineJoin, lineDashPhase, lineDashPattern) = (o.miterLimit, o.lineCap, o.lineJoin, o.lineDashPhase, o.lineDashPattern)
    }
    open var miterLimit: CGFloat = 10, lineCap = CAShapeLayerLineCap.butt, lineJoin = CAShapeLayerLineJoin.miter, lineDashPhase: CGFloat = 0, lineDashPattern: [NSNumber]?
    open override func paint(into list: DisplayList, scale: CGFloat) { super.paint(into: list, scale: scale); paintShape(into: list) }
}
@_foreign public struct CAShapeLayerFillRule: NamedText, Hashable, Sendable { public let rawValue: String; public static let nonZero = Self(rawValue: "non-zero"), evenOdd = Self(rawValue: "even-odd") }
@_foreign public struct CAShapeLayerLineCap: NamedText, Hashable, Sendable { public let rawValue: String; public static let butt = Self(rawValue: "butt"), round = Self(rawValue: "round"), square = Self(rawValue: "square") }
@_foreign public struct CAShapeLayerLineJoin: NamedText, Hashable, Sendable { public let rawValue: String; public static let miter = Self(rawValue: "miter"), round = Self(rawValue: "round"), bevel = Self(rawValue: "bevel") }
@_foreign public struct CAGradientLayerType: NamedText, Hashable, Sendable { public let rawValue: String; public static let axial = Self(rawValue: "axial"), radial = Self(rawValue: "radial"), conic = Self(rawValue: "conic") }
@MainActor @preconcurrency open class CAGradientLayer: CALayer, @unchecked Sendable {
    open var colors: [Any]? { didSet { turned("colors", oldValue) } }
    open var locations: [NSNumber]? { didSet { if locations != oldValue { turned("locations", oldValue) } } }
    open var startPoint = CGPoint(x: 0.5, y: 0) { didSet { if startPoint != oldValue { turned("startPoint", oldValue) } } }
    open var endPoint = CGPoint(x: 0.5, y: 1) { didSet { if endPoint != oldValue { turned("endPoint", oldValue) } } }
    open var type = CAGradientLayerType.axial
    override var movesAlone: Set<String> { super.movesAlone.union(["colors", "locations", "startPoint", "endPoint"]) }
    override func shown(_ key: String) -> Any? {
        switch key {
        case "colors": colors
        case "locations": locations
        case "startPoint": startPoint
        case "endPoint": endPoint
        default: super.shown(key)
        }
    }
    override func show(_ v: Any?, _ key: String) {
        switch key {
        case "colors": colors = v as? [Any]
        case "locations": locations = (v as? [Any])?.compactMap { number($0).map { NSNumber(value: $0) } }
        case "startPoint": if let p = Parts(v).map({ $0.back($0.all) }) as? CGPoint { startPoint = p }
        case "endPoint": if let p = Parts(v).map({ $0.back($0.all) }) as? CGPoint { endPoint = p }
        default: super.show(v, key)
        }
    }
    override func take(from o: CALayer) {
        super.take(from: o)
        guard let o = o as? CAGradientLayer else { return }
        (colors, locations, startPoint, endPoint, type) = (o.colors, o.locations, o.startPoint, o.endPoint, o.type)
    }
    open override func paint(into list: DisplayList, scale: CGFloat) { super.paint(into: list, scale: scale); paintGradient(into: list, scale) }
}
