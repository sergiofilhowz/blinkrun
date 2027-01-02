// Stores of an app's own: one that is read and written whole (`NSAtomicStore`), and one that is asked for each thing (`NSIncrementalStore`).
// What they give lies on a shelf in memory, so that all the rest finds it there as it finds what our own stores have.

/// What an app calls its objects: a text or a number for each. Inside they have numbers, as everywhere.
final class _Said {
    var all: [_Key: (entity: Int32, what: Any)] = [:], keys: [String: Int64] = [:]
}
extension NSPersistentStore {
    public final func _id(_ e: NSEntityDescription, _ what: Any) -> NSManagedObjectID {
        guard let shelf = _shelf, let said = _said, let n = shelf.entity(e.name ?? "") else { _raise(.invalidArgumentException, "The entity \(e.name ?? "(null)") isn't one of this store's") }
        let root = shelf.sorts[Int(n)].root, name = "\(root)/\(what)", pk = said.keys[name] ?? shelf.next(root), k = _Key(table: _base + root, pk: pk)
        said.keys[name] = pk
        said.all[k] = (n, what)
        return NSManagedObjectID(_entities[Int(n)] ?? e, self, k)
    }
    /// It is called something else from now on.
    public final func _rename(_ i: NSManagedObjectID, _ what: Any) {
        guard let x = _said?.all[i._key] else { return }
        _said!.keys["\(i._key.table - _base)/\(x.what)"] = nil
        _said!.keys["\(i._key.table - _base)/\(what)"] = i._key.pk
        _said!.all[i._key] = (x.entity, what)
    }
    public final func _what(_ i: NSManagedObjectID) -> Any {
        guard let x = _said?.all[i._key] else { _raise(.invalidArgumentException, "The object ID \(i) wasn't made by this store") }
        return x.what
    }
    private final func link(_ v: Any) -> _Link? {
        guard let i = v as? NSManagedObjectID ?? (v as? NSAtomicStoreCacheNode)?.objectID ?? (v as? NSManagedObject)?.objectID, let n = _shelf?.entity(i.entity.name ?? "") else { return nil }
        return _Link(entity: n, pk: i._key.pk)
    }
    private final func links(_ v: Any?) -> [_Link] {
        let all: [Any] = (v as? [Any]) ?? (v as? NSSet)?.allObjects ?? (v as? NSOrderedSet)?.array ?? (v as? Set<NSObject>).map { Array($0) } ?? []
        return all.compactMap(link)
    }
    /// A row of what is said under each name
    public final func _rowOf(_ i: NSManagedObjectID, _ version: Int32, _ says: (NSPropertyDescription) -> Any?) -> _Row {
        _Row(_shelf!.entity(i.entity.name ?? "")!, i._key.pk, version, i.entity._all.map { p in
            if p.isTransient { return .none }
            if let a = p as? NSAttributeDescription { return _Kept(says(p).flatMap(_unwrapped), as: a) }
            guard let r = p as? NSRelationshipDescription else { return .none }
            if r.isToMany { if _asks { return .none }; let all = links(says(p)); return all.isEmpty ? .none : .links(all) }
            return says(p).flatMap(_unwrapped).flatMap(link).map { .link($0) } ?? .none
        })
    }
    final func _linked(_ v: Any) -> [NSManagedObjectID] { links(v).compactMap { l in _entities[Int(l.entity)].map { NSManagedObjectID($0, self, _Key(table: _base + _shelf!.sorts[Int(l.entity)].root, pk: l.pk)) } } }
}
private func only(_ me: AnyObject, _ f: String) -> Never { _raise(.invalidArgumentException, "*** -\(f) only defined for abstract class.  Define -[\(NSStringFromClass(type(of: me))) \(f)]!") }

open class NSAtomicStoreCacheNode: NSObject, @unchecked Sendable {
    public let objectID: NSManagedObjectID
    open var propertyCache: NSMutableDictionary?
    public init(objectID i: NSManagedObjectID) { objectID = i }
    open override func value(forKey k: String) -> Any? { propertyCache?[k] }
    open override func setValue(_ v: Any?, forKey k: String) { if propertyCache == nil { propertyCache = NSMutableDictionary() }; if let v { propertyCache![k] = v } else { propertyCache!.removeObject(forKey: k) } }
}
open class NSAtomicStore: NSPersistentStore, @unchecked Sendable {
    private var nodes: [_Key: NSAtomicStoreCacheNode] = [:]
    open func load() throws { only(self, "load:") }
    open func save() throws { only(self, "save:") }
    open func newCacheNode(for o: NSManagedObject) -> NSAtomicStoreCacheNode { only(self, "newCacheNodeForManagedObject:") }
    open func updateCacheNode(_ n: NSAtomicStoreCacheNode, from o: NSManagedObject) { only(self, "updateCacheNode:fromManagedObject:") }
    open func newReferenceObject(for o: NSManagedObject) -> Any { only(self, "newReferenceObjectForManagedObject:") }
    open func willRemoveCacheNodes(_ n: Set<NSAtomicStoreCacheNode>) {}
    open func objectID(for e: NSEntityDescription, withReferenceObject r: Any) -> NSManagedObjectID { _id(e, r) }
    open func referenceObject(for i: NSManagedObjectID) -> Any { _what(i) }
    open func addCacheNodes(_ n: Set<NSAtomicStoreCacheNode>) { for one in n { nodes[one.objectID._key] = one } }
    open func cacheNodes() -> Set<NSAtomicStoreCacheNode> { Set(nodes.values) }
    open func cacheNode(for i: NSManagedObjectID) -> NSAtomicStoreCacheNode? { nodes[i._key] }

    /// Who is in a relationship to many may be told by that side alone: the other side is set after it.
    open override func _begins() throws {
        try load()
        guard let shelf = _shelf else { return }
        var rows: [_Key: _Row] = [:], backs: [(_Key, Int, _Link)] = []
        let order = nodes.keys.sorted { ($0.table, $0.pk) < ($1.table, $1.pk) }
        for k in order {
            let n = nodes[k]!, r = _rowOf(n.objectID, 1) { n.value(forKey: $0.name) }
            var all = r.values
            for (i, p) in n.objectID.entity._all.enumerated() { if let d = p as? NSRelationshipDescription, d._isDerived { if case .links(let l) = all[i] { for x in l { backs.append((_Key(table: _base + shelf.sorts[Int(x.entity)].root, pk: x.pk), d.inverseRelationship!._at, r.link)) } }; all[i] = .none } }
            rows[k] = _Row(r.entity, r.pk, 1, all)
        }
        for (k, i, l) in backs { if let r = rows[k], r.values[i].isNone { var all = r.values; all[i] = .link(l); rows[k] = _Row(r.entity, r.pk, 1, all) } }
        try shelf.commit(order.map { k in _Act(kind: .insert, entity: rows[k]!.entity, pk: k.pk, row: rows[k]!) }, author: nil, context: nil)
    }
    open override func _ids(_ all: [NSManagedObject]) throws -> [NSManagedObjectID] { all.map { objectID(for: $0.entity, withReferenceObject: newReferenceObject(for: $0)) } }
    open override func _hands(_ c: NSManagedObjectContext, _ new: [NSManagedObject], _ changed: [NSManagedObject], _ gone: [NSManagedObject]) throws {
        for o in new { let n = newCacheNode(for: o); nodes[o._id._key] = n }
        for o in new + changed { if let n = nodes[o._id._key] { updateCacheNode(n, from: o) } }
        let left = Set(gone.compactMap { nodes[$0._id._key] })
        if !left.isEmpty { willRemoveCacheNodes(left); for n in left { nodes[n.objectID._key] = nil } }
        try save()
    }
}

open class NSIncrementalStoreNode: NSObject, @unchecked Sendable {
    public let objectID: NSManagedObjectID
    open private(set) var version: UInt64
    private var values: [String: Any]
    public init(objectID i: NSManagedObjectID, withValues v: [String: Any], version n: UInt64) { (objectID, values, version) = (i, v, n) }
    open func update(withValues v: [String: Any], version n: UInt64) { (values, version) = (v, n) }
    open func value(for p: NSPropertyDescription) -> Any? { values[p.name] }
}
open class NSSaveChangesRequest: NSPersistentStoreRequest, @unchecked Sendable {
    public let insertedObjects: Set<NSManagedObject>?, updatedObjects: Set<NSManagedObject>?, deletedObjects: Set<NSManagedObject>?, lockedObjects: Set<NSManagedObject>?
    public init(inserted i: Set<NSManagedObject>?, updated u: Set<NSManagedObject>?, deleted d: Set<NSManagedObject>?, locked l: Set<NSManagedObject>?) { (insertedObjects, updatedObjects, deletedObjects, lockedObjects) = (i, u, d, l) }
    open override var requestType: NSPersistentStoreRequestType { .saveRequestType }
}
open class NSIncrementalStore: NSPersistentStore, @unchecked Sendable {
    open func execute(_ r: NSPersistentStoreRequest, with c: NSManagedObjectContext?) throws -> Any { only(self, "executeRequest:withContext:error:") }
    open func newValuesForObject(with i: NSManagedObjectID, with c: NSManagedObjectContext) throws -> NSIncrementalStoreNode { only(self, "newValuesForObjectWithID:withContext:error:") }
    open func newValue(forRelationship r: NSRelationshipDescription, forObjectWith i: NSManagedObjectID, with c: NSManagedObjectContext?) throws -> Any { only(self, "newValueForRelationship:forObjectWithID:withContext:error:") }
    open func obtainPermanentIDs(for all: [NSManagedObject]) throws -> [NSManagedObjectID] { only(self, "obtainPermanentIDsForObjects:error:") }
    open func newObjectID(for e: NSEntityDescription, referenceObject r: Any) -> NSManagedObjectID { _id(e, r) }
    open func referenceObject(for i: NSManagedObjectID) -> Any { _what(i) }
    open func managedObjectContextDidRegisterObjects(with all: [NSManagedObjectID]) {}
    open func managedObjectContextDidUnregisterObjects(with all: [NSManagedObjectID]) {}
    open class func identifierForNewStore(at u: URL) -> Any { UUID().uuidString }

    public final override var _asks: Bool { true }
    open override func _begins() throws { try loadMetadata() }
    open override func _ids(_ all: [NSManagedObject]) throws -> [NSManagedObjectID] { try obtainPermanentIDs(for: all) }
    open override func _hands(_ c: NSManagedObjectContext, _ new: [NSManagedObject], _ changed: [NSManagedObject], _ gone: [NSManagedObject]) throws { _ = try execute(NSSaveChangesRequest(inserted: Set(new), updated: Set(changed), deleted: Set(gone), locked: nil), with: c) }
    open override func _find(_ r: NSFetchRequest<any NSFetchRequestResult>, _ c: NSManagedObjectContext) throws -> [Any] { try execute(r, with: c) as? [Any] ?? [] }
    /// A relationship to one that the values don't say is asked for with them.
    open override func _rowNow(_ i: NSManagedObjectID, _ c: NSManagedObjectContext) -> _Row? {
        guard let n = try? newValuesForObject(with: i, with: c) else { return nil }
        return _rowOf(i, Int32(truncatingIfNeeded: n.version)) { p in n.value(for: p) ?? (p as? NSRelationshipDescription).flatMap { $0.isToMany ? nil : try? self.newValue(forRelationship: $0, forObjectWith: i, with: c) } }
    }
    open override func _links(_ i: NSManagedObjectID, _ r: NSRelationshipDescription, _ c: NSManagedObjectContext) -> [NSManagedObjectID] { (try? newValue(forRelationship: r, forObjectWith: i, with: c)).map(_linked) ?? [] }
    open override func _knows(_ i: NSManagedObjectID, _ now: Bool) { if now { managedObjectContextDidRegisterObjects(with: [i]) } else { managedObjectContextDidUnregisterObjects(with: [i]) } }
}

extension NSManagedObjectContext {
    /// A store of an app's own finds, sorts and cuts by itself, and what waits here is set right afterwards. Nil when none is asked.
    final func _askedOf(_ r: NSFetchRequest<any NSFetchRequestResult>, _ e: NSEntityDescription) throws -> [Any]? {
        guard NSPersistentStore._hasOwn, parent == nil, let all = persistentStoreCoordinator?.persistentStores.filter({ s in r.affectedStores?.contains { $0 === s } ?? true }), all.contains(where: \._asks) else { return nil }
        processPendingChanges()
        r.entity = e
        let hasMore = r.includesPendingChanges && _inserted.count + _updated.count + _deleted.count > 0
        // The store can't count what it hasn't got yet.
        if hasMore, r.resultType.contains(.countResultType) { let c = r.copy() as! NSFetchRequest<any NSFetchRequestResult>; c.resultType = .managedObjectIDResultType; return [NSNumber(value: try _askedOf(c, e)!.count)] }
        var found: [Any] = []
        for s in all where s._shelf?.entity(e.name ?? "") != nil {
            if s._asks { found += try s._find(r, self) } else { let c = r.copy() as! NSFetchRequest<any NSFetchRequestResult>; c.affectedStores = [s]; found += try _fetch(c) }
        }
        if r.resultType.contains(.countResultType) { return [NSNumber(value: found.reduce(0) { $0 + (($1 as? NSNumber)?.intValue ?? 0) })] }
        if r.resultType.contains(.dictionaryResultType) { return found }
        let asIDs = r.resultType.contains(.managedObjectIDResultType)
        var who = found.compactMap { $0 as? NSManagedObject ?? ($0 as? NSManagedObjectID).map(_object) }
        if hasMore {
            var seen = Set<ObjectIdentifier>()
            let q = _Question(self, nil, nil), test = r.predicate.map { q.test($0, e) }
            let waiting = (_updated.list + _inserted.list).filter { o in seen.insert(ObjectIdentifier(o)).inserted && o._state.isDisjoint(with: [.deleted, .gone]) && (r.includesSubentities ? o.entity.isKindOf(entity: e) : o.entity.name == e.name) && (test.map { $0(.object(o)) == 1 } ?? true) }
            who.removeAll { !$0._state.isDisjoint(with: [.updated, .deleted, .gone]) }
            if !waiting.isEmpty { who += waiting; if let by = r.sortDescriptors, !by.isEmpty { who = _sorted(who.map { .object($0) }, e, by).map { _object($0) } } }
            if r.fetchLimit > 0 { who = Array(who.prefix(r.fetchLimit)) }
        }
        if asIDs { return who.map(\._id) }
        if !r.returnsObjectsAsFaults { for o in who where o._state.contains(.fault) { o._fire() } }
        return who
    }
}
