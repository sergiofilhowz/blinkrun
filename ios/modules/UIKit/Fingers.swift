import CoreGraphics

// A finger on the glass: the view under it gets it, the recognizers of that view and of those around it look at it too, and
// the first of them to know what it is takes it from the view.

/// One finger from the moment it lands until it lifts.
@MainActor private final class Hold {
    let touch: UITouch, view: UIView, start: CGPoint, began: TimeInterval
    var recognizers: [UIGestureRecognizer], taken = false, last: CGPoint, lastTime: TimeInterval
    init(_ t: UITouch, _ v: UIView, _ g: [UIGestureRecognizer], _ p: CGPoint) { (touch, view, recognizers, start, last, began, lastTime) = (t, v, g, p, p, t.timestamp, t.timestamp) }
}
extension UIWindow {
    func deliver(_ event: UIEvent) {
        if let keys = event as? UIPressesEvent { return press(keys) }
        for touch in event.allTouches ?? [] {
            switch touch.phase {
            case .began: land(touch, event)
            case .moved, .stationary: holds.first { $0.touch === touch }.map { move($0, event) }
            case .ended, .cancelled: holds.first { $0.touch === touch }.map { lift($0, event, cancelled: touch.phase == .cancelled) }
            default: break
            }
        }
    }
    private var holds: [Hold] { get { ownHolds as! [Hold] } set { ownHolds = newValue } }
    private func press(_ event: UIPressesEvent) {
        let to = first ?? rootViewController ?? self
        let all = Dictionary(grouping: event.allPresses) { $0.phase }
        if let p = all[.began] { to.pressesBegan(Set(p), with: event) }
        if let p = all[.changed] { to.pressesChanged(Set(p), with: event) }
        if let p = all[.ended] { to.pressesEnded(Set(p), with: event) }
        if let p = all[.cancelled] { to.pressesCancelled(Set(p), with: event) }
    }
    private func land(_ touch: UITouch, _ event: UIEvent) {
        let p = touch.location(in: self)
        guard let view = hitTest(p, with: event) else { return }
        touch.on = view
        var all: [UIGestureRecognizer] = []
        for v in sequence(first: view, next: \.superview) {
            // A scroll view follows the finger by a recognizer of its own.
            if let s = v as? UIScrollView { _ = s.panGestureRecognizer }
            for g in v.gestureRecognizers ?? [] where g.isEnabled && g.shouldReceive(event) && g.delegate?.gestureRecognizer(g, shouldReceive: touch) != false { all.append(g) }
        }
        touch.hears = all
        let hold = Hold(touch, view, all, p)
        holds.append(hold)
        for g in all { if g.fingers.isEmpty { g.begin() }; g.fingers.append(touch); g.touchesBegan([touch], with: event); g.follow(.began, touch, from: p, at: p, speed: .zero, held: 0) }
        decide(hold, event)
        if !hold.taken { view.touchesBegan([touch], with: event) }
    }
    private func move(_ h: Hold, _ event: UIEvent) {
        let p = h.touch.location(in: self), t = h.touch.timestamp, dt = max(0.001, t - h.lastTime), speed = CGPoint(x: (p.x - h.last.x) / dt, y: (p.y - h.last.y) / dt)
        (h.last, h.lastTime) = (p, t)
        for g in h.recognizers where g.state != .failed { g.touchesMoved([h.touch], with: event); g.follow(.moved, h.touch, from: h.start, at: p, speed: speed, held: t - h.began) }
        decide(h, event)
        if !h.taken { h.view.touchesMoved([h.touch], with: event) }
    }
    private func lift(_ h: Hold, _ event: UIEvent, cancelled: Bool) {
        let p = h.touch.location(in: self), t = h.touch.timestamp
        for g in h.recognizers where g.state != .failed {
            cancelled ? g.touchesCancelled([h.touch], with: event) : g.touchesEnded([h.touch], with: event)
            g.follow(cancelled ? .cancelled : .ended, h.touch, from: h.start, at: p, speed: .zero, held: t - h.began)
        }
        decide(h, event)
        if !h.taken { cancelled ? h.view.touchesCancelled([h.touch], with: event) : h.view.touchesEnded([h.touch], with: event) }
        holds.removeAll { $0 === h }
        for g in h.recognizers { g.fingers.removeAll { $0 === h.touch }; if g.fingers.isEmpty { g.over() } }
    }
    /// One that knows what this is stops the others, unless a delegate lets them go on together.
    private func decide(_ h: Hold, _ event: UIEvent) {
        guard let first = h.recognizers.first(where: { [.began, .changed, .ended].contains($0.state) }) else { return }
        for other in h.recognizers where other !== first && other.state != .failed {
            let both = first.delegate?.gestureRecognizer(first, shouldRecognizeSimultaneouslyWith: other) == true || other.delegate?.gestureRecognizer(other, shouldRecognizeSimultaneouslyWith: first) == true
            if !both, first.canPrevent(other), other.canBePrevented(by: first), !(other.state == .ended) { other.state = other.state == .possible ? .failed : .cancelled }
        }
        if first.cancelsTouchesInView, !h.taken { h.taken = true; if h.touch.phase != .began { h.view.touchesCancelled([h.touch], with: event) } }
    }
}

extension UIGestureRecognizer {
    enum Step { case began, moved, ended, cancelled }
    /// Whether it may be this, by its delegate and by those that must fail before it.
    func may() -> Bool { view?.gestureRecognizerShouldBegin(self) != false && delegate?.gestureRecognizerShouldBegin(self) != false && mustFail.allSatisfy { $0.state == .failed || !$0.isEnabled || $0.fingers.isEmpty } }
    func begin() { if state != .possible { state = .possible } }
    func over() { reset(); if state != .possible { state = .possible } }
    /// What the recognizers of the system make of a finger. One of an app's own has its `touchesBegan` and the like.
    func follow(_ step: Step, _ touch: UITouch, from start: CGPoint, at p: CGPoint, speed: CGPoint, held: TimeInterval) {
        let far = hypot(p.x - start.x, p.y - start.y)
        func begin(_ s: State) { state = may() ? s : .failed }
        switch self {
        case let tap as UITapGestureRecognizer:
            if step == .moved, far > 10 || step == .cancelled { state = .failed }
            if step == .ended, state == .possible { if fingers.count >= tap.numberOfTouchesRequired, touch.tapCount >= tap.numberOfTapsRequired { begin(.ended) } else { state = .failed } }
        case let long as UILongPressGestureRecognizer:
            switch step {
            case .began: later = Timer.scheduledTimer(withTimeInterval: long.minimumPressDuration, repeats: false) { [weak long] _ in MainActor.assumeIsolated { if let long, long.state == .possible, !long.fingers.isEmpty { long.state = long.may() ? .began : .failed; long.takeAway() } } }
            case .moved: if state == .possible, far > long.allowableMovement { state = .failed } else if state == .possible, held >= long.minimumPressDuration { begin(.began) } else if [.began, .changed].contains(state) { state = .changed }
            case .ended: later?.invalidate(); if state == .possible, held >= long.minimumPressDuration { begin(.began) }; state = [.began, .changed].contains(state) ? .ended : .failed
            case .cancelled: later?.invalidate(); state = [.began, .changed].contains(state) ? .cancelled : .failed
            }
        case let pan as UIPanGestureRecognizer:
            pan.speed = speed
            let scroll = (view as? UIScrollView).flatMap { $0.panGestureRecognizer === pan ? $0 : nil }
            switch step {
            case .began: pan.moved = .zero
            case .moved:
                if state == .possible, far >= 10 {
                    if let scroll, !scroll.follows(CGPoint(x: p.x - start.x, y: p.y - start.y)) { state = .failed; return }
                    pan.last = p; pan.moved = scroll == nil ? CGPoint(x: p.x - start.x, y: p.y - start.y) : .zero
                    begin(.began)
                    if state == .began { scroll?.dragged(by: .zero, .began) }
                } else if [.began, .changed].contains(state) {
                    let d = CGPoint(x: p.x - pan.last.x, y: p.y - pan.last.y)
                    pan.last = p; pan.moved = CGPoint(x: pan.moved.x + d.x, y: pan.moved.y + d.y)
                    state = .changed
                    scroll?.dragged(by: d, .moved)
                }
            case .ended, .cancelled:
                if [.began, .changed].contains(state) { state = step == .ended ? .ended : .cancelled; scroll?.dragged(by: .zero, .ended) } else { state = .failed }
            }
        case let swipe as UISwipeGestureRecognizer:
            if step == .moved, state == .possible, far > 50 {
                let d = CGPoint(x: p.x - start.x, y: p.y - start.y), way: UISwipeGestureRecognizer.Direction = abs(d.x) > abs(d.y) ? (d.x > 0 ? .right : .left) : (d.y > 0 ? .down : .up)
                swipe.direction.contains(way) ? begin(.ended) : (state = .failed)
            } else if step != .moved, step != .began, state == .possible { state = .failed }
        default: break
        }
    }
    private func takeAway() { (view?.window ?? fingers.first?.window)?.took(self) }
}
extension UIWindow {
    /// A recognizer knew by the time alone, with no finger moving.
    func took(_ g: UIGestureRecognizer) { for h in holds where h.recognizers.contains(where: { $0 === g }) { let e = UIEvent(); decide(h, e) } }
}
extension UIScrollView {
    func follows(_ d: CGPoint) -> Bool {
        guard isScrollEnabled else { return false }
        let i = adjustedContentInset, wide = contentSize.width + i.left + i.right > bounds.width + 0.5 || alwaysBounceHorizontal, tall = contentSize.height + i.top + i.bottom > bounds.height + 0.5 || alwaysBounceVertical
        return abs(d.x) > abs(d.y) ? wide : tall
    }
    /// The content goes with the finger, and stops at its ends.
    func dragged(by d: CGPoint, _ step: UIGestureRecognizer.Step) {
        switch step {
        case .began: hand = true; delegate?.scrollViewWillBeginDragging(self); if keyboardDismissMode == .onDrag { _ = window?.first?.resignFirstResponder() }
        case .moved:
            let i = adjustedContentInset
            var to = CGPoint(x: contentOffset.x - d.x, y: contentOffset.y - d.y)
            to.x = max(-i.left, min(to.x, max(-i.left, contentSize.width + i.right - bounds.width))); to.y = max(-i.top, min(to.y, max(-i.top, contentSize.height + i.bottom - bounds.height)))
            if to != contentOffset { contentOffset = to }
        default: hand = false; delegate?.scrollViewDidEndDragging(self, willDecelerate: false)
        }
    }
}
/// Fingers for a test: an event with one of them.
@_spi(Fingers) public final class Finger: UITouch {
    private weak var glass: UIWindow?
    public init(_ p: CGPoint, in window: UIWindow, taps: Int = 1) { glass = window; super.init(); (now, before, self.taps) = (p, p, taps) }
    private func send(_ p: Phase) { step = p; time = ProcessInfo.processInfo.systemUptime; let e = UIEvent(); e.touches = [self]; glass?.sendEvent(e) }
    public func down() { send(.began) }
    public func move(to p: CGPoint) { before = now; now = p; send(.moved) }
    public func up() { send(.ended) }
    public func cancel() { send(.cancelled) }
}
