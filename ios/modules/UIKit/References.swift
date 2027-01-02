import Foundation

// Sources that take names of any kind, as Objective-C's do: each has one with types in it, whose names are all the same kind.

private func name(_ x: Any) -> AnyHashable {
    guard let k = (x as? AnyHashable) ?? ((x as AnyObject) as? NSObject).map({ AnyHashable($0) }) else { fatalError("\(x) is no identifier: it can't be compared") }
    return k
}
private typealias Whole = NSDiffableDataSourceSnapshot<AnyHashable, AnyHashable>
private typealias Tree = NSDiffableDataSourceSectionSnapshot<AnyHashable>

@MainActor @preconcurrency open class NSDiffableDataSourceSectionSnapshotReference: NSObject, NSCopying {
    fileprivate var tree = Tree()
    public override init() { super.init() }
    fileprivate init(_ t: Tree) { tree = t; super.init() }
    open func copy(with zone: NSZone? = nil) -> Any { NSDiffableDataSourceSectionSnapshotReference(tree) }
    open func appendItems(_ i: [Any]) { tree.append(i.map(name)) }
    open func appendItems(_ i: [Any], intoParentItem p: Any?) { tree.append(i.map(name), to: p.map(name)) }
    open func insertItems(_ i: [Any], beforeItem b: Any) { tree.insert(i.map(name), before: name(b)) }
    open func insertItems(_ i: [Any], afterItem b: Any) { tree.insert(i.map(name), after: name(b)) }
    @discardableResult open func insert(_ s: NSDiffableDataSourceSectionSnapshotReference, beforeItem b: Any) -> Any { tree.insert(s.tree, before: name(b)).base }
    @discardableResult open func insert(_ s: NSDiffableDataSourceSectionSnapshotReference, afterItem b: Any) -> Any { tree.insert(s.tree, after: name(b)).base }
    open func deleteItems(_ i: [Any]) { tree.delete(i.map(name)) }
    open func deleteAllItems() { tree.deleteAll() }
    open func expandItems(_ i: [Any]) { tree.expand(i.map(name)) }
    open func collapseItems(_ i: [Any]) { tree.collapse(i.map(name)) }
    open func replaceChildren(ofParentItem p: Any, with s: NSDiffableDataSourceSectionSnapshotReference) { tree.replace(childrenOf: name(p), using: s.tree) }
    open func ofParentItem(_ p: Any) -> NSDiffableDataSourceSectionSnapshotReference { ofParentItem(p, includingParentItem: false) }
    open func ofParentItem(_ p: Any, includingParentItem: Bool) -> NSDiffableDataSourceSectionSnapshotReference { NSDiffableDataSourceSectionSnapshotReference(tree.snapshot(of: name(p), includingParent: includingParentItem)) }
    open var items: [Any] { tree.items.map(\.base) }
    open var rootItems: [Any] { tree.rootItems.map(\.base) }
    open var visibleItems: [Any] { tree.visibleItems.map(\.base) }
    open func expandedItems() -> [Any] { tree.items.filter(tree.isExpanded).map(\.base) }
    open func index(ofItem i: Any) -> Int { tree.index(of: name(i)) ?? NSNotFound }
    open func level(ofItem i: Any) -> Int { tree.level(of: name(i)) }
    open func parent(ofChildItem i: Any) -> Any? { tree.parent(of: name(i))?.base }
    open func containsItem(_ i: Any) -> Bool { tree.contains(name(i)) }
    open func isExpanded(_ i: Any) -> Bool { tree.isExpanded(name(i)) }
    open func isVisible(_ i: Any) -> Bool { tree.isVisible(name(i)) }
    open func visualDescription() -> String { tree.visualDescription() }
}

public typealias UICollectionViewDiffableDataSourceReferenceCellProvider = (UICollectionView, IndexPath, Any) -> UICollectionViewCell?
public typealias UICollectionViewDiffableDataSourceReferenceSupplementaryViewProvider = (UICollectionView, String, IndexPath) -> UICollectionReusableView?
public typealias UITableViewDiffableDataSourceReferenceCellProvider = (UITableView, IndexPath, Any) -> UITableViewCell?

@MainActor @preconcurrency open class __UICollectionViewDiffableDataSourceSectionSnapshotHandlers: NSObject {
    open var shouldExpandItemHandler: ((Any) -> Bool)?, willExpandItemHandler: ((Any) -> Void)?, shouldCollapseItemHandler: ((Any) -> Bool)?, willCollapseItemHandler: ((Any) -> Void)?
    open var snapshotForExpandingParentItemHandler: ((Any, NSDiffableDataSourceSectionSnapshotReference) -> NSDiffableDataSourceSectionSnapshotReference)?
}

@MainActor @preconcurrency open class UICollectionViewDiffableDataSourceReference: NSObject, UICollectionViewDataSource, Outlined {
    private let own: UICollectionViewDiffableDataSource<AnyHashable, AnyHashable>
    open var supplementaryViewProvider: UICollectionViewDiffableDataSourceReferenceSupplementaryViewProvider? { get { own.supplementaryViewProvider } set { own.supplementaryViewProvider = newValue } }
    open var sectionSnapshotHandlers = __UICollectionViewDiffableDataSourceSectionSnapshotHandlers() { didSet { hears() } }
    public init(collectionView: UICollectionView, cellProvider: @escaping UICollectionViewDiffableDataSourceReferenceCellProvider) {
        own = UICollectionViewDiffableDataSource(collectionView: collectionView) { cellProvider($0, $1, $2.base) }
        super.init()
        collectionView.dataSource = self
        hears()
    }
    private func hears() {
        var h = UICollectionViewDiffableDataSource<AnyHashable, AnyHashable>.SectionSnapshotHandlers<AnyHashable>()
        h.shouldExpandItem = { [unowned self] in sectionSnapshotHandlers.shouldExpandItemHandler?($0.base) ?? true }
        h.willExpandItem = { [unowned self] in sectionSnapshotHandlers.willExpandItemHandler?($0.base) }
        h.shouldCollapseItem = { [unowned self] in sectionSnapshotHandlers.shouldCollapseItemHandler?($0.base) ?? true }
        h.willCollapseItem = { [unowned self] in sectionSnapshotHandlers.willCollapseItemHandler?($0.base) }
        h.snapshotForExpandingParent = { [unowned self] i, t in sectionSnapshotHandlers.snapshotForExpandingParentItemHandler?(i.base, NSDiffableDataSourceSectionSnapshotReference(t)).tree ?? t }
        own.sectionSnapshotHandlers = h
    }
    open func itemIdentifier(for i: IndexPath) -> Any? { own.itemIdentifier(for: i)?.base }
    open func indexPath(forItemIdentifier i: Any) -> IndexPath? { own.indexPath(for: name(i)) }
    open func sectionIdentifier(for n: Int) -> Any? { own.sectionIdentifier(for: n)?.base }
    open func index(forSectionIdentifier s: Any) -> Int { own.index(for: name(s)) ?? NSNotFound }
    open func snapshot() -> NSDiffableDataSourceSnapshotReference { own.snapshot()._bridgeToObjectiveC() }
    open func applySnapshot(_ s: NSDiffableDataSourceSnapshotReference, animatingDifferences: Bool) { applySnapshot(s, animatingDifferences: animatingDifferences, completion: nil) }
    open func applySnapshot(_ s: NSDiffableDataSourceSnapshotReference, animatingDifferences: Bool, completion: (() -> Void)?) { own.apply(s as Whole, animatingDifferences: animatingDifferences, completion: completion) }
    open func applySnapshot(usingReloadData s: NSDiffableDataSourceSnapshotReference) { applySnapshot(usingReloadData: s, completion: nil) }
    open func applySnapshot(usingReloadData s: NSDiffableDataSourceSnapshotReference, completion: (() -> Void)?) { own.applySnapshotUsingReloadData(s as Whole, completion: completion) }
    open func snapshot(forSection s: Any) -> NSDiffableDataSourceSectionSnapshotReference { NSDiffableDataSourceSectionSnapshotReference(own.snapshot(for: name(s))) }
    open func applySnapshot(_ t: NSDiffableDataSourceSectionSnapshotReference, toSection s: Any, animatingDifferences: Bool) { applySnapshot(t, toSection: s, animatingDifferences: animatingDifferences, completion: nil) }
    open func applySnapshot(_ t: NSDiffableDataSourceSectionSnapshotReference, toSection s: Any, animatingDifferences: Bool, completion: (() -> Void)?) { own.apply(t.tree, to: name(s), animatingDifferences: animatingDifferences, completion: completion) }
    func isOpen(at i: IndexPath) -> Bool { own.isOpen(at: i) }
    func toggle(at i: IndexPath) { own.toggle(at: i) }

    open func numberOfSections(in collectionView: UICollectionView) -> Int { own.numberOfSections(in: collectionView) }
    open func collectionView(_ v: UICollectionView, numberOfItemsInSection section: Int) -> Int { own.collectionView(v, numberOfItemsInSection: section) }
    open func collectionView(_ v: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell { own.collectionView(v, cellForItemAt: indexPath) }
    open func collectionView(_ v: UICollectionView, viewForSupplementaryElementOfKind kind: String, at indexPath: IndexPath) -> UICollectionReusableView { own.collectionView(v, viewForSupplementaryElementOfKind: kind, at: indexPath) }
}

@MainActor @preconcurrency open class UITableViewDiffableDataSourceReference: NSObject, UITableViewDataSource {
    private let own: UITableViewDiffableDataSource<AnyHashable, AnyHashable>
    open var defaultRowAnimation: UITableView.RowAnimation { get { own.defaultRowAnimation } set { own.defaultRowAnimation = newValue } }
    public init(tableView: UITableView, cellProvider: @escaping UITableViewDiffableDataSourceReferenceCellProvider) {
        own = UITableViewDiffableDataSource(tableView: tableView) { cellProvider($0, $1, $2.base) }
        super.init()
        tableView.dataSource = self
    }
    open func itemIdentifier(for i: IndexPath) -> Any? { own.itemIdentifier(for: i)?.base }
    open func indexPath(forItemIdentifier i: Any) -> IndexPath? { own.indexPath(for: name(i)) }
    open func sectionIdentifier(for n: Int) -> Any? { own.sectionIdentifier(for: n)?.base }
    open func index(forSectionIdentifier s: Any) -> Int { own.index(for: name(s)) ?? NSNotFound }
    open func snapshot() -> NSDiffableDataSourceSnapshotReference { own.snapshot()._bridgeToObjectiveC() }
    open func applySnapshot(_ s: NSDiffableDataSourceSnapshotReference, animatingDifferences: Bool) { applySnapshot(s, animatingDifferences: animatingDifferences, completion: nil) }
    open func applySnapshot(_ s: NSDiffableDataSourceSnapshotReference, animatingDifferences: Bool, completion: (() -> Void)?) { own.apply(s as Whole, animatingDifferences: animatingDifferences, completion: completion) }
    open func applySnapshot(usingReloadData s: NSDiffableDataSourceSnapshotReference) { applySnapshot(usingReloadData: s, completion: nil) }
    open func applySnapshot(usingReloadData s: NSDiffableDataSourceSnapshotReference, completion: (() -> Void)?) { own.applySnapshotUsingReloadData(s as Whole, completion: completion) }

    open func numberOfSections(in tableView: UITableView) -> Int { own.numberOfSections(in: tableView) }
    open func tableView(_ v: UITableView, numberOfRowsInSection section: Int) -> Int { own.tableView(v, numberOfRowsInSection: section) }
    open func tableView(_ v: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell { own.tableView(v, cellForRowAt: indexPath) }
    open func tableView(_ v: UITableView, titleForHeaderInSection section: Int) -> String? { nil }
    open func tableView(_ v: UITableView, titleForFooterInSection section: Int) -> String? { nil }
    open func tableView(_ v: UITableView, canEditRowAt indexPath: IndexPath) -> Bool { false }
    open func tableView(_ v: UITableView, canMoveRowAt indexPath: IndexPath) -> Bool { false }
    open func tableView(_ v: UITableView, commit editingStyle: UITableViewCell.EditingStyle, forRowAt indexPath: IndexPath) {}
    open func tableView(_ v: UITableView, moveRowAt sourceIndexPath: IndexPath, to destinationIndexPath: IndexPath) {}
    open func sectionIndexTitles(for tableView: UITableView) -> [String]? { nil }
    open func tableView(_ v: UITableView, sectionForSectionIndexTitle title: String, at index: Int) -> Int { index }
}
