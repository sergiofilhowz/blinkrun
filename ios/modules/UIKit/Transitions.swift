import CoreGraphics
@_spi(Modules) import QuartzCore

// One screen in the place of another, as the app itself wants it: what moves them, whose hand it is in, and who says where the new one stands.

@MainActor @preconcurrency public protocol UIViewControllerContextTransitioning: NSObjectProtocol {
    var containerView: UIView { get }
    var isAnimated: Bool { get }
    var isInteractive: Bool { get }
    var transitionWasCancelled: Bool { get }
    var presentationStyle: UIModalPresentationStyle { get }
    var targetTransform: CGAffineTransform { get }
    func updateInteractiveTransition(_ p: CGFloat)
    func finishInteractiveTransition()
    func cancelInteractiveTransition()
    func pauseInteractiveTransition()
    func completeTransition(_ done: Bool)
    func viewController(forKey: UITransitionContextViewControllerKey) -> UIViewController?
    func view(forKey: UITransitionContextViewKey) -> UIView?
    func initialFrame(for c: UIViewController) -> CGRect
    func finalFrame(for c: UIViewController) -> CGRect
}
@MainActor @preconcurrency public protocol UIViewControllerAnimatedTransitioning: NSObjectProtocol {
    func transitionDuration(using c: (any UIViewControllerContextTransitioning)?) -> TimeInterval
    func animateTransition(using c: any UIViewControllerContextTransitioning)
    func interruptibleAnimator(using c: any UIViewControllerContextTransitioning) -> any UIViewImplicitlyAnimating
    func animationEnded(_ done: Bool)
}
extension UIViewControllerAnimatedTransitioning {
    public func interruptibleAnimator(using c: any UIViewControllerContextTransitioning) -> any UIViewImplicitlyAnimating { UIViewPropertyAnimator(duration: transitionDuration(using: c), curve: .easeInOut) }
    public func animationEnded(_ done: Bool) {}
}
@MainActor @preconcurrency public protocol UIViewControllerInteractiveTransitioning: NSObjectProtocol {
    func startInteractiveTransition(_ c: any UIViewControllerContextTransitioning)
    var completionSpeed: CGFloat { get }
    var completionCurve: UIView.AnimationCurve { get }
    var wantsInteractiveStart: Bool { get }
}
extension UIViewControllerInteractiveTransitioning {
    public var completionSpeed: CGFloat { 1 }
    public var completionCurve: UIView.AnimationCurve { .easeInOut }
    public var wantsInteractiveStart: Bool { true }
}
@MainActor @preconcurrency public protocol UIViewControllerTransitioningDelegate: NSObjectProtocol {
    func animationController(forPresented c: UIViewController, presenting: UIViewController, source: UIViewController) -> (any UIViewControllerAnimatedTransitioning)?
    func animationController(forDismissed c: UIViewController) -> (any UIViewControllerAnimatedTransitioning)?
    func interactionControllerForPresentation(using a: any UIViewControllerAnimatedTransitioning) -> (any UIViewControllerInteractiveTransitioning)?
    func interactionControllerForDismissal(using a: any UIViewControllerAnimatedTransitioning) -> (any UIViewControllerInteractiveTransitioning)?
    func presentationController(forPresented c: UIViewController, presenting: UIViewController?, source: UIViewController) -> UIPresentationController?
}
extension UIViewControllerTransitioningDelegate {
    public func animationController(forPresented c: UIViewController, presenting: UIViewController, source: UIViewController) -> (any UIViewControllerAnimatedTransitioning)? { nil }
    public func animationController(forDismissed c: UIViewController) -> (any UIViewControllerAnimatedTransitioning)? { nil }
    public func interactionControllerForPresentation(using a: any UIViewControllerAnimatedTransitioning) -> (any UIViewControllerInteractiveTransitioning)? { nil }
    public func interactionControllerForDismissal(using a: any UIViewControllerAnimatedTransitioning) -> (any UIViewControllerInteractiveTransitioning)? { nil }
    public func presentationController(forPresented c: UIViewController, presenting: UIViewController?, source: UIViewController) -> UIPresentationController? { nil }
}
@MainActor @preconcurrency public protocol UIContentContainer: NSObjectProtocol {
    var preferredContentSize: CGSize { get }
    func preferredContentSizeDidChange(forChildContentContainer c: any UIContentContainer)
    func systemLayoutFittingSizeDidChange(forChildContentContainer c: any UIContentContainer)
    func size(forChildContentContainer c: any UIContentContainer, withParentContainerSize s: CGSize) -> CGSize
    func viewWillTransition(to s: CGSize, with c: any UIViewControllerTransitionCoordinator)
    func willTransition(to t: UITraitCollection, with c: any UIViewControllerTransitionCoordinator)
}

// MARK: What goes on

/// One screen that takes the place of another, from the first word of it to the last.
@MainActor final class Passing: NSObject, UIViewControllerContextTransitioning, UIViewControllerTransitionCoordinator {
    /// How far what goes along is, while a hand has it
    private final class Hand: Meter, @unchecked Sendable {
        weak var passing: Passing?
        init(_ p: Passing) { passing = p }
        override var part: Double { MainActor.assumeIsolated { passing.map { Double($0.share) } ?? 1 } }
        override var isMoving: Bool { MainActor.assumeIsolated { passing?.leaves != nil } }
    }
    let containerView: UIView, presentationStyle: UIModalPresentationStyle, isAnimated: Bool
    private let from: UIViewController?, to: UIViewController?, views: (from: UIView?, to: UIView?)
    private let mover: (any UIViewControllerAnimatedTransitioning)?, hand: (any UIViewControllerInteractiveTransitioning)?
    /// Where somebody's view is at first, and where it is to be at last
    private let stands: (UIViewController, Bool) -> CGRect
    private let over: (Bool) -> Void
    private(set) var isInteractive = false, transitionWasCancelled = false
    let initiallyInteractive: Bool
    private var isOver = false, began = Frame.time, percent: CGFloat = 0
    private lazy var meter = Hand(self)
    /// Once the hand let go: from where, when, and how long it takes to the end or back
    fileprivate var leaves: (from: CGFloat, since: Double, lasts: Double)?
    private var along: [(any UIViewControllerTransitionCoordinatorContext) -> Void] = [], after: [(any UIViewControllerTransitionCoordinatorContext) -> Void] = [], changes: [(any UIViewControllerTransitionCoordinatorContext) -> Void] = []

    init(in v: UIView, from: UIViewController?, _ fromView: UIView?, to: UIViewController?, _ toView: UIView?, style: UIModalPresentationStyle = .none, mover: (any UIViewControllerAnimatedTransitioning)?, hand: (any UIViewControllerInteractiveTransitioning)?, stands: @escaping (UIViewController, Bool) -> CGRect, over: @escaping (Bool) -> Void) {
        (containerView, self.from, self.to, views, presentationStyle, isAnimated) = (v, from, to, (fromView, toView), style, mover != nil)
        (self.mover, self.hand, self.stands, self.over, initiallyInteractive) = (mover, hand, stands, over, hand?.wantsInteractiveStart == true)
        super.init()
    }
    /// Sets it going.
    func begins() {
        guard let mover else { goesAlong(); return completeTransition(true) }
        began = Frame.time
        if let hand {
            isInteractive = initiallyInteractive
            hand.startInteractiveTransition(self)
            if !isInteractive { finishInteractiveTransition() }
        } else { mover.animateTransition(using: self) }
        goesAlong()
    }
    /// Says it to who moves them: of a hand that goes by parts of the whole.
    fileprivate func moves() { mover?.animateTransition(using: self) }
    fileprivate var interrupts: UIViewPropertyAnimator? { (mover as? NSObject)?.responds(to: Selector("interruptibleAnimatorForTransition:")) == true ? mover!.interruptibleAnimator(using: self) as? UIViewPropertyAnimator : nil }

    // MARK: To who moves them
    let targetTransform = CGAffineTransform.identity
    func viewController(forKey k: UITransitionContextViewControllerKey) -> UIViewController? { k == .from ? from : k == .to ? to : nil }
    func view(forKey k: UITransitionContextViewKey) -> UIView? { k == .from ? views.from : k == .to ? views.to : nil }
    func initialFrame(for c: UIViewController) -> CGRect { stands(c, true) }
    func finalFrame(for c: UIViewController) -> CGRect { stands(c, false) }
    func updateInteractiveTransition(_ p: CGFloat) { percent = p; Frame.ask() }
    private func letsGo() {
        guard isInteractive || leaves == nil else { return }
        isInteractive = false
        leaves = (percent, Frame.time, Double(transitionWasCancelled ? percent : 1 - percent) * transitionDuration / Double(max(0.01, completionVelocity)))
        let all = changes
        changes = []
        for f in all { f(self) }
    }
    func finishInteractiveTransition() { letsGo() }
    func cancelInteractiveTransition() { transitionWasCancelled = true; letsGo() }
    func pauseInteractiveTransition() { percent = share; leaves = nil; isInteractive = true }
    func completeTransition(_ done: Bool) {
        guard !isOver else { return }
        isOver = true
        (hand as? UIPercentDrivenInteractiveTransition)?.ends()
        if !done { transitionWasCancelled = true; meter.ends(at: 0) } else { meter.ends(at: 1) }
        over(done)
        mover?.animationEnded(done)
        let all = after
        after = []
        for f in all { f(self) }
    }

    // MARK: To who goes along
    lazy var transitionDuration: TimeInterval = mover?.transitionDuration(using: self) ?? 0
    let isInterruptible = false
    var isCancelled: Bool { transitionWasCancelled }
    fileprivate var share: CGFloat { guard let l = leaves else { return percent }; let p = l.lasts > 0 ? CGFloat(max(0, min(1, (Frame.time - l.since) / l.lasts))) : 1; return l.from + ((transitionWasCancelled ? 0 : 1) - l.from) * p }
    var percentComplete: CGFloat { isOver ? 1 : hand != nil ? share : 0 }
    var completionVelocity: CGFloat { hand?.completionSpeed ?? 1 }
    var completionCurve: UIView.AnimationCurve { hand?.completionCurve ?? .easeInOut }
    func animate(alongsideTransition a: ((any UIViewControllerTransitionCoordinatorContext) -> Void)?, completion c: ((any UIViewControllerTransitionCoordinatorContext) -> Void)?) -> Bool {
        if let a { along.append(a) }
        if let c { after.append(c) }
        return true
    }
    func animateAlongsideTransition(in: UIView?, animation a: ((any UIViewControllerTransitionCoordinatorContext) -> Void)?, completion c: ((any UIViewControllerTransitionCoordinatorContext) -> Void)?) -> Bool { animate(alongsideTransition: a, completion: c) }
    func notifyWhenInteractionChanges(_ f: @escaping (any UIViewControllerTransitionCoordinatorContext) -> Void) { changes.append(f) }
    private func goesAlong() {
        let all = along
        along = []
        guard !all.isEmpty else { return }
        func go() { for f in all { f(self) } }
        if mover == nil { return UIView.performWithoutAnimation(go) }
        if hand != nil { return Motion(transitionDuration, 0, .curveLinear, meter: meter).run(go, nil) }
        if let c = mover as? Cover { return c.motion.run(go, nil) }
        Motion(transitionDuration, 0, UIView.AnimationOptions(rawValue: UInt(completionCurve.rawValue) << 16)).run(go, nil)
    }
}
/// The ways of coming and going that the system has, for a screen whose place the app says.
private final class Cover: NSObject, UIViewControllerAnimatedTransitioning {
    let way: UIModalTransitionStyle, goes: Bool
    init(_ w: UIModalTransitionStyle, goes: Bool) { (way, self.goes) = (w, goes) }
    /// As Swing.sheet
    var motion: Motion { Motion(0.506, 0, [], (333.32, 36.514, 0)) }
    func transitionDuration(using c: (any UIViewControllerContextTransitioning)?) -> TimeInterval { 0.506 }
    func animateTransition(using c: any UIViewControllerContextTransitioning) {
        guard let who = c.viewController(forKey: goes ? .from : .to), let v = c.view(forKey: goes ? .from : .to) ?? who.viewIfLoaded else { return c.completeTransition(true) }
        if !goes { UIView.performWithoutAnimation { v.frame = c.finalFrame(for: who); c.containerView.addSubview(v); c.containerView.layoutIfNeeded() } }
        let far = c.containerView.bounds.maxY - v.frame.minY
        switch way {
        case .crossDissolve: if !goes { v.alpha = 0 }; motion.run({ v.alpha = self.goes ? 0 : 1 }) { _ in v.alpha = 1; c.completeTransition(!c.transitionWasCancelled) }
        case .coverVertical:
            let at = v.center
            if !goes { v.center.y += far }
            motion.run({ v.center = self.goes ? CGPoint(x: at.x, y: at.y + far) : at }) { _ in c.completeTransition(!c.transitionWasCancelled) }
        default: unready("a screen that comes by turning over, or as a page that curls")
        }
    }
}

/// A hand that says how far it is. All that is said to move meanwhile stands on that part of its time, and goes on from there when it lets go.
@MainActor @preconcurrency open class UIPercentDrivenInteractiveTransition: NSObject, UIViewControllerInteractiveTransitioning {
    open private(set) var duration: CGFloat = 0, percentComplete: CGFloat = 0
    open var completionSpeed: CGFloat = 1, completionCurve = UIView.AnimationCurve.easeInOut, timingCurve: (any UITimingCurveProvider)?, wantsInteractiveStart = true
    private weak var passing: Passing?
    private var animator: UIViewPropertyAnimator?
    private var layer: CALayer? { passing?.containerView.layer }
    /// What was said before it began, or before there was anybody to say it to
    private var later: Bool?
    public override init() { super.init() }
    open func startInteractiveTransition(_ c: any UIViewControllerContextTransitioning) {
        guard let p = c as? Passing else { return }
        (passing, duration) = (p, CGFloat(p.transitionDuration))
        if let a = p.interrupts { animator = a; a.pauseAnimation() } else if p.initiallyInteractive { layer?.speed = 0; layer?.timeOffset = 0; p.moves() } else { p.moves() }
        if percentComplete > 0 { update(percentComplete) }
        if let later { self.later = nil; later ? finish() : cancel() }
    }
    open func update(_ p: CGFloat) {
        percentComplete = max(0, min(1, p))
        guard let passing, passing.isInteractive else { return }
        if let animator { animator.fractionComplete = percentComplete } else { layer?.timeOffset = Double(percentComplete * duration) }
        passing.updateInteractiveTransition(percentComplete)
    }
    open func pause() {
        guard let passing, !passing.isInteractive else { return }
        passing.pauseInteractiveTransition()
        percentComplete = passing.percentComplete
        if let animator { animator.pauseAnimation() } else if let layer { let at = layer.convertTime(Frame.time, from: nil); (layer.speed, layer.beginTime, layer.timeOffset) = (0, 0, at) }
    }
    private func lets(_ on: Bool) {
        guard let passing else { later = on; return }
        guard passing.isInteractive else { return }
        if on { passing.finishInteractiveTransition() } else { passing.cancelInteractiveTransition() }
        if let animator { animator.isReversed = !on; return animator.continueAnimation(withTimingParameters: timingCurve, durationFactor: 0) }
        guard let layer else { return }
        let now = layer.superlayer?.convertTime(Frame.time, from: nil) ?? Frame.time
        layer.beginTime = now
        layer.timeOffset = Double(percentComplete * duration)
        layer.speed = Float(on ? completionSpeed : -completionSpeed)
    }
    open func finish() { lets(true) }
    open func cancel() { lets(false) }
    fileprivate func ends() { if animator == nil, let layer { (layer.speed, layer.timeOffset, layer.beginTime) = (1, 0, 0) }; (passing, animator, percentComplete) = (nil, nil, 0) }
}

// MARK: Who says where what is presented stands

@MainActor @preconcurrency open class UIPresentationController: NSObject, UIContentContainer {
    private weak var shown: UIViewController?
    private weak var over: UIViewController?
    public var presentedViewController: UIViewController { shown ?? UIViewController() }
    public var presentingViewController: UIViewController { over ?? shown?.presentingViewController ?? UIViewController() }
    open weak var delegate: (any UIAdaptivePresentationControllerDelegate)?
    fileprivate(set) var room: UIView?
    open var containerView: UIView? { room ?? shown?.stage ?? shown?.viewIfLoaded?.superview }
    open var presentedView: UIView? { shown?.viewIfLoaded }
    open var presentationStyle: UIModalPresentationStyle { shown?.modalPresentationStyle ?? .none }
    public init(presentedViewController c: UIViewController, presenting: UIViewController?) { (shown, over) = (c, presenting) }
    open var frameOfPresentedViewInContainerView: CGRect { containerView?.bounds ?? .zero }
    open var shouldPresentInFullscreen: Bool { true }
    open var shouldRemovePresentersView: Bool { shown?.fills ?? false }
    open var adaptivePresentationStyle: UIModalPresentationStyle { .none }
    open func adaptivePresentationStyle(for t: UITraitCollection) -> UIModalPresentationStyle { delegate?.adaptivePresentationStyle(for: self) ?? .none }
    open func containerViewWillLayoutSubviews() {}
    open func containerViewDidLayoutSubviews() {}
    open func presentationTransitionWillBegin() {}
    open func presentationTransitionDidEnd(_ completed: Bool) {}
    open func dismissalTransitionWillBegin() {}
    open func dismissalTransitionDidEnd(_ completed: Bool) {}
    open var overrideTraitCollection: UITraitCollection? { didSet { if let shown { shown.presented(as: overrideTraitCollection) } } }
    open var traitCollection: UITraitCollection { containerView?.traitCollection ?? over?.traitCollection ?? UIScreen.main.traitCollection }
    open var preferredContentSize: CGSize { shown?.preferredContentSize ?? .zero }
    open func preferredContentSizeDidChange(forChildContentContainer c: any UIContentContainer) {}
    open func systemLayoutFittingSizeDidChange(forChildContentContainer c: any UIContentContainer) {}
    open func size(forChildContentContainer c: any UIContentContainer, withParentContainerSize s: CGSize) -> CGSize { s }
    open func viewWillTransition(to s: CGSize, with c: any UIViewControllerTransitionCoordinator) {}
    open func willTransition(to t: UITraitCollection, with c: any UIViewControllerTransitionCoordinator) {}
}
/// What is over the window while somebody is presented in a way of the app's own
final class Room: UIView {
    private let how: UIPresentationController
    init(_ h: UIPresentationController, in w: UIWindow) {
        how = h
        super.init(frame: w.bounds)
        autoresizingMask = [.flexibleWidth, .flexibleHeight]
    }
    required init?(coder: NSCoder) { unready() }
    override func layoutSubviews() { how.containerViewWillLayoutSubviews(); super.layoutSubviews(); how.containerViewDidLayoutSubviews() }
}
extension UIViewController: UIContentContainer {
    /// How it is presented by what the app says itself, if that is so
    func ownWay(_ over: UIViewController, _ source: UIViewController, _ animated: Bool) -> (how: UIPresentationController, mover: (any UIViewControllerAnimatedTransitioning)?)? {
        let d = transitioningDelegate, own = modalPresentationStyle == .custom
        let how = own ? d?.presentationController(forPresented: self, presenting: over, source: source) : nil
        let mover = animated ? d?.animationController(forPresented: self, presenting: over, source: source) : nil
        guard own || mover != nil else { return nil }
        return (how ?? UIPresentationController(presentedViewController: self, presenting: over), mover)
    }
    /// It comes in a room of its own, over `under`.
    func enters(_ how: UIPresentationController, _ mover: (any UIViewControllerAnimatedTransitioning)?, _ moves: Bool, in window: UIWindow, over under: UIViewController, _ done: @escaping (Bool) -> Void) {
        let room = Room(how, in: window), removes = how.shouldRemovePresentersView
        how.room = room
        window.addSubview(room)
        let mover = moves ? mover ?? Cover(modalTransitionStyle, goes: false) : nil
        var left: (() -> Void)?, there: (() -> Void)?
        let hand = mover.flatMap { m in m is Cover ? nil : transitioningDelegate?.interactionControllerForPresentation(using: m) }
        let p = Passing(in: room, from: under, removes ? under.view : nil, to: self, how.presentedView, style: modalPresentationStyle, mover: mover, hand: hand, stands: { [weak self] c, first in
            c === self ? (first ? .zero : how.frameOfPresentedViewInContainerView) : first || !removes ? room.bounds : .zero
        }) { [weak self] ok in
            guard let self else { return }
            (self.passing, under.passing) = (nil, nil)
            if ok {
                if let v = how.presentedView, v.superview == nil { v.frame = how.frameOfPresentedViewInContainerView; room.addSubview(v) }
                left?(); there?()
            } else {
                let back = removes ? under.coming(true) : {}, out = self.parts(true)
                how.presentedView?.removeFromSuperview(); self.viewIfLoaded?.removeFromSuperview()
                back(); out(); there?(); left?()
                room.removeFromSuperview()
                how.room = nil
            }
            how.presentationTransitionDidEnd(ok)
            done(ok)
        }
        (passing, under.passing) = (p, p)
        how.presentationTransitionWillBegin()
        if removes { left = under.parts(moves) }
        there = coming(moves) {
            p.begins()
            room.layoutIfNeeded()
        }
    }
    /// It goes out of its room, or not after all.
    func leaves(_ how: UIPresentationController, _ moves: Bool, over under: UIViewController, _ done: @escaping (Bool) -> Void) {
        guard let room = how.room else { return done(true) }
        let removes = how.shouldRemovePresentersView, mover: (any UIViewControllerAnimatedTransitioning)? = moves ? transitioningDelegate?.animationController(forDismissed: self) ?? Cover(modalTransitionStyle, goes: true) : nil
        var left: (() -> Void)?, there: (() -> Void)?
        let hand = mover.flatMap { m in m is Cover ? nil : transitioningDelegate?.interactionControllerForDismissal(using: m) }
        let p = Passing(in: room, from: self, how.presentedView, to: under, removes ? under.view : nil, style: modalPresentationStyle, mover: mover, hand: hand, stands: { [weak self] c, first in
            c === self ? (first ? how.frameOfPresentedViewInContainerView : .zero) : first && removes ? .zero : room.bounds
        }) { [weak self] ok in
            guard let self else { return }
            (self.passing, under.passing) = (nil, nil)
            if ok {
                how.presentedView?.removeFromSuperview(); self.viewIfLoaded?.removeFromSuperview()
                there?(); left?()
                room.removeFromSuperview()
                how.room = nil
            } else {
                let back = self.coming(true), out = removes ? under.parts(true) : {}
                back(); out(); left?(); there?()
            }
            how.dismissalTransitionDidEnd(ok)
            done(ok)
        }
        (passing, under.passing) = (p, p)
        how.dismissalTransitionWillBegin()
        left = parts(moves)
        if removes { there = under.coming(moves) }
        p.begins()
    }
    open func preferredContentSizeDidChange(forChildContentContainer c: any UIContentContainer) {}
    open func systemLayoutFittingSizeDidChange(forChildContentContainer c: any UIContentContainer) {}
    open func size(forChildContentContainer c: any UIContentContainer, withParentContainerSize s: CGSize) -> CGSize { s }
}
