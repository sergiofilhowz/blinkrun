import CoreGraphics

@_foreign public nonisolated struct UILayoutPriority: RawRepresentable, Hashable, Sendable {
    public let rawValue: Float
    public init(_ v: Float) { rawValue = v }
    public init(rawValue: Float) { self.rawValue = rawValue }
    public static let required = Self(1000), defaultHigh = Self(750), defaultLow = Self(250), fittingSizeLevel = Self(50), dragThatCanResizeScene = Self(510), sceneSizeStayPut = Self(500), dragThatCannotResizeScene = Self(490)
    public static func + (a: Self, b: Float) -> Self { Self(a.rawValue + b) }
    public static func - (a: Self, b: Float) -> Self { Self(a.rawValue - b) }
    public static func += (a: inout Self, b: Float) { a = a + b }
    public static func -= (a: inout Self, b: Float) { a = a - b }
}
@_foreign("UILayoutConstraintAxis") public nonisolated enum NSLayoutAxis: Int, Sendable { case horizontal, vertical }
@MainActor @preconcurrency public protocol UICoordinateSpace: NSObjectProtocol {
    var bounds: CGRect { get }
    func convert(_ p: CGPoint, to space: any UICoordinateSpace) -> CGPoint
    func convert(_ p: CGPoint, from space: any UICoordinateSpace) -> CGPoint
    func convert(_ r: CGRect, to space: any UICoordinateSpace) -> CGRect
    func convert(_ r: CGRect, from space: any UICoordinateSpace) -> CGRect
}

@MainActor @preconcurrency open class UIView: UIResponder, CALayerDelegate, UITraitEnvironment, UICoordinateSpace, UIAccessibilityIdentification {
    /// How it goes on paper
    open func viewPrintFormatter() -> UIViewPrintFormatter { UIViewPrintFormatter(self) }
    @_foreign public nonisolated enum ContentMode: Int, Sendable { case scaleToFill, scaleAspectFit, scaleAspectFill, redraw, center, top, bottom, left, right, topLeft, topRight, bottomLeft, bottomRight }
    @_foreign public nonisolated enum TintAdjustmentMode: Int, Sendable { case automatic, normal, dimmed }
    @_foreign("UIViewAutoresizing") public nonisolated struct AutoresizingMask: OptionSet, Sendable {
        public let rawValue: UInt
        public init(rawValue: UInt) { self.rawValue = rawValue }
        public static let flexibleLeftMargin = Self(rawValue: 1), flexibleWidth = Self(rawValue: 2), flexibleRightMargin = Self(rawValue: 4), flexibleTopMargin = Self(rawValue: 8), flexibleHeight = Self(rawValue: 16), flexibleBottomMargin = Self(rawValue: 32)
    }
    @_foreign public nonisolated struct AnimationOptions: OptionSet, Sendable {
        public let rawValue: UInt
        public init(rawValue: UInt) { self.rawValue = rawValue }
        public static let layoutSubviews = Self(rawValue: 1), allowUserInteraction = Self(rawValue: 2), beginFromCurrentState = Self(rawValue: 4), `repeat` = Self(rawValue: 8), autoreverse = Self(rawValue: 16)
        public static let overrideInheritedDuration = Self(rawValue: 32), overrideInheritedCurve = Self(rawValue: 64), allowAnimatedContent = Self(rawValue: 128), showHideTransitionViews = Self(rawValue: 256), overrideInheritedOptions = Self(rawValue: 512)
        public static let curveEaseInOut = Self([]), curveEaseIn = Self(rawValue: 1 << 16), curveEaseOut = Self(rawValue: 2 << 16), curveLinear = Self(rawValue: 3 << 16)
        public static let transitionFlipFromLeft = Self(rawValue: 1 << 20), transitionFlipFromRight = Self(rawValue: 2 << 20), transitionCurlUp = Self(rawValue: 3 << 20), transitionCurlDown = Self(rawValue: 4 << 20), transitionCrossDissolve = Self(rawValue: 5 << 20)
        public static let transitionFlipFromTop = Self(rawValue: 6 << 20), transitionFlipFromBottom = Self(rawValue: 7 << 20), preferredFramesPerSecond60 = Self(rawValue: 3 << 24), preferredFramesPerSecond30 = Self(rawValue: 7 << 24)
        /// What is due is done before a change goes in and before it is over.
        public static let flushUpdates = Self(rawValue: 1 << 28)
    }
    /// The seventh has no name: what the keyboard goes by, and a hand that lets go.
    @_foreign public nonisolated enum AnimationCurve: Int, Sendable { case easeInOut, easeIn, easeOut, linear, _keys = 7 }

    public let layer: CALayer
    open class var layerClass: AnyClass { CALayer.self }

    public init(frame: CGRect) {
        layer = (Self.layerClass as! CALayer.Type).init()
        super.init()
        begins(frame)
    }
    private func begins(_ frame: CGRect) {
        layer.isOpaque = !(self is UILabel)
        layer.delegate = self
        layer.frame = frame
        layer.contentsScale = UIScreen.main.scale
        layer.setNeedsDisplay()
    }
    public override convenience init() { self.init(frame: .zero) }
    public required init?(coder: NSCoder) {
        layer = (Self.layerClass as! CALayer.Type).init()
        super.init()
        begins(.zero)
        if let n = coder.nib { n.read(self) } else if coder.allowsKeyedCoding, coder.containsValue(forKey: "UIBounds") { unpacks(coder) }
    }

    // MARK: Place
    open var frame: CGRect { get { layer.frame } set { let old = bounds.size; if CATransform3DIsIdentity(layer.transform), newValue.size != old { resizes(newValue.size) }; layer.lies(at: newValue); sized(from: old) } }
    open var bounds: CGRect { get { layer.bounds } set { let was = bounds.size; layer.bounds = newValue; sized(from: was) } }
    open var center: CGPoint { get { layer.position } set { layer.position = newValue; pulls() } }
    open var transform: CGAffineTransform { get { layer.affineTransform() } set { layer.setAffineTransform(newValue) } }
    open var transform3D: CATransform3D { get { layer.transform } set { layer.transform = newValue } }
    open var contentScaleFactor: CGFloat { get { layer.contentsScale } set { layer.contentsScale = newValue } }
    open var autoresizingMask: AutoresizingMask = [], autoresizesSubviews = true
    open var translatesAutoresizingMaskIntoConstraints = true { didSet { if translatesAutoresizingMaskIntoConstraints != oldValue { superview?.tiesChanged() } } }
    /// What constraints have to do with it, if they do
    var tied: Tied?
    /// It went somewhere by itself, and something outside of it is tied to it, or to what is in it.
    private func pulls() { if let t = tied, t.ends + t.crossed > 0, translatesAutoresizingMaskIntoConstraints { superview?.tiesChanged() } }
    private func sized(from old: CGSize) {
        pulls()
        guard bounds.size != old else { return }
        // Who it lies in may want to place the others anew, unless it is who does this, as a list does whenever it likes.
        if let superview, !superview.isLaying, !superview.tilesItself { superview.setNeedsLayout() }
        // Words are set anew for their room, whatever the mode says.
        if contentMode == .redraw || self is UILabel { setNeedsDisplay() }
        guard autoresizesSubviews else { return }
        for one in subviews where !one.autoresizingMask.isEmpty { one.follow(old, bounds.size) }
    }
    /// Where its upper view's new sizes brought it, before that was put on whole pixels: the next one goes on from there.
    private var followed: Followed?
    private final class Followed { let exact: CGRect, given: CGRect; init(_ e: CGRect, _ g: CGRect) { (exact, given) = (e, g) } }
    private func follow(_ old: CGSize, _ new: CGSize) {
        func fit(_ at: CGFloat, _ size: CGFloat, _ was: CGFloat, _ now: CGFloat, _ before: Bool, _ own: Bool, _ after: Bool) -> (CGFloat, CGFloat) {
            let parts = (before ? at : 0) + (own ? size : 0) + (after ? was - at - size : 0), extra = now - was, count = CGFloat([before, own, after].count { $0 })
            guard count > 0 else { return (at, size) }
            func share(_ part: CGFloat) -> CGFloat { parts > 0 ? extra * part / parts : extra / count }
            return (at + (before ? share(at) : 0), size + (own ? share(size) : 0))
        }
        let m = autoresizingMask, now = frame, f = followed?.given == now ? followed!.exact : now
        let (x, w) = fit(f.minX, f.width, old.width, new.width, m.contains(.flexibleLeftMargin), m.contains(.flexibleWidth), m.contains(.flexibleRightMargin))
        let (y, h) = fit(f.minY, f.height, old.height, new.height, m.contains(.flexibleTopMargin), m.contains(.flexibleHeight), m.contains(.flexibleBottomMargin))
        func isWhole(_ v: CGFloat) -> Bool { v == v.rounded(.down) }
        if isWhole(x), isWhole(w), isWhole(y), isWhole(h), w >= 0, h >= 0 { followed = nil; frame = CGRect(x: x, y: y, width: w, height: h); return }
        // It begins on a pixel, and as many whole ones as fit up to where it ended are its own.
        let px = max(1, traitCollection.displayScale)
        func down(_ v: CGFloat) -> CGFloat { (v * px + 0.001).rounded(.down) / px }
        func pixels(_ at: CGFloat, _ size: CGFloat, _ goes: Bool) -> (CGFloat, CGFloat) { let a = down(at); return goes ? (a, max(0, down(at + size - a))) : (at, size) }
        let (a, c) = pixels(x, w, old.width != new.width), (b, d) = pixels(y, h, old.height != new.height)
        frame = CGRect(x: a, y: b, width: c, height: d)
        followed = Followed(CGRect(x: x, y: y, width: w, height: h), frame)
    }
    /// The view of a controller that the system makes takes the size of who it is in, in both ways.
    final func follows() -> Self { autoresizingMask = [.flexibleWidth, .flexibleHeight]; return self }
    open func convert(_ p: CGPoint, to view: UIView?) -> CGPoint { layer.convert(p, to: (view ?? window)?.layer) }
    open func convert(_ p: CGPoint, from view: UIView?) -> CGPoint { layer.convert(p, from: (view ?? window)?.layer) }
    open func convert(_ r: CGRect, to view: UIView?) -> CGRect { layer.convert(r, to: (view ?? window)?.layer) }
    open func convert(_ r: CGRect, from view: UIView?) -> CGRect { layer.convert(r, from: (view ?? window)?.layer) }
    /// What is no view is the screen or the scene that fills it: the window's space, but for where the window begins.
    private func layer(of space: any UICoordinateSpace) -> CALayer? { (space as? UIView)?.layer ?? window?.layer }
    private func rest(_ space: any UICoordinateSpace) -> CGPoint { space is UIView ? .zero : window?.frame.origin ?? .zero }
    open func convert(_ p: CGPoint, to space: any UICoordinateSpace) -> CGPoint { let q = layer.convert(p, to: layer(of: space)), o = rest(space); return CGPoint(x: q.x + o.x, y: q.y + o.y) }
    open func convert(_ p: CGPoint, from space: any UICoordinateSpace) -> CGPoint { let o = rest(space); return layer.convert(CGPoint(x: p.x - o.x, y: p.y - o.y), from: layer(of: space)) }
    open func convert(_ r: CGRect, to space: any UICoordinateSpace) -> CGRect { let o = rest(space); return layer.convert(r, to: layer(of: space)).offsetBy(dx: o.x, dy: o.y) }
    open func convert(_ r: CGRect, from space: any UICoordinateSpace) -> CGRect { let o = rest(space); return layer.convert(r.offsetBy(dx: -o.x, dy: -o.y), from: layer(of: space)) }

    // MARK: The tree
    public private(set) weak var superview: UIView?
    public private(set) var subviews: [UIView] = []
    open internal(set) var window: UIWindow? { get { self as? UIWindow ?? inWindow } set { inWindow = newValue } }
    private weak var inWindow: UIWindow?
    weak var controller: UIViewController?
    open override var next: UIResponder? { controller ?? superview }
    open func addSubview(_ view: UIView) { insertSubview(view, at: subviews.count) }
    open func insertSubview(_ view: UIView, at: Int) {
        if view.superview === self { subviews.removeAll { $0 === view } } else { view.removeFromSuperview() }
        let new = view.superview !== self, at = min(at, subviews.count)
        let window = new && view.inWindow == nil ? window : nil
        if let window { view.goes(to: window) }
        if new { view.willMove(toSuperview: self) }
        let above = subviews[at...].first?.layer
        subviews.insert(view, at: at)
        view.superview = self
        if let above { layer.insertSublayer(view.layer, below: above) } else { layer.addSublayer(view.layer) }
        if new, !view.translatesAutoresizingMaskIntoConstraints { tiesChanged() }
        if view.wantsRules { needRules() }
        if view.usesRules || type(of: view).requiresConstraintBasedLayout { useRules() }
        if new, view.hadRules { view.setNeedsUpdateConstraints(); if hadRules { setNeedsUpdateConstraints() } }
        if new {
            if let window { let again = view.wasSeen; view.enter(window); if again { view.tintTurned() }; if view.controller == nil { view.hearsOfEdges() } }
            didAddSubview(view)
            view.didMoveToSuperview()
            setNeedsLayout()
        }
    }
    open func insertSubview(_ view: UIView, belowSubview other: UIView) { insertSubview(view, at: subviews.firstIndex(of: other) ?? 0) }
    open func insertSubview(_ view: UIView, aboveSubview other: UIView) { insertSubview(view, at: (subviews.firstIndex(of: other) ?? subviews.count - 1) + 1) }
    open func bringSubviewToFront(_ view: UIView) { if view.superview === self { insertSubview(view, at: subviews.count) } }
    open func sendSubviewToBack(_ view: UIView) { if view.superview === self { insertSubview(view, at: 0) } }
    open func exchangeSubview(at a: Int, withSubviewAt b: Int) { let (x, y) = (subviews[a], subviews[b]); insertSubview(x, at: b); insertSubview(y, at: a) }
    open func removeFromSuperview() {
        guard let from = superview else { return }
        willMove(toSuperview: nil)
        // It stays as it was there.
        if inWindow != nil { around = from.traitCollection }
        from.willRemoveSubview(self)
        untie()
        if let first = window?.first, first === self || (first as? UIView)?.isDescendant(of: self) == true { first.resignFirstResponder() }
        from.subviews.removeAll { $0 === self }
        layer.removeFromSuperlayer()
        layer.isWrittenAbove = false
        superview = nil
        if inWindow != nil { goes(to: nil); enter(nil) }
        didMoveToSuperview()
        from.setNeedsLayout()
    }
    /// All of them hear that they will be in another window, before any of them is, or hears anything else: measured.
    private func goes(to new: UIWindow?) {
        controller?.moved(in: new != nil)
        willMove(toWindow: new)
        for one in subviews { one.goes(to: new) }
    }
    private func enter(_ new: UIWindow?) {
        guard inWindow !== new else { return }
        inWindow = new
        if new != nil { traitsMayHaveChanged(deep: false); if controller != nil { hearsOfEdges() }; Stamps.press(self) }
        for one in subviews { one.enter(new) }
        // One that comes back is there as it is; a new one waits for its layout.
        if new != nil, wasSeen { controller?.appears() }
        didMoveToWindow()
        // One that comes back is as it was laid out.
        if new != nil { if !wasSeen { setNeedsLayout() }; wasSeen = true }
    }
    private var wasSeen = false
    /// The first of this kind among the views that it is in.
    final func nearest<V: UIView>(_ kind: V.Type) -> V? { var at = superview; while let v = at { if let v = v as? V { return v }; at = v.superview }; return nil }
    open func isDescendant(of view: UIView) -> Bool { sequence(first: self) { $0.superview }.contains { $0 === view } }
    open func viewWithTag(_ tag: Int) -> UIView? { self.tag == tag ? self : subviews.lazy.compactMap { $0.viewWithTag(tag) }.first }
    open func didAddSubview(_ view: UIView) {}
    open func willRemoveSubview(_ view: UIView) {}
    open func willMove(toSuperview: UIView?) {}
    open func didMoveToSuperview() {}
    open func willMove(toWindow: UIWindow?) {}
    open func didMoveToWindow() {}

    // MARK: Look
    open var alpha: CGFloat { get { CGFloat(layer.opacity) } set { layer.opacity = Float(newValue) } }
    open var isHidden: Bool { get { layer.isHidden } set { let old = isHidden; layer.isHidden = newValue; if newValue != old, let s = superview as? UIStackView { s.tiesChanged() } } }
    open var isOpaque: Bool { get { layer.isOpaque } set { layer.isOpaque = newValue } }
    open var clipsToBounds: Bool { get { layer.masksToBounds } set { layer.masksToBounds = newValue } }
    open var backgroundColor: UIColor? { didSet { let was = oldValue; Motion.now?.meter?.keep { [weak self] in self?.backgroundColor = was }; if (oldValue == nil) != (backgroundColor == nil), isOpaque { setNeedsDisplay() }; grounds() } }
    /// Gives its colour to its layer.
    func grounds() { layer.backgroundColor = isDye ? nil : backgroundColor?.resolvedColor(with: traitCollection).cgColor; if isDye { (sequence(first: self, next: \.superview).first { $0 is Stage })?.setNeedsDisplay() } }
    /// What a controller shows on a piece of glass has no ground: its colour is that of a second piece, as large as it is, which a test finds in it.
    final var isDye = false { didSet { if isDye != oldValue { grounds() } } }
    private var ownTint: UIColor?
    final var givenTint: UIColor? { ownTint }
    open var tintColor: UIColor! {
        get { guard UIView.someGrey else { return ownTint ?? superview?.tintColor ?? Catalogue.accent ?? .systemBlue }; return tintAdjustmentMode == .dimmed ? saidTint.greyed : saidTint }
        set { ownTint = newValue; tintTurned() }
    }
    private var saidTint: UIColor { ownTint ?? superview?.saidTint ?? Catalogue.accent ?? .systemBlue }
    /// Whether anything ever had a tint that is grey, or says that it has none
    private static var someGrey = false, tellsAll = false
    private var ownMode = TintAdjustmentMode.automatic
    /// Asked, it says what comes of what is said of it and of what it is in.
    open var tintAdjustmentMode: TintAdjustmentMode {
        get { ownMode != .automatic ? ownMode : isGreyed ? .dimmed : superview?.tintAdjustmentMode ?? .normal }
        set { ownMode = newValue; if newValue != .automatic { UIView.someGrey = true }; modeChanged() }
    }
    /// An alert or a sheet is over it.
    final var isGreyed = false { didSet { if isGreyed != oldValue { UIView.someGrey = true; if ownMode == .automatic { modeChanged() } } } }
    private func modeChanged() { let was = UIView.tellsAll; UIView.tellsAll = true; tintTurned(); UIView.tellsAll = was }
    open func tintColorDidChange() { for one in subviews where UIView.tellsAll ? one.ownMode == .automatic : one.ownTint == nil { one.tintTurned() } }
    final func tintTurned() { seen { tintColorDidChange() } }
    open var contentMode = ContentMode.scaleToFill { didSet { if contentMode != oldValue { layer.contentsGravity = contentMode.gravity } } }
    open var clearsContextBeforeDrawing = true, tag = 0
    open var semanticContentAttribute = UISemanticContentAttribute.unspecified { didSet { if semanticContentAttribute != oldValue { goesTheOtherWay() } } }
    /// What lies in it, and what it draws, is turned over.
    private func goesTheOtherWay() { tiesChanged(); setNeedsLayout(); setNeedsDisplay() }
    open var mask: UIView? { didSet { layer.mask = mask?.layer; oldValue?.masks = nil; mask?.masks = self } }
    /// Who it is the mask of: in no window itself, it moves where that one is in one.
    private weak var masks: UIView?
    private var showsSomewhere: Bool { window != nil || sequence(first: self, next: \.superview).contains { $0.masks?.showsSomewhere == true } }
    open var effectiveUserInterfaceLayoutDirection: UIUserInterfaceLayoutDirection { Self.userInterfaceLayoutDirection(for: semanticContentAttribute, relativeTo: traitCollection.layoutDirection == .rightToLeft ? .rightToLeft : .leftToRight) }
    /// Where a room in it is, that was counted from where words begin: what has to do with the way one reads is laid out from the left, and turned over here.
    final func mirrored(_ r: CGRect, in all: CGRect? = nil) -> CGRect { effectiveUserInterfaceLayoutDirection == .rightToLeft ? { CGRect(x: $0.minX + $0.maxX - r.maxX, y: r.minY, width: r.width, height: r.height) }(all ?? bounds) : r }
    /// A picture looks the other way where one reads from the other side, if it means to.
    final func turns(_ i: UIImage?) -> Bool { i?.turns == true && effectiveUserInterfaceLayoutDirection == .rightToLeft }
    open class func userInterfaceLayoutDirection(for a: UISemanticContentAttribute) -> UIUserInterfaceLayoutDirection { userInterfaceLayoutDirection(for: a, relativeTo: UIApplication.way) }
    open class func userInterfaceLayoutDirection(for a: UISemanticContentAttribute, relativeTo d: UIUserInterfaceLayoutDirection) -> UIUserInterfaceLayoutDirection { switch a { case .unspecified: d; case .forceRightToLeft: .rightToLeft; default: .leftToRight } }
    /// How it is on paper
    open func draw(_ rect: CGRect, for formatter: UIViewPrintFormatter) { layer.render(in: UIGraphicsGetCurrentContext()!) }
    open func setNeedsDisplay() { layer.setNeedsDisplay() }
    open func setNeedsDisplay(_ r: CGRect) { layer.setNeedsDisplay(r) }
    open func draw(_ rect: CGRect) {}
    open func draw(_ layer: CALayer, in ctx: CGContext) {
        // A part of a layer in tiles, away from the main thread: nobody there may hear which traits it is drawn by.
        if layer is CATiledLayer { UIGraphicsPushContext(ctx); defer { UIGraphicsPopContext() }; return draw(ctx.boundingBoxOfClipPath) }
        UIGraphicsPushContext(ctx); defer { UIGraphicsPopContext() }; hears(.drawing, { $0.setNeedsDisplay() }) { traitCollection.performAsCurrent { draw(bounds) } }
    }
    open func display(_ layer: CALayer) {}
    /// What a view of UIKit's own shows by itself. One of an app's has `draw`.
    open func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) {}
    open func paintOver(_ layer: CALayer, into list: DisplayList, scale: CGFloat) {}
    /// False where there is nothing to be seen, as in a view of no size.
    @discardableResult open func drawHierarchy(in rect: CGRect, afterScreenUpdates: Bool) -> Bool {
        guard let ctx = UIGraphicsGetCurrentContext(), !bounds.isEmpty, !rect.isEmpty else { return false }
        layer.layoutIfNeeded()
        // It is a picture of the screen. Where the context isn't as sharp as that, it is made larger or smaller as any other picture.
        let sharp = window?.screen.scale ?? UIScreen.main.scale
        if abs(hypot(ctx.ctm.a, ctx.ctm.b) * rect.width / bounds.width - sharp) > 0.001 {
            let k = CGSize(width: rect.width / bounds.width, height: rect.height / bounds.height), seen = ctx.boundingBoxOfClipPath.intersection(rect)
            guard !seen.isEmpty else { return true }
            // No more of it is painted than is let through, and as far around that as glass and blurs draw from.
            let room = seen.insetBy(dx: -128 * k.width, dy: -128 * k.height).intersection(rect)
            func px(_ x: CGFloat, _ k: CGFloat, _ way: FloatingPointRoundingRule) -> CGFloat { (x / k * sharp).rounded(way) / sharp }
            let a = CGPoint(x: px(room.minX - rect.minX, k.width, .down), y: px(room.minY - rect.minY, k.height, .down)), b = CGPoint(x: px(room.maxX - rect.minX, k.width, .up), y: px(room.maxY - rect.minY, k.height, .up))
            let part = CGRect(x: a.x, y: a.y, width: min(b.x, bounds.width) - a.x, height: min(b.y, bounds.height) - a.y)
            UIImage(cgImage: picture(scale: sharp, part: part), scale: sharp, orientation: .up).draw(in: CGRect(x: rect.minX + part.minX * k.width, y: rect.minY + part.minY * k.height, width: part.width * k.width, height: part.height * k.height))
            return true
        }
        let list = DisplayList(), k = CGSize(width: rect.width / bounds.width, height: rect.height / bounds.height)
        list.transform(CGAffineTransform(a: k.width, b: 0, c: 0, d: k.height, tx: rect.minX - bounds.minX * k.width, ty: rect.minY - bounds.minY * k.height))
        list.clip(.rect(bounds))
        layer.writeOwn(into: list, scale: max(1, abs(ctx.ctm.a)))
        ctx.add(.list(list))
        return true
    }
    open func snapshotView(afterScreenUpdates: Bool) -> UIView? {
        guard !bounds.isEmpty else { return nil }
        let k = window?.screen.scale ?? UIScreen.main.scale, v = UIImageView(image: UIImage(cgImage: picture(scale: k), scale: k, orientation: .up))
        v.frame = CGRect(origin: .zero, size: bounds.size)
        return v
    }

    // MARK: Layout
    open func setNeedsLayout() { layer.setNeedsLayout() }
    /// What a window does for each picture
    func passes() { Self.tellTraits(); layer.layoutIfNeeded(); for _ in 0..<4 where Ties.again || Self.tellTraits() { Ties.again = false; layer.layoutIfNeeded() } }
    open func layoutIfNeeded() {
        Self.tellTraits()
        bringRules()
        // What ties it may be another by now, and then the views around it are to be laid out first.
        if tied != nil || !translatesAutoresizingMaskIntoConstraints {
            _ = ground.solved()
            // Alone, what it says of itself is all there is: it gets that size around its middle.
            if superview == nil, !translatesAutoresizingMaskIntoConstraints, tied?.held.isEmpty == false { let s = systemLayoutSizeFitting(Self.layoutFittingCompressedSize); if bounds.size != s { bounds.size = CGSize(width: max(0, s.width) + 0, height: max(0, s.height) + 0) } }
        }
        layer.layoutIfNeeded()
        // An edge of the system's that only a place gave asks for places again.
        for _ in 0..<4 where Ties.again { Ties.again = false; layer.layoutIfNeeded() }
    }
    open func layoutSubviews() {}
    open func layoutSublayers(of layer: CALayer) {
        guard layer === self.layer else { return }
        seen {
            beginsTurn()
            layer.answersLayout()
            guard looksAtModels else { return lays() }
            hears(.layout, { $0.setNeedsLayout() }, lays)
        }
    }
    open func turns(_ layer: CALayer) { if layer === self.layer { seen { beginsTurn() } } }
    /// The first thing in its turn, before it lays out what is in it: measured, each view does all of this before those in it do any.
    private func beginsTurn() {
        hearsOfEdges()
        if saysProperties { bringOwnProperties() }
        controller?.appears()
    }
    private final var isLaying = false
    var tilesItself: Bool { false }
    private func lays() {
        isLaying = true
        defer { isLaying = false }
        if controller?.blank != nil { controller?.blanks() }
        (controller?.viewWillLayoutSubviews)?()
        if wantsRules || asksRules { bringRules() }
        if rare?.corners != nil { rounds() }
        placeByConstraints()
        layoutSubviews()
        (controller?.viewDidLayoutSubviews)?()
    }
    /// What it heard of a model: see Updates.swift. SwiftUI listens for itself.
    final var looks_: [Int: Hearing]?
    @_spi(Modules) open var looksAtModels: Bool { true }
    /// Whether it is to bring what it shows up to date; and whether one of those in it is.
    private var saysProperties = true
    /// What it shows is brought up to what there is, before anything is laid out, and without that.
    open func updateProperties() {}
    open func setNeedsUpdateProperties() { saysProperties = true; layer.isDue = true }
    /// Those around come before those in them.
    open func updatePropertiesIfNeeded() { Self.tellTraits(); if saysProperties { bringOwnProperties() }; for v in subviews { v.updatePropertiesIfNeeded() } }
    private func bringOwnProperties() {
        saysProperties = false
        if looksAtModels { seen { hears(.properties, { $0.setNeedsUpdateProperties() }) { controller?.updateProperties(); updateProperties() } } }
    }
    private func placeByConstraints() {
        guard let t = tied else { return }
        let g = ground
        if g === self { _ = solved() } else {
            t.ties = nil
            // Where it is now may have changed what the system says of its edges, or it scrolled.
            if g.tied?.ties?.isStale == true { _ = g.solved(); if g.layer.needsLayout() { Ties.again = true } }
        }
        let all = t.waiting
        t.waiting = []
        for v in all where v.superview === self { if let r = v.tied?.place { v.tied!.place = nil; v.go(to: r) } }
    }
    /// By its bounds and its centre, so that a view which has something to say about those is asked.
    private func go(to r: CGRect) {
        let a = layer.anchorPoint, at = CGPoint(x: r.minX + a.x * r.width, y: r.minY + a.y * r.height)
        if r.size != bounds.size { bounds.size = r.size }
        if at != layer.position { center = at }
    }
    /// It is about to have this size, other than by its bounds.
    func resizes(_ s: CGSize) {}
    open class var requiresConstraintBasedLayout: Bool { false }
    /// Whether it is to say its constraints anew; and whether one of those in it is.
    private var saysRules = true, wantsRules = true
    /// Somebody asked it, or one in it, to do so; whoever isn't asked does it only where there are constraints at all.
    private var asked = false, asksRules = false, hadRules = false
    /// Whether anybody says any in it: who is at the top of them all is asked, so another window's are of no matter.
    private var usesRules = false
    func useRules() { var v: UIView? = self; while let one = v, !one.usesRules { one.usesRules = true; v = one.superview } }
    open func updateConstraints() { saysRules = false }
    /// What lies in it may need another size: for a row of a list, which is as high as its content.
    func grew() {}
    open func needsUpdateConstraints() -> Bool { saysRules }
    open func setNeedsUpdateConstraints() {
        (saysRules, asked, asksRules) = (true, true, true)
        var top: UIView = self
        while let up = top.superview, !(up is UIWindow) { up.asksRules = true; top = up }
        // It is done as the one around all of them is laid out, and all of them say theirs for a first time.
        top.useRules()
        top.setNeedsLayout()
        needRules()
    }
    private func needRules() { wantsRules = true; var v = superview; while let up = v, !up.wantsRules { up.wantsRules = true; v = up.superview }; Frame.ask() }
    open func updateConstraintsIfNeeded() { Self.tellTraits(); bringRules() }
    /// Those in it say theirs first.
    func bringRules() {
        guard asksRules || wantsRules else { return }
        bringRules(sequence(first: self, next: { $0.superview }).contains { $0.usesRules })
    }
    private func bringRules(_ uses: Bool) {
        guard asksRules || wantsRules && uses else { return }
        asksRules = false
        if uses { wantsRules = false }
        for v in subviews { v.bringRules(uses) }
        if saysRules, asked || uses { (saysRules, asked, hadRules) = (false, false, true); seen { hears(.rules, { $0.setNeedsUpdateConstraints() }) { if let controller { controller.updateViewConstraints() } else { updateConstraints() } } } }
    }
    /// What of it stands in line with others, without its shadow and the like
    open var alignmentRectInsets: UIEdgeInsets { .zero }
    open func alignmentRect(forFrame r: CGRect) -> CGRect { r.inset(by: alignmentRectInsets) }
    open func frame(forAlignmentRect r: CGRect) -> CGRect { let e = alignmentRectInsets; return r.inset(by: UIEdgeInsets(top: -e.top, left: -e.left, bottom: -e.bottom, right: -e.right)) }
    /// Who has its first and its last line of words
    open var forFirstBaselineLayout: UIView { forLastBaselineLayout }
    open var forLastBaselineLayout: UIView { forBaselineLayout() }
    /// What was asked before there were two of them
    open func forBaselineLayout() -> UIView { self }
    /// Where that line is: at a part of its height, and so much further down. `wide`: how wide words are that break.
    /// Whether it has words, whose line others can go by
    var hasLine: Bool { false }
    func line(last: Bool, wide: CGFloat?) -> (part: CGFloat, more: CGFloat) { (last ? 1 : 0, 0) }
    /// How high it is depends on how wide.
    var wrapsWords: Bool { false }
    /// How wide it is to be while constraints are worked out; 0 as wide as its words.
    var roomGiven: CGFloat? { get { nil } set {} }
    open func sizeThatFits(_ size: CGSize) -> CGSize { bounds.size }
    /// Its first corner stays where it is, or its middle if it is turned or larger than it is.
    open func sizeToFit() { guard transform == .identity else { bounds.size = sizeThatFits(bounds.size); return }; let at = frame.origin; bounds.size = sizeThatFits(bounds.size); let now = frame.origin; if now != at { center = CGPoint(x: center.x + at.x - now.x, y: center.y + at.y - now.y) } }
    open var intrinsicContentSize: CGSize { CGSize(width: UIView.noIntrinsicMetric, height: UIView.noIntrinsicMetric) }
    open func invalidateIntrinsicContentSize() {
        if !translatesAutoresizingMaskIntoConstraints { superview?.tiesChanged() }
        Keyboard.grew(self)
        if isHosted { Self.hosts[ObjectIdentifier(self)]?() }
    }
    /// It stands in a tree of SwiftUI, which hears when it wants another size.
    @_spi(Modules) public final func tellsOfSize(_ changed: (() -> Void)?) { isHosted = changed != nil; Self.hosts[ObjectIdentifier(self)] = changed }
    final var isHosted = false
    private static var hosts: [ObjectIdentifier: () -> Void] = [:]
    public static let noIntrinsicMetric: CGFloat = -1
    public nonisolated static let layoutFittingCompressedSize = CGSize.zero, layoutFittingExpandedSize = CGSize(width: 10_000, height: 10_000)
    open func systemLayoutSizeFitting(_ size: CGSize) -> CGSize { systemLayoutSizeFitting(size, withHorizontalFittingPriority: .fittingSizeLevel, verticalFittingPriority: .fittingSizeLevel) }
    open func systemLayoutSizeFitting(_ size: CGSize, withHorizontalFittingPriority: UILayoutPriority, verticalFittingPriority: UILayoutPriority) -> CGSize {
        bringRules()
        // None says anything of it.
        if tied?.held.isEmpty != false, !(self is UIStackView), !subviews.contains(where: { !$0.translatesAutoresizingMaskIntoConstraints }) {
            // What knows its own size keeps it, whatever is asked; words in lines are as large as they are in that width.
            let own = wrapsWords && size.width > 0 ? sizeThatFits(size) : intrinsicContentSize, free = translatesAutoresizingMaskIntoConstraints ? bounds.size : .zero
            func one(_ own: CGFloat, _ free: CGFloat, _ to: CGFloat, _ p: UILayoutPriority) -> CGFloat { own >= 0 ? own : p == .required ? to : free }
            return CGSize(width: one(own.width, free.width, size.width, withHorizontalFittingPriority), height: one(own.height, free.height, size.height, verticalFittingPriority))
        }
        let n = Ties(self, fit: (size, withHorizontalFittingPriority.rawValue, verticalFittingPriority.rawValue)).fitting, k = max(1, traitCollection.displayScale)
        return CGSize(width: (n.width * k - 0.001).rounded(.up) / k, height: (n.height * k - 0.001).rounded(.up) / k)
    }
    open func setContentHuggingPriority(_ p: UILayoutPriority, for axis: NSLayoutConstraint.Axis) { if tied?.hugs[axis.rawValue] != p { needTied().hugs[axis.rawValue] = p; superview?.tiesChanged() } }
    open func setContentCompressionResistancePriority(_ p: UILayoutPriority, for axis: NSLayoutConstraint.Axis) { if tied?.resists[axis.rawValue] != p { needTied().resists[axis.rawValue] = p; superview?.tiesChanged() } }
    open func contentHuggingPriority(for axis: NSLayoutConstraint.Axis) -> UILayoutPriority { tied?.hugs[axis.rawValue] ?? usualHug }
    open func contentCompressionResistancePriority(for axis: NSLayoutConstraint.Axis) -> UILayoutPriority { tied?.resists[axis.rawValue] ?? usualResistance }
    /// Before somebody says something else
    var usualHug: UILayoutPriority { .defaultLow }
    var usualResistance: UILayoutPriority { .defaultHigh }
    /// What is to stay free at its edges: what it was told, and as much more as is not safe there.
    open var layoutMargins: UIEdgeInsets {
        get {
            let turned = effectiveUserInterfaceLayoutDirection == .rightToLeft
            func plain(_ e: NSDirectionalEdgeInsets) -> UIEdgeInsets { UIEdgeInsets(top: e.top, left: turned ? e.trailing : e.leading, bottom: e.bottom, right: turned ? e.leading : e.trailing) }
            var m = tied?.margins ?? plain(tied?.ways ?? usualMargins)
            if let controller, controller.viewRespectsSystemMinimumLayoutMargins { let e = plain(controller.systemMinimumLayoutMargins); m = UIEdgeInsets(top: max(m.top, e.top), left: max(m.left, e.left), bottom: max(m.bottom, e.bottom), right: max(m.right, e.right)) }
            if insetsLayoutMarginsFromSafeArea { let e = safeAreaInsets; m.top += e.top; m.left += e.left; m.bottom += e.bottom; m.right += e.right }
            if preservesSuperviewLayoutMargins, let superview {
                let u = superview.layoutMargins, f = frame, b = superview.bounds
                m = UIEdgeInsets(top: max(m.top, u.top - f.minY + b.minY), left: max(m.left, u.left - f.minX + b.minX), bottom: max(m.bottom, u.bottom - b.maxY + f.maxY), right: max(m.right, u.right - b.maxX + f.maxX))
            }
            return m
        }
        set { let t = needTied(); (t.margins, t.ways) = (newValue, nil); marginsChanged() }
    }
    open var directionalLayoutMargins: NSDirectionalEdgeInsets {
        get { let m = layoutMargins, turned = effectiveUserInterfaceLayoutDirection == .rightToLeft; return NSDirectionalEdgeInsets(top: m.top, leading: turned ? m.right : m.left, bottom: m.bottom, trailing: turned ? m.left : m.right) }
        set { let t = needTied(); (t.margins, t.ways) = (nil, newValue); marginsChanged() }
    }
    open var preservesSuperviewLayoutMargins = false { didSet { if preservesSuperviewLayoutMargins != oldValue { marginsChanged() } } }
    open var insetsLayoutMarginsFromSafeArea = true { didSet { if insetsLayoutMarginsFromSafeArea != oldValue { marginsChanged() } } }
    /// Before somebody says something else
    var usualMargins: NSDirectionalEdgeInsets { controller == nil ? NSDirectionalEdgeInsets(top: 8, leading: 8, bottom: 8, trailing: 8) : .zero }
    private func marginsChanged() { layoutMarginsDidChange(); controller?.viewLayoutMarginsDidChange(); if tied?.ties != nil || tied?.held.isEmpty == false { tiesChanged() }; for v in subviews where v.preservesSuperviewLayoutMargins { v.marginsChanged() } }
    open func layoutMarginsDidChange() { setNeedsLayout() }
    /// The part of what is kept clear at the edges of who it is in that falls on this view: never more than that, wherever it lies.
    open var safeAreaInsets: UIEdgeInsets { clearHere ?? .zero }
    /// Nothing as long as it is in no window.
    /// The view of a controller that is taken away keeps what it was told last: measured.
    final var clearHere: UIEdgeInsets? { guard let up = superview ?? madeFor else { return controller == nil || edges == .zero ? nil : edges }; return up.handed(to: self).map { kept(of: $0) } }
    func handed(to v: UIView) -> UIEdgeInsets? { clearHere.map { hands($0) } }
    /// What those in it are told, of what it keeps clear of itself: a view that scrolls has made room for some of it.
    func hands(_ own: UIEdgeInsets) -> UIEdgeInsets { own }
    /// Where its edges are for those in it
    var pane: CGRect { bounds }
    func kept(of all: UIEdgeInsets) -> UIEdgeInsets {
        // In what SwiftUI hosts it is as SwiftUI says.
        var e = UIEdgeInsets.zero
        if let c = tied?.clear { e = c } else if all != .zero, let up = superview ?? madeFor {
            // By its frame: where it is scrolled to makes no difference, not even of a rounding, which a scroll view would follow for ever.
            let f = layer.frame, b = up.pane
            func part(_ n: CGFloat, _ off: CGFloat) -> CGFloat { n <= 0 ? 0 : max(0, min(n, n - off)) }
            e = UIEdgeInsets(top: part(all.top, f.minY - b.minY), left: part(all.left, f.minX - b.minX), bottom: part(all.bottom, b.maxY - f.maxY), right: part(all.right, b.maxX - f.maxX))
        }
        // A controller on the way may want more, and that goes for all that is in its view.
        if UIViewController.someWantMore, let m = controller?.additionalSafeAreaInsets { e.top += m.top; e.left += m.left; e.bottom += m.bottom; e.right += m.right }
        return e
    }
    /// Who it is in moved it, or scrolled: if what is kept clear of it is something else now, it is laid out for that, and so are those in it.
    final func clears(of all: UIEdgeInsets) {
        let now = kept(of: all)
        guard now != edges else { return }
        if wantsEdges { tells(now) } else { edges = now }
        setNeedsLayout()
        if tied?.ties != nil || tied?.held.isEmpty == false { tiesChanged() }
        let down = hands(now)
        for v in subviews { v.clears(of: down) }
    }
    private static var someAreClear = false
    /// SwiftUI says how much of its edges the bars around it cover. Nothing: it is as the window says.
    @_spi(Modules) public final func keepsClear(of e: UIEdgeInsets?) {
        guard tied?.clear != e else { return }
        needTied().clear = e
        Self.someAreClear = true
        clearChanged()
    }
    /// What is clear of it is something else now, for it and all that is in it.
    func clearChanged() { hearsOfEdges(); setNeedsLayout(); if tied?.ties != nil || tied?.held.isEmpty == false { tiesChanged() }; for v in subviews { v.clearChanged() } }
    open func safeAreaInsetsDidChange() {}
    /// What it was last told that it has to keep clear of, and whether its kind may want to know
    private final var edges = UIEdgeInsets.zero
    private static var kinds: [ObjectIdentifier: Bool] = [:]
    private final var wantsEdges: Bool {
        if controller != nil { return true }
        let kind = type(of: self), id = ObjectIdentifier(kind)
        return Self.kinds[id] ?? { let n = String(reflecting: kind), w = !n.hasPrefix("UIKit.") && !n.hasPrefix("SwiftUI.") || self is UICollectionView || self is UIListContentView || n.contains("Host"); Self.kinds[id] = w; return w }()
    }
    private func hearsOfEdges() {
        guard inWindow != nil, wantsEdges, controller?.isLeaving != true else { return }
        let now = safeAreaInsets
        if now != edges { tells(now) }
    }
    private func tells(_ now: UIEdgeInsets) {
        edges = now
        safeAreaInsetsDidChange()
        controller?.viewSafeAreaInsetsDidChange()
        if insetsLayoutMarginsFromSafeArea { layoutMarginsDidChange(); controller?.viewLayoutMarginsDidChange() }
    }
    /// The keyboard came, went or has another height. Views that make room for it are laid out again.
    @_spi(Modules) open func keyboardMoved() {
        // What is tied to the top of the keys goes with them.
        if inWindow != nil, tied?.own.contains(where: { $0.name == "UIViewKeyboardLayoutGuide" }) == true {
            tiesChanged()
            if Keyboard.sways { ground.layoutIfNeeded() }
        }
        for v in subviews { v.keyboardMoved() }
    }

    // MARK: Fingers
    open var isUserInteractionEnabled = true, isMultipleTouchEnabled = false, isExclusiveTouch = false
    @objc(pointInside:withEvent:) open func point(inside p: CGPoint, with event: UIEvent?) -> Bool { bounds.contains(p) }
    @objc(hitTest:withEvent:) open func hitTest(_ p: CGPoint, with event: UIEvent?) -> UIView? {
        let reach = layer.reach
        guard isUserInteractionEnabled, !isHidden, alpha >= 0.01 || reach != .going && layer.asShown().opacity >= 0.01, point(inside: p, with: event) else { return nil }
        if reach == .alone { return self }
        for one in subviews.reversed() { if let hit = one.hitTest(one.layer.reach == .going ? one.convert(p, from: self) : p.applying(one.layer.asShown().toSuper.inverted()), with: event) { return hit } }
        return self
    }
    private(set) var hands: [UIGestureRecognizer]?
    open var gestureRecognizers: [UIGestureRecognizer]? {
        get { hands }
        set { for g in hands ?? [] where newValue?.contains(where: { $0 === g }) != true { removeGestureRecognizer(g) }; for g in newValue ?? [] where g.on !== self { addGestureRecognizer(g) } }
    }
    /// The finger that moved so far is for something that lies in it, and nothing around that goes with it.
    @_spi(Modules) open func isOthers(_ d: CGPoint) -> Bool { false }
    /// Before the others, which it is told of a finger before.
    func insertGestureRecognizer(_ g: UIGestureRecognizer) { hands = [g] + (hands ?? []); g.on = self }
    open func addGestureRecognizer(_ g: UIGestureRecognizer) { g.view?.removeGestureRecognizer(g); hands = (hands ?? []) + [g]; g.on = self }
    open func removeGestureRecognizer(_ g: UIGestureRecognizer) { hands?.removeAll { $0 === g }; if g.on === self { g.on = nil } }
    open func gestureRecognizerShouldBegin(_ g: UIGestureRecognizer) -> Bool { true }
    private var does: [any UIInteraction] = []
    open var interactions: [any UIInteraction] {
        get { does }
        set { for i in does where !newValue.contains(where: { $0 === i }) { removeInteraction(i) }; for i in newValue where !does.contains(where: { $0 === i }) { addInteraction(i) } }
    }
    open func addInteraction(_ i: any UIInteraction) { i.willMove(to: self); does.append(i); i.didMove(to: self) }
    open func removeInteraction(_ i: any UIInteraction) { i.willMove(to: nil); does.removeAll { $0 === i }; i.didMove(to: nil) }
    open var canBecomeFocused: Bool { false }
    open var isFocused: Bool { false }
    open var focusEffect: UIFocusEffect?
    open var preferredFocusEnvironments: [any UIFocusEnvironment] { [] }
    open func setNeedsFocusUpdate() {}
    open func updateFocusIfNeeded() {}
    open func shouldUpdateFocus(in context: UIFocusUpdateContext) -> Bool { true }
    open func didUpdateFocus(in context: UIFocusUpdateContext, with coordinator: UIFocusAnimationCoordinator) {}

    // MARK: Traits
    open var overrideUserInterfaceStyle = UIUserInterfaceStyle.unspecified { didSet { if oldValue != overrideUserInterfaceStyle { traitsTurn() } } }
    private final var overrides: TraitChanges?
    open var traitOverrides: any UITraitOverrides {
        get { overrides ?? { let o = TraitChanges { [weak self] in self?.traitsTurn() }; overrides = o; return o }() }
        set { overrides = newValue as? TraitChanges }
    }
    open var traitCollection: UITraitCollection {
        if waits { return lastTraits ?? outer }
        let from = controller?.givenTraits ?? outer, limits = rare?.least != nil || rare?.most != nil
        guard overrideUserInterfaceStyle != .unspecified || overrides?.all.isEmpty == false || limits else { return from }
        if let mixed, mixed.of === from { return mixed.to }
        let to = from.modifyingTraits { t in
            for one in overrides?.all.values ?? [:].values { one(&t) }
            if overrideUserInterfaceStyle != .unspecified { t.userInterfaceStyle = overrideUserInterfaceStyle }
            if limits { let s = t.preferredContentSizeCategory; if let least = rare?.least, s < least { t.preferredContentSizeCategory = least } else if let most = rare?.most, most < s { t.preferredContentSizeCategory = most } }
        }
        mixed = (from, to)
        return to
    }
    /// What that gives, for as long as what is around it is the same
    private final var mixed: (of: UITraitCollection, to: UITraitCollection)?
    /// What is around it. One that is in nothing is as the place that it was in last, or as the controller whose view was being made when it was: measured.
    final var outer: UITraitCollection {
        let from = (superview ?? madeFor)?.traitCollection ?? (self as? UIWindow).map { $0.windowScene?.traitCollection ?? UIScreen.main.traitCollection } ?? around ?? UIScreen.main.traitCollection
        guard let s = surroundings else { return from }
        if let m = s.mixed, m.of === from { return m.to }
        let to = from.modifyingTraits { t in t.userInterfaceStyle = s.style; t[UITraitLayoutDirection.self] = s.way == .rightToLeft ? .rightToLeft : .leftToRight; for b in s.more { b(&t) } }
        s.mixed = (from, to)
        return to
    }
    private final var around = UIView.cradle
    /// What a controller is like whose view is being made, or a list that is asked for a row
    private static var cradle: UITraitCollection?
    static func cradled<T>(_ t: UITraitCollection, _ current: UITraitCollection? = nil, _ f: () -> T) -> T {
        let was = cradle
        cradle = t === UIScreen.main.traitCollection ? nil : t
        defer { cradle = was }
        return (current ?? t).asCurrent(f)
    }
    /// Something else was said of it. It is told so, and is so, from before the next layout on, whatever is said until then: measured.
    private final var waits = false
    private static var turning: [UIView] = [], after: [() -> Void] = []
    final func traitsTurn() {
        mixed = nil
        guard !waits else { return }
        let new = self is UIWindow ? traitCollection : nil
        waits = true
        Self.turning.append(self)
        Frame.ask()
        if let w = self as? UIWindow, let new, lastTraits?.isEqual(new) != true, let then = w.turns(new, hasDyes: new.hasDifferentColorAppearance(comparedTo: lastTraits)) { Self.after.append(then) }
    }
    /// Tells all that wait, those around first.
    @discardableResult static func tellTraits() -> Bool {
        guard !turning.isEmpty else { return false }
        let all = turning.map { v in (v, sequence(first: v, next: \.superview).reduce(0) { n, _ in n + 1 }) }.sorted { $0.1 < $1.1 }, then = after
        (turning, after) = ([], [])
        for (v, _) in all where v.waits { v.traitsMayHaveChanged() }
        then.forEach { $0() }
        return true
    }
    /// The system's own views say it of what they are made of, and that is so at once.
    final func has(_ say: (inout any UITraitOverrides) -> Void) { say(&traitOverrides); mixed = nil; traitsMayHaveChanged() }
    /// What a row is made for, and is as, before it is in it
    var madeFor: UIView? { nil }
    /// A row of something takes what that is like as it is made, and so its size for that.
    final func settle() { if superview == nil, let madeFor, lastTraits !== madeFor.traitCollection { traitsMayHaveChanged() } }
    /// What few views have: ViewMore.swift
    final var rare: Rare?
    /// Where it is in SwiftUI's tree other colours may hold, or words may go the other way, than in the view it is in.
    @_spi(Modules) public final class Surroundings {
        let style: UIUserInterfaceStyle, way: UIUserInterfaceLayoutDirection
        /// Traits of an app's own, and which ones they are
        let more: [(inout any UIMutableTraits) -> Void], stamp: Int
        fileprivate var mixed: (of: UITraitCollection, to: UITraitCollection)?
        public init(_ s: UIUserInterfaceStyle, _ w: UIUserInterfaceLayoutDirection, _ more: [(inout any UIMutableTraits) -> Void] = [], _ stamp: Int = 0) { (style, way, self.more, self.stamp) = (s, w, more, stamp) }
    }
    @_spi(Modules) public final var surroundings: Surroundings? { didSet { if oldValue?.style != surroundings?.style || oldValue?.way != surroundings?.way || oldValue?.stamp != surroundings?.stamp { traitsMayHaveChanged(); setNeedsDisplay() } } }
    /// What it was like when it was told last
    private final var lastTraits: UITraitCollection?
    private var watches: [TraitWatch] = []
    func watch(_ w: TraitWatch) { watches.append(w) }
    func unwatch(_ r: any UITraitChangeRegistration) { watches.removeAll { $0 === r as AnyObject } }
    private var isUnderWindow: Bool { var v = self; while let up = v.superview { v = up }; return v is UIWindow && v !== self }
    final func traitsMayHaveChanged() { traitsMayHaveChanged(deep: true) }
    /// It alone, or all in it too
    func traitsMayHaveChanged(deep: Bool) {
        waits = false
        let was = lastTraits, now = traitCollection, first = was == nil, turns = was.map { $0 !== now && !$0.isEqual(now) } ?? false
        let isSomewhere = !first || madeFor != nil || self is UIWindow || isUnderWindow
        if isSomewhere { lastTraits = now }
        if turns, let was {
            Stamps.turned(self)
            if was.layoutDirection != now.layoutDirection { goesTheOtherWay() }
            // An app's own may have looked at them in any of these.
            if wantsEdges { setNeedsUpdateProperties(); setNeedsLayout(); setNeedsDisplay() }
        }
        // One that was made before it was anywhere has the colours of nowhere.
        if turns || first, backgroundColor != nil { grounds() }
        // Measured: one that comes to where it is seen for the first time hears of it too, as if it had been as it was made.
        if let was = was ?? (isUnderWindow ? around ?? UIScreen.main.traitCollection : nil), turns || first {
            controller?.traitsTurned(first: first)
            now.performAsCurrent {
                traitCollectionDidChange(was)
                for one in watches where one.traits.contains(where: { now.says($0, otherThan: was) }) { one.told(self, was) }
            }
        }
        if deep { for one in subviews { one.traitsMayHaveChanged() } }
    }
    open func traitCollectionDidChange(_ previous: UITraitCollection?) {}

    /// What moves only when its layer is told so by `Motion`.
    open func action(for layer: CALayer, forKey event: String) -> (any CAAction)? {
        guard let m = Motion.now, Self.areAnimationsEnabled, let a = m.action(event, on: layer) else { return NSNull() }
        return a
    }
    public class func performWithoutAnimation(_ actions: () -> Void) {
        let was = areAnimationsEnabled, flushes = was && Motion.now?.flushes == true
        if flushes { Motion.flush() }
        areAnimationsEnabled = false
        actions()
        if flushes { Motion.flush() }
        areAnimationsEnabled = was
    }
    public private(set) static var areAnimationsEnabled = true
    public class func setAnimationsEnabled(_ on: Bool) { areAnimationsEnabled = on }

    open override var accessibilityFrame: CGRect { get { hear(\.frame) ?? window.map { convert(bounds, to: $0).offsetBy(dx: $0.frame.minX, dy: $0.frame.minY) } ?? .zero } set { say(\.frame, newValue) } }
}
@_foreign public nonisolated enum UISemanticContentAttribute: Int, Sendable { case unspecified, playback, spatial, forceLeftToRight, forceRightToLeft }
@MainActor @preconcurrency public protocol UITraitOverrides: UIMutableTraits { func contains(_ t: any UITraitDefinition.Type) -> Bool; mutating func remove(_ t: any UITraitDefinition.Type) }
final class TraitChanges: UITraitOverrides {
    var all: [ObjectIdentifier: (inout any UIMutableTraits) -> Void] = [:], values: [ObjectIdentifier: Any] = [:]
    let told: () -> Void
    init(_ told: @escaping () -> Void) { self.told = told }
    nonisolated subscript<T: UITraitDefinition>(trait: T.Type) -> T.Value {
        get { nonisolated(unsafe) let t = trait; return MainActor.assumeIsolated { Given(values[ObjectIdentifier(t)] as? T.Value ?? T.defaultValue) }.value }
        set { nonisolated(unsafe) let (t, v) = (trait, newValue); MainActor.assumeIsolated { values[ObjectIdentifier(t)] = v; all[ObjectIdentifier(t)] = { $0[t] = v }; told() } }
    }
    func contains(_ t: any UITraitDefinition.Type) -> Bool { all[ObjectIdentifier(t)] != nil }
    func remove(_ t: any UITraitDefinition.Type) { all[ObjectIdentifier(t)] = nil; values[ObjectIdentifier(t)] = nil; told() }
}
/// Carries a value out of a closure that says it runs on the main actor.
nonisolated struct Given<T>: @unchecked Sendable { let value: T; init(_ v: T) { value = v } }

open class UIFocusEffect: NSObject {}
@MainActor @preconcurrency public protocol UIFocusEnvironment: NSObjectProtocol {
    var preferredFocusEnvironments: [any UIFocusEnvironment] { get }
    var parentFocusEnvironment: (any UIFocusEnvironment)? { get }
    var focusItemContainer: (any UIFocusItemContainer)? { get }
    func setNeedsFocusUpdate()
    func updateFocusIfNeeded()
    func shouldUpdateFocus(in context: UIFocusUpdateContext) -> Bool
    func didUpdateFocus(in context: UIFocusUpdateContext, with coordinator: UIFocusAnimationCoordinator)
    func soundIdentifierForFocusUpdate(in context: UIFocusUpdateContext) -> UIFocusSoundIdentifier?
    var focusGroupIdentifier: String? { get }
}
@MainActor @preconcurrency public protocol UIFocusItemContainer: NSObjectProtocol {
    var coordinateSpace: any UICoordinateSpace { get }
    func focusItems(in rect: CGRect) -> [any UIFocusItem]
}
@MainActor @preconcurrency public protocol UIFocusItem: UIFocusEnvironment {
    var canBecomeFocused: Bool { get }
    var isFocused: Bool { get }
    var frame: CGRect { get }
    var focusEffect: UIFocusEffect? { get }
    var focusGroupPriority: UIFocusGroupPriority { get }
    var focusItemDeferralMode: UIFocusItemDeferralMode { get }
    var isTransparentFocusItem: Bool { get }
    func didHintFocusMovement(_ hint: UIFocusMovementHint)
}
extension UIView {
    /// Whether somebody writes in it, or in something that is in it.
    var holdsFocus: Bool { (window?.holder as? UIView)?.isDescendant(of: self) == true }
    /// Whether something in it waited for a link.
    @objc @_spi(Modules) open func takes(_ url: URL) -> Bool { false }
}
extension UIFocusEnvironment {
    public func soundIdentifierForFocusUpdate(in context: UIFocusUpdateContext) -> UIFocusSoundIdentifier? { nil }
    public var focusGroupIdentifier: String? { parentFocusEnvironment?.focusGroupIdentifier }
    /// Whether one is this one, or within it.
    public func contains(_ one: any UIFocusEnvironment) -> Bool { var at: (any UIFocusEnvironment)? = one; while let now = at { if now === self { return true }; at = now.parentFocusEnvironment }; return false }
}
extension UIFocusItem {
    public var isFocused: Bool { false }
    public var focusEffect: UIFocusEffect? { nil }
    public var focusGroupPriority: UIFocusGroupPriority { .ignored }
    public var focusItemDeferralMode: UIFocusItemDeferralMode { .automatic }
    public var isTransparentFocusItem: Bool { false }
    public func didHintFocusMovement(_ hint: UIFocusMovementHint) {}
}
extension UIViewController: UIFocusEnvironment {
    public var parentFocusEnvironment: (any UIFocusEnvironment)? { parent ?? viewIfLoaded?.superview }
    public var focusItemContainer: (any UIFocusItemContainer)? { viewIfLoaded }
    @objc open var preferredFocusEnvironments: [any UIFocusEnvironment] { viewIfLoaded.map { [$0] } ?? [] }
    @objc open func setNeedsFocusUpdate() {}
    @objc open func updateFocusIfNeeded() {}
    @objc open func shouldUpdateFocus(in context: UIFocusUpdateContext) -> Bool { true }
    @objc open func didUpdateFocus(in context: UIFocusUpdateContext, with coordinator: UIFocusAnimationCoordinator) {}
}
extension UIView: UIFocusItem, UIFocusItemContainer {
    public var parentFocusEnvironment: (any UIFocusEnvironment)? { superview }
    public var focusItemContainer: (any UIFocusItemContainer)? { self }
    public func focusItems(in rect: CGRect) -> [any UIFocusItem] { subviews.filter { $0.frame.intersects(rect) } }
    public var coordinateSpace: any UICoordinateSpace { self }
    /// Whoever types in here stops. Whether nobody does any more.
    @discardableResult public func endEditing(_ force: Bool) -> Bool {
        // What stands over the keys has its focus where the one stands who brought it.
        guard let one = window?.first ?? windowOfResponder?.first, let v = one as? UIView, v === self || v.isDescendant(of: self) || self is UIWindow else { return true }
        return one.resignFirstResponder()
    }
    /// What a finger of who hears the screen finds at a place: the one on top that says something.
    public func accessibilityHitTest(_ p: CGPoint, event: UIEvent?) -> Any? {
        guard !isHidden, alpha > 0, !accessibilityElementsHidden, bounds.contains(p) || !clipsToBounds else { return nil }
        if isAccessibilityElement { return bounds.contains(p) ? self : nil }
        if let all = accessibilityElements {
            let at = window.map { convert(p, to: $0) } ?? p
            return all.first { ($0 as? NSObject)?.accessibilityFrame.contains(at) == true }
        }
        for v in subviews.reversed() { if let one = v.accessibilityHitTest(convert(p, to: v), event: event) { return one } }
        return nil
    }
}
@MainActor @preconcurrency public final class UIFocusSystem: NSObject {
    public weak var focusedItem: (any UIFocusItem)?
    /// Nothing has the focus on a phone without a keyboard of its own.
    public class func focusSystem(for environment: any UIFocusEnvironment) -> UIFocusSystem? { nil }
    public func requestFocusUpdate(to environment: any UIFocusEnvironment) {}
    public func updateFocusIfNeeded() {}
}

@MainActor @preconcurrency open class UIImageView: UIView {
    /// The button that it is in has a kind, and says itself what it is.
    var isNameless = false
    /// What its picture is called, unless it has a name of its own.
    open override var accessibilityLabel: String? { get { super.accessibilityLabel ?? (isNameless ? nil : image?.accessibilityLabel) } set { super.accessibilityLabel = newValue } }
    open override var accessibilityIdentifier: String? { get { super.accessibilityIdentifier ?? (isNameless ? nil : image?.accessibilityIdentifier) } set { super.accessibilityIdentifier = newValue } }
    open var image: UIImage? { didSet { if image !== oldValue, !CALayer.isQuiet { layer.changes { [self, old = oldValue] in let new = image; image = old; return { self.image = new } }; changed(); if image?.images != nil { run() } else if oldValue?.images != nil, animationImages == nil { stopAnimating() } } } }
    open var highlightedImage: UIImage? { didSet { if isHighlighted { changed() } } }
    open var isHighlighted = false { didSet { if isHighlighted != oldValue, highlightedImage != nil { changed() } } }
    open var preferredSymbolConfiguration: UIImage.SymbolConfiguration? { didSet { if preferredSymbolConfiguration !== oldValue { changed() } } }
    private func changed() { setNeedsDisplay(); if !translatesAutoresizingMaskIntoConstraints || isHosted { invalidateIntrinsicContentSize() } }
    /// How dark it is while the button that it is in is pressed
    var shade: CGFloat? { didSet { if shade != oldValue { setNeedsDisplay() } } }
    /// Moves that are on, and the symbol that goes as another one comes: SymbolEffects.swift
    var moving: SymbolMoving?, swap: (old: UIImage, way: SymbolSwap)?
    open override func tintColorDidChange() { super.tintColorDidChange(); setNeedsDisplay() }
    override func traitsMayHaveChanged(deep: Bool) { super.traitsMayHaveChanged(deep: deep); if adjustsImageSizeForAccessibilityContentSizeCategory { changed() } }
    public init(image: UIImage? = nil) { super.init(frame: CGRect(origin: .zero, size: image?.size ?? .zero)); self.image = image; isUserInteractionEnabled = false; if image?.images != nil { run() } }
    public convenience init(image: UIImage?, highlightedImage h: UIImage?) { self.init(image: image); highlightedImage = h }
    open var adjustsImageSizeForAccessibilityContentSizeCategory = false { didSet { if adjustsImageSizeForAccessibilityContentSizeCategory != oldValue { changed() } } }
    open var preferredImageDynamicRange = UIImage.DynamicRange.unspecified
    /// What it is told, as Apple's simulator has it, whatever the picture is.
    open var imageDynamicRange: UIImage.DynamicRange { preferredImageDynamicRange == .unspecified ? .standard : preferredImageDynamicRange }

    // MARK: One after the other
    open var animationImages: [UIImage]? { didSet { if runs != nil { stopAnimating() } } }
    open var highlightedAnimationImages: [UIImage]?
    /// 0 for a thirtieth of a second each, and over and over
    open var animationDuration: TimeInterval = 0, animationRepeatCount = 0
    /// When it began, and which it was that began: a later one has nothing to do with the clock of one before.
    private var runs: (at: Double, turn: Int)?, turn = 0
    private var frames: [UIImage]? { isHighlighted ? highlightedAnimationImages ?? animationImages ?? highlightedImage?.images ?? image?.images : animationImages ?? image?.images }
    private var lasts: Double { let n = animationImages == nil ? shown?.duration ?? 0 : animationDuration; return n > 0 ? n : Double(frames?.count ?? 1) / 30 }
    /// A picture that runs by itself isn't what it starts.
    private var isStarted = false
    open var isAnimating: Bool { runs != nil && isStarted }
    open func startAnimating() { run(); isStarted = runs != nil }
    private func run() {
        guard let all = frames, !all.isEmpty else { return }
        turn += 1
        runs = (Frame.time, turn)
        setNeedsDisplay()
        step(turn)
    }
    open func stopAnimating() { guard runs != nil else { return }; (runs, isStarted) = (nil, false); setNeedsDisplay() }
    private func step(_ own: Int) {
        guard let all = frames, let r = runs, r.turn == own else { return }
        let each = lasts / Double(all.count), gone = Frame.time - r.at, times = animationImages == nil ? 0 : animationRepeatCount
        if times > 0, gone >= lasts * Double(times) - 1e-6 { return stopAnimating() }
        Frame.after(each - gone.truncatingRemainder(dividingBy: each)) { [weak self] in guard let self, self.runs?.turn == own else { return }; self.setNeedsDisplay(); self.step(own) }
    }
    /// The one whose time it is
    private var now: UIImage? { runs.flatMap { r in frames.map { $0[min($0.count - 1, Int(((Frame.time - r.at) / lasts).truncatingRemainder(dividingBy: 1) * Double($0.count) + 1e-6))] } } }
    public override init(frame: CGRect) { super.init(frame: frame); isUserInteractionEnabled = false }
    public required init?(coder: NSCoder) { super.init(coder: coder); coder.nib?.read(self) }
    private var shown: UIImage? { if animationImages != nil, let now { return now }; let i = isHighlighted ? highlightedImage ?? image : image; return preferredSymbolConfiguration.flatMap { c in i?.symbolName == nil ? nil : i?.shown(by: c) } ?? (adjustsImageSizeForAccessibilityContentSizeCategory ? i?.grown(traitCollection) : i) }
    /// All of what it shows, with what of a symbol is over and under the letters
    var whole: CGSize { shown?.size ?? .zero }
    open override func sizeThatFits(_ size: CGSize) -> CGSize { (shown ?? animationImages?.first)?.size ?? .zero }
    /// It is lined up by what its picture is lined up by: a symbol's badge and what of it is over or under the capitals of its line stay out of that.
    open override var alignmentRectInsets: UIEdgeInsets { shown?.alignmentRectInsets ?? .zero }
    open override var intrinsicContentSize: CGSize { (shown ?? animationImages?.first).map { i in let s = i.size, e = i.alignmentRectInsets; return CGSize(width: s.width - e.left - e.right, height: s.height - e.top - e.bottom) } ?? super.intrinsicContentSize }
    open override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) {
        guard let i = now ?? shown else { return }
        // Symbols keep their proportions unless they are to fill the view.
        let part = layer.contentsRect, isPart = part != CGRect(x: 0, y: 0, width: 1, height: 1), (smaller, larger) = layer.sampling
        var r = place(CGSize(width: i.size.width * part.width, height: i.size.height * part.height))
        // Of a part of it the rest lies outside.
        if isPart { guard !part.isEmpty else { return }; list.save(); list.clip(.rect(r)); r = CGRect(x: r.minX - part.minX * r.width / part.width, y: r.minY - part.minY * r.height / part.height, width: r.width / part.width, height: r.height / part.height) }
        if swap?.way.isOver == true { swap = nil }
        if let (old, way) = swap { old.write(into: list, in: place(old.size), tint: tintColor.resolvedColor(with: traitCollection).cgColor, moving: way.goes, smooth: layer.isSmooth, beyond: layer.holds(place(old.size))) }
        let turned = turns(i)
        if turned { list.save(); list.mirror(in: r) }
        if let shade { list.layer(filters: [.colors(Looks.darker(shade))]) }
        seen { i.write(into: list, in: r, tint: tintColor.resolvedColor(with: traitCollection).cgColor, by: smaller, larger: larger, moving: swap?.way.comes ?? moving, smooth: layer.isSmooth, beyond: !isPart && layer.holds(r)) }
        if shade != nil { list.restore() }
        if turned { list.restore() }
        if isPart { list.restore() }
    }
}
@_foreign public nonisolated enum UIBaselineAdjustment: Int, Sendable { case alignBaselines, alignCenters, none }
@_foreign public nonisolated enum UILabelVibrancy: Int, Sendable { case none, automatic }
@MainActor @preconcurrency open class UILabel: UIView {
    /// It lets fingers through to what is behind it until an app says otherwise.
    public override init(frame: CGRect) { super.init(frame: frame); isUserInteractionEnabled = false }
    public required init?(coder: NSCoder) { super.init(coder: coder); if coder.nib != nil { isUserInteractionEnabled = false }; coder.nib?.read(self) }
    /// One of them is there: words that an app gave a look of their own, or plain ones.
    private var plain: String?, rich: NSAttributedString?
    var isRich: Bool { rich != nil }
    open var text: String? { get { rich?.string ?? plain } set { guard rich != nil || newValue != plain else { return }; remembers(); (plain, rich) = (newValue, nil); resized() } }
    open var attributedText: NSAttributedString? { get { rich ?? plain.map { NSAttributedString(string: $0, attributes: [.font: font as Any, .foregroundColor: textColor as Any]) } } set { remembers(); (plain, rich) = (nil, newValue); taking { takes() }; resized() } }
    /// Its own look is what its words say of their first letter, and stays so for plain ones after them.
    private func takes() {
        guard let rich, rich.length > 0 else { return }
        let a = rich.attributes(at: 0, effectiveRange: nil)
        if let f = a[.font] as? UIFont { font = f }
        if let c = a[.foregroundColor] as? UIColor { textColor = c }
        if let p = a[.paragraphStyle] as? NSParagraphStyle { (textAlignment, lineBreakMode) = (p.alignment, p.lineBreakMode) }
    }
    private var isTaking = false
    private func taking(_ body: () -> Void) { let was = isTaking; isTaking = true; body(); isTaking = was }
    /// What is said of the label once it has words with a look of their own holds for all of them.
    private func holds(_ key: NSAttributedString.Key, _ value: Any?) {
        guard !isTaking, let rich, rich.length > 0 else { return }
        let m = NSMutableAttributedString(attributedString: rich), all = NSRange(location: 0, length: m.length)
        if let value { m.addAttribute(key, value: value, range: all) } else { m.removeAttribute(key, range: all) }
        self.rich = m
    }
    private func holds(_ change: (NSMutableParagraphStyle) -> Void) {
        guard !isTaking, let rich, rich.length > 0 else { return }
        let m = NSMutableAttributedString(attributedString: rich)
        rich.enumerateAttribute(.paragraphStyle, in: NSRange(location: 0, length: rich.length)) { p, r, _ in
            let p = (p as? NSParagraphStyle ?? style).mutableCopy() as! NSMutableParagraphStyle
            change(p)
            m.addAttribute(.paragraphStyle, value: p, range: r)
        }
        self.rich = m
    }
    /// How it was, for a transition that is added once it is another.
    private func remembers() {
        layer.changes { [self, old = (plain, rich, font, textColor)] in
            let new = (plain, rich, font, textColor)
            taking { (plain, rich, font, textColor) = old }
            return { self.taking { (self.plain, self.rich, self.font, self.textColor) = new } }
        }
    }
    open var font: UIFont! = .systemFont(ofSize: 17) { willSet { remembers() } didSet { holds(.font, font); resized() } }
    open var textColor: UIColor! = .label { willSet { remembers() } didSet { holds(.foregroundColor, textColor); if !CALayer.isQuiet { setNeedsDisplay() } } }
    open var textAlignment = NSTextAlignment.natural { didSet { holds { $0.alignment = textAlignment }; setNeedsDisplay() } }
    open var numberOfLines = 1 { didSet { resized() } }
    open var lineBreakMode = NSLineBreakMode.byTruncatingTail { didSet { holds { $0.lineBreakMode = lineBreakMode }; setNeedsDisplay() } }
    open var adjustsFontSizeToFitWidth = false { didSet { setNeedsDisplay() } }
    open var minimumScaleFactor: CGFloat = 0 { didSet { setNeedsDisplay() } }
    /// Words run past in a focused button of a television alone.
    open var enablesMarqueeWhenAncestorFocused = false
    open var preferredMaxLayoutWidth: CGFloat = 0 { didSet { if preferredMaxLayoutWidth != oldValue { resized() } } }
    open var allowsDefaultTighteningForTruncation = false { didSet { setNeedsDisplay() } }
    open var baselineAdjustment = UIBaselineAdjustment.alignBaselines { didSet { setNeedsDisplay() } }
    open var lineBreakStrategy: NSParagraphStyle.LineBreakStrategy = .standard { didSet { resized() } }
    /// Takes the size again that its font has for its text style, whenever people want their words in another.
    open var adjustsFontForContentSizeCategory = false { didSet { grow() } }
    private func grow() { 
        guard adjustsFontForContentSizeCategory else { return }
        if let rich, rich.length > 0 {
            let m = NSMutableAttributedString(attributedString: rich)
            rich.enumerateAttribute(.font, in: NSRange(location: 0, length: rich.length)) { f, r, _ in if let f = (f as? UIFont)?.again(traitCollection) { m.addAttribute(.font, value: f, range: r) } }
            if !m.isEqual(to: rich) { self.rich = m }
        }
        if let f = font?.again(traitCollection) { taking { font = f } }
    }
    override func traitsMayHaveChanged(deep: Bool) { super.traitsMayHaveChanged(deep: deep); grow() }
    /// On a phone nothing shows what was cut off, since no pointer rests on it.
    open var showsExpansionTextWhenTruncated = false
    open var preferredVibrancy = UILabelVibrancy.none
    open var isEnabled = true { didSet { setNeedsDisplay() } }
    override var speech: (label: String?, value: String?, traits: UIAccessibilityTraits)? { (text, nil, .staticText) }
    /// What is free before the first line, where a picture stands in it
    var lead: CGFloat = 0 { didSet { if lead != oldValue { resized() } } }
    /// How words lie that an app gave no look of their own.
    private var style: NSParagraphStyle { let p = NSMutableParagraphStyle(); p.firstLineHeadIndent = lead; (p.alignment, p.lineBreakMode, p.lineBreakStrategy) = (textAlignment, lineBreakMode == .byCharWrapping && numberOfLines != 1 ? .byCharWrapping : .byWordWrapping, lineBreakStrategy); return p }
    private func words(_ width: CGFloat, most: Int? = nil, shaded: Bool = true) -> CGSize {
        let numberOfLines = most ?? numberOfLines
        let all = rich ?? NSAttributedString(string: text ?? "", attributes: [.font: font as Any, .paragraphStyle: style])
        if all.length == 0 { return .zero }
        // What its own shadow falls on is a part of it.
        let more = shaded && rich == nil && shadowColor != nil ? CGSize(width: abs(shadowOffset.width), height: abs(shadowOffset.height)) : .zero
        let room = width > 0 && width < 1e6 ? width : .infinity, t = all.lines(width: room, atMost: numberOfLines, font: font) { $0.isLabel = true; $0.cutting = lineBreakMode }, s = t.whole, px = traitCollection.displayScale > 0 ? traitCollection.displayScale : Phone.current.scale
        return CGSize(width: (min(s.width, room) * px - 0.001).rounded(.up) / px + more.width, height: (s.height * px - 0.001).rounded(.up) / px + more.height)
    }
    open override func sizeThatFits(_ size: CGSize) -> CGSize { asked(numberOfLines == 1 ? 0 : size.width, .fits) }
    private enum Asks { case place, own, fits }
    private var asks = Asks.place
    /// One of an app's own may want room around its words, which it says for a room without an end as well.
    private func asked(_ width: CGFloat, _ a: Asks) -> CGSize {
        asks = a
        defer { asks = .place }
        return textRect(forBounds: CGRect(x: 0, y: 0, width: width > 0 ? width : 1e7, height: 1e7), limitedToNumberOfLines: numberOfLines).size
    }
    /// How wide its one line is where there is only so much room
    func cut(to room: CGFloat) -> CGFloat {
        (rich ?? NSAttributedString(string: text ?? "", attributes: [.font: font as Any, .paragraphStyle: style])).lines(width: max(1, room), atMost: 1, font: font) { $0.isLabel = true; $0.cutting = lineBreakMode }.size.width
    }
    /// Its cell gave it its colour, which stands for more than what an app says of all labels.
    var isOfCell = false
    open var highlightedTextColor: UIColor?
    open var shadowColor: UIColor? { didSet { resized() } }
    open var shadowOffset = CGSize(width: 0, height: -1) { didSet { if shadowOffset != oldValue { resized() } } }
    open var isHighlighted = false { didSet { if isHighlighted != oldValue { setNeedsDisplay() } } }
    open func textRect(forBounds b: CGRect, limitedToNumberOfLines n: Int) -> CGRect {
        let s = words(b.width, most: n), up = min(0, (((b.height - s.height) / 2) * 3).rounded(.down) / 3)
        // The words are in the middle of what they and their shadow take.
        let shade = rich == nil && shadowColor != nil ? (abs(shadowOffset.height) / 2 * 3).rounded(.up) / 3 : 0
        // The shadow of several lines has no more room than they have, unless they say by themselves how large they are.
        let most = asks == .own ? s.width : asks == .fits && n != 1 ? max(b.width, words(b.width, most: n, shaded: false).width) : b.width
        return CGRect(x: b.minX, y: b.minY + up + shade, width: min(most, s.width), height: min(b.height, s.height))
    }
    open func drawText(in r: CGRect) {
        guard let ctx = UIGraphicsGetCurrentContext() else { return }
        let list = DisplayList()
        write(into: list, in: r)
        ctx.add(.list(list))
    }
    /// On glass, pale words take the same from every colour that is below, or add it in the dark: how much.
    var vibrance: CGFloat?
    /// Or what becomes of each colour that is below
    var dye: [ListFilter]?
    /// The lines that there is room for, smaller or closer together where that is allowed.
    private func fitted(_ m: NSMutableAttributedString, _ r: CGSize) -> (TextLines, UIFont) {
        let all = NSRange(location: 0, length: m.length), least = r.height + 0.1, ends = effectiveUserInterfaceLayoutDirection == .rightToLeft
        func laid(_ most: Int, _ f: UIFont) -> TextLines { m.lines(width: r.width + 0.002, atMost: most, font: f) { $0.isLabel = true; $0.ends = ends; $0.cutting = lineBreakMode; $0.keepsWords = numberOfLines != 1 } }
        func fits(_ t: TextLines) -> Bool { !t.truncated && !t.breaksWords && (t.lines.count < 2 || t.size.height <= least) }
        var font = font!, t = laid(numberOfLines, font)
        if adjustsFontSizeToFitWidth, !fits(t) {
            // By a quarter of a point each time; what has fonts of its own gets smaller as a whole.
            let usual = font, size = usual.pointSize * 4
            var own: [(UIFont, NSRange)] = [], low = max(4, Int((minimumScaleFactor * size).rounded())), high = Int(size.rounded(.up))
            m.enumerateAttribute(.font, in: all) { f, r, _ in own.append((f as? UIFont ?? usual, r)) }
            func tries(_ n: Int) -> Bool {
                font = usual.withSize(CGFloat(n) / 4)
                for (f, r) in own { m.addAttribute(.font, value: f.withSize(f.pointSize * CGFloat(n) / size), range: r) }
                t = laid(numberOfLines, font)
                return fits(t)
            }
            if low < high, tries(low) { while high - low > 1 { let mid = (low + high) / 2; if tries(mid) { low = mid } else { high = mid } }; _ = tries(low) }
        }
        // Lines that are lower than the label aren't there: the last one that is says so.
        if t.lines.count > 1, t.size.height > least { t = laid(max(1, t.lines.prefix { $0.top + $0.height <= least }.count), font) }
        if allowsDefaultTighteningForTruncation, t.truncated, rich == nil, let one = m.tightened(t, r.width, font) {
            m.setAttributedString(one)
            t = laid(t.lines.count, font)
        }
        return (t, font)
    }
    /// How large its words are once they fit, in whole points
    func shrunk(_ r: CGSize) -> CGSize {
        guard let given = rich ?? text.map({ NSAttributedString(string: $0, attributes: [.font: font as Any]) }), given.length > 0 else { return .zero }
        let s = fitted(NSMutableAttributedString(attributedString: given), r).0.whole
        return CGSize(width: min(r.width, (s.width - 0.002).rounded(.up)), height: (s.height - 0.001).rounded(.up))
    }
    /// Whether an app draws the words in a room of its own, which `draw` then does.
    private func write(into list: DisplayList, in r: CGRect) {
        let given = rich ?? NSAttributedString(string: text ?? "", attributes: [.font: font as Any])
        guard given.length > 0, r.width > 0 else { return }
        let m = NSMutableAttributedString(attributedString: given), all = NSRange(location: 0, length: m.length)
        // An alignment of the label holds where the text has none of its own.
        if rich == nil { m.addAttribute(.paragraphStyle, value: style, range: all) }
        let (t, font) = fitted(m, r.size)
        // One line begins on a whole px, and a label that may shrink its words takes the next one.
        let px = max(1, traitCollection.displayScale), rest = (r.height - t.size.height) / 2, y = r.minY + (numberOfLines == 1 ? (rest * px - (adjustsFontSizeToFitWidth ? 0.01 : 0)).rounded(adjustsFontSizeToFitWidth ? .up : .toNearestOrAwayFromZero) / px : rest), color = (isEnabled ? isHighlighted ? highlightedTextColor ?? textColor : textColor : UIColor.tertiaryLabel) ?? .label
        // A label's own shadow has hard edges.
        let shade = rich == nil ? shadowColor?.resolvedColor(with: traitCollection).cgColor : nil
        if let shade { list.layer(filters: [.shadow(shadowOffset, 0, shade)]) }
        defer { if shade != nil { list.restore() } }
        // Small words over the first line are not in a label's room.
        if !t.rubies.isEmpty { list.save(); list.clip(.rect(r)) }
        defer { if !t.rubies.isEmpty { list.restore() } }
        if let dye, !list.isApart { return m.write(t, at: CGPoint(x: r.minX, y: y), font: font, ink: .below(dye, r), into: list) }
        if let vibrance {
            return Looks.lit(vibrance, dark: traitCollection.userInterfaceStyle == .dark, into: list) { c in
                m.addAttribute(.foregroundColor, value: UIColor(cgColor: c), range: all)
                m.write(t, at: CGPoint(x: r.minX, y: y), font: font, color: c, into: list)
            }
        }
        seen { m.write(t, at: CGPoint(x: r.minX, y: y), font: font, color: color.resolvedColor(with: traitCollection).cgColor, tint: tintColor.resolvedColor(with: traitCollection).cgColor, into: list) }
    }
    /// The words are drawn as views draw, so that an app's own `draw` or `drawText` can change it.
    open override func draw(_ rect: CGRect) { drawText(in: rect) }
    private var room: CGFloat?
    override var roomGiven: CGFloat? { get { room } set { room = newValue } }
    open override var intrinsicContentSize: CGSize { asked(numberOfLines == 1 ? 0 : preferredMaxLayoutWidth > 0 ? preferredMaxLayoutWidth : room ?? (translatesAutoresizingMaskIntoConstraints ? 0 : bounds.width), .own) }
    override var wrapsWords: Bool { numberOfLines != 1 && preferredMaxLayoutWidth <= 0 }
    override var hasLine: Bool { true }
    override func line(last: Bool, wide: CGFloat?) -> (part: CGFloat, more: CGFloat) {
        // The first line stands by the top of the label and the last one by its bottom, whatever more room there is; each on a whole px.
        let all = rich ?? NSAttributedString(string: plain ?? " ", attributes: [.font: font as Any, .paragraphStyle: style]), l = all.lines(width: wide ?? .infinity, atMost: numberOfLines, font: font) { $0.isLabel = true; $0.cutting = lineBreakMode }, px = max(1, traitCollection.displayScale)
        guard let one = l.lines.first, let end = l.lines.last else { return (last ? 1 : 0, 0) }
        let low = (end.baseline * px).rounded() / px
        return last ? (1, low - (l.size.height * px - 0.001).rounded(.up) / px) : (0, l.lines.count == 1 ? low : ((low - end.baseline + one.baseline) * px).rounded() / px)
    }
    private func resized() { guard !CALayer.isQuiet else { return }; setNeedsDisplay(); if !translatesAutoresizingMaskIntoConstraints || isHosted { invalidateIntrinsicContentSize() } }
}
/// Where the words of one line stand in a control that has them in its middle.
extension UIFont {
    @MainActor func middle(_ px: CGFloat) -> (part: CGFloat, more: CGFloat) {
        let l = NSAttributedString(string: " ", attributes: [.font: self]).lines(font: self), px = max(1, px), high = (l.size.height * px - 0.001).rounded(.up) / px
        return (0.5, ((l.lines.first?.baseline ?? 0) * px).rounded() / px - (high / 2).rounded(.down))
    }
}
@_foreign public nonisolated enum UIBlurEffectStyle: Int, Sendable { case extraLight, light, dark, regular = 4, prominent, systemUltraThinMaterial, systemThinMaterial, systemMaterial, systemThickMaterial, systemChromeMaterial, systemUltraThinMaterialLight, systemThinMaterialLight, systemMaterialLight, systemThickMaterialLight, systemChromeMaterialLight, systemUltraThinMaterialDark, systemThinMaterialDark, systemMaterialDark, systemThickMaterialDark, systemChromeMaterialDark }
@MainActor @preconcurrency open class UIVisualEffect: NSObject, NSCopying {
    public override init() { super.init() }
    public required init?(coder: NSCoder) { unready("an effect out of an archive") }
    public func copy(with zone: NSZone? = nil) -> Any { twin() }
    func twin() -> UIVisualEffect { self }
    /// What it makes of all that is under a shape.
    func draw(into list: DisplayList, _ s: Outline, _ t: UITraitCollection) {}
}
/// One colour, and nothing of what is behind it
@MainActor @preconcurrency open class UIColorEffect: UIVisualEffect {
    let color: UIColor?
    public required init?(coder: NSCoder) { color = nil; super.init(coder: coder) }
    public init(color c: UIColor?) { color = c; super.init() }
    override func draw(into list: DisplayList, _ s: Outline, _ t: UITraitCollection) { if let color { list.fill(s, .color(Looks.ink(color, t))) } }
}
@MainActor @preconcurrency open class UIBlurEffect: UIVisualEffect {
    public typealias Style = UIBlurEffectStyle
    public let style: Style
    public required init?(coder: NSCoder) { style = .regular; super.init(coder: coder) }
    public init(style: Style) { self.style = style; super.init() }
    /// Which material, and its look: those of the system go by the light around them, unless their name says which one.
    func look(dark: Bool) -> (level: Int, dark: Bool) {
        switch style {
        case .extraLight: (6, false); case .light: (7, false); case .dark: (8, true); case .regular: dark ? (8, true) : (7, false); case .prominent: dark ? (8, true) : (6, false)
        default: { n in ([0, 1, 2, 3, 5][n % 5], n < 5 ? dark : n >= 10) }(style.rawValue - UIBlurEffectStyle.systemUltraThinMaterial.rawValue)
        }
    }
    override func draw(into list: DisplayList, _ s: Outline, _ t: UITraitCollection) { let (level, dark) = look(dark: t.userInterfaceStyle == .dark); list.backdrop(Looks.material(level, dark: dark), in: s) }
}
/// The glass of the system's bars and buttons.
@MainActor @preconcurrency open class UIGlassEffect: UIVisualEffect {
    @_foreign public nonisolated enum Style: Int, Sendable { case regular, clear }
    public let style: Style
    open var tintColor: UIColor?, isInteractive = false
    public required init?(coder: NSCoder) { style = .regular; super.init(coder: coder) }
    public init(style: Style = .regular) { self.style = style; super.init() }
    override func twin() -> UIVisualEffect { let g = UIGlassEffect(style: style); (g.tintColor, g.isInteractive) = (tintColor, isInteractive); return g }
    open override func isEqual(_ o: Any?) -> Bool { (o as? UIGlassEffect).map { $0.style == style && $0.tintColor == tintColor && $0.isInteractive == isInteractive } ?? false }
    open override var hash: Int { style.rawValue }
    override func draw(into list: DisplayList, _ s: Outline, _ t: UITraitCollection) { Looks.glass(into: list, s, clear: style == .clear, tint: tintColor?.resolvedColor(with: t).cgColor, dark: t.userInterfaceStyle == .dark) }
}
@_foreign public nonisolated enum UIVibrancyEffectStyle: Int, Sendable { case label, secondaryLabel, tertiaryLabel, quaternaryLabel, fill, secondaryFill, tertiaryFill, separator }
/// What is in it has one ink, whatever its own colours are.
@MainActor @preconcurrency open class UIVibrancyEffect: UIVisualEffect {
    let blur: UIBlurEffect, style: UIVibrancyEffectStyle
    /// Without a style it is that of words of the second level; on the old blurs what is below, much brighter or darker in its own colour.
    private let isOld: Bool
    public required init?(coder: NSCoder) { (blur, style, isOld) = (UIBlurEffect(style: .regular), .secondaryLabel, false); super.init(coder: coder) }
    public init(blurEffect: UIBlurEffect) { (blur, style, isOld) = (blurEffect, .secondaryLabel, blurEffect.style.rawValue < UIBlurEffectStyle.systemUltraThinMaterial.rawValue); super.init() }
    public init(blurEffect: UIBlurEffect, style: UIVibrancyEffectStyle) { (blur, self.style, isOld) = (blurEffect, style, false); super.init() }
    /// Made of what lies below.
    func ink(_ t: UITraitCollection, _ r: CGRect) -> Ink {
        let (level, dark) = blur.look(dark: t.userInterfaceStyle == .dark)
        if isOld { let k: CGFloat = dark ? 2.77 : 1.664, less: CGFloat = dark ? 0 : -0.664; return .below([.colors([k, 0, 0, 0, less, 0, k, 0, 0, less, 0, 0, k, 0, less, 0, 0, 0, 1, 0])], r) }
        return .below(Looks.lit([Looks.Lit.label, .second, .third, .fourth, .fill, .secondFill, .thirdFill, .line][style.rawValue], on: level, dark: dark), r)
    }
    override func draw(into list: DisplayList, _ s: Outline, _ t: UITraitCollection) { list.fill(s, ink(t, s.bounds)) }
}
/// Glasses that lie near each other, as one.
@MainActor @preconcurrency open class UIGlassContainerEffect: UIVisualEffect { open var spacing: CGFloat = 0; public override init() { super.init() }; public required init?(coder: NSCoder) { super.init(coder: coder) }; override func twin() -> UIVisualEffect { let g = UIGlassContainerEffect(); g.spacing = spacing; return g } }
@MainActor @preconcurrency open class UIVisualEffectView: UIView {
    open var effect: UIVisualEffect? { didSet { setNeedsDisplay(); tell() } }
    private func tell() {
        switch effect {
        case let e as UIVibrancyEffect:
            let t = traitCollection
            contentView.layer.around = { l, list, own in list.layer(); list.fill(.rect(l.bounds), e.ink(t, l.bounds)); list.layer(blend: .destinationIn); own(list); list.restore(); list.restore() }
        case let e as UIGlassContainerEffect: contentView.layer.around = { _, list, own in GlassPool.draw(into: list, spacing: e.spacing, own) }
        default: contentView.layer.around = nil
        }
    }
    public let contentView = UIView()
    override open var part: AskedPart? { AskedPart(nil, contentView.subviews, byPlace: true) }
    public convenience init() { self.init(effect: nil) }
    public init(effect: UIVisualEffect?) { self.effect = effect; super.init(frame: .zero); addSubview(contentView); tell() }
    public required init?(coder: NSCoder) { super.init(coder: coder); addSubview(contentView); coder.nib?.read(self) }
    open override func layoutSubviews() { super.layoutSubviews(); contentView.frame = bounds }
    open override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) {
        tell()
        // A vibrancy is for what is in it.
        guard let effect, !(effect is UIVibrancyEffect) else { return }
        let radii = [UIRectCorner.topLeft, .topRight, .bottomRight, .bottomLeft].map { min(effectiveRadius(corner: $0), bounds.width / 2, bounds.height / 2) }
        // Glass is made in the shape of its corners. A blur is there in all of the room, and only what cuts the view cuts it too.
        let shape: Outline = effect is UIGlassEffect && radii.contains { $0 > 0 } ? .rounded(bounds, radii, smooth: layer.cornerCurve == .continuous) : .rect(bounds)
        effect.draw(into: list, shape, traitCollection)
    }
}
