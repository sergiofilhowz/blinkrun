// When two have changed the same: who wins

@_foreign public enum NSMergePolicyType: UInt, Sendable { case errorMergePolicyType = 0, mergeByPropertyStoreTrumpMergePolicyType, mergeByPropertyObjectTrumpMergePolicyType, overwriteMergePolicyType, rollbackMergePolicyType }

open class NSMergeConflict: NSObject, @unchecked Sendable {
    public let sourceObject: NSManagedObject, oldVersionNumber: Int, newVersionNumber: Int
    public let objectSnapshot: [String: Any]?, cachedSnapshot: [String: Any]?, persistedSnapshot: [String: Any]?
    let _now: _Row?
    public init(source o: NSManagedObject, newVersion n: Int, oldVersion old: Int, cachedSnapshot c: [String: Any]?, persistedSnapshot p: [String: Any]?) {
        (sourceObject, newVersionNumber, oldVersionNumber, cachedSnapshot, persistedSnapshot, _now) = (o, n, old, c, p, nil)
        objectSnapshot = o._snapshot(nil)
    }
    init(_ o: NSManagedObject, _ now: _Row?) {
        (sourceObject, newVersionNumber, oldVersionNumber, _now) = (o, now.map { Int($0.version) } ?? 0, Int(o._row?.version ?? 0), now)
        // What it was made from, and what the coordinator has by now; nobody looks into the file.
        (objectSnapshot, cachedSnapshot, persistedSnapshot) = (o._row.map { o._snapshot($0) }, now.map { o._snapshot($0) } ?? [:], nil)
    }
    /// Of one that the coordinator has as it was read, where the file has another since
    init(_ o: NSManagedObject, _ now: _Row?, asRead had: _Row) {
        (sourceObject, newVersionNumber, oldVersionNumber, _now) = (o, now.map { Int($0.version) } ?? 0, Int(had.version), now)
        (objectSnapshot, cachedSnapshot, persistedSnapshot) = (nil, o._snapshot(had), now.map { o._snapshot($0) })
    }
    /// Of one that the coordinator has read anew, and the object hasn't
    init(_ o: NSManagedObject, _ now: _Row?, readAnew had: _Row) {
        (sourceObject, newVersionNumber, oldVersionNumber, _now) = (o, Int(had.version), Int(o._row?.version ?? 0), now)
        (objectSnapshot, cachedSnapshot, persistedSnapshot) = (o._row.map { o._snapshot($0) }, o._snapshot(had), nil)
    }
    open override var description: String { "NSMergeConflict (0x\(String(UInt(bitPattern: ObjectIdentifier(self)), radix: 16))) for NSManagedObject (0x\(String(UInt(bitPattern: ObjectIdentifier(sourceObject)), radix: 16))) with objectID '\(sourceObject.objectID)' with oldVersion = \(oldVersionNumber) and newVersion = \(newVersionNumber == 0 ? "<deleted>" : "\(newVersionNumber)") and old object snapshot = \(NSDictionary(dictionary: objectSnapshot ?? [:])) and new cached row = \(cachedSnapshot.map { "\(NSDictionary(dictionary: $0))" } ?? "(null)")" }
}
open class NSConstraintConflict: NSObject, @unchecked Sendable {
    public let constraint: [String], constraintValues: [String: Any], databaseObject: NSManagedObject?, databaseSnapshot: [String: Any]?, conflictingObjects: [NSManagedObject], conflictingSnapshots: [[AnyHashable: Any]]
    public init(constraint c: [String], databaseObject d: NSManagedObject?, databaseSnapshot s: [AnyHashable: Any]?, conflictingObjects o: [NSManagedObject], conflictingSnapshots all: [Any]) {
        (constraint, databaseObject, databaseSnapshot, conflictingObjects, conflictingSnapshots) = (c, d, s as? [String: Any], o, all.compactMap { $0 as? [AnyHashable: Any] })
        constraintValues = Dictionary(c.map { ($0, o.first?.value(forKey: $0) ?? NSNull()) }) { $1 }
    }
    public convenience init(constraint c: [String], database d: NSManagedObject?, databaseSnapshot s: [AnyHashable: Any]?, conflicting o: [NSManagedObject], conflictingSnapshots all: [Any]) { self.init(constraint: c, databaseObject: d, databaseSnapshot: s.map { Dictionary($0.map { ("\($0.key)", $0.value) }) { $1 } }, conflictingObjects: o, conflictingSnapshots: all) }
    open override var description: String { "NSConstraintConflict (0x\(String(UInt(bitPattern: ObjectIdentifier(self)), radix: 16))) for constraint \(NSArray(array: constraint)): database: \(databaseObject.map { "\($0)" } ?? "(null)"), conflictedObjects: \(NSArray(array: conflictingObjects))" }
}
extension NSManagedObject {
    final var _isGoing: Bool { _state.contains(.deleted) }
    /// What was saved of it last; of one that never was, what it began with
    final var _was: [String: Any] {
        if let _row { return _snapshot(_row) }
        let all = entity._all, begun = entity._beginning
        return Dictionary(uniqueKeysWithValues: all.indices.map { i in (all[i].name, (all[i] as? NSAttributeDescription).map { begun[i].plain($0.attributeType) ?? NSNull() } ?? ((all[i] as? NSRelationshipDescription)?.isToMany ?? false ? NSSet() : NSNull())) })
    }
    /// Its plain values, as it has them or as a row does
    final func _snapshot(_ r: _Row?) -> [String: Any] {
        var out: [String: Any] = [:]
        for (i, p) in entity._all.enumerated() {
            if let d = p as? NSRelationshipDescription {
                if d.isToMany { continue }
                if let r { if case .link(let l) = r.values[i], let o = _context?._object(l, near: self) { out[p.name] = o._id } else { out[p.name] = NSNull() } } else { out[p.name] = _one(i)?._id ?? NSNull() }
            } else if let a = p as? NSAttributeDescription { let v = r.map { $0.values[i] } ?? _get(i); if case .blob(let b) = v, a.attributeType == .transformableAttributeType { out[p.name] = _Turning.back(b.data, a).loose ?? NSNull() } else { out[p.name] = v.plain(a.attributeType) ?? NSNull() } }
        }
        return out
    }
}

open class NSMergePolicy: NSObject, @unchecked Sendable {
    public final let mergeType: NSMergePolicyType
    public init(merge t: NSMergePolicyType) { mergeType = t }
    public static let error = NSMergePolicy(merge: .errorMergePolicyType), rollback = NSMergePolicy(merge: .rollbackMergePolicyType), overwrite = NSMergePolicy(merge: .overwriteMergePolicyType), mergeByPropertyObjectTrump = NSMergePolicy(merge: .mergeByPropertyObjectTrumpMergePolicyType), mergeByPropertyStoreTrump = NSMergePolicy(merge: .mergeByPropertyStoreTrumpMergePolicyType)

    open func resolve(mergeConflicts list: [Any]) throws {
        let all = list.compactMap { $0 as? NSMergeConflict }
        if all.isEmpty { return }
        if mergeType == .errorMergePolicyType { throw _wrong(NSManagedObjectMergeError, [NSPersistentStoreSaveConflictsErrorKey: all, "NSExceptionOmitCallstacks": 1]) }
        for c in all {
            let o = c.sourceObject
            guard let context = o._context else { continue }
            guard let now = c._now else {
                // SwiftData's stays where it is, and nothing of it is written.
                if mergeType != .overwriteMergePolicyType || context._owner == nil { context._wasDeleted(o, comesBack: mergeType == .overwriteMergePolicyType) }
                continue
            }
            if o._isGoing { if mergeType == .rollbackMergePolicyType { context._stays(o, now) } else { o._row = now }; continue }
            switch mergeType {
            case .rollbackMergePolicyType: o._marks = _Marks(); context.renew(o, now)
            case .overwriteMergePolicyType: o._row = now
            case .mergeByPropertyStoreTrumpMergePolicyType:
                if let old = o._row { for i in o._marks.all where !(o.entity._all[i] is NSRelationshipDescription && (o.entity._all[i] as! NSRelationshipDescription).isToMany) && !_Kept.same(old.values[i], now.values[i]) { o._marks[i] = false } }
                context.renew(o, now)
            default: context.renew(o, now)
            }
        }
    }
    open func resolve(optimisticLockingConflicts list: [NSMergeConflict]) throws { try resolve(mergeConflicts: list) }
    open func resolve(constraintConflicts list: [NSConstraintConflict]) throws {
        if list.isEmpty { return }
        if mergeType == .errorMergePolicyType { throw _wrong(NSManagedObjectConstraintMergeError, [NSPersistentStoreSaveConflictsErrorKey: list, "NSExceptionOmitCallstacks": 1]) }
        for c in list {
            guard let context = c.conflictingObjects.first?._context else { continue }
            let alive = c.conflictingObjects.filter { !$0._isGoing && $0._context === context }
            guard var last = alive.last else { continue }
            if let there = c.databaseObject {
                if there._state.contains(.fault) { there._fire() }
                // The new one is there in its place.
                if mergeType == .overwriteMergePolicyType, context._owner == nil {
                    context.delete(there)
                    for o in alive.dropLast() { context._drop(o) }
                    context.processPendingChanges()
                    continue
                }
                switch mergeType {
                case .mergeByPropertyObjectTrumpMergePolicyType, .overwriteMergePolicyType: context._becomes(there, last, all: (context._owner == nil || mergeType == .overwriteMergePolicyType) && last._state.contains(.inserted))
                default: break
                }
                for o in alive where o !== there { context._drop(o) }
            } else {
                // Whoever merges keeps the one that came first.
                if context._owner == nil, mergeType == .mergeByPropertyObjectTrumpMergePolicyType || mergeType == .mergeByPropertyStoreTrumpMergePolicyType { last = alive[0] }
                for o in alive where o !== last { context._drop(o) }
            }
        }
    }
}

extension NSManagedObjectContext {
    /// The policy that is to decide
    private final var policy: NSMergePolicy { mergePolicy as? NSMergePolicy ?? .error }
    /// Sees to it that what is saved fits what the store has by now.
    final func settle(_ s: NSPersistentStore, _ shelf: _Shelf, _ mine: (NSManagedObject) -> Bool) throws {
        var all: [NSMergeConflict] = []
        for o in _updated.list + _deleted.list.filter({ !$0._state.contains(.updated) }) where mine(o) && !o._state.contains(.inserted) {
            guard let old = o._row else { continue }
            let now = shelf.row(o._id._key.table - s._base, o._id._key.pk)
            if now === old || now?.version == old.version { continue }
            if now == nil, o._isGoing { continue }
            if _owner == nil, !o._isGoing, let had = s._older.row(o._id._key) {
                if had.version != old.version { all.append(NSMergeConflict(o, now, readAnew: had)); if policy.mergeType != .errorMergePolicyType { s._older.drop(o._id._key) }; continue }
                all.append(NSMergeConflict(o, now, asRead: had))
                s._older.drop(o._id._key)
                continue
            }
            all.append(NSMergeConflict(o, now))
        }
        if !all.isEmpty { try policy.resolve(optimisticLockingConflicts: all); processPendingChanges() }
        for round in 0..<10 {
            let c = twins(s, shelf, mine)
            if c.isEmpty { break }
            if round == 9 { throw _wrong(NSManagedObjectConstraintMergeError, [NSPersistentStoreSaveConflictsErrorKey: c, "NSExceptionOmitCallstacks": 1]) }
            try policy.resolve(constraintConflicts: c)
            processPendingChanges()
        }
    }
    private final func twins(_ s: NSPersistentStore, _ shelf: _Shelf, _ mine: (NSManagedObject) -> Bool) -> [NSConstraintConflict] {
        var found: [NSConstraintConflict] = []
        var sets: [String: [(names: [String], at: [Int])]] = [:], seen: [String: [[_Kept]: [NSManagedObject]]] = [:], order: [(String, Int, [_Kept])] = []
        for o in _updated.list.filter({ $0.isUpdated }) + _inserted.list where mine(o) && !o._isGoing {
            let name = o.entity.name ?? ""
            let rules: [(names: [String], at: [Int])] = sets[name] ?? o.entity._unique.map { (names: $0.map(\.name), at: $0.map(\._at)) }
            sets[name] = rules
            for (n, r) in rules.enumerated() {
                let values = r.at.map { i -> _Kept in if case .one(let x) = o._get(i) { return .key(x._id._key) }; return o._values[i] }
                if values.contains(where: \.isNone) { continue }
                let key = "\(name)/\(n)"
                if seen[key]?[values] == nil { order.append((name, n, values)) }
                seen[key, default: [:]][values, default: []].append(o)
            }
        }
        for (name, n, values) in order {
            let r = sets[name]![n], here = seen["\(name)/\(n)"]![values]!, e = here[0].entity
            var there: NSManagedObject?
            if let number = shelf.entity(name), n < shelf.sorts[Int(number)].unique.count, let pk = shelf.twin(number, n, values) {
                let o = _object(NSManagedObjectID(e, s, _Key(table: s._base + shelf.sorts[Int(number)].root, pk: pk)))
                // One that is itself changed has another value by now, or goes.
                if !o._isGoing, !here.contains(where: { $0 === o }), !o._state.contains(.updated) || r.at.allSatisfy({ o._isSame($0) }) { there = o }
            }
            if there == nil, here.count < 2 { continue }
            if let there { if there._state.contains(.fault) { there._fire() } }
            found.append(NSConstraintConflict(constraint: r.names, databaseObject: there, databaseSnapshot: there.flatMap { o in o._row.map { o._snapshot($0) } }, conflictingObjects: here, conflictingSnapshots: here.map { $0._was }))
        }
        return found
    }
    /// The one that is there takes what the new one has.
    final func _becomes(_ there: NSManagedObject, _ new: NSManagedObject, all: Bool) {
        for i in all || new._state.contains(.inserted) ? Array(new._values.indices) : new._marks.all {
            let r = there.entity._all[i] as? NSRelationshipDescription
            if r == nil, !all, !new._marks[i] { continue }
            let v = new._get(i)
            if let r { if r.isToMany { if new._many(i).isEmpty { continue } } else if v.isNone, !all || _owner != nil { continue } }
            if _Kept.same(there._get(i), v) { continue }
            there._set(i, v)
        }
    }
    /// There may be only one, and it isn't this. A model of SwiftData's stays what it is, without a row of its own.
    final func _drop(_ o: NSManagedObject) {
        if !o._state.contains(.inserted) { delete(o); processPendingChanges() } else if _owner != nil { _unlist(o) } else { leaves(o); _empties(o) }
    }
    final func _stays(_ o: NSManagedObject, _ now: _Row) { _deleted.remove(o, ordered: true); o._state.remove(.deleted); o._marks = _Marks(); renew(o, now) }
    /// Somebody has deleted what was changed here.
    final func _wasDeleted(_ o: NSManagedObject, comesBack: Bool) {
        if comesBack { _updated.remove(o, ordered: true); o._state.remove(.updated); o._state.insert(.inserted); o._row = nil; _inserted.add(o); return }
        leaves(o)
    }
}
