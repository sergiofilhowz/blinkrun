import Dispatch

// Where an app works with its objects. Nothing that is done here is seen elsewhere until it is saved: into the store, or into the context
// above this one.

@_foreign public enum NSManagedObjectContextConcurrencyType: UInt, Sendable { case confinementConcurrencyType = 0, privateQueueConcurrencyType, mainQueueConcurrencyType }
extension NSNotification.Name {
    public static let NSManagedObjectContextObjectsDidChange = Self("NSObjectsChangedInManagingContextNotification"), NSManagedObjectContextWillSave = Self("NSManagingContextWillSaveChangesNotification"), NSManagedObjectContextDidSave = Self("NSManagingContextDidSaveChangesNotification")
    public static let NSManagedObjectContextDidSaveObjectIDs = Self("NSManagedObjectContextDidSaveObjectIDsNotification"), NSManagedObjectContextDidMergeChangesObjectIDs = Self("NSManagedObjectContextDidMergeChangesObjectIDsNotification")
}
public let NSInsertedObjectsKey = "inserted", NSUpdatedObjectsKey = "updated", NSDeletedObjectsKey = "deleted", NSRefreshedObjectsKey = "refreshed", NSInvalidatedObjectsKey = "invalidated", NSInvalidatedAllObjectsKey = "invalidatedAll", NSManagedObjectContextQueryGenerationKey = "newQueryGeneration"
public let NSInsertedObjectIDsKey = "inserted_objectIDs", NSUpdatedObjectIDsKey = "updated_objectIDs", NSDeletedObjectIDsKey = "deleted_objectIDs", NSRefreshedObjectIDsKey = "refreshed_objectIDs", NSInvalidatedObjectIDsKey = "invalidated_objectIDs"
public var NSErrorMergePolicy: AnyObject { NSMergePolicy.error }
public var NSMergeByPropertyStoreTrumpMergePolicy: AnyObject { NSMergePolicy.mergeByPropertyStoreTrump }
public var NSMergeByPropertyObjectTrumpMergePolicy: AnyObject { NSMergePolicy.mergeByPropertyObjectTrump }
public var NSOverwriteMergePolicy: AnyObject { NSMergePolicy.overwrite }
public var NSRollbackMergePolicy: AnyObject { NSMergePolicy.rollback }

open class NSManagedObjectContext: NSObject, NSCoding, @unchecked Sendable {
    open func encode(with c: NSCoder) { unready("an archive of an NSManagedObjectContext") }
    public struct ConcurrencyType: RawRepresentable, Hashable, Sendable {
        public let rawValue: NSManagedObjectContextConcurrencyType
        public init(rawValue: NSManagedObjectContextConcurrencyType) { self.rawValue = rawValue }
        public static let privateQueue = Self(rawValue: .privateQueueConcurrencyType), mainQueue = Self(rawValue: .mainQueueConcurrencyType), main = Self.mainQueue, `private` = Self.privateQueue
    }
    public enum ScheduledTaskType: Sendable { case immediate, enqueued }
    public enum NotificationKey: String, Sendable {
        case insertedObjects = "inserted", updatedObjects = "updated", deletedObjects = "deleted", refreshedObjects = "refreshed", invalidatedObjects = "invalidated", invalidatedAllObjects = "invalidatedAll", queryGeneration = "newQueryGeneration"
        case insertedObjectIDs = "inserted_objectIDs", updatedObjectIDs = "updated_objectIDs", deletedObjectIDs = "deleted_objectIDs", refreshedObjectIDs = "refreshed_objectIDs", invalidatedObjectIDs = "invalidated_objectIDs"
    }
    public static let willSaveObjectsNotification = Notification.Name.NSManagedObjectContextWillSave, didSaveObjectsNotification = Notification.Name.NSManagedObjectContextDidSave, didChangeObjectsNotification = Notification.Name.NSManagedObjectContextObjectsDidChange
    public static let didSaveObjectIDsNotification = Notification.Name.NSManagedObjectContextDidSaveObjectIDs, didMergeChangesObjectIDsNotification = Notification.Name.NSManagedObjectContextDidMergeChangesObjectIDs

    public final let concurrencyType: NSManagedObjectContextConcurrencyType
    private final let queue: DispatchQueue
    final lazy var _lock = NSRecursiveLock()
    private static let here = DispatchSpecificKey<ObjectIdentifier>()
    open var name: String?, transactionAuthor: String?
    /// SwiftData's context, whose objects are in this one
    public final weak var _owner: AnyObject?
    open var undoManager: UndoManager?
    open var mergePolicy: Any = NSMergePolicy.error
    open var userInfo = NSMutableDictionary()
    open var propagatesDeletesAtEndOfEvent = true, shouldDeleteInaccessibleFaults = true
    open var stalenessInterval: TimeInterval = -1
    open var retainsRegisteredObjects = false { didSet { kept = retainsRegisteredObjects ? known.values.map { $0.takeUnretainedValue() } : [] } }
    private final var kept: [NSManagedObject] = []

    open var persistentStoreCoordinator: NSPersistentStoreCoordinator? { get { parent?.persistentStoreCoordinator ?? own } set { own = newValue; listen() } }
    private final var own: NSPersistentStoreCoordinator?
    open var parent: NSManagedObjectContext? { didSet { parent?.hasBelow = true; listen() } }
    private final var hasBelow = false
    final var _modelHere: NSManagedObjectModel? { persistentStoreCoordinator?.managedObjectModel }

    public init(concurrencyType t: NSManagedObjectContextConcurrencyType) {
        concurrencyType = t
        queue = t == .mainQueueConcurrencyType ? .main : DispatchQueue(label: "NSManagedObjectContext 0x")
        super.init()
        if t == .mainQueueConcurrencyType { Self.main = self } else { queue.setSpecific(key: Self.here, value: ObjectIdentifier(self)) }
    }
    public required init?(coder: NSCoder) { unready("an archive of an NSManagedObjectContext") }
    public convenience init(_ t: ConcurrencyType) { self.init(concurrencyType: t.rawValue) }
    public convenience override init() { self.init(concurrencyType: .confinementConcurrencyType) }
    // (All of them are held first: the values of one may be all that another lives by.)
    deinit { for o in known.values.map({ $0.takeUnretainedValue() }) { (o._context, o._held) = (nil, nil); o._values = []; o._state = [.fault, .gone] }; listener.map { NotificationCenter.default.removeObserver($0) } }

    // MARK: Its turn

    private final var isHere: Bool { concurrencyType == .mainQueueConcurrencyType ? Thread.isMainThread : concurrencyType == .confinementConcurrencyType || DispatchQueue.getSpecific(key: Self.here) == ObjectIdentifier(self) }
    open func perform(_ block: @escaping () -> Void) { queue.async { self.turn(block) } }
    open func performAndWait(_ block: () -> Void) { if isHere { turn(block) } else { queue.sync { turn(block) } } }
    public final func performAndWait<T>(_ block: () throws -> T) rethrows -> T { try isHere ? turn(block) : queue.sync { try turn(block) } }
    public final func perform<T>(schedule: ScheduledTaskType = .immediate, _ block: @escaping () throws -> T) async rethrows -> T { try await later(schedule, block) { throw $0 } }
    private final func later<T>(_ schedule: ScheduledTaskType, _ block: @escaping () throws -> T, _ failed: (any Error) throws -> T) async rethrows -> T {
        if schedule == .immediate, isHere { return try turn(block) }
        let r: Result<T, any Error> = await withCheckedContinuation { c in queue.async { c.resume(returning: Result { try self.turn(block) }) } }
        switch r { case .success(let v): return v; case .failure(let e): return try failed(e) }
    }
    private final var depth = 0
    /// Whose turn it is, for requests that find their context by themselves
    nonisolated(unsafe) private static weak var now: NSManagedObjectContext?
    nonisolated(unsafe) private static weak var main: NSManagedObjectContext?
    static var _here: NSManagedObjectContext? { now ?? main }
    private final func turn<T>(_ f: () throws -> T) rethrows -> T {
        depth += 1
        let was = Self.now
        Self.now = self
        defer { depth -= 1; Self.now = was; if depth == 0, concurrencyType != .mainQueueConcurrencyType { processPendingChanges() } }
        return try f()
    }

    // MARK: Who is here

    private final var known: [_Key: Unmanaged<NSManagedObject>] = [:]
    final var _inserted = _Many(), _updated = _Many(), _deleted = _Many()
    /// What is new since the last event
    private final var waiting = _Many(), fresh = _Many(), removed = _Many(), refreshed = _Many(), invalid = _Many(), unspread: [NSManagedObject] = []
    /// Who was deleted by others. They go with the next save, or as soon as nobody has them.
    private struct Leaving { weak var object: NSManagedObject? }
    private final var leaving: [Leaving] = [], hasMerged = false
    final var _changing: [ObjectIdentifier: [Int: [NSManagedObject]]] = [:]
    /// Objects that had another name until they were saved, for the contexts below
    private final var moved: [_Key: NSManagedObjectID] = [:]
    private final var planned = false, processing = false, isSaving = false
    /// SwiftData's: one that was deleted before it was ever saved is among the new and among the deleted ones until something is saved.
    public final var _showsAll = false

    open var registeredObjects: Set<NSManagedObject> { Set(known.values.map { $0.takeUnretainedValue() }) }
    open var insertedObjects: Set<NSManagedObject> { Set(_inserted.list) }
    open var updatedObjects: Set<NSManagedObject> { Set(_updated.list.filter { $0.isUpdated }) }
    open var deletedObjects: Set<NSManagedObject> { Set(_deleted.list) }
    /// The same in the order in which they came
    public final var _newObjects: [NSManagedObject] { _inserted.list }
    public final var _changedObjects: [NSManagedObject] { _updated.list.filter { $0.isUpdated } }
    public final var _goneObjects: [NSManagedObject] { _deleted.list }
    open var hasChanges: Bool { isRolling || _inserted.count + _deleted.count > 0 || _updated.count > 0 }
    /// What who watches `hasChanges` knows
    private final var hadChanges = false, isRolling = false
    private final func tells() { let now = hasChanges; if now != hadChanges { hadChanges = now; if _isWatched(self) { changed(\NSManagedObjectContext.hasChanges, from: !now, to: now) } } }

    final func _forget(_ o: NSManagedObject) { if NSPersistentStore._hasOwn { o._id.persistentStore?._knows(o._id, false) }; if known[o._id._key]?.toOpaque() == Unmanaged.passUnretained(o).toOpaque() { known[o._id._key] = nil } }
    private final func register(_ o: NSManagedObject) { known[o._id._key] = Unmanaged.passUnretained(o); if retainsRegisteredObjects { kept.append(o) }; if NSPersistentStore._hasOwn { o._id.persistentStore?._knows(o._id, true) } }
    final func _registered(_ k: _Key) -> NSManagedObject? { known[k]?.takeUnretainedValue() ?? moved[k].flatMap { known[$0._key]?.takeUnretainedValue() } }

    /// An object that is known by its name alone so far
    final func _object(_ id: NSManagedObjectID) -> NSManagedObject {
        if let o = _registered(id._key) { return o }
        NSManagedObject.found = (id, self)
        let o = id.entity._type.init(entity: id.entity, insertInto: self)
        if o._context == nil { o._context = self }
        register(o)
        return o
    }
    final func _key(_ l: _Link, near o: NSManagedObject) -> _Key {
        if l.entity < 0 || l.entity >= 4096 { return _Key(table: l.entity, pk: l.pk) }
        guard let s = o._id.persistentStore, let shelf = s._shelf else { return _Key(table: -2, pk: 0) }
        return _Key(table: s._base + shelf.sorts[Int(l.entity)].root, pk: l.pk)
    }
    final func _object(_ l: _Link, near o: NSManagedObject) -> NSManagedObject? {
        let k = _key(l, near: o)
        if let there = _registered(k) { return there._state.contains(.gone) ? nil : there }
        if l.entity >= 0, l.entity < 4096, let s = o._id.persistentStore {
            guard let e = s._entities[Int(l.entity)] else { return nil }
            return _object(NSManagedObjectID(e, s, k))
        }
        return _identify(k).map { _object($0) }
    }
    final func _identify(_ k: _Key) -> NSManagedObjectID? { _registered(k)?._id ?? moved[k] ?? parent?._identify(k) ?? own?._identify(k) }

    /// What the store, or the context above, has of it now
    final func _newest(_ o: NSManagedObject) -> _Row? {
        if NSPersistentStore._hasOwn, parent == nil, let s = o._id.persistentStore, s._asks { return s._rowNow(o._id, self) }
        guard let parent else {
            guard !o._id.isTemporaryID, let s = o._id.persistentStore else { return nil }
            if _owner == nil, _pins.isEmpty, let r = s._older.row(o._id._key, within: stalenessInterval) { return r }
            let r = shelf(s)?.row(o._id._key.table - s._base, o._id._key.pk)
            if _owner == nil { r?.readers |= s._bit }
            return r
        }
        guard let id = parent._identify(o._id._key) else { return nil }
        let p = parent._object(id)
        if p._state.contains(.fault) { p._fire() }
        if !p._state.isDisjoint(with: [.gone, .deleted]) { return nil }
        let all = p._values.enumerated().map { i, v -> _Kept in
            switch v {
            case .one(let x): return .link(_Link(entity: x._id._key.table, pk: x._id._key.pk))
            case .link(let l): let k = parent._key(l, near: p); return .link(_Link(entity: k.table, pk: k.pk))
            case .many, .links: return .none
            default: return v
            }
        }
        return _Row(0, o._id._key.pk, 0, all)
    }
    /// Who is on the other side of a relationship to many, by what was saved
    final func _members(of o: NSManagedObject, _ r: NSRelationshipDescription, _ v: _Kept, committed: Bool = false) -> _Many {
        if let parent {
            guard let id = parent._identify(o._id._key) else { return _Many() }
            return _Many(parent._object(id)._many(r._at).map { _object($0._id) })
        }
        if NSPersistentStore._hasOwn, let s = o._id.persistentStore, s._asks { return _Many(s._links(o._id, r, self).map { _object($0) }.filter { committed || !$0._state.contains(.deleted) }) }
        if case .links(let all) = v { return _Many(all.compactMap { _object($0, near: o) }) }
        guard let s = o._id.persistentStore, let shelf = shelf(s), r._isDerived, let e = shelf.entity(o.entity.name ?? ""), let m = shelf.sorts[Int(e)].many.first(where: { $0.place == r._at }) else { return _Many() }
        let all = shelf.back(m, to: o._id._key.pk).compactMap { _object($0, near: o) }
        return _Many(committed ? all : all.filter { !$0._state.contains(.deleted) || $0._values.isEmpty || $0._one(m.back) === o })
    }
    final func _fetched(_ o: NSManagedObject, _ p: NSFetchedPropertyDescription) -> [NSManagedObject] {
        guard let r = p.fetchRequest?.copy() as? NSFetchRequest<any NSFetchRequestResult> else { return [] }
        r.predicate = r.predicate?.withSubstitutionVariables(["FETCH_SOURCE": o, "FETCHED_PROPERTY": p])
        return (try? _fetch(r)) as? [NSManagedObject] ?? []
    }
    /// An object is asked for what it has, and the store doesn't know it: whether it goes on with nothing in it, as one that is deleted
    open func shouldHandleInaccessibleFault(_ o: NSManagedObject, for i: NSManagedObjectID, triggeredByProperty p: NSPropertyDescription?) -> Bool { shouldDeleteInaccessibleFaults }
    /// A fault whose row isn't there any more
    final func _lost(_ o: NSManagedObject) { o._state.insert(.deleted); _deleted.add(o); tells() }

    open func registeredObject(for id: NSManagedObjectID) -> NSManagedObject? { _registered(id._key) }
    open func object(with id: NSManagedObjectID) -> NSManagedObject { _object(id) }
    open func existingObject(with id: NSManagedObjectID) throws -> NSManagedObject {
        let o = _object(id), isFault = o._state.contains(.fault)
        if isFault ? _newest(o) != nil : o._state.isDisjoint(with: [.gone, .deleted]) { if isFault { o._fire() }; return o }
        throw _wrong(NSManagedObjectReferentialIntegrityError, [NSAffectedObjectsErrorKey: [o], NSUnderlyingErrorKey: _wrong(NSManagedObjectReferentialIntegrityError, ["objectID": id])])
    }

    // MARK: Changes

    final func _waits(_ o: NSManagedObject) { waiting.add(o); soon() }
    final func _note(_ o: NSManagedObject) { _updated.add(o); o._held = o._model; tells() }
    private final func soon() {
        if planned || processing { return }
        planned = true
        queue.async { [weak self] in guard let self else { return }; planned = false; processPendingChanges() }
    }
    open func insert(_ o: NSManagedObject) {
        if o._context === self {
            if o._state.contains(.deleted) { o._state.remove(.deleted); _deleted.remove(o, ordered: true); unspread.removeAll { $0 === o }; removed.remove(o, ordered: true) }
            return
        }
        if let c = o._context { fatalError("An NSManagedObjectContext cannot insert an object that is in another: '\(o)' is in '\(c)'") }
        if _modelHere?.entitiesByName[o.entity.name ?? ""] == nil { fatalError("An NSManagedObject may only be inserted into a context whose coordinator has its entity: \(o.entity.name ?? "")") }
        o._context = self
        o._state = .inserted
        register(o)
        _inserted.add(o)
        fresh.add(o)
        tells()
        soon()
        o.awakeFromInsert()
    }
    open func delete(_ o: NSManagedObject) {
        guard o._context === self else { if o._context == nil { return }; fatalError("An NSManagedObjectContext cannot delete objects in other contexts.") }
        if o._state.contains(.deleted) { return }
        if o._state.contains(.fault) { guard _newest(o) != nil else { return }; o._fire() }
        o.prepareForDeletion()
        if o._before == nil { o._before = .init(values: o._values, state: o._state, marks: o._marks) }
        o._state.insert(.deleted)
        o._willChange(-2)
        _deleted.add(o)
        unspread.append(o)
        removed.add(o)
        tells()
        if !propagatesDeletesAtEndOfEvent { spread() }
        soon()
    }
    /// Follows the relationships of what was deleted.
    private final func spread() {
        var i = 0
        while i < unspread.count {
            let o = unspread[i]
            i += 1
            for p in o.entity._all {
                guard let r = p as? NSRelationshipDescription else { continue }
                let there = r.isToMany ? o._many(r._at) : o._one(r._at).map { [$0] } ?? []
                switch r.deleteRule {
                case .cascadeDeleteRule:
                    for x in there where !x._state.contains(.deleted) { delete(x) }
                    fallthrough
                // Models of SwiftData's that go together keep one another.
                case .nullifyDeleteRule: if let back = r.inverseRelationship { for x in there where _owner == nil || !x._state.contains(.deleted) { x._lose(back, o) } }
                case .denyDeleteRule, .noActionDeleteRule: break
                }
            }
        }
        unspread = []
        // What was never saved needn't be deleted.
        if _showsAll, !isSaving { return }
        for o in _deleted.list where o._state.contains(.inserted) { _inserted.remove(o, ordered: true); _updated.remove(o, ordered: true); _deleted.remove(o, ordered: true); if fresh.place(o) != nil { fresh.remove(o, ordered: true); removed.remove(o, ordered: true) } else { removed.add(o) }; out(o) }
    }
    /// Nothing of it is to be saved.
    final func _unlist(_ o: NSManagedObject) {
        for m in [_inserted, _updated, waiting, fresh] { m.remove(o, ordered: true) }
        o._state.subtract([.inserted, .updated])
        (o._marks, o._held) = (_Marks(), nil)
    }
    /// It isn't of this context any more.
    private final func out(_ o: NSManagedObject) { _forget(o); (o._context, o._held) = (nil, nil); o._state.subtract([.inserted, .updated, .deleted]); o._state.insert(.gone) }

    /// Under this name each notice has whose it is.
    private static var whose: String { "managedObjectContext" }
    open func processPendingChanges() {
        if processing { return }
        processing = true
        spread()
        guard waiting.count + fresh.count + removed.count + refreshed.count + invalid.count > 0 else { processing = false; return }
        let (w, f, d, r, v) = (waiting, fresh, removed, refreshed, invalid)
        (waiting, fresh, removed, refreshed, invalid) = (_Many(), _Many(), _Many(), _Many(), _Many())
        if let undoManager, undoManager.isUndoRegistrationEnabled {
            var list: [(NSManagedObject, NSManagedObject.Before)] = []
            for o in f.list { list.append((o, .init(values: o._values, state: .gone, marks: o._marks))) }
            for o in w.list where f.place(o) == nil { if let b = o._before { list.append((o, b)) } }
            for o in d.list where w.place(o) == nil && f.place(o) == nil { if let b = o._before { list.append((o, b)) } }
            if !list.isEmpty { undoManager.registerUndo(withTarget: self) { $0.back(list) } }
        }
        var about: [AnyHashable: Any] = [Self.whose: _PFWeakReference(self)]
        func say(_ k: String, _ m: [NSManagedObject]) { if !m.isEmpty { about[k] = Set(m) } }
        say(NSInsertedObjectsKey, f.list)
        say(NSUpdatedObjectsKey, w.list.filter { f.place($0) == nil && d.place($0) == nil && $0._context === self })
        say(NSDeletedObjectsKey, d.list)
        say(NSRefreshedObjectsKey, r.list)
        say(NSInvalidatedObjectsKey, v.list)
        if hasMerged { hasMerged = false; about["NSObjectsChangedByMergeChangesKey"] = Set<NSManagedObject>() }
        processing = false
        NotificationCenter.default.post(name: .NSManagedObjectContextObjectsDidChange, object: self, userInfo: about)
        for o in w.list { o._before = nil }
        for o in d.list { o._before = nil }
        leaving.removeAll { $0.object == nil }
    }
    /// Makes objects what they were, and notes how to come forth again.
    private final func back(_ list: [(NSManagedObject, NSManagedObject.Before)]) {
        processPendingChanges()
        var other: [(NSManagedObject, NSManagedObject.Before)] = []
        for (o, b) in list.reversed() {
            let wasOut = o._context == nil, isOut = b.state.contains(.gone)
            if !wasOut, o._state.contains(.fault) { o._fire() }
            // What was done may have been saved since. Then to take it back is a change as well, which is to be saved.
            let isThere = !wasOut && o._row != nil
            other.append((o, .init(values: o._values, state: wasOut ? .gone : o._state, marks: o._marks)))
            o._willChange(-1)
            if isOut {
                // As before it came, it has nothing.
                if isThere { o._state.insert(.deleted); sort(o); removed.add(o); tells(); o._tells { o._values = o.entity._nothing } }
                else if !wasOut { _inserted.remove(o, ordered: true); _updated.remove(o, ordered: true); _deleted.remove(o, ordered: true); out(o); removed.add(o) }
                continue
            }
            let set = o._values.count == b.values.count ? o._values.indices.filter { !_Kept.same(o._values[$0], b.values[$0]) } : [], had = o._values
            o._values = b.values
            if wasOut { o._context = self; o._state = b.state; register(o) }
            let was = o._state, hadAny = !wasOut && !was.isDisjoint(with: [.inserted, .updated, .deleted])
            var now = b.state.intersection([.inserted, .updated, .deleted])
            if isThere {
                for i in set { o._marks[i] = true }
                for i in b.marks.all { o._marks[i] = true }
                for i in o._marks.all where o._isSame(i) { o._marks[i] = false }
                now.remove(.inserted)
                if o._marks.isEmpty { now.remove(.updated) } else { now.insert(.updated) }
            } else {
                o._marks = b.marks
                if o._row == nil { now.insert(.inserted) }
            }
            // First it is known that there are changes, and then which; and when there are none any more, last.
            func put() { o._values = had; o._tells(set) { o._values = b.values } }
            if hadAny { put() }
            o._state = was.subtracting([.inserted, .updated, .deleted, .gone]).union(now)
            sort(o)
            tells()
            if !hadAny { put() }
            if wasOut || was.contains(.deleted) && !o._state.contains(.deleted) { fresh.add(o) } else if !was.contains(.deleted) && o._state.contains(.deleted) { removed.add(o) } else { waiting.add(o) }
            o.awake(fromSnapshotEvents: wasOut ? .undoDeletion : was.contains(.deleted) ? .undoDeletion : .undoUpdate)
        }
        undoManager?.registerUndo(withTarget: self) { $0.back(other) }
        let m = undoManager
        undoManager = nil
        processPendingChanges()
        undoManager = m
    }
    /// Puts an object into the lists that its state asks for.
    private final func sort(_ o: NSManagedObject) {
        if o._state.contains(.inserted) { _inserted.add(o) } else { _inserted.remove(o, ordered: true) }
        if o._state.contains(.updated) { _updated.add(o) } else { _updated.remove(o, ordered: true) }
        if o._state.contains(.deleted) { _deleted.add(o) } else { _deleted.remove(o, ordered: true) }
    }
    open func undo() { processPendingChanges(); undoManager?.undo() }
    open func redo() { undoManager?.redo() }
    /// What changes of whom while all goes back, for who keeps an order
    private(set) final var _rolled: [ObjectIdentifier: [String]] = [:]
    open func rollback() {
        processPendingChanges()
        undoManager?.removeAllActions()
        left()
        guard hasChanges else { return }
        let new = _inserted.list, gone = _deleted.list.filter { !$0._state.contains(.inserted) }, changed = _updated.list.filter { $0._state.isDisjoint(with: [.inserted, .deleted]) }
        // Who was set to what it had already is told of once.
        _rolled = Dictionary(uniqueKeysWithValues: changed.map { o in (ObjectIdentifier(o), o._marks.all.filter { !o._isSame($0) }.map { o.entity._all[$0].name }) })
        let other = changed.filter { !_rolled[ObjectIdentifier($0)]!.isEmpty }
        for o in new { o._state.insert(.deleted) }
        for o in changed + gone {
            o._willChange(-1)
            o._tells(o._marks.all.filter { !o._isSame($0) }) { if let r = o._row { o._values = r.values } else { o._values = []; o._state.insert(.fault) }; o._marks = _Marks() }
        }
        // Apple's tells twice: while those that go are still there and those that come back are still deleted, and when they aren't. What was
        // changed has its old values both times, and counts as changed yet.
        isRolling = true
        func tell(_ changed: [NSManagedObject]) {
            var about: [AnyHashable: Any] = [Self.whose: _PFWeakReference(self)]
            for (k, l) in [(NSInsertedObjectsKey, gone), (NSUpdatedObjectsKey, changed), (NSDeletedObjectsKey, new)] where !l.isEmpty { about[k] = Set(l) }
            NotificationCenter.default.post(name: .NSManagedObjectContextObjectsDidChange, object: self, userInfo: about)
        }
        tell(changed)
        (_inserted, _deleted, _updated) = (_Many(), _Many(), _Many(other))
        for o in new { o._state.subtract([.inserted, .updated, .deleted]) }
        for o in gone { o._state.subtract([.updated, .deleted]) }
        for o in changed { o._state.remove(.updated) }
        for o in other { o._state.insert(.updated) }
        tell(other)
        _updated = _Many()
        for o in new { out(o) }
        for o in changed + gone { o._state.remove(.updated); o.awake(fromSnapshotEvents: .rollback) }
        for o in changed + gone + new { (o._before, o._held) = (nil, nil) }
        (waiting, isRolling, _rolled) = (_Many(), false, [:])
        tells()
        processPendingChanges()
    }
    open func reset() {
        let all = known.values.map { $0.takeUnretainedValue() }
        undoManager?.removeAllActions()
        (_inserted, _updated, _deleted, waiting, fresh, removed, refreshed, invalid, unspread) = (_Many(), _Many(), _Many(), _Many(), _Many(), _Many(), _Many(), _Many(), [])
        (known, moved, kept, _pins) = ([:], [:], [], [:])
        tells()
        for o in all {
            let lose = { (o._context, o._held) = (nil, nil); (o._values, o._row, o._seen, o._before, o._marks) = ([], nil, nil, nil, _Marks()); o._state = [.fault, .gone] }
            if o._state.contains(.fault) { lose() } else { o._tells(nil, lose) }
        }
        NotificationCenter.default.post(name: .NSManagedObjectContextObjectsDidChange, object: self, userInfo: [NSInvalidatedAllObjectsKey: NSMutableArray(array: all.map(\._id)), Self.whose: _PFWeakReference(self)])
    }
    /// With `mergeChanges`, what was set here stays as it was set and the rest becomes what the store has.
    open func refresh(_ o: NSManagedObject, mergeChanges: Bool) {
        guard o._context === self, o._state.isDisjoint(with: [.fault, .inserted]) else { return }
        if mergeChanges, !o._marks.isEmpty {
            guard let r = _newest(o) else { return }
            // It goes away and comes back, and then once more with what was set here.
            o.willTurnIntoFault()
            o.didTurnIntoFault()
            let mine = o._values
            o._values = r.values
            o._quietly { o.awakeFromFetch() }
            o._values = mine
            renew(o, r, always: true)
            o._quietly { o.awakeFromFetch() }
        } else { fault(o, merging: mergeChanges) }
        o.awake(fromSnapshotEvents: .refresh)
        refreshed.add(o)
        soon()
    }
    /// Takes over a newer row, and keeps what was set here.
    final func renew(_ o: NSManagedObject, _ r: _Row, always: Bool = false) {
        if o._row === r, !always { return }
        o._willChange(-1)
        var all = r.values
        for i in o._marks.all {
            let mine = o._values[i]
            // Of a list only what was added and removed here is ours.
            if case .many(let m) = mine, let d = o.entity._all[i] as? NSRelationshipDescription, let old = o._row {
                let before = _members(of: o, d, old.values[i], committed: true), now = _members(of: o, d, r.values[i])
                for x in before.list where m?.place(x) == nil { now.remove(x, ordered: d.isOrdered) }
                for x in m?.list ?? [] where before.place(x) == nil { now.add(x) }
                all[i] = .many(now)
            } else { all[i] = mine }
        }
        o._tells { (o._row, o._values) = (r, all) }
    }
    private final func fault(_ o: NSManagedObject, merging: Bool) {
        o.willTurnIntoFault()
        o._willChange(-1)
        // Who watches it hears that it has nothing, or with `merging` what the store has now: then it is asked, and is no fault any more.
        NSManagedObject._asked = merging ? o : nil
        defer { NSManagedObject._asked = nil }
        o._tells(nothing: !merging) {
            _updated.remove(o, ordered: true)
            if o._state.contains(.deleted) { _deleted.remove(o, ordered: true) }
            waiting.remove(o, ordered: true)
            (o._values, o._row, o._seen, o._before, o._marks) = ([], nil, _owner == nil ? o._row : nil, nil, _Marks())
            o._state.subtract([.updated, .deleted])
            o._state.insert(.fault)
        }
        tells()
        o.didTurnIntoFault()
    }
    /// Who watches one that has nothing new hears that it has nothing at all, and it stays a fault.
    open func refreshAllObjects() { for o in registeredObjects where !o.isFault && !o.isInserted { refresh(o, mergeChanges: !o._marks.isEmpty) } }
    open func detectConflicts(for o: NSManagedObject) { if !o._state.contains(.updated) { o._state.insert(.updated); _updated.add(o) } }
    open func assign(_ o: Any, to s: NSPersistentStore) { guard let o = o as? NSManagedObject else { return }; assigned[ObjectIdentifier(o)] = s }
    private final var assigned: [ObjectIdentifier: NSPersistentStore] = [:]

    // MARK: Which state of the store it sees

    /// Where it is among what is let go of when the event is over
    final var lent = 0
    final var _pins: [ObjectIdentifier: _Shelf] = [:]
    final func shelf(_ s: NSPersistentStore) -> _Shelf? { if _pins.isEmpty { return s._shelf }; return s._shelf.map { _pins[ObjectIdentifier($0)] ?? $0 } }
    open private(set) var queryGenerationToken: NSQueryGenerationToken?
    open func setQueryGenerationFrom(_ t: NSQueryGenerationToken?) throws {
        (queryGenerationToken, _pins) = (t, [:])
        guard let t else { return }
        for s in persistentStoreCoordinator?.persistentStores ?? [] { if let shelf = s._shelf { shelf.catchUp(); _pins[ObjectIdentifier(shelf)] = t.shelves[ObjectIdentifier(shelf)] ?? shelf.frozen() } }
        if t.shelves.isEmpty { queryGenerationToken = NSQueryGenerationToken(_pins) }
    }

    // MARK: Saving

    open func obtainPermanentIDs(for all: [NSManagedObject]) throws {
        var new: [(NSManagedObject, NSManagedObjectID)] = [], own: [ObjectIdentifier: (NSPersistentStore, [NSManagedObject])] = [:]
        for o in all where o._id.isTemporaryID {
            guard let c = persistentStoreCoordinator else { throw _wrong(NSPersistentStoreCoordinatorLockingError, [:]) }
            guard let s = assigned[ObjectIdentifier(o)] ?? c._home(of: o), let shelf = s._shelf, let e = shelf.entity(o.entity.name ?? "") else { throw c.persistentStores.isEmpty ? _wrong(134030, ["NSAffectedObjectsErrorKey": [o]]) : _wrong(NSPersistentStoreIncompatibleSchemaError, [:]) }
            if s._said != nil { own[ObjectIdentifier(s), default: (s, [])].1.append(o); continue }
            let root = shelf.sorts[Int(e)].root
            new.append((o, NSManagedObjectID(o.entity, s, _Key(table: s._base + root, pk: shelf.next(root)))))
        }
        for (s, all) in own.values { new += zip(all, try s._ids(all)) }
        for (o, id) in new { rename(o, id) }
    }
    private final func rename(_ o: NSManagedObject, _ id: NSManagedObjectID) {
        let old = o._id
        known[old._key] = nil
        if hasBelow { moved[old._key] = id }
        o._id = id
        register(o)
    }
    private final var nobody: NSError { _wrong(NSCoreDataError, ["message": "This NSManagedObjectContext has no persistent stores."]) }

    open func save() throws {
        if parent == nil {
            guard let own else { _raise(.internalInconsistencyException, "This NSPersistentStoreCoordinator has no persistent stores (unknown).  It cannot perform a save operation.") }
            if own.persistentStores.isEmpty, hasChanges { _raise(.internalInconsistencyException, "This NSPersistentStoreCoordinator has no persistent stores\(own._unopened).  It cannot perform a save operation.") }
        }
        isSaving = true
        defer { isSaving = false }
        spread()
        processPendingChanges()
        NotificationCenter.default.post(name: .NSManagedObjectContextWillSave, object: self)
        // Each is asked whether it may be saved and then told that it will be; who is changed by that, or by who listens, once more.
        var told = Set<ObjectIdentifier>()
        for round in 0...1000 {
            let w = waiting
            processPendingChanges()
            let (gone, new, changed) = (_deleted.list, _inserted.list, _updated.list)
            func isNext(_ o: NSManagedObject) -> Bool { o._context === self && (told.insert(ObjectIdentifier(o)).inserted || w.place(o) != nil) }
            let next = (gone: gone.filter(isNext), new: new.filter { !$0.isDeleted && isNext($0) }, changed: changed.filter { $0.isUpdated && isNext($0) })
            if next.gone.isEmpty, next.new.isEmpty, next.changed.isEmpty { break }
            try ask(next.gone, next.new, next.changed)
            if round == 1000 { fatalError("Failed to process pending changes before save.  The context is still dirty after 1000 attempts.  Typically this recursive dirtying is caused by a bad validation method, -willSave, or notification handler.") }
        }
        if hasChanges { if let parent { try parent.performAndWait { try up(parent) } } else { try store() } }
        finish()
    }
    private final func ask(_ gone: [NSManagedObject], _ new: [NSManagedObject], _ changed: [NSManagedObject]) throws {
        var bad: [NSError] = []
        func look(_ o: NSManagedObject, _ f: () throws -> Void) {
            if o._context !== self { return }
            do { try f(); if o._context === self { o.willSave() } } catch { let e = error as NSError; if e.code == NSValidationMultipleErrorsError, let all = e.userInfo["NSDetailedErrors"] as? [NSError] { bad += all } else { bad.append(e) } }
        }
        for o in gone { look(o) { try o.validateForDelete() } }
        for o in new { look(o) { try o.validateForInsert() } }
        for o in changed { look(o) { try o.validateForUpdate() } }
        if !bad.isEmpty { throw _several(bad) }
    }
    /// What the store will have of an object
    private final func row(_ o: NSManagedObject, _ shelf: _Shelf, _ s: NSPersistentStore, version: Int32) -> _Row {
        let e = shelf.entity(o.entity.name ?? "")!, hasAlone = !shelf.isMemory && o._row != nil && !shelf.sorts[Int(e)].alone.isEmpty
        func link(_ x: NSManagedObject, _ r: NSRelationshipDescription) -> _Link {
            guard x._id._key.table & ~4095 == s._base else { fatalError("Illegal attempt to save to a file that isn't the one of the object at the other end: \(o.entity.name ?? "").\(r.name)") }
            return _Link(entity: shelf.entity(x.entity.name ?? "")!, pk: x._id._key.pk)
        }
        let all = o.entity._all.enumerated().map { i, p -> _Kept in
            if p.isTransient { return .none }
            // Who was in it may be another's since.
            if hasAlone, !o._marks[i], let r = p as? NSRelationshipDescription, r.isToMany, r.inverseRelationship == nil { return shelf.row(o._id._key.table - s._base, o._id._key.pk)?.values[i] ?? .none }
            switch o._values[i] {
            case .one(let x): return .link(link(x, p as! NSRelationshipDescription))
            case .many(let m):
                let r = p as! NSRelationshipDescription
                return r._isDerived || m == nil || m!.count == 0 ? .none : .links(m!.list.map { link($0, r) })
            case .any(let t): return (p as? NSAttributeDescription).map { _Turning.out(t, $0) } ?? .none
            case .none: if let r = p as? NSRelationshipDescription, r.isToMany, !r._isDerived, let old = o._row { return old.values[i] }; return .none
            case let v: return v
            }
        }
        return _Row(e, o._id._key.pk, version, all)
    }
    private final func store() throws {
        try obtainPermanentIDs(for: _inserted.list)
        guard let own else { return }
        for s in own.persistentStores {
            guard let shelf = s._shelf else { continue }
            func mine(_ o: NSManagedObject) -> Bool { o._id._key.table & ~4095 == s._base }
            if s._said != nil {
                // One of an app's own class is told of everything, and decides by itself who was quicker.
                let new = _inserted.list.filter { mine($0) && !$0.isDeleted }, gone = _deleted.list.filter(mine), changed = _updated.list.filter { $0.isUpdated && mine($0) }
                if new.isEmpty, gone.isEmpty, changed.isEmpty { continue }
                for o in new + changed { derive(o) }
                try s._hands(self, new, changed, gone)
                var acts = gone.map { _Act(kind: .delete, entity: shelf.entity($0.entity.name ?? "")!, pk: $0._id._key.pk) }
                for o in new + changed { let r = row(o, shelf, s, version: (o._row?.version ?? 0) + 1); acts.append(_Act(kind: o._row == nil ? .insert : .update, entity: r.entity, pk: r.pk, row: r)); o._row = r }
                try shelf.commit(acts, author: nil, context: nil)
                continue
            }
            try shelf.together {
                // Somebody else may have been quicker.
                try settle(s, shelf, mine)
                let new = _inserted.list.filter { mine($0) && !$0.isDeleted }, gone = _deleted.list.filter(mine), changed = _updated.list.filter { $0.isUpdated && mine($0) }
                if new.isEmpty, gone.isEmpty, changed.isEmpty { return }
                if s.isReadOnly { throw _wrong(NSFileWriteNoPermissionError, ["NSPersistentStoreOptions": s.options ?? [:], "reason": "Unable to write to file opened Read Only.", "storeURL": s.url?.path ?? ""]) }
                for o in new + changed { derive(o) }
                var acts: [_Act] = [], rows: [(NSManagedObject, _Row)] = []
                for o in new { let r = row(o, shelf, s, version: 1); acts.append(_Act(kind: .insert, entity: r.entity, pk: r.pk, row: r)); rows.append((o, r)) }
                // What SwiftData changes of one that somebody has deleted in the store is lost.
                for o in changed where _owner == nil || shelf.row(o._id._key.table - s._base, o._id._key.pk) != nil {
                    let r = row(o, shelf, s, version: (o._row?.version ?? 0) + 1)
                    acts.append(_Act(kind: .update, entity: r.entity, pk: r.pk, row: r, changed: shelf.tracks ? o._marks.all.filter { !o._isSame($0) } : []))
                    rows.append((o, r))
                }
                for o in gone where shelf.row(o._id._key.table - s._base, o._id._key.pk) != nil {
                    let left = shelf.tracks ? o.entity._all.enumerated().compactMap { i, p in (p as? NSAttributeDescription)?.preservesValueInHistoryOnDeletion == true ? o._row.map { (i, $0.values[i]) } : nil } : []
                    acts.append(_Act(kind: .delete, entity: shelf.entity(o.entity.name ?? "")!, pk: o._id._key.pk, left: left))
                }
                do { try shelf.commit(acts, author: transactionAuthor, context: name, by: s) } catch { throw _wrong(NSPersistentStoreSaveError, ["NSUnderlyingError": error as NSError, "NSAffectedStoresErrorKey": [s]]) }
                for (o, r) in rows { o._row = r }
            }
        }
    }
    private final func derive(_ o: NSManagedObject) {
        for (i, p) in o.entity._all.enumerated() { if let d = p as? NSDerivedAttributeDescription, let e = d.derivationExpression { let now = _Kept(e._derived(o), as: d); if !_Kept.same(o._values[i], now) { o._tells([i]) { o._values[i] = now } } } }
    }
    /// Saves into the context above, whose objects become as they are here.
    private final func up(_ parent: NSManagedObjectContext) throws {
        var there: [(NSManagedObject, NSManagedObject)] = []
        for o in _inserted.list where !o.isDeleted {
            NSManagedObject.found = (o._id, parent)
            let p = o.entity._type.init(entity: o.entity, insertInto: parent)
            p._context = parent
            p._state = .inserted
            p._values = o.entity._beginning
            parent.register(p); parent._inserted.add(p); parent.fresh.add(p)
            there.append((o, p))
        }
        for o in _updated.list where o.isUpdated { if let id = parent._identify(o._id._key) { let p = parent._object(id); if p._state.contains(.fault) { p._fire() }; if p._state.isDisjoint(with: [.gone, .deleted]) { there.append((o, p)) } } }
        for (o, p) in there {
            func over(_ x: NSManagedObject) -> NSManagedObject? { parent._identify(x._id._key).map { parent._object($0) } }
            var all: [(Int, _Kept)] = []
            for i in p._state.contains(.inserted) && o._state.contains(.inserted) ? Array(o._values.indices) : o._marks.all {
                let now: _Kept
                switch o._values[i] {
                case .one(let x): now = over(x).map { .one($0) } ?? .none
                case .many(let m): now = .many(_Many((m?.list ?? []).compactMap(over)))
                case .link, .links: continue
                case .none where (o.entity._all[i] as? NSRelationshipDescription)?.isToMany ?? false: continue
                case let v: now = v
                }
                // The other side is saved by itself.
                p._touch(i)
                all.append((i, now))
            }
            // Who watches it hears only of what is different.
            p._tells(_isWatched(p) ? all.filter { !_Kept.same(p._get($0.0), $0.1) }.map(\.0) : nil) { for (i, now) in all { p._values[i] = now } }
        }
        for o in _deleted.list { if let id = parent._identify(o._id._key) { parent.delete(parent._object(id)) } }
        parent.tells()
        parent.processPendingChanges()
        for (o, _) in there { o._row = _newest(o) }
    }
    final func _empties(_ o: NSManagedObject) { if o._state.contains(.fault) { return }; o.willTurnIntoFault(); o._values = []; o._state.insert(.fault); o.didTurnIntoFault() }
    /// A model of SwiftData's that is gone goes on telling who it belonged together with. Who went before it in the same save is held as long as
    /// somebody else does: two that are gone would keep one another for ever.
    private final func stays(_ gone: [NSManagedObject]) {
        var at: [ObjectIdentifier: Int] = [:]
        for (n, o) in gone.enumerated() {
            at[ObjectIdentifier(o)] = n
            for (i, p) in o.entity._all.enumerated() where !o._state.contains(.fault) {
                switch o._values[i] { case .link, .links, .one: break; default: continue }
                if p is NSRelationshipDescription, case .one(let x) = o._get(i), at[ObjectIdentifier(x)] != nil { o._values[i] = .any(_Thing(_Gone(x))) }
            }
        }
    }
    /// One that was deleted and saved is put in again: it belongs here, but the store never hears of it.
    public final func _takesBack(_ o: NSManagedObject) -> Bool {
        guard o._state.contains(.gone), o._context == nil, let s = o._id.persistentStore, own?.persistentStores.contains(where: { $0 === s }) == true else { return false }
        o._context = self
        register(o)
        return true
    }
    private final func finish() {
        let new = _inserted.list.filter { !$0.isDeleted }, changed = _updated.list.filter { $0.isUpdated }, gone = _deleted.list
        (_inserted, _updated, _deleted) = (_Many(), _Many(), _Many())
        for o in new + changed + gone { o._state.subtract([.inserted, .updated]); o._marks = _Marks(); (o._before, o._held) = (nil, nil) }
        tells()
        left()
        if _owner != nil { stays(gone) }
        for o in gone { o._tells(nothing: true) { _forget(o); (o._context, o._row) = (nil, nil); o._state.subtract(.deleted); o._state.insert(.gone) } }
        waiting = _Many()
        for o in new + gone + changed { o.didSave() }
        func about(_ f: ([NSManagedObject]) -> Any, _ keys: [String]) -> [AnyHashable: Any] { var d: [AnyHashable: Any] = [Self.whose: _PFWeakReference(self)]; for (k, l) in zip(keys, [new, changed, gone]) where !l.isEmpty { d[k] = f(l) }; return d }
        let ids = about({ Set($0.map(\._id)) }, [NSInsertedObjectIDsKey, NSUpdatedObjectIDsKey, NSDeletedObjectIDsKey])
        if let own { NotificationCenter.default.post(name: .NSManagedObjectContextDidSaveObjectIDs, object: own, userInfo: ids) }
        NotificationCenter.default.post(name: .NSManagedObjectContextDidSaveObjectIDs, object: self, userInfo: ids)
        NotificationCenter.default.post(name: .NSManagedObjectContextDidSave, object: self, userInfo: about({ Set($0) }, [NSInsertedObjectsKey, NSUpdatedObjectsKey, NSDeletedObjectsKey]))
        // Who keeps one that is deleted has a fault in the end, which nobody can fulfill. A model of SwiftData's still tells what it had.
        if _owner == nil { for o in gone { _empties(o) } }
        if let own, !(new.isEmpty && changed.isEmpty && gone.isEmpty) { own._saved(by: self) }
    }

    // MARK: What others save

    open var automaticallyMergesChangesFromParent = false { didSet { listen() } }
    private final var listener: (any NSObjectProtocol)?
    private final func listen() {
        listener.map { NotificationCenter.default.removeObserver($0) }
        listener = nil
        guard automaticallyMergesChangesFromParent else { return }
        let above = parent, c = own
        listener = NotificationCenter.default.addObserver(forName: .NSManagedObjectContextDidSave, object: above, queue: nil) { [weak self, weak c, weak above] n in
            guard let self, let from = n.object as? NSManagedObjectContext, from !== self, above != nil ? from === above : from.parent == nil && from.own === c else { return }
            let about = Self.names(n)
            queue.async { self.turn { self.take(about); self.processPendingChanges() } }
        }
    }
    private static func names(_ n: Notification) -> [String: [NSManagedObjectID]] {
        var all: [String: [NSManagedObjectID]] = [:]
        for (k, v) in n.userInfo ?? [:] {
            guard let k = (k.base as? String ?? (k.base as? NotificationKey)?.rawValue)?.replacingOccurrences(of: "_objectIDs", with: "") else { continue }
            let list: [Any] = (v as? Set<NSManagedObject>).map { Array($0) } ?? (v as? Set<NSManagedObjectID>).map { Array($0) } ?? (v as? NSSet)?.allObjects ?? v as? [Any] ?? []
            all[k] = list.compactMap { $0 as? NSManagedObjectID ?? ($0 as? NSManagedObject)?._id ?? ($0 as? URL).flatMap { _ in nil } }.sorted { ($0._key.table, $0._key.pk) < ($1._key.table, $1._key.pk) }
        }
        return all
    }
    open func mergeChanges(fromContextDidSave n: Notification) { take(Self.names(n)); processPendingChanges() }
    open class func mergeChanges(fromRemoteContextSave d: [AnyHashable: Any], into all: [NSManagedObjectContext]) {
        for c in all {
            var names: [String: [NSManagedObjectID]] = [:]
            for (k, v) in d { guard let k = k.base as? String else { continue }; names[k.replacingOccurrences(of: "_objectIDs", with: "")] = ((v as? NSSet)?.allObjects ?? (v as? [Any]) ?? (v as? Set<AnyHashable>).map { $0.map(\.base) } ?? []).compactMap { $0 as? NSManagedObjectID ?? ($0 as? NSManagedObject)?._id ?? ($0 as? URL).flatMap { c.persistentStoreCoordinator?.managedObjectID(forURIRepresentation: $0) } } }
            c.performAndWait { c.take(names); c.processPendingChanges() }
        }
    }
    private final func take(_ all: [String: [NSManagedObjectID]]) {
        hasMerged = true
        if !_pins.isEmpty { try? setQueryGenerationFrom(.current) }
        func renewed(_ k: _Key) { for s in persistentStoreCoordinator?.persistentStores ?? [] { s._older.drop(k) } }
        func has(_ id: NSManagedObjectID) -> Bool { persistentStoreCoordinator?.persistentStores.contains { id._key.table & ~4095 == $0._base } ?? false }
        for id in all[NSInsertedObjectsKey] ?? [] where has(id) { let was = _registered(id._key); let o = was ?? _object(id); if was == nil || o._state.isDisjoint(with: [.inserted, .updated, .deleted]) { fresh.add(o) } }
        for id in (all[NSUpdatedObjectsKey] ?? []) + (all[NSRefreshedObjectsKey] ?? []) where has(id) {
            renewed(id._key)
            guard let o = _registered(id._key), !o._state.contains(.deleted) else { continue }
            if !o._state.contains(.fault) { if let r = _newest(o) { renew(o, r) } }
            refreshed.add(o)
        }
        for id in all[NSDeletedObjectsKey] ?? [] { if let o = _registered(id._key), !o._state.contains(.deleted) { leaves(o, told: true) } }
        for id in (all[NSInvalidatedObjectsKey] ?? []) { if let o = _registered(id._key) { refresh(o, mergeChanges: false) } }
    }
    /// Somebody else has deleted it. Where that is `told`, it is a deleted one of this context until something is saved.
    final func leaves(_ o: NSManagedObject, told: Bool = false) {
        if o._state.contains(.fault) { o._values = o.entity._beginning; o._state.remove(.fault) }
        for p in o.entity._all {
            guard let r = p as? NSRelationshipDescription, let back = r.inverseRelationship else { continue }
            let there: [NSManagedObject]
            switch o._values[r._at] { case .one(let x): there = [x]; case .many(let m): there = m?.list ?? []; default: continue }
            for x in there where !x._state.contains(.fault) { let was = x._state, marks = x._marks; x._state.insert(.quiet); x._lose(back, o); (x._state, x._marks) = (was, marks) }
        }
        _inserted.remove(o, ordered: true); _updated.remove(o, ordered: true); _deleted.remove(o, ordered: true); waiting.remove(o, ordered: true)
        removed.add(o)
        if told { o._state.insert(.deleted); leaving.append(Leaving(object: o)) } else { out(o) }
    }
    private final func left() { let all = leaving; leaving = []; for l in all { if let o = l.object, o._context === self { out(o) } } }
    open override var description: String { name.map { "<NSManagedObjectContext: 0x\(String(UInt(bitPattern: ObjectIdentifier(self)), radix: 16))>: \($0)" } ?? super.description }
}

private final class _PFWeakReference: NSObject {
    weak var object: NSManagedObjectContext?
    init(_ c: NSManagedObjectContext) { object = c }
}
public final class NSQueryGenerationToken: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    public static var supportsSecureCoding: Bool { true }
    public init?(coder: NSCoder) { unready("an archive of an NSQueryGenerationToken") }
    public func encode(with c: NSCoder) { unready("an archive of an NSQueryGenerationToken") }
    let shelves: [ObjectIdentifier: _Shelf]
    init(_ all: [ObjectIdentifier: _Shelf]) { shelves = all }
    public static let current = NSQueryGenerationToken([:])
    public func copy(with zone: NSZone? = nil) -> Any { self }
}
