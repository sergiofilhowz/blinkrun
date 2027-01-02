@_spi(Modules) import Foundation
@_spi(Modules) import QuartzCore
import CoreGraphics

// The thumb of a slider: a finger has to be on it, it starts after ten points, and goes on a little when the finger leaves it.
// The numbers are of Apple's simulator (iOS 27.2), from what a slider said in each picture.

/// What a finger makes of a thumb on a track that is `width` long. `part` is where the thumb is, of 1.
@_spi(Modules) @MainActor public final class Thumb {
    public private(set) var part: CGFloat = 0
    /// Somewhere else, and still going: somebody has it, or it goes by itself.
    public var told: (CGFloat) -> Void = { _ in }, begins: () -> Void = {}, rests: () -> Void = {}
    private var width: CGFloat = 1, start: CGFloat = 0, from: CGFloat = 0, at: CGFloat = 0, time: TimeInterval = 0, speeds: [CGFloat] = [0, 0, 0], slides: Timer?
    public private(set) var goes = false
    private var tells = false
    public init() {}
    /// How far from its middle a finger has it.
    public static let reach = CGSize(width: 22, height: 22)
    /// Where the middle of it is on the track.
    public static func middle(_ part: CGFloat, _ width: CGFloat) -> CGFloat { 18.5 + (width - 37) * max(0, min(1, part)) }
    public static func isOn(_ p: CGPoint, _ part: CGFloat, _ r: CGRect) -> Bool { abs(p.x - r.minX - middle(part, r.width)) <= reach.width && abs(p.y - r.midY) <= reach.height }

    public func down(_ x: CGFloat, _ t: TimeInterval, part: CGFloat, width: CGFloat) {
        stops()
        (self.part, self.width, start, from, at, time, speeds, goes, tells) = (part, max(1, width), part, x, x, t, [0, 0, 0], false, false)
    }
    public func move(_ x: CGFloat, _ t: TimeInterval) {
        guard t - time > 0.004 else { at = x; return }
        // A finger that was still went on its way no sooner than a picture ago.
        (speeds, at, time) = ([speeds[1], speeds[2], (x - at) / min(t - time, 1 / 60)], x, t)
        let far = x - from
        if !goes, abs(far) < 10 { return }
        // The step that takes it over ten points moves nothing yet.
        if !goes { from += far < 0 ? -10 : 10; goes = true; return }
        if !tells { tells = true; begins() }
        go(start + (x - from) / width)
    }
    private func go(_ p: CGFloat) {
        let p = max(0, min(1, p))
        if p != part { part = p; told(p) }
    }
    /// It goes on as a spring of 0.4 seconds does that isn't to go too far, to where its speed would take it in a tenth of
    /// one. That speed is of the last steps, the one before the last two most of all, however long the finger has rested since.
    public func up(_ t: TimeInterval) {
        guard tells else { return rests() }
        let speed = 0.65 * speeds[0] + 0.16 * speeds[2], left = speed / 10, k = 5 * CGFloat.pi
        guard abs(left) > 0.25 else { return rests() }
        let began = CACurrentMediaTime(), from = part, width = width
        let one = Timer(timeInterval: 1 / 60, repeats: true) { [weak self] one in
            MainActor.assumeIsolated {
                guard let self, self.slides === one else { return one.invalidate() }
                let t = CGFloat(CACurrentMediaTime() - began), rest = (left + (k * left - speed) * t) * exp(-k * t), ends = abs(rest) < 0.17
                self.go(from + (left - (ends ? 0 : rest)) / width)
                if ends || self.part == 0 && left < 0 || self.part == 1 && left > 0 { self.stops(); self.rests() }
            }
        }
        slides = one
        RunLoop.main.add(one, forMode: .common)
    }
    public func stops() { slides?.invalidate(); slides = nil }
    public var isSliding: Bool { slides != nil }
}

@MainActor @preconcurrency open class UISlider: UIControl {
    @_foreign public nonisolated enum Style: Int, Sendable { case `default`, thumbless }
    private let thumb = Thumb()
    /// Where it is on its way to a value that it goes to slowly.
    private var shown: CGFloat?, moves: Timer?
    public override init(frame: CGRect) { super.init(frame: frame); starts() }
    public required init?(coder: NSCoder) { super.init(coder: coder); starts(); coder.nib?.read(self) }
    private func starts() {
        thumb.told = { [weak self] p in
            guard let self else { return }
            if self.isMoving { self.later = p } else { self.comes(to: p) }
        }
        thumb.rests = { [weak self] in if let end = self?.ends { self?.ends = nil; end() } }
    }
    /// Once more when the thumb rests, after it is told that the finger has gone; that is when it has ended for who listens.
    private var ends: (() -> Void)?, isMoving = false, later: CGFloat?
    private func comes(to p: CGFloat) { now = ticked(minimumValue + Float(trackConfiguration.map { max($0.enabledRange.lowerBound, min($0.enabledRange.upperBound, Float(p))) } ?? Float(p)) * long); changes(); if isContinuous { says() } }
    func says() { tell(.valueChanged, nil); tell(.primaryActionTriggered, nil) }
    func goesOn(_ end: @escaping () -> Void) -> Bool { if thumb.isSliding { ends = end }; return thumb.isSliding }
    open override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        rests()
        super.touchesBegan(touches, with: event)
    }
    /// A finger that goes along it is for it, on the thumb or not: what it is in neither scrolls nor goes back.
    open override func gestureRecognizerShouldBegin(_ g: UIGestureRecognizer) -> Bool {
        if g.view !== self, let d = (g as? UIPanGestureRecognizer)?.whole, abs(d.x) > abs(d.y) { return false }
        return super.gestureRecognizerShouldBegin(g)
    }
    private func rests() { thumb.stops(); if let end = ends { ends = nil; end() } }
    /// That the finger moved is told before what it made of the value.
    open override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        isMoving = true
        super.touchesMoved(touches, with: event)
        isMoving = false
        if let p = later { later = nil; comes(to: p) }
    }
    /// Pictures of an app's own are views, which go with it.
    private func changes() { setNeedsDisplay(); if !thumbs.isEmpty { setNeedsLayout() } }
    private var now: Float = 0
    private var long: Float { maximumValue - minimumValue }
    private var share: CGFloat { long > 0 ? CGFloat((now - minimumValue) / long) : 0 }
    open var value: Float { get { now } set { setValue(newValue, animated: false) } }
    open var minimumValue: Float = 0 { didSet { if maximumValue < minimumValue { maximumValue = minimumValue }; held() } }
    open var maximumValue: Float = 1 { didSet { if minimumValue > maximumValue { minimumValue = maximumValue }; held() } }
    private func held() { now = max(minimumValue, min(maximumValue, now)); changes() }
    open var isContinuous = true
    /// Ticks, a value that is neither more nor less, and the part that may be used. Measured: a value goes to the nearest tick, one beyond the part
    /// that may be used comes back into it as this is set, and nothing of it is drawn.
    open var trackConfiguration: TrackConfiguration? { didSet { if let t = trackConfiguration, now > minimumValue + t.enabledRange.upperBound * long { now = minimumValue + t.enabledRange.upperBound * long }; changes() } }
    private func ticked(_ v: Float) -> Float {
        guard let t = trackConfiguration, t.allowsTickValuesOnly, long > 0, let one = t.ticks.min(by: { abs(minimumValue + $0.position * long - v) < abs(minimumValue + $1.position * long - v) }) else { return v }
        return minimumValue + one.position * long
    }
    public nonisolated struct TrackConfiguration: Hashable {
        public nonisolated struct Tick: Hashable {
            public var position: Float, title: String?, image: UIImage?
            public init(position: Float, title: String? = nil, image: UIImage? = nil) { (self.position, self.title, self.image) = (position, title, image) }
        }
        public var allowsTickValuesOnly: Bool, neutralValue: Float, enabledRange: ClosedRange<Float>, ticks: [Tick]
        public init(allowsTickValuesOnly: Bool = true, neutralValue: Float = 0, enabledRange: ClosedRange<Float> = 0...1, ticks: [Tick]) { (self.allowsTickValuesOnly, self.neutralValue, self.enabledRange, self.ticks) = (allowsTickValuesOnly, neutralValue, enabledRange, ticks) }
        /// Ticks at the same distance from each other, at the ends too
        public init(allowsTickValuesOnly: Bool = true, neutralValue: Float = 0, enabledRange: ClosedRange<Float> = 0...1, numberOfTicks n: Int) { self.init(allowsTickValuesOnly: allowsTickValuesOnly, neutralValue: neutralValue, enabledRange: enabledRange, ticks: n == 1 ? [Tick(position: 0.5)] : (0..<max(0, n)).map { Tick(position: Float($0) / Float(n - 1)) }) }
    }
    open var sliderStyle = Style.default { didSet { changes() } }
    open var minimumTrackTintColor: UIColor? { didSet { changes() } }
    open var maximumTrackTintColor: UIColor? { didSet { changes() } }
    open var thumbTintColor: UIColor? { didSet { changes() } }
    open func setValue(_ v: Float, animated: Bool) {
        let v = ticked(max(minimumValue, min(maximumValue, v))), from = shown ?? share
        rests(); moves?.invalidate(); (moves, shown) = (nil, nil)
        guard v != now else { return }
        now = v
        changes()
        guard animated, window != nil, UIView.areAnimationsEnabled else { return }
        let began = CACurrentMediaTime(), one = Timer(timeInterval: 1 / 60, repeats: true) { [weak self] one in
            MainActor.assumeIsolated {
                guard let self, self.moves === one else { return one.invalidate() }
                let past = (CACurrentMediaTime() - began) / 0.25
                self.shown = past >= 1 ? nil : from + (self.share - from) * bow(0.42, 0, 0.58, 1, at: past)
                if past >= 1 { one.invalidate(); self.moves = nil }
                self.changes()
            }
        }
        (shown, moves) = (from, one)
        RunLoop.main.add(one, forMode: .common)
    }

    // MARK: Where its parts are

    private let least = UIImageView(), most = UIImageView()
    open var minimumValueImage: UIImage? { didSet { beside(least, minimumValueImage) } }
    open var maximumValueImage: UIImage? { didSet { beside(most, maximumValueImage) } }
    private func beside(_ v: UIImageView, _ i: UIImage?) { v.image = i; i == nil ? v.removeFromSuperview() : addSubview(v); setNeedsLayout(); changes() }
    open override var intrinsicContentSize: CGSize {
        guard isOld else { return CGSize(width: UIView.noIntrinsicMetric, height: 34) }
        let low = currentMinimumTrackImage, high = currentMaximumTrackImage
        return CGSize(width: low != nil && high != nil ? low!.size.width + high!.size.width : UIView.noIntrinsicMetric, height: (currentThumbImage?.size.height ?? 34) - 1)
    }
    open override func sizeThatFits(_ size: CGSize) -> CGSize { CGSize(width: size.width, height: intrinsicContentSize.height) }
    open func minimumValueImageRect(forBounds b: CGRect) -> CGRect { minimumValueImage.map { mirrored(CGRect(x: b.minX, y: b.midY - $0.size.height / 2, width: $0.size.width, height: $0.size.height), in: b) } ?? .zero }
    open func maximumValueImageRect(forBounds b: CGRect) -> CGRect { maximumValueImage.map { mirrored(CGRect(x: b.maxX - $0.size.width, y: b.midY - $0.size.height / 2, width: $0.size.width, height: $0.size.height), in: b) } ?? .zero }
    open func trackRect(forBounds b: CGRect) -> CGRect {
        let left = minimumValueImage == nil ? b.minX : mirrored(minimumValueImageRect(forBounds: b), in: b).maxX + 11, right = maximumValueImage == nil ? b.maxX : mirrored(maximumValueImageRect(forBounds: b), in: b).minX - 11
        guard isOld else { return mirrored(CGRect(x: left, y: b.midY - 3, width: max(0, right - left), height: 6), in: b) }
        let high = max(currentMinimumTrackImage?.size.height ?? 0, currentMaximumTrackImage?.size.height ?? 0), thick = currentMinimumTrackImage != nil && currentMaximumTrackImage != nil ? high : 4
        return mirrored(CGRect(x: left + 3, y: b.midY - thick / 2, width: max(0, right - left - 6), height: thick), in: b)
    }
    open func thumbRect(forBounds b: CGRect, trackRect r: CGRect, value v: Float) -> CGRect {
        let size = currentThumbImage?.size ?? (isOld ? CGSize(width: 27, height: 27) : CGSize(width: 37, height: 24)), p = long > 0 ? CGFloat((v - minimumValue) / long) : 0, r = isOld ? r.insetBy(dx: -3, dy: 0) : r
        return CGRect(x: r.minX + (r.width - size.width) * p, y: r.midY - size.height / 2, width: size.width, height: size.height)
    }
    open override func layoutSubviews() { super.layoutSubviews(); least.frame = minimumValueImageRect(forBounds: bounds); most.frame = maximumValueImageRect(forBounds: bounds); place(trackRect(forBounds: bounds)) }

    // MARK: Pictures of an app's own

    private func restyles() { setNeedsLayout(); setNeedsDisplay(); invalidateIntrinsicContentSize() }
    private var thumbs: [UInt: UIImage] = [:], lows: [UInt: UIImage] = [:], highs: [UInt: UIImage] = [:]
    open func setThumbImage(_ i: UIImage?, for s: State) { thumbs[s.rawValue] = i; restyles() }
    open func setMinimumTrackImage(_ i: UIImage?, for s: State) { lows[s.rawValue] = i; restyles() }
    open func setMaximumTrackImage(_ i: UIImage?, for s: State) { highs[s.rawValue] = i; restyles() }
    open func thumbImage(for s: State) -> UIImage? { thumbs[s.rawValue] ?? thumbs[0] }
    open func minimumTrackImage(for s: State) -> UIImage? { lows[s.rawValue] ?? lows[0] }
    open func maximumTrackImage(for s: State) -> UIImage? { highs[s.rawValue] ?? highs[0] }
    open var currentThumbImage: UIImage? { thumbImage(for: state) }
    open var currentMinimumTrackImage: UIImage? { minimumTrackImage(for: state) }
    open var currentMaximumTrackImage: UIImage? { maximumTrackImage(for: state) }
    open override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) {
        let track = trackRect(forBounds: bounds), turned = effectiveUserInterfaceLayoutDirection == .rightToLeft
        if isOld { return paintOld(list, track) }
        func ink(_ c: UIColor?) -> CGColor? { c?.resolvedColor(with: traitCollection).cgColor }
        if turned { list.save(); list.mirror(in: track) }
        Looks.slider(into: list, in: CGRect(x: track.minX, y: bounds.minY, width: track.width, height: bounds.height), part: shown ?? share, enabled: isEnabled, tint: ink(minimumTrackTintColor) ?? ink(tintColor)!, rest: ink(maximumTrackTintColor), thumb: currentThumbImage != nil || sliderStyle == .thumbless ? nil : ink(thumbTintColor) ?? .white, traitCollection)
        if turned { list.restore() }
    }
    /// With a picture of the track it looks as it did before there was glass: a round thumb, and a thin track, of which both pictures take all
    /// and show what is on their side of the thumb's middle. Measured at half its way.
    private var isOld: Bool { !lows.isEmpty || !highs.isEmpty }
    private func paintOld(_ list: DisplayList, _ track: CGRect) {
        let t = traitCollection, turned = effectiveUserInterfaceLayoutDirection == .rightToLeft, at = thumbRect(forBounds: bounds, trackRect: track, value: minimumValue + Float(shown ?? share) * long)
        func side(_ i: UIImage?, _ ink: CGColor, _ r: CGRect) {
            guard r.width > 0 else { return }
            list.save()
            list.clip(.rect(r))
            if let i { i.write(into: list, in: track, tint: Looks.ink(tintColor, t)) } else { list.fill(Looks.capsule(track), .color(ink)) }
            list.restore()
        }
        Looks.dimmed(list, isEnabled) {
            if turned { list.save(); list.mirror(in: track) }
            side(currentMaximumTrackImage, maximumTrackTintColor.map { Looks.ink($0, t) } ?? Looks.ink(.systemFill, t), CGRect(x: at.midX, y: track.minY, width: track.maxX - at.midX, height: track.height))
            side(currentMinimumTrackImage, Looks.ink(minimumTrackTintColor ?? tintColor, t), CGRect(x: track.minX, y: track.minY, width: at.midX - track.minX, height: track.height))
            if turned { list.restore() }
            guard currentThumbImage == nil else { return }
            let r = turned ? CGRect(x: track.minX + track.maxX - at.maxX, y: at.minY, width: at.width, height: at.height) : at, knob = Outline.ellipse(r.offsetBy(dx: 0.5, dy: -7 / 6.0))
            list.shadow(knob, CGSize(width: 0, height: 6), sigma: 6, CGColor(gray: 0, alpha: 0.12))
            list.shadow(knob, CGSize(width: 0, height: 0.5), sigma: 5 / 3.0, CGColor(gray: 0, alpha: 0.12))
            list.fill(knob, .color(Looks.ink(thumbTintColor ?? .white, t)))
        }
    }
    private let knob = UIImageView()
    private func place(_ track: CGRect) {
        knob.image = currentThumbImage
        guard knob.image != nil else { return knob.removeFromSuperview() }
        let at = thumbRect(forBounds: bounds, trackRect: track, value: minimumValue + Float(shown ?? share) * long)
        knob.frame = effectiveUserInterfaceLayoutDirection == .rightToLeft ? CGRect(x: track.minX + track.maxX - at.maxX, y: at.minY, width: at.width, height: at.height) : at
        if knob.superview == nil { addSubview(knob) }
    }

    var along: CGFloat { let p = CGFloat(share); return effectiveUserInterfaceLayoutDirection == .rightToLeft ? 1 - p : p }

    // MARK: A finger

    open override func beginTracking(_ touch: UITouch, with event: UIEvent?) -> Bool {
        let r = thumbRect(forBounds: bounds, trackRect: trackRect(forBounds: bounds), value: now), p = touch.location(in: self), more = CGSize(width: Thumb.reach.width - 18.5, height: Thumb.reach.height - 12)
        guard r.insetBy(dx: -more.width, dy: -more.height).contains(p) else { return false }
        thumb.down(side(p.x), touch.timestamp, part: share, width: trackRect(forBounds: bounds).width)
        return true
    }
    private func side(_ x: CGFloat) -> CGFloat { effectiveUserInterfaceLayoutDirection == .rightToLeft ? -x : x }
    open override func continueTracking(_ touch: UITouch, with event: UIEvent?) -> Bool { thumb.move(side(touch.location(in: self).x), touch.timestamp); return true }
    open override func endTracking(_ touch: UITouch?, with event: UIEvent?) { if let touch { thumb.up(touch.timestamp) } }
    /// One that loses its finger to somebody else says its value all the same.
    open override func cancelTracking(with event: UIEvent?) { thumb.stops(); tell(.valueChanged, event) }
    /// Of as much as may be used.
    override var speech: (label: String?, value: String?, traits: UIAccessibilityTraits)? { (nil, String(systemPercent: Int((share / CGFloat(max(0.0001, trackConfiguration?.enabledRange.upperBound ?? 1)) * 100).rounded())), .adjustable) }
    open override func accessibilityIncrement() { by(0.1) }
    open override func accessibilityDecrement() { by(-0.1) }
    private func by(_ p: Float) { setValue(now + p * long, animated: true); tell(.valueChanged, nil) }
}
