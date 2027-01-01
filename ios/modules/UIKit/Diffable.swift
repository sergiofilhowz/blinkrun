// What a table or a collection shows, said as a whole by names: what changed between two of them is found out here.

@preconcurrency public struct NSDiffableDataSourceSnapshot<SectionIdentifierType: Hashable, ItemIdentifierType: Hashable>: @unchecked Sendable {
    public typealias Section = SectionIdentifierType
    public typealias Item = ItemIdentifierType
    public private(set) var sectionIdentifiers: [Section] = []
    /// The items of each section, and in which section an item is.
    private var parts: [Section: [Item]] = [:], homes: [Item: Section] = [:]
    public private(set) var reloadedSectionIdentifiers: [Section] = [], reloadedItemIdentifiers: [Item] = [], reconfiguredItemIdentifiers: [Item] = []
    public init() {}

    public var numberOfSections: Int { sectionIdentifiers.count }
    public var numberOfItems: Int { homes.count }
    public var itemIdentifiers: [Item] { sectionIdentifiers.flatMap { parts[$0] ?? [] } }
    public func numberOfItems(inSection s: Section) -> Int { items(s).count }
    public func itemIdentifiers(inSection s: Section) -> [Item] { items(s) }
    private func items(_ s: Section) -> [Item] { guard let p = parts[s] else { fatalError("Invalid parameter not satisfying: section != NSNotFound: there is no section \(s)") }; return p }
    public func sectionIdentifier(containingItem i: Item) -> Section? { homes[i] }
    public func indexOfSection(_ s: Section) -> Int? { sectionIdentifiers.firstIndex(of: s) }
    public func indexOfItem(_ i: Item) -> Int? {
        guard let home = homes[i] else { return nil }
        var n = 0
        for s in sectionIdentifiers { if s == home { return parts[s]!.firstIndex(of: i).map { $0 + n } }; n += parts[s]!.count }
        return nil
    }
    func item(_ s: Int, _ r: Int) -> Item? { guard sectionIdentifiers.indices.contains(s), let p = parts[sectionIdentifiers[s]], p.indices.contains(r) else { return nil }; return p[r] }
    func count(_ s: Int) -> Int { sectionIdentifiers.indices.contains(s) ? parts[sectionIdentifiers[s]]!.count : 0 }

    // MARK: Items
    /// One that is there already goes to the new place.
    private mutating func new(_ i: [Item], _ s: Section) {
        if Set(i).count != i.count { fatalError("Fatal: supplied item identifiers are not unique. Duplicate identifiers: \(Dictionary(grouping: i, by: { $0 }).filter { $0.value.count > 1 }.keys.map { "\($0)" })") }
        let old = i.filter { homes[$0] != nil }
        if !old.isEmpty { take(old) }
        for one in i { homes[one] = s }
    }
    private mutating func take(_ i: [Item]) {
        for (s, all) in Dictionary(grouping: i.filter { homes[$0] != nil }, by: { homes[$0]! }) { if all.count == 1, let at = parts[s]!.firstIndex(of: all[0]) { parts[s]!.remove(at: at) } else { let gone = Set(all); parts[s]!.removeAll { gone.contains($0) } } }
        for one in i { homes[one] = nil }
    }
    public mutating func appendItems(_ i: [Item], toSection s: Section? = nil) {
        guard let s = s ?? sectionIdentifiers.last else { fatalError("There are currently no sections in the data source. Please add a section first.") }
        _ = items(s)
        new(i, s)
        parts[s]! += i
    }
    private mutating func put(_ i: [Item], at b: Item, _ off: Int) {
        guard homes[b] != nil else { fatalError("Invalid parameter not satisfying: there is no item \(b)") }
        new(i, homes[b]!)
        let s = homes[b]!
        parts[s]!.insert(contentsOf: i, at: parts[s]!.firstIndex(of: b)! + off)
    }
    public mutating func insertItems(_ i: [Item], beforeItem b: Item) { put(i, at: b, 0) }
    public mutating func insertItems(_ i: [Item], afterItem b: Item) { put(i, at: b, 1) }
    public mutating func deleteItems(_ i: [Item]) { take(i) }
    public mutating func deleteAllItems() { self = Self() }
    public mutating func moveItem(_ i: Item, beforeItem b: Item) { guard i != b else { return }; put([i], at: b, 0) }
    public mutating func moveItem(_ i: Item, afterItem b: Item) { guard i != b else { return }; put([i], at: b, 1) }
    private func know(_ i: [Item], _ what: String) { for one in i where homes[one] == nil { fatalError("Attempted to \(what) item identifier that does not exist in the snapshot: \(one)") } }
    public mutating func reloadItems(_ i: [Item]) { know(i, "reload"); let old = Set(reloadedItemIdentifiers); reloadedItemIdentifiers += i.filter { !old.contains($0) } }
    public mutating func reconfigureItems(_ i: [Item]) { know(i, "reconfigure"); let old = Set(reconfiguredItemIdentifiers); reconfiguredItemIdentifiers += i.filter { !old.contains($0) } }

    // MARK: Sections
    private mutating func new(_ s: [Section]) {
        if Set(s).count != s.count { fatalError("Fatal: supplied section identifiers are not unique.") }
        for one in s { if parts[one] != nil { sectionIdentifiers.removeAll { $0 == one } } else { parts[one] = [] } }
    }
    public mutating func appendSections(_ s: [Section]) { new(s); sectionIdentifiers += s }
    private mutating func put(_ s: [Section], at b: Section, _ off: Int) {
        new(s)
        guard let at = sectionIdentifiers.firstIndex(of: b) else { fatalError("Invalid parameter not satisfying: there is no section \(b)") }
        sectionIdentifiers.insert(contentsOf: s, at: at + off)
    }
    public mutating func insertSections(_ s: [Section], beforeSection b: Section) { put(s, at: b, 0) }
    public mutating func insertSections(_ s: [Section], afterSection b: Section) { put(s, at: b, 1) }
    public mutating func deleteSections(_ s: [Section]) { for one in s { for i in parts[one] ?? [] { homes[i] = nil }; parts[one] = nil }; let gone = Set(s); sectionIdentifiers.removeAll { gone.contains($0) } }
    public mutating func moveSection(_ s: Section, beforeSection b: Section) { guard s != b else { return }; put([s], at: b, 0) }
    public mutating func moveSection(_ s: Section, afterSection b: Section) { guard s != b else { return }; put([s], at: b, 1) }
    public mutating func reloadSections(_ s: [Section]) { reloadedSectionIdentifiers += s.filter { !reloadedSectionIdentifiers.contains($0) } }

    /// As what is shown, it has nothing to do anew any more.
    var shown: Self { var s = self; (s.reloadedSectionIdentifiers, s.reloadedItemIdentifiers, s.reconfiguredItemIdentifiers) = ([], [], []); return s }
    mutating func replace(_ i: [Item], in s: Section) { if parts[s] == nil { appendSections([s]) }; for one in parts[s]! { homes[one] = nil }; parts[s] = []; appendItems(i, toSection: s) }

    // MARK: What changed
    /// What has to be done to one to have the other: as little as there is, what moved being moved.
    @MainActor static func changes(from a: Self, to b: Self, _ how: UITableView.RowAnimation) -> Changes {
        var c = Changes()
        let was = Dictionary(uniqueKeysWithValues: a.sectionIdentifiers.enumerated().map { ($1, $0) }), now = Dictionary(uniqueKeysWithValues: b.sectionIdentifiers.enumerated().map { ($1, $0) })
        for (i, s) in a.sectionIdentifiers.enumerated() where now[s] == nil { c.goneParts.append((i, how)) }
        for (i, s) in b.sectionIdentifiers.enumerated() where was[s] == nil { c.newParts.append((i, how)) }
        let both = b.sectionIdentifiers.filter { was[$0] != nil }
        for i in Self.jumps(both.map { was[$0]! }) { c.movedParts.append((was[both[i]]!, now[both[i]]!)) }
        /// Where the items are that were in a section that is still there, for those that are looked for.
        var places: [Item: IndexPath] = [:]
        for s in both {
            let old = a.parts[s]!, new = b.parts[s]!, x = was[s]!, y = now[s]!
            if old == new { continue }
            // What is the same at both ends is left out.
            var head = 0, tail = 0
            while head < min(old.count, new.count), old[head] == new[head] { head += 1 }
            while tail < min(old.count, new.count) - head, old[old.count - 1 - tail] == new[new.count - 1 - tail] { tail += 1 }
            var at: [Item: Int] = [:]
            for r in head..<(old.count - tail) { at[old[r]] = r; if let h = b.homes[old[r]], now[h] != nil, was[h] != nil { if h != s { places[old[r]] = IndexPath(row: r, section: x) } } else { c.gone.append((IndexPath(row: r, section: x), how)) } }
            var stays: [(old: Int, new: Int)] = []
            for r in head..<(new.count - tail) { if let o = at[new[r]] { stays.append((o, r)) } else if let h = a.homes[new[r]], now[h] != nil { /* From another section: below */ } else { c.new.append((IndexPath(row: r, section: y), how)) } }
            for i in Self.jumps(stays.map(\.old)) { c.moved.append((IndexPath(row: stays[i].old, section: x), IndexPath(row: stays[i].new, section: y))) }
        }
        if !places.isEmpty { for s in both where a.parts[s]! != b.parts[s]! { for (r, i) in b.parts[s]!.enumerated() { if let from = places[i] { c.moved.append((from, IndexPath(row: r, section: now[s]!))) } } } }
        for s in b.reloadedSectionIdentifiers { if let o = was[s] { c.freshParts.append((o, how)) } }
        func old(_ i: Item) -> IndexPath? { guard let h = a.homes[i], b.homes[i] != nil, now[h] != nil, was[b.homes[i]!] != nil, let r = a.parts[h]!.firstIndex(of: i) else { return nil }; return IndexPath(row: r, section: was[h]!) }
        for i in b.reloadedItemIdentifiers { if let o = old(i) { c.fresh.append((o, how)) } }
        for i in b.reconfiguredItemIdentifiers { if let o = old(i) { c.again.append(o) } }
        return c
    }
    /// Of numbers that should go up, the fewest that have to leave their place for the others to do so.
    private static func jumps(_ all: [Int]) -> [Int] {
        if zip(all, all.dropFirst()).allSatisfy({ $0 < $1 }) { return [] }
        var ends: [Int] = [], before = Array(repeating: -1, count: all.count)
        for (i, v) in all.enumerated() {
            var (a, b) = (0, ends.count)
            while a < b { let m = (a + b) / 2; if all[ends[m]] < v { a = m + 1 } else { b = m } }
            if a > 0 { before[i] = ends[a - 1] }
            if a == ends.count { ends.append(i) } else { ends[a] = i }
        }
        var stays: Set<Int> = [], at = ends.last ?? -1
        while at >= 0 { stays.insert(at); at = before[at] }
        return all.indices.filter { !stays.contains($0) }
    }
}
extension NSDiffableDataSourceSnapshot: Equatable { public static func == (a: Self, b: Self) -> Bool { a.sectionIdentifiers == b.sectionIdentifiers && a.sectionIdentifiers.allSatisfy { a.parts[$0] == b.parts[$0] } } }

/// The object without types is made of it and it of that, as `snapshot as NSDiffableDataSourceSnapshot<String, NSManagedObjectID>` does
/// with what Core Data gives.
extension NSDiffableDataSourceSnapshot: _ObjectiveCBridgeable {
    public func _bridgeToObjectiveC() -> NSDiffableDataSourceSnapshotReference {
        let o = NSDiffableDataSourceSnapshotReference()
        o._sections = sectionIdentifiers.map { ($0, itemIdentifiers(inSection: $0).map { AnyHashable($0) }) }
        (o._reloaded, o._reloadedSections, o._reconfigured) = (reloadedItemIdentifiers, reloadedSectionIdentifiers, reconfiguredItemIdentifiers)
        return o
    }
    public static func _conditionallyBridgeFromObjectiveC(_ o: NSDiffableDataSourceSnapshotReference, result: inout Self?) -> Bool {
        var s = Self()
        func all<T>(_ x: [AnyHashable], _ type: T.Type) -> [T]? { let out = x.compactMap { $0.base as? T }; return out.count == x.count ? out : nil }
        for (name, items) in o._sections {
            guard let name = name.base as? Section, let items = all(items, Item.self) else { result = nil; return false }
            s.appendSections([name])
            s.appendItems(items, toSection: name)
        }
        s.reloadSections(all(o._reloadedSections, Section.self) ?? [])
        s.reloadItems(all(o._reloaded, Item.self) ?? [])
        s.reconfigureItems(all(o._reconfigured, Item.self) ?? [])
        result = s
        return true
    }
    public static func _forceBridgeFromObjectiveC(_ o: NSDiffableDataSourceSnapshotReference, result: inout Self?) {
        if !_conditionallyBridgeFromObjectiveC(o, result: &result) { fatalError("a snapshot of \(o.sectionIdentifiers.first ?? "nothing") and \(o.itemIdentifiers.first ?? "nothing") is none of \(Section.self) and \(Item.self)") }
    }
    public static func _unconditionallyBridgeFromObjectiveC(_ o: NSDiffableDataSourceSnapshotReference?) -> Self { var s: Self?; _forceBridgeFromObjectiveC(o!, result: &s); return s! }
}

/// The snapshot that is shown, and where its items are.
@MainActor final class Shown<Section: Hashable, Item: Hashable> {
    var snapshot = NSDiffableDataSourceSnapshot<Section, Item>() { didSet { places = nil } }
    private var places: [Item: IndexPath]?
    func place(_ i: Item) -> IndexPath? {
        if places == nil { var p: [Item: IndexPath] = [:]; for (s, name) in snapshot.sectionIdentifiers.enumerated() { for (r, i) in snapshot.itemIdentifiers(inSection: name).enumerated() { p[i] = IndexPath(row: r, section: s) } }; places = p }
        return places![i]
    }
}

@MainActor @preconcurrency open class UITableViewDiffableDataSource<SectionIdentifierType: Hashable, ItemIdentifierType: Hashable>: NSObject, UITableViewDataSource {
    public typealias CellProvider = (UITableView, IndexPath, ItemIdentifierType) -> UITableViewCell?
    private weak var table: UITableView?
    private let cell: CellProvider, shown = Shown<SectionIdentifierType, ItemIdentifierType>()
    open var defaultRowAnimation = UITableView.RowAnimation.automatic
    public init(tableView: UITableView, cellProvider: @escaping CellProvider) {
        (table, cell) = (tableView, cellProvider)
        super.init()
        tableView.dataSource = self
    }
    nonisolated open func snapshot() -> NSDiffableDataSourceSnapshot<SectionIdentifierType, ItemIdentifierType> { MainActor.assumeIsolated { shown.snapshot } }
    private func go(_ s: NSDiffableDataSourceSnapshot<SectionIdentifierType, ItemIdentifierType>, _ animated: Bool, _ done: (() -> Void)?) {
        guard let table, table.parts != nil else { shown.snapshot = s.shown; table?.reloadData(); if let done { DispatchQueue.main.async { done() } }; return }
        let c = NSDiffableDataSourceSnapshot.changes(from: shown.snapshot, to: s, defaultRowAnimation)
        func change() { table.performBatchUpdates({ self.shown.snapshot = s.shown; table.batch = c }) { _ in done?() } }
        if c.isEmpty { shown.snapshot = s.shown; if let done { DispatchQueue.main.async { done() } } } else if animated { change() } else { UIView.performWithoutAnimation { change() } }
    }
    nonisolated open func apply(_ s: NSDiffableDataSourceSnapshot<SectionIdentifierType, ItemIdentifierType>, animatingDifferences: Bool = true, completion: (() -> Void)? = nil) {
        if Thread.isMainThread { MainActor.assumeIsolated { go(s, animatingDifferences, completion) } } else { DispatchQueue.main.sync { MainActor.assumeIsolated { go(s, animatingDifferences, completion) } } }
    }
    nonisolated open func apply(_ s: NSDiffableDataSourceSnapshot<SectionIdentifierType, ItemIdentifierType>, animatingDifferences: Bool = true) async { await withCheckedContinuation { c in apply(s, animatingDifferences: animatingDifferences) { c.resume() } } }
    nonisolated open func applySnapshotUsingReloadData(_ s: NSDiffableDataSourceSnapshot<SectionIdentifierType, ItemIdentifierType>, completion: (() -> Void)? = nil) {
        func go() { MainActor.assumeIsolated { shown.snapshot = s.shown; table?.reloadData(); if let completion { DispatchQueue.main.async { completion() } } } }
        if Thread.isMainThread { go() } else { DispatchQueue.main.sync { go() } }
    }
    nonisolated open func applySnapshotUsingReloadData(_ s: NSDiffableDataSourceSnapshot<SectionIdentifierType, ItemIdentifierType>) async { await withCheckedContinuation { c in applySnapshotUsingReloadData(s) { c.resume() } } }
    open func itemIdentifier(for i: IndexPath) -> ItemIdentifierType? { shown.snapshot.item(i.section, i.row) }
    open func indexPath(for i: ItemIdentifierType) -> IndexPath? { shown.place(i) }
    open func sectionIdentifier(for n: Int) -> SectionIdentifierType? { let s = shown.snapshot.sectionIdentifiers; return s.indices.contains(n) ? s[n] : nil }
    open func index(for s: SectionIdentifierType) -> Int? { shown.snapshot.indexOfSection(s) }

    // What it is as the source of a table: an app that wants more has one of its own of it.
    open func numberOfSections(in tableView: UITableView) -> Int { shown.snapshot.numberOfSections }
    open func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { shown.snapshot.count(section) }
    open func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let i = itemIdentifier(for: indexPath), let c = cell(tableView, indexPath, i) else { fatalError("UITableViewDiffableDataSource cell provider returned nil for index path \(indexPath)") }
        return c
    }
    open func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? { nil }
    open func tableView(_ tableView: UITableView, titleForFooterInSection section: Int) -> String? { nil }
    open func tableView(_ tableView: UITableView, canEditRowAt indexPath: IndexPath) -> Bool { false }
    open func tableView(_ tableView: UITableView, canMoveRowAt indexPath: IndexPath) -> Bool { false }
    open func tableView(_ tableView: UITableView, commit editingStyle: UITableViewCell.EditingStyle, forRowAt indexPath: IndexPath) {}
    open func tableView(_ tableView: UITableView, moveRowAt sourceIndexPath: IndexPath, to destinationIndexPath: IndexPath) {}
    open func sectionIndexTitles(for tableView: UITableView) -> [String]? { nil }
    open func tableView(_ tableView: UITableView, sectionForSectionIndexTitle title: String, at index: Int) -> Int { index }
}
