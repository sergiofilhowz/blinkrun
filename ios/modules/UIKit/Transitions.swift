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
    private let from: UIViewController?, to: UIViewController?
    private let mover: (any UIViewControllerAnimatedTransitioning)?, hand: (any UIViewControllerInteractiveTransitioning)?
    /// Where somebody's view is at first, and where it is to be at last
    var stands: (UIViewController, Bool) -> CGRect = { _, _ in .zero }
    /// What is done with them once it is over, or came to nothing
    var over: (Bool) -> Void = { _ in }
    /// Those that an app may move
    var views: (from: UIView?, to: UIView?) = (nil, nil)
    private(set) var isInteractive = false, transitionWasCancelled = false
    let initiallyInteractive: Bool
    private var isOver = false, began = Frame.time, percent: CGFloat = 0
    private lazy var meter = Hand(self)
    /// Once the hand let go: from where, when, and how long it takes to the end or back
    fileprivate var leaves: (from: CGFloat, since: Double, lasts: Double)?
    private var along: [(any UIViewControllerTransitionCoordinatorContext) -> Void] = [], after: [(any UIViewControllerTransitionCoordinatorContext) -> Void] = [], changes: [(any UIViewControllerTransitionCoordinatorContext) -> Void] = []

    /// `known`: how long it takes is known before it begins, as in a stack and among tabs.
    init(in v: UIView, from: UIViewController?, to: UIViewController?, style: UIModalPresentationStyle = .none, mover: (any UIViewControllerAnimatedTransitioning)?, hand: (any UIViewControllerInteractiveTransitioning)? = nil, known: Bool = false) {
        (containerView, self.from, self.to, presentationStyle, isAnimated, self.known) = (v, from, to, style == .automatic ? .formSheet : style, mover != nil, known)
        (self.mover, self.hand, initiallyInteractive) = (mover, hand, hand?.wantsInteractiveStart == true)
        super.init()
        if known { asks() }
    }
    /// Asks who moves them how long that takes.
    func asks() { lasts = mover?.transitionDuration(using: self) ?? 0 }
    /// Sets it going.
    func begins() {
        asks()
        hasBegun = true
        // Without a motion it is over once it is laid out.
        guard let mover else { goesAlong(); return Frame.over(later: true) { self.completeTransition(true) } }
        began = Frame.time
        if let hand {
            isInteractive = initiallyInteractive
            hand.startInteractiveTransition(self)
            if !isInteractive { finishInteractiveTransition() }
        } else { mover.animateTransition(using: self) }
        goesAlong()
    }
    private(set) var hasBegun = false
    private let known: Bool
    private var lasts = 0.0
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
        let all = after
        after = []
        for f in all { f(self) }
        mover?.animationEnded(done)
    }

    // MARK: To who goes along
    var transitionDuration: TimeInterval { known || hasBegun ? lasts : 0 }
    let isInterruptible = false
    var isCancelled: Bool { transitionWasCancelled }
    fileprivate var share: CGFloat { guard let l = leaves else { return percent }; let p = l.lasts > 0 ? CGFloat(Self.along(completionCurve, max(0, min(1, (Frame.time - l.since) / l.lasts)))) : 1; return l.from + ((transitionWasCancelled ? 0 : 1) - l.from) * p }
    /// How far it is, for what the system itself lets go along
    var part: CGFloat { isOver ? transitionWasCancelled ? 0 : 1 : hand != nil ? share : lasts > 0 ? CGFloat(max(0, min(1, (Frame.time - began) / lasts))) : 0 }
    /// How far what goes by a curve is at a part of its time
    private static func along(_ c: UIView.AnimationCurve, _ t: Double) -> Double {
        if c.rawValue == 7 { let x = 9.2335 * t; return t >= 1 ? 1 : 1 - (1 + x) * exp(-x) }
        return Motion.curve(UIView.AnimationOptions(rawValue: UInt(c.rawValue) << 16)).value(at: t)
    }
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
    var motion: Motion { (way == .flipHorizontal ? Swing.turn : .sheet).motion }
    func transitionDuration(using c: (any UIViewControllerContextTransitioning)?) -> TimeInterval { way == .flipHorizontal ? Swing.turn.lasts : 0.506 }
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
        case .flipHorizontal:
            let s = Swing.turn
            s.turns(c.containerView.layer, back: goes)
            if goes { v.layer.away = true }
            s.after { v.layer.away = false; c.completeTransition(!c.transitionWasCancelled) }
        default: unready("a screen that comes as a page that curls")
        }
    }
}

/// A hand that says how far it is. All that is said to move meanwhile stands on that part of its time, and goes on from there when it lets go.
@MainActor @preconcurrency open class UIPercentDrivenInteractiveTransition: NSObject, UIViewControllerInteractiveTransitioning {
    open private(set) var duration: CGFloat = 0, percentComplete: CGFloat = 0
    open var completionSpeed: CGFloat = 1, completionCurve = UIView.AnimationCurve(rawValue: 7)!, timingCurve: (any UITimingCurveProvider)?, wantsInteractiveStart = true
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
        timer?.invalidate()
        timer = nil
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
        // The clock of all that moves in there goes by the curve, and by itself once it is at the end.
        func ends() {
            let now = layer.superlayer?.convertTime(Frame.time, from: nil) ?? Frame.time
            (layer.beginTime, layer.timeOffset, layer.speed) = (now, Double(on ? duration : 0), on ? 1 : -1)
            (timer, percentComplete) = (nil, on ? 1 : 0)
        }
        guard passing.leaves?.lasts ?? 0 > 0 else { return ends() }
        let t = Timer(timeInterval: 1 / 120, repeats: true) { [weak self, weak passing] t in MainActor.assumeIsolated {
            guard let self, let passing, self.timer === t, let l = passing.leaves else { return t.invalidate() }
            guard Frame.time - l.since < l.lasts else { t.invalidate(); return ends() }
            layer.timeOffset = Double(passing.part * self.duration)
        } }
        timer = t
        RunLoop.main.add(t, forMode: .common)
    }
    private var timer: Timer?
    open func finish() { lets(true) }
    open func cancel() { lets(false) }
    fileprivate func ends() { timer?.invalidate(); timer = nil; if animator == nil, let layer { (layer.speed, layer.timeOffset, layer.beginTime) = (1, 0, 0) }; (passing, animator, percentComplete) = (nil, nil, 0) }
}

// MARK: Who says where what is presented stands

@MainActor @preconcurrency open class UIPresentationController: NSObject, UIContentContainer, UITraitEnvironment, UITraitChangeObservable, UIFocusEnvironment {
    private weak var shown: UIViewController?
    private weak var over: UIViewController?
    public var presentedViewController: UIViewController { shown ?? UIViewController() }
    public var presentingViewController: UIViewController { over ?? shown?.presentingViewController ?? UIViewController() }
    open weak var delegate: (any UIAdaptivePresentationControllerDelegate)?
    fileprivate(set) var room: UIView?
    /// What is behind it in place of the system's own ground
    open var backgroundEffect: UIVisualEffect? { didSet { shown?.stage?.setNeedsLayout() } }
    open var containerView: UIView? { room ?? shown?.stage ?? shown?.viewIfLoaded?.superview }
    /// What moves when it comes: of a sheet that is what its view is in.
    open var presentedView: UIView? { shown?.stage.flatMap { $0.way == .sheet ? $0.plate : nil } ?? shown?.viewIfLoaded }
    /// The style that it was made by
    final var told: UIModalPresentationStyle?
    open var presentationStyle: UIModalPresentationStyle { told ?? shown?.modalPresentationStyle ?? .none }
    public init(presentedViewController c: UIViewController, presenting: UIViewController?) { (shown, over) = (c, presenting) }
    open var frameOfPresentedViewInContainerView: CGRect { containerView?.bounds ?? .zero }
    open var shouldPresentInFullscreen: Bool { true }
    open var shouldRemovePresentersView: Bool { shown?.fills ?? false }
    open var adaptivePresentationStyle: UIModalPresentationStyle { .none }
    open func adaptivePresentationStyle(for t: UITraitCollection) -> UIModalPresentationStyle { delegate?.adaptivePresentationStyle(for: self, traitCollection: t) ?? .none }
    open func containerViewWillLayoutSubviews() {}
    open func containerViewDidLayoutSubviews() {}
    open func presentationTransitionWillBegin() {}
    open func presentationTransitionDidEnd(_ completed: Bool) {}
    open func dismissalTransitionWillBegin() {}
    open func dismissalTransitionDidEnd(_ completed: Bool) {}
    open var overrideTraitCollection: UITraitCollection? { didSet { if let shown { shown.presented(as: overrideTraitCollection) } } }
    open lazy var traitOverrides: any UITraitOverrides = TraitChanges { [weak self] in if let self { saysTraits = true; shown?.presented(by: self.traitOverrides as? TraitChanges) } }
    private var saysTraits = false
    open var traitCollection: UITraitCollection {
        let from = containerView?.traitCollection ?? over?.traitCollection ?? UIScreen.main.traitCollection
        guard saysTraits, let all = (traitOverrides as? TraitChanges)?.all, !all.isEmpty else { return from }
        return from.modifyingTraits { t in for one in all.values { one(&t) } }
    }
    private lazy var hearers = TraitHearers(traitCollection)
    func watch(_ w: TraitWatch) { hearers.add(w) }
    func unwatch(_ r: any UITraitChangeRegistration) { hearers.remove(r) }
    open func traitCollectionDidChange(_ previous: UITraitCollection?) {}
    /// Who it shows has been told.
    final func hears() { hearers.tell(self, traitCollection) }

    open var preferredFocusEnvironments: [any UIFocusEnvironment] { shown.map { [$0] } ?? [] }
    open var parentFocusEnvironment: (any UIFocusEnvironment)? { containerView?.superview }
    open var focusItemContainer: (any UIFocusItemContainer)? { containerView }
    open func setNeedsFocusUpdate() {}
    open func updateFocusIfNeeded() {}
    open func shouldUpdateFocus(in context: UIFocusUpdateContext) -> Bool { true }
    open func didUpdateFocus(in context: UIFocusUpdateContext, with coordinator: UIFocusAnimationCoordinator) {}
    open var preferredContentSize: CGSize { shown?.preferredContentSize ?? .zero }
    open func preferredContentSizeDidChange(forChildContentContainer c: any UIContentContainer) {}
    open func systemLayoutFittingSizeDidChange(forChildContentContainer c: any UIContentContainer) {}
    open func size(forChildContentContainer c: any UIContentContainer, withParentContainerSize s: CGSize) -> CGSize { s }
    open func viewWillTransition(to s: CGSize, with c: any UIViewControllerTransitionCoordinator) {}
    open func willTransition(to t: UITraitCollection, with c: any UIViewControllerTransitionCoordinator) {}
}
/// What is over the window while somebody is presented in a way of the app's own
final class UITransitionView: UIView {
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
    /// Asks at once what the app says itself of how this one comes: who says where it stands, who moves it, and whose hand that is in.
    func ownWay(over under: UIViewController, _ source: UIViewController, _ animated: Bool, in window: UIWindow) -> Passing? {
        let d = transitioningDelegate, own = standing == .custom && !(self is UIAlertController)
        let said = own ? d?.presentationController(forPresented: self, presenting: nil, source: source) : nil
        let mover = animated ? d?.animationController(forPresented: self, presenting: under, source: source) ?? grower(goes: false, over: source) : nil
        guard own || mover != nil else { return nil }
        let hand = mover.flatMap { d?.interactionControllerForPresentation(using: $0) }
        // A sheet that somebody else moves is a sheet all the same.
        if !own, let way = stageWay { return Passing(in: Stage(self, way, in: window), from: under, to: self, style: standing, mover: mover, hand: hand) }
        let how = said ?? UIPresentationController(presentedViewController: self, presenting: under)
        ownHow = how
        return Passing(in: UITransitionView(how, in: window), from: under, to: self, style: standing, mover: animated ? mover ?? Cover(change, goes: false) : nil, hand: hand)
    }
    /// The same for how it goes.
    func ownWay(back under: UIViewController, _ animated: Bool, in window: UIWindow) -> Passing? {
        let d = transitioningDelegate, mover = animated ? d?.animationController(forDismissed: self) ?? grower(goes: true, over: wanted ?? under) : nil
        guard ownHow != nil || mover != nil else { return nil }
        let hand = mover.flatMap { d?.interactionControllerForDismissal(using: $0) } ?? (mover as? Grower)?.hand
        let room: UIView = ownHow?.room ?? stage ?? { let how = UIPresentationController(presentedViewController: self, presenting: under), r = UITransitionView(how, in: window); (ownHow, how.room) = (how, r); return r }()
        return Passing(in: room, from: self, to: under, style: standing, mover: animated ? mover ?? Cover(change, goes: true) : nil, hand: hand)
    }
    private func how(of p: Passing) -> UIPresentationController { ownHow ?? presentationController! }
    /// It comes in a room of its own, over `under`.
    func enters(_ p: Passing, in window: UIWindow, over under: UIViewController, _ done: @escaping (Bool) -> Void) {
        let how = how(of: p), room = p.containerView, stage = room as? Stage, removes = stage == nil && how.shouldRemovePresentersView
        how.room = room
        how.preferredContentSizeDidChange(forChildContentContainer: self)
        stage?.mover = { [weak p] in p?.part ?? 1 }
        stage?.place()
        window.addSubview(room)
        how.presentationTransitionWillBegin()
        p.asks()
        var left: (() -> Void)?, there: (() -> Void)?
        func frame() -> CGRect { stage?.plate.frame ?? how.frameOfPresentedViewInContainerView }
        p.stands = { [weak self] c, first in c === self ? first ? .zero : frame() : first ? frame() : removes ? .zero : room.bounds }
        p.over = { [weak self] ok in
            guard let self else { return }
            how.presentationTransitionDidEnd(ok)
            if ok {
                if let v = p.views.to, v.superview == nil { v.frame = frame(); room.addSubview(v) }
                if removes { under.stepsOut() }
                there?(); left?()
                stage?.mover = nil
            } else {
                let out = parts(true)
                p.views.to?.removeFromSuperview(); viewIfLoaded?.removeFromSuperview()
                out()
                under.passing = nil
                if removes { under.coming(true) { under.stepsIn() }() }
                room.removeFromSuperview()
                how.room = nil
            }
            (passing, under.passing) = (nil, nil)
            done(ok)
        }
        if removes { left = under.parts(p.isAnimated); under.stepsOut(into: room) }
        there = coming(p.isAnimated) {
            p.views = (removes ? under.view : nil, stage?.plate ?? how.presentedView)
            if !p.isAnimated, let v = p.views.to, v !== stage?.plate { v.frame = frame(); room.addSubview(v) }
            p.begins()
            room.layoutIfNeeded()
        }
    }
    /// It goes out of its room, or not after all.
    func leaves(_ p: Passing, over under: UIViewController, _ done: @escaping (Bool) -> Void) {
        let how = how(of: p), room = p.containerView, stage = room as? Stage, removes = stage == nil && how.shouldRemovePresentersView
        // One that came the system's way has had no room of its own.
        if room.superview == nil, let v = viewIfLoaded, let w = v.superview { isCarried = true; w.addSubview(room); room.addSubview(v); isCarried = false }
        stage?.mover = { [weak p] in 1 - (p?.part ?? 1) }
        how.dismissalTransitionWillBegin()
        p.asks()
        var left: (() -> Void)?, there: (() -> Void)?
        func frame() -> CGRect { stage?.plate.frame ?? how.frameOfPresentedViewInContainerView }
        let at = stage == nil ? nil : frame()
        p.stands = { [weak self] c, first in c === self ? at ?? frame() : first ? .zero : room.bounds }
        p.over = { [weak self] ok in
            guard let self else { return }
            how.dismissalTransitionDidEnd(ok)
            if ok {
                if stage == nil { p.views.from?.removeFromSuperview(); viewIfLoaded?.removeFromSuperview() }
                if removes { under.stepsIn() }
                if let stage { stage.leaves(now: true) {}; viewIfLoaded?.removeFromSuperview() } else { room.removeFromSuperview() }
                how.room = nil
                there?(); left?()
            } else {
                if removes { let out = under.parts(true); under.stepsOut(); out() }
                stage?.mover = nil
                coming(true)()
            }
            (passing, under.passing) = (nil, nil)
            done(ok)
        }
        left = parts(p.isAnimated)
        func goes() { p.views = (stage?.plate ?? how.presentedView, removes ? under.view : nil); p.begins() }
        if removes { there = under.coming(p.isAnimated, enters: goes) } else { goes() }
    }
    open func preferredContentSizeDidChange(forChildContentContainer c: any UIContentContainer) {}
    open func systemLayoutFittingSizeDidChange(forChildContentContainer c: any UIContentContainer) {}
    open func size(forChildContentContainer c: any UIContentContainer, withParentContainerSize s: CGSize) -> CGSize { s }
}
