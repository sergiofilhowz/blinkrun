import CoreGraphics
import QuartzCore

// What becomes of what is scrolled where it goes on under a bar, or under something of the app's own that floats at an edge.

@MainActor @preconcurrency public final class UIScrollEdgeEffect: NSObject {
    @_foreign("UIScrollEdgeEffectStyle") @MainActor @preconcurrency public final class Style: NSObject {
        let name: String
        private init(_ n: String) { name = n; super.init() }
        public static let automatic = Style("automatic"), soft = Style("soft"), hard = Style("hard")
        public override var description: String { "<UIScrollEdgeEffectStyle: \(name)>" }
    }
    private let told: () -> Void
    init(_ f: @escaping () -> Void) { told = f; super.init() }
    public var style = Style.automatic { didSet { if style !== oldValue { told() } } }
    public var isHidden = false { didSet { if isHidden != oldValue { told() } } }
}
/// Those of a scroll view, each made when somebody asks for it
@MainActor final class EdgeEffects {
    weak var own: UIScrollView?
    var all: [UIRectEdge.RawValue: UIScrollEdgeEffect] = [:]
    func at(_ e: UIRectEdge) -> UIScrollEdgeEffect { if let one = all[e.rawValue] { return one }; let new = UIScrollEdgeEffect { [weak self] in self?.own?.edgesLook() }; all[e.rawValue] = new; return new }
    let veils = NSHashTable<EdgeVeil>.weakObjects()
}
extension UIScrollView {
    private func effect(_ e: UIRectEdge) -> UIScrollEdgeEffect { if edges == nil { edges = EdgeEffects(); edges!.own = self }; return edges!.at(e) }
    public var topEdgeEffect: UIScrollEdgeEffect { effect(.top) }
    public var bottomEdgeEffect: UIScrollEdgeEffect { effect(.bottom) }
    public var leftEdgeEffect: UIScrollEdgeEffect { effect(.left) }
    public var rightEdgeEffect: UIScrollEdgeEffect { effect(.right) }
    /// What was said of an edge, if anything was
    func said(_ e: UIRectEdge) -> UIScrollEdgeEffect? { edges?.all[e.rawValue] }
    /// How much of each end lies under what floats there
    var floating: (top: CGFloat, bottom: CGFloat)? { edges.map { $0.veils.allObjects.reduce(into: (0, 0)) { if $1.superview == nil {} else if $1.low { $0.1 = max($0.1, $1.bounds.height) } else { $0.0 = max($0.0, $1.bounds.height) } } } }
    func edgesLook() { bar?.setNeedsDisplay(); edges?.veils.allObjects.forEach { $0.setNeedsDisplay() } }
    func has(_ v: EdgeVeil) { if edges == nil { edges = EdgeEffects(); edges!.own = self }; edges!.veils.add(v) }
}

/// Something of the app's own floats over what is scrolled, at one of its edges, and what goes under it is seen as under a bar.
@MainActor @preconcurrency public final class UIScrollEdgeElementContainerInteraction: Interaction {
    public weak var scrollView: UIScrollView? { didSet { if scrollView !== oldValue { stands() } } }
    public var edge: UIRectEdge = [] { didSet { if edge != oldValue { stands() } } }
    private var veil: EdgeVeil?
    public override init() { super.init() }
    public override func didMove(to v: UIView?) { super.didMove(to: v); stands() }
    /// It lies right over what is scrolled, and so under everything that floats there.
    private func stands() {
        veil?.removeFromSuperview()
        veil = nil
        guard let view, let s = scrollView, edge == .top || edge == .bottom else { return }
        let v = EdgeVeil(view, s, low: edge == .bottom)
        veil = v
        s.has(v)
        v.goes()
    }
}
/// What is over the page from its edge to the end of what floats there
final class EdgeVeil: UIView {
    private weak var floats: UIView?
    private weak var page: UIScrollView?
    let low: Bool
    init(_ f: UIView, _ s: UIScrollView, low: Bool) { (floats, page, self.low) = (f, s, low); super.init(frame: .zero); isUserInteractionEnabled = false; backgroundColor = nil }
    required init?(coder: NSCoder) { nil }
    override var accessibilityElementsHidden: Bool { get { true } set {} }
    /// Once both of them are in a window, and again as the page is scrolled or anything is laid out
    func goes() {
        guard let page, let floats, let up = page.superview, floats.window != nil, floats.window === page.window else { return }
        if superview !== up || up.subviews.firstIndex(of: self) != up.subviews.firstIndex(of: page).map({ $0 + 1 }) { up.insertSubview(self, aboveSubview: page) }
        let f = floats.convert(floats.bounds, to: up), all = page.frame, r = low ? CGRect(x: all.minX, y: f.minY, width: all.width, height: max(0, all.maxY - f.minY)) : CGRect(x: all.minX, y: all.minY, width: all.width, height: max(0, f.maxY - all.minY))
        if frame != r { frame = r }
        setNeedsDisplay()
    }
    /// What floats there, and the room from the page's edge to its end
    private var floating: (DisplayList.Floating, CGRect)? {
        guard let floats else { return nil }
        var glass = CGRect.null, words = CGRect.null
        func look(_ v: UIView) {
            guard !v.isHidden, v.alpha > 0 else { return }
            if (v as? UIButton)?.configuration?.look.isGlass == true || (v as? UIVisualEffectView)?.effect is UIGlassEffect { return glass = glass.union(v.convert(v.bounds, to: self)) }
            if v !== floats, v.subviews.isEmpty || (v.backgroundColor?.cgColor.alpha ?? 0) > 0 { return words = words.union(v.convert(v.bounds, to: self)) }
            v.subviews.forEach(look)
        }
        look(floats)
        let r = words.isNull ? glass : words
        return r.isNull ? nil : (words.isNull ? .glass : .words, low ? CGRect(x: 0, y: r.minY, width: bounds.width, height: bounds.maxY - r.minY) : CGRect(x: 0, y: 0, width: bounds.width, height: r.maxY))
    }
    /// Whether it does anything to what is under it: glass needs nothing, unless the app says so.
    var isSeen: Bool { guard let (by, _) = floating else { return false }; return by == .words || ![nil, UIScrollEdgeEffect.Style.automatic].contains { $0 === page?.said(low ? .bottom : .top)?.style } }
    override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) {
        guard let page, page.said(low ? .bottom : .top)?.isHidden != true else { return }
        let gone = low ? page.contentSize.height + page.adjustedContentInset.bottom - page.contentOffset.y - page.bounds.height : page.contentOffset.y + page.adjustedContentInset.top, share = max(0, min(1, gone / 16)), dark = traitCollection.userInterfaceStyle == .dark
        guard share > 0 else { return }
        guard let (by, r) = floating else { return }
        let said = page.said(low ? .bottom : .top), safe = window.map { low ? $0.safeAreaInsets.bottom : $0.safeAreaInsets.top } ?? 0
        list.veil(said, under: said?.style === UIScrollEdgeEffect.Style.soft ? r : bounds, share, dark: dark, low: low, by: by, ground: page.veilGround, safe: safe, scale: scale)
    }
}
extension DisplayList {
    /// What was said of an edge, over what goes on under something there. A bar and words have a hard edge unless the app wants it soft. Glass and the hour alone have none: what is under the hour is only blurred.
    @MainActor func veil(_ said: UIScrollEdgeEffect?, under r: CGRect, _ share: CGFloat, dark: Bool, low: Bool = false, by f: Floating?, ground: VeilGround, safe: CGFloat, scale: CGFloat) {
        guard said?.isHidden != true, r.height > 0 else { return }
        // What the app wants hard is so at once.
        let isHard = said?.style === UIScrollEdgeEffect.Style.hard
        if said?.style === UIScrollEdgeEffect.Style.soft { softened(under: r, dark: dark, low: low, by: f ?? .bar, ground: ground, safe: safe) } else if f == .bar || f == .words || isHard { scrolled(under: r, isHard ? 1 : share, dark: dark, low: low, ground: ground, safe: safe, scale: scale) } else if f == nil { blurred(under: r, dark: dark, ground: ground) }
    }
}
/// What a veil takes the colour of the page from: one colour, or, where the page is seen through, all that lies behind it, which was put by under a number, and under the next one at the lower edge. The colour is for where nothing does.
@_spi(Modules) public struct VeilGround {
    public var color: CGColor, behind: UInt32?
    public init(_ c: CGColor, behind: UInt32? = nil) { (color, self.behind) = (c, behind) }
}
extension UIView {
    /// The colour of the page, as a veil over it has it: that of the nearest view with one that nothing is seen through, from this one up.
    fileprivate var pageColor: CGColor {
        for v in sequence(first: self, next: \.superview) { if let c = v.backgroundColor { let c = Looks.ink(c, v.traitCollection); if c.alpha > 0.999 { return c } } }
        return CGColor(gray: traitCollection.userInterfaceStyle == .dark ? 0 : 1, alpha: 1)
    }
    @_spi(Modules) public var veilGround: VeilGround { VeilGround(pageColor) }
}
extension UIScrollView {
    private static var behinds: UInt32 = 0
    @_spi(Modules) public override var veilGround: VeilGround { VeilGround(pageColor, behind: isSeenThrough ? behind : nil) }
    /// Under a bar that doesn't follow it, and sees to its veil all the same
    private var isBarred: Bool { sequence(first: self as UIResponder, next: \.next).lazy.compactMap { $0 as? UINavigationController }.first.map { !$0.isNavigationBarHidden && $0.navigationBar.other === self } ?? false }
    private var isSeenThrough: Bool { backgroundColor.map { Looks.ink($0, traitCollection).alpha > 0.999 } != true }
    /// Puts by what lies behind it where veils are: its own ground is part of that, and what is in it isn't.
    open override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) {
        super.paint(layer, into: list, scale: scale)
        guard isSeenThrough, let window, window.safeAreaInsets.top > 0 || edges != nil else { return }
        let seen = convert(bounds, to: window), c = pageColor
        // As far as a soft edge goes that begins at either end of the screen
        let top = 200 - seen.minY, bottom = seen.maxY - window.bounds.maxY + 200
        guard seen.height > 200, top > 0 || bottom > 0 else { return }
        if behind == 0 { Self.behinds += 2; behind = Self.behinds }
        if top > 0 { list.putBy(behind, CGRect(x: bounds.minX, y: bounds.minY, width: bounds.width, height: top), over: c, blur: 35) }
        if bottom > 0 { list.putBy(behind + 1, CGRect(x: bounds.minX, y: bounds.maxY - bottom, width: bounds.width, height: bottom), over: c, blur: 35) }
    }
}
extension UIView {
    /// Whether it is or has a scroll view that is there
    fileprivate func holdsUnderHour(_ top: CGFloat, _ w: UIWindow) -> Bool {
        guard !isHidden, alpha > 0, !(self is UILabel), !subviews.isEmpty || self is UIScrollView, convert(bounds, to: w).minY < top else { return false }
        return (self as? UIScrollView)?.isUnderHour ?? false || subviews.contains { $0.holdsUnderHour(top, w) }
    }
}
extension UIScrollView {
    /// Whether some of its content is under the hour: also at rest, where the app keeps it there, and however far this view is below the edge. Without an hour nothing is. Of several in
    /// one another it is the innermost.
    @_spi(Modules) public var isUnderHour: Bool {
        guard let window, window.safeAreaInsets.top > 0, !Phone.current.isLying, window.front?.prefersStatusBarHidden != true else { return false }
        let top = window.safeAreaInsets.top, seen = convert(bounds, to: window)
        guard seen.minY < top - 0.5, seen.maxY > top, contentOffset.y + top - seen.minY > 0.5 else { return false }
        return !subviews.contains { $0.holdsUnderHour(top, window) }
    }
    /// Without a bar at the top what is there is under the hour. A bar at the bottom shows what is under it as it is, unless the app says something else.
    open override func paintOver(_ layer: CALayer, into list: DisplayList, scale: CGFloat) {
        guard let window, window.safeAreaInsets.top > 0 || edges != nil else { return }
        let dark = traitCollection.userInterfaceStyle == .dark, over = edges?.veils.allObjects.filter { $0.superview != nil && $0.isSeen } ?? []
        let seen = convert(bounds, to: window), below = contentSize.height + adjustedContentInset.bottom - contentOffset.y - bounds.height
        let top = window.safeAreaInsets.top
        if isUnderHour, bar?.window == nil && !isBarred || bar?.isHidden == true, !over.contains(where: { !$0.low }) {
            list.veil(said(.top), under: CGRect(x: bounds.minX, y: bounds.minY, width: bounds.width, height: top - seen.minY), 1, dark: dark, by: nil, ground: veilGround, safe: top, scale: scale)
        }
        if let said = said(.bottom), said.style !== UIScrollEdgeEffect.Style.automatic, below > 0.5, seen.maxY > window.bounds.maxY - 0.5, safeAreaInsets.bottom > window.safeAreaInsets.bottom + 0.5, !over.contains(where: \.low) {
            // Tabs are in a pane whose edge is ten points under it.
            let tabs = sequence(first: self as UIResponder, next: \.next).lazy.compactMap { $0 as? UITabBarController }.first { !$0.tabBar.isHidden && $0.tabBar.window != nil } != nil
            let high = safeAreaInsets.bottom + (tabs ? 10 : 0)
            list.veil(said, under: CGRect(x: bounds.minX, y: bounds.maxY - high, width: bounds.width, height: high), min(1, below / 16), dark: dark, low: true, by: .bar, ground: veilGround, safe: window.safeAreaInsets.bottom, scale: scale)
        }
    }
}
