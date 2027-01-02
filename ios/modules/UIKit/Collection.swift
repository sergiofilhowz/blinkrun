@_spi(Modules) import QuartzCore
import CoreGraphics

// Cells wherever a layout puts them. Only those that are seen exist: the layout is asked what is in the rectangle that is looked at,
// cells are made for that, and those that aren't in it any more are used again. Measured on Apple's simulator (iOS 27.2).

@MainActor @preconcurrency open class UICollectionView: UIScrollView {
    /// The first section of a list begins elsewhere under a large title.
    override func roomChanged() { if (collectionViewLayout as? UICollectionViewCompositionalLayout)?.hasLists == true { collectionViewLayout.invalidateLayout() } }
    @_foreign public nonisolated enum ElementCategory: UInt, Sendable { case cell, supplementaryView, decorationView }
    @_foreign public nonisolated enum ScrollDirection: Int, Sendable { case vertical, horizontal }
    @_foreign public nonisolated struct ScrollPosition: OptionSet, Sendable {
        public let rawValue: UInt
        public init(rawValue: UInt) { self.rawValue = rawValue }
        public static let top = Self(rawValue: 1), centeredVertically = Self(rawValue: 2), bottom = Self(rawValue: 4), left = Self(rawValue: 8), centeredHorizontally = Self(rawValue: 16), right = Self(rawValue: 32)
    }
    @_foreign public nonisolated enum ReorderingCadence: Int, Sendable { case immediate, fast, slow }
    @_foreign public nonisolated enum SelfSizingInvalidation: Int, Sendable { case disabled, enabled, enabledIncludingConstraints }
    public static let elementKindSectionHeader = "UICollectionElementKindSectionHeader"
    public nonisolated static let elementKindSectionFooter = "UICollectionElementKindSectionFooter", automaticDimension: CGFloat = -1

    private var plan: UICollectionViewLayout
    public init(frame: CGRect, collectionViewLayout l: UICollectionViewLayout) {
        plan = l
        super.init(frame: frame)
        backgroundColor = .systemBackground
        begins()
    }
    private func begins() {
        plan.collectionView = self
        plan.isStale = true
        clipsToBounds = true
        dyes()
    }
    public required init?(coder: NSCoder) { plan = coder.nib?.collectionLayout ?? UICollectionViewFlowLayout(); super.init(coder: coder); begins(); coder.nib?.read(self) }
    /// A list has a ground of its own.
    private func dyes() { if plan.kind != kind { kind = plan.kind; has { $0.listEnvironment = self.kind } }; if let c = plan.ground { backgroundColor = c; isPlanDyed = true } else if isPlanDyed { backgroundColor = .systemBackground; isPlanDyed = false } }
    private var isPlanDyed = false, kind = UIListEnvironment.none

    // MARK: Who tells it
    private(set) weak var source: (any UICollectionViewDataSource)?
    private(set) weak var told: (any UICollectionViewDelegate)?
    private var sourceSays = Says(nil), toldSays = Says(nil)
    open var dataSource: (any UICollectionViewDataSource)? { get { source } set { source = newValue; sourceSays = Says(newValue); if window != nil || counts != nil { reloadData() } } }
    open override var delegate: (any UICollectionViewDelegate)? { get { told } set { told = newValue; toldSays = Says(newValue); super.delegate = newValue; if hasMenu { _ = menus }; if plan is UICollectionViewFlowLayout { plan.invalidateLayout() } } }
    open weak var prefetchDataSource: (any UICollectionViewDataSourcePrefetching)?
    /// How fast items make room for the one that is carried
    open var reorderingCadence = ReorderingCadence.immediate { didSet { if reorderingCadence != .immediate { unready("items that take their time to make room for one that is carried") as Void } } }
    open var isPrefetchingEnabled = true, remembersLastFocusedIndexPath = false, selectionFollowsFocus = false, allowsFocus = false, allowsFocusDuringEditing = false, selfSizingInvalidation = SelfSizingInvalidation.enabled
    open weak var dragDelegate: (any UICollectionViewDragDelegate)? { didSet { docks() } }
    open weak var dropDelegate: (any UICollectionViewDropDelegate)? 
    open var dragInteractionEnabled = true { didSet { docks() } }
    private(set) lazy var dock = Dock(self)
    private func docks() { dock.isOpen = dragDelegate != nil && dragInteractionEnabled; rowMenus.isLed = dock.isOpen }
    open var backgroundView: UIView? { didSet { guard backgroundView !== oldValue else { return }; oldValue?.removeFromSuperview(); if let backgroundView { insertSubview(backgroundView, at: 0); setNeedsLayout() } } }

    // MARK: How many there are
    var counts: [Int]?
    func known() { if counts == nil { let n = source.map { max(0, $0.numberOfSections(in: self)) } ?? 1; counts = (0..<n).map { max(0, source?.collectionView(self, numberOfItemsInSection: $0) ?? 0) } } }
    open var numberOfSections: Int { known(); return counts!.count }
    open func numberOfItems(inSection s: Int) -> Int { known(); return counts!.indices.contains(s) ? counts![s] : 0 }
    func isThere(_ i: IndexPath) -> Bool { known(); return i.count == 2 && counts!.indices.contains(i.section) && i.item >= 0 && i.item < counts![i.section] }

    // MARK: The layout
    /// What is seen is where the layout has it; the size that it was asked for.
    var isLaid = false, laidSize = CGSize.zero
    open var collectionViewLayout: UICollectionViewLayout { get { plan } set { setCollectionViewLayout(newValue, animated: false) } }
    private func prepare() {
        known()
        if plan.isStale {
            plan.isStale = false
            let over = plan.flipsHorizontallyInOppositeLayoutDirection && effectiveUserInterfaceLayoutDirection != plan.developmentLayoutDirection
            if layer.isMirrored != over { layer.isMirrored = over; for a in aisles.values { a.layer.isMirrored = over } }
            plan.prepare()
        }
        let s = source == nil ? .zero : plan.collectionViewContentSize
        let first = isUnmeasured
        if contentSize != s { contentSize = s }
        laidSize = bounds.size
        if first { sinks() }
    }
    override var isUnmeasured: Bool { laidSize == .zero }
    /// A layout that goes by what is seen is told before that changes.
    private func asks(_ new: CGRect) {
        guard counts != nil, new != bounds, plan.shouldInvalidateLayout(forBoundsChange: new) else { return }
        let c = plan.invalidationContext(forBoundsChange: new)
        if new.size != bounds.size { sure = [:] }
        plan.invalidateLayout(with: c)
    }
    override var mainWay: NSLayoutConstraint.Axis? { plan.mainWay }
    open override var bounds: CGRect { get { super.bounds } set { if newValue != super.bounds { asks(newValue) }; super.bounds = newValue } }
    override func resizes(_ s: CGSize) { super.resizes(s); asks(CGRect(origin: bounds.origin, size: s)) }
    override var tilesItself: Bool { true }
    open override func safeAreaInsetsDidChange() { super.safeAreaInsetsDidChange(); if counts != nil, plan.usesMargins { plan.invalidateLayout() } }
    open override func landing(_ to: CGPoint, from: CGPoint, _ v: CGPoint) -> CGPoint { plan.targetContentOffset(forProposedContentOffset: to, withScrollingVelocity: CGPoint(x: v.x / 1000, y: v.y / 1000)) }

    // MARK: Cells to use again
    private var kinds: [String: UICollectionViewCell.Type] = [:], pools: [String: [UICollectionReusableView]] = [:], nibs: [String: UINib] = [:], otherKinds: [String: UICollectionReusableView.Type] = [:]
    open func register(_ c: AnyClass?, forCellWithReuseIdentifier id: String) { kinds[id] = c as? UICollectionViewCell.Type; nibs["\n" + id] = nil }
    open func register(_ n: UINib?, forCellWithReuseIdentifier id: String) { nibs["\n" + id] = n; kinds[id] = nil }
    open func register(_ c: AnyClass?, forSupplementaryViewOfKind k: String, withReuseIdentifier id: String) { otherKinds[k + "\n" + id] = c as? UICollectionReusableView.Type; nibs[k + "\n" + id] = nil }
    open func register(_ n: UINib?, forSupplementaryViewOfKind k: String, withReuseIdentifier id: String) { nibs[k + "\n" + id] = n; otherKinds[k + "\n" + id] = nil }
    /// The one that is asked again what is in it, and stays the same; and where the one that is asked for now is to be.
    private var renewed: UICollectionReusableView?, wanted: UICollectionViewLayoutAttributes?
    private func take<V: UICollectionReusableView>(_ pool: String, _ id: String, _ make: (CGRect) -> V) -> V {
        if let v = renewed as? V, v.reuseIdentifier == id { renewed = nil; return v }
        var v: V!
        UIView.performWithoutAnimation {
            if let old = pools[pool]?.popLast() as? V {
                if let c = old as? UICollectionViewCell { (c.isSelected, c.isHighlighted) = (false, false) }
                old.prepareForReuse()
                v = old
            } else {
                v = make(wanted?.frame ?? CGRect(x: 0, y: 0, width: 50, height: 50))
                v.reuseIdentifier = id
            }
            v.collection = self
            v.settle()
            v.pool = pool
            if let wanted { put(v, wanted); v.begins() }
        }
        return v
    }
    open func dequeueReusableCell(withReuseIdentifier id: String, for i: IndexPath) -> UICollectionViewCell {
        if let n = nibs["\n" + id] { return take("\n" + id, id) { _ in n.one(UICollectionViewCell.self, "UICollectionReusableView", id) } }
        guard let k = kinds[id] else { fatalError("could not dequeue a view of kind: UICollectionElementKindCell with identifier \(id) - must register a nib or a class for the identifier or connect a prototype cell in a storyboard") }
        return take("\n" + id, id) { k.init(frame: $0) }
    }
    open func dequeueReusableSupplementaryView(ofKind k: String, withReuseIdentifier id: String, for i: IndexPath) -> UICollectionReusableView {
        if let n = nibs[k + "\n" + id] { return take(k + "\n" + id, id) { _ in n.one(UICollectionReusableView.self, "UICollectionReusableView", id) } }
        guard let t = otherKinds[k + "\n" + id] else { fatalError("could not dequeue a view of kind: \(k) with identifier \(id) - must register a nib or a class for the identifier or connect a prototype cell in a storyboard") }
        return take(k + "\n" + id, id) { t.init(frame: $0) }
    }
    /// A kind of cell, with what is put in it.
    public struct CellRegistration<Cell: UICollectionViewCell, Item> {
        public typealias Handler = (Cell, IndexPath, Item) -> Void
        let id = UUID().uuidString, handler: Handler, nib: UINib?
        public init(handler h: @escaping Handler) { (handler, nib) = (h, nil) }
        public init(cellNib n: UINib, handler h: @escaping Handler) { (handler, nib) = (h, n) }
    }
    public struct SupplementaryRegistration<Supplementary: UICollectionReusableView> {
        public typealias Handler = (Supplementary, String, IndexPath) -> Void
        let id = UUID().uuidString, kind: String, handler: Handler, nib: UINib?
        public init(elementKind k: String, handler h: @escaping Handler) { (kind, handler, nib) = (k, h, nil) }
        public init(supplementaryNib n: UINib, elementKind k: String, handler h: @escaping Handler) { (kind, handler, nib) = (k, h, n) }
    }
    open func dequeueConfiguredReusableCell<Cell: UICollectionViewCell, Item>(using r: CellRegistration<Cell, Item>, for i: IndexPath, item: Item?) -> Cell {
        let c = take("\n" + r.id, r.id) { f -> Cell in if let n = r.nib { return n.one(Cell.self, "UICollectionReusableView", r.id) }; return Cell.init(frame: f) }
        if let item { UIView.performWithoutAnimation { r.handler(c, i, item) } }
        return c
    }
    open func dequeueConfiguredReusableSupplementary<Supplementary: UICollectionReusableView>(using r: SupplementaryRegistration<Supplementary>, for i: IndexPath) -> Supplementary {
        let v = take(r.kind + "\n" + r.id, r.id) { f -> Supplementary in if let n = r.nib { return n.one(Supplementary.self, "UICollectionReusableView", r.id) }; return Supplementary.init(frame: f) }
        UIView.performWithoutAnimation { r.handler(v, r.kind, i) }
        return v
    }
    private func put(away v: UICollectionReusableView) {
        v.removeFromSuperview()
        v.layer.removeAllAnimations()
        (v.key, v.look) = (nil, nil)
        if let p = v.pool { pools[p, default: []].append(v) }
    }

    // MARK: What is seen
    var shown: [Kept: UICollectionReusableView] = [:]
    var cells: [IndexPath: UICollectionViewCell] { var all: [IndexPath: UICollectionViewCell] = [:]; for (k, v) in shown where k.kind == nil { all[k.path] = v as? UICollectionViewCell }; return all }
    private func cell(_ i: IndexPath) -> UICollectionViewCell? { shown[.cell(i)] as? UICollectionViewCell }
    /// In which room a cell was asked for its size: it isn't again, whatever the layout makes of what it said.
    private var sure: [Kept: CGSize] = [:]
    private func room(_ a: UICollectionViewLayoutAttributes) -> CGSize { CGSize(width: a.guesses.wide ? 0 : a.size.width, height: a.guesses.high ? 0 : a.size.height) }
    private(set) var isTiling = false
    private var isMaking = false
    /// Changes that are still on their way: what goes out of sight with them is kept until they are there.
    var parting = 0
    /// Where something comes from that is seen by a change
    private var entering: ((UICollectionViewLayoutAttributes) -> UICollectionViewLayoutAttributes?)?, leaving: ((Kept) -> UICollectionViewLayoutAttributes?)?

    open override func layoutSubviews() {
        super.layoutSubviews()
        guard !isTiling else { return }
        backgroundView?.frame = bounds
        let under = handed(to: self) ?? .zero
        isUnder = under.top + under.bottom > 0
        tile()
        // As in a table.
        if isUnder { isMaking = true; for v in shown.values where v.superview === self { v.clears(of: under) }; isMaking = false }
        indexed()
    }
    /// Its cells go under what is kept clear at the top and the bottom, and are higher there.
    private var isUnder = false
    /// The letters at its side; whether its source was asked for them
    private var index: SideIndex?, askedIndex = false
    private func indexed() {
        if !askedIndex {
            askedIndex = true
            index?.removeFromSuperview()
            let all = sourceSays.has("indexTitlesFor:") ? source?.indexTitles(for: self) ?? [] : []
            // Where each leads to is asked at once, and not again.
            let to = all.enumerated().map { source!.collectionView(self, indexPathForIndexTitle: $1, at: $0) }
            index = all.isEmpty ? nil : SideIndex(all) { [weak self] _, i in
                guard let self, case let p = to[i], p.section < numberOfSections, p.item < numberOfItems(inSection: p.section) else { return }
                scrollToItem(at: p, at: .top, animated: false)
            }
        }
        index?.stands(in: self)
    }
    private func make(_ a: UICollectionViewLayoutAttributes) -> UICollectionReusableView {
        isMaking = true
        wanted = a
        defer { isMaking = false; wanted = nil }
        var v: UICollectionReusableView!
        UIView.performWithoutAnimation {
            let i = a.indexPath
            switch a.representedElementCategory {
            case .cell:
                guard let source else { fatalError("a collection without a data source has no cells") }
                let c = ghost?.at == i ? made(for: i) : UIView.cradled(traitCollection) { source.collectionView(self, cellForItemAt: real(i)) }
                guard c.collection === self else { fatalError("the cell returned from -collectionView:cellForItemAtIndexPath: does not have a reuseIdentifier - cells must be retrieved by calling -dequeueReusableCellWithReuseIdentifier:forIndexPath:") }
                c.edits = edits
                if c.isSelected != picked.contains(i) { c.isSelected = picked.contains(i) }
                v = c
            case .supplementaryView:
                guard let source else { fatalError("a collection without a data source has no headers") }
                v = source.collectionView(self, viewForSupplementaryElementOfKind: a.representedElementKind!, at: i)
                (v as? UICollectionViewCell)?.edits = edits
            case .decorationView:
                let k = a.representedElementKind!, pool = "\t" + k
                if let old = pools[pool]?.popLast() { old.prepareForReuse(); v = old } else {
                    guard let t = plan.plates[k] else { fatalError("could not dequeue a decoration view of kind: \(k) - must register as a class or nib or connect a prototype in a storyboard") }
                    v = t.init(frame: a.frame)
                    v.pool = pool
                }
                v.collection = self
            v.settle()
            }
            put(v, a)
            v.begins()
        }
        return v
    }
    /// Lets it look as the layout says.
    private func put(_ v: UICollectionReusableView, _ a: UICollectionViewLayoutAttributes) {
        if let was = v.look, was !== a, was.looks(like: a), was.row == a.row, v.key == a.key { v.look = a; return }
        let wasRow = v.look?.row
        // Among sections of other kinds each row says itself what it is in.
        if let k = a.row?.look.conf.appearance.kind, k != v.kind, k != kind || v.kind != .none { v.kind = k; v.has { $0.listEnvironment = k } }
        (v.look, v.key) = (a, a.key)
        if CATransform3DIsIdentity(a.transform3D) {
            if !CATransform3DIsIdentity(v.transform3D) { v.transform3D = CATransform3DIdentity }
            if v.frame != a.frame { v.frame = a.frame }
        } else { v.bounds.size = a.size; v.center = a.center; v.transform3D = a.transform3D }
        if v.alpha != a.alpha { v.alpha = a.alpha }
        if v.isHidden != a.isHidden { v.isHidden = a.isHidden }
        if let c = v as? UICollectionViewCell, wasRow != a.row { shape(c); c.setNeedsLayout(); c.setNeedsDisplay() }
        v.apply(a)
    }
    /// Over those that are lower, and under those that are higher.
    private func bring(_ v: UICollectionReusableView, _ a: UICollectionViewLayoutAttributes) {
        let home: UIView = a.aisle.flatMap { aisles[$0] } ?? self, z = a.zIndex
        if v.superview === home, v.height == z { return }
        v.height = z
        var at = home === self ? (backgroundView?.superview === self ? 1 : 0) + (refreshControl == nil ? 0 : 1) : 0
        let all = home.subviews
        for (n, o) in all.enumerated().reversed() where o !== v { if let r = o as? UICollectionReusableView, r.height <= z { at = n + 1; break }; if o is Aisle, z >= 0 { at = n + 1; break } }
        if v.superview === home, let now = all.firstIndex(where: { $0 === v }), now < at { at -= 1 }
        home.insertSubview(v, at: at)
    }
    /// Asks those whose size was only guessed; whether the layout is another by that.
    private func measure(_ all: [UICollectionViewLayoutAttributes]) -> Bool {
        var wishes: [UICollectionViewLayoutInvalidationContext] = []
        for a in all where a.representedElementCategory != .decorationView && !a.isHidden && (a.guesses.wide || a.guesses.high || plan.asksCells) && sure[a.key] != room(a) {
            let k = a.key, v = shown[k] ?? ready[k] ?? make(a)
            if shown[k] == nil { ready[k] = v }
            isMaking = true
            var p = a
            UIView.performWithoutAnimation { if v.look == nil || v.look!.size != a.size || isUnder && a.aisle == nil { put(v, a) }; p = v.preferredLayoutAttributesFitting(a) }
            isMaking = false
            sure[k] = room(a)
            if plan.shouldInvalidateLayout(forPreferredLayoutAttributes: p, withOriginalAttributes: a) { wishes.append(plan.invalidationContext(forPreferredLayoutAttributes: p, withOriginalAttributes: a)) }
        }
        guard let first = wishes.first else { return false }
        if plan.asksCells { for w in wishes { plan.invalidateLayout(with: w) } } else { for w in wishes.dropFirst() { first.wishes += w.wishes }; plan.invalidateLayout(with: first) }
        return true
    }
    /// Made to see how large they are, and to be shown next
    private var ready: [Kept: UICollectionReusableView] = [:]
    /// Brings what is seen, and lets go of the rest.
    func tile() {
        isTiling = true
        defer { isTiling = false }
        // What is at the top stays where it is for the eye, whatever turns out of what is over it.
        let holds = entering == nil && carried == nil && plan.holdsPlace && contentOffset.y > -adjustedContentInset.top + 0.5
        let anchor = holds ? shown.values.filter { $0.key?.kind == nil && $0.look?.aisle == nil && $0.look.map { $0.frame.maxY > bounds.minY && $0.frame.minY < bounds.maxY && sure[$0.key] != nil } == true }.min { $0.look!.frame.minY < $1.look!.frame.minY } : nil, was = anchor?.look
        var all: [UICollectionViewLayoutAttributes] = []
        for _ in 0..<12 {
            prepare()
            settleOffset()
            hall()
            all = bounds.width > 0 && bounds.height > 0 ? plan.layoutAttributesForElements(in: bounds) ?? [] : []
            // Without a data source it has a section, but nobody who would give that a header.
            if source == nil { all.removeAll { $0.representedElementCategory == .supplementaryView } }
            guard measure(all) else { break }
            prepare()
            if let was, let now = plan.layoutAttributesForItem(at: was.indexPath) { let d = now.frame.minY - was.frame.minY - lag; if d != 0 { lag += d; pulled.y += d; super.bounds.origin.y += d; delegate?.scrollViewDidScroll(self) } }
        }
        lag = 0
        isLaid = true
        hall(Set(all.compactMap(\.aisle)))
        var seen: Set<Kept> = []
        for a in all {
            let k = a.key
            seen.insert(k)
            if k == lifted { continue }
            if let v = shown[k] { put(v, a); bring(v, a) } else if !a.isHidden { show(ready.removeValue(forKey: k) ?? make(a), a) }
        }
        for v in ready.values { put(away: v) }
        ready = [:]
        for (k, v) in shown where !seen.contains(k) && k != lifted && !v.holdsFocus {
            if parting == 0 { end(k) } else if let a = leaving?(k) { put(v, a) }
        }
        for one in sides?.all ?? [] { if one.frame != one.cell.frame { one.frame = one.cell.frame } }
        if let l = plan as? any Watched { l.watched(all) }
        prefetch()
    }
    private var lag: CGFloat = 0
    private func show(_ v: UICollectionReusableView, _ a: UICollectionViewLayoutAttributes) {
        shown[a.key] = v
        let from = entering?(a)
        UIView.performWithoutAnimation { put(v, from ?? a) }
        if let c = v as? UICollectionViewCell, a.representedElementCategory == .cell { told?.collectionView(self, willDisplay: c, forItemAt: a.indexPath) } else if a.representedElementCategory == .supplementaryView { told?.collectionView(self, willDisplaySupplementaryView: v, forElementKind: a.representedElementKind!, at: a.indexPath) }
        UIView.performWithoutAnimation { bring(v, a); if a.row != nil { if sides == nil { sides = Asides(self); carrier = Carrier(self) } }; v.layoutIfNeeded() }
        if from != nil { put(v, a) }
    }
    private func end(_ k: Kept) { if let v = shown.removeValue(forKey: k) { gone(v, k) } }
    /// It is out of sight, and can be another one.
    private func gone(_ v: UICollectionReusableView, _ k: Kept) {
        sides?.drop(v)
        v.alpha = 1
        put(away: v)
        if k.kind == nil, let c = v as? UICollectionViewCell { told?.collectionView(self, didEndDisplaying: c, forItemAt: k.path) } else if !k.isPlate { told?.collectionView(self, didEndDisplayingSupplementaryView: v, forElementOfKind: k.kind!, at: k.path) }
    }
    private func clear() { for k in shown.keys.sorted(by: { $0.path > $1.path }) { end(k) } }
    /// One that became shorter doesn't stay past its end, unless a finger has it there.
    private func settleOffset() {
        let old = settled
        settled = contentSize
        guard going == .stands, window != nil || contentOffset.y > 0 || contentOffset.x > 0, !isMoving, contentSize.height < old.height || contentSize.width < old.width else { return }
        let e = ends
        if contentOffset.y > e.y.upperBound, contentOffset.y > e.y.lowerBound { contentOffset.y = max(e.y.lowerBound, e.y.upperBound) }
        if contentOffset.x > e.x.upperBound, contentOffset.x > e.x.lowerBound { contentOffset.x = max(e.x.lowerBound, e.x.upperBound) }
    }
    private var isMoving = false, settled = CGSize.zero
    /// What is in one that is seen may need another size by now.
    func grew(_ v: UICollectionReusableView) {
        guard !isMaking, selfSizingInvalidation != .disabled, let k = v.key, shown[k] === v, let a = v.look, a.guesses.wide || a.guesses.high || plan.asksCells else { return }
        sure[k] = nil
        setNeedsLayout()
    }
    private var fetched: Set<IndexPath> = []
    /// A screen more in both ways is asked for before it is seen.
    private func prefetch() {
        guard let p = prefetchDataSource, isPrefetchingEnabled, window != nil else { return }
        let wide = contentSize.width > bounds.width, r = bounds.insetBy(dx: wide ? -bounds.width : 0, dy: wide ? 0 : -bounds.height)
        let near = Set((plan.layoutAttributesForElements(in: r) ?? []).filter { $0.representedElementCategory == .cell }.map(\.indexPath)), new = near.subtracting(fetched).filter { shown[.cell($0)] == nil }, old = fetched.subtracting(near)
        fetched = near
        if !new.isEmpty { p.collectionView(self, prefetchItemsAt: new.sorted()) }
        if !old.isEmpty { p.collectionView(self, cancelPrefetchingForItemsAt: old.sorted()) }
    }

    // MARK: Sections that scroll by themselves
    var aisles: [Int: Aisle] = [:]
    /// Where each was when it was last seen
    private var aisleAt: [Int: CGFloat] = [:]
    func aisleOffset(_ s: Int) -> CGFloat? { aisles[s]?.contentOffset.x ?? aisleAt[s] }
    /// Those that are there go by the layout as it is now.
    private func hall() { for (s, a) in aisles { if let shape = plan.aisle(s) { a.fit(shape) } } }
    private func hall(_ seen: Set<Int>) {
        for s in seen where aisles[s] == nil {
            guard let shape = plan.aisle(s) else { continue }
            let a = Aisle(self, s)
            a.layer.isMirrored = layer.isMirrored
            aisles[s] = a
            insertSubview(a, at: (backgroundView?.superview === self ? 1 : 0) + (refreshControl == nil ? 0 : 1) + subviews.filter { ($0 as? UICollectionReusableView).map { $0.key?.isPlate == true } == true }.count)
            a.fit(shape, at: aisleAt[s])
        }
        guard parting == 0 else { return }
        for (s, a) in aisles where !seen.contains(s) { aisleAt[s] = a.contentOffset.x; aisles[s] = nil; a.removeFromSuperview() }
    }

    // MARK: Asked from outside
    private func laid() { if counts == nil || !isLaid || plan.isStale || layer.needsLayout() { layoutIfNeeded() } }
    private func ready(_ l: UICollectionViewLayout) -> UICollectionViewLayout { if plan.isStale { prepare() }; return l }
    open func layoutAttributesForItem(at i: IndexPath) -> UICollectionViewLayoutAttributes? { isThere(i) ? ready(plan).layoutAttributesForItem(at: i) : nil }
    open func layoutAttributesForSupplementaryElement(ofKind k: String, at i: IndexPath) -> UICollectionViewLayoutAttributes? { ready(plan).layoutAttributesForSupplementaryView(ofKind: k, at: i) }
    /// A place on it, for what is in a section that scrolls by itself
    private func seenFrame(_ a: UICollectionViewLayoutAttributes) -> CGRect { a.aisle.flatMap { s in aisles[s].map { a.frame.offsetBy(dx: $0.frame.minX - $0.contentOffset.x, dy: 0) } } ?? a.frame }
    open func indexPathForItem(at p: CGPoint) -> IndexPath? {
        if counts != nil, let v = shown.values.filter({ $0.key?.kind == nil && !$0.isHidden && $0.bounds.contains(convert(p, to: $0)) }).max(by: { ($0.look?.zIndex ?? 0) < ($1.look?.zIndex ?? 0) }) { return v.key?.path }
        return ready(plan).layoutAttributesForElements(in: CGRect(x: p.x - 0.5, y: p.y - 0.5, width: 1, height: 1))?.last { $0.representedElementCategory == .cell && seenFrame($0).contains(p) }?.indexPath
    }
    open func indexPath(for c: UICollectionViewCell) -> IndexPath? { c.key.flatMap { k in k.kind == nil && shown[k] === c ? k.path : nil } }
    open func indexPath(forSupplementaryView v: UICollectionReusableView) -> IndexPath? { v.key.flatMap { k in k.kind != nil && shown[k] === v ? k.path : nil } }
    open func cellForItem(at i: IndexPath) -> UICollectionViewCell? { cell(i) }
    open func supplementaryView(forElementKind k: String, at i: IndexPath) -> UICollectionReusableView? { shown[Kept(kind: k, isPlate: false, path: i)] }
    open var visibleCells: [UICollectionViewCell] { laid(); return cells.filter { isSeen($0.value) }.sorted { $0.key < $1.key }.map(\.value) }
    open var indexPathsForVisibleItems: [IndexPath] { laid(); return shown.filter { $0.key.kind == nil && isSeen($0.value) }.map(\.key.path).sorted() }
    /// One that somebody writes in stays when it is scrolled away.
    private func isSeen(_ v: UIView) -> Bool { !v.holdsFocus || v.frame.intersects(bounds) }
    open func visibleSupplementaryViews(ofKind k: String) -> [UICollectionReusableView] { laid(); return shown.filter { $0.key.kind == k && !$0.key.isPlate }.sorted { $0.key.path < $1.key.path }.map(\.value) }
    open func indexPathsForVisibleSupplementaryElements(ofKind k: String) -> [IndexPath] { laid(); return shown.keys.filter { $0.kind == k && !$0.isPlate }.map(\.path).sorted() }
    open func isUncommitted() -> Bool { depth > 0 }
    open var hasUncommittedUpdates: Bool { depth > 0 || ghost?.stand != nil }

    // MARK: To an item
    private func target(_ i: IndexPath, _ p: ScrollPosition) -> CGPoint? {
        guard isThere(i), let a = ready(plan).layoutAttributesForItem(at: i) else { return nil }
        let e = adjustedContentInset, r = a.frame, y = contentOffset, s = bounds.size
        var to = y
        if p.contains(.top) { to.y = r.minY - e.top - plan.floats(i.section) } else if p.contains(.centeredVertically) { to.y = r.midY - (s.height - e.top - e.bottom) / 2 - e.top } else if p.contains(.bottom) { to.y = r.maxY - s.height + e.bottom }
        else if contentSize.height > s.height - e.top - e.bottom { to.y = r.minY - plan.floats(i.section) < y.y + e.top ? r.minY - plan.floats(i.section) - e.top : r.maxY > y.y + s.height - e.bottom ? r.maxY - s.height + e.bottom : y.y }
        if a.aisle == nil {
            if p.contains(.left) { to.x = r.minX - e.left } else if p.contains(.centeredHorizontally) { to.x = r.midX - (s.width - e.left - e.right) / 2 - e.left } else if p.contains(.right) { to.x = r.maxX - s.width + e.right }
            else if contentSize.width > s.width { to.x = r.minX < y.x + e.left ? r.minX - e.left : r.maxX > y.x + s.width - e.right ? r.maxX - s.width + e.right : y.x }
        }
        let ends = ends, k = max(1, traitCollection.displayScale)
        return CGPoint(x: (max(ends.x.lowerBound, min(ends.x.upperBound, to.x)) * k).rounded() / k, y: (max(ends.y.lowerBound, min(ends.y.upperBound, to.y)) * k).rounded() / k)
    }
    open func scrollToItem(at i: IndexPath, at p: ScrollPosition, animated: Bool) {
        laid()
        guard let goal = target(i, p) else { return }
        func across() {
            guard let a = plan.layoutAttributesForItem(at: i), let s = a.aisle, let one = aisles[s] else { return }
            let r = a.frame, w = one.bounds.width, x = one.contentOffset.x, to = p.contains(.left) ? r.minX - one.contentInset.right : p.contains(.centeredHorizontally) ? r.midX - w / 2 : p.contains(.right) ? r.maxX - w + one.contentInset.right : r.minX < x ? r.minX : r.maxX > x + w ? r.maxX - w : x, e = one.ends.x
            one.setContentOffset(CGPoint(x: max(e.lowerBound, min(e.upperBound, to)), y: one.contentOffset.y), animated: animated && window != nil)
        }
        if animated, window != nil, UIView.areAnimationsEnabled {
            across()
            guard goal != contentOffset else { return setContentOffset(contentOffset, animated: true) }
            // What is on the way turns out to be larger or smaller than thought.
            glides(to: { [weak self] in self.flatMap { c in c.isThere(i) ? p == [] ? goal : c.target(i, p) : nil } })
            return
        }
        stops()
        for _ in 0..<20 {
            guard let to = target(i, p) else { return }
            if to == contentOffset { break }
            contentOffset = to
            layoutIfNeeded()
        }
        across()
    }

    // MARK: Chosen items
    var picked: Set<IndexPath> = []
    open var allowsSelection = true, allowsSelectionDuringEditing = false
    open var allowsMultipleSelection = false { didSet { if !allowsMultipleSelection, !edits { keepOne() } } }
    open var allowsMultipleSelectionDuringEditing = false { didSet { if edits, allowsMultipleSelectionDuringEditing != oldValue { for c in cells.values { (c as? UICollectionViewListCell)?.again() } } } }
    private func keepOne() { for i in picked.sorted().dropFirst() { deselectItem(at: i, animated: false) } }
    private var many: Bool { edits ? allowsMultipleSelectionDuringEditing : allowsMultipleSelection }
    private var picks: Bool { edits ? allowsSelectionDuringEditing || allowsMultipleSelectionDuringEditing : allowsSelection || allowsMultipleSelection }
    open var indexPathsForSelectedItems: [IndexPath]? { picked.sorted() }
    open func selectItem(at i: IndexPath?, animated: Bool, scrollPosition p: ScrollPosition) {
        guard let i, isThere(i) else { for old in picked { deselectItem(at: old, animated: animated) }; return }
        if !many { for old in picked where old != i { deselectItem(at: old, animated: animated) } }
        picked.insert(i)
        cell(i)?.isSelected = true
        if p != [] { scrollToItem(at: i, at: p, animated: animated) }
    }
    open func deselectItem(at i: IndexPath, animated: Bool) { picked.remove(i); cell(i)?.isSelected = false }
    /// What is pressed and does something by itself is the only one chosen then, whatever else was.
    private func acts(_ i: IndexPath) -> Bool { (toldSays.has("collectionView:performPrimaryActionForItemAt:") || toldSays.has("collectionView:canPerformPrimaryActionForItemAt:")) && told?.collectionView(self, canPerformPrimaryActionForItemAt: i) == true }
    private func choose(_ i: IndexPath, acts: Bool = false) {
        let alone = acts || !many
        if !alone, picked.contains(i) {
            if told?.collectionView(self, shouldDeselectItemAt: i) != false { deselectItem(at: i, animated: false); told?.collectionView(self, didDeselectItemAt: i) }
            return
        }
        if told?.collectionView(self, shouldSelectItemAt: i) != false {
            if alone { for old in picked.sorted() where acts || old != i { deselectItem(at: old, animated: false); told?.collectionView(self, didDeselectItemAt: old) } }
            selectItem(at: i, animated: false, scrollPosition: [])
            if let c = cellForItem(at: i) { c.leads?.perform(c) }
            told?.collectionView(self, didSelectItemAt: i)
        }
        if acts { told?.collectionView(self, performPrimaryActionForItemAt: i) }
    }
    /// The ring of one is pressed: that one is chosen too, or not any more.
    func ring(_ c: UICollectionViewCell) { if let i = indexPath(for: c) { choose(i) } }

    // MARK: Fingers
    private var down: IndexPath?, isLit = false, waits: Timer?
    private(set) var sides: Asides?, carrier: Carrier?
    private lazy var menus = RowMenus(self)
    open var contextMenuInteraction: UIContextMenuInteraction? { hasMenu ? menus.interaction : nil }
    private var hasMenu: Bool { toldSays.has("collectionView:contextMenuConfigurationForItemsAt:point:") || toldSays.has("collectionView:contextMenuConfigurationForItemAt:point:") }
    open override func hitTest(_ p: CGPoint, with e: UIEvent?) -> UIView? {
        let v = super.hitTest(p, with: e)
        // While the buttons of a row are out, a finger elsewhere only puts them back.
        if v != nil, let a = sides?.open, v !== a { return self }
        // One beside a cell in a section that scrolls by itself is beside it here too.
        return v is Aisle ? v : v
    }
    private weak var shuts: Aside?
    private func putBack() -> Bool { guard let a = shuts else { return false }; shuts = nil; sides?.shut(a); return true }
    open override func touchesBegan(_ t: Set<UITouch>, with e: UIEvent?) {
        guard let p = t.first?.location(in: self) else { return }
        if let a = sides?.open { shuts = a; return }
        guard let i = indexPathForItem(at: p), cell(i) != nil else { return super.touchesBegan(t, with: e) }
        let t = t.first!, hasMenu = hasMenu
        guard picks || hasMenu else { return }
        down = i
        // The finger rests, as one that scrolls never comes here. Its menu is asked for a little later.
        light()
        let w = Timer(timeInterval: 0.1, repeats: false) { [weak self] _ in MainActor.assumeIsolated { guard let self else { return }; let q = t.location(in: self); if hasMenu, abs(q.x - p.x) < 10, abs(q.y - p.y) < 10 { self.menus.touched(i, at: p) } } }
        waits = w
        RunLoop.main.add(w, forMode: .common)
    }
    private func light() {
        guard let i = down, !isLit, picks else { return }
        guard told?.collectionView(self, shouldHighlightItemAt: i) != false else { down = nil; return }
        isLit = true
        cell(i)?.isHighlighted = true
        told?.collectionView(self, didHighlightItemAt: i)
    }
    private func dim() {
        waits?.invalidate(); waits = nil
        menus.left()
        guard let i = down else { return }
        down = nil
        guard isLit else { return }
        isLit = false
        cell(i)?.isHighlighted = false
        told?.collectionView(self, didUnhighlightItemAt: i)
    }
    open override func touchesEnded(_ t: Set<UITouch>, with e: UIEvent?) {
        if putBack() { return }
        guard let i = down, isLit else { let had = down != nil; dim(); if !had { super.touchesEnded(t, with: e) }; return }
        let acts = acts(i)
        dim()
        choose(i, acts: acts)
    }
    /// One that leaves the cell has nothing to do with it any more.
    open override func touchesMoved(_ t: Set<UITouch>, with e: UIEvent?) {
        guard let i = down else { return super.touchesMoved(t, with: e) }
        if isLit, let p = t.first?.location(in: self), cell(i)?.frame.contains(convert(p, to: cell(i)?.superview)) != true { dim() }
    }
    open override func touchesCancelled(_ t: Set<UITouch>, with e: UIEvent?) { _ = putBack(); dim() }

    // MARK: Editing
    private var edits = false
    open var isEditing: Bool {
        get { edits }
        set {
            guard newValue != edits else { return }
            edits = newValue
            sides?.close()
            if !many { for i in picked { deselectItem(at: i, animated: false) } }
            let moves = window != nil && UIView.areAnimationsEnabled && Motion.now != nil
            for v in shown.values { guard let c = v as? UICollectionViewCell else { continue }; if moves { c.layoutIfNeeded() }; c.edits = newValue; if moves { c.layoutIfNeeded() } }
        }
    }

    // MARK: Lists
    private func shape(_ c: UICollectionViewCell) {
        let r: CGFloat = c.row.map { $0.look.isCards && $0.role == .cell && !$0.isHeadItem && ($0.isFirst || $0.isLast) ? 26 : 0 } ?? 0
        guard c.row != nil || c.isShaped else { return }
        var m: CACornerMask = []
        if c.row?.isFirst == true { m.formUnion([.layerMinXMinYCorner, .layerMaxXMinYCorner]) }
        if c.row?.isLast == true { m.formUnion([.layerMinXMaxYCorner, .layerMaxXMaxYCorner]) }
        c.isShaped = r > 0
        UIView.performWithoutAnimation { (c.layer.cornerRadius, c.layer.maskedCorners, c.layer.masksToBounds) = (r, r > 0 ? m : [.layerMinXMinYCorner, .layerMaxXMinYCorner, .layerMinXMaxYCorner, .layerMaxXMaxYCorner], r > 0) }
    }
    func lines(of c: UICollectionViewCell) {
        guard let row = c.row, row.role == .cell, let i = c.key?.path else { return c.lines(over: nil, under: nil) }
        let w = c.bounds.width, h = c.bounds.height, next = cell(IndexPath(item: i.item + 1, section: i.section)), both = c.isMarked && next?.isMarked == true, bare = (c.isMarked || next?.isMarked == true) && !both || c.isCarried, flip = effectiveUserInterfaceLayoutDirection == .rightToLeft
        let (a, b) = row.line(i, c, over: true), (x, y) = row.line(i, c, over: false)
        func line(_ e: NSDirectionalEdgeInsets, _ y: CGFloat) -> CGRect { CGRect(x: flip ? e.trailing : e.leading, y: y, width: max(0, w - e.leading - e.trailing), height: 1) }
        c.lines(over: a && !c.isMarked ? line(b, 0) : nil, under: x && !bare ? line(y, h - 1) : nil, both ? row.look.conf.separatorConfiguration.multipleSelectionColor : row.look.conf.separatorConfiguration.color, row.look.conf.separatorConfiguration.visualEffect)
    }
    func lines(around c: UICollectionViewCell) {
        guard c.row != nil else { return }
        lines(of: c)
        if let i = c.key?.path, c.key?.kind == nil, i.item > 0, let up = cell(IndexPath(item: i.item - 1, section: i.section)) { lines(of: up) }
    }
    /// Items that have others under them, out of a source that knows which
    func isOpen(_ c: UICollectionViewCell) -> Bool { c.key.flatMap { k in k.kind == nil ? (source as? any Outlined)?.isOpen(at: k.path) : nil } ?? false }
    func toggle(_ c: UICollectionViewCell) { if let i = indexPath(for: c) { (source as? any Outlined)?.toggle(at: i) } }
    func reveal(_ c: UICollectionViewCell) { if let i = indexPath(for: c) { sides?.reveal(i) } }

    // MARK: All anew
    open func reloadData() {
        clear()
        (picked, fetched, counts, sure, isLaid, askedIndex) = ([], [], nil, [:], false, false)
        plan.moved(by: nil)
        let c = (type(of: plan).invalidationContextClass as! UICollectionViewLayoutInvalidationContext.Type).init()
        (c.invalidateEverything, c.invalidateDataSourceCounts) = (true, true)
        plan.invalidateLayout(with: c)
        setNeedsLayout()
    }
    open override func didMoveToWindow() {
        super.didMoveToWindow()
        setNeedsLayout()
    }
    /// What the rows of a list and the cells of a grid have open is theirs again when it is looked at anew.
    open func setCollectionViewLayout(_ l: UICollectionViewLayout, animated: Bool) { setCollectionViewLayout(l, animated: animated, completion: nil) }
    open func setCollectionViewLayout(_ l: UICollectionViewLayout, animated: Bool, completion done: ((Bool) -> Void)? = nil) {
        guard l !== plan else { if let done { DispatchQueue.main.async { done(true) } }; return }
        if animated, counts != nil { laid() }
        let old = plan, before = shown.mapValues { $0.look! }
        // What is in the middle is there again after it.
        let middle = middle()
        old.prepareForTransition(to: l)
        l.prepareForTransition(from: old)
        for v in shown.values { v.willTransition(from: old, to: l) }
        plan = l
        old.collectionView = nil
        l.collectionView = self
        (l.isStale, isLaid, sure, aisleAt) = (true, false, [:], [:])
        dyes()
        func ends() { old.finalizeLayoutTransition(); l.finalizeLayoutTransition(); for v in shown.values { v.didTransition(from: old, to: l) } }
        // What the old one alone had is gone.
        for k in shown.keys where k.isPlate { end(k) }
        func goal() -> CGPoint {
            prepare()
            var at = contentOffset
            if let middle, let a = l.layoutAttributesForItem(at: middle) { at = CGPoint(x: a.center.x - bounds.width / 2 - adjustedContentInset.left, y: a.center.y - bounds.height / 2 - adjustedContentInset.top) }
            let e = self.ends, to = l.targetContentOffset(forProposedContentOffset: told?.collectionView(self, targetContentOffsetForProposedContentOffset: at) ?? at)
            return CGPoint(x: max(e.x.lowerBound, min(e.x.upperBound, to.x)), y: max(e.y.lowerBound, min(e.y.upperBound, to.y)))
        }
        guard animated, counts != nil, window != nil, UIView.areAnimationsEnabled else {
            if counts != nil, window != nil { let g = goal(); if contentOffset != g { contentOffset = g } }
            setNeedsLayout()
            ends()
            if let done { DispatchQueue.main.async { done(true) } }
            return
        }
        let goal = goal()
        isMoving = true
        parting += 1
        UIView.animate(springDuration: 0.3, bounce: 0, animations: {
            if self.contentOffset != goal { self.contentOffset = goal }
            self.entering = { a in before[a.key] ?? { let b = a.copy() as! UICollectionViewLayoutAttributes; b.alpha = 0; return b }() }
            self.leaving = { k in k.kind == nil ? l.layoutAttributesForItem(at: k.path) : before[k].map { let b = $0.copy() as! UICollectionViewLayoutAttributes; b.alpha = 0; return b } }
            self.tile()
            (self.entering, self.leaving) = (nil, nil)
        }) { all in
            self.parting -= 1
            self.isMoving = false
            ends()
            self.setNeedsLayout()
            self.layoutIfNeeded()
            done?(all)
        }
    }
    /// The layout that a finger is turning into another
    var over: Over?
    /// Which item is the nearest to the middle
    func middle() -> IndexPath? {
        let mid = CGPoint(x: bounds.midX, y: bounds.midY)
        func far(_ a: UICollectionViewLayoutAttributes) -> CGFloat { hypot(a.center.x - mid.x, a.center.y - mid.y) }
        return shown.values.compactMap(\.look).filter { $0.representedElementCategory == .cell }.min { a, b in let (x, y) = (far(a), far(b)); return abs(x - y) > 0.01 ? x < y : a.indexPath < b.indexPath }?.indexPath
    }
    /// Where the page is when that item is in the middle, as far as it goes
    func place(of i: IndexPath?, in l: UICollectionViewLayout) -> CGPoint {
        var at = contentOffset
        let e = adjustedContentInset, size = l.collectionViewContentSize
        if let i, let a = l.layoutAttributesForItem(at: i) { at = CGPoint(x: a.center.x - bounds.width / 2 - e.left, y: a.center.y - bounds.height / 2 - e.top) }
        return CGPoint(x: max(-e.left, min(size.width + e.right - bounds.width, at.x)), y: max(-e.top, min(size.height + e.bottom - bounds.height, at.y)))
    }
    /// Asks the layout and who is told where the page is to be.
    func wanted(_ at: CGPoint, _ l: UICollectionViewLayout) -> CGPoint { l.targetContentOffset(forProposedContentOffset: told?.collectionView(self, targetContentOffsetForProposedContentOffset: at) ?? at) }
    /// Another layout has the say from here on. What only the old one had is gone.
    func swaps(to l: UICollectionViewLayout) {
        plan = l
        l.collectionView = self
        (isLaid, sure, aisleAt) = (false, [:], [:])
        dyes()
        for k in shown.keys where k.isPlate { end(k) }
    }

    // MARK: Changes
    var batch: Changes?, depth = 0
    /// What a layout can ask about a change that is under way
    struct Passing { let way: Passage, olds: [Kept: UICollectionViewLayoutAttributes], fresh: Set<IndexPath> }
    private(set) var passing: Passing?
    open func performBatchUpdates(@_noescape _ updates: (() -> Void)?, completion: ((Bool) -> Void)? = nil) {
        known()
        depth += 1
        updates?()
        depth -= 1
        guard depth == 0 else { if let completion { DispatchQueue.main.async { completion(true) } }; return }
        let c = batch ?? Changes()
        batch = nil
        change(c, completion)
    }
    private func add(_ body: (inout Changes) -> Void) {
        var c = batch ?? Changes()
        body(&c)
        if depth > 0 { batch = c } else { change(c, nil) }
    }
    open func insertItems(at i: [IndexPath]) { add { $0.new += i.map { ($0, .automatic) } } }
    open func deleteItems(at i: [IndexPath]) { add { $0.gone += i.map { ($0, .automatic) } } }
    open func reloadItems(at i: [IndexPath]) { add { $0.fresh += i.map { ($0, .automatic) } } }
    open func reconfigureItems(at i: [IndexPath]) { add { $0.again += i } }
    open func moveItem(at i: IndexPath, to: IndexPath) { add { $0.moved.append((i, to)) } }
    open func insertSections(_ s: IndexSet) { add { $0.newParts += s.map { ($0, .automatic) } } }
    open func deleteSections(_ s: IndexSet) { add { $0.goneParts += s.map { ($0, .automatic) } } }
    open func reloadSections(_ s: IndexSet) { add { $0.freshParts += s.map { ($0, .automatic) } } }
    open func moveSection(_ s: Int, toSection to: Int) { add { $0.movedParts.append((s, to)) } }

    private func renew(_ c: UICollectionViewCell, _ i: IndexPath) {
        renewed = c
        defer { renewed = nil }
        isMaking = true
        var same: UICollectionViewCell?
        UIView.performWithoutAnimation { same = self.source?.collectionView(self, cellForItemAt: i) }
        isMaking = false
        if same !== c { fatalError("a reconfigured item has to be the cell that it was: \(i)") }
        sure[.cell(i)] = nil
    }
    /// `virtual`: a finger carries an item over others, and the source isn't told yet.
    private func change(_ c: Changes, virtual: Bool = false, _ done: ((Bool) -> Void)?) { if isLanding, UIView.areAnimationsEnabled { UIView.performWithoutAnimation { changes(c, virtual: virtual, done) } } else { changes(c, virtual: virtual, done) } }
    private func changes(_ c: Changes, virtual: Bool, _ done: ((Bool) -> Void)?) {
        // One that nobody has looked at yet has nothing to change.
        guard let was = counts, source != nil, isLaid else { counts = nil; plan.moved(by: nil); plan.invalidateLayout(); setNeedsLayout(); if let done { DispatchQueue.main.async { done(true) } }; return }
        let way = Passage(c), freshParts = Set(c.freshParts.map(\.at)), fresh = Set(c.fresh.map(\.at))
        var now: [Int] = []
        if virtual { now = was; for m in c.moved { now[m.from.section] -= 1; now[m.to.section] += 1 }; for x in c.new { now[x.at.section] += 1 }; for x in c.gone { now[x.at.section] -= 1 } } else {
            let n = max(0, source!.numberOfSections(in: self))
            guard n == was.count - c.goneParts.count + c.newParts.count else {
                fatalError("Invalid update: invalid number of sections. The number of sections contained in the collection view after the update (\(n)) must be equal to the number of sections contained in the collection view before the update (\(was.count)), plus or minus the number of sections inserted or deleted (\(c.newParts.count) inserted, \(c.goneParts.count) deleted).")
            }
            for s in 0..<n {
                let count = max(0, source!.collectionView(self, numberOfItemsInSection: s))
                if let o = way.parts.from(s), !freshParts.contains(o) {
                    let k = way.counts[o] ?? (0, 0, 0, 0)
                    guard count == was[o] + k.new - k.gone + k.into - k.out else {
                        fatalError("Invalid update: invalid number of items in section \(s). The number of items contained in an existing section after the update (\(count)) must be equal to the number of items contained in that section before the update (\(was[o])), plus or minus the number of items inserted or deleted from that section (\(k.new) inserted, \(k.gone) deleted) and plus or minus the number of items moved into or out of that section (\(k.into) moved in, \(k.out) moved out).")
                    }
                }
                now.append(count)
            }
        }
        sides?.settle()
        // Where all was that could be seen on the way
        var olds: [Kept: UICollectionViewLayoutAttributes] = [:]
        if !plan.isStale { for a in plan.layoutAttributesForElements(in: bounds.insetBy(dx: 0, dy: -bounds.height)) ?? [] { olds[a.key] = a } }
        for (k, v) in shown { if let a = v.look { olds[k] = a } }
        func to(_ k: Kept) -> Kept? {
            guard k.path.count == 2 else { return k }
            if freshParts.contains(k.path.section) { return nil }
            if k.kind == nil { return fresh.contains(k.path) ? nil : way.to(k.path).map { .cell($0) } }
            return way.goneParts.contains(k.path.section) ? nil : way.parts.to(k.path.section).map { Kept(kind: k.kind, isPlate: k.isPlate, path: IndexPath(item: k.path.item, section: $0)) }
        }
        var stay: [Kept: UICollectionReusableView] = [:], gone: [(Kept, UICollectionReusableView)] = [], sizes: [Kept: CGSize] = [:]
        for (k, v) in shown { if !(c.isEmpty && !virtual), sides?.aside(of: v) != nil { sides?.drop(v) }; if let t = to(k) { stay[t] = v; v.key = t } else { gone.append((k, v)) } }
        for (k, s) in sure { if let t = to(k) { sizes[t] = s } }
        (counts, shown, sure) = (now, stay, c.isEmpty ? [:] : sizes)
        picked = Set(picked.compactMap { i in fresh.contains(i) || freshParts.contains(i.section) ? nil : way.to(i) })
        aisleAt = Dictionary(aisleAt.compactMap { s, x in way.parts.to(s).map { ($0, x) } }, uniquingKeysWith: { a, _ in a })
        var halls: [Int: Aisle] = [:]
        for (s, a) in aisles { if !way.goneParts.contains(s), let t = way.parts.to(s) { halls[t] = a; a.section = t } else { a.removeFromSuperview() } }
        aisles = halls
        plan.moved(by: way)
        let x = (type(of: plan).invalidationContextClass as! UICollectionViewLayoutInvalidationContext.Type).init()
        (x.invalidateDataSourceCounts, x.invalidateEverything) = (true, c.isEmpty)
        plan.invalidateLayout(with: x)
        for i in c.again { if let t = way.to(i), let v = stay[.cell(t)] as? UICollectionViewCell { renew(v, t) } }
        for v in stay.values { if let c = v as? UICollectionViewListCell, c.row != nil { c.opens(animated: window != nil && UIView.areAnimationsEnabled) } }
        let moves = window != nil && UIView.areAnimationsEnabled
        passing = Passing(way: way, olds: olds, fresh: fresh.union(was.indices.filter(freshParts.contains).flatMap { s in (0..<was[s]).map { IndexPath(item: $0, section: s) } }))
        prepare()
        plan.prepare(forCollectionViewUpdates: items(c))
        func over() { passing = nil; plan.finalizeCollectionViewUpdates() }
        guard moves else {
            over()
            for g in gone { self.gone(g.1, g.0) }
            tile()
            setNeedsLayout()
            if let done { DispatchQueue.main.async { done(true) } }
            return
        }
        for (_, v) in gone { v.superview?.insertSubview(v, at: backgroundView?.superview === self ? 1 : 0) }
        parting += 1
        UIView.animate(springDuration: 0.3, bounce: 0, animations: {
            self.entering = { a in self.start(a) }
            self.leaving = { k in k.kind == nil ? self.plan.layoutAttributesForItem(at: k.path) : k.isPlate ? self.plan.layoutAttributesForDecorationView(ofKind: k.kind!, at: k.path) : self.plan.layoutAttributesForSupplementaryView(ofKind: k.kind!, at: k.path) }
            self.tile()
            (self.entering, self.leaving) = (nil, nil)
            for (k, v) in gone {
                let p = self.plan, a = k.kind == nil ? p.finalLayoutAttributesForDisappearingItem(at: k.path) : k.isPlate ? p.finalLayoutAttributesForDisappearingDecorationElement(ofKind: k.kind!, at: k.path) : p.finalLayoutAttributesForDisappearingSupplementaryElement(ofKind: k.kind!, at: k.path)
                if let a { self.put(v, a) } else { v.alpha = 0 }
            }
            over()
        }) { all in
            self.parting -= 1
            for g in gone { self.gone(g.1, g.0) }
            self.setNeedsLayout()
            self.layoutIfNeeded()
            done?(all)
        }
    }
    /// Where something begins that is seen after a change
    private func start(_ a: UICollectionViewLayoutAttributes) -> UICollectionViewLayoutAttributes? {
        switch a.representedElementCategory {
        case .cell: plan.initialLayoutAttributesForAppearingItem(at: a.indexPath)
        case .supplementaryView: plan.initialLayoutAttributesForAppearingSupplementaryElement(ofKind: a.representedElementKind!, at: a.indexPath)
        case .decorationView: plan.initialLayoutAttributesForAppearingDecorationElement(ofKind: a.representedElementKind!, at: a.indexPath)
        }
    }
    private func items(_ c: Changes) -> [UICollectionViewUpdateItem] {
        func whole(_ s: Int) -> IndexPath { IndexPath(item: NSNotFound, section: s) }
        var all: [UICollectionViewUpdateItem] = c.goneParts.map { .init(.delete, whole($0.at), nil) }
        all += c.newParts.map { .init(.insert, nil, whole($0.at)) }
        all += c.freshParts.map { .init(.reload, whole($0.at), whole($0.at)) }
        all += c.movedParts.map { .init(.move, whole($0.from), whole($0.to)) }
        all += c.gone.map { .init(.delete, $0.at, nil) }
        all += c.new.map { .init(.insert, nil, $0.at) }
        all += c.fresh.map { .init(.reload, $0.at, $0.at) }
        all += c.moved.map { .init(.move, $0.from, $0.to) }
        return all
    }

    // MARK: An item that is carried
    /// Where it was, and the place that is kept for it
    private(set) var carried: (from: IndexPath, now: IndexPath)?
    private var lifted: Kept? { carried.map { .cell($0.now) } }
    /// What the source calls an item that others moved aside for the carried one
    private func real(_ i: IndexPath) -> IndexPath {
        if let g = ghost { return i.section == g.at.section && i.item > g.at.item ? IndexPath(item: i.item - 1, section: i.section) : i }
        guard let c = carried, c.from != c.now else { return i }
        if i == c.now { return c.from }
        var x = Changes()
        x.moved = [(c.from, c.now)]
        return Passage(x).from(i) ?? i
    }
    /// A place that is kept for something that isn't of this collection yet, and the cell that stands there if there is one
    private(set) var ghost: (at: IndexPath, stand: Standing?)?
    private(set) var isLanding = false
    private func made(for i: IndexPath) -> UICollectionViewCell {
        guard let s = ghost?.stand else { let c = UICollectionViewCell(frame: .zero); c.collection = self; return c }
        let c = dequeueReusableCell(withReuseIdentifier: s.id, for: i)
        s.dress(c)
        return c
    }
    private func haunt(_ to: IndexPath?, _ s: Standing?) {
        var x = Changes()
        switch (ghost?.at, to) {
        case (nil, nil): return
        case (nil, let to?): x.new = [(to, .automatic)]
        case (let at?, nil): x.gone = [(at, .automatic)]
        case (let at?, let to?): if at == to { return }; x.moved = [(at, to)]
        }
        ghost = to.map { ($0, s) }
        change(x, virtual: true, nil)
    }
    /// All are again where the source has them, for an app to say what is another.
    private func evens() {
        if ghost != nil { haunt(nil, nil) }
        if let c = carried { let v = cell(c.now); part(to: c.from); carried = nil; v?.look = nil; v?.isCarried = false; tile() }
    }
    func part(to: IndexPath) {
        guard let c = carried, c.now != to else { return }
        var x = Changes()
        x.moved = [(c.now, to)]
        carried = (c.from, to)
        change(x, virtual: true, nil)
    }
    func canMove(_ i: IndexPath) -> Bool { isThere(i) && (sourceSays.has("collectionView:moveItemAt:to:") && source?.collectionView(self, canMoveItemAt: i) == true) }
    func goal(_ from: IndexPath, _ now: IndexPath, _ to: IndexPath) -> IndexPath { told?.collectionView(self, targetIndexPathForMoveOfItemFromOriginalIndexPath: from, atCurrentIndexPath: now, toProposedIndexPath: to) ?? to }
    open func beginInteractiveMovementForItem(at i: IndexPath) -> Bool {
        guard carried == nil, canMove(i) else { return false }
        return take(i)
    }
    private func take(_ i: IndexPath) -> Bool {
        guard let c = cell(i) else { return false }
        carried = (i, i)
        c.superview?.bringSubviewToFront(c)
        c.height = .max
        c.isCarried = true
        return true
    }
    open func updateInteractiveMovementTargetPosition(_ p: CGPoint) {
        guard let c = carried, let v = cell(c.now) else { return }
        let a = plan.layoutAttributesForInteractivelyMovingItem(at: c.now, withTargetPosition: p)
        v.center = a.center
        if !CATransform3DEqualToTransform(v.transform3D, a.transform3D) { v.transform3D = a.transform3D }
        if v.alpha != a.alpha { v.alpha = a.alpha }
        part(to: goal(c.from, c.now, plan.targetIndexPath(forInteractivelyMovingItem: c.now, withPosition: p)))
    }
    func lets(go stays: Bool) {
        guard let c = carried else { return }
        if !stays { part(to: c.from) }
        let v = cell(carried!.now)
        carried = nil
        if stays, c.now != c.from { source?.collectionView(self, moveItemAt: c.from, to: c.now) }
        v?.look = nil
        UIView.animate(springDuration: 0.3, bounce: 0, animations: { self.tile() }) { _ in v?.isCarried = false }
    }
    open func endInteractiveMovement() { lets(go: true) }
    open func cancelInteractiveMovement() { lets(go: false) }

    // MARK: Who asks
    override open var part: AskedPart? {
        func order(_ a: Kept, _ b: Kept) -> Bool { a.path.section != b.path.section ? a.path.section < b.path.section : rank(a) != rank(b) ? rank(a) < rank(b) : a.path < b.path }
        func rank(_ k: Kept) -> Int { k.isPlate ? -1 : k.kind == nil ? 1 : k.kind == Self.elementKindSectionFooter ? 2 : 0 }
        var all: [NSObject] = index?.superview == nil ? [] : [index!], parts: Set<Int> = [], ways: Set<ObjectIdentifier> = []
        func plate(_ i: Int) { if parts.insert(i).inserted, let r = (plan as? UICollectionViewCompositionalLayout)?.plate(i) { all.append(AskedPiece(self, .other, r, in: [])) } }
        let keys = shown.keys.filter { !$0.isPlate }.sorted(by: order)
        keys.first.map { plate($0.path.section) }
        // What blurs at the top of the screen, and at the bottom.
        if !Asked.isDeep, adjustedContentInset.top > 0 { all += [AskedPiece(self, .other, bounds, in: [AskedPiece(self, .other, CGRect(x: 0, y: bounds.minY, width: bounds.width, height: adjustedContentInset.top + 40), in: [])]), AskedPiece(self, .other, bounds, in: [])] }
        for k in keys {
            plate(k.path.section)
            let v = shown[k]!
            if let a = v.superview as? Aisle { if ways.insert(ObjectIdentifier(a)).inserted { all.append(a) }; continue }
            all.append(v)
            // The line over it
            if k.kind == nil, k.path.item > 0, let up = cell(IndexPath(item: k.path.item - 1, section: k.path.section)), let l = up.rowLine, !up.isSwiped { all.append(AskedPiece(self, .other, convert(l.frame, from: up), in: [])) }
            if let c = v as? UICollectionViewCell, let a = sides?.aside(of: c), let more = a.tree(in: self) { all.append(more) }
        }
        let p = AskedPart(.collectionView, all)
        return p
    }
}
extension UICollectionView: Laden, DropPlaces {
    func cargo(_ s: Dragging, at i: IndexPath) -> [UIDragItem] { dragDelegate?.collectionView(self, itemsForBeginning: s, at: i) ?? [] }
    func cargoLook(_ i: IndexPath, dropped: Bool) -> UIPreviewParameters? { dropped ? dropDelegate?.collectionView(self, dropPreviewParametersForItemAt: i) : dragDelegate?.collectionView(self, dragPreviewParametersForItemAt: i) }
    func cargoTold(_ s: Dragging, begins: Bool) {
        guard let d = dragDelegate else { return }
        if !begins { return d.collectionView(self, dragSessionDidEnd: s) }
        s.isRestrictedToDraggingApplication = d.collectionView(self, dragSessionIsRestrictedToDraggingApplication: s)
        s.allowsMoveOperation = d.collectionView(self, dragSessionAllowsMoveOperation: s)
        d.collectionView(self, dragSessionWillBegin: s)
    }
    func cargoState(_ i: IndexPath, _ on: Int) { guard let c = cellForItem(at: i) else { return }; c.drags = on == 0 ? .none : on == 1 ? .lifting : .dragging; c.dragStateDidChange(.init(rawValue: on)!) }
    func aims(_ i: IndexPath?, _ on: Bool) { for v in shown.values { if let c = v as? UICollectionViewCell { c.aimed = !on ? .none : c.key?.path == i && i != nil ? .targeted : .notTargeted } } }
    var rowMenus: RowMenus { menus }
    func cargoMoves(_ i: IndexPath) -> Bool { canMove(i) }
    var isDock: Bool { dropDelegate != nil }
    var sorts: Bool { false }
    func dropPlaces(at p: CGPoint) -> [any DropPlace] { dropDelegate != nil || dock.from != nil ? [dock] : [] }
    func dockMay(_ s: Dragging) -> Bool { dropDelegate?.collectionView(self, canHandle: s) == true }
    func dockTold(_ s: Dragging, _ e: Dock.Event) {
        switch e {
        case .enters: dropDelegate?.collectionView(self, dropSessionDidEnter: s)
        case .exits: dropDelegate?.collectionView(self, dropSessionDidExit: s)
        case .ends: dropDelegate?.collectionView(self, dropSessionDidEnd: s)
        }
    }
    func dockSays(_ s: Dragging, _ i: IndexPath?) -> (proposal: UIDropProposal, intent: Int) { let p = dropDelegate!.collectionView(self, dropSessionDidUpdate: s, withDestinationIndexPath: i); return (p, p.intent.rawValue) }
    /// What an app says while something is let go is seen at once, as all have made room already; what it doesn't say goes back.
    private func lands(_ f: () -> Void) {
        isLanding = true
        evens()
        f()
        isLanding = false
        UIView.animate(springDuration: 0.3, bounce: 0) { self.tile() }
    }
    func dockGets(_ d: Dragging, _ to: IndexPath?, _ from: IndexPath?, _ p: UIDropProposal) { lands { dropDelegate?.collectionView(self, performDropWith: GridLanding(d, to, from, p, self)) } }
    /// The item that is nearest: it goes before that, or after the last one of its section.
    func place(for p: CGPoint) -> IndexPath? {
        let all = (collectionViewLayout.layoutAttributesForElements(in: bounds) ?? []).filter { $0.representedElementCategory == .cell }
        func far(_ r: CGRect) -> CGFloat { let x = max(r.minX - p.x, 0, p.x - r.maxX), y = max(r.minY - p.y, 0, p.y - r.maxY); return x * x + y * y }
        guard let best = all.min(by: { far($0.frame) < far($1.frame) }) else { return (counts?.isEmpty ?? true) ? nil : IndexPath(item: 0, section: 0) }
        let i = best.indexPath, n = counts![i.section] - (ghost?.at.section == i.section ? 1 : 0)
        return i.item == n - 1 && ghost?.at != i && far(best.frame) > 0 && (p.y > best.frame.maxY || p.x > best.frame.maxX) ? IndexPath(item: n, section: i.section) : i
    }
    func opens(_ i: IndexPath?) { haunt(i, nil) }
    func closes() { lets(go: false) }
    func frame(at i: IndexPath) -> CGRect? { collectionViewLayout.layoutAttributesForItem(at: i)?.frame }
    func stands(_ h: Standing) { haunt(h.at, h) }
    func standsNoMore(_ h: Standing, _ then: ((IndexPath) -> Void)?) -> Bool {
        guard ghost?.stand === h else { return false }
        lands { if let then { then(h.at); insertItems(at: [h.at]) } }
        return true
    }
    public var hasActiveDrag: Bool { dock.from != nil }
    public var hasActiveDrop: Bool { dock.isOver || ghost != nil }
}
/// A layout that wants to hear what is seen, each time.
@MainActor protocol Watched { func watched(_ all: [UICollectionViewLayoutAttributes]) }
/// A source whose items have others under them.
@MainActor protocol Outlined { func isOpen(at i: IndexPath) -> Bool; func toggle(at i: IndexPath) }

/// A section that is scrolled by itself. Its content has the places of the collection, as Apple's has.
final class Aisle: UIScrollView {
    override var part: AskedPart? { AskedPart(.scrollView, subviews.compactMap { $0 as? UICollectionReusableView }.sorted { $0.frame.minX < $1.frame.minX }) }
    private unowned let collection: UICollectionView
    var section: Int
    private(set) var shape: AisleShape?
    init(_ c: UICollectionView, _ s: Int) {
        (collection, section) = (c, s)
        super.init(frame: .zero)
        (contentInsetAdjustmentBehavior, showsHorizontalScrollIndicator, showsVerticalScrollIndicator, clipsToBounds, scrollsToTop) = (.never, false, false, false, false)
        isOpaque = false
    }
    required init?(coder: NSCoder) { nil }
    func fit(_ s: AisleShape, at x: CGFloat? = nil) {
        let isNew = shape == nil
        shape = s
        if frame != s.frame { frame = s.frame }
        if contentSize != s.size { contentSize = s.size }
        let i = UIEdgeInsets(top: -s.frame.minY, left: s.insets.left, bottom: s.frame.minY, right: s.insets.right)
        if contentInset != i { contentInset = i }
        isPagingEnabled = ![.continuous, .continuousGroupLeadingBoundary].contains(s.behavior)
        let rate: DecelerationRate = s.bounce.decelerationRate == .fast ? .fast : .normal
        if decelerationRate != rate { decelerationRate = rate }
        (alwaysBounceHorizontal, bounces) = (s.bounce.bounce == .always, s.bounce.bounce != .never)
        let at = CGPoint(x: isNew ? x ?? s.first : contentOffset.x, y: s.frame.minY)
        if contentOffset != at { contentOffset = at }
    }
    override var contentOffset: CGPoint { didSet { if contentOffset.x != oldValue.x { collection.setNeedsLayout() } } }
    override func landing(_ to: CGPoint, from: CGPoint, _ v: CGPoint) -> CGPoint { CGPoint(x: shape.map { $0.lands(to.x, from: from.x, v.x, collection, ends.x) } ?? to.x, y: to.y) }
    /// A finger on one of its cells, or beside them, is the collection's.
    override func touchesBegan(_ t: Set<UITouch>, with e: UIEvent?) { collection.touchesBegan(t, with: e) }
    override func touchesMoved(_ t: Set<UITouch>, with e: UIEvent?) { collection.touchesMoved(t, with: e) }
    override func touchesEnded(_ t: Set<UITouch>, with e: UIEvent?) { collection.touchesEnded(t, with: e) }
    override func touchesCancelled(_ t: Set<UITouch>, with e: UIEvent?) { collection.touchesCancelled(t, with: e) }
    /// It is seen beyond its edges, and can be held there.
    override func point(inside p: CGPoint, with e: UIEvent?) -> Bool { let r = convert(collection.bounds, from: collection); return p.y >= bounds.minY && p.y < bounds.maxY && p.x >= r.minX && p.x < r.maxX }
}

extension UICollectionView: Menued {
    func rowPath(at p: CGPoint) -> IndexPath? { indexPathForItem(at: p) }
    func rowFace(_ i: IndexPath) -> (any Face)? { cellForItem(at: i) }
    func rowPath(of v: UIView) -> IndexPath? { (v as? UICollectionViewCell).flatMap { indexPath(for: $0) } }
    var rowsAreEdited: Bool { isEditing }
    func rowActions(_ i: IndexPath, leading: Bool) -> UISwipeActionsConfiguration? {
        guard let c = cellForItem(at: i)?.row, c.role == .cell else { return nil }
        if let own = leading ? c.look.conf.leadingSwipeActionsConfigurationProvider?(i) : c.look.conf.trailingSwipeActionsConfigurationProvider?(i) { return own }
        // The sign that takes a row away has a button like that of a table.
        guard !leading, isEditing, let cell = cellForItem(at: i) as? UICollectionViewListCell, cell.accessories.contains(where: { $0.accessoryType == .delete }) else { return nil }
        return nil
    }
    func rowSwipes(_ i: IndexPath, began: Bool) { if let c = cellForItem(at: i) { lines(around: c) } }
    func rowMenu(_ i: IndexPath, at p: CGPoint) -> UIContextMenuConfiguration? { delegate?.collectionView(self, contextMenuConfigurationForItemsAt: rowsChosen(with: i), point: p) ?? delegate?.collectionView(self, contextMenuConfigurationForItemAt: i, point: p) }
    /// All that are chosen, if it is one of them
    func rowsChosen(with i: IndexPath) -> [IndexPath] { let all = indexPathsForSelectedItems ?? []; return all.count > 1 && all.contains(i) ? all : [i] }
    func rowsLetGo() { touchesCancelled([], with: nil) }
    func rowPreview(_ i: IndexPath, _ c: UIContextMenuConfiguration) -> UITargetedPreview? { delegate?.collectionView(self, contextMenuConfiguration: c, highlightPreviewForItemAt: i) ?? delegate?.collectionView(self, previewForHighlightingContextMenuWithConfiguration: c) }
    func rowLeaves(_ i: IndexPath, _ c: UIContextMenuConfiguration) -> UITargetedPreview? { delegate?.collectionView(self, contextMenuConfiguration: c, dismissalPreviewForItemAt: i) ?? delegate?.collectionView(self, previewForDismissingContextMenuWithConfiguration: c) }
    func rowMenu(_ c: UIContextMenuConfiguration, tapped a: MenuMoves) { delegate?.collectionView(self, willPerformPreviewActionForMenuWith: c, animator: a) }
    func rowMenu(_ c: UIContextMenuConfiguration, comes: Bool, _ a: MenuMoves) { if comes { delegate?.collectionView(self, willDisplayContextMenu: c, animator: a) } else { delegate?.collectionView(self, willEndContextMenuInteraction: c, animator: a) } }
    func rowMoves(_ i: IndexPath, at p: CGPoint) -> Bool { guard sides?.open == nil, let c = cellForItem(at: i) as? UICollectionViewListCell, c.handlePlace?.contains(convert(p, to: c)) == true else { return false }; return canMove(i) }
    func rowFinds(_ from: IndexPath, over p: CGPoint, now: IndexPath) -> IndexPath {
        if (cellForItem(at: carried?.now ?? from) as? UICollectionViewListCell)?.row == nil { return plan.targetIndexPath(forInteractivelyMovingItem: now, withPosition: p) }
        // The place whose middle is nearest
        let all = (collectionViewLayout.layoutAttributesForElements(in: bounds) ?? []).filter { $0.representedElementCategory == .cell }
        guard let best = all.min(by: { abs($0.center.y - p.y) < abs($1.center.y - p.y) })?.indexPath else { return now }
        return best
    }
    func rowAsks(_ from: IndexPath, _ best: IndexPath, now: IndexPath) -> IndexPath { goal(from, now, best) }
    func rowsPart(_ from: IndexPath, to: IndexPath) {
        if carried == nil { guard take(from) else { return } }
        part(to: to)
    }
    func rowDrops(_ from: IndexPath, to: IndexPath?) { if carried != nil { lets(go: to != nil) } else { cellForItem(at: from)?.look = nil; UIView.animate(springDuration: 0.3, bounce: 0) { self.tile() } } }
}

// MARK: Its controller

final class UICollectionViewControllerWrapperView: UIView {}
@MainActor @preconcurrency open class UICollectionViewController: UIViewController, UICollectionViewDelegate, UICollectionViewDataSource {
    private var first: UICollectionViewLayout?
    public init(collectionViewLayout l: UICollectionViewLayout) { first = l; super.init(nibName: nil, bundle: nil) }
    public override init(nibName n: String?, bundle b: Bundle?) { super.init(nibName: n, bundle: b) }
    public required init?(coder: NSCoder) { super.init(coder: coder); coder.nib?.read(self) }
    private var own: UICollectionView?
    open var collectionView: UICollectionView! { get { _ = view; return own } set { if newValue !== own { own?.removeFromSuperview() }; own = newValue; if let newValue, newValue.superview == nil { ground(newValue) } } }
    open var collectionViewLayout: UICollectionViewLayout { own?.collectionViewLayout ?? first! }
    open var clearsSelectionOnViewWillAppear = true
    open var installsStandardGestureForInteractiveMovement = true { didSet { hold?.isEnabled = installsStandardGestureForInteractiveMovement } }
    open var useLayoutToLayoutNavigationTransitions = false { didSet { if useLayoutToLayoutNavigationTransitions { unready("a push from one layout to another") as Void } } }
    private var hold: UILongPressGestureRecognizer?
    open override func loadView() {
        if boards() { if let c = viewIfLoaded as? UICollectionView { own = c; ground(c) }; return }
        guard let first else { fatalError("UICollectionView must be initialized with a non-nil layout parameter") }
        let c = UICollectionView(frame: UIScreen.main.bounds, collectionViewLayout: first).follows()
        (c.dataSource, c.delegate) = (self, self)
        own = c
        ground(c)
    }
    /// Its view has the collection in it, so that what an app adds to the view stays where it is while the collection scrolls.
    private func ground(_ c: UICollectionView) {
        let g = viewIfLoaded as? UICollectionViewControllerWrapperView ?? UICollectionViewControllerWrapperView(frame: c.frame)
        g.autoresizingMask = c.autoresizingMask
        if viewIfLoaded !== g { view = g }
        (c.frame, c.autoresizingMask, c.preservesSuperviewLayoutMargins) = (g.bounds, [.flexibleWidth, .flexibleHeight], true)
        g.insertSubview(c, at: 0)
    }
    open override func viewDidLoad() {
        super.viewDidLoad()
        guard let c = own, responds(to: Selector("collectionView:moveItemAt:to:")) else { return }
        // A cell that a finger rests on goes with it.
        let g = UILongPressGestureRecognizer(target: nil, action: nil)
        g.ear = { [weak c, weak g] in
            guard let c, let g else { return }
            let p = g.location(in: c)
            switch g.state {
            case .began: if let i = c.indexPathForItem(at: p) { _ = c.beginInteractiveMovementForItem(at: i) }
            case .changed: c.updateInteractiveMovementTargetPosition(p)
            case .ended: c.endInteractiveMovement()
            default: c.cancelInteractiveMovement()
            }
        }
        g.isEnabled = installsStandardGestureForInteractiveMovement
        c.addGestureRecognizer(g)
        hold = g
    }
    open override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        if clearsSelectionOnViewWillAppear, let c = own { for i in c.indexPathsForSelectedItems ?? [] { c.deselectItem(at: i, animated: animated) } }
    }
    open override func viewDidAppear(_ animated: Bool) { super.viewDidAppear(animated); own?.flashScrollIndicators() }
    open override func setEditing(_ e: Bool, animated: Bool) { super.setEditing(e, animated: animated); own?.isEditing = e }
    open func numberOfSections(in collectionView: UICollectionView) -> Int { 1 }
    open func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int { 0 }
    open func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell { fatalError("a collection controller that has items says what is in them") }
}
