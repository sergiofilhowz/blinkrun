import CoreGraphics
@_spi(Modules) import QuartzCore

// Where the things of a collection are: what an app's own layouts are made of. `UICollectionView` asks a layout for what is in a
// rectangle, and for nothing else.


@MainActor @preconcurrency open class UICollectionViewLayoutAttributes: NSObject, NSCopying, UIDynamicItem {
    open var center = CGPoint.zero, size = CGSize.zero, transform3D = CATransform3DIdentity, alpha: CGFloat = 1, zIndex = 0, isHidden = false, indexPath = IndexPath()
    public private(set) var representedElementCategory = UICollectionView.ElementCategory.cell, representedElementKind: String?
    /// The sides that aren't known before the cell was asked; the section that is scrolled by itself which it is in.
    var guesses = (wide: false, high: false), aisle: Int?
    /// Which row of a list it is
    var row: ListRow?
    public override init() { super.init() }
    public convenience init(forCellWith i: IndexPath) { self.init(); indexPath = i }
    public convenience init(forSupplementaryViewOfKind k: String, with i: IndexPath) { self.init(); (representedElementCategory, representedElementKind, indexPath) = (.supplementaryView, k, i) }
    public convenience init(forDecorationViewOfKind k: String, with i: IndexPath) { self.init(); (representedElementCategory, representedElementKind, indexPath) = (.decorationView, k, i) }
    open var bounds: CGRect { get { CGRect(origin: .zero, size: size) } set { size = newValue.size } }
    open var transform: CGAffineTransform { get { CATransform3DGetAffineTransform(transform3D) } set { transform3D = CATransform3DMakeAffineTransform(newValue) } }
    open var frame: CGRect {
        get {
            let r = CGRect(x: center.x - size.width / 2, y: center.y - size.height / 2, width: size.width, height: size.height)
            if CATransform3DIsIdentity(transform3D) { return r }
            let t = transform
            return r.applying(CGAffineTransform(a: t.a, b: t.b, c: t.c, d: t.d, tx: center.x + t.tx - t.a * center.x - t.c * center.y, ty: center.y + t.ty - t.b * center.x - t.d * center.y))
        }
        set { size = newValue.size; center = CGPoint(x: newValue.midX, y: newValue.midY) }
    }
    open func copy(with zone: NSZone? = nil) -> Any {
        let a = type(of: self).init()
        (a.center, a.size, a.transform3D, a.alpha, a.zIndex, a.isHidden, a.indexPath) = (center, size, transform3D, alpha, zIndex, isHidden, indexPath)
        (a.representedElementCategory, a.representedElementKind, a.guesses, a.aisle, a.row) = (representedElementCategory, representedElementKind, guesses, aisle, row)
        return a
    }
    open override func isEqual(_ o: Any?) -> Bool {
        guard let o = o as? UICollectionViewLayoutAttributes else { return false }
        return o === self || o.indexPath == indexPath && o.representedElementCategory == representedElementCategory && o.representedElementKind == representedElementKind && o.looks(like: self)
    }
    open override var hash: Int { indexPath.hashValue }
    func looks(like o: UICollectionViewLayoutAttributes) -> Bool { center == o.center && size == o.size && alpha == o.alpha && zIndex == o.zIndex && isHidden == o.isHidden && CATransform3DEqualToTransform(transform3D, o.transform3D) }
    /// The same one somewhere else
    func at(_ i: IndexPath) -> Self { let a = copy() as! Self; a.indexPath = i; return a }
    var key: Kept { Kept(kind: representedElementKind, isPlate: representedElementCategory == .decorationView, path: indexPath) }
}
/// Which one of the things in a collection: a cell has no kind.
nonisolated struct Kept: Hashable { let kind: String?, isPlate: Bool, path: IndexPath; static func cell(_ i: IndexPath) -> Kept { Kept(kind: nil, isPlate: false, path: i) } }

@MainActor @preconcurrency open class UICollectionViewUpdateItem: NSObject {
    @_foreign("UICollectionUpdateAction") public nonisolated enum Action: Int, Sendable { case insert, delete, reload, move, none }
    public let indexPathBeforeUpdate: IndexPath?, indexPathAfterUpdate: IndexPath?, updateAction: Action
    init(_ a: Action, _ from: IndexPath?, _ to: IndexPath?) { (updateAction, indexPathBeforeUpdate, indexPathAfterUpdate) = (a, from, to) }
}

/// What of a layout is to be worked out again.
@MainActor @preconcurrency open class UICollectionViewLayoutInvalidationContext: NSObject {
    public internal(set) var invalidateEverything = false, invalidateDataSourceCounts = false
    public private(set) var invalidatedItemIndexPaths: [IndexPath]?, invalidatedSupplementaryIndexPaths: [String: [IndexPath]]?, invalidatedDecorationIndexPaths: [String: [IndexPath]]?
    open var contentOffsetAdjustment = CGPoint.zero, contentSizeAdjustment = CGSize.zero
    public internal(set) var previousIndexPathsForInteractivelyMovingItems: [IndexPath]?, targetIndexPathsForInteractivelyMovingItems: [IndexPath]?, interactiveMovementTarget = CGPoint.zero
    public override init() { super.init() }
    open func invalidateItems(at i: [IndexPath]) { invalidatedItemIndexPaths = (invalidatedItemIndexPaths ?? []) + i }
    open func invalidateSupplementaryElements(ofKind k: String, at i: [IndexPath]) { invalidatedSupplementaryIndexPaths = (invalidatedSupplementaryIndexPaths ?? [:]).merging([k: i]) { $0 + $1 } }
    open func invalidateDecorationElements(ofKind k: String, at i: [IndexPath]) { invalidatedDecorationIndexPaths = (invalidatedDecorationIndexPaths ?? [:]).merging([k: i]) { $0 + $1 } }
    /// How large a cell or header said that it wants to be
    var wishes: [UICollectionViewLayoutAttributes] = []
    /// Only the place that is looked at changed.
    var isScroll = false
}

@MainActor @preconcurrency open class UICollectionViewLayout: NSObject, NSCoding {
    public internal(set) weak var collectionView: UICollectionView?
    public override init() { super.init() }
    public required init?(coder: NSCoder) { super.init(); coder.nib?.read(self) }
    open func encode(with coder: NSCoder) {}
    open class var layoutAttributesClass: AnyClass { UICollectionViewLayoutAttributes.self }
    open class var invalidationContextClass: AnyClass { UICollectionViewLayoutInvalidationContext.self }
    open var developmentLayoutDirection: UIUserInterfaceLayoutDirection { .leftToRight }
    open var flipsHorizontallyInOppositeLayoutDirection: Bool { false }

    // MARK: Attributes
    func cell(_ i: IndexPath, _ r: CGRect) -> UICollectionViewLayoutAttributes { let c = type(of: self).layoutAttributesClass as! UICollectionViewLayoutAttributes.Type, a = c.init(forCellWith: i); a.frame = r; return a }
    func extra(_ k: String, _ i: IndexPath, _ r: CGRect) -> UICollectionViewLayoutAttributes { let c = type(of: self).layoutAttributesClass as! UICollectionViewLayoutAttributes.Type, a = c.init(forSupplementaryViewOfKind: k, with: i); a.frame = r; return a }
    func plate(_ k: String, _ i: IndexPath, _ r: CGRect) -> UICollectionViewLayoutAttributes { let c = type(of: self).layoutAttributesClass as! UICollectionViewLayoutAttributes.Type, a = c.init(forDecorationViewOfKind: k, with: i); a.frame = r; return a }
    var plates: [String: UICollectionReusableView.Type] = [:]
    open func register(_ c: AnyClass?, forDecorationViewOfKind k: String) { plates[k] = c as? UICollectionReusableView.Type }
    open func register(_ n: UINib?, forDecorationViewOfKind: String) { unready("a decoration out of a nib") as Void }

    // MARK: What a layout says
    open func prepare() {}
    open var collectionViewContentSize: CGSize { .zero }
    open func layoutAttributesForElements(in rect: CGRect) -> [UICollectionViewLayoutAttributes]? { nil }
    open func layoutAttributesForItem(at i: IndexPath) -> UICollectionViewLayoutAttributes? { nil }
    open func layoutAttributesForSupplementaryView(ofKind k: String, at i: IndexPath) -> UICollectionViewLayoutAttributes? { nil }
    open func layoutAttributesForDecorationView(ofKind k: String, at i: IndexPath) -> UICollectionViewLayoutAttributes? { nil }
    open func targetContentOffset(forProposedContentOffset p: CGPoint, withScrollingVelocity v: CGPoint) -> CGPoint { targetContentOffset(forProposedContentOffset: p) }
    open func targetContentOffset(forProposedContentOffset p: CGPoint) -> CGPoint { p }

    // MARK: What is old
    /// It is to be prepared again.
    var isStale = true
    func settles() { if isStale { isStale = false; prepare() } }
    open func invalidateLayout() { let c = (type(of: self).invalidationContextClass as! UICollectionViewLayoutInvalidationContext.Type).init(); c.invalidateEverything = true; invalidateLayout(with: c) }
    open func invalidateLayout(with c: UICollectionViewLayoutInvalidationContext) {
        isStale = true
        guard let v = collectionView else { return }
        if c.contentOffsetAdjustment != .zero { v.contentOffset.x += c.contentOffsetAdjustment.x; v.contentOffset.y += c.contentOffsetAdjustment.y }
        // Until it is laid out it is taken to be that much larger.
        if c.contentSizeAdjustment != .zero { v.contentSize.width += c.contentSizeAdjustment.width; v.contentSize.height += c.contentSizeAdjustment.height }
        v.isLaid = v.isLaid && c.isScroll
        if !v.isTiling { v.setNeedsLayout() }
    }
    open func shouldInvalidateLayout(forBoundsChange new: CGRect) -> Bool { false }
    open func invalidationContext(forBoundsChange new: CGRect) -> UICollectionViewLayoutInvalidationContext { (type(of: self).invalidationContextClass as! UICollectionViewLayoutInvalidationContext.Type).init() }
    open func shouldInvalidateLayout(forPreferredLayoutAttributes p: UICollectionViewLayoutAttributes, withOriginalAttributes o: UICollectionViewLayoutAttributes) -> Bool { false }
    open func invalidationContext(forPreferredLayoutAttributes p: UICollectionViewLayoutAttributes, withOriginalAttributes o: UICollectionViewLayoutAttributes) -> UICollectionViewLayoutInvalidationContext {
        let c = (type(of: self).invalidationContextClass as! UICollectionViewLayoutInvalidationContext.Type).init()
        c.wishes = [p]
        switch p.representedElementCategory {
        case .cell: c.invalidateItems(at: [p.indexPath])
        case .supplementaryView: c.invalidateSupplementaryElements(ofKind: p.representedElementKind!, at: [p.indexPath])
        case .decorationView: c.invalidateDecorationElements(ofKind: p.representedElementKind!, at: [p.indexPath])
        }
        return c
    }
    /// Whether cells are asked at all how large they want to be: an app's own layout may always want to know.
    var asksCells: Bool { true }
    /// What is at the top stays there when more is known of what is over it.
    var holdsPlace: Bool { false }
    /// Goes by what isn't safe at the sides
    var usesMargins: Bool { false }
    /// Which way it is scrolled, if it knows
    var mainWay: NSLayoutConstraint.Axis? { nil }
    /// The kind of list that all of it is
    var kind: UIListEnvironment { .none }
    /// What is behind all of it
    var ground: UIColor? { nil }
    /// How much of the top of a section is under its header wherever it is scrolled to
    func floats(_ section: Int) -> CGFloat { 0 }
    /// Items are others now, or all of them are new: what is known of some goes with them.
    func moved(by: Passage?) {}
    /// Sections that are scrolled by themselves
    func aisle(_ section: Int) -> AisleShape? { nil }

    // MARK: Changes
    open func prepare(forCollectionViewUpdates all: [UICollectionViewUpdateItem]) {}
    open func finalizeCollectionViewUpdates() {}
    open func prepare(forAnimatedBoundsChange old: CGRect) {}
    open func finalizeAnimatedBoundsChange() {}
    open func prepareForTransition(to l: UICollectionViewLayout) {}
    open func prepareForTransition(from l: UICollectionViewLayout) {}
    open func finalizeLayoutTransition() {}
    /// Where one was before a change, as the one that it is now; what is new comes out of nothing where it will be.
    private func first(_ k: Kept, _ now: UICollectionViewLayoutAttributes?) -> UICollectionViewLayoutAttributes? {
        guard let p = collectionView?.passing else { return nil }
        var was: Kept?
        if k.path.count != 2 { was = k } else if k.kind == nil { was = p.way.from(k.path).flatMap { p.fresh.contains($0) ? nil : .cell($0) } } else { was = p.way.parts.from(k.path.section).map { Kept(kind: k.kind, isPlate: k.isPlate, path: IndexPath(item: k.path.item, section: $0)) } }
        if let was, let a = p.olds[was] { let b = a.at(k.path); b.row = now?.row; return b }
        // One that was too far away to be known comes from where it will be.
        guard let b = now?.copy() as? UICollectionViewLayoutAttributes else { return nil }
        if was == nil { b.alpha = 0 }
        return b
    }
    private func last(_ k: Kept, _ now: (Kept) -> UICollectionViewLayoutAttributes?) -> UICollectionViewLayoutAttributes? {
        guard let p = collectionView?.passing else { return nil }
        if k.kind == nil, !p.fresh.contains(k.path), let t = p.way.to(k.path) { return now(.cell(t))?.at(k.path) }
        guard let b = p.olds[k]?.copy() as? UICollectionViewLayoutAttributes else { return nil }
        b.alpha = 0
        return b
    }
    open func initialLayoutAttributesForAppearingItem(at i: IndexPath) -> UICollectionViewLayoutAttributes? { first(.cell(i), layoutAttributesForItem(at: i)) }
    open func finalLayoutAttributesForDisappearingItem(at i: IndexPath) -> UICollectionViewLayoutAttributes? { last(.cell(i)) { layoutAttributesForItem(at: $0.path) } }
    open func initialLayoutAttributesForAppearingSupplementaryElement(ofKind k: String, at i: IndexPath) -> UICollectionViewLayoutAttributes? { first(Kept(kind: k, isPlate: false, path: i), layoutAttributesForSupplementaryView(ofKind: k, at: i)) }
    open func finalLayoutAttributesForDisappearingSupplementaryElement(ofKind k: String, at i: IndexPath) -> UICollectionViewLayoutAttributes? { last(Kept(kind: k, isPlate: false, path: i)) { _ in nil } }
    open func initialLayoutAttributesForAppearingDecorationElement(ofKind k: String, at i: IndexPath) -> UICollectionViewLayoutAttributes? { first(Kept(kind: k, isPlate: true, path: i), layoutAttributesForDecorationView(ofKind: k, at: i)) }
    open func finalLayoutAttributesForDisappearingDecorationElement(ofKind k: String, at i: IndexPath) -> UICollectionViewLayoutAttributes? { last(Kept(kind: k, isPlate: true, path: i)) { _ in nil } }
    open func indexPathsToDeleteForSupplementaryView(ofKind k: String) -> [IndexPath] { [] }
    open func indexPathsToDeleteForDecorationView(ofKind k: String) -> [IndexPath] { [] }
    open func indexPathsToInsertForSupplementaryView(ofKind k: String) -> [IndexPath] { [] }
    open func indexPathsToInsertForDecorationView(ofKind k: String) -> [IndexPath] { [] }

    // MARK: A cell under a finger
    open func targetIndexPath(forInteractivelyMovingItem previous: IndexPath, withPosition p: CGPoint) -> IndexPath { collectionView?.indexPathForItem(at: p) ?? previous }
    open func layoutAttributesForInteractivelyMovingItem(at i: IndexPath, withTargetPosition p: CGPoint) -> UICollectionViewLayoutAttributes { let a = (layoutAttributesForItem(at: i)?.copy() as? UICollectionViewLayoutAttributes) ?? cell(i, .zero); a.center = p; a.zIndex = .max; return a }
    open func invalidationContext(forInteractivelyMovingItems t: [IndexPath], withTargetPosition p: CGPoint, previousIndexPaths: [IndexPath], previousPosition: CGPoint) -> UICollectionViewLayoutInvalidationContext {
        let c = (type(of: self).invalidationContextClass as! UICollectionViewLayoutInvalidationContext.Type).init()
        (c.targetIndexPathsForInteractivelyMovingItems, c.previousIndexPathsForInteractivelyMovingItems, c.interactiveMovementTarget) = (t, previousIndexPaths, p)
        return c
    }
    open func invalidationContextForEndingInteractiveMovementOfItems(toFinalIndexPaths f: [IndexPath], previousIndexPaths: [IndexPath], movementCancelled: Bool) -> UICollectionViewLayoutInvalidationContext { invalidationContext(forInteractivelyMovingItems: f, withTargetPosition: .zero, previousIndexPaths: previousIndexPaths, previousPosition: .zero) }
}
/// A section that is scrolled by itself, across the others: where it is, what is in it, and where it stops.
struct AisleShape {
    var frame: CGRect, size: CGSize, insets: UIEdgeInsets, groups: Heights, lead: CGFloat, behavior: UICollectionLayoutSectionOrthogonalScrollingBehavior, bounce: UICollectionLayoutSectionOrthogonalScrollingProperties
    /// Where it begins: the group nearest to the start stands in the middle, where groups do that.
    var first: CGFloat {
        guard behavior == .groupPagingCentered, groups.count > 1 else { return -insets.left }
        var groups = groups
        let i = groups.row(at: max(0, insets.left)), a = groups.y(i) - insets.left
        return i + 1 < groups.count && abs(groups.y(i + 1) - insets.left) < abs(a) ? groups.y(i + 1) - insets.left : a
    }
    /// Where it comes to rest that is let go at `from`, and would go on to `to`
    @MainActor func lands(_ to: CGFloat, from: CGFloat, _ speed: CGFloat, _ c: UICollectionView, _ e: ClosedRange<CGFloat>) -> CGFloat {
        guard groups.count > 0 else { return to }
        var groups = groups
        // Each group has a place that it stands at; the first at the start.
        let start = -insets.left
        func stop(near x: CGFloat) -> Int { let i = groups.row(at: max(0, x - start)); return i + 1 < groups.count && x - start - groups.y(i) > groups.y(i + 1) - (x - start) ? i + 1 : i }
        func at(_ i: Int) -> CGFloat { start + groups.y(max(0, min(groups.count - 1, i))) }
        let goal: CGFloat
        switch behavior {
        case .continuousGroupLeadingBoundary: goal = to <= e.lowerBound || to >= e.upperBound ? to : at(stop(near: to))
        case .paging: let w = frame.width, n = (from - start) / w; goal = start + w * (speed > 0 ? n.rounded(.up) : speed < 0 ? n.rounded(.down) : n.rounded())
        case .groupPaging, .groupPagingCentered:
            let i = groups.row(at: max(0, from - start)), x = at(i)
            goal = speed > 0 ? at(i + 1) : speed < 0 ? x : at(stop(near: from))
        default: goal = to
        }
        return max(e.lowerBound, min(e.upperBound, goal))
    }
}
