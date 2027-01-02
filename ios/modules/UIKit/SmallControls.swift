@_spi(Modules) import Foundation
import CoreGraphics

// Controls that are little more than a drawing: a stepper, the bar of a progress, the dots of pages, the well of a colour. Measured on
// Apple's simulator (iOS 27.2).

@MainActor @preconcurrency open class UIStepper: UIControl {
    public override init(frame: CGRect) { super.init(frame: CGRect(origin: frame.origin, size: Looks.stepperSize)) }
    public required init?(coder: NSCoder) { super.init(coder: coder); coder.nib?.read(self) }
    /// It is as large as it is, whatever it is told.
    open override var frame: CGRect { get { super.frame } set { super.frame = CGRect(origin: newValue.origin, size: Looks.stepperSize) } }
    private var now = 0.0, least = 0.0, most = 100.0
    open var value: Double { get { now } set { set(newValue) } }
    private func set(_ v: Double) { let v = max(least, min(most, v)); if v != now { now = v; setNeedsDisplay() } }
    /// One edge takes the other along.
    open var minimumValue: Double { get { least } set { least = newValue; most = max(most, newValue); set(now); setNeedsDisplay() } }
    open var maximumValue: Double { get { most } set { most = newValue; least = min(least, newValue); set(now); setNeedsDisplay() } }
    open var stepValue = 1.0, isContinuous = true, autorepeat = true
    open var wraps = false { didSet { setNeedsDisplay() } }
    private var less: Bool { wraps || now > least }
    private var more: Bool { wraps || now < most }
    open override var intrinsicContentSize: CGSize { Looks.stepperSize }
    open override func sizeThatFits(_ size: CGSize) -> CGSize { Looks.stepperSize }
    override var usualHug: UILayoutPriority { .defaultHigh }

    private func step(_ up: Bool) {
        guard up ? more : less else { return }
        let v = now + (up ? stepValue : -stepValue)
        now = wraps && v > most ? least : wraps && v < least ? most : max(least, min(most, v))
        setNeedsDisplay()
    }
    /// Held, it goes on by itself: first slowly, then faster.
    private var goesUp: Bool?, holds: Timer?, turns = 0, was = 0.0
    private func again(after t: TimeInterval) {
        let one = Timer(timeInterval: t, repeats: false) { [weak self] _ in MainActor.assumeIsolated {
            guard let self, let up = self.goesUp, self.isTouchInside else { return }
            self.turns += 1
            self.go(up)
            self.again(after: self.turns < 6 ? 0.5 : 0.1)
        } }
        holds = one
        RunLoop.main.add(one, forMode: .common)
    }
    private func go(_ up: Bool) { let v = now; step(up); if now != v, isContinuous { tell(.valueChanged, nil) } }
    open override func beginTracking(_ t: UITouch, with event: UIEvent?) -> Bool {
        let up = (t.location(in: self).x >= bounds.midX) != (effectiveUserInterfaceLayoutDirection == .rightToLeft)
        (goesUp, turns, was) = (up, 0, now)
        go(up)
        if autorepeat { again(after: 0.5) }
        return true
    }
    open override func endTracking(_ t: UITouch?, with event: UIEvent?) { stop(); if !isContinuous, now != was { tell(.valueChanged, event) } }
    open override func cancelTracking(with event: UIEvent?) { stop() }
    private func stop() { holds?.invalidate(); (holds, goesUp) = (nil, nil) }

    open override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) {
        let flip = effectiveUserInterfaceLayoutDirection == .rightToLeft
        if flip { list.save(); list.mirror(in: CGRect(origin: bounds.origin, size: Looks.stepperSize)) }
        // One that is off looks like one that is on.
        Looks.stepper(into: list, at: bounds.origin, less: less, more: more, traitCollection)
        if flip { list.restore() }
    }
    /// Pictures are kept and not shown: with any of them it looks as it does without.
    private var pictures: [String: UIImage] = [:]
    open func setDecrementImage(_ i: UIImage?, for s: State) { pictures["- \(s.rawValue)"] = i }
    open func decrementImage(for s: State) -> UIImage? { pictures["- \(s.rawValue)"] }
    open func setIncrementImage(_ i: UIImage?, for s: State) { pictures["+ \(s.rawValue)"] = i }
    open func incrementImage(for s: State) -> UIImage? { pictures["+ \(s.rawValue)"] }
    open func setBackgroundImage(_ i: UIImage?, for s: State) { pictures["\(s.rawValue)"] = i }
    open func backgroundImage(for s: State) -> UIImage? { pictures["\(s.rawValue)"] }
    open func setDividerImage(_ i: UIImage?, forLeftSegmentState l: State, rightSegmentState r: State) { pictures["\(l.rawValue) \(r.rawValue)"] = i }
    open func dividerImage(forLeftSegmentState l: State, rightSegmentState r: State) -> UIImage? { pictures["\(l.rawValue) \(r.rawValue)"] }
    open override var part: AskedPart? {
        // Each is half of it, also of one that is wider than it is drawn.
        func half(_ i: CGFloat, _ name: String, _ on: Bool) -> NSObject { AskedPiece(self, .button, String(system: name), name: accessibilityIdentifier.map { "\($0)-\(name)" } ?? name, mirrored(CGRect(x: i * bounds.width / 2, y: 0, width: bounds.width / 2, height: 32), in: CGRect(x: 0, y: 0, width: bounds.width, height: 32)), enabled: on) }
        return AskedPart(.stepper, [half(0, "Decrement", isEnabled && less), half(1, "Increment", isEnabled && more)])
    }
}

@MainActor @preconcurrency open class UIProgressView: UIView {
    @_foreign("UIProgressViewStyle") public nonisolated enum Style: Int, Sendable { case `default`, bar }
    public override init(frame: CGRect) { super.init(frame: frame); self.frame = frame }
    public convenience init(progressViewStyle s: Style) { self.init(frame: .zero); progressViewStyle = s; frame.size.width = 160 }
    private var high: CGFloat { progressViewStyle == .bar ? 8 / 3.0 : 4 }
    /// It is never higher than it is.
    open override var frame: CGRect { get { super.frame } set { super.frame = CGRect(x: newValue.minX, y: newValue.minY, width: newValue.width, height: high) } }
    /// Its upper end stays where constraints have it, which give it less than that.
    open override var bounds: CGRect { get { super.bounds } set { over = (high - newValue.height) / 2; super.bounds = CGRect(x: newValue.minX, y: newValue.minY, width: newValue.width, height: high) } }
    open override var center: CGPoint { get { super.center } set { super.center = CGPoint(x: newValue.x, y: newValue.y + over); over = 0 } }
    private var over: CGFloat = 0
    public required init?(coder: NSCoder) { super.init(coder: coder); coder.nib?.read(self) }
    open var progressViewStyle = Style.default { didSet { if progressViewStyle != oldValue { let f = frame; frame = f; invalidateIntrinsicContentSize(); setNeedsDisplay() } } }
    private var part_: Float = 0, chase = Chase(0, 16)
    open var progress: Float { get { part_ } set { setProgress(newValue, animated: false) } }
    open func setProgress(_ p: Float, animated: Bool) {
        part_ = max(0, min(1, p))
        if animated, window != nil, UIView.areAnimationsEnabled { chase.go(CGFloat(part_)) } else { chase.put(CGFloat(part_)) }
        setNeedsDisplay()
    }
    /// A colour takes the place of a picture that was there.
    open var progressTintColor: UIColor? { didSet { progressImage = nil; setNeedsDisplay() } }
    open var trackTintColor: UIColor? { didSet { trackImage = nil; setNeedsDisplay() } }
    /// Pictures fill their part, as high as the bar is, with square ends.
    open var progressImage: UIImage? { didSet { setNeedsDisplay(); invalidateIntrinsicContentSize() } }
    open var trackImage: UIImage? { didSet { setNeedsDisplay(); invalidateIntrinsicContentSize() } }
    private var observes: NSKeyValueObservation?
    open var observedProgress: Progress? {
        didSet { observes = observedProgress.map { p in p.observe(\.fractionCompleted, options: [.initial]) { [weak self] p, _ in let v = Float(p.fractionCompleted); DispatchQueue.main.async { self?.setProgress(v, animated: true) } } } }
    }
    open override var intrinsicContentSize: CGSize { CGSize(width: UIView.noIntrinsicMetric, height: progressViewStyle == .bar && progressImage == nil && trackImage == nil ? 5 / 3.0 : high) }
    open override func sizeThatFits(_ s: CGSize) -> CGSize { CGSize(width: s.width, height: high) }
    override var usualHug: UILayoutPriority { .defaultLow }
    override var speech: (label: String?, value: String?, traits: UIAccessibilityTraits)? { (String(system: "Progress"), String(systemPercent: Int((Double(part_) * 100).rounded())), .updatesFrequently) }
    open override var part: AskedPart? { AskedPart(.progressIndicator, [], frame: convert(bounds.insetBy(dx: 0, dy: -10), to: nil)) }
    open override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) {
        let t = traitCollection, flip = effectiveUserInterfaceLayoutDirection == .rightToLeft
        if flip { list.save(); list.mirror(in: bounds) }
        // That of a bar has no ground unless somebody gives it one.
        let isBar = progressViewStyle == .bar, part = chase.now(), ground = trackTintColor.map { Looks.ink($0, t) } ?? (isBar ? CGColor.clear : nil)
        if progressImage == nil, trackImage == nil { Looks.progress(into: list, in: bounds, part: part, tint: Looks.ink(progressTintColor ?? tintColor, t), track: ground, round: !isBar, t) } else {
            let tint = Looks.ink(tintColor, t)
            if let trackImage { trackImage.write(into: list, in: bounds, tint: tint) } else { Looks.progress(into: list, in: bounds, part: 0, tint: .clear, track: ground, round: !isBar, t) }
            if let progressImage { progressImage.write(into: list, in: CGRect(x: bounds.minX, y: bounds.minY, width: bounds.width * part, height: bounds.height), tint: tint) }
            else { Looks.progress(into: list, in: bounds, part: part, tint: Looks.ink(progressTintColor ?? tintColor, t), track: .clear, round: !isBar, t) }
        }
        if flip { list.restore() }
        if !chase.rests { Frame.moves = true }
    }
}

/// The round well that shows a colour. Pressed, it brings the system's screen for one.
@MainActor @preconcurrency open class UIColorWell: UIControl {
    public override init(frame: CGRect) { super.init(frame: frame) }
    public required init?(coder: NSCoder) { super.init(coder: coder) }
    open var title: String?, supportsAlpha = true
    open var selectedColor: UIColor? { didSet { setNeedsDisplay() } }
    open override var intrinsicContentSize: CGSize { CGSize(width: 28, height: 28) }
    open override func sizeThatFits(_ s: CGSize) -> CGSize { intrinsicContentSize }
    open override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) { Looks.well(into: list, in: bounds, selectedColor.map { Looks.ink($0, traitCollection) }) }
    open override func endTracking(_ t: UITouch?, with event: UIEvent?) { if isTouchInside { opens() } }
    open override func accessibilityActivate() -> Bool { opens(); return true }
    open var supportsEyedropper = true, maximumLinearExposure: CGFloat = 1
    private func opens() {
        let c = UIColorPickerViewController()
        (c.title, c.supportsAlpha, c.supportsEyedropper, c.maximumLinearExposure) = (title, supportsAlpha, supportsEyedropper, maximumLinearExposure)
        if let selectedColor { c.selectedColor = selectedColor }
        c.chose = { [weak self] in self?.selectedColor = $0; self?.sendActions(for: .valueChanged) }
        c.ofAWell()
        c.opens(in: window)
    }
    override var speech: (label: String?, value: String?, traits: UIAccessibilityTraits)? { (String(system: "Color"), selectedColor?.accessibilityName, .button) }
}

/// The dots of pages. A tap beside the one that is on goes a page that way.
@MainActor @preconcurrency open class UIPageControl: UIControl {
    @_foreign public nonisolated enum InteractionState: Int, Sendable { case none, discrete, continuous }
    @_foreign public nonisolated enum BackgroundStyle: Int, Sendable { case automatic, prominent, minimal }
    @_foreign public nonisolated enum Direction: Int, Sendable { case natural, leftToRight, rightToLeft, topToBottom, bottomToTop }
    public override init(frame: CGRect) { super.init(frame: frame) }
    public required init?(coder: NSCoder) { super.init(coder: coder); coder.nib?.read(self) }
    private var many = 0, now = 0, first = 0, own: [Int: UIImage] = [:], ownNow: [Int: UIImage] = [:]
    open var numberOfPages: Int { get { many } set { many = max(0, newValue); now = max(0, min(many - 1, now)); hides(); invalidateIntrinsicContentSize(); setNeedsDisplay() } }
    open var currentPage: Int { get { now } set { let old = now; now = max(0, min(many - 1, newValue)); setNeedsDisplay(); if now != old { progress?.turned(to: now) } } }
    open var hidesForSinglePage = false { didSet { hides() } }
    private func hides() { let h = hidesForSinglePage && many < 2 && !isOfPages; if h || oldHides { isHidden = h }; oldHides = h; setNeedsDisplay() }
    /// That of SwiftUI's pages: one that shows nothing is still there for a test, and pictures of several sizes all take the room of the widest.
    @_spi(Modules) public var isOfPages = false
    private var oldHides = false
    open var pageIndicatorTintColor: UIColor? { didSet { setNeedsDisplay() } }
    open var currentPageIndicatorTintColor: UIColor? { didSet { setNeedsDisplay() } }
    open var allowsContinuousInteraction = true
    open var backgroundStyle = BackgroundStyle.automatic { didSet { if backgroundStyle != oldValue { invalidateIntrinsicContentSize(); setNeedsDisplay() } } }
    /// What is kept free at its ends and its sides, where a ground may be.
    private var rims: (ends: CGFloat, sides: CGFloat) { backgroundStyle == .minimal ? (-8, 0) : (20, 16) }
    open private(set) var interactionState = InteractionState.none { didSet { if oldValue != interactionState { setNeedsDisplay() } } }
    open var direction = Direction.natural { didSet { invalidateIntrinsicContentSize(); setNeedsDisplay() } }
    open var preferredIndicatorImage: UIImage? { didSet { setNeedsDisplay() } }
    open var preferredCurrentPageIndicatorImage: UIImage? { didSet { setNeedsDisplay() } }
    open func setIndicatorImage(_ i: UIImage?, forPage p: Int) { own[p] = i; setNeedsDisplay() }
    open func indicatorImage(forPage p: Int) -> UIImage? { own[p] }
    open func setCurrentPageIndicatorImage(_ i: UIImage?, forPage p: Int) { ownNow[p] = i; setNeedsDisplay() }
    open func currentPageIndicatorImage(forPage p: Int) -> UIImage? { ownNow[p] }
    open var progress: UIPageControlProgress? { didSet { guard progress !== oldValue else { return }; oldValue?.control = nil; progress?.control = self; invalidateIntrinsicContentSize(); setNeedsDisplay() } }
    /// The dot of the page that is shown takes the room of two, where it says how far that is.
    private var longer: CGFloat { progress == nil ? 0 : Looks.dotRoom(traitCollection) + 8 }
    /// What stands for a page, if it isn't a dot. A symbol is small unless it says itself how large it is.
    private func picture(_ p: Int) -> UIImage? {
        guard let m = (p == now ? ownNow[p] ?? preferredCurrentPageIndicatorImage : nil) ?? own[p] ?? preferredIndicatorImage else { return nil }
        return m.isSymbolImage ? m.withConfiguration(UIImage.SymbolConfiguration(textStyle: .footnote, scale: .small).applying(m.symbolConfiguration)) : m
    }
    /// How much room each of these takes: as much as its picture has.
    private func rooms(_ pages: Range<Int>) -> [CGSize] {
        let room = Looks.dotRoom(traitCollection), usual = CGSize(width: room, height: room)
        if own.isEmpty, ownNow.isEmpty, preferredIndicatorImage == nil, preferredCurrentPageIndicatorImage == nil { return pages.map { _ in usual } }
        return pages.map { picture($0)?.size ?? usual }
    }
    func advances(to p: Int) { currentPage = p; tell(.valueChanged, nil) }
    open func size(forNumberOfPages n: Int) -> CGSize {
        guard n > 0 else { return .zero }
        let all = rooms(0..<n), long = all.reduce(0) { $0 + (stands ? $1.height : $1.width) + 8 } + rims.ends + longer, thick = all.reduce(0) { max($0, stands ? $1.width : $1.height) } + rims.sides
        return stands ? CGSize(width: thick, height: long) : CGSize(width: long, height: thick)
    }
    /// With more than eight it isn't any longer.
    open override var intrinsicContentSize: CGSize { size(forNumberOfPages: min(8, many)) }
    open override func sizeThatFits(_ s: CGSize) -> CGSize { intrinsicContentSize }
    private var stands: Bool { direction == .topToBottom || direction == .bottomToTop }
    private var turned: Bool { direction == .rightToLeft || direction == .bottomToTop || direction == .natural && effectiveUserInterfaceLayoutDirection == .rightToLeft }
    private func along(_ p: CGPoint) -> CGFloat { stands ? p.y : p.x }

    /// How many are seen, ten at most. The one that is on keeps two beside it on each side, as long as there are more.
    private func window() -> Int {
        let all = rooms(0..<many).map { stands ? $0.height : $0.width }, there = (stands ? bounds.height : bounds.width) - rims.ends - longer, widest = all.max() ?? 0
        let n = isOfPages && many < 10 ? max(1, Int(all.reduce(0) { $0 + $1 + 8 } / (widest + 8) + 0.01)) : min(many, 10, all.reduce(0) { $0 + $1 + 8 } < there + 0.1 ? many : max(1, Int(there / (widest + 8) + 0.01)))
        first = max(0, min(many - n, n > 4 ? min(max(first, now - (n - 3)), now - 2) : now - n / 2))
        return n
    }
    private func part(_ i: Int, _ n: Int) -> CGFloat {
        let d = min(first > 0 ? i : 2, first + n < many ? n - 1 - i : 2)
        // Where only a few are seen the last is not that small, and between two there is no room for it.
        return n < 3 ? 1 : n < 6 ? d == 0 ? 0.617 : 1 : d == 0 ? 0.446 : d == 1 ? 0.759 : 1
    }
    /// Where each of those that are seen is, from the left or the top, and how large what stands for it is
    private func spots(_ n: Int, _ scale: CGFloat) -> [(i: Int, size: CGSize, room: CGRect)] {
        func px(_ v: CGFloat) -> CGFloat { (v * scale).rounded() / scale }
        let all = rooms(first..<first + n), long = all.reduce(0) { $0 + (stands ? $1.height : $1.width) + 8 } - 8 + longer
        var at = px((stands ? bounds.midY : bounds.midX) - long / 2)
        return (0..<n).map { k in
            let i = turned ? n - 1 - k : k, s = all[i], room = (stands ? s.height : s.width) + (first + i == now ? longer : 0)
            defer { at += room + 8 }
            return (i, s, stands ? CGRect(x: px(bounds.midX - s.width / 2), y: at, width: s.width, height: room) : CGRect(x: at, y: px(bounds.midY - s.height / 2), width: room, height: s.height))
        }
    }
    open override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) {
        guard many > (hidesForSinglePage ? 1 : 0) else { return }
        let t = traitCollection, n = window(), plate = backgroundStyle == .prominent || backgroundStyle == .automatic && interactionState == .continuous
        // White ones can't be seen on a light ground of their own.
        let on = Looks.ink(currentPageIndicatorTintColor ?? .white, t), off = pageIndicatorTintColor.map { Looks.ink($0, t) } ?? (plate ? CGColor(gray: t.userInterfaceStyle == .dark ? 1 : 0, alpha: 0.25) : CGColor(gray: 1, alpha: 0.45))
        func px(_ v: CGFloat) -> CGFloat { (v * scale).rounded() / scale }
        let spots = spots(n, scale)
        if plate, let first = spots.first?.room, let last = spots.last?.room {
            let all = spots.reduce(first.union(last)) { $0.union($1.room) }, r = all.insetBy(dx: -(stands ? rims.sides / 2 : rims.ends / 2 + 4), dy: -(stands ? rims.ends / 2 + 4 : rims.sides / 2))
            list.backdrop(Looks.material(1, dark: t.userInterfaceStyle == .dark), in: Looks.capsule(CGRect(x: px(r.minX), y: px(r.minY), width: px(r.width), height: px(r.height))))
        }
        for (i, s, r) in spots {
            let page = first + i, isNow = page == now, ink = isNow ? on : off, part = part(i, n)
            if let m = picture(page) {
                // Of a picture only the shape is seen, in the colour of a dot.
                let w = s.width * part, h = s.height * part
                m.withRenderingMode(.alwaysTemplate).write(into: list, in: CGRect(x: r.midX - w / 2, y: r.midY - h / 2, width: w, height: h), tint: ink)
            } else if isNow, let progress {
                // As thick as a dot; of its own colour is as much as the page is along, which is a dot at the least.
                let less = min(r.width, r.height) * 0.107, r = r.insetBy(dx: less, dy: less), thin = min(r.width, r.height), w = thin + (max(r.width, r.height) - thin) * CGFloat(progress.currentProgress), shape = Looks.capsule(r)
                list.fill(shape, .color(off))
                list.save(); list.clip(shape)
                list.fill(Looks.capsule(stands ? CGRect(x: r.minX, y: turned ? r.maxY - w : r.minY, width: thin, height: w) : CGRect(x: turned ? r.maxX - w : r.minX, y: r.minY, width: w, height: thin)), .color(on))
                list.restore()
            } else { Looks.dot(into: list, r, ink, part: part) }
        }
    }
    private func go(_ p: Int) { let p = max(0, min(many - 1, p)); if p != now { currentPage = p; tell(.valueChanged, nil) } }
    private var from: CGFloat = 0, began = 0
    open override func beginTracking(_ t: UITouch, with event: UIEvent?) -> Bool { (from, began, interactionState) = (along(t.location(in: self)), now, .discrete); return true }
    open override func continueTracking(_ t: UITouch, with event: UIEvent?) -> Bool {
        guard allowsContinuousInteraction else { return true }
        let far = along(t.location(in: self)) - from
        if interactionState != .continuous, abs(far) < 10 { return true }
        interactionState = .continuous
        go(began + Int((far / (Looks.dotRoom(traitCollection) + 8)).rounded(.towardZero)) * (turned ? -1 : 1))
        return true
    }
    open override func endTracking(_ t: UITouch?, with event: UIEvent?) {
        if interactionState == .discrete, isTouchInside, let p = t?.location(in: self), let here = spots(window(), traitCollection.displayScale).first(where: { first + $0.i == now })?.room {
            // Beside the one that is on, on one side or the other; on that itself it does nothing.
            let p = along(p), (least, most) = stands ? (here.minY, here.maxY) : (here.minX, here.maxX)
            if p < least || p > most { go(now + ((p > most) != turned ? 1 : -1)) }
        }
        interactionState = .none
    }
    open override func cancelTracking(with event: UIEvent?) { interactionState = .none }
    override var speech: (label: String?, value: String?, traits: UIAccessibilityTraits)? { (nil, String(system: "page {0} of {1}", now + 1, many), .adjustable) }
    open override var part: AskedPart? { AskedPart(.pageIndicator, [], frame: convert(CGRect(x: 0, y: 0, width: bounds.width, height: bounds.height + 5), to: nil)) }
}
