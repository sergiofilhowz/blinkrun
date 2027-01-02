// What a collection shows, said as a whole by names, and the items of a section that have others under them.

/// The items of one section, some under others: those under one that is closed are there and aren't seen.
@preconcurrency public struct NSDiffableDataSourceSectionSnapshot<ItemIdentifierType: Hashable>: @unchecked Sendable {
    public typealias Item = ItemIdentifierType
    public private(set) var rootItems: [Item] = []
    private var kids: [Item: [Item]] = [:], ups: [Item: Item] = [:], open: Set<Item> = [], all: Set<Item> = []
    public init() {}
    public init(_ other: Self) { self = other }
    private func walk(_ i: [Item], _ seen: Bool, _ out: inout [Item]) { for one in i { out.append(one); if let k = kids[one], !seen || open.contains(one) { walk(k, seen, &out) } } }
    /// Each before those under it
    public var items: [Item] { var out: [Item] = []; walk(rootItems, false, &out); return out }
    public var visibleItems: [Item] { var out: [Item] = []; walk(rootItems, true, &out); return out }
    public var expandedItems: [Item] { items.filter(open.contains) }
    public func contains(_ i: Item) -> Bool { all.contains(i) }
    public func isExpanded(_ i: Item) -> Bool { open.contains(i) }
    public func isVisible(_ i: Item) -> Bool { guard contains(i) else { return false }; var at = i; while let u = ups[at] { if !open.contains(u) { return false }; at = u }; return true }
    public func parent(of i: Item) -> Item? { ups[i] }
    public func level(of i: Item) -> Int { var n = 0, at = i; while let u = ups[at] { n += 1; at = u }; return n }
    public func index(of i: Item) -> Int? { items.firstIndex(of: i) }
    private func know(_ i: Item) { if !contains(i) { fatalError("Invalid parameter not satisfying: there is no item \(i) in the section snapshot") } }
    private mutating func new(_ i: [Item], _ up: Item?) {
        if Set(i).count != i.count || i.contains(where: all.contains) { fatalError("Fatal: supplied item identifiers are not unique.") }
        for one in i { all.insert(one); ups[one] = up }
    }
    private mutating func put(_ i: [Item], _ up: Item?, at n: Int?) { if let up { var k = kids[up] ?? []; k.insert(contentsOf: i, at: n ?? k.count); kids[up] = k } else { rootItems.insert(contentsOf: i, at: n ?? rootItems.count) } }
    public mutating func append(_ i: [Item], to up: Item? = nil) { if let up { know(up) }; new(i, up); put(i, up, at: nil) }
    private mutating func insert(_ i: [Item], by b: Item, _ off: Int) { know(b); let up = ups[b], at = (up.map { kids[$0]! } ?? rootItems).firstIndex(of: b)! + off; new(i, up); put(i, up, at: at) }
    public mutating func insert(_ i: [Item], before b: Item) { insert(i, by: b, 0) }
    public mutating func insert(_ i: [Item], after b: Item) { insert(i, by: b, 1) }
    private mutating func take(_ s: Self, _ up: Item?) { for (k, v) in s.kids { kids[k] = v }; for (k, v) in s.ups { ups[k] = v }; for r in s.rootItems { ups[r] = up }; open.formUnion(s.open); all.formUnion(s.all) }
    private mutating func insert(_ s: Self, by b: Item, _ off: Int) { know(b); let up = ups[b], at = (up.map { kids[$0]! } ?? rootItems).firstIndex(of: b)! + off; take(s, up); put(s.rootItems, up, at: at) }
    public mutating func insert(_ s: Self, before b: Item) -> Item { insert(s, by: b, 0); return b }
    public mutating func insert(_ s: Self, after b: Item) -> Item { insert(s, by: b, 1); return b }
    public mutating func replace(childrenOf up: Item, using s: Self) { know(up); delete(kids[up] ?? []); take(s, up); kids[up] = s.rootItems }
    public mutating func delete(_ i: [Item]) {
        for one in i where contains(one) {
            delete(kids[one] ?? [])
            if let up = ups[one] { kids[up]!.removeAll { $0 == one }; if kids[up]!.isEmpty { kids[up] = nil } } else { rootItems.removeAll { $0 == one } }
            (kids[one], ups[one]) = (nil, nil)
            open.remove(one); all.remove(one)
        }
    }
    public mutating func deleteAll() { self = Self() }
    public mutating func expand(_ i: [Item]) { for one in i { know(one); open.insert(one) } }
    public mutating func collapse(_ i: [Item]) { for one in i { know(one); open.remove(one) } }
    public func snapshot(of up: Item, includingParent: Bool = false) -> Self {
        know(up)
        var s = Self()
        func add(_ i: [Item], _ to: Item?) { s.append(i, to: to); for one in i { if let k = kids[one] { add(k, one) }; if open.contains(one) { s.open.insert(one) } } }
        add(includingParent ? [up] : kids[up] ?? [], nil)
        return s
    }
    public func visualDescription() -> String { items.map { String(repeating: "  ", count: level(of: $0)) + (kids[$0] == nil ? "* " : open.contains($0) ? "- " : "+ ") + "\($0)" }.joined(separator: "\n") }
    func hasKids(_ i: Item) -> Bool { kids[i]?.isEmpty == false }
}

/// What a finger that carried an item made of a snapshot
public struct NSDiffableDataSourceSectionTransaction<SectionIdentifierType: Hashable, ItemIdentifierType: Hashable> {
    public let sectionIdentifier: SectionIdentifierType, initialSnapshot: NSDiffableDataSourceSectionSnapshot<ItemIdentifierType>, finalSnapshot: NSDiffableDataSourceSectionSnapshot<ItemIdentifierType>, difference: CollectionDifference<ItemIdentifierType>
}
public struct NSDiffableDataSourceTransaction<SectionIdentifierType: Hashable, ItemIdentifierType: Hashable> {
    public let initialSnapshot: NSDiffableDataSourceSnapshot<SectionIdentifierType, ItemIdentifierType>, finalSnapshot: NSDiffableDataSourceSnapshot<SectionIdentifierType, ItemIdentifierType>, difference: CollectionDifference<ItemIdentifierType>, sectionTransactions: [NSDiffableDataSourceSectionTransaction<SectionIdentifierType, ItemIdentifierType>]
}

@MainActor @preconcurrency open class UICollectionViewDiffableDataSource<SectionIdentifierType: Hashable, ItemIdentifierType: Hashable>: NSObject, UICollectionViewDataSource, Outlined {
    public typealias CellProvider = (UICollectionView, IndexPath, ItemIdentifierType) -> UICollectionViewCell?
    public typealias SupplementaryViewProvider = (UICollectionView, String, IndexPath) -> UICollectionReusableView?
    public struct ReorderingHandlers {
        public var canReorderItem: ((ItemIdentifierType) -> Bool)?, willReorder: ((NSDiffableDataSourceTransaction<SectionIdentifierType, ItemIdentifierType>) -> Void)?, didReorder: ((NSDiffableDataSourceTransaction<SectionIdentifierType, ItemIdentifierType>) -> Void)?
        public init() {}
    }
    public struct SectionSnapshotHandlers<Item: Hashable> {
        public var shouldExpandItem: ((Item) -> Bool)?, willExpandItem: ((Item) -> Void)?, shouldCollapseItem: ((Item) -> Bool)?, willCollapseItem: ((Item) -> Void)?
        public var snapshotForExpandingParent: ((Item, NSDiffableDataSourceSectionSnapshot<Item>) -> NSDiffableDataSourceSectionSnapshot<Item>)?
        public init() {}
    }
    private weak var view: UICollectionView?
    private let cell: CellProvider, shown = Shown<SectionIdentifierType, ItemIdentifierType>()
    /// Of sections that were said as trees
    private var trees: [SectionIdentifierType: NSDiffableDataSourceSectionSnapshot<ItemIdentifierType>] = [:]
    open var supplementaryViewProvider: SupplementaryViewProvider?, reorderingHandlers = ReorderingHandlers(), sectionSnapshotHandlers = SectionSnapshotHandlers<ItemIdentifierType>()
    public init(collectionView: UICollectionView, cellProvider: @escaping CellProvider) {
        (view, cell) = (collectionView, cellProvider)
        super.init()
        collectionView.dataSource = self
    }
    nonisolated open func snapshot() -> NSDiffableDataSourceSnapshot<SectionIdentifierType, ItemIdentifierType> { MainActor.assumeIsolated { shown.snapshot } }
    private func go(_ s: NSDiffableDataSourceSnapshot<SectionIdentifierType, ItemIdentifierType>, _ animated: Bool, _ done: (() -> Void)?) {
        // A tree stays one for as long as all that is seen of it is there.
        for (n, t) in trees where s.indexOfSection(n) == nil || s.itemIdentifiers(inSection: n) != t.visibleItems { trees[n] = nil }
        guard let view, view.counts != nil else { shown.snapshot = s.shown; view?.reloadData(); if let done { DispatchQueue.main.async { done() } }; return }
        let c = NSDiffableDataSourceSnapshot.changes(from: shown.snapshot, to: s, .automatic)
        func change() { view.performBatchUpdates({ self.shown.snapshot = s.shown; view.batch = c }) { _ in done?() } }
        if c.isEmpty { shown.snapshot = s.shown; if let done { DispatchQueue.main.async { done() } } } else if animated { change() } else { UIView.performWithoutAnimation { change() } }
    }
    nonisolated private func main(_ body: @escaping @MainActor () -> Void) { if Thread.isMainThread { MainActor.assumeIsolated { body() } } else { DispatchQueue.main.sync { MainActor.assumeIsolated { body() } } } }
    nonisolated open func apply(_ s: NSDiffableDataSourceSnapshot<SectionIdentifierType, ItemIdentifierType>, animatingDifferences: Bool = true, completion: (() -> Void)? = nil) { main { self.go(s, animatingDifferences, completion) } }
    nonisolated open func apply(_ s: NSDiffableDataSourceSnapshot<SectionIdentifierType, ItemIdentifierType>, animatingDifferences: Bool = true) async { await withCheckedContinuation { c in apply(s, animatingDifferences: animatingDifferences) { c.resume() } } }
    nonisolated open func applySnapshotUsingReloadData(_ s: NSDiffableDataSourceSnapshot<SectionIdentifierType, ItemIdentifierType>, completion: (() -> Void)? = nil) { main { self.trees = [:]; self.shown.snapshot = s.shown; self.view?.reloadData(); if let completion { DispatchQueue.main.async { completion() } } } }
    nonisolated open func applySnapshotUsingReloadData(_ s: NSDiffableDataSourceSnapshot<SectionIdentifierType, ItemIdentifierType>) async { await withCheckedContinuation { c in applySnapshotUsingReloadData(s) { c.resume() } } }

    // MARK: Trees
    private func go(_ t: NSDiffableDataSourceSectionSnapshot<ItemIdentifierType>, _ n: SectionIdentifierType, _ animated: Bool, _ done: (() -> Void)?) {
        var s = shown.snapshot
        let seen = t.visibleItems
        trees[n] = t
        s.replace(seen, in: n)
        go(s, animated, done)
        // What is open, and how far in something is, may be another without any item coming or going.
        if let view { for (i, c) in view.cells { if let l = c as? UICollectionViewListCell, i.section == s.indexOfSection(n), let item = itemIdentifier(for: i) { l.indentationLevel = t.level(of: item); l.opens(animated: animated && view.window != nil) } } }
    }
    nonisolated open func apply(_ t: NSDiffableDataSourceSectionSnapshot<ItemIdentifierType>, to n: SectionIdentifierType, animatingDifferences: Bool = true, completion: (() -> Void)? = nil) { main { self.go(t, n, animatingDifferences, completion) } }
    nonisolated open func apply(_ t: NSDiffableDataSourceSectionSnapshot<ItemIdentifierType>, to n: SectionIdentifierType, animatingDifferences: Bool = true) async { await withCheckedContinuation { c in apply(t, to: n, animatingDifferences: animatingDifferences) { c.resume() } } }
    nonisolated open func snapshot(for n: SectionIdentifierType) -> NSDiffableDataSourceSectionSnapshot<ItemIdentifierType> { MainActor.assumeIsolated { tree(n) } }
    private func tree(_ n: SectionIdentifierType) -> NSDiffableDataSourceSectionSnapshot<ItemIdentifierType> {
        if let t = trees[n] { return t }
        var t = NSDiffableDataSourceSectionSnapshot<ItemIdentifierType>()
        if shown.snapshot.indexOfSection(n) != nil { t.append(shown.snapshot.itemIdentifiers(inSection: n)) }
        return t
    }
    func isOpen(at i: IndexPath) -> Bool { guard let item = itemIdentifier(for: i), let n = sectionIdentifier(for: i.section) else { return false }; return trees[n]?.isExpanded(item) ?? false }
    func toggle(at i: IndexPath) {
        guard let item = itemIdentifier(for: i), let n = sectionIdentifier(for: i.section), var t = trees[n] else { return }
        let h = sectionSnapshotHandlers
        if t.isExpanded(item) {
            guard h.shouldCollapseItem?(item) != false else { return }
            h.willCollapseItem?(item)
            t.collapse([item])
        } else {
            guard h.shouldExpandItem?(item) != false else { return }
            h.willExpandItem?(item)
            if let more = h.snapshotForExpandingParent?(item, t.snapshot(of: item)) { t.replace(childrenOf: item, using: more) }
            t.expand([item])
        }
        go(t, n, true, nil)
    }

    open func itemIdentifier(for i: IndexPath) -> ItemIdentifierType? { shown.snapshot.item(i.section, i.item) }
    open func indexPath(for i: ItemIdentifierType) -> IndexPath? { shown.place(i) }
    open func sectionIdentifier(for n: Int) -> SectionIdentifierType? { let s = shown.snapshot.sectionIdentifiers; return s.indices.contains(n) ? s[n] : nil }
    open func index(for s: SectionIdentifierType) -> Int? { shown.snapshot.indexOfSection(s) }

    // What it is as the source of a collection: an app that wants more has one of its own of it.
    open func numberOfSections(in collectionView: UICollectionView) -> Int { shown.snapshot.numberOfSections }
    open func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int { shown.snapshot.count(section) }
    open func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        guard let i = itemIdentifier(for: indexPath), let c = cell(collectionView, indexPath, i) else { fatalError("UICollectionViewDiffableDataSource cell provider returned nil for index path \(indexPath)") }
        if let l = c as? UICollectionViewListCell, let n = sectionIdentifier(for: indexPath.section), let t = trees[n] { l.indentationLevel = t.level(of: i) }
        return c
    }
    open func collectionView(_ collectionView: UICollectionView, viewForSupplementaryElementOfKind kind: String, at indexPath: IndexPath) -> UICollectionReusableView {
        guard let v = supplementaryViewProvider?(collectionView, kind, indexPath) else { fatalError("the view returned from the supplementary view provider (\(kind), \(indexPath)) was nil") }
        return v
    }
    open func collectionView(_ collectionView: UICollectionView, canMoveItemAt indexPath: IndexPath) -> Bool { itemIdentifier(for: indexPath).map { reorderingHandlers.canReorderItem?($0) ?? false } ?? false }
    /// A finger carried one: the snapshot is another by that, and nothing else is to be moved.
    open func collectionView(_ collectionView: UICollectionView, moveItemAt from: IndexPath, to: IndexPath) {
        guard let i = itemIdentifier(for: from) else { return }
        let was = shown.snapshot, old = trees
        var now = was
        let n = was.sectionIdentifiers[to.section], rest = was.itemIdentifiers(inSection: n).filter { $0 != i }
        if to.item < rest.count { now.moveItem(i, beforeItem: rest[to.item]) } else if let l = rest.last { now.moveItem(i, afterItem: l) } else { now.appendItems([i], toSection: n) }
        func tree(_ s: NSDiffableDataSourceSnapshot<SectionIdentifierType, ItemIdentifierType>, _ n: SectionIdentifierType) -> NSDiffableDataSourceSectionSnapshot<ItemIdentifierType> { if s == was, let t = old[n] { return t }; var t = NSDiffableDataSourceSectionSnapshot<ItemIdentifierType>(); t.append(s.itemIdentifiers(inSection: n)); return t }
        let parts = Set([was.sectionIdentifiers[from.section], n]).map { s in NSDiffableDataSourceSectionTransaction(sectionIdentifier: s, initialSnapshot: tree(was, s), finalSnapshot: tree(now, s), difference: now.itemIdentifiers(inSection: s).difference(from: was.itemIdentifiers(inSection: s))) }
        let t = NSDiffableDataSourceTransaction(initialSnapshot: was, finalSnapshot: now, difference: now.itemIdentifiers.difference(from: was.itemIdentifiers), sectionTransactions: parts)
        reorderingHandlers.willReorder?(t)
        for s in parts { trees[s.sectionIdentifier] = nil }
        shown.snapshot = now
        reorderingHandlers.didReorder?(t)
    }
    open func indexTitles(for collectionView: UICollectionView) -> [String]? { nil }
    open func collectionView(_ collectionView: UICollectionView, indexPathForIndexTitle title: String, at index: Int) -> IndexPath { IndexPath(item: 0, section: 0) }
}
