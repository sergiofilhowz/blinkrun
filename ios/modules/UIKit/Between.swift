@_spi(Modules) import QuartzCore

// A collection whose layout a finger turns into another: what lies where at which share of the way, how the page goes along, and how it ends by itself. The numbers are those of Apple's simulator (iOS 27.2).

/// Halfway between two layouts: each thing is as far from where the one has it to where the other does as the finger says.
@MainActor @preconcurrency open class UICollectionViewTransitionLayout: UICollectionViewLayout {
    public let currentLayout: UICollectionViewLayout, nextLayout: UICollectionViewLayout
    /// What is past the end counts as the end.
    open var transitionProgress: CGFloat = 0 { didSet { invalidateLayout(); collectionView?.goesAlong(self) } }
    public init(currentLayout a: UICollectionViewLayout, nextLayout b: UICollectionViewLayout) { (currentLayout, nextLayout) = (a, b); super.init() }
    public required init?(coder: NSCoder) { unready("a layout between two others, out of a nib") }
    private var values: [String: CGFloat] = [:]
    open func updateValue(_ v: CGFloat, forAnimatedKey k: String) { values[k] = v }
    open func value(forAnimatedKey k: String) -> CGFloat { values[k] ?? 0 }

    var share: CGFloat { max(0, min(1, transitionProgress)) }
    override var asksCells: Bool { false }
    override var mainWay: NSLayoutConstraint.Axis? { nextLayout.mainWay }
    open override func prepare() { for l in [currentLayout, nextLayout] { l.settles() } }
    /// As long as it goes on, there is room for both.
    open override var collectionViewContentSize: CGSize { let a = currentLayout.collectionViewContentSize, b = nextLayout.collectionViewContentSize; return CGSize(width: max(a.width, b.width), height: max(a.height, b.height)) }
    /// Sizes are in whole pixels, and middles in halves: measured.
    private func between(_ a: UICollectionViewLayoutAttributes, _ b: UICollectionViewLayoutAttributes) -> UICollectionViewLayoutAttributes {
        let p = share, k = max(1, collectionView?.traitCollection.displayScale ?? 1), m = (p < 0.5 ? a : b).copy() as! UICollectionViewLayoutAttributes
        func go(_ x: CGFloat, _ y: CGFloat, _ k: CGFloat) -> CGFloat { ((x + (y - x) * p) * k + 0.001).rounded() / k }
        m.size = CGSize(width: go(a.size.width, b.size.width, k), height: go(a.size.height, b.size.height, k))
        m.center = CGPoint(x: go(a.center.x, b.center.x, 2 * k), y: go(a.center.y, b.center.y, 2 * k))
        m.alpha = a.alpha + (b.alpha - a.alpha) * p
        if !CATransform3DIsIdentity(a.transform3D) || !CATransform3DIsIdentity(b.transform3D) { m.transform = a.transform.way(p, to: b.transform) }
        (m.guesses, m.aisle) = ((false, false), nil)
        return m
    }
    open override func layoutAttributesForItem(at i: IndexPath) -> UICollectionViewLayoutAttributes? {
        guard let a = currentLayout.layoutAttributesForItem(at: i), let b = nextLayout.layoutAttributesForItem(at: i) else { return nil }
        return between(a, b)
    }
    /// One that only one of them has comes or goes where that has it.
    private func extra(_ a: UICollectionViewLayoutAttributes?, _ b: UICollectionViewLayoutAttributes?) -> UICollectionViewLayoutAttributes? {
        if let a, let b { return between(a, b) }
        guard let m = (a ?? b)?.copy() as? UICollectionViewLayoutAttributes else { return nil }
        m.alpha *= a == nil ? share : 1 - share
        (m.guesses, m.aisle) = ((false, false), nil)
        return m
    }
    open override func layoutAttributesForSupplementaryView(ofKind k: String, at i: IndexPath) -> UICollectionViewLayoutAttributes? { extra(currentLayout.layoutAttributesForSupplementaryView(ofKind: k, at: i), nextLayout.layoutAttributesForSupplementaryView(ofKind: k, at: i)) }
    open override func layoutAttributesForDecorationView(ofKind k: String, at i: IndexPath) -> UICollectionViewLayoutAttributes? { extra(currentLayout.layoutAttributesForDecorationView(ofKind: k, at: i), nextLayout.layoutAttributesForDecorationView(ofKind: k, at: i)) }
    open override func layoutAttributesForElements(in r: CGRect) -> [UICollectionViewLayoutAttributes]? {
        guard let c = collectionView else { return nil }
        var out: [UICollectionViewLayoutAttributes] = [], had: Set<Kept> = []
        for e in (currentLayout.layoutAttributesForElements(in: r) ?? []) + (nextLayout.layoutAttributesForElements(in: r) ?? []) where e.representedElementCategory != .cell && had.insert(e.key).inserted {
            let k = e.representedElementKind ?? "", m = e.representedElementCategory == .supplementaryView ? layoutAttributesForSupplementaryView(ofKind: k, at: e.indexPath) : layoutAttributesForDecorationView(ofKind: k, at: e.indexPath)
            if let m, m.frame.intersects(r) { out.append(m) }
        }
        // An item that is seen now may be far from here in both. Where there are many it is looked for: they follow each other in both.
        let counts = (0..<c.numberOfSections).map { c.numberOfItems(inSection: $0) }, all = counts.reduce(0, +)
        guard all > 0 else { return out }
        func path(_ n: Int) -> IndexPath { var n = n, s = 0; while n >= counts[s] { n -= counts[s]; s += 1 }; return IndexPath(item: n, section: s) }
        var (from, to) = (0, all - 1)
        if all > 300 {
            let across = mainWay == .horizontal
            func edges(_ n: Int) -> (CGFloat, CGFloat) { let f = layoutAttributesForItem(at: path(n))?.frame ?? .zero; return across ? (f.minX, f.maxX) : (f.minY, f.maxY) }
            func seek(_ isPast: (Int) -> Bool) -> Int { var (a, b) = (0, all - 1); while a < b { let m = (a + b) / 2; if isPast(m) { b = m } else { a = m + 1 } }; return a }
            (from, to) = (max(0, seek { edges($0).1 > (across ? r.minX : r.minY) } - 50), min(to, seek { edges($0).0 >= (across ? r.maxX : r.maxY) } + 50))
        }
        for n in from...to { if let m = layoutAttributesForItem(at: path(n)), m.frame.intersects(r) { out.append(m) } }
        return out
    }
}
private extension CGAffineTransform {
    func way(_ p: CGFloat, to o: Self) -> Self { func go(_ x: CGFloat, _ y: CGFloat) -> CGFloat { x + (y - x) * p }; return Self(a: go(a, o.a), b: go(b, o.b), c: go(c, o.c), d: go(d, o.d), tx: go(tx, o.tx), ty: go(ty, o.ty)) }
}

extension UICollectionView {
    /// What goes over by a finger: between which places the page goes, and who wants to know of the end
    struct Over { let plan: UICollectionViewTransitionLayout, from: CGPoint, to: CGPoint, done: ((Bool, Bool) -> Void)?; var ends: Settling? }
    /// It goes on by itself once it is let go: each moment as much nearer as it is still away, until hardly anything is left. Measured.
    final class Settling: NSObject {
        private weak var own: UICollectionView?
        private let from: CGFloat, goes: Bool, start = CACurrentMediaTime()
        private var link: CADisplayLink?
        init(_ c: UICollectionView, _ p: CGFloat, goes: Bool) {
            (own, from, self.goes) = (c, p, goes)
            super.init()
            let l = CADisplayLink(target: self, selector: #selector(ticks))
            l.add(to: .main, forMode: .common)
            link = l
        }
        @objc private func ticks() {
            let end: CGFloat = goes ? 1 : 0, left = (from - end) * exp(-9.645 * (CACurrentMediaTime() - start))
            guard let own, let o = own.over, o.ends === self else { stops(); return }
            if abs(left) < 0.002 { stops(); own.hasGone(o, goes) } else { o.plan.transitionProgress = end + left }
        }
        func stops() { link?.invalidate(); link = nil }
    }
    open func startInteractiveTransition(to l: UICollectionViewLayout, completion: ((Bool, Bool) -> Void)? = nil) -> UICollectionViewTransitionLayout {
        guard over == nil else { fatalError("the collection is already on its way from one layout to another") }
        let old = collectionViewLayout, mid = middle(), t = told?.collectionView(self, transitionLayoutForOldLayout: old, newLayout: l) ?? UICollectionViewTransitionLayout(currentLayout: old, nextLayout: l), from = contentOffset
        old.prepareForTransition(to: t)
        l.prepareForTransition(from: t)
        for one in [l, t] { one.collectionView = self; one.isStale = true }
        for one in [old, l] { one.settles() }
        over = Over(plan: t, from: from, to: place(of: mid, in: l), done: completion)
        t.settles()
        t.transitionProgress = 0
        let at = wanted(from, l)
        if at != contentOffset { contentOffset = at }
        for v in shown.values { v.willTransition(from: old, to: t) }
        swaps(to: t)
        l.finalizeLayoutTransition()
        old.finalizeLayoutTransition()
        for v in shown.values { v.didTransition(from: old, to: t) }
        setNeedsLayout()
        return t
    }
    open func finishInteractiveTransition() { letsGo(true) }
    open func cancelInteractiveTransition() { letsGo(false) }
    private func letsGo(_ goes: Bool) {
        guard let o = over else { return }
        o.ends?.stops()
        over!.ends = Settling(self, o.plan.share, goes: goes)
    }
    /// The page goes with what lies on it.
    func goesAlong(_ t: UICollectionViewTransitionLayout) {
        guard let o = over, o.plan === t else { return }
        let p = t.share, k = max(1, traitCollection.displayScale)
        func go(_ x: CGFloat, _ y: CGFloat) -> CGFloat { ((x + (y - x) * p) * k + 0.001).rounded() / k }
        let at = CGPoint(x: go(o.from.x, o.to.x), y: go(o.from.y, o.to.y))
        if contentOffset != at { contentOffset = at }
    }
    private func hasGone(_ o: Over, _ goes: Bool) {
        let l = goes ? o.plan.nextLayout : o.plan.currentLayout, other = goes ? o.plan.currentLayout : o.plan.nextLayout
        over = nil
        l.isStale = true
        l.settles()
        let at = wanted(goes ? o.to : o.from, l)
        for v in shown.values { v.willTransition(from: o.plan, to: l) }
        (o.plan.collectionView, other.collectionView) = (nil, nil)
        swaps(to: l)
        if at != contentOffset { contentOffset = at }
        for v in shown.values { v.didTransition(from: o.plan, to: l) }
        setNeedsLayout()
        layoutIfNeeded()
        o.done?(true, goes)
    }
}
