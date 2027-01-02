@_spi(Modules) import QuartzCore
import CoreGraphics
import Foundation
import os

/// A movement of the system's own: a spring, that for the most part comes to rest without swinging. Whoever draws asks how far it is.
@_spi(Modules) @MainActor public struct Swing {
    /// How fast it is, how fast it is pushed off, and when at the latest it is over.
    public let speed: Double, push: Double, lasts: Double
    /// Below 1 it goes a little too far first.
    let damping: Double
    public let from: CFTimeInterval
    /// So long nothing moves yet.
    private let late: Double
    private init(_ s: Double, push: Double = 0, lasts: Double, damping: Double = 1, late: Double = 0) { (speed, self.push, self.lasts, self.damping, self.late, from) = (s, push, lasts, damping, late, Frame.time) }
    /// The keyboard, and what goes along with it
    static var keys: Swing { Swing(23.559, lasts: Keyboard.long) }
    /// A sheet, and whatever covers the screen
    public static var sheet: Swing { Swing(18.257, lasts: 0.506) }
    /// One that is pushed off: by this part of its way in a second.
    static func sheet(push: Double) -> Swing { Swing(18.257, push: push, lasts: 0.506) }
    /// All that is there turns over as another screen comes. How long that takes isn't measured.
    static var turn: Swing { Swing(1, lasts: 0.75) }
    /// The layer that holds both shows from here on how the one turns into the other.
    func turns(_ l: CALayer, back: Bool) {
        let t = CATransition()
        (t.type, t.subtype, t.duration, t.timingFunction) = (.flip, back ? .fromLeft : .fromRight, lasts, CAMediaTimingFunction(name: .easeInEaseOut))
        l.add(t, forKey: kCATransition)
    }
    public static var question: Swing { Swing(23.08, lasts: 0.4) }
    /// Only the time that one takes which a finger led back towards what it grew out of, to the end or to where it was.
    static var falls: Swing { Swing(1, lasts: 0.75) }
    static var returns: Swing { Swing(1, lasts: 0.42) }
    /// One screen of a stack over the other.
    public static var page: Swing { Swing(20.944, push: 9, lasts: 0.45) }
    /// One that a finger lets go so many points from its place, and so fast. It goes a little past that, and is over once it is hardly away from it and hardly moves.
    static func page(way: Double, push: Double) -> Swing {
        let s = 20.944, k = 0.85, w = s * (1 - k * k).squareRoot(), late = 0.02
        var t = 1.0
        while t > 0.01 {
            let e = exp(-k * s * t), (c, n) = (cos(w * t), sin(w * t)), x = e * (c + (k * s - push) / w * n), v = e * (push * c + (s * s - k * s * push) / w * n)
            if abs(x * way) > 0.3 || abs(v * way) > 4 { break }
            t -= 0.005
        }
        return Swing(s, push: push, lasts: t + late, damping: k, late: late)
    }
    public static var toggle: Swing { Swing(20.944, lasts: 0.44) }
    /// What comes out of a point, and what goes back into it.
    public static var balloon: Swing { Swing(17.952, lasts: 0.5, damping: 0.8) }
    public static var burst: Swing { Swing(20, lasts: 0.19) }
    /// A menu has a way of its own, and only takes the time from here.
    static var menu: Swing { Swing(1, lasts: 0.46) }
    private var age: Double { Frame.time - from }
    /// How long ago it began.
    var time: Double { if isMoving { Frame.moves = true }; return age }
    public var isMoving: Bool { age < lasts }
    /// From 0 to 1; who asks before the end has to be asked again.
    public var part: CGFloat {
        guard isMoving else { return 1 }
        Frame.moves = true
        if damping < 1 { let w = speed * (1 - damping * damping).squareRoot(), t = max(0, age - late); return 1 - exp(-damping * speed * t) * (cos(w * t) + (damping * speed - push) / w * sin(w * t)) }
        return 1 - exp(-speed * age) * (1 + (speed - push) * age)
    }
    /// What starts and ends within it, slowly at both ends or evenly.
    public func part(from a: Double, to b: Double, even: Bool = false) -> CGFloat { let x = max(0, min(1, (age - a) / (b - a))); if isMoving { Frame.moves = true }; return even ? x : x * x * (3 - 2 * x) }
    /// A spring of another speed that begins so long after it.
    func part(after d: Double, _ speed: Double) -> CGFloat { if isMoving { Frame.moves = true }; let x = speed * max(0, age - d); return isMoving ? 1 - exp(-x) * (1 + x) : 1 }
    /// The same for a layer. What goes away stays there until it is taken out; what ends where the layer is has nothing to hold on to after its time.
    func move(_ l: CALayer, _ key: String, _ a: Any, _ b: Any, adds: Bool = false) {
        let s = CASpringAnimation(keyPath: key)
        (s.stiffness, s.damping, s.initialVelocity, s.duration) = (speed * speed, 2 * speed * damping, push, lasts)
        let rests = adds ? (b as? CGPoint) == .zero : (b as? CATransform3D).map { $0 == l.transform } ?? ((b as? Int) == 1)
        (s.fromValue, s.toValue, s.isAdditive, s.beginTime, s.fillMode) = (a, b, adds, from, rests ? .backwards : .both)
        l.add(s, forKey: "swing " + key)
    }
    /// What no screen shows is there a few pictures later: measured.
    func after(in v: UIView? = nil, _ f: @escaping () -> Void) { Frame.after(v?.layer.isShown == false ? 0.034 : lasts) { f() } }
    /// The same for what an app changes
    public func moves(_ f: @escaping () -> Void, _ done: @escaping () -> Void) { motion.run(f) { _ in done() } }
    var motion: Motion { speed == 1 ? Motion(lasts, 0, []) : Motion(lasts, 0, [], (speed * speed, 2 * speed * damping, push)) }
}

/// One screen that takes the place of another: the picture of the one that goes, and how far the new one is.
@_spi(Modules) @MainActor public struct PageTurn {
    /// A piece of a bar: its glass, and what lies on that.
    public struct Button { let at: CGRect, plate: DisplayList, sign: DisplayList; public init(at: CGRect, plate: DisplayList, sign: DisplayList) { (self.at, self.plate, self.sign) = (at, plate, sign) } }
    public typealias Buttons = [Button]
    /// What the upper screen grows out of: where that is, how round, and its picture from a corner of its own
    public struct Zoom { let room: CGRect, radius: CGFloat, source: DisplayList
        /// What of the large one is where the source is, if that isn't its upper part; and what lies over the other
        var part: CGRect?, dims: CGColor?, veil: (UIVisualEffect, UITraitCollection)?
        public init(room: CGRect, radius: CGFloat, source: DisplayList) { (self.room, self.radius, self.source) = (room, radius, source) } }
    public var page: DisplayList, buttons: Buttons, back: Bool
    public var zoom: Zoom? { didSet { if zoom != nil { isZoom = true } } }
    /// It grows out of something, or goes back into that, which may be looked for only as it is drawn.
    public var isZoom = false
    /// The page had a large title.
    var wasLarge = false
    let swing = Swing.page
    /// Where a finger does it
    public let pull: PagePull?
    public init(page: DisplayList, buttons: Buttons, back: Bool, pull: PagePull? = nil) { (self.page, self.buttons, self.back, self.pull) = (page, buttons, back, pull) }
    public var isMoving: Bool { pull?.isMoving ?? (Frame.time - swing.from < time) }
    private var time: Double { isZoom ? back ? Flight.back : Flight.there : swing.lasts }
    /// Calls it once all is where it belongs; one with a finger says so itself.
    func after(in v: UIView? = nil, _ f: @escaping () -> Void) { if pull == nil { Frame.after(v?.layer.isShown == false ? 0.034 : time) { f() } } }
    /// How much of what changes with the screens has changed: with a finger that begins as it lets go, and if it comes back nothing does.
    private func changed(after d: Double) -> CGFloat { pull?.part(after: d) ?? swing.part(after: d, PagePull.buttons) }
    /// For a test that measures how long it takes
    public func marks() {
        guard pull == nil else { return }
        let one = NSObject()
        _Signposts.own(.begin, "NavigationTransition", one)
        after { _Signposts.own(.end, "NavigationTransition", one) }
    }
    /// The upper one comes from the right, or from the left where one reads from the other side, and has the corners of the screen; the other is pushed
    /// a third of the way, and into the dark.
    public func look(into list: DisplayList, _ whole: CGRect, ground: CGColor, scale: CGFloat, turned: Bool, buttons now: Buttons, _ page: () -> Void) {
        func snap(_ v: CGFloat) -> CGFloat { (v * scale).rounded() / scale }
        if let zoom { grows(into: list, whole, ground: ground, zoom, page); return changes(into: list, now) }
        let part = pull?.part ?? swing.part, far = back ? part : 1 - part, wide = whole.width, way: CGFloat = turned ? -1 : 1, x = snap(whole.minX + way * wide * far), room = CGRect(x: x, y: whole.minY, width: wide, height: whole.height)
        list.save()
        list.transform(CGAffineTransform(translationX: snap(-0.3 * way * wide * (1 - far)), y: 0))
        if back { page() } else { list.append(self.page) }
        list.restore()
        let seen = far < 0 ? wide : wide * far + 62
        list.fill(.rect(CGRect(x: turned ? whole.maxX - seen : whole.minX, y: whole.minY, width: seen, height: whole.height)), .color(CGColor(gray: 0, alpha: 0.1 * (1 - far))))
        let edge = Outline.rounded(room, 62)
        list.shadow(edge, .zero, sigma: 12, CGColor(gray: 0, alpha: 0.04), hollow: true)
        list.save()
        list.clip(edge)
        list.fill(.rect(room), .color(ground))
        list.transform(CGAffineTransform(translationX: x - whole.minX, y: 0))
        if back { list.append(self.page) } else { page() }
        list.restore()
        changes(into: list, now)
    }
    private func changes(into list: DisplayList, _ now: Buttons) {
        // Their buttons stay where they are, and become those of the other: glass that comes or goes is a little larger, and what lies on it is blurred.
        func faint(_ share: CGFloat, _ b: Button) {
            guard share > 0 else { return }
            guard share < 1 else { list.append(b.plate); return list.append(b.sign) }
            let more = 1 + 0.15 * (1 - share)
            list.save()
            list.transform(CGAffineTransform(translationX: b.at.midX * (1 - more), y: b.at.midY * (1 - more)).scaledBy(x: more, y: more))
            for (one, blur) in [(b.plate, 0), (b.sign, 4 * (1 - share))] { list.layer(opacity: share, filters: blur > 0 ? [.blur(blur)] : []); list.append(one); list.restore() }
            list.restore()
        }
        for b in buttons where !now.contains(where: { $0.at == b.at }) { faint(1 - changed(after: 0.05), b) }
        for b in now {
            guard let was = buttons.first(where: { $0.at == b.at }) else { faint(changed(after: 0.107), b); continue }
            // One in the place of another is there once the finger has let go, and not at all if the screen comes back.
            faint(1, pull.map { $0.goes != true } == true ? was : b)
        }
    }
}

/// What UIView.animate has said of the changes that are made in it: every layer that is asked to change takes its animation from here.
@MainActor final class Motion {
    static var now: Motion?
    let duration: Double, delay: Double, options: UIView.AnimationOptions
    /// How it swings, if it is a spring: a mass of 1 with these.
    let spring: (stiffness: Double, damping: Double, push: Double)?
    /// An animator, which says itself how far all is
    let meter: Meter?
    /// The same across and down, where the two go by themselves
    var axes: (Meter, Meter)?
    /// Steps that become one movement once all of them are said
    let steps: Steps?
    /// How often it goes, and whether back too, where a part of the changes says so for itself
    var repeats: (Float, Bool)?
    fileprivate(set) var tally: Tally?
    /// One that is said within another lasts as long as that one and goes as that one does, if it doesn't ask for its own.
    init(_ d: Double, _ delay: Double, _ o: UIView.AnimationOptions, _ s: (Double, Double, Double)? = nil, meter m: Meter? = nil, steps: Steps? = nil) {
        let out = UIView.areAnimationsEnabled ? Self.now : nil
        duration = out.map { o.contains(.overrideInheritedDuration) ? d : $0.duration } ?? d
        meter = m ?? (o.contains(.overrideInheritedDuration) ? nil : out?.meter)
        let same = out != nil && !o.contains(.overrideInheritedCurve)
        spring = s ?? (same ? out!.spring : o.rawValue >> 16 & 7 == 7 ? Self.seventh(duration) : nil)
        options = same ? o.subtracting(.curveLinear).union(out!.options.intersection(.curveLinear)) : o
        (self.delay, self.steps) = (delay, steps)
    }

    /// The curve without a name is a spring that doesn't swing, of whose way a thousandth is left at the end: measured.
    static func seventh(_ d: Double) -> (Double, Double, Double) { let w = 9.2335 / max(d, 0.001); return (w * w, 2 * w, 0) }
    private static let keys: Set<String> = ["position", "bounds", "opacity", "transform", "backgroundColor", "cornerRadius", "borderWidth", "borderColor", "shadowOpacity", "shadowRadius", "shadowOffset", "shadowColor", "contentsRect", "zPosition", "anchorPoint", "sublayerTransform",
                                            "path", "strokeEnd", "strokeStart", "fillColor", "strokeColor", "lineWidth", "colors", "locations", "startPoint", "endPoint"]
    static func curve(_ o: UIView.AnimationOptions) -> CAMediaTimingFunction { CAMediaTimingFunction(name: [.easeInEaseOut, .easeIn, .easeOut, .linear][Int(o.rawValue >> 16 & 3)]) }
    /// What two animations can move at the same time.
    private static let sums: Set<String> = ["position", "bounds", "transform", "cornerRadius"]
    func action(_ key: String, on layer: CALayer) -> CAAnimation? {
        guard Self.keys.contains(key) else { return nil }
        let a: CABasicAnimation
        if steps?.isIn == true || meter != nil {
            a = CABasicAnimation(keyPath: key)
            (a.duration, a.fillMode, a.meter, a.reach) = (lasts, .both, meter, reach)
            if let steps { a.taken = { [weak steps] in steps?.add($0, $1 as! CABasicAnimation) } } else { a.isAdditive = Self.sums.contains(key) }
            if key == "position" { a.axes = axes }
            return a
        }
        if let spring {
            let s = CASpringAnimation(keyPath: key)
            (s.stiffness, s.damping, s.initialVelocity) = (spring.stiffness, spring.damping, spring.push)
            s.timingFunction = CAMediaTimingFunction(name: .linear)
            a = s
        } else {
            a = CABasicAnimation(keyPath: key)
            a.timingFunction = Self.curve(options)
        }
        (a.duration, a.fillMode, a.isAdditive, a.reach, a.jumps) = (lasts, .both, Self.sums.contains(key), reach, !options.contains(.beginFromCurrentState))
        if delay > 0 { a.beginTime = layer.convertTime(Frame.time, from: nil) + delay }
        goesAgain(a)
        a.tally = tally
        return a
    }
    /// There is no movement that takes no time.
    private var lasts: Double { max(duration, 0.001) }
    /// Without a word for it a finger doesn't get at what is in a view that moves. Springs never ask.
    private var reach: CAAnimation.Reach { held ?? (spring != nil || options.contains(.allowUserInteraction) ? .going : .alone) }
    /// What an animator says of that
    var held: CAAnimation.Reach?
    private func goesAgain(_ a: CAAnimation) {
        if let repeats { (a.repeatCount, a.autoreverses) = repeats } else if options.contains(.repeat) { a.repeatCount = .greatestFiniteMagnitude; a.autoreverses = options.contains(.autoreverse) }
    }
    /// Whether all that is due is done whenever it is another who moves things, or nobody
    private(set) var flushes = false
    static func flush() { for w in UIWindow.seen { w.layoutIfNeeded() } }
    func run(_ body: () -> Void, _ done: ((Bool) -> Void)?) {
        let was = Self.now
        flushes = options.contains(.flushUpdates) || was?.flushes == true
        if flushes { Self.flush() }
        Self.now = self
        tally = done.map { Tally($0) }
        body()
        if flushes { Self.flush() }
        Self.now = was
        steps?.go { l, a in
            (a.duration, a.fillMode, a.meter, a.tally, a.reach) = (lasts, .both, meter, tally, reach)
            if meter == nil { a.timingFunction = Self.curve(options); if delay > 0 { a.beginTime = l.convertTime(Frame.time, from: nil) + delay }; goesAgain(a) }
        }
        // Where nothing moves, the end is here already.
        if let done, tally?.isUsed != true { DispatchQueue.main.async { done(true) } }
    }
    /// A spring by how much it swings of which a thousandth is left after a time, looked for as UIKit does it: from 5 a second, in twelve steps.
    static func spring(_ d: Double, _ ratio: Double, _ push: Double) -> (Double, Double, Double) {
        let z = max(0.001, ratio)
        func over(_ w: Double) -> Double { z < 1 ? 0.001 - abs((z * w - push) / (w * (1 - z * z).squareRoot())) * exp(-z * w * d) : exp(-w * d) * ((w - push) * d + 1) - 0.001 }
        var w = 5 / d
        for _ in 0..<12 { let h = 1e-6 * w, slope = (over(w + h) - over(w - h)) / (2 * h); if slope == 0 || !slope.isFinite { break }; w -= over(w) / slope }
        guard w.isFinite, w > 0 else { return (100, 10, push) }
        return (w * w, 2 * min(z, 1) * w, push)
    }
}
/// Movements that are said step by step. Each of them lasts a part of the whole, and what moves in several goes from one to the next.
@MainActor final class Steps {
    private var all: [(layer: CALayer, key: String, from: Any, to: Any, begins: Double, ends: Double)] = []
    private let way: CAAnimationCalculationMode
    /// The part of the time that is spoken of. What is changed outside of all of them goes through the whole of it.
    var begins = 0.0, ends = 1.0, isIn = false
    init(_ w: CAAnimationCalculationMode) { way = w }
    func add(_ l: CALayer, _ a: CABasicAnimation) { if let key = a.keyPath, let from = a.fromValue, let to = l.look(key) { all.append((l, key, from, to, begins, ends)) } }
    func go(_ with: (CALayer, CAKeyframeAnimation) -> Void) {
        while let one = all.first {
            let own = all.filter { $0.layer === one.layer && $0.key == one.key }.enumerated().sorted { ($0.element.begins, $0.offset) < ($1.element.begins, $1.offset) }.map(\.element)
            all.removeAll { $0.layer === one.layer && $0.key == one.key }
            // Nothing is said of the time before the first and after the last.
            var times = [own[0].begins], values = [own[0].from]
            for s in own { if s.begins > times.last! { times.append(s.begins); values.append(values.last!) }; times.append(max(s.ends, times.last!)); values.append(s.to) }
            let a = CAKeyframeAnimation(keyPath: one.key)
            (a.values, a.keyTimes, a.calculationMode) = (values, times.map { NSNumber(value: $0) }, way)
            with(one.layer, a)
            one.layer.add(a, forKey: one.key)
        }
    }
}
extension UIView {
    public class func animate(withDuration d: TimeInterval, delay: TimeInterval = 0, options: AnimationOptions = [], animations: @escaping () -> Void, completion: ((Bool) -> Void)? = nil) { Motion(d, delay, options).run(animations, completion) }
    public class func animate(withDuration d: TimeInterval, animations: @escaping () -> Void) { Motion(d, 0, []).run(animations, nil) }
    public class func animate(withDuration d: TimeInterval, delay: TimeInterval, usingSpringWithDamping z: CGFloat, initialSpringVelocity v: CGFloat, options: AnimationOptions = [], animations: @escaping () -> Void, completion: ((Bool) -> Void)? = nil) {
        Motion(d, delay, options, d > 0 ? Motion.spring(d, z, v) : nil).run(animations, completion)
    }
    public class func animate(springDuration d: TimeInterval = 0.5, bounce: CGFloat = 0, initialSpringVelocity v: CGFloat = 0, delay: TimeInterval = 0, options: AnimationOptions = [], animations: () -> Void, completion: ((Bool) -> Void)? = nil) {
        let w = 2 * .pi / max(d, 1e-4), z = bounce >= 0 ? 1 - bounce : 1 / (1 + bounce), s = (w * w, 2 * z * w, Double(v)), a = CASpringAnimation()
        (a.stiffness, a.damping, a.initialVelocity) = (s.0, s.1, s.2)
        Motion(a.settlingDuration, delay, options, s).run(animations, completion)
    }
    public class func transition(with view: UIView, duration d: TimeInterval, options: AnimationOptions = [], animations: (() -> Void)?, completion: ((Bool) -> Void)? = nil) {
        let kind = options.rawValue >> 20 & 7
        guard d > 0, areAnimationsEnabled else { performWithoutAnimation(animations ?? {}); if let completion { DispatchQueue.main.async { completion(true) } }; return }
        guard view.window != nil, kind != 0 else { return Motion(d, 0, options).run(animations ?? {}, completion) }
        let t = CATransition()
        // 1 and 2 go around an axis from above to below, 6 and 7 around one that lies.
        if let way = [1: CATransitionSubtype.fromLeft, 2: .fromRight, 6: .fromTop, 7: .fromBottom][kind] { (t.type, t.subtype) = (.flip, way) } else if kind != 5 { t.type = kind == 3 ? .curl : .uncurl }
        (t.duration, t.timingFunction, t.tally) = (d, Motion.curve(options), completion.map { Tally($0) })
        view.layer.add(t, forKey: kCATransition)
        // What is changed in it is there at once, under the picture of what was.
        if options.contains(.allowAnimatedContent) { Motion(d, 0, options).run(animations ?? {}, nil) } else { performWithoutAnimation(animations ?? {}) }
    }
    public class func transition(from: UIView, to: UIView, duration d: TimeInterval, options: AnimationOptions = [], completion: ((Bool) -> Void)? = nil) {
        guard let room = from.superview else { completion?(true); return }
        transition(with: room, duration: d, options: options, animations: {
            if options.contains(.showHideTransitionViews) { (from.isHidden, to.isHidden) = (true, false) } else { room.insertSubview(to, aboveSubview: from); from.removeFromSuperview() }
        }, completion: completion)
    }
    public class var inheritedAnimationDuration: TimeInterval { Motion.now?.duration ?? 0 }

    // MARK: Step by step
    @_foreign public nonisolated struct KeyframeAnimationOptions: OptionSet, Sendable {
        public let rawValue: UInt
        public init(rawValue: UInt) { self.rawValue = rawValue }
        public static let layoutSubviews = Self(rawValue: 1), allowUserInteraction = Self(rawValue: 2), beginFromCurrentState = Self(rawValue: 4), `repeat` = Self(rawValue: 8), autoreverse = Self(rawValue: 16)
        public static let overrideInheritedDuration = Self(rawValue: 32), overrideInheritedOptions = Self(rawValue: 512)
        public static let calculationModeLinear = Self([]), calculationModeDiscrete = Self(rawValue: 1 << 10), calculationModePaced = Self(rawValue: 2 << 10), calculationModeCubic = Self(rawValue: 3 << 10), calculationModeCubicPaced = Self(rawValue: 4 << 10)
    }
    public class func animateKeyframes(withDuration d: TimeInterval, delay: TimeInterval, options o: KeyframeAnimationOptions = [], animations: @escaping () -> Void, completion: ((Bool) -> Void)? = nil) {
        // As they all have their times, none is paced: measured.
        let way = [CAAnimationCalculationMode.linear, .discrete, .linear, .cubic, .cubic][min(4, Int(o.rawValue >> 10 & 7))]
        Motion(d, delay, AnimationOptions(rawValue: o.rawValue & ~(7 << 10)), steps: Steps(way)).run(animations, completion)
    }
    public class func addKeyframe(withRelativeStartTime a: Double, relativeDuration d: Double, animations: @escaping () -> Void) {
        guard let s = Motion.now?.steps else { return animations() }
        let was = (s.begins, s.ends, s.isIn)
        (s.begins, s.ends, s.isIn) = (max(0, min(1, a)), max(0, min(1, a + d)), true)
        animations()
        (s.begins, s.ends, s.isIn) = was
    }
    /// What is changed in it goes so often, whatever the rest does.
    public class func modifyAnimations(withRepeatCount n: CGFloat, autoreverses: Bool, animations: () -> Void) {
        let m = Motion.now, was = m?.repeats
        m?.repeats = (Float(n), autoreverses)
        animations()
        m?.repeats = was
    }
    @_foreign public nonisolated enum SystemAnimation: Int, Sendable { case delete }
    /// Views that go away as what is deleted does.
    public class func perform(_ a: SystemAnimation, on views: [UIView], options: AnimationOptions = [], animations: (() -> Void)? = nil, completion: ((Bool) -> Void)? = nil) {
        animate(withDuration: 0.25, delay: 0, options: options, animations: { for v in views { v.alpha = 0; v.transform = v.transform.scaledBy(x: 0.25, y: 0.25) }; animations?() }) { f in views.forEach { $0.removeFromSuperview() }; completion?(f) }
    }

    /// The only one of them that can be waited for: measured.
    @discardableResult public class func animateKeyframes(withDuration d: TimeInterval, delay: TimeInterval, options: KeyframeAnimationOptions = [], animations: @escaping () -> Void) async -> Bool { await withCheckedContinuation { c in animateKeyframes(withDuration: d, delay: delay, options: options, animations: animations) { c.resume(returning: $0) } } }

    // MARK: As it was done before there were closures
    /// Whom such a block tells of its beginning and its end
    private final class Block {
        let id: String?, context: UnsafeMutableRawPointer?
        var to: AnyObject?, goes: Selector?, over: Selector?, tally: Tally!
        init(_ i: String?, _ c: UnsafeMutableRawPointer?) {
            (id, context) = (i, c)
            tally = Tally { [self] in ends($0) }
            tally.begins = { [self] in if let to, let goes { goes.send(to: to, id, context) } }
        }
        func ends(_ whole: Bool) { if let to, let over { if let f = _message3(to, over.name) { _ = f(to, id, NSNumber(value: whole), context) } else { over.send(to: to) } }; to = nil }
    }
    private static var older: [(Motion?, (Double, Double, AnimationOptions, Float, Bool), Block)] = []
    private static var said: (duration: Double, delay: Double, options: AnimationOptions, count: Float, back: Bool) = (0.2, 0, [], 0, false)
    /// None of them is in the one before: it lasts as long as it says.
    private class func say(_ f: () -> Void) { f(); Motion.now = older.last?.0; let m = Motion(said.duration, said.delay, said.options); m.repeats = said.count > 0 || said.back ? (said.count, said.back) : nil; m.tally = older.last?.2.tally; Motion.now = m }
    public class func beginAnimations(_ id: String?, context: UnsafeMutableRawPointer?) { older.append((Motion.now, said, Block(id, context))); said = (0.2, 0, [], 0, false); say {} }
    /// Where nothing moves its end is told of at once, and no beginning: measured.
    public class func commitAnimations() { guard let (m, s, b) = older.popLast() else { return }; (Motion.now, said) = (m, s); if !b.tally.isUsed { b.ends(true) } }
    /// It is kept for as long as that goes on.
    public class func setAnimationDelegate(_ d: Any?) { older.last?.2.to = d as AnyObject? }
    public class func setAnimationWillStart(_ s: Selector?) { older.last?.2.goes = s }
    public class func setAnimationDidStop(_ s: Selector?) { older.last?.2.over = s }
    public class func setAnimationBeginsFromCurrentState(_ b: Bool) { if !older.isEmpty { say { if b { said.options.insert(.beginFromCurrentState) } else { said.options.remove(.beginFromCurrentState) } } } }
    public class func setAnimationStart(_ d: Date) { setAnimationDelay(max(0, d.timeIntervalSinceNow)) }
    public class func setAnimationDuration(_ d: TimeInterval) { if !older.isEmpty { say { said.duration = d } } }
    public class func setAnimationDelay(_ d: TimeInterval) { if !older.isEmpty { say { said.delay = d } } }
    public class func setAnimationCurve(_ c: AnimationCurve) { if !older.isEmpty { say { said.options = said.options.intersection(.beginFromCurrentState).union(AnimationOptions(rawValue: UInt(c.rawValue) << 16)) } } }
    public class func setAnimationRepeatCount(_ n: Float) { if !older.isEmpty { say { said.count = n } } }
    @_foreign public nonisolated enum AnimationTransition: Int, Sendable { case none, flipFromLeft, flipFromRight, curlUp, curlDown }
    public class func setAnimationTransition(_ k: AnimationTransition, for v: UIView, cache: Bool) {
        guard k != .none, !older.isEmpty, areAnimationsEnabled else { return }
        let t = CATransition()
        (t.type, t.subtype) = [(.flip, .fromLeft), (.flip, .fromRight), (.curl, nil), (.uncurl, nil)][k.rawValue - 1]
        (t.duration, t.timingFunction, t.tally) = (said.duration, Motion.curve(said.options), older.last?.2.tally)
        v.layer.add(t, forKey: kCATransition)
    }
    public class func setAnimationRepeatAutoreverses(_ b: Bool) { if !older.isEmpty { say { said.back = b } } }
}
/// The same for a movement that somebody else says: how far it is after so many seconds.
@_spi(Modules) extension UIView {
    private final class Told: Meter, @unchecked Sendable {
        let since = Frame.time, lasts: Double, by: (Double) -> Double
        init(_ l: Double, _ f: @escaping (Double) -> Double) { (lasts, by) = (l, f) }
        override var part: Double { isMoving ? by(Frame.time - since) : 1 }
        override var isMoving: Bool { Frame.time - since < lasts }
    }
    public class func moves(_ lasts: Double, by part: @escaping (Double) -> Double, _ changes: () -> Void, _ done: (() -> Void)?) {
        guard areAnimationsEnabled, lasts > 0 else { changes(); if let done { DispatchQueue.main.async { done() } }; return }
        let m = Motion(lasts, 0, [], meter: Told(lasts, part))
        m.held = .going
        m.run(changes, nil)
        if let done, lasts.isFinite { Frame.after(lasts) { done() } }
        Frame.ask()
    }
}
