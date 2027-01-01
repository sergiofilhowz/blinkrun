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
        // Fingers that do the same at the same moment are told of together.
        let all = (event.allTouches ?? []).sorted { $0.order < $1.order }
        func those(_ p: UITouch.Phase) -> [Hold] { holds.filter { h in h.touch.phase == p && all.contains { $0 === h.touch } } }
        let new = all.filter { $0.phase == .began }.compactMap { land($0, event) }
        if !new.isEmpty { down(new, event) }
        let moved = those(.moved), up = those(.ended), off = those(.cancelled)
        if !moved.isEmpty { move(moved, event) }
        if !up.isEmpty { lift(up, event, cancelled: false) }
        if !off.isEmpty { lift(off, event, cancelled: true) }
    }
    /// The recognizers of these fingers, each with those that are its own.
    private func each(_ h: [Hold], _ f: (UIGestureRecognizer, [Hold]) -> Void) {
        var done: [UIGestureRecognizer] = []
        for g in h.flatMap(\.recognizers) where !done.contains(where: { $0 === g }) {
            done.append(g)
            f(g, h.filter { $0.recognizers.contains { $0 === g } })
        }
    }
    /// The views of those that nobody took, each with its fingers. One that isn't for several has the first only.
    private func views(_ h: [Hold], _ f: (UIView, Set<UITouch>) -> Void) {
        var done: [UIView] = []
        for v in h.filter({ !$0.taken }).map(\.view) where !done.contains(where: { $0 === v }) { done.append(v); f(v, Set(h.filter { !$0.taken && $0.view === v }.map(\.touch))) }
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
    /// Who has a finger that lands. What moves by itself and stops for it has it already.
    private func land(_ touch: UITouch, _ event: UIEvent) -> Hold? {
        let p = touch.location(in: self)
        guard let view = hitTest(p, with: event) else { return nil }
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
            g.lands([touch], p)
            g.last = p
            g.state = .began
            moving.taken()
            return nil
        }
        let hold = Hold(touch, view, all, p)
        hold.taken = !view.isMultipleTouchEnabled && holds.contains { $0.view === view }
        holds.append(hold)
        return hold
    }
    private func down(_ new: [Hold], _ event: UIEvent) {
        show(new, event) { g, h in
            if g.fingers.isEmpty { g.begin() }
            g.fingers += h.map(\.touch)
            g.touchesBegan(Set(h.map(\.touch)), with: event)
            g.together(.began, h.map(\.touch))
            for one in h { g.follow(.began, one.touch, from: one.start, at: one.last, held: 0) }
        }
        views(new) { $0.touchesBegan($1, with: event) }
    }
    private func move(_ moved: [Hold], _ event: UIEvent) {
        for h in moved { (h.last, h.lastTime) = (h.touch.location(in: self), h.touch.timestamp) }
        show(moved, event) { g, h in
            guard g.state != .failed else { return }
            g.touchesMoved(Set(h.map(\.touch)), with: event)
            g.together(.moved, h.map(\.touch))
            for one in h { g.follow(.moved, one.touch, from: one.start, at: one.last, held: one.lastTime - one.began) }
        }
        views(moved) { $0.touchesMoved($1, with: event) }
    }
    private func lift(_ up: [Hold], _ event: UIEvent, cancelled: Bool) {
        show(up, event) { g, h in
            guard g.state != .failed else { return }
            let all = Set(h.map(\.touch))
            cancelled ? g.touchesCancelled(all, with: event) : g.touchesEnded(all, with: event)
            g.together(cancelled ? .cancelled : .ended, h.map(\.touch))
            for one in h { g.follow(cancelled ? .cancelled : .ended, one.touch, from: one.start, at: one.touch.location(in: self), held: one.touch.timestamp - one.began) }
        }
        views(up) { cancelled ? $0.touchesCancelled($1, with: event) : $0.touchesEnded($1, with: event) }
        holds.removeAll { h in up.contains { $0 === h } }
        each(up) { g, h in g.fingers.removeAll { t in h.contains { $0.touch === t } }; if g.fingers.isEmpty { g.over() } }
    }
    /// All recognizers see the fingers, then those that know tell it, and then the views lose what these have taken.
    private func show(_ all: [Hold], _ event: UIEvent, _ f: (UIGestureRecognizer, [Hold]) -> Void) {
        var lost: [Hold] = []
        UIGestureRecognizer.together { each(all, f); lost = all.filter { decide($0) } }
        lose(lost, event)
    }
    private func lose(_ lost: [Hold], _ event: UIEvent) {
        let steps = lost.map(\.touch.step)
        // The fingers go on for the recognizer, and are over for the view.
        var done: [UIView] = []
        for h in lost { h.touch.step = .cancelled }
        for v in lost.map(\.view) where !done.contains(where: { $0 === v }) { done.append(v); v.touchesCancelled(Set(lost.filter { $0.view === v }.map(\.touch)), with: event) }
        for (h, step) in zip(lost, steps) { h.touch.step = step }
    }
    /// One that knows what this is stops the others, unless a delegate lets them go on together. Whether the view loses its finger.
    private func decide(_ h: Hold) -> Bool {
        guard let first = h.recognizers.first(where: { [.began, .changed, .ended].contains($0.state) }) else { return false }
        for other in h.recognizers where other !== first && other.state != .failed {
            let both = first.delegate?.gestureRecognizer(first, shouldRecognizeSimultaneouslyWith: other) == true || other.delegate?.gestureRecognizer(other, shouldRecognizeSimultaneouslyWith: first) == true
            if !both, first.canPrevent(other), other.canBePrevented(by: first), !(other.state == .ended) { other.state = other.state == .possible ? .failed : .cancelled }
        }
        guard first.cancelsTouchesInView, !h.taken else { return false }
        h.taken = true
        return h.touch.phase != .began
    }
}

extension UIGestureRecognizer {
    enum Step { case began, moved, ended, cancelled }
    /// Whether it may be this, by its delegate and by those that must fail before it.
    func may() -> Bool { view?.gestureRecognizerShouldBegin(self) != false && delegate?.gestureRecognizerShouldBegin(self) != false && mustFail.allSatisfy { $0.state == .failed || !$0.isEnabled || $0.fingers.isEmpty } }
    func begin() { if state != .possible { state = .possible } }
    func begin(_ s: State) { state = may() ? s : .failed }
    func over() { reset(); if state != .possible { state = .possible } }
    /// What those of the system make of all their fingers, which they follow as one.
    func together(_ step: Step, _ these: [UITouch]) {
        guard let t = these.first?.timestamp else { return }
        switch self {
        case let pan as UIPanGestureRecognizer: pan.together(step, these, t)
        case let two as TwoFingers: two.together(step, these, t)
        default: break
        }
    }
    /// What the recognizers of the system make of a finger. One of an app's own has its `touchesBegan` and the like.
    func follow(_ step: Step, _ touch: UITouch, from start: CGPoint, at p: CGPoint, held: TimeInterval) {
        let far = hypot(p.x - start.x, p.y - start.y)
        switch self {
        case let tap as UITapGestureRecognizer:
            if step == .moved, far > 10 || step == .cancelled || step == .began, fingers.count > tap.numberOfTouchesRequired { state = .failed }
            if step == .ended, state == .possible { if fingers.count == tap.numberOfTouchesRequired, touch.tapCount >= tap.numberOfTapsRequired { begin(.ended) } else { state = .failed } }
        case let long as UILongPressGestureRecognizer:
            switch step {
            case .began where long.minimumPressDuration <= 0: begin(.began)
            case .began: later = Timer.scheduledTimer(withTimeInterval: long.minimumPressDuration, repeats: false) { [weak long] _ in MainActor.assumeIsolated { if let long, long.state == .possible, !long.fingers.isEmpty { long.state = long.may() ? .began : .failed; long.takeAway() } } }
            case .moved: if state == .possible, far > long.allowableMovement { state = .failed } else if state == .possible, held >= long.minimumPressDuration { begin(.began) } else if [.began, .changed].contains(state) { state = .changed }
            case .ended: later?.invalidate(); if state == .possible, held >= long.minimumPressDuration { begin(.began) }; state = [.began, .changed].contains(state) ? .ended : .failed
            case .cancelled: later?.invalidate(); state = [.began, .changed].contains(state) ? .cancelled : .failed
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
    func took(_ g: UIGestureRecognizer) { lose(holds.filter { $0.recognizers.contains { $0 === g } && decide($0) }, UIEvent()) }
}
/// Fingers for a test: an event with one of them, or with several that do the same at once.
@_spi(Fingers) public final class Finger: UITouch {
    private static var count = 0, all: [Finger] = []
    private weak var glass: UIWindow?
    public init(_ p: CGPoint, in window: UIWindow, taps: Int = 1) { glass = window; super.init(); Self.count += 1; (now, before, self.taps, order) = (p, p, taps, Self.count) }
    private func send(_ p: Phase, _ at: TimeInterval?) { Self.send([self], p, at) }
    private static func send(_ these: [Finger], _ p: Phase, _ at: TimeInterval?) {
        if p == .began { all += these }
        for f in these { f.step = p; f.time = at ?? ProcessInfo.processInfo.systemUptime }
        for w in these.reduce(into: [UIWindow]()) { l, f in if let g = f.glass, !l.contains(where: { $0 === g }) { l.append(g) } } {
            let e = UIEvent(), here = all.filter { $0.glass === w }
            // The others that are on the glass are in it too, and rest.
            for f in here where !these.contains(where: { $0 === f }) { f.step = .stationary }
            e.touches = Set(here)
            w.sendEvent(e)
        }
        if p == .ended || p == .cancelled { all.removeAll { f in these.contains { $0 === f } } }
    }
    public static func down(_ f: [Finger], at t: TimeInterval? = nil) { send(f, .began, t) }
    public static func move(_ f: [(Finger, CGPoint)], at t: TimeInterval? = nil) { for (one, p) in f { one.before = one.now; one.now = p }; send(f.map(\.0), .moved, t) }
    public static func up(_ f: [Finger], at t: TimeInterval? = nil) { send(f, .ended, t) }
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
