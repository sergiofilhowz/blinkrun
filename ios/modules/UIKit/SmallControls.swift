import CoreGraphics

// Controls that are little more than a drawing: a stepper, the bar of a progress, the dots of pages, the well of a colour. Measured on
// Apple's simulator (iOS 27.2).

@MainActor @preconcurrency open class UIStepper: UIControl {
    public override init(frame: CGRect) { super.init(frame: CGRect(origin: frame.origin, size: Looks.stepperSize)) }
    public required init?(coder: NSCoder) { super.init(coder: coder) }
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
        let up = (t.location(in: self).x >= 47) != (effectiveUserInterfaceLayoutDirection == .rightToLeft)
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
    open func setDecrementImage(_ i: UIImage?, for s: State) { unready("the pictures of a stepper") }
    open func setIncrementImage(_ i: UIImage?, for s: State) { unready("the pictures of a stepper") }
    open func setBackgroundImage(_ i: UIImage?, for s: State) { unready("the pictures of a stepper") }
    open func setDividerImage(_ i: UIImage?, forLeftSegmentState l: State, rightSegmentState r: State) { unready("the pictures of a stepper") }
    open override var part: AskedPart? {
        func half(_ x: CGFloat, _ name: String, _ on: Bool) -> NSObject { AskedPiece(self, .button, name, name: name, CGRect(x: x, y: 0, width: 47, height: 32), enabled: on) }
        return AskedPart(.stepper, [half(0, "Decrement", isEnabled && less), half(47, "Increment", isEnabled && more)])
    }
}

@MainActor @preconcurrency open class UIProgressView: UIView {
    @_foreign("UIProgressViewStyle") public nonisolated enum Style: Int, Sendable { case `default`, bar }
    public override init(frame: CGRect) { super.init(frame: frame); self.frame = frame }
    public convenience init(progressViewStyle s: Style) { self.init(frame: .zero); progressViewStyle = s; frame.size.width = 160 }
    private var high: CGFloat { progressViewStyle == .bar ? 8 / 3.0 : 4 }
    /// It is never higher than it is.
    open override var frame: CGRect { get { super.frame } set { super.frame = CGRect(x: newValue.minX, y: newValue.minY, width: newValue.width, height: high) } }
    public required init?(coder: NSCoder) { super.init(coder: coder) }
    open var progressViewStyle = Style.default { didSet { if progressViewStyle != oldValue { let f = frame; frame = f; invalidateIntrinsicContentSize(); setNeedsDisplay() } } }
    private var part_: Float = 0, chase = Chase(0, 16)
    open var progress: Float { get { part_ } set { setProgress(newValue, animated: false) } }
    open func setProgress(_ p: Float, animated: Bool) {
        part_ = max(0, min(1, p))
        if animated, window != nil, UIView.areAnimationsEnabled { chase.go(CGFloat(part_)) } else { chase.put(CGFloat(part_)) }
        setNeedsDisplay()
    }
    open var progressTintColor: UIColor? { didSet { setNeedsDisplay() } }
    open var trackTintColor: UIColor? { didSet { setNeedsDisplay() } }
    open var progressImage: UIImage? { didSet { if progressImage != nil { unready("the pictures of a progress bar") } } }
    open var trackImage: UIImage? { didSet { if trackImage != nil { unready("the pictures of a progress bar") } } }
    private var observes: NSKeyValueObservation?
    open var observedProgress: Progress? {
        didSet { observes = observedProgress.map { p in p.observe(\.fractionCompleted, options: [.initial]) { [weak self] p, _ in let v = Float(p.fractionCompleted); DispatchQueue.main.async { self?.setProgress(v, animated: true) } } } }
    }
    open override var intrinsicContentSize: CGSize { CGSize(width: UIView.noIntrinsicMetric, height: progressViewStyle == .bar ? 5 / 3.0 : 4) }
    open override func sizeThatFits(_ s: CGSize) -> CGSize { CGSize(width: s.width, height: high) }
    override var usualHug: UILayoutPriority { .defaultLow }
    override var speech: (label: String?, value: String?, traits: UIAccessibilityTraits)? { ("Progress", "\(Int((Double(part_) * 100).rounded()))%", .updatesFrequently) }
    open override var part: AskedPart? { AskedPart(.progressIndicator, [], frame: convert(bounds.insetBy(dx: 0, dy: -10), to: nil)) }
    open override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) {
        let t = traitCollection, flip = effectiveUserInterfaceLayoutDirection == .rightToLeft
        if flip { list.save(); list.mirror(in: bounds) }
        Looks.progress(into: list, in: bounds, part: chase.now(), tint: Looks.ink(progressTintColor ?? tintColor, t), track: trackTintColor.map { Looks.ink($0, t) }, round: progressViewStyle == .default, t)
        if flip { list.restore() }
        if !chase.rests { Frame.moves = true }
    }
}

/// The round well that shows a colour. Pressed, Apple's brings its colours, which ours has not.
@MainActor @preconcurrency open class UIColorWell: UIControl {
    public override init(frame: CGRect) { super.init(frame: frame == .zero ? CGRect(x: 0, y: 0, width: 28, height: 28) : frame) }
    public required init?(coder: NSCoder) { super.init(coder: coder) }
    open var title: String?, supportsAlpha = true
    open var selectedColor: UIColor? { didSet { setNeedsDisplay() } }
    open override var intrinsicContentSize: CGSize { CGSize(width: 28, height: 28) }
    open override func sizeThatFits(_ s: CGSize) -> CGSize { intrinsicContentSize }
    open override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) { Looks.well(into: list, in: bounds, Looks.ink(selectedColor ?? .clear, traitCollection), traitCollection) }
    open override func endTracking(_ t: UITouch?, with event: UIEvent?) { if isTouchInside { unready("the colours that a UIColorWell brings") } }
    override var speech: (label: String?, value: String?, traits: UIAccessibilityTraits)? { ("Color", selectedColor?.accessibilityName, .button) }
}

/// The dots of pages. A tap on one side of the one that shows goes a page that way.
@MainActor @preconcurrency open class UIPageControl: UIControl {
    @_foreign public nonisolated enum InteractionState: Int, Sendable { case none, discrete, continuous }
    @_foreign public nonisolated enum BackgroundStyle: Int, Sendable { case automatic, prominent, minimal }
    @_foreign public nonisolated enum Direction: Int, Sendable { case natural, leftToRight, rightToLeft, topToBottom, bottomToTop }
    public override init(frame: CGRect) { super.init(frame: frame) }
    public required init?(coder: NSCoder) { super.init(coder: coder) }
    private var many = 0, now = 0
    open var numberOfPages: Int { get { many } set { many = max(0, newValue); now = max(0, min(many - 1, now)); invalidateIntrinsicContentSize(); setNeedsDisplay() } }
    open var currentPage: Int { get { now } set { now = max(0, min(many - 1, newValue)); setNeedsDisplay() } }
    open var hidesForSinglePage = false { didSet { setNeedsDisplay() } }
    open var pageIndicatorTintColor: UIColor? { didSet { setNeedsDisplay() } }
    open var currentPageIndicatorTintColor: UIColor? { didSet { setNeedsDisplay() } }
    open var allowsContinuousInteraction = true, backgroundStyle = BackgroundStyle.automatic { didSet { setNeedsDisplay() } }
    open private(set) var interactionState = InteractionState.none
    open var direction = Direction.natural { didSet { if direction == .topToBottom || direction == .bottomToTop { unready("the dots of a UIPageControl that stand above each other") }; setNeedsDisplay() } }
    open var preferredIndicatorImage: UIImage? { didSet { if preferredIndicatorImage != nil { unready("the pictures of a UIPageControl") } } }
    open var preferredCurrentPageIndicatorImage: UIImage? { didSet { if preferredCurrentPageIndicatorImage != nil { unready("the pictures of a UIPageControl") } } }
    open func setIndicatorImage(_ i: UIImage?, forPage p: Int) { if i != nil { unready("the pictures of a UIPageControl") } }
    open func indicatorImage(forPage p: Int) -> UIImage? { nil }
    open var progress: UIPageControlProgress? { didSet { if progress != nil { unready("the progress of a UIPageControl") } } }
    open func size(forNumberOfPages n: Int) -> CGSize { CGSize(width: Looks.dotStep * CGFloat(max(0, n)) + 22, height: 26) }
    open override var intrinsicContentSize: CGSize { size(forNumberOfPages: many) }
    open override func sizeThatFits(_ s: CGSize) -> CGSize { intrinsicContentSize }
    private var turned: Bool { direction == .rightToLeft || direction == .natural && effectiveUserInterfaceLayoutDirection == .rightToLeft }

    open override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) {
        guard many > (hidesForSinglePage ? 1 : 0) else { return }
        let t = traitCollection
        Looks.dots(into: list, middle: CGPoint(x: bounds.midX, y: bounds.midY), many, at: turned ? many - 1 - now : now, on: Looks.ink(currentPageIndicatorTintColor ?? .white, t), off: pageIndicatorTintColor.map { Looks.ink($0, t) } ?? CGColor(gray: 1, alpha: 0.45), scale: scale)
    }
    private func go(_ p: Int) { let p = max(0, min(many - 1, p)); if p != now { now = p; setNeedsDisplay(); tell(.valueChanged, nil) } }
    private var from: CGFloat = 0, began = 0
    open override func beginTracking(_ t: UITouch, with event: UIEvent?) -> Bool { (from, began, interactionState) = (t.location(in: self).x, now, .discrete); return true }
    open override func continueTracking(_ t: UITouch, with event: UIEvent?) -> Bool {
        guard allowsContinuousInteraction else { return true }
        let far = t.location(in: self).x - from
        if interactionState != .continuous, abs(far) < 10 { return true }
        interactionState = .continuous
        go(began + Int((far / Looks.dotStep).rounded(.towardZero)) * (turned ? -1 : 1))
        return true
    }
    open override func endTracking(_ t: UITouch?, with event: UIEvent?) {
        if interactionState == .discrete, isTouchInside, let x = t?.location(in: self).x { go(now + ((x > bounds.midX) != turned ? 1 : -1)) }
        interactionState = .none
    }
    open override func cancelTracking(with event: UIEvent?) { interactionState = .none }
    override var speech: (label: String?, value: String?, traits: UIAccessibilityTraits)? { (nil, "page \(now + 1) of \(many)", .adjustable) }
    open override var part: AskedPart? { AskedPart(.pageIndicator, []) }
}
@MainActor @preconcurrency open class UIPageControlProgress: NSObject { open var currentProgress: Float = 0, isProgressVisible = true }
