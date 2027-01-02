import CoreGraphics

@MainActor @preconcurrency public protocol UIGestureRecognizerDelegate: NSObjectProtocol {
    func gestureRecognizerShouldBegin(_ g: UIGestureRecognizer) -> Bool
    func gestureRecognizer(_ g: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool
    func gestureRecognizer(_ g: UIGestureRecognizer, shouldRequireFailureOf other: UIGestureRecognizer) -> Bool
    func gestureRecognizer(_ g: UIGestureRecognizer, shouldBeRequiredToFailBy other: UIGestureRecognizer) -> Bool
    func gestureRecognizer(_ g: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool
    func gestureRecognizer(_ g: UIGestureRecognizer, shouldReceive press: UIPress) -> Bool
    func gestureRecognizer(_ g: UIGestureRecognizer, shouldReceive event: UIEvent) -> Bool
}
extension UIGestureRecognizerDelegate {
    public func gestureRecognizerShouldBegin(_ g: UIGestureRecognizer) -> Bool { true }
    public func gestureRecognizer(_ g: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool { false }
    public func gestureRecognizer(_ g: UIGestureRecognizer, shouldRequireFailureOf other: UIGestureRecognizer) -> Bool { false }
    public func gestureRecognizer(_ g: UIGestureRecognizer, shouldBeRequiredToFailBy other: UIGestureRecognizer) -> Bool { false }
    public func gestureRecognizer(_ g: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool { true }
    public func gestureRecognizer(_ g: UIGestureRecognizer, shouldReceive press: UIPress) -> Bool { true }
    public func gestureRecognizer(_ g: UIGestureRecognizer, shouldReceive event: UIEvent) -> Bool { true }
}

@MainActor @preconcurrency open class UIGestureRecognizer: NSObject {
    public init?(coder: NSCoder) { unready("a gesture out of an archive") }
    @_foreign public nonisolated enum State: Int, Sendable { case possible, began, changed, ended, cancelled, failed; public static let recognized = State.ended }
    private final class Told { weak var target: AnyObject?; let action: Selector; init(_ t: AnyObject?, _ a: Selector) { (target, action) = (t, a) } }
    private var told: [Told] = []
    weak var on: UIView?
    /// Told like a target and before all of them, for the module's own.
    @_spi(Modules) public final var ear: (() -> Void)?
    /// Which fingers it hears of, for the module's own.
    @_spi(Modules) public final var takes: ((UITouch) -> Bool)?
    var fingers: [UITouch] = [], mustFail: [UIGestureRecognizer] = [], later: Timer?

    public init(target: Any?, action: Selector?) { super.init(); if let target, let action { addTarget(target, action: action) } }
    @MainActor public override convenience init() { self.init(target: nil, action: nil) }
    open func addTarget(_ target: Any, action: Selector) { told.append(Told(target as AnyObject, action)) }
    open func removeTarget(_ target: Any?, action: Selector?) { told.removeAll { (target == nil || $0.target === target as AnyObject?) && (action == nil || $0.action == action) } }
    /// Who watches its state hears of it before those that it tells.
    open override class func automaticallyNotifiesObservers(forKey key: String) -> Bool { key != "state" && super.automaticallyNotifiesObservers(forKey: key) }
    /// Ended and failed ones go back to the beginning once the ones they told are done.
    open var state = State.possible {
        didSet {
            changed(\UIGestureRecognizer.state, from: oldValue, to: state)
            if state != oldValue, !patient.isEmpty { for g in patient.compactMap(\.one) { g.hears(of: self) } }
            if state != .possible { wish = nil }
            if state == .failed { forgets() }
            guard state != .possible, state != .failed, oldValue != state || state == .changed else { return }
            if Self.waiting == nil { tells() } else if Self.waiting?.contains(where: { $0 === self }) == false { Self.waiting?.append(self) }
        }
    }
    /// Those that are only what they are once this one has failed.
    fileprivate struct Patient { weak var one: UIGestureRecognizer? }
    fileprivate var patient: [Patient] = []
    /// What it would be already, if it hadn't to wait for another.
    private var wish: State?
    var waits: Bool { wish != nil }
    /// Whether this one may still turn out to be what it is.
    private var mayBe: Bool { isEnabled && state != .failed && (isPending || !fingers.isEmpty) }
    /// Without a finger on it, it may still be it.
    var isPending: Bool { waits }
    /// It is `s`, as soon as all that must fail have.
    func begin(_ s: State) {
        guard may() else { state = .failed; return }
        goes(s)
    }
    /// It may be it; it is, if it hasn't to wait.
    func goes(_ s: State) {
        if mustFail.contains(where: \.mayBe) { wish = s } else { state = s }
    }
    /// It failed, by itself or for another.
    func forgets() {}
    /// It is what it was to be, now that nothing stands in its way.
    func beginsLate() {}
    /// It began with this event, and nobody was told yet.
    var isNew: Bool { state == .began && Self.waiting?.contains { $0 === self } == true }
    private func hears(of other: UIGestureRecognizer) {
        guard let s = wish else { return }
        switch other.state {
        // One after the other: its own reset comes later.
        case .failed:
            if mustFail.contains(where: { $0 !== other && $0.mayBe }) { return }
            wish = nil
            state = s
            beginsLate()
            // While fingers are shown to all, the views lose them after that.
            if Self.waiting == nil { took() }
            if fingers.isEmpty { over() }
        case .possible: break
        default: drops()
        }
    }
    /// Another is it.
    func drops() { wish = nil; state = .failed; if fingers.isEmpty { over() } }
    func tells() {
        ear?()
        for one in told { if let target = one.target { one.action.send(to: target, self) } }
    }
    /// Those that know something new, while fingers are still being shown to the others: nobody is told before all have seen them.
    private static var waiting: [UIGestureRecognizer]?
    static func together(_ f: () -> Void) {
        guard waiting == nil else { return f() }
        waiting = []
        f()
        let all = waiting ?? []
        waiting = nil
        // One that another has stopped since has nothing to say.
        for g in all where g.state != .failed && g.state != .possible { g.tells() }
    }
    open weak var delegate: (any UIGestureRecognizerDelegate)?
    open var isEnabled = true { didSet { if !isEnabled, [.began, .changed].contains(state) { state = .cancelled; reset() } } }
    open var view: UIView? { on }
    open var cancelsTouchesInView = true, delaysTouchesBegan = false, delaysTouchesEnded = true, requiresExclusiveTouchType = true, name: String?
    open var allowedTouchTypes: [NSNumber] = [0, 1, 2, 3], allowedPressTypes: [NSNumber] = []
    open func require(toFail other: UIGestureRecognizer) {
        guard other !== self, !mustFail.contains(where: { $0 === other }) else { return }
        mustFail.append(other)
        other.patient.removeAll { $0.one == nil }
        other.patient.append(Patient(one: self))
    }
    /// What the delegates of these two, which a finger is on, say of it.
    func asks(_ other: UIGestureRecognizer) {
        if delegate?.gestureRecognizer(self, shouldRequireFailureOf: other) == true || other.delegate?.gestureRecognizer(other, shouldBeRequiredToFailBy: self) == true || shouldRequireFailure(of: other) || other.shouldBeRequiredToFail(by: self) { require(toFail: other) }
    }
    open var numberOfTouches: Int { fingers.count }
    open func location(in view: UIView?) -> CGPoint {
        guard !fingers.isEmpty else { return .zero }
        let all = fingers.map { $0.location(in: view) }
        return CGPoint(x: all.map(\.x).reduce(0, +) / CGFloat(all.count), y: all.map(\.y).reduce(0, +) / CGFloat(all.count))
    }
    open func location(ofTouch i: Int, in view: UIView?) -> CGPoint { fingers[i].location(in: view) }
    open var modifierFlags: UIKeyModifierFlags { [] }
    open var buttonMask: UIEvent.ButtonMask { [] }

    // For a subclass
    open func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent) {}
    open func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent) {}
    open func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent) {}
    open func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent) {}
    open func pressesBegan(_ presses: Set<UIPress>, with event: UIPressesEvent) {}
    open func pressesChanged(_ presses: Set<UIPress>, with event: UIPressesEvent) {}
    open func pressesEnded(_ presses: Set<UIPress>, with event: UIPressesEvent) {}
    open func pressesCancelled(_ presses: Set<UIPress>, with event: UIPressesEvent) {}
    /// Only a pencil guesses first how hard it is pressed.
    open func touchesEstimatedPropertiesUpdated(_ touches: Set<UITouch>) {}
    open func reset() {}
    open func ignore(_ touch: UITouch, for event: UIEvent) { fingers.removeAll { $0 === touch } }
    open func canPrevent(_ other: UIGestureRecognizer) -> Bool { true }
    open func canBePrevented(by other: UIGestureRecognizer) -> Bool { true }
    open func shouldRequireFailure(of other: UIGestureRecognizer) -> Bool { false }
    open func shouldBeRequiredToFail(by other: UIGestureRecognizer) -> Bool { false }
    open func shouldReceive(_ event: UIEvent) -> Bool { true }
}

@MainActor @preconcurrency open class UITapGestureRecognizer: UIGestureRecognizer {
    open var numberOfTapsRequired = 1, numberOfTouchesRequired = 1, buttonMaskRequired: UIEvent.ButtonMask = .primary
    public override init(target: Any?, action: Selector?) { super.init(target: target, action: action) }
    public override init?(coder: NSCoder) { super.init(coder: coder) }
    /// Taps so far, where the last was, where this one is, and since when.
    private var taps = 0, last = CGPoint.zero, at = CGPoint.zero, start = CGPoint.zero, began: TimeInterval = 0
    /// Where the first of them came down, which is where it says that it was.
    private var first = CGPoint.zero
    open override func location(in view: UIView?) -> CGPoint { state == .ended ? view?.convert(first, from: nil) ?? first : super.location(in: view) }
    /// How far the middle of its fingers may go, how far the next tap may be, how long one may take, and how soon the next has to come.
    private static let far: CGFloat = 45, long = 1.5, soon = 0.35
    override var isPending: Bool { super.isPending || taps > 0 }
    /// Without the next step for so long, it isn't it.
    private func within(_ seconds: TimeInterval) {
        later?.invalidate()
        later = Timer.inAnyMode(withTimeInterval: seconds, repeats: false) { [weak self] _ in MainActor.assumeIsolated { if let self, self.state == .possible, !self.waits { self.fails(); self.view?.window?.frees(); if self.fingers.isEmpty { self.over() } } } }
    }
    private func fails() { state = .failed }
    override func forgets() { later?.invalidate(); taps = 0 }
    open override var numberOfTouches: Int { state == .ended ? numberOfTouchesRequired : super.numberOfTouches }
    func together(_ step: Step, _ these: [UITouch], _ t: TimeInterval) {
        guard state == .possible, !waits else { return }
        let p = middle(fingers)
        switch step {
        case .began:
            if fingers.count > numberOfTouchesRequired { return fails() }
            if fingers.count == these.count {
                if taps > 0, hypot(p.x - last.x, p.y - last.y) > Self.far { taps = 0 }
                (start, at, began) = (p, p, t)
                if taps == 0 { first = p }
                within(Self.long)
            } else { (start, at) = (CGPoint(x: start.x + p.x - at.x, y: start.y + p.y - at.y), p); if taps == 0 { first = start } }
        case .moved:
            at = p
            if hypot(p.x - start.x, p.y - start.y) > Self.far { fails() }
        case .ended:
            // They lift together; one that left before may have come back.
            if these.count < fingers.count { at = middle(fingers.filter { f in !these.contains { $0 === f } }); start = CGPoint(x: start.x + at.x - p.x, y: start.y + at.y - p.y); return }
            guard fingers.count == numberOfTouchesRequired, t - began <= Self.long else { return fails() }
            taps += 1
            if taps < numberOfTapsRequired { last = p; return within(Self.soon) }
            later?.invalidate()
            taps = 0
            begin(.ended)
        case .cancelled: fails()
        }
    }
}
@MainActor @preconcurrency open class UILongPressGestureRecognizer: UIGestureRecognizer {
    open var minimumPressDuration: TimeInterval = 0.5, allowableMovement: CGFloat = 10, numberOfTapsRequired = 0, numberOfTouchesRequired = 1
    public override init(target: Any?, action: Selector?) { super.init(target: target, action: action) }
    public override init?(coder: NSCoder) { super.init(coder: coder) }
    private var start = CGPoint.zero, at = CGPoint.zero, began: TimeInterval = 0
    /// Where those were that ended it.
    private var leaves = CGPoint.zero
    open override func location(in view: UIView?) -> CGPoint { state == .ended ? view?.convert(leaves, from: nil) ?? leaves : super.location(in: view) }
    private var going: Bool { state == .began || state == .changed }
    func together(_ step: Step, _ these: [UITouch], _ t: TimeInterval) {
        let p = middle(fingers)
        switch step {
        case .began:
            guard state == .possible else { return }
            if fingers.count > numberOfTouchesRequired || (these.map(\.tapCount).max() ?? 1) <= numberOfTapsRequired { return fails() }
            if fingers.count == these.count { (start, at, began) = (p, p, t) } else { (start, at) = (CGPoint(x: start.x + p.x - at.x, y: start.y + p.y - at.y), p) }
            guard fingers.count == numberOfTouchesRequired else { return }
            if minimumPressDuration <= 0 { return begin(.began) }
            later = Timer.inAnyMode(withTimeInterval: minimumPressDuration, repeats: false) { [weak self] _ in MainActor.assumeIsolated { if let self, self.state == .possible, !self.fingers.isEmpty { self.begin(.began); self.took() } } }
        case .moved:
            at = p
            if state == .possible { if hypot(p.x - start.x, p.y - start.y) > allowableMovement { fails() } else if fingers.count == numberOfTouchesRequired, t - began >= minimumPressDuration { begin(.began) } } else if going { state = .changed }
        case .ended, .cancelled:
            if state == .possible, step == .ended, these.count == fingers.count, fingers.count == numberOfTouchesRequired, t - began >= minimumPressDuration { begin(.began) }
            // One finger less than it takes is the end of it.
            guard fingers.count - these.count < numberOfTouchesRequired else { return }
            later?.invalidate()
            leaves = middle(these)
            state = going ? step == .ended ? .ended : .cancelled : .failed
        }
    }
    private func fails() { later?.invalidate(); state = .failed }
}
@_foreign public nonisolated struct UIScrollTypeMask: OptionSet, Sendable { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }; public static let discrete = Self(rawValue: 1), continuous = Self(rawValue: 2), all: Self = [.discrete, .continuous] }
@MainActor @preconcurrency open class UIPanGestureRecognizer: UIGestureRecognizer {
    open var minimumNumberOfTouches = 1, maximumNumberOfTouches = Int.max, allowedScrollTypesMask: UIScrollTypeMask = []
    var moved = CGPoint.zero, speed = CGPoint.zero, last = CGPoint.zero
    public override init(target: Any?, action: Selector?) { super.init(target: target, action: action) }
    public override init?(coder: NSCoder) { super.init(coder: coder) }
    open func translation(in view: UIView?) -> CGPoint { way(moved, in: view) }
    open func setTranslation(_ p: CGPoint, in view: UIView?) { moved = way(p, in: view) }
    open func velocity(in view: UIView?) -> CGPoint { way(speed, in: view) }
    /// Some views count from their right edge.
    private func way(_ p: CGPoint, in v: UIView?) -> CGPoint { v?.layer.isMirrored == true ? CGPoint(x: -p.x, y: p.y) : p }
    private var before = CGPoint.zero, step = CGPoint.zero, seen = CGPoint.zero, time: TimeInterval = 0
    /// When the finger had gone ten points. In a sheet it takes two pictures more until somebody has it, and it goes on from
    /// where the finger was in the one before: a sheet and what scrolls in it find out between them whose it is. A tenth of a
    /// second after the finger landed they know.
    private var far: TimeInterval?, landed: TimeInterval = 0
    func isLate(_ away: CGFloat, _ t: TimeInterval) -> Bool {
        if far == nil, away >= 9.6 { far = t }
        return far.map { t - $0 < 0.03 && t - landed < 0.105 } ?? true
    }
    /// One in what SwiftUI shows, with one finger that goes soon after it lands, is it a picture later and counts from there.
    /// What scrolls counts from where the finger was when it had gone far enough.
    @_spi(Modules) open var holdsBack: Bool { scroll.map { !$0.isInSheet } ?? (type(of: self) != UIScreenEdgePanGestureRecognizer.self) }
    private(set) var isHeld = false
    private func holds() {
        isHeld = true
        later = Timer.inAnyMode(withTimeInterval: 0.02, repeats: false) { [weak self] _ in MainActor.assumeIsolated { if let self, self.isHeld, self.state == .possible, !self.fingers.isEmpty { self.starts(); if self.state == .began { self.took() } } } }
    }
    private func starts() {
        later?.invalidate()
        (isHeld, moved) = (false, .zero)
        goes(.began)
        if state == .began { beginsLate() }
    }
    override func beginsLate() { if let scroll { scroll.taken() } }
    /// How far a finger goes before it is one, and whether only what it goes on from there counts.
    var least: CGFloat { 10 }
    var countsFromStep: Bool { false }
    /// Whether it goes a way that is one for this one.
    func fits(_ d: CGPoint) -> Bool { scroll.map { s in s.follows(d) && !isBeaten && fingers.allSatisfy(s.gets) } ?? true }
    open override var numberOfTouches: Int { state == .ended || state == .cancelled ? fingers.count { ![.ended, .cancelled].contains($0.phase) } : isNew ? fingers.count { $0.phase != .ended } : super.numberOfTouches }
    /// How far its fingers went, with what it takes to know that they do.
    @_spi(Modules) public var whole: CGPoint { gone }
    /// The middle of its fingers, how far that went, and since when.
    private var at = CGPoint.zero, gone = CGPoint.zero, began: TimeInterval = 0
    private var scroll: UIScrollView? { (view as? UIScrollView).flatMap { $0.panGestureRecognizer === self ? $0 : nil } }
    func lands(_ all: [UITouch], _ p: CGPoint) { guard let t = all.first?.timestamp else { return }; if let scroll { scroll.touched = scroll.goes.x || scroll.goes.y }; starts(p, t); (at, gone, last, moved, began, isHeld) = (p, .zero, p, .zero, t, false) }
    /// Another finger came, or one left: that moves nothing.
    private func settles(_ p: CGPoint) {
        let d = CGPoint(x: p.x - at.x, y: p.y - at.y)
        at = p
        last = CGPoint(x: last.x + d.x, y: last.y + d.y)
        seen = CGPoint(x: seen.x + d.x, y: seen.y + d.y)
    }
    func together(_ step: Step, _ these: [UITouch], _ t: TimeInterval) {
        var going: Bool { state == .began || state == .changed }
        func goes(to p: CGPoint) {
            let d = CGPoint(x: p.x - last.x, y: p.y - last.y)
            last = p
            moved = CGPoint(x: moved.x + d.x, y: moved.y + d.y)
            state = .changed
            if let scroll { scroll.dragged(by: scroll.own(d)) }
        }
        /// Whether it has gone far enough to be one: ten points to a side, or up or down.
        func tries(_ p: CGPoint, _ was: CGPoint) {
            if waits { last = p; return }
            if isHeld {
                // What lies in it has been held as long, and has it now.
                if scroll != nil, isBeaten { later?.invalidate(); isHeld = false; state = .failed; return }
                let d = CGPoint(x: p.x - last.x, y: p.y - last.y)
                last = p
                starts()
                if let scroll, state == .began { moved = d; scroll.dragged(by: scroll.own(d)) }
                return
            }
            let far = max(abs(gone.x), abs(gone.y))
            if scroll?.isInSheet == true, isLate(far, t) { last = p; return }
            guard far >= least, fingers.count >= minimumNumberOfTouches else { return }
            guard fits(gone) else { state = .failed; return }
            // It leaves out the ten points that it takes to know, both ways.
            func less(_ v: CGFloat) -> CGFloat { v < 0 ? min(0, v + 10) : max(0, v - 10) }
            moved = scroll?.isInSheet == true ? CGPoint(x: p.x - last.x, y: p.y - last.y) : countsFromStep ? CGPoint(x: gone.x - was.x, y: gone.y - was.y) : CGPoint(x: less(gone.x), y: less(gone.y))
            last = p
            if holdsBack, fingers.count == 1, t - began < 0.083, hypot(was.x, was.y) < 10 { may() ? holds() : (state = .failed); return }
            begin(.began)
            if waits { moved = .zero }
            if state == .began, let scroll { scroll.taken(); scroll.dragged(by: scroll.own(moved)) }
        }
        switch step {
        case .began:
            if fingers.count == these.count { lands(these, middle(these)) } else { settles(middle(fingers)) }
            guard state == .possible else { return }
            if fingers.count > maximumNumberOfTouches { state = .failed } else if fingers.count > these.count { tries(at, gone) }
        case .moved:
            let p = middle(fingers), was = gone
            sees(p, t)
            gone = CGPoint(x: gone.x + p.x - at.x, y: gone.y + p.y - at.y)
            at = p
            if isNew { last = p } else if going { goes(to: p) } else if state == .possible { tries(p, was) }
        case .ended, .cancelled:
            // One that leaves takes the middle with it.
            let rest = fingers.filter { f in !these.contains { $0 === f } }
            if !rest.isEmpty {
                let p = middle(rest)
                // Where the first one stays, that moves nothing.
                if rest.first === fingers.first { return settles(p) }
                gone = CGPoint(x: gone.x + p.x - at.x, y: gone.y + p.y - at.y)
                seen = CGPoint(x: seen.x + p.x - at.x, y: seen.y + p.y - at.y)
                at = p
                if going { goes(to: p) }
                return
            }
            scroll?.touched = false
            guard going else { state = .failed; return }
            if isNew { tells(); took() }
            state = step == .ended ? .ended : .cancelled
            scroll?.released(t - began > 0.03 ? scroll!.own(left()) : .zero)
        }
    }
    func starts(_ p: CGPoint, _ t: TimeInterval) { (speed, before, step, seen, time, far, landed) = (.zero, .zero, .zero, p, t, nil, t) }
    /// As fast as its last step, by a fifth, and for the rest as the one before.
    func sees(_ p: CGPoint, _ t: TimeInterval) {
        // What comes at the same moment is the same step; what comes with the landing is where it landed.
        guard t - time > 0.004 else { if speed == .zero, step == .zero { seen = p }; return }
        let now = CGPoint(x: (p.x - seen.x) / (t - time), y: (p.y - seen.y) / (t - time)), was = step == .zero ? now : step
        before = speed == .zero ? now : speed
        speed = CGPoint(x: 0.2 * now.x + 0.8 * was.x, y: 0.2 * now.y + 0.8 * was.y)
        (step, seen, time) = (now, p, t)
    }
    /// The speed that it leaves something with: that of its last steps, also where it has rested since.
    func left() -> CGPoint { CGPoint(x: 0.25 * speed.x + 0.75 * before.x, y: 0.25 * speed.y + 0.75 * before.y) }
}
/// One that comes in over an edge of the screen: what else pans waits until it isn't that.
@MainActor @preconcurrency open class UIScreenEdgePanGestureRecognizer: UIPanGestureRecognizer {
    open var edges: UIRectEdge = []
    public override init(target: Any?, action: Selector?) { super.init(target: target, action: action) }
    public override init?(coder: NSCoder) { super.init(coder: coder) }
    /// How far from the edge it may land.
    var near: CGFloat { 13 }
    /// The edges that it landed at.
    private var at: UIRectEdge = []
    override func lands(_ all: [UITouch], _ p: CGPoint) {
        super.lands(all, p)
        let r = view?.window?.bounds ?? .infinite
        at = []
        for (e, far) in [(UIRectEdge.left, p.x - r.minX), (.right, r.maxX - p.x), (.top, p.y - r.minY), (.bottom, r.maxY - p.y)] where edges.contains(e) && far < near { at.insert(e) }
        if at.isEmpty { state = .failed }
    }
    /// It may go along the edge a little more than away from it: 50 degrees are as good as 10, and 60 are too many.
    override func fits(_ d: CGPoint) -> Bool { [(UIRectEdge.left, d.x, d.y), (.right, -d.x, d.y), (.top, d.y, d.x), (.bottom, -d.y, d.x)].contains { at.contains($0.0) && $0.1 * 1.4 > abs($0.2) } }
    open override func shouldBeRequiredToFail(by other: UIGestureRecognizer) -> Bool { other is UIPanGestureRecognizer && !(other is UIScreenEdgePanGestureRecognizer) && !at.isEmpty && state == .possible }
}
@MainActor @preconcurrency open class UISwipeGestureRecognizer: UIGestureRecognizer {
    @_foreign public nonisolated struct Direction: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let right = Self(rawValue: 1), left = Self(rawValue: 2), up = Self(rawValue: 4), down = Self(rawValue: 8) }
    open var direction = Direction.right, numberOfTouchesRequired = 1
    private var start = CGPoint.zero, began: TimeInterval = 0
    /// How far it goes, and how soon: what takes longer may be shorter, a tenth with every tenth of a second.
    private static let far: CGFloat = 50, long = 0.5
    /// It says where it began, and nothing to who doesn't say in which view.
    open override func location(in view: UIView?) -> CGPoint { state == .ended ? view?.convert(start, from: nil) ?? .zero : super.location(in: view) }
    func together(_ step: Step, _ these: [UITouch], _ t: TimeInterval) {
        guard state == .possible else { return }
        let p = middle(fingers)
        switch step {
        case .began:
            if fingers.count > numberOfTouchesRequired { state = .failed; return }
            (start, began) = (p, t)
        case .moved:
            let d = CGPoint(x: p.x - start.x, y: p.y - start.y), least = Self.far * pow(0.9, CGFloat(t - began) * 10)
            // Each way that it may go: how far along, and how far off. It may go no further to a side, and not back.
            let ways: [(Direction, CGFloat, CGFloat)] = [(.right, d.x, d.y), (.left, -d.x, d.y), (.up, -d.y, d.x), (.down, d.y, d.x)].filter { direction.contains($0.0) && abs($0.2) <= least && $0.1 > -10 }
            if ways.isEmpty || t - began > Self.long { state = .failed } else if fingers.count == numberOfTouchesRequired, ways.contains(where: { $0.1 >= least }) { begin(.ended) }
        default: state = .failed
        }
    }
}
@MainActor @preconcurrency open class UIHoverGestureRecognizer: UIGestureRecognizer {
    public override init(target: Any?, action: Selector?) { super.init(target: target, action: action) }
    public override init?(coder: NSCoder) { super.init(coder: coder) }
    open var zOffset: CGFloat { 0 }
    open var altitudeAngle: CGFloat { .pi / 2 }
    open func azimuthAngle(in view: UIView?) -> CGFloat { 0 }
    open func azimuthUnitVector(in view: UIView?) -> CGVector { CGVector(dx: 1, dy: 0) }
    open var rollAngle: CGFloat { 0 }
}
