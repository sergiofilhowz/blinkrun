import CoreGraphics

// Items one after another, line by line, as words are in a text. Measured on Apple's simulator (iOS 27.2).

@MainActor @preconcurrency public protocol UICollectionViewDelegateFlowLayout: UICollectionViewDelegate {
    func collectionView(_ c: UICollectionView, layout: UICollectionViewLayout, sizeForItemAt: IndexPath) -> CGSize
    func collectionView(_ c: UICollectionView, layout: UICollectionViewLayout, insetForSectionAt: Int) -> UIEdgeInsets
    func collectionView(_ c: UICollectionView, layout: UICollectionViewLayout, minimumLineSpacingForSectionAt: Int) -> CGFloat
    func collectionView(_ c: UICollectionView, layout: UICollectionViewLayout, minimumInteritemSpacingForSectionAt: Int) -> CGFloat
    func collectionView(_ c: UICollectionView, layout: UICollectionViewLayout, referenceSizeForHeaderInSection: Int) -> CGSize
    func collectionView(_ c: UICollectionView, layout: UICollectionViewLayout, referenceSizeForFooterInSection: Int) -> CGSize
}
extension UICollectionViewDelegateFlowLayout {
    private func own(_ l: UICollectionViewLayout) -> UICollectionViewFlowLayout { l as? UICollectionViewFlowLayout ?? UICollectionViewFlowLayout() }
    public func collectionView(_ c: UICollectionView, layout: UICollectionViewLayout, sizeForItemAt: IndexPath) -> CGSize { own(layout).itemSize }
    public func collectionView(_ c: UICollectionView, layout: UICollectionViewLayout, insetForSectionAt: Int) -> UIEdgeInsets { own(layout).sectionInset }
    public func collectionView(_ c: UICollectionView, layout: UICollectionViewLayout, minimumLineSpacingForSectionAt: Int) -> CGFloat { own(layout).minimumLineSpacing }
    public func collectionView(_ c: UICollectionView, layout: UICollectionViewLayout, minimumInteritemSpacingForSectionAt: Int) -> CGFloat { own(layout).minimumInteritemSpacing }
    public func collectionView(_ c: UICollectionView, layout: UICollectionViewLayout, referenceSizeForHeaderInSection: Int) -> CGSize { own(layout).headerReferenceSize }
    public func collectionView(_ c: UICollectionView, layout: UICollectionViewLayout, referenceSizeForFooterInSection: Int) -> CGSize { own(layout).footerReferenceSize }
}
@MainActor @preconcurrency open class UICollectionViewFlowLayoutInvalidationContext: UICollectionViewLayoutInvalidationContext { open var invalidateFlowLayoutDelegateMetrics = true, invalidateFlowLayoutAttributes = true }

@MainActor @preconcurrency open class UICollectionViewFlowLayout: UICollectionViewLayout {
    public override init() { super.init() }
    public required init?(coder: NSCoder) { super.init(coder: coder); coder.nib?.read(self) }
    public static let automaticSize = CGSize(width: CGFloat.greatestFiniteMagnitude, height: .greatestFiniteMagnitude)
    @_foreign public nonisolated enum SectionInsetReference: Int, Sendable { case fromContentInset, fromSafeArea, fromLayoutMargins }
    open var minimumLineSpacing: CGFloat = 10 { didSet { if minimumLineSpacing != oldValue { invalidateLayout() } } }
    open var minimumInteritemSpacing: CGFloat = 10 { didSet { if minimumInteritemSpacing != oldValue { invalidateLayout() } } }
    open var itemSize = CGSize(width: 50, height: 50) { didSet { if itemSize != oldValue { invalidateLayout() } } }
    open var estimatedItemSize = CGSize.zero { didSet { if estimatedItemSize != oldValue { measured = [:]; invalidateLayout() } } }
    open var scrollDirection = UICollectionView.ScrollDirection.vertical { didSet { if scrollDirection != oldValue { invalidateLayout() } } }
    open var headerReferenceSize = CGSize.zero { didSet { if headerReferenceSize != oldValue { invalidateLayout() } } }
    open var footerReferenceSize = CGSize.zero { didSet { if footerReferenceSize != oldValue { invalidateLayout() } } }
    open var sectionInset = UIEdgeInsets.zero { didSet { if sectionInset != oldValue { invalidateLayout() } } }
    open var sectionInsetReference = SectionInsetReference.fromContentInset { didSet { if sectionInsetReference != oldValue { invalidateLayout() } } }
    open var sectionHeadersPinToVisibleBounds = false { didSet { if sectionHeadersPinToVisibleBounds != oldValue { invalidateLayout() } } }
    open var sectionFootersPinToVisibleBounds = false { didSet { if sectionFootersPinToVisibleBounds != oldValue { invalidateLayout() } } }
    open override class var invalidationContextClass: AnyClass { UICollectionViewFlowLayoutInvalidationContext.self }

    /// Of a section, along the way that is scrolled and across it. All items of one size need no more than that size; of others
    /// each has its own, and its place in its line.
    private struct Part {
        var count = 0, top: CGFloat = 0, long: CGFloat = 0, head: CGFloat = 0, foot: CGFloat = 0, before: CGFloat = 0, after: CGFloat = 0, start: CGFloat = 0, room: CGFloat = 0, gap: CGFloat = 0, between: CGFloat = 0
        /// As the app said it, without what its edges add
        var inset = UIEdgeInsets.zero
        var size = CGSize.zero, columns = 1, step: CGFloat = 0
        var sizes: [CGSize] = [], at: [CGFloat] = [], lines: [(first: Int, y: CGFloat, high: CGFloat)] = []
        var isEven: Bool { sizes.isEmpty }
    }
    private var parts: [Part] = [], all: CGFloat = 0, across: CGFloat = 0, mustRead = true, mustLay = false
    private var measured: [IndexPath: CGSize] = [:], remeasured: Set<Int> = []
    private var isUp: Bool { scrollDirection == .vertical }
    private var guesses: Bool { estimatedItemSize.width > 0 }
    override var asksCells: Bool { false }
    override var mainWay: NSLayoutConstraint.Axis? { scrollDirection == .vertical ? .vertical : .horizontal }
    override var holdsPlace: Bool { guesses }
    override var usesMargins: Bool { sectionInsetReference != .fromContentInset }
    override func moved(by way: Passage?) { var m: [IndexPath: CGSize] = [:]; if let way { for (i, s) in measured { if let t = way.to(i) { m[t] = s } } }; measured = m }

    open override func invalidateLayout(with c: UICollectionViewLayoutInvalidationContext) {
        if c.wishes.isEmpty || c.invalidateEverything || c.invalidateDataSourceCounts {
            // The delegate is only asked again by who says that both are out of date; another width goes by what it said.
            let f = c as? UICollectionViewFlowLayoutInvalidationContext, metrics = f?.invalidateFlowLayoutDelegateMetrics ?? true, places = f?.invalidateFlowLayoutAttributes ?? true
            if c.invalidateEverything || c.invalidateDataSourceCounts || metrics && places { mustRead = true } else if places { mustLay = true }
        } else {
            for w in c.wishes where w.representedElementCategory == .cell { measured[w.indexPath] = w.size; remeasured.insert(w.indexPath.section) }
        }
        super.invalidateLayout(with: c)
    }
    private func read(_ v: UICollectionView) {
        let told = v.delegate as? any UICollectionViewDelegateFlowLayout
        var says = Says(told)
        func ask(_ n: String) -> Bool { told != nil && says.has("collectionView:layout:" + n) }
        let sized = ask("sizeForItemAt:"), inset = ask("insetForSectionAt:"), lined = ask("minimumLineSpacingForSectionAt:"), apart = ask("minimumInteritemSpacingForSectionAt:"), headed = ask("referenceSizeForHeaderInSection:"), footed = ask("referenceSizeForFooterInSection:")
        let more = stands(v)
        func along(_ s: CGSize) -> CGFloat { isUp ? s.height : s.width }
        parts = (0..<v.numberOfSections).map { s in
            var p = Part()
            p.inset = inset ? told!.collectionView(v, layout: self, insetForSectionAt: s) : sectionInset
            p.count = v.numberOfItems(inSection: s)
            p.head = along(headed ? told!.collectionView(v, layout: self, referenceSizeForHeaderInSection: s) : headerReferenceSize)
            p.foot = along(footed ? told!.collectionView(v, layout: self, referenceSizeForFooterInSection: s) : footerReferenceSize)
            p.between = lined ? told!.collectionView(v, layout: self, minimumLineSpacingForSectionAt: s) : minimumLineSpacing
            p.gap = apart ? told!.collectionView(v, layout: self, minimumInteritemSpacingForSectionAt: s) : minimumInteritemSpacing
            p.size = itemSize
            if sized { p.sizes = (0..<p.count).map { told!.collectionView(v, layout: self, sizeForItemAt: IndexPath(row: $0, section: s)) } }
            // Where all are told to be alike they stand as if that were the size of all.
            if let f = p.sizes.first, !guesses, p.sizes.allSatisfy({ $0 == f }) { (p.size, p.sizes) = (f, []) }
            lay(&p, s, more)
            return p
        }
    }
    /// How much there is across the way that is scrolled, and what its edges add to what a section says.
    private func stands(_ v: UICollectionView) -> UIEdgeInsets {
        let own = v.contentInset
        isOver = !flipsHorizontallyInOppositeLayoutDirection && v.effectiveUserInterfaceLayoutDirection == .rightToLeft
        across = isUp ? v.bounds.width - own.left - own.right : v.bounds.height - own.top - own.bottom
        return switch sectionInsetReference {
        case .fromContentInset: .zero
        case .fromSafeArea: isUp ? UIEdgeInsets(top: 0, left: v.safeAreaInsets.left, bottom: 0, right: v.safeAreaInsets.right) : UIEdgeInsets(top: v.safeAreaInsets.top, left: 0, bottom: v.safeAreaInsets.bottom, right: 0)
        case .fromLayoutMargins: { let m = v.layoutMargins, s = v.safeAreaInsets; return isUp ? UIEdgeInsets(top: m.top - s.top, left: m.left, bottom: m.bottom - s.bottom, right: m.right) : m }()
        }
    }
    private func lay(_ p: inout Part, _ s: Int, _ more: UIEdgeInsets) {
        let i = UIEdgeInsets(top: p.inset.top + more.top, left: p.inset.left + more.left, bottom: p.inset.bottom + more.bottom, right: p.inset.right + more.right)
        (p.before, p.after, p.start, p.room) = isUp ? (i.top, i.bottom, i.left, across - i.left - i.right) : (i.left, i.right, i.top, across - i.top - i.bottom)
        if guesses {
            let e = estimatedItemSize == Self.automaticSize ? itemSize : estimatedItemSize
            if p.sizes.count != p.count { p.sizes = Array(repeating: e, count: p.count) }
            for r in 0..<p.count { if let m = measured[IndexPath(row: r, section: s)] { p.sizes[r] = m } }
        }
        func along(_ s: CGSize) -> CGFloat { isUp ? s.height : s.width }
        func wide(_ s: CGSize) -> CGFloat { isUp ? s.width : s.height }
        var high: CGFloat = 0
        if p.count == 0 { p.sizes = [] } else if p.isEven {
            let w = wide(p.size)
            p.columns = max(1, Int(((p.room + p.gap + 0.01) / max(0.01, w + p.gap)).rounded(.down)))
            p.step = p.columns == 1 ? 0 : (p.room - w) / CGFloat(p.columns - 1)
            let rows = (p.count + p.columns - 1) / p.columns
            high = CGFloat(rows) * along(p.size) + CGFloat(rows - 1) * p.between
        } else {
            p.at = Array(repeating: 0, count: p.count)
            p.lines = []
            var i = 0
            while i < p.count {
                var n = i, used: CGFloat = 0, tall: CGFloat = 0
                while n < p.count {
                    let w = wide(p.sizes[n])
                    if n > i, used + p.gap * CGFloat(n - i) + w > p.room + 0.01 { break }
                    used += w
                    tall = max(tall, along(p.sizes[n]))
                    n += 1
                }
                // The last line isn't drawn out to the edge, and one by itself is in the middle of any other.
                let last = n == p.count, gap = last ? p.gap : n - i > 1 ? (p.room - used) / CGFloat(n - i - 1) : 0
                var x = !last && n - i == 1 ? max(0, (p.room - used) / 2) : 0
                for k in i..<n { p.at[k] = x; x += wide(p.sizes[k]) + gap }
                p.lines.append((i, high, tall))
                high += tall + p.between
                i = n
            }
            high -= p.between
        }
        p.long = p.head + p.before + high + p.after + p.foot
    }
    open override func prepare() {
        super.prepare()
        guard let v = collectionView else { return }
        // Who had no room yet was asked too early.
        if mustRead || across <= 0 { read(v) } else if mustLay || !remeasured.isEmpty { let more = stands(v); for s in mustLay ? Array(parts.indices) : remeasured.filter({ $0 < parts.count }) { lay(&parts[s], s, more) } }
        (mustRead, mustLay) = (false, false)
        remeasured = []
        all = 0
        for s in parts.indices { parts[s].top = all; all += parts[s].long }
    }
    open override var collectionViewContentSize: CGSize { isUp ? CGSize(width: across, height: all) : CGSize(width: all, height: across) }

    private func snap(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) -> CGRect {
        let k = max(1, collectionView?.traitCollection.displayScale ?? Phone.current.scale)
        func one(_ v: CGFloat) -> CGFloat { (v * k + 0.5001).rounded(.down) / k }
        return facing(isUp ? CGRect(x: one(x), y: one(y), width: w, height: h) : CGRect(x: one(y), y: one(x), width: h, height: w))
    }
    /// Whether its first item is at the right, where one reads from there. One that says it flips has the collection do that.
    private var isOver = false
    /// What was counted from where one begins to read, or is to be
    private func facing(_ r: CGRect) -> CGRect { isOver ? CGRect(x: (isUp ? across : all) - r.maxX, y: r.minY, width: r.width, height: r.height) : r }
    private func place(_ p: Part, _ i: Int) -> CGRect {
        let top = p.top + p.head + p.before
        if p.isEven {
            let (w, h) = isUp ? (p.size.width, p.size.height) : (p.size.height, p.size.width)
            return snap(p.start + (p.columns == 1 ? (p.room - w) / 2 : CGFloat(i % p.columns) * p.step), top + CGFloat(i / p.columns) * (h + p.between), w, h)
        }
        let s = p.sizes[i], (w, h) = isUp ? (s.width, s.height) : (s.height, s.width), l = p.lines[line(p, of: i)]
        return snap(p.start + p.at[i], top + l.y + (l.high - h) / 2, w, h)
    }
    private func line(_ p: Part, of i: Int) -> Int { var (a, b) = (0, p.lines.count); while a < b { let m = (a + b) / 2; if p.lines[m].first <= i { a = m + 1 } else { b = m } }; return max(0, a - 1) }
    private func line(_ p: Part, at y: CGFloat) -> Int { var (a, b) = (0, p.lines.count); while a < b { let m = (a + b) / 2; if p.lines[m].y + p.lines[m].high < y { a = m + 1 } else { b = m } }; return a }
    /// Which items may be seen between these, from the start of the section's own.
    private func items(_ p: Part, _ a: CGFloat, _ b: CGFloat) -> Range<Int> {
        guard p.count > 0 else { return 0..<0 }
        if p.isEven {
            let h = max(0.01, (isUp ? p.size.height : p.size.width) + p.between), first = max(0, Int((a / h).rounded(.down)))
            return min(p.count, first * p.columns)..<max(min(p.count, first * p.columns), min(p.count, max(0, Int((b / h).rounded(.up))) * p.columns))
        }
        let first = line(p, at: a)
        guard first < p.lines.count else { return 0..<0 }
        var last = first
        while last < p.lines.count, p.lines[last].y < b { last += 1 }
        let from = p.lines[first].first
        return from..<max(from, last < p.lines.count ? p.lines[last].first : p.count)
    }
    private func item(_ s: Int, _ i: Int) -> UICollectionViewLayoutAttributes { let a = cell(IndexPath(row: i, section: s), place(parts[s], i)); if guesses { a.guesses = (true, true) }; return a }
    private func end(_ s: Int, head: Bool) -> UICollectionViewLayoutAttributes? {
        let p = parts[s], long = head ? p.head : p.foot
        guard long > 0 else { return nil }
        var y = head ? p.top : p.top + p.long - p.foot
        if let v = collectionView, head ? sectionHeadersPinToVisibleBounds : sectionFootersPinToVisibleBounds {
            let b = facing(v.bounds.inset(by: v.adjustedContentInset)), from = isUp ? b.minY : b.minX, to = isUp ? b.maxY : b.maxX
            y = head ? max(y, min(from, p.top + p.long - p.foot - p.head)) : min(y, max(to - p.foot, p.top + p.head))
        }
        let a = extra(head ? UICollectionView.elementKindSectionHeader : UICollectionView.elementKindSectionFooter, IndexPath(row: 0, section: s), snap(0, y, across, long))
        a.zIndex = 10
        return a
    }
    open override func layoutAttributesForElements(in r: CGRect) -> [UICollectionViewLayoutAttributes]? {
        let s = facing(r), (a, b) = isUp ? (s.minY, s.maxY) : (s.minX, s.maxX)
        var (x, y) = (0, parts.count), out: [UICollectionViewLayoutAttributes] = []
        while x < y { let m = (x + y) / 2; if parts[m].top + parts[m].long < a { x = m + 1 } else { y = m } }
        while x < parts.count, parts[x].top < b {
            let p = parts[x], top = p.top + p.head + p.before
            if let h = end(x, head: true), h.frame.intersects(r) { out.append(h) }
            for i in items(p, a - top, b - top) { let one = item(x, i); if one.frame.intersects(r) { out.append(one) } }
            if let f = end(x, head: false), f.frame.intersects(r) { out.append(f) }
            x += 1
        }
        return out
    }
    open override func layoutAttributesForItem(at i: IndexPath) -> UICollectionViewLayoutAttributes? { parts.indices.contains(i.section) && i.row >= 0 && i.row < parts[i.section].count ? item(i.section, i.row) : nil }
    open override func layoutAttributesForSupplementaryView(ofKind k: String, at i: IndexPath) -> UICollectionViewLayoutAttributes? { parts.indices.contains(i.section) ? end(i.section, head: k == UICollectionView.elementKindSectionHeader) : nil }
    open override func shouldInvalidateLayout(forBoundsChange new: CGRect) -> Bool {
        guard let v = collectionView else { return false }
        return sectionHeadersPinToVisibleBounds || sectionFootersPinToVisibleBounds || (isUp ? new.width != v.bounds.width : new.height != v.bounds.height)
    }
    open override func invalidationContext(forBoundsChange new: CGRect) -> UICollectionViewLayoutInvalidationContext {
        let c = super.invalidationContext(forBoundsChange: new)
        if let v = collectionView {
            c.isScroll = new.size == v.laidSize
            if let f = c as? UICollectionViewFlowLayoutInvalidationContext { (f.invalidateFlowLayoutDelegateMetrics, f.invalidateFlowLayoutAttributes) = (false, isUp ? new.width != v.bounds.width : new.height != v.bounds.height) }
        }
        return c
    }
    open override func shouldInvalidateLayout(forPreferredLayoutAttributes p: UICollectionViewLayoutAttributes, withOriginalAttributes o: UICollectionViewLayoutAttributes) -> Bool { guesses && p.representedElementCategory == .cell && (p.size != o.size || measured[p.indexPath] == nil) }
}
