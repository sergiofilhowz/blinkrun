// What a request finds, in sections, and what becomes of it while objects change

public enum NSFetchedResultsChangeType: UInt, Sendable { case insert = 1, delete, move, update }
public protocol NSFetchedResultsSectionInfo: AnyObject { var name: String { get }; var indexTitle: String? { get }; var numberOfObjects: Int { get }; var objects: [Any]? { get } }
/// Who hears of the whole, as a snapshot or as what is different, hears nothing of each object.
@objc public protocol NSFetchedResultsControllerDelegate: NSObjectProtocol {
    @objc optional func controller(_ controller: NSFetchedResultsController<any NSFetchRequestResult>, didChangeContentWith snapshot: NSDiffableDataSourceSnapshotReference)
    @objc optional func controller(_ controller: NSFetchedResultsController<any NSFetchRequestResult>, didChangeContentWith diff: CollectionDifference<NSManagedObjectID>)
    @objc optional func controller(_ controller: NSFetchedResultsController<any NSFetchRequestResult>, didChange anObject: Any, at indexPath: IndexPath?, for type: NSFetchedResultsChangeType, newIndexPath: IndexPath?)
    @objc optional func controller(_ controller: NSFetchedResultsController<any NSFetchRequestResult>, didChange sectionInfo: any NSFetchedResultsSectionInfo, atSectionIndex sectionIndex: Int, for type: NSFetchedResultsChangeType)
    @objc optional func controllerWillChangeContent(_ controller: NSFetchedResultsController<any NSFetchRequestResult>)
    @objc optional func controllerDidChangeContent(_ controller: NSFetchedResultsController<any NSFetchRequestResult>)
    @objc optional func controller(_ controller: NSFetchedResultsController<any NSFetchRequestResult>, sectionIndexTitleForSectionName sectionName: String) -> String?
}

/// How often the sections that were kept under a name were given up, and all of them
enum _Caches { nonisolated(unsafe) static var deleted: [String: Int] = [:], all = 0 }

@objc open class NSFetchedResultsController<ResultType: NSFetchRequestResult>: NSObject, @unchecked Sendable {
    final class Section: NSObject, NSFetchedResultsSectionInfo {
        let name: String, all: [Any]
        let title: () -> String?
        init(_ n: String, _ a: [Any], _ t: @escaping () -> String? = { nil }) { (name, all, title) = (n, a, t); super.init() }
        var indexTitle: String? { title() }
        var numberOfObjects: Int { all.count }
        var objects: [Any]? { all }
    }
    public let fetchRequest: NSFetchRequest<ResultType>, managedObjectContext: NSManagedObjectContext, sectionNameKeyPath: String?, cacheName: String?
    open weak var delegate: (any NSFetchedResultsControllerDelegate)?
    private var parts: [Section]?, listener: (any NSObjectProtocol)?

    public convenience init(fetchRequest r: NSFetchRequest<ResultType>, managedObjectContext c: NSManagedObjectContext, sectionNameKeyPath s: String?, cacheName n: String?) {
        if r.sortDescriptors == nil { fatalError("An instance of NSFetchedResultsController requires a fetch request with sort descriptors") }
        self.init(_any: r, c, s, n)
    }
    /// One that needn't say an order, as a view's request
    public init(_any r: NSFetchRequest<ResultType>, _ c: NSManagedObjectContext, _ s: String?, _ n: String?) {
        (fetchRequest, managedObjectContext, sectionNameKeyPath, cacheName) = (r, c, s, n)
        super.init()
        listener = NotificationCenter.default.addObserver(forName: .NSManagedObjectContextObjectsDidChange, object: c, queue: nil) { [weak self] n in self?.changed(n) }
    }
    deinit { listener.map { NotificationCenter.default.removeObserver($0) } }
    /// What was asked for when the sections were last kept under this controller's name. Nothing of them is kept but that: an app that changes
    /// its request and doesn't say so by `deleteCache` is ended.
    private var kept: (times: Int, asked: String)?
    open class func deleteCache(withName n: String?) { if let n { _Caches.deleted[n, default: 0] += 1 } else { _Caches.all += 1 } }
    private func keep() {
        guard let cacheName else { return }
        let times = _Caches.all + _Caches.deleted[cacheName, default: 0]
        let asked = "\(fetchRequest.entityName ?? "") \(fetchRequest.predicate.map { $0.predicateFormat } ?? "") \((fetchRequest.sortDescriptors ?? []).map { "\($0.key ?? "") \($0.ascending)" })"
        if let kept, kept.times == times, kept.asked != asked {
            _raise(.internalInconsistencyException, "FATAL ERROR: The persistent cache of section information does not match the current configuration.  You have illegally mutated the NSFetchedResultsController's fetch request, its predicate, or its sort descriptor without either disabling caching or using +deleteCacheWithName:")
        }
        kept = (times, asked)
    }

    open func performFetch() throws {
        keep()
        let new = cut(try managedObjectContext.fetch(fetchRequest))
        parts = new
        if let d = delegate, hearsSnapshots(d) { tell(d, new, []) }
    }
    open var fetchedObjects: [ResultType]? { parts.map { $0.flatMap { $0.all }.map { $0 as! ResultType } } }
    open var sections: [any NSFetchedResultsSectionInfo]? { parts }
    open var sectionIndexTitles: [String] { (parts ?? []).compactMap { sectionIndexTitle(forSectionName: $0.name) } }
    open func sectionIndexTitle(forSectionName n: String) -> String? {
        if let t = delegate?.controller?(_any, sectionIndexTitleForSectionName: n) { return t }
        return n.first.map { String($0).uppercased() }
    }
    open func section(forSectionIndexTitle title: String, at i: Int) -> Int { parts?.firstIndex { sectionIndexTitle(forSectionName: $0.name) == title } ?? i }
    open func object(at p: IndexPath) -> ResultType {
        guard let parts, parts.indices.contains(p.section), parts[p.section].all.indices.contains(p.item) else { fatalError("no object at index \(p.item) in section at index \(p.section)") }
        return parts[p.section].all[p.item] as! ResultType
    }
    open func indexPath(forObject o: ResultType) -> IndexPath? {
        for (s, x) in (parts ?? []).enumerated() { if let i = x.all.firstIndex(where: { _alike($0, o) }) { return IndexPath(item: i, section: s) } }
        return nil
    }
    public final var _any: NSFetchedResultsController<any NSFetchRequestResult> { unsafeDowncast(self as AnyObject, to: NSFetchedResultsController<any NSFetchRequestResult>.self) }

    private func cut(_ all: [Any]) -> [Section] {
        guard let sectionNameKeyPath else { return [Section("", all)] }
        var out: [(String, [Any])] = []
        for o in all {
            let v = (o as? NSObject)?.value(forKeyPath: sectionNameKeyPath), n = v.map { "\($0)" } ?? ""
            if out.last?.0 == n { out[out.count - 1].1.append(o) } else { out.append((n, [o])) }
        }
        return out.map { n, all in Section(n, all) { [weak self] in self?.sectionIndexTitle(forSectionName: n) } }
    }
    private func changed(_ n: Notification) {
        guard let old = parts else { return }
        func set(_ k: String) -> Set<NSManagedObject> { n.userInfo?[k] as? Set<NSManagedObject> ?? [] }
        if n.userInfo?[NSInvalidatedAllObjectsKey] != nil { return }
        let touched = set(NSUpdatedObjectsKey).union(set(NSRefreshedObjectsKey)).union(set(NSInsertedObjectsKey)).union(set(NSDeletedObjectsKey)).union(set(NSInvalidatedObjectsKey))
        guard let e = managedObjectContext._modelHere?.entitiesByName[fetchRequest.entityName ?? ""], touched.contains(where: { $0.entity.isKindOf(entity: e) }) else { return }
        guard let now = try? managedObjectContext.fetch(fetchRequest) else { return }
        // Who may have another place in the order: one that was fetched again always may.
        let keys = (fetchRequest.sortDescriptors ?? []).compactMap { $0.key?.split(separator: ".").first.map(String.init) }, again = set(NSRefreshedObjectsKey)
        tell(old, cut(now), touched) { [c = managedObjectContext] o in
            if again.contains(o) { return true }
            if let back = c._rolled[ObjectIdentifier(o)] { return keys.contains(where: back.contains) }
            let c = o.changedValuesForCurrentEvent()
            return keys.contains { c[$0] != nil }
        }
    }
    private func tell(_ old: [Section], _ new: [Section], _ touched: Set<NSManagedObject>, _ isSorted: (NSManagedObject) -> Bool) {
        func places(_ all: [Section]) -> ([ObjectIdentifier: IndexPath], [AnyObject]) {
            var at: [ObjectIdentifier: IndexPath] = [:], list: [AnyObject] = []
            for (s, x) in all.enumerated() { for (i, o) in x.all.enumerated() { at[ObjectIdentifier(o as AnyObject)] = IndexPath(item: i, section: s); list.append(o as AnyObject) } }
            return (at, list)
        }
        let (was, before) = places(old), (now, after) = places(new)
        let gone = before.filter { now[ObjectIdentifier($0)] == nil }, come = after.filter { was[ObjectIdentifier($0)] == nil }
        let kept = before.filter { now[ObjectIdentifier($0)] != nil }, keptNow = after.filter { was[ObjectIdentifier($0)] != nil }
        let names = old.map(\.name), names2 = new.map(\.name)
        // Who changed places among those that stay: as few as it takes, those that were touched first
        var moved = Set<ObjectIdentifier>()
        let isStill = kept.elementsEqual(keptNow, by: ===)
        if !isStill {
            let order = Dictionary(uniqueKeysWithValues: kept.enumerated().map { (ObjectIdentifier($1), $0) })
            let still = Self.longest(keptNow.map { (order[ObjectIdentifier($0)]!, ($0 as? NSManagedObject).map { touched.contains($0) } ?? false) })
            for (i, o) in keptNow.enumerated() where !still.contains(i) { moved.insert(ObjectIdentifier(o)) }
        }
        for o in kept where names[was[ObjectIdentifier(o)]!.section] != names2[now[ObjectIdentifier(o)]!.section] { moved.insert(ObjectIdentifier(o)) }
        // In sections, where some come or go as well, one whose order was touched has moved, also to where it was.
        if sectionNameKeyPath != nil, !gone.isEmpty || !come.isEmpty { for o in kept { if let o = o as? NSManagedObject, touched.contains(o), isSorted(o) { moved.insert(ObjectIdentifier(o)) } } }
        let updated = keptNow.filter { o in !moved.contains(ObjectIdentifier(o)) && (o as? NSManagedObject).map { touched.contains($0) } ?? false }
        if gone.isEmpty, come.isEmpty, moved.isEmpty, updated.isEmpty { parts = new; return }
        guard let d = delegate else { parts = new; return }
        let me = _any
        if hearsSnapshots(d) { parts = new; tell(d, new, keptNow.filter { ($0 as? NSManagedObject).map { touched.contains($0) } ?? false }); return }
        d.controllerWillChangeContent?(me)
        parts = new
        d.controller?(me, didChangeContentWith: CollectionDifference(ids(gone, was, old, come, now, new))!)
        for o in gone { d.controller?(me, didChange: o, at: was[ObjectIdentifier(o)], for: .delete, newIndexPath: nil) }
        for (i, n) in names2.enumerated() where !names.contains(n) { d.controller?(me, didChange: new[i], atSectionIndex: i, for: .insert) }
        for (i, n) in names.enumerated() where !names2.contains(n) { d.controller?(me, didChange: old[i], atSectionIndex: i, for: .delete) }
        for o in come { d.controller?(me, didChange: o, at: nil, for: .insert, newIndexPath: now[ObjectIdentifier(o)]) }
        for o in keptNow where moved.contains(ObjectIdentifier(o)) { d.controller?(me, didChange: o, at: was[ObjectIdentifier(o)], for: .move, newIndexPath: now[ObjectIdentifier(o)]) }
        for o in updated { d.controller?(me, didChange: o, at: was[ObjectIdentifier(o)], for: .update, newIndexPath: now[ObjectIdentifier(o)]) }
        d.controllerDidChangeContent?(me)
    }
    /// What a snapshot calls the section of a list that has none, as Apple's does
    private static var only: String { "d69e6c783a242772974cfc99189691b88e9d37c3" }
    private func hearsSnapshots(_ d: any NSFetchedResultsControllerDelegate) -> Bool {
        let hears: ((NSFetchedResultsController<any NSFetchRequestResult>, NSDiffableDataSourceSnapshotReference) -> Void)? = d.controller(_:didChangeContentWith:)
        return hears != nil
    }
    private func tell(_ d: any NSFetchedResultsControllerDelegate, _ new: [Section], _ updated: [AnyObject]) {
        let s = NSDiffableDataSourceSnapshotReference()
        s._sections = new.map { ((sectionNameKeyPath == nil ? Self.only : $0.name) as NSString, $0.all.compactMap { ($0 as? NSManagedObject)?._id ?? $0 as? NSManagedObjectID }) }
        s._reloaded = updated.compactMap { ($0 as? NSManagedObject)?._id }
        d.controller?(_any, didChangeContentWith: s)
    }
    private func ids(_ gone: [AnyObject], _ was: [ObjectIdentifier: IndexPath], _ old: [Section], _ come: [AnyObject], _ now: [ObjectIdentifier: IndexPath], _ new: [Section]) -> [CollectionDifference<NSManagedObjectID>.Change] {
        func flat(_ p: IndexPath, _ all: [Section]) -> Int { all[..<p.section].reduce(0) { $0 + $1.all.count } + p.item }
        return gone.compactMap { o in (o as? NSManagedObject).map { .remove(offset: flat(was[ObjectIdentifier(o)]!, old), element: $0._id, associatedWith: nil) } } + come.compactMap { o in (o as? NSManagedObject).map { .insert(offset: flat(now[ObjectIdentifier(o)]!, new), element: $0._id, associatedWith: nil) } }
    }
    /// The places of a longest rising row, with untouched ones rather than touched ones
    private static func longest(_ all: [(Int, Bool)]) -> Set<Int> {
        var tails: [Int] = [], before = [Int](repeating: -1, count: all.count)
        for (i, x) in all.enumerated() {
            var a = 0, b = tails.count
            while a < b { let m = (a + b) / 2; if all[tails[m]].0 < x.0 { a = m + 1 } else { b = m } }
            before[i] = a > 0 ? tails[a - 1] : -1
            if a == tails.count { tails.append(i) } else { tails[a] = i }
        }
        var out = Set<Int>(), at = tails.last ?? -1
        while at >= 0 { out.insert(at); at = before[at] }
        return out
    }
}
