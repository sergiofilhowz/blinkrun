import CoreGraphics

// UISegmentedControl: words or pictures beside each other, of which one is chosen. The plate under that one goes from one to the other,
// and a finger may take it along. Measured on Apple's simulator (iOS 27.2).

@_foreign public nonisolated enum UIBarMetrics: Int, Sendable { case `default`, compact, defaultPrompt = 101, compactPrompt }

@MainActor @preconcurrency open class UISegmentedControl: UIControl, Springing {
    public nonisolated static let noSegment = -1
    private final class One: UIView {
        let words = UILabel(), picture = UIImageView()
        var image: UIImage?, action: UIAction?, wide: CGFloat = 0, off = CGSize.zero, isOn = true
        unowned let all: UISegmentedControl
        init(_ a: UISegmentedControl) { all = a; super.init(frame: .zero); isUserInteractionEnabled = false; words.textAlignment = .center; clipsToBounds = true; addSubview(words) }
        required init?(coder: NSCoder) { nil }
        override var part: AskedPart? { all.part(of: self) }
        override var speech: (label: String?, value: String?, traits: UIAccessibilityTraits)? { (words.text ?? image?.accessibilityLabel ?? image?.accessibilityIdentifier.map { ($0 as NSString).deletingPathExtension }, nil, all.ones.indices.contains(all.chosen) && all.ones[all.chosen] === self ? [.button, .selected] : isOn && all.isEnabled ? .button : [.button, .notEnabled]) }
    }
    /// The scopes of a search bar: on glass, with a darker plate under the one that is chosen.
    var isScopes = false { didSet { changed() } }
    private var ones: [One] = [], chosen = UISegmentedControl.noSegment
    /// Where the plate is, in segments; it swells under a finger.
    private var plate = Chase(0, 16), lift = Looks.Lift()
    private var took: Int?, carries = false, isHeld = false

    public override init(frame: CGRect) { super.init(frame: frame) }
    public required init?(coder: NSCoder) { super.init(coder: coder); coder.nib?.read(self) }
    public convenience init(items: [Any]?) {
        self.init(frame: .zero)
        for one in items ?? [] { if let s = one as? String { put(ones.count) { $0.words.text = s } } else if let i = one as? UIImage { put(ones.count) { $0.image = i } } else if let a = one as? UIAction { insertSegment(action: a, at: ones.count, animated: false) } }
        frame.size = sizeThatFits(.zero)
    }
    public convenience init(frame: CGRect = .zero, actions: [UIAction]) {
        self.init(frame: frame)
        for a in actions { insertSegment(action: a, at: ones.count, animated: false) }
        if frame == .zero { self.frame.size = sizeThatFits(.zero) }
    }
    private func put(_ i: Int, _ set: (One) -> Void) {
        let one = One(self), i = max(0, min(ones.count, i))
        set(one)
        ones.insert(one, at: i)
        addSubview(one)
        if chosen >= i { chosen += 1; plate.put(CGFloat(chosen)) }
        changed()
    }
    private func changed() { dims(); dress(); invalidateIntrinsicContentSize(); setNeedsLayout(); setNeedsDisplay() }

    // MARK: What there is to choose
    open var numberOfSegments: Int { ones.count }
    open func insertSegment(withTitle t: String?, at i: Int, animated: Bool) { put(i) { $0.words.text = t } }
    open func insertSegment(with image: UIImage?, at i: Int, animated: Bool) { put(i) { $0.image = image } }
    open func insertSegment(action a: UIAction, at i: Int, animated: Bool) { if let old = ones.firstIndex(where: { $0.action?.identifier == a.identifier }) { removeSegment(at: old, animated: false) }; put(i) { Self.take(a, $0) } }
    private static func take(_ a: UIAction, _ one: One) { one.action = a; one.image = a.image; one.words.text = a.image == nil ? a.title : nil; one.isOn = !a.attributes.contains(.disabled) }
    open func removeSegment(at i: Int, animated: Bool) {
        guard !ones.isEmpty else { return }
        let i = max(0, min(ones.count - 1, i))
        ones.remove(at: i).removeFromSuperview()
        // Apple's says -2 then, not `noSegment`.
        if chosen == i { chosen = -2 } else if chosen > i { chosen -= 1; plate.put(CGFloat(chosen)) }
        changed()
    }
    open func removeAllSegments() { for o in ones { o.removeFromSuperview() }; (ones, chosen) = ([], Self.noSegment); changed() }
    private func at(_ i: Int) -> One? { ones.isEmpty ? nil : ones[max(0, min(ones.count - 1, i))] }
    open func setTitle(_ t: String?, forSegmentAt i: Int) { guard let o = at(i) else { return }; o.words.text = t; o.image = nil; changed() }
    open func titleForSegment(at i: Int) -> String? { at(i).flatMap { $0.image == nil ? $0.words.text : nil } }
    open func setImage(_ m: UIImage?, forSegmentAt i: Int) { guard let o = at(i) else { return }; o.image = m; if m != nil { o.words.text = nil }; changed() }
    open func imageForSegment(at i: Int) -> UIImage? { at(i)?.image }
    open func setAction(_ a: UIAction, forSegmentAt i: Int) { guard let o = at(i) else { return }; Self.take(a, o); changed() }
    open func actionForSegment(at i: Int) -> UIAction? { at(i)?.action }
    open func segmentIndex(identifiedBy n: UIAction.Identifier) -> Int { ones.firstIndex { $0.action?.identifier == n } ?? NSNotFound }
    open func setWidth(_ w: CGFloat, forSegmentAt i: Int) { at(i)?.wide = w; changed() }
    open func widthForSegment(at i: Int) -> CGFloat { at(i)?.wide ?? 0 }
    open func setContentOffset(_ o: CGSize, forSegmentAt i: Int) { at(i)?.off = o; setNeedsLayout() }
    open func contentOffsetForSegment(at i: Int) -> CGSize { at(i)?.off ?? .zero }
    open func setEnabled(_ on: Bool, forSegmentAt i: Int) { at(i)?.isOn = on; changed() }
    open func isEnabledForSegment(at i: Int) -> Bool { at(i)?.isOn ?? false }
    open var selectedSegmentIndex: Int { get { chosen } set { choose(newValue < ones.count && newValue >= 0 ? newValue : Self.noSegment) } }
    open var isMomentary = false { didSet { if isMomentary { chosen = Self.noSegment; changed() } } }
    open var apportionsSegmentWidthsByContent = false { didSet { changed() } }
    open var isSpringLoaded = false
    /// All of it is pale then, its words not by themselves.
    open override var isEnabled: Bool { didSet { changed() } }
    private var clear: CGFloat = 1
    open override var alpha: CGFloat { get { clear } set { clear = newValue; dims() } }
    private func dims() { let a = clear * (isEnabled ? 1 : 0.5); if super.alpha != a { super.alpha = a } }

    private func choose(_ i: Int) {
        guard i != chosen else { return }
        let was = chosen
        chosen = i
        if i >= 0 { if was >= 0, window != nil, UIView.areAnimationsEnabled { plate.go(CGFloat(i)) } else { plate.put(CGFloat(i)) } }
        dress()
        setNeedsLayout()
        setNeedsDisplay()
    }

    // MARK: Looks
    open var selectedSegmentTintColor: UIColor? { didSet { setNeedsDisplay() } }
    private var words: [State: [NSAttributedString.Key: Any]] = [:]
    open func setTitleTextAttributes(_ a: [NSAttributedString.Key: Any]?, for s: State) { words[s] = a; changed() }
    open func titleTextAttributes(for s: State) -> [NSAttributedString.Key: Any]? { words[s] }
    /// An app's own pictures: under each segment that of its state, and between two that of both their states, for which there is a gap then.
    private struct Between: Hashable { var left: UInt, right: UInt, metrics: Int }
    private struct Under: Hashable { var state: UInt, metrics: Int }
    private var backs: [Under: UIImage] = [:], dividers: [Between: UIImage] = [:]
    open func setBackgroundImage(_ i: UIImage?, for s: State, barMetrics m: UIBarMetrics) { backs[Under(state: s.rawValue, metrics: m.rawValue)] = i; changed() }
    open func backgroundImage(for s: State, barMetrics m: UIBarMetrics) -> UIImage? { backs[Under(state: s.rawValue, metrics: m.rawValue)] }
    open func setDividerImage(_ i: UIImage?, forLeftSegmentState l: State, rightSegmentState r: State, barMetrics m: UIBarMetrics) { dividers[Between(left: l.rawValue, right: r.rawValue, metrics: m.rawValue)] = i; changed() }
    open func dividerImage(forLeftSegmentState l: State, rightSegmentState r: State, barMetrics m: UIBarMetrics) -> UIImage? { dividers[Between(left: l.rawValue, right: r.rawValue, metrics: m.rawValue)] }
    /// Which of them: the first, the last, those between, or the only one
    @_foreign("UISegmentedControlSegment") public nonisolated enum Segment: Int, Sendable { case any, left, center, right, alone }
    private var offs: [Int: UIOffset] = [:]
    open func setContentPositionAdjustment(_ o: UIOffset, forSegmentType s: Segment, barMetrics m: UIBarMetrics) { offs[m.rawValue * 8 + s.rawValue] = o; setNeedsLayout() }
    open func contentPositionAdjustment(forSegmentType s: Segment, barMetrics m: UIBarMetrics) -> UIOffset { offs[m.rawValue * 8 + s.rawValue] ?? .zero }
    private func moves(_ i: Int) -> UIOffset {
        guard !offs.isEmpty else { return .zero }
        let flip = effectiveUserInterfaceLayoutDirection == .rightToLeft, first = i == 0, last = i == ones.count - 1
        return offs[(first && last ? Segment.alone : first != last ? first != flip ? .left : .right : .center).rawValue] ?? offs[Segment.any.rawValue] ?? .zero
    }
    private var backPicture: UIImage? { backgroundImage(for: .normal, barMetrics: .default) }
    private var gap: CGFloat { dividerImage(forLeftSegmentState: .normal, rightSegmentState: .normal, barMetrics: .default)?.size.width ?? 0 }
    private func stands(_ i: Int) -> State { !isEnabled || !ones[i].isOn ? .disabled : i == chosen ? .selected : i == took ? .highlighted : .normal }
    /// Pictures of an app's own for all of it. Only at both ends of the whole are a picture's edges seen: between two it goes on beyond, and is cut.
    private func pictures(_ ground: UIImage, _ list: DisplayList) {
        let tint = Looks.ink(tintColor, traitCollection)
        for i in ones.indices {
            let r = ones[i].frame, m = backgroundImage(for: stands(i), barMetrics: .default) ?? ground
            guard r.width > 0, r.height > 0, m.size.width > 0, m.size.height > 0 else { continue }
            // One that doesn't say where it stretches does it in its middle.
            func half(_ v: CGFloat) -> CGFloat { max(0, (v / 2).rounded(.down) - 1) }
            let x = half(m.size.width), y = half(m.size.height), m = m.edges == nil ? m.resizableImage(withCapInsets: UIEdgeInsets(top: y, left: x, bottom: y, right: x), resizingMode: .stretch) : m
            let left = r.minX > 0.01 ? m.capInsets.left : 0, right = r.maxX < bounds.width - 0.01 ? m.capInsets.right : 0
            list.save()
            list.clip(.rect(r))
            m.write(into: list, in: CGRect(x: r.minX - left, y: r.minY, width: r.width + left + right, height: r.height), tint: tint)
            list.restore()
        }
    }
    private func between(_ list: DisplayList) {
        guard gap > 0 else { return }
        for i in ones.indices.dropLast() {
            let flip = ones[i].frame.minX > ones[i + 1].frame.minX, (l, r) = flip ? (i + 1, i) : (i, i + 1)
            dividerImage(forLeftSegmentState: stands(l), rightSegmentState: stands(r), barMetrics: .default)?.write(into: list, in: CGRect(x: ones[l].frame.maxX, y: 0, width: gap, height: bounds.height), tint: Looks.ink(tintColor, traitCollection))
        }
    }
    private func dress() {
        for (i, o) in ones.enumerated() {
            let on = i == chosen, off = !o.isOn
            var a = words[.normal] ?? [:]
            if on { a.merge(words[.selected] ?? [:]) { $1 } }
            if off { a.merge(words[.disabled] ?? [:]) { $1 } }
            let font = a[.font] as? UIFont ?? .systemFont(ofSize: isScopes ? 15 : 13, weight: on && !isScopes ? .medium : .regular), ink = a[.foregroundColor] as? UIColor ?? (off ? .tertiaryLabel : .label), t = o.words.text
            o.words.font = font
            o.words.textColor = ink
            a[.font] = nil
            a[.foregroundColor] = nil
            if let t, !a.isEmpty { a[.font] = font; a[.foregroundColor] = ink; o.words.attributedText = NSAttributedString(string: t, attributes: a) }
            o.picture.image = o.image.map { $0.renderingMode == .automatic ? $0.seen(.current).withRenderingMode(.alwaysTemplate) : $0 }
            o.picture.tintColor = ink
            if o.image != nil, o.picture.superview == nil { o.addSubview(o.picture) } else if o.image == nil, o.picture.superview != nil { o.picture.removeFromSuperview() }
        }
    }

    // MARK: Where
    /// How wide what is in it is at its boldest: so that nothing moves when it is chosen.
    private func wants(_ o: One) -> CGFloat {
        if o.wide > 0 { return o.wide }
        let least: CGFloat = bounds.height == 32 ? 32 : 31
        if let m = o.picture.image { return max(least, m.size.width.rounded(.up) + 18) }
        guard let t = o.words.text, !t.isEmpty else { return least }
        let font = words[.normal]?[.font] as? UIFont ?? .systemFont(ofSize: 13, weight: .medium)
        return max(least, NSAttributedString(string: t, attributes: [.font: font]).size().width.rounded(.up) + 18)
    }
    /// By itself it is a point lower than what it asks for when somebody fits it, if there are only words in it.
    open override var intrinsicContentSize: CGSize { CGSize(width: ones.isEmpty ? UIView.noIntrinsicMetric : room, height: backPicture.map { $0.size.height > 0 ? $0.size.height : UIView.noIntrinsicMetric } ?? 31) }
    /// A line of it is left out when things are lined up.
    open override var alignmentRectInsets: UIEdgeInsets { UIEdgeInsets(top: 0, left: 0, bottom: 1, right: 0) }
    private var room: CGFloat {
        let all = ones.map(wants), most = zip(ones, all).filter { $0.0.wide == 0 }.map(\.1).max() ?? 0
        return (apportionsSegmentWidthsByContent ? all.reduce(0, +) : zip(ones, all).reduce(0) { $0 + ($1.0.wide > 0 ? $1.1 : most) }) + gaps
    }
    private var gaps: CGFloat { gap * CGFloat(max(0, ones.count - 1)) }
    open override func sizeThatFits(_ s: CGSize) -> CGSize { CGSize(width: room, height: backPicture?.size.height ?? 32) }
    override var usualHug: UILayoutPriority { .defaultLow }
    /// From where to where each is without the gaps between them: whole points, as even as they can be.
    private func edges() -> [CGFloat] {
        let w = bounds.width - gaps, set = ones.reduce(0) { $0 + $1.wide }, free = ones.filter { $0.wide == 0 }.count
        var out: [CGFloat] = [0], x: CGFloat = 0
        let all = apportionsSegmentWidthsByContent ? ones.map(wants) : [], sum = all.reduce(0, +)
        for (i, o) in ones.enumerated() {
            x += apportionsSegmentWidthsByContent ? all[i] * w / max(1, sum) : o.wide > 0 ? o.wide : max(0, w - set) / CGFloat(max(1, free))
            out.append(i == ones.count - 1 && free > 0 ? w : x.rounded(.down))
        }
        return out
    }
    open override func layoutSubviews() {
        super.layoutSubviews()
        let round = backPicture == nil ? bounds.height / 2 : 0
        if layer.cornerRadius != round { layer.cornerRadius = round }
        let e = edges(), flip = effectiveUserInterfaceLayoutDirection == .rightToLeft, px = max(1, traitCollection.displayScale)
        for (i, o) in ones.enumerated() {
            let w = e[i + 1] - e[i]
            o.frame = CGRect(x: flip ? bounds.width - e[i + 1] - gap * CGFloat(i) : e[i] + gap * CGFloat(i), y: 0, width: w, height: bounds.height)
            let s = o.words.intrinsicContentSize, t = CGSize(width: min(s.width, max(0, w - 8)), height: s.height), m = o.picture.image.map { CGSize(width: $0.size.width, height: min($0.size.height, bounds.height)) } ?? .zero
            let moved = moves(i)
            func middle(_ s: CGSize) -> CGRect { CGRect(x: (((w - s.width) / 2 + o.off.width + moved.horizontal) * px).rounded() / px, y: (((bounds.height - s.height) / 2 + o.off.height + moved.vertical) * px).rounded() / px, width: s.width, height: s.height) }
            (o.words.frame, o.picture.frame) = (middle(t), middle(m))
        }
    }
    open override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) {
        guard !ones.isEmpty else { return }
        defer { between(list) }
        if let backPicture { return pictures(backPicture, list) }
        let t = traitCollection, e = edges(), flip = effectiveUserInterfaceLayoutDirection == .rightToLeft
        var on: CGRect?
        if chosen >= 0 || isMomentary && took != nil {
            let p = max(0, min(CGFloat(ones.count - 1), isMomentary ? CGFloat(took ?? 0) : plate.now())), i = min(ones.count - 1, Int(p)), k = p - CGFloat(i), j = min(ones.count - 1, i + 1)
            let past = gap * p, a = e[i] + (e[j] - e[i]) * k + past, b = e[i + 1] + (e[j + 1] - e[i + 1]) * k + past
            on = CGRect(x: flip ? bounds.width - b : a, y: 0, width: b - a, height: bounds.height)
        }
        // Nothing is where the gaps are.
        if gap > 0 { let free = CGMutablePath(); for o in ones { free.addRect(o.frame) }; list.save(); list.clip(.path(free)) }
        defer { if gap > 0 { list.restore() } }
        if isScopes { Looks.scopes(into: list, in: bounds, on: on, dark: t.userInterfaceStyle == .dark) } else { Looks.segments(into: list, in: bounds, on: on, ink: selectedSegmentTintColor.map { Looks.ink($0, t) }, t) }
        if !plate.rests { Frame.moves = true }
    }

    // MARK: Fingers
    private func part(_ i: Int) -> CGRect {
        let e = edges(), a = i == 0 ? 0 : e[i] + gap * (CGFloat(i) - 0.5), b = i == ones.count - 1 ? bounds.width : e[i + 1] + gap * (CGFloat(i) + 0.5)
        return CGRect(x: effectiveUserInterfaceLayoutDirection == .rightToLeft ? bounds.width - b : a, y: 0, width: b - a, height: bounds.height)
    }
    private func segment(_ p: CGPoint) -> Int? {
        let e = edges(), x = effectiveUserInterfaceLayoutDirection == .rightToLeft ? bounds.width - p.x : p.x
        guard !ones.isEmpty else { return nil }
        return (0..<ones.count).first { x < e[$0 + 1] + gap * (CGFloat($0) + 0.5) } ?? ones.count - 1
    }
    open override func beginTracking(_ t: UITouch, with event: UIEvent?) -> Bool {
        guard let i = segment(t.location(in: self)), ones[i].isOn else { return false }
        (took, carries) = (i, i == chosen)
        setNeedsDisplay()
        return true
    }
    open override func continueTracking(_ t: UITouch, with event: UIEvent?) -> Bool {
        guard let i = segment(t.location(in: self)), ones[i].isOn, i != took else { return true }
        took = i
        if carries { plate.go(CGFloat(i)) }
        setNeedsDisplay()
        return true
    }
    open override func endTracking(_ t: UITouch?, with event: UIEvent?) {
        defer { took = nil; carries = false; setNeedsDisplay() }
        if let i = took, isTouchInside { lands(i, event) }
    }
    private func lands(_ i: Int, _ event: UIEvent?) {
        if isMomentary { chosen = i; says(i, event); chosen = Self.noSegment; return }
        guard i != chosen else { return }
        choose(i)
        says(i, event)
    }
    public func spring(at p: CGPoint) -> Sprung? { !isSpringLoaded || !isEnabled ? nil : segment(p).flatMap { i in ones[i].isOn && i != chosen ? Sprung(ones[i], .shade(self, part(i))) { [weak self] in self?.lands(i, nil) } : nil } }
    private func says(_ i: Int, _ event: UIEvent?) { if let a = ones[i].action { a.from = self; a.handler(a) }; tell(.valueChanged, event) }
    open override func cancelTracking(with event: UIEvent?) { (took, carries) = (nil, false); if chosen >= 0 { plate.go(CGFloat(chosen)) }; setNeedsDisplay() }

    // MARK: Who asks
    open override var part: AskedPart? { var p = AskedPart(.segmentedControl, ones); p.isOn = true; return p }
    /// A test is told of parts as wide as each other, also where they have widths of their own.
    private func part(of o: One) -> AskedPart? {
        let wide = bounds.width / CGFloat(max(1, ones.count))
        let even = apportionsSegmentWidthsByContent ? nil : ones.firstIndex { $0 === o }.map { convert(mirrored(CGRect(x: CGFloat($0) * wide, y: 0, width: wide, height: bounds.height)), to: nil) }
        return AskedPart(.button, o.image == nil ? [] : [o.picture], frame: even)
    }
}
