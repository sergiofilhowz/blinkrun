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
    /// A key goes to a command that has it, then to who has the keyboard and to those around; what nobody takes is written.
    private func press(_ event: UIPressesEvent) {
        let to = first ?? rootViewController ?? self, all = Dictionary(grouping: event.allPresses) { $0.phase }
        if let p = all[.began]?.filter({ !command($0, to) }), !p.isEmpty {
            to.pressesBegan(Set(p), with: event)
            for one in event.left { type(one) }
        }
        if let p = all[.changed] { to.pressesChanged(Set(p), with: event); for one in p { type(one) } }
        if let p = all[.ended] { to.pressesEnded(Set(p), with: event) }
        if let p = all[.cancelled] { to.pressesCancelled(Set(p), with: event) }
    }
    private func command(_ p: UIPress, _ to: UIResponder) -> Bool {
        guard let k = p.key else { return false }
        let named: [UIKeyboardHIDUsage: String] = [.keyboardUpArrow: UIKeyCommand.inputUpArrow, .keyboardDownArrow: UIKeyCommand.inputDownArrow, .keyboardLeftArrow: UIKeyCommand.inputLeftArrow, .keyboardRightArrow: UIKeyCommand.inputRightArrow, .keyboardEscape: UIKeyCommand.inputEscape, .keyboardDeleteOrBackspace: "\u{8}", .keyboardReturnOrEnter: "\r", .keyboardTab: "\t"]
        let input = named[k.keyCode] ?? k.charactersIgnoringModifiers.lowercased(), held = k.modifierFlags.subtracting([.alphaShift, .numericPad])
        for one in sequence(first: to, next: \.next) {
            for c in one.keyCommands ?? [] where c.input?.lowercased() == input && c.modifierFlags.subtracting([.numericPad]) == held && !c.attributes.contains(.disabled) {
                // A field keeps its arrows and letters, unless the command asks to come first.
                if first is any UITextInput, held.subtracting(.shift).isEmpty, !c.wantsPriorityOverSystemBehavior, input != UIKeyCommand.inputEscape { continue }
                guard let action = c.action, let on = one.target(forAction: action, withSender: c) else { continue }
                return UIApplication.shared.sendAction(action, to: on, from: c, for: nil)
            }
        }
        return false
    }
    private func type(_ p: UIPress) {
        guard let k = p.key, let input = first as? any UIKeyInput else { return }
        let held = k.modifierFlags
        if held.contains(.command) {
            switch k.charactersIgnoringModifiers.lowercased() {
            case "c": first?.copy(nil)
            case "x": first?.cut(nil)
            case "v": first?.paste(nil)
            case "a": first?.selectAll(nil)
            case "z": held.contains(.shift) ? first?.undoManager?.redo() : first?.undoManager?.undo()
            default: break
            }
            return
        }
        func go(_ d: UITextLayoutDirection) {
            guard let input = input as? any UITextInput, let r = input.selectedTextRange else { return }
            let back = d == .left || d == .up
            if !r.isEmpty, !held.contains(.shift) { let p = back ? r.start : r.end; input.selectedTextRange = input.textRange(from: p, to: p); return }
            guard let p = input.position(from: back ? r.start : r.end, in: d, offset: 1) else { return }
            input.selectedTextRange = held.contains(.shift) ? input.textRange(from: back ? p : r.start, to: back ? r.end : p) : input.textRange(from: p, to: p)
        }
        switch k.keyCode {
        case .keyboardLeftArrow: go(.left)
        case .keyboardRightArrow: go(.right)
        case .keyboardUpArrow: go(.up)
        case .keyboardDownArrow: go(.down)
        case .keyboardDeleteOrBackspace: input.deleteBackward()
        case .keyboardReturnOrEnter, .keypadEnter: input.insertText("\n")
        case .keyboardEscape: break
        case .keyboardTab: if !(first is UITextField) { input.insertText("\t") }
        default: if !k.characters.isEmpty, !held.contains(.control) { input.insertText(k.characters) }
        }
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
        // What moves by itself stops for the finger, which has it from here on; what is in it hears nothing of that.
        if let moving = sequence(first: view, next: \.superview).lazy.compactMap({ $0 as? UIScrollView }).first(where: { $0.isDecelerating && $0.isScrollEnabled }) {
            let g = moving.panGestureRecognizer, hold = Hold(touch, moving, [g], p)
            hold.taken = true
            touch.hears = [g]
            holds.append(hold)
            if g.fingers.isEmpty { g.begin() }
            g.fingers.append(touch)
            g.follow(.began, touch, from: p, at: p, speed: .zero, held: 0)
            g.last = p
            g.state = .began
            moving.taken()
            return
        }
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
        guard first.cancelsTouchesInView, !h.taken else { return }
        h.taken = true
        guard h.touch.phase != .began else { return }
        // The finger goes on for the recognizer, and is over for the view.
        let step = h.touch.step
        h.touch.step = .cancelled
        h.view.touchesCancelled([h.touch], with: event)
        h.touch.step = step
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
            case .began where long.minimumPressDuration <= 0: begin(.began)
            case .began: later = Timer.scheduledTimer(withTimeInterval: long.minimumPressDuration, repeats: false) { [weak long] _ in MainActor.assumeIsolated { if let long, long.state == .possible, !long.fingers.isEmpty { long.state = long.may() ? .began : .failed; long.takeAway() } } }
            case .moved: if state == .possible, far > long.allowableMovement { state = .failed } else if state == .possible, held >= long.minimumPressDuration { begin(.began) } else if [.began, .changed].contains(state) { state = .changed }
            case .ended: later?.invalidate(); if state == .possible, held >= long.minimumPressDuration { begin(.began) }; state = [.began, .changed].contains(state) ? .ended : .failed
            case .cancelled: later?.invalidate(); state = [.began, .changed].contains(state) ? .cancelled : .failed
            }
        case let pan as UIPanGestureRecognizer:
            if step == .moved { pan.sees(p, touch.timestamp) } else if step == .began { pan.starts(p, touch.timestamp) }
            let scroll = (view as? UIScrollView).flatMap { $0.panGestureRecognizer === pan ? $0 : nil }
            switch step {
            case .began: pan.moved = .zero; pan.last = p
            case .moved:
                if state == .possible, scroll?.isInSheet == true, pan.isLate(far, touch.timestamp) { pan.last = p; return }
                if state == .possible, far >= 10 {
                    let d = CGPoint(x: p.x - start.x, y: p.y - start.y)
                    if let scroll, !scroll.follows(d) { state = .failed; return }
                    // What scrolls leaves out the ten points that it takes to know.
                    let part = scroll == nil ? 1 : 1 - 10 / far
                    pan.moved = scroll?.isInSheet == true ? CGPoint(x: p.x - pan.last.x, y: p.y - pan.last.y) : CGPoint(x: d.x * part, y: d.y * part)
                    pan.last = p
                    begin(.began)
                    if state == .began, let scroll { scroll.taken(); scroll.dragged(by: scroll.own(pan.moved)) }
                } else if [.began, .changed].contains(state) {
                    let d = CGPoint(x: p.x - pan.last.x, y: p.y - pan.last.y)
                    pan.last = p; pan.moved = CGPoint(x: pan.moved.x + d.x, y: pan.moved.y + d.y)
                    state = .changed
                    if let scroll { scroll.dragged(by: scroll.own(d)) }
                }
            case .ended, .cancelled:
                if [.began, .changed].contains(state) { state = step == .ended ? .ended : .cancelled; if let scroll { scroll.released(held > 0.03 ? scroll.own(pan.left()) : .zero) } } else { state = .failed }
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
/// Fingers for a test: an event with one of them.
@_spi(Fingers) public final class Finger: UITouch {
    private weak var glass: UIWindow?
    public init(_ p: CGPoint, in window: UIWindow, taps: Int = 1) { glass = window; super.init(); (now, before, self.taps) = (p, p, taps) }
    private func send(_ p: Phase, _ at: TimeInterval?) { step = p; time = at ?? ProcessInfo.processInfo.systemUptime; let e = UIEvent(); e.touches = [self]; glass?.sendEvent(e) }
    /// When it was, if that isn't now.
    public func down(at t: TimeInterval? = nil) { send(.began, t) }
    public func move(to p: CGPoint, at t: TimeInterval? = nil) { before = now; now = p; send(.moved, t) }
    public func up(at t: TimeInterval? = nil) { send(.ended, t) }
    public func cancel() { send(.cancelled, nil) }
}
/// A key of a keyboard, for a test: down, and up again.
@_spi(Fingers) extension UIWindow {
    public func type(_ code: UIKeyboardHIDUsage, _ letters: String = "", holding: UIKeyModifierFlags = []) {
        let p = UIPress()
        p.own = UIKey(keyCode: code, characters: letters, charactersIgnoringModifiers: letters.lowercased(), modifierFlags: holding)
        for step in [UIPress.Phase.began, .ended] { p.step = step; let e = UIPressesEvent(); e.presses = [p]; sendEvent(e) }
    }
}
