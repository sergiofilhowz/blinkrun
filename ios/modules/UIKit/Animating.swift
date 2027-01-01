@_spi(Modules) import QuartzCore
import CoreGraphics

/// A movement of the system's own: a spring, that for the most part comes to rest without swinging. Whoever draws asks how far it is.
@_spi(Modules) @MainActor public struct Swing {
    /// How fast it is, how fast it is pushed off, and when at the latest it is over.
    public let speed: Double, push: Double, lasts: Double
    /// Below 1 it goes a little too far first.
    let damping: Double
    public let from: CFTimeInterval
    private init(_ s: Double, push: Double = 0, lasts: Double, damping: Double = 1) { (speed, self.push, self.lasts, self.damping, from) = (s, push, lasts, damping, Frame.time) }
    /// A sheet, whatever covers the screen, and the keyboard.
    public static var sheet: Swing { Swing(18.257, lasts: 0.506) }
    /// One that is pushed off: by this part of its way in a second.
    static func sheet(push: Double) -> Swing { Swing(18.257, push: push, lasts: 0.506) }
    public static var question: Swing { Swing(23.08, lasts: 0.4) }
    /// One screen of a stack over the other.
    public static var page: Swing { Swing(20.944, push: 9, lasts: 0.45) }
    /// One that a finger lets go, going on by this part of its way in a second. It goes a little past its place.
    static func page(push: Double) -> Swing { Swing(20.944, push: push, lasts: 0.45, damping: 0.85) }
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
        if damping < 1 { let w = speed * (1 - damping * damping).squareRoot(); return 1 - exp(-damping * speed * age) * (cos(w * age) + (damping * speed - push) / w * sin(w * age)) }
        return 1 - exp(-speed * age) * (1 + (speed - push) * age)
    }
    /// What starts and ends within it, slowly at both ends or evenly.
    public func part(from a: Double, to b: Double, even: Bool = false) -> CGFloat { let x = max(0, min(1, (age - a) / (b - a))); if isMoving { Frame.moves = true }; return even ? x : x * x * (3 - 2 * x) }
    /// A spring of another speed that begins so long after it.
    func part(after d: Double, _ speed: Double) -> CGFloat { if isMoving { Frame.moves = true }; let x = speed * max(0, age - d); return isMoving ? 1 - exp(-x) * (1 + x) : 1 }
    /// The same for a layer.
    func move(_ l: CALayer, _ key: String, _ a: Any, _ b: Any, adds: Bool = false) {
        let s = CASpringAnimation(keyPath: key)
        (s.stiffness, s.damping, s.initialVelocity, s.duration) = (speed * speed, 2 * speed * damping, push, lasts)
        (s.fromValue, s.toValue, s.isAdditive, s.beginTime, s.fillMode) = (a, b, adds, from, .both)
        l.add(s, forKey: "swing " + key)
    }
    func after(_ f: @escaping () -> Void) { Frame.after(lasts) { f() } }
}

/// One screen that takes the place of another: the picture of the one that goes, and how far the new one is.
@_spi(Modules) @MainActor public struct PageTurn {
    /// A piece of a bar: its glass, and what lies on that.
    public struct Button { let at: CGRect, plate: DisplayList, sign: DisplayList; public init(at: CGRect, plate: DisplayList, sign: DisplayList) { (self.at, self.plate, self.sign) = (at, plate, sign) } }
    public typealias Buttons = [Button]
    public let page: DisplayList, buttons: Buttons, back: Bool
    private let swing = Swing.page
    /// Where a finger does it
    public let pull: PagePull?
    public init(page: DisplayList, buttons: Buttons, back: Bool, pull: PagePull? = nil) { (self.page, self.buttons, self.back, self.pull) = (page, buttons, back, pull) }
    public var isMoving: Bool { pull?.isMoving ?? swing.isMoving }
    /// Calls it once all is where it belongs; one with a finger says so itself.
    func after(_ f: @escaping () -> Void) { if pull == nil { swing.after(f) } }
    static let lasts = Swing.page.lasts
    /// How much of what changes with the screens has changed: with a finger that begins as it lets go, and if it comes back nothing does.
    private func changed(after d: Double) -> CGFloat { pull?.part(after: d) ?? swing.part(after: d, PagePull.buttons) }
    /// The upper one comes from the right and has the corners of the screen; the other is pushed a third of the way, and into the dark.
    public func look(into list: DisplayList, _ whole: CGRect, ground: CGColor, scale: CGFloat, buttons now: Buttons, _ page: () -> Void) {
        func snap(_ v: CGFloat) -> CGFloat { (v * scale).rounded() / scale }
        let part = pull?.part ?? swing.part, far = back ? part : 1 - part, wide = whole.width, x = snap(whole.minX + wide * far), room = CGRect(x: x, y: whole.minY, width: wide, height: whole.height)
        list.save()
        list.transform(CGAffineTransform(translationX: snap(-0.3 * wide * (1 - far)), y: 0))
        if back { page() } else { list.append(self.page) }
        list.restore()
        list.fill(.rect(CGRect(x: whole.minX, y: whole.minY, width: far < 0 ? wide : x + 62 - whole.minX, height: whole.height)), .color(CGColor(gray: 0, alpha: 0.1 * (1 - far))))
        let edge = Outline.rounded(room, 62)
        list.shadow(edge, .zero, sigma: 12, CGColor(gray: 0, alpha: 0.04), hollow: true)
        list.save()
        list.clip(edge)
        list.fill(.rect(room), .color(ground))
        list.transform(CGAffineTransform(translationX: x - whole.minX, y: 0))
        if back { list.append(self.page) } else { page() }
        list.restore()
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
        for b in now { faint(buttons.contains { $0.at == b.at } ? 1 : changed(after: 0.107), b) }
    }
}

/// What UIView.animate has said of the changes that are made in it: every layer that is asked to change takes its animation from here.
@MainActor final class Motion {
    static var now: Motion?
    let duration: Double, delay: Double, options: UIView.AnimationOptions
    /// How it swings, if it is a spring: a mass of 1 with these.
    let spring: (stiffness: Double, damping: Double, push: Double)?
    private var used = false
    init(_ d: Double, _ delay: Double, _ o: UIView.AnimationOptions, _ s: (Double, Double, Double)? = nil) { (duration, self.delay, options, spring) = (d, delay, o, s) }

    private static let keys: Set<String> = ["position", "bounds", "opacity", "transform", "backgroundColor", "cornerRadius", "borderWidth", "borderColor", "shadowOpacity", "shadowRadius", "shadowOffset", "shadowColor", "contentsRect", "zPosition", "anchorPoint", "sublayerTransform",
                                            "path", "strokeEnd", "strokeStart", "fillColor", "strokeColor", "lineWidth", "colors", "locations", "startPoint", "endPoint"]
    static func curve(_ o: UIView.AnimationOptions) -> CAMediaTimingFunction { CAMediaTimingFunction(name: [.easeInEaseOut, .easeIn, .easeOut, .linear][Int(o.rawValue >> 16 & 3)]) }
    /// What two animations can move at the same time.
    private static let sums: Set<String> = ["position", "bounds", "transform", "cornerRadius"]
    func action(_ key: String) -> CAAnimation? {
        guard duration > 0 || delay > 0, Self.keys.contains(key) else { return nil }
        used = true
        let a: CABasicAnimation
        if let spring {
            let s = CASpringAnimation(keyPath: key)
            (s.stiffness, s.damping, s.initialVelocity) = (spring.stiffness, spring.damping, spring.push)
            a = s
        } else {
            a = CABasicAnimation(keyPath: key)
            a.timingFunction = Self.curve(options)
        }
        (a.duration, a.fillMode, a.isAdditive) = (max(duration, 1e-4), .both, Self.sums.contains(key))
        if delay > 0 { a.beginTime = CACurrentMediaTime() + delay }
        if options.contains(.repeat) { a.repeatCount = .greatestFiniteMagnitude; a.autoreverses = options.contains(.autoreverse) }
        return a
    }
    func run(_ body: () -> Void, _ done: ((Bool) -> Void)?) {
        let was = Self.now
        Self.now = self
        body()
        Self.now = was
        guard let done else { return }
        // Where nothing moves, the end is here already.
        if !used || !UIView.areAnimationsEnabled { return DispatchQueue.main.async { done(true) } }
        if !options.contains(.repeat) { Frame.after(duration + delay) { done(true) } }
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
extension UIView {
    public class func animate(withDuration d: TimeInterval, delay: TimeInterval = 0, options: AnimationOptions = [], animations: @escaping () -> Void, completion: ((Bool) -> Void)? = nil) { Motion(d, delay, options).run(animations, completion) }
    public class func animate(withDuration d: TimeInterval, animations: @escaping () -> Void) { Motion(d, 0, []).run(animations, nil) }
    public class func animate(withDuration d: TimeInterval, delay: TimeInterval, usingSpringWithDamping z: CGFloat, initialSpringVelocity v: CGFloat, options: AnimationOptions = [], animations: @escaping () -> Void, completion: ((Bool) -> Void)? = nil) {
        Motion(d, delay, options, d > 0 ? Motion.spring(d, z, v) : nil).run(animations, completion)
    }
    public class func animate(springDuration d: TimeInterval = 0.5, bounce: CGFloat = 0, initialSpringVelocity v: CGFloat = 0, delay: TimeInterval = 0, options: AnimationOptions = [], animations: @escaping () -> Void, completion: ((Bool) -> Void)? = nil) {
        let w = 2 * .pi / max(d, 1e-4), z = bounce >= 0 ? 1 - bounce : 1 / (1 + bounce), s = (w * w, 2 * z * w, Double(v)), a = CASpringAnimation()
        (a.stiffness, a.damping, a.initialVelocity) = (s.0, s.1, s.2)
        Motion(a.settlingDuration, delay, options, s).run(animations, completion)
    }
    public class func transition(with view: UIView, duration d: TimeInterval, options: AnimationOptions = [], animations: (() -> Void)?, completion: ((Bool) -> Void)? = nil) {
        let kind = options.rawValue >> 20 & 7
        guard view.window != nil, d > 0, kind != 0, areAnimationsEnabled else { return Motion(d, 0, options).run(animations ?? {}, completion) }
        if kind != 5 { unready("a transition that turns a view over, or curls it away") as Void }
        let t = CATransition()
        (t.duration, t.timingFunction) = (d, Motion.curve(options))
        view.layer.add(t, forKey: kCATransition)
        // What is changed in it is there at once, under the picture of what was.
        if options.contains(.allowAnimatedContent) { Motion(d, 0, options).run(animations ?? {}, nil) } else { performWithoutAnimation(animations ?? {}) }
        if let completion { Frame.after(d) { completion(true) } }
    }
    public class func transition(from: UIView, to: UIView, duration d: TimeInterval, options: AnimationOptions = [], completion: ((Bool) -> Void)? = nil) {
        guard let room = from.superview else { completion?(true); return }
        transition(with: room, duration: d, options: options, animations: {
            if options.contains(.showHideTransitionViews) { (from.isHidden, to.isHidden) = (true, false) } else { room.insertSubview(to, aboveSubview: from); from.removeFromSuperview() }
        }, completion: completion)
    }
    public class var inheritedAnimationDuration: TimeInterval { Motion.now?.duration ?? 0 }
}
