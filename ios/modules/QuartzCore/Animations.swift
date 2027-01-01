import CoreGraphics

@_foreign public struct CAMediaTimingFillMode: Hashable, Sendable { public let rawValue: String; public static let removed = Self(rawValue: "removed"), forwards = Self(rawValue: "forwards"), backwards = Self(rawValue: "backwards"), both = Self(rawValue: "both") }
@_foreign public struct CAMediaTimingFunctionName: Hashable, Sendable {
    public let rawValue: String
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
    open var beginTime: CFTimeInterval = 0, duration: CFTimeInterval = 0, speed: Float = 1, timeOffset: CFTimeInterval = 0, repeatCount: Float = 0, repeatDuration: CFTimeInterval = 0, autoreverses = false, fillMode = CAMediaTimingFillMode.removed
    public required override init() { super.init() }
    public func run(forKey event: String, object: Any, arguments: [AnyHashable: Any]?) { (object as? CALayer)?.add(self, forKey: event) }
    /// A layer keeps a copy, as it does on an iPhone.
    func copied() -> CAAnimation { let new = Self(); fill(new); return new }
    open func copy(with zone: NSZone?) -> Any { copied() }
    func fill(_ to: CAAnimation) {
        (to.timingFunction, to.delegate, to.isRemovedOnCompletion, to.preferredFrameRateRange) = (timingFunction, delegate, isRemovedOnCompletion, preferredFrameRateRange)
        (to.beginTime, to.duration, to.speed, to.timeOffset, to.repeatCount, to.repeatDuration, to.autoreverses, to.fillMode) = (beginTime, duration, speed, timeOffset, repeatCount, repeatDuration, autoreverses, fillMode)
    }
}
open class CAPropertyAnimation: CAAnimation, @unchecked Sendable {
    open var keyPath: String?, isAdditive = false, isCumulative = false
    public convenience init(keyPath: String?) { self.init(); self.keyPath = keyPath }
    override func fill(_ to: CAAnimation) { super.fill(to); let to = to as! CAPropertyAnimation; (to.keyPath, to.isAdditive, to.isCumulative) = (keyPath, isAdditive, isCumulative) }
}
open class CABasicAnimation: CAPropertyAnimation, @unchecked Sendable {
    open var fromValue: Any?, toValue: Any?, byValue: Any?
    override func fill(_ to: CAAnimation) { super.fill(to); let to = to as! CABasicAnimation; (to.fromValue, to.toValue, to.byValue) = (fromValue, toValue, byValue) }
}
open class CASpringAnimation: CABasicAnimation, @unchecked Sendable {
    open var mass: CGFloat = 1, stiffness: CGFloat = 100, damping: CGFloat = 10, initialVelocity: CGFloat = 0, allowsOverdamping = false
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
@_foreign public struct CAAnimationCalculationMode: Hashable, Sendable { public let rawValue: String; public static let linear = Self(rawValue: "linear"), discrete = Self(rawValue: "discrete"), paced = Self(rawValue: "paced"), cubic = Self(rawValue: "cubic"), cubicPaced = Self(rawValue: "cubicPaced") }
open class CAKeyframeAnimation: CAPropertyAnimation, @unchecked Sendable {
    open var values: [Any]?, keyTimes: [NSNumber]?, timingFunctions: [CAMediaTimingFunction]?, calculationMode = CAAnimationCalculationMode.linear, path: CGPath?, rotationMode: CAAnimationRotationMode?
    override func fill(_ to: CAAnimation) { super.fill(to); let to = to as! CAKeyframeAnimation; (to.values, to.keyTimes, to.timingFunctions, to.calculationMode, to.path, to.rotationMode) = (values, keyTimes, timingFunctions, calculationMode, path, rotationMode) }
}
open class CAAnimationGroup: CAAnimation, @unchecked Sendable {
    open var animations: [CAAnimation]?
    override func fill(_ to: CAAnimation) { super.fill(to); (to as! CAAnimationGroup).animations = animations?.map { $0.copied() } }
}
@_foreign public struct CATransitionType: RawRepresentable, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public static let fade = Self(rawValue: "fade"), moveIn = Self(rawValue: "moveIn"), push = Self(rawValue: "push"), reveal = Self(rawValue: "reveal") }
@_foreign public struct CATransitionSubtype: RawRepresentable, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public static let fromRight = Self(rawValue: "fromRight"), fromLeft = Self(rawValue: "fromLeft"), fromTop = Self(rawValue: "fromTop"), fromBottom = Self(rawValue: "fromBottom") }
public let kCATransition = "transition"
/// From what a layer showed to what it shows now.
open class CATransition: CAAnimation, @unchecked Sendable {
    open var type = CATransitionType.fade, subtype: CATransitionSubtype?, startProgress: Float = 0, endProgress: Float = 1
    /// What it showed, in the space of its superlayer.
    var before: DisplayList?
    override func fill(_ to: CAAnimation) { super.fill(to); let to = to as! CATransition; (to.type, to.subtype, to.startProgress, to.endProgress, to.before) = (type, subtype, startProgress, endProgress, before) }
}

public final class CATransaction: NSObject {
    private struct Open { var still: Bool?, duration: CFTimeInterval?, timing: CAMediaTimingFunction?, done: (() -> Void)?, wait = 0.0 }
    nonisolated(unsafe) private static var stack: [Open] = []
    private static func change(_ body: (inout Open) -> Void) { if stack.isEmpty { stack.append(Open()) }; body(&stack[stack.count - 1]) }
    public class func begin() { stack.append(Open()) }
    public class func commit() {
        guard let one = stack.popLast() else { return }
        if one.wait > 0 { waits(one.wait) }
        guard let done = one.done else { return }
        // Once all that was set going in it has come to its end.
        nonisolated(unsafe) let end = done
        if one.wait > 0 { Frame.after(one.wait) { end() } } else { done() }
    }
    static func waits(_ seconds: Double) { if !stack.isEmpty { stack[stack.count - 1].wait = max(stack[stack.count - 1].wait, seconds) } }
    public class func flush() { while !stack.isEmpty { commit() }; Frame.now() }
    public class func setDisableActions(_ on: Bool) { change { $0.still = on } }
    public class func disableActions() -> Bool { stack.last { $0.still != nil }?.still ?? false }
    public class func setAnimationDuration(_ d: CFTimeInterval) { change { $0.duration = d } }
    public class func animationDuration() -> CFTimeInterval { stack.last { $0.duration != nil }?.duration ?? 0.25 }
    public class func setAnimationTimingFunction(_ f: CAMediaTimingFunction?) { change { $0.timing = f } }
    public class func animationTimingFunction() -> CAMediaTimingFunction? { stack.last { $0.timing != nil }?.timing }
    public class func setCompletionBlock(_ done: (() -> Void)?) { change { $0.done = done } }
}

/// Beats 60 times a second on the run loop it is added to.
public final class CADisplayLink: NSObject, @unchecked Sendable {
    private var target: AnyObject?, selector: Selector, timer: Timer?
    public private(set) var timestamp: CFTimeInterval = 0, duration: CFTimeInterval = 1 / 60
    public var targetTimestamp: CFTimeInterval { timestamp + duration }
    public var isPaused = false, preferredFrameRateRange = CAFrameRateRange.default, preferredFramesPerSecond = 0
    public init(target: Any, selector: Selector) { (self.target, self.selector) = (target as AnyObject, selector) }
    public func add(to loop: RunLoop, forMode mode: RunLoop.Mode) {
        let timer = self.timer ?? Timer(timeInterval: duration, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self, let target = self.target, !self.isPaused else { return }
                self.timestamp = CACurrentMediaTime()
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
    open var fillColor: CGColor? = .black { didSet { if fillColor != oldValue { turned("fillColor", oldValue) } } }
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
@_foreign public struct CAShapeLayerFillRule: Hashable, Sendable { public let rawValue: String; public static let nonZero = Self(rawValue: "non-zero"), evenOdd = Self(rawValue: "even-odd") }
@_foreign public struct CAShapeLayerLineCap: Hashable, Sendable { public let rawValue: String; public static let butt = Self(rawValue: "butt"), round = Self(rawValue: "round"), square = Self(rawValue: "square") }
@_foreign public struct CAShapeLayerLineJoin: Hashable, Sendable { public let rawValue: String; public static let miter = Self(rawValue: "miter"), round = Self(rawValue: "round"), bevel = Self(rawValue: "bevel") }
@_foreign public struct CAGradientLayerType: Hashable, Sendable { public let rawValue: String; public static let axial = Self(rawValue: "axial"), radial = Self(rawValue: "radial"), conic = Self(rawValue: "conic") }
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
    open override func paint(into list: DisplayList, scale: CGFloat) { super.paint(into: list, scale: scale); paintGradient(into: list) }
}
