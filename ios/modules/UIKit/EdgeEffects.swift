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
    override func paint(_ layer: CALayer, into list: DisplayList, scale: CGFloat) {
        guard let page, page.said(low ? .bottom : .top)?.isHidden != true else { return }
        let gone = low ? page.contentSize.height + page.adjustedContentInset.bottom - page.contentOffset.y - page.bounds.height : page.contentOffset.y + page.adjustedContentInset.top, share = max(0, min(1, gone / 16)), dark = traitCollection.userInterfaceStyle == .dark
        guard share > 0 else { return }
        if page.said(low ? .bottom : .top)?.style === UIScrollEdgeEffect.Style.soft { list.softened(under: bounds, far: 40, dark: dark, low: low) }
        else { list.scrolled(under: CGRect(x: -2, y: low ? 0 : -40, width: bounds.width + 4, height: bounds.height + 40), share, dark: dark, low: low, scale: scale) }
    }
}
