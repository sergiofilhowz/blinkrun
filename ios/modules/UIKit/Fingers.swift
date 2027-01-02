import CoreGraphics

// A finger on the glass: the view under it gets it, the recognizers of that view and of those around it look at it too, and
// the first of them to know what it is takes it from the view.

/// One finger from the moment it lands until it lifts.
@MainActor private final class Hold {
    let touch: UITouch, view: UIView, start: CGPoint, began: TimeInterval
    var recognizers: [UIGestureRecognizer], taken = false, landed = false, isLost = false, last: CGPoint, lastTime: TimeInterval
    init(_ t: UITouch, _ v: UIView, _ g: [UIGestureRecognizer], _ p: CGPoint) { (touch, view, recognizers, start, last, began, lastTime) = (t, v, g, p, p, t.timestamp, t.timestamp) }
    /// The scroll views that it is in, the outermost first, until when they keep the finger to themselves, and whether they let the view have it.
    private(set) lazy var boxes: [UIScrollView] = sequence(first: view, next: \.superview).dropFirst().compactMap { ($0 as? UIScrollView).flatMap { $0.isScrollEnabled ? $0 : nil } }.reversed()
    var wait: Timer?, asked = false, event: UIEvent?
    /// A recognizer wants the view to hear nothing before it knows.
    var isHeldBack: Bool { recognizers.contains { $0.delaysTouchesBegan && $0.state == .possible && ($0.isPending || $0.fingers.contains { $0 === touch }) } }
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
        let menu = Menus.now.flatMap { $0.window === self ? $0 : nil }
        if let menu { leave(to: menu, event) }
        if !moved.isEmpty { move(moved, event) }
        if !up.isEmpty { lift(up, event, cancelled: false) }
        if !off.isEmpty { lift(off, event, cancelled: true) }
        if let menu { for h in moved + up + off { menu.follows(h.touch) } }
    }
    /// Brings what is scrolled on this screen back to its top. Of several it is the uppermost one under the finger that isn't there yet, and one around another goes first.
    /// Whether there was one.
    @_spi(Fingers) public func clockTapped(_ x: CGFloat) -> Bool {
        var top = topmost, all: [UIScrollView] = []
        if let s = top?.seeks?.searchResultsController, s.viewIfLoaded?.isHidden == false { top = s }
        func look(_ v: UIView) {
            guard !v.isHidden, v.alpha > 0.01, v.convert(v.bounds, to: nil).intersects(bounds) else { return }
            if let s = v as? UIScrollView, s.scrollsToTop { all.append(s) }
            v.subviews.forEach(look)
        }
        top?.viewIfLoaded.map(look)
        if all.count == 1 { let one = all[0]; defer { one.goesToTop() }; return one.isBelowItsTop }
        func place(_ s: UIScrollView) -> CGRect { s.convert(s.bounds, to: nil) }
        let under = all.filter { s in let r = place(s); return s.isBelowItsTop && r.minX <= x && x < r.maxX }
        guard let one = under.enumerated().min(by: { (place($0.element).minY, $0.offset) < (place($1.element).minY, $1.offset) })?.element else { return false }
        one.goesToTop()
        return true
    }
    /// The fingers that are on the glass now
    var resting: [UITouch] { holds.map(\.touch).filter { $0.phase != .ended && $0.phase != .cancelled } }
    /// Fingers that are a menu's now are over for the view that they came down on, and nobody finds out any more what they would have been.
    func leave(to menu: MenuStage, _ event: UIEvent = UIEvent()) {
        let these = holds.filter { menu.has($0.touch) }
        for h in these {
            for g in h.recognizers where g.state == .possible { g.state = .failed }
            if !h.taken { h.taken = true; if h.landed { lose([h], event) } }
        }
        if !these.isEmpty { rests() }
    }
    /// The recognizers of these fingers, each with those that are its own.
    private func each(_ h: [Hold], _ f: (UIGestureRecognizer, [Hold]) -> Void) {
        var done: [UIGestureRecognizer] = []
        // The innermost view's first, and those of one in the order they were added, whichever finger they have.
        func place(_ h: Hold, _ g: UIGestureRecognizer) -> Int { h.touch.hears.firstIndex { $0 === g } ?? 0 }
        let all = h.count == 1 ? h[0].recognizers : h.flatMap { h in h.recognizers.map { ($0, place(h, $0)) } }.enumerated().sorted { ($0.element.1, $0.offset) < ($1.element.1, $1.offset) }.map(\.element.0)
        for g in all where !done.contains(where: { $0 === g }) {
            done.append(g)
            f(g, h.filter { $0.recognizers.contains { $0 === g } })
        }
    }
    /// The views of those that nobody took, each with its fingers. One that isn't for several has the first only.
    private func views(_ h: [Hold], _ f: (UIView, Set<UITouch>) -> Void) {
        var done: [UIView] = []
        for v in h.filter({ !$0.taken }).map(\.view) where !done.contains(where: { $0 === v }) { done.append(v); f(v, Set(h.filter { !$0.taken && $0.view === v }.map(\.touch))) }
    }
    /// How long a scroll view waits for a finger to go somewhere before what is in it hears of it
    private static let hold = 0.15
    /// Whether the scroll views let what is in them have this finger: all are asked, those further out first.
    private func asks(_ h: Hold) -> Bool {
        guard !h.asked else { return !h.taken }
        h.asked = true
        for box in h.boxes where !box.touchesShouldBegin([h.touch], with: h.event, in: h.view) { h.taken = true }
        return !h.taken
    }
    /// The view hears of fingers that came a while ago.
    private func begins(_ h: [Hold]) {
        let now = h.map { ($0.touch.step, $0.touch.time, $0.touch.now, $0.touch.before) }
        // Of then, and where they were then
        for one in h { (one.touch.step, one.touch.time, one.touch.now, one.touch.before, one.touch.told, one.landed) = (.began, one.began, one.start, one.start, one.view, true) }
        views(h) { $0.touchesBegan($1, with: h[0].event) }
        for (one, n) in zip(h, now) { (one.touch.step, one.touch.time, one.touch.now, one.touch.before) = n }
    }
    /// The scroll view has waited long enough, or the finger is gone already, which the view then hears with it.
    private func reaches(_ h: Hold) {
        guard h.wait != nil else { return }
        h.wait?.invalidate()
        h.wait = nil
        guard !h.taken, asks(h), !h.isHeldBack else { return }
        begins([h])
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
        let input = (named[k.keyCode] ?? k.charactersIgnoringModifiers).lowercased(), held = k.modifierFlags.subtracting([.alphaShift, .numericPad])
        for one in sequence(first: to, next: \.next) {
            for c in (one.keyCommands ?? []) + ((one as? UIViewController)?.ownCommands ?? []) where c.input?.lowercased() == input && c.modifierFlags.subtracting([.numericPad]) == held && !c.attributes.contains(.disabled) {
                // A field keeps its arrows and letters, unless the command asks to come first.
                if first is any UITextInput, held.subtracting(.shift).isEmpty, !c.wantsPriorityOverSystemBehavior, input != UIKeyCommand.inputEscape.lowercased() { continue }
                guard let action = c.action, let on = one.target(forAction: action, withSender: c) else { continue }
                return UIApplication.shared.sendAction(action, to: on, from: c, for: nil)
            }
        }
        // What the app has put into the bar of menus
        for c in MenuMaker.keys where c.input?.lowercased() == input && c.modifierFlags.subtracting([.numericPad]) == held && !c.attributes.contains(.disabled) {
            if let action = c.action, let on = to.target(forAction: action, withSender: c) { return UIApplication.shared.sendAction(action, to: on, from: c, for: nil) }
        }
        return false
    }
    private func type(_ p: UIPress) {
        guard let k = p.key else { return }
        let held = k.modifierFlags
        // What the one that has the keyboard has nothing for is for those around it.
        if held == .command, let a = ["c": "copy:", "x": "cut:", "v": "paste:"][k.charactersIgnoringModifiers.lowercased()], let to = first?.target(forAction: Selector(a), withSender: nil) as? UIResponder, to !== first || !(first is any UIKeyInput) { _ = UIApplication.shared.sendAction(Selector(a), to: to, from: nil, for: nil); return }
        if let input = first as? UIResponder & UITextInput, KeyMoves.take(k, in: input) { return }
        guard let input = first as? any UIKeyInput else { return }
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
        switch k.keyCode {
        case .keyboardDeleteOrBackspace: Writer.erases(in: input)
        case .keyboardReturnOrEnter, .keypadEnter: Writer.writes("\n", in: input)
        case .keyboardEscape: break
        case .keyboardTab: if !(first is UITextField) { Writer.writes("\t", in: input) }
        default: if !k.characters.isEmpty, !held.contains(.control) { Writer.writes(held.isEmpty && Keyboard.writesLarge ? k.characters.uppercased() : k.characters, in: input) }
        }
    }
    /// Who has a finger that lands. What moves by itself and stops for it has it already.
    private func land(_ touch: UITouch, _ event: UIEvent) -> Hold? {
        let p = touch.location(in: self)
        let found = hitTest(p, with: event)
        Menus.landed(p, in: self)
        guard let view = found else { return nil }
        touch.on = view
        var all: [UIGestureRecognizer] = []
        for v in sequence(first: view, next: \.superview) {
            // A scroll view follows the finger by a recognizer of its own.
            if let s = v as? UIScrollView { _ = s.pinchGestureRecognizer; _ = s.panGestureRecognizer; s.wasTouched = true }
            for g in v.hands ?? [] where g.isEnabled && g.allowedTouchTypes.contains(where: { $0.intValue == touch.type.rawValue }) && g.takes?(touch) != false && g.shouldReceive(event) && g.delegate?.gestureRecognizer(g, shouldReceive: touch) != false { all.append(g) }
        }
        touch.hears = all
        // What moves by itself stops for the finger, which has it from here on; what is in it hears nothing of that.
        if let moving = sequence(first: view, next: \.superview).lazy.compactMap({ $0 as? UIScrollView }).first(where: { $0.isDecelerating && $0.isScrollEnabled }) {
            let g = moving.panGestureRecognizer, two = moving.pinchGestureRecognizer, hold = Hold(touch, moving, (two.map { [$0] } ?? []) + [g], p)
            hold.taken = true
            touch.hears = hold.recognizers
            holds.append(hold)
            if let two { if two.fingers.isEmpty { two.begin() }; two.fingers.append(touch); two.together(.began, [touch], touch.timestamp) }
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
        // Who waits for whom is asked anew for each finger.
        for h in new { for a in h.recognizers { for b in h.recognizers where a !== b { a.asks(b) } } }
        show(new, event) { g, h in
            if g.fingers.isEmpty { g.begin() }
            g.fingers += h.map(\.touch)
            g.touchesBegan(Set(h.map(\.touch)), with: event)
            g.together(.began, h.map(\.touch))
        }
        for h in new {
            h.event = event
            // The second of two quick taps is known for what it is: nobody waits, and nobody is asked.
            if h.touch.taps > 1 { h.asked = true }
            guard !h.taken, !h.asked, h.boxes.contains(where: { $0.holdsBack(h.view) }) else { continue }
            h.wait = Timer.inAnyMode(withTimeInterval: Self.hold, repeats: false) { [weak self, weak h] _ in MainActor.assumeIsolated { if let self, let h { self.reaches(h) } } }
        }
        let now = new.filter { $0.wait == nil && asks($0) && !$0.isHeldBack }
        if !now.isEmpty { begins(now) }
    }
    private func move(_ moved: [Hold], _ event: UIEvent) {
        for h in moved {
            (h.last, h.lastTime) = (h.touch.location(in: self), h.touch.timestamp)
            // What went away is no tap either.
            if hypot(h.last.x - h.start.x, h.last.y - h.start.y) > 45 { h.touch.taps = 0 }
        }
        show(moved, event) { g, h in
            guard g.state != .failed else { return }
            g.touchesMoved(Set(h.map(\.touch)), with: event)
            g.together(.moved, h.map(\.touch))
        }
        views(moved.filter(\.landed)) { $0.touchesMoved($1, with: event) }
    }
    private func lift(_ up: [Hold], _ event: UIEvent, cancelled: Bool) {
        // What lasts is no tap.
        for h in up where h.touch.timestamp - h.began > 0.75 { h.touch.taps = 0 }
        // One that is gone before the scroll views knew is asked for now, also where a recognizer takes it then.
        if !cancelled { for h in up where h.wait != nil && !h.taken { _ = asks(h) } }
        show(up, event) { g, h in
            guard g.state != .failed else { return }
            let all = Set(h.map(\.touch))
            cancelled ? g.touchesCancelled(all, with: event) : g.touchesEnded(all, with: event)
            g.together(cancelled ? .cancelled : .ended, h.map(\.touch))
        }
        for h in up where !h.landed {
            if cancelled { h.taken = true }
            guard h.wait != nil else { continue }
            reaches(h)
            // Told of both at once, it hears of the end again if a recognizer waited for more: so it is at Apple's.
            if h.landed, !h.taken, isLate(h) { h.view.touchesEnded([h.touch], with: event) }
        }
        // While a recognizer waits for more, the view isn't told that its finger has lifted.
        let (late, now) = (up.filter { h in !cancelled && !h.taken && isLate(h) }, up.filter { h in cancelled || h.taken || !isLate(h) })
        ownLate += late
        views(now.filter(\.landed)) { cancelled ? $0.touchesCancelled($1, with: event) : $0.touchesEnded($1, with: event) }
        holds.removeAll { h in up.contains { $0 === h } }
        each(up) { g, h in g.fingers.removeAll { t in h.contains { $0.touch === t } }; if g.fingers.isEmpty { g.over() } }
    }
    private func isLate(_ h: Hold) -> Bool { !h.landed && h.isHeldBack || h.recognizers.contains { $0.delaysTouchesEnded && $0.isPending && $0.state == .possible } }
    /// What they waited for came, and it is a recognizer's finger, or it won't come.
    func frees() {
        for h in holds where !h.landed && !h.taken && h.asked && h.wait == nil && !h.isHeldBack { begins([h]) }
        guard !ownLate.isEmpty else { return }
        for h in ownLate as! [Hold] {
            let isTaken = h.recognizers.contains { [.began, .changed, .ended].contains($0.state) && $0.cancelsTouchesInView }
            guard isTaken || !isLate(h) else { continue }
            ownLate.removeAll { ($0 as! Hold) === h }
            if !h.landed { if isTaken { continue }; begins([h]) }
            h.touch.step = isTaken ? .cancelled : .ended
            isTaken ? h.view.touchesCancelled([h.touch], with: UIEvent()) : h.view.touchesEnded([h.touch], with: UIEvent())
        }
    }
    /// One that knows, or that failed, hears no more of its fingers. The next one that lands may be another for it.
    private func rests() {
        for g in holds.flatMap(\.recognizers) where !g.fingers.isEmpty && [.ended, .cancelled, .failed].contains(g.state) {
            for h in holds { h.recognizers.removeAll { $0 === g } }
            g.fingers = []
            g.over()
        }
    }
    /// All recognizers see the fingers, then those that know tell it, and then the views lose what these have taken.
    private func show(_ all: [Hold], _ event: UIEvent, _ f: (UIGestureRecognizer, [Hold]) -> Void) {
        var lost: [Hold] = []
        UIGestureRecognizer.together { each(all, f); lost = all.filter { decide($0) } }
        lose(lost, event)
        frees()
        rests()
    }
    private func lose(_ all: [Hold], _ event: UIEvent) {
        let lost = all.filter { !$0.isLost }
        for h in lost { h.isLost = true }
        let steps = lost.map(\.touch.step)
        // The fingers go on for the recognizer, and are over for the view.
        var done: [UIView] = []
        for h in lost { (h.touch.step, h.touch.told) = (.cancelled, nil) }
        for v in lost.map(\.view) where !done.contains(where: { $0 === v }) { done.append(v); v.touchesCancelled(Set(lost.filter { $0.view === v }.map(\.touch)), with: event) }
        for (h, step) in zip(lost, steps) { h.touch.step = step }
    }
    /// One that knows what this is stops the others, unless a delegate lets them go on together. Whether the view loses its finger.
    private func decide(_ h: Hold) -> Bool {
        guard let first = h.recognizers.first(where: { [.began, .changed, .ended].contains($0.state) }) else { return false }
        for other in h.recognizers where other !== first && other.state != .failed {
            if first.stops(other), !(other.state == .ended) { other.state = other.state == .possible ? .failed : .cancelled }
        }
        guard first.cancelsTouchesInView, !h.taken else { return false }
        h.taken = true
        return h.landed
    }
}

extension UIGestureRecognizer {
    enum Step { case began, moved, ended, cancelled }
    /// Whether it may be this, by its view, by the one under the finger and by its delegate.
    func may() -> Bool {
        if let under = fingers.first?.view, under !== view, !under.gestureRecognizerShouldBegin(self) { return false }
        return view?.gestureRecognizerShouldBegin(self) != false && delegate?.gestureRecognizerShouldBegin(self) != false
    }
    /// Whether another one of the same fingers is over once this one knows.
    fileprivate func stops(_ other: UIGestureRecognizer) -> Bool {
        // A scroll view is moved and made larger at once.
        if other.view === view, let s = view as? UIScrollView, s.isOwn(self), s.isOwn(other) { return false }
        let both = delegate?.gestureRecognizer(self, shouldRecognizeSimultaneouslyWith: other) == true || other.delegate?.gestureRecognizer(other, shouldRecognizeSimultaneouslyWith: self) == true
        return !both && canPrevent(other) && other.canBePrevented(by: self)
    }
    /// One further in has known it since this same step of the fingers.
    var isBeaten: Bool { fingers.first?.hears.prefix { $0 !== self }.contains { [.began, .changed].contains($0.state) && $0.stops(self) } ?? false }
    func begin() { if state != .possible { state = .possible } }
    func over() { guard !isPending else { return }; reset(); if state != .possible { state = .possible } }
    func middle(_ all: [UITouch]) -> CGPoint { let n = CGFloat(max(1, all.count)); return CGPoint(x: all.reduce(0) { $0 + $1.location(in: nil).x } / n, y: all.reduce(0) { $0 + $1.location(in: nil).y } / n) }
    /// It knew without a finger that does something: the others, and the view, learn of it.
    func took() { (view?.window ?? fingers.first?.window)?.took(self) }
    /// What those of the system make of all their fingers, which they follow as one.
    func together(_ step: Step, _ these: [UITouch]) {
        guard let t = these.first?.timestamp else { return }
        switch self {
        case let pan as UIPanGestureRecognizer: pan.together(step, these, t)
        case let tap as UITapGestureRecognizer: tap.together(step, these, t)
        case let long as UILongPressGestureRecognizer: long.together(step, these, t)
        case let swipe as UISwipeGestureRecognizer: swipe.together(step, these, t)
        case let two as TwoFingers: two.together(step, these, t)
        default: break
        }
    }
}
extension UIWindow {
    /// A recognizer knew by the time alone, with no finger moving.
    func took(_ g: UIGestureRecognizer) { lose(holds.filter { $0.recognizers.contains { $0 === g } && decide($0) }, UIEvent()); frees(); rests() }
    /// One that is just being told that it has its fingers, and for which the views must have lost them by then.
    func takes(_ g: UIGestureRecognizer) { lose(holds.filter { $0.taken && $0.landed && $0.recognizers.contains { $0 === g } }, UIEvent()) }
}
extension UITouch {
    /// How much of the glass a finger covers, where that was said of it
    @_spi(Modules) public var _wide: CGFloat? { (self as? Finger)?.wide }
}
/// Fingers for a test: an event with one of them, or with several that do the same at once.
@_spi(Fingers) public final class Finger: UITouch {
    private static var count = 0, all: [Finger] = []
    private weak var glass: UIWindow?
    /// Whose it is from where it landed until it lifts, wherever it goes. In a window without a scene there is no hour, and no glass around it.
    private let whose: Glass, start: CGPoint, isAtClock: Bool
    private var landed = 0.0
    /// How much of the glass it covers, where somebody says so
    var wide: CGFloat?
    public override var majorRadius: CGFloat { phase == .ended || phase == .cancelled ? 0 : wide ?? super.majorRadius }
    /// `straight`: to that window, which whoever sent it named, and not by way of the glass, whose edges and hour are the system's.
    public init(_ p: CGPoint, in window: UIWindow, taps: Int = 1, kind k: UITouch.TouchType = .direct, straight: Bool = false) { (glass, whose, start) = (window, UIApplication.shared.deaf > 0 ? .none : straight || window.windowScene == nil ? .app : Glass.owner(of: p), p); isAtClock = !straight && whose != .none && window.windowScene != nil && Glass.isAtClock(p); super.init(); kind = k; Self.count += 1; let p = window.inside(p); (now, before, self.taps, order) = (p, p, taps, Self.count) }
    private func go(_ p: CGPoint) { before = now; now = glass?.inside(p) ?? p }
    private func send(_ p: Phase, _ at: TimeInterval?) { Self.send([self], p, at) }
    private static func send(_ these: [Finger], _ p: Phase, _ at: TimeInterval?) {
        for f in these where f.isAtClock { f.system(p, at ?? ProcessInfo.processInfo.systemUptime) }
        let these = these.filter { $0.whose == .app }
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
    /// What the system makes of one of its own: a tap on the hour.
    private func system(_ p: Phase, _ t: TimeInterval) {
        if p == .began { landed = t }
        if p == .ended, t - landed < 0.5, let glass, hypot(now.x + glass.frame.minX - start.x, now.y + glass.frame.minY - start.y) < 10 { Glass.clockTapped(at: start) }
    }
    public static func down(_ f: [Finger], at t: TimeInterval? = nil) { send(f, .began, t) }
    public static func move(_ f: [(Finger, CGPoint)], at t: TimeInterval? = nil) { for (one, p) in f { one.go(p) }; send(f.map(\.0), .moved, t) }
    public static func up(_ f: [Finger], at t: TimeInterval? = nil) { send(f, .ended, t) }
    /// Each where it was last, which may be somewhere else than what was heard of it before.
    static func up(_ f: [(Finger, CGPoint)], at t: TimeInterval?) { for (one, p) in f { one.go(p) }; send(f.map(\.0), .ended, t) }
    /// When it was, if that isn't now.
    public func down(at t: TimeInterval? = nil) { send(.began, t) }
    public func move(to p: CGPoint, at t: TimeInterval? = nil) { go(p); send(.moved, t) }
    public func up(at t: TimeInterval? = nil) { send(.ended, t) }
    public func cancel() { send(.cancelled, nil) }
}
/// A key of a keyboard, for a test: down, and up again.
@_spi(Fingers) extension UIWindow {
    public func type(_ code: UIKeyboardHIDUsage, _ letters: String = "", holding: UIKeyModifierFlags = []) {
        let p = UIPress()
        p.at = first ?? self
        p.own = UIKey(keyCode: code, characters: letters, charactersIgnoringModifiers: letters.lowercased(), modifierFlags: holding)
        for step in [UIPress.Phase.began, .ended] { p.step = step; let e = UIPressesEvent(); e.presses = [p]; sendEvent(e) }
    }
}
