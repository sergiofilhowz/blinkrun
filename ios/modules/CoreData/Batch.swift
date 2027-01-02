// Many at once, without objects; and what has happened to a store since some time.

@_foreign public enum NSBatchInsertRequestResultType: UInt, Sendable { case statusOnly = 0, objectIDs, count }
@_foreign public enum NSBatchUpdateRequestResultType: UInt, Sendable { case statusOnlyResultType = 0, updatedObjectIDsResultType, updatedObjectsCountResultType }
@_foreign public enum NSBatchDeleteRequestResultType: UInt, Sendable { case resultTypeStatusOnly = 0, resultTypeObjectIDs, resultTypeCount }
open class NSBatchInsertResult: NSPersistentStoreResult, @unchecked Sendable { public let result: Any?, resultType: NSBatchInsertRequestResultType; init(_ r: Any?, _ t: NSBatchInsertRequestResultType) { (result, resultType) = (r, t) } }
open class NSBatchUpdateResult: NSPersistentStoreResult, @unchecked Sendable { public let result: Any?, resultType: NSBatchUpdateRequestResultType; init(_ r: Any?, _ t: NSBatchUpdateRequestResultType) { (result, resultType) = (r, t) } }
open class NSBatchDeleteResult: NSPersistentStoreResult, @unchecked Sendable { public let result: Any?, resultType: NSBatchDeleteRequestResultType; init(_ r: Any?, _ t: NSBatchDeleteRequestResultType) { (result, resultType) = (r, t) } }

extension NSManagedObjectContext {
    /// The stores that a request is for, each with the number that it has for the entity
    fileprivate final func shelves(_ r: NSPersistentStoreRequest, _ e: NSEntityDescription) -> [(NSPersistentStore, _Shelf, Int32)] {
        // Apple's other stores aren't databases, and take none of this.
        for s in r.affectedStores ?? persistentStoreCoordinator?.persistentStores ?? [] where s.type != NSSQLiteStoreType { _raise(.internalInconsistencyException, "Unknown command type \(r)") }
        return (persistentStoreCoordinator?.persistentStores ?? []).filter { s in r.affectedStores?.contains { $0 === s } ?? true }.compactMap { s in s._shelf.flatMap { f in f.entity(e.name ?? "").map { (s, f, $0) } } }
    }
    fileprivate final func commit(_ s: NSPersistentStore, _ f: _Shelf, _ acts: [_Act]) throws { if acts.isEmpty { return }; try f.commit(acts, author: transactionAuthor, context: name, by: s); persistentStoreCoordinator?._saved(by: self) }
}

open class NSBatchInsertRequest: NSPersistentStoreRequest, @unchecked Sendable {
    private var name: String?, own: NSEntityDescription?
    open var entityName: String { own?.name ?? name ?? "" }
    open var entity: NSEntityDescription? { own }
    open var objectsToInsert: [[String: Any]]?, dictionaryHandler: ((NSMutableDictionary) -> Bool)?, managedObjectHandler: ((NSManagedObject) -> Bool)?
    open var resultType = NSBatchInsertRequestResultType.statusOnly
    open override var requestType: NSPersistentStoreRequestType { .batchInsertRequestType }
    public override init() { super.init() }
    public convenience init(entityName: String, objects: [[String: Any]]) { self.init(); (name, objectsToInsert) = (entityName, objects) }
    public convenience init(entity: NSEntityDescription, objects: [[String: Any]]) { self.init(); (own, objectsToInsert) = (entity, objects) }
    public convenience init(entityName: String, dictionaryHandler: @escaping (NSMutableDictionary) -> Bool) { self.init(); (name, self.dictionaryHandler) = (entityName, dictionaryHandler) }
    public convenience init(entity: NSEntityDescription, dictionaryHandler: @escaping (NSMutableDictionary) -> Bool) { self.init(); (own, self.dictionaryHandler) = (entity, dictionaryHandler) }
    public convenience init(entityName: String, managedObjectHandler: @escaping (NSManagedObject) -> Bool) { self.init(); (name, self.managedObjectHandler) = (entityName, managedObjectHandler) }
    public convenience init(entity: NSEntityDescription, managedObjectHandler: @escaping (NSManagedObject) -> Bool) { self.init(); (own, self.managedObjectHandler) = (entity, managedObjectHandler) }

    func _run(_ c: NSManagedObjectContext) throws -> NSBatchInsertResult {
        let e = c._entity(own, name)
        guard let (s, f, n) = c.shelves(self, e).first else { throw _wrong(NSPersistentStoreIncompatibleSchemaError, [:]) }
        var ids: [NSManagedObjectID] = []
        try f.together {
            var acts: [_Act] = [], here: [Int: [[_Kept]: Int]] = [:]
            func put(_ values: [_Kept], _ set: Set<Int>) throws {
                for i in e._checked where values[i].isNone && !e._all[i].isOptional && !(e._all[i] is NSRelationshipDescription) { throw _wrong(NSValidationMissingMandatoryPropertyError, [NSValidationKeyErrorKey: e._all[i].name, NSLocalizedDescriptionKey: "\(e._all[i].name) is a required value."]) }
                let root = f.sorts[Int(n)].root
                // One that is there already takes the values, if the policy lets it.
                for (w, rule) in e._unique.enumerated() {
                    let k = rule.map { values[$0._at] }
                    if k.contains(where: \.isNone) { continue }
                    if let at = here[w]?[k] ?? nil, let old = acts[at].row { if (c.mergePolicy as? NSMergePolicy)?.mergeType == .mergeByPropertyObjectTrumpMergePolicyType { acts[at].row = _Row(n, old.pk, old.version, values) }; return }
                    if let pk = f.twin(n, w, k), let old = f.row(root, pk) {
                        switch (c.mergePolicy as? NSMergePolicy)?.mergeType ?? .errorMergePolicyType {
                        case .errorMergePolicyType: throw _wrong(NSManagedObjectConstraintMergeError, [NSPersistentStoreSaveConflictsErrorKey: []])
                        case .mergeByPropertyObjectTrumpMergePolicyType, .overwriteMergePolicyType:
                            acts.append(_Act(kind: .update, entity: n, pk: pk, row: _Row(n, pk, old.version + 1, old.values.enumerated().map { set.contains($0) ? values[$0] : $1 }), changed: Array(set)))
                            ids.append(NSManagedObjectID(e, s, _Key(table: s._base + root, pk: pk)))
                        default: break
                        }
                        return
                    }
                    here[w, default: [:]][k] = acts.count
                }
                let pk = f.next(root)
                acts.append(_Act(kind: .insert, entity: n, pk: pk, row: _Row(n, pk, 1, values)))
                ids.append(NSManagedObjectID(e, s, _Key(table: s._base + root, pk: pk)))
            }
            func plain(_ d: [String: Any]) throws {
                var all = e._beginning.map { v -> _Kept in if case .many = v { return .none }; return v }, set = Set<Int>()
                for (k, v) in d {
                    guard let i = e._place(k), let a = e._all[i] as? NSAttributeDescription else { continue }
                    var x = _Kept(v, as: a)
                    if case .any(let t) = x { x = _Turning.out(t, a) }
                    all[i] = x
                    set.insert(i)
                }
                try put(all, set)
            }
            if let objectsToInsert { for d in objectsToInsert { try plain(d) } }
            else if let dictionaryHandler { while true { let d = NSMutableDictionary(); if dictionaryHandler(d) { break }; try plain(Dictionary(d.allKeys.compactMap { k in (k as? String).map { ($0, d.object(forKey: k)!) } }) { $1 }) } }
            else if let managedObjectHandler {
                while true {
                    let o = e._type.init(entity: e, insertInto: nil)
                    if managedObjectHandler(o) { break }
                    try put(o._values.enumerated().map { i, v in switch v { case .any(let t): (e._all[i] as? NSAttributeDescription).map { _Turning.out(t, $0) } ?? .none; case .many, .one: .none; default: v } }, Set(o._marks.all))
                }
            }
            try c.commit(s, f, acts)
        }
        return NSBatchInsertResult(resultType == .statusOnly ? NSNumber(value: true) : resultType == .count ? NSNumber(value: ids.count) : ids, resultType)
    }
}
open class NSBatchUpdateRequest: NSPersistentStoreRequest, @unchecked Sendable {
    private var name: String?, own: NSEntityDescription?
    open var entityName: String { own?.name ?? name ?? "" }
    open var entity: NSEntityDescription { own! }
    open var predicate: NSPredicate?, includesSubentities = true, propertiesToUpdate: [AnyHashable: Any]?, resultType = NSBatchUpdateRequestResultType.statusOnlyResultType
    open override var requestType: NSPersistentStoreRequestType { .batchUpdateRequestType }
    public init(entityName: String) { name = entityName }
    public init(entity: NSEntityDescription) { own = entity }
    open override var description: String { "<NSBatchUpdateRequest : entity = \(entityName), properties = \(propertiesToUpdate.map { "\($0 as NSDictionary)" } ?? "(null)"), subentities = \(includesSubentities ? 1 : 0), predicate = \(predicate.map { "\($0)" } ?? "(null)")" }
    func _run(_ c: NSManagedObjectContext) throws -> NSBatchUpdateResult {
        let e = c._entity(own, name)
        var ids: [NSManagedObjectID] = []
        for (s, f, _) in c.shelves(self, e) {
            try f.together {
                let q = _Question(c, s, f), who = try c._found(e, includesSubentities, predicate, pending: false, [s])
                let sets = (propertiesToUpdate ?? [:]).compactMap { k, v -> (Int, NSAttributeDescription, _Question.Ask?, _Kept)? in
                    let n = (k.base as? NSPropertyDescription)?.name ?? k.base as? String ?? ""
                    guard let i = e._place(n) else { fatalError("Invalid string key \(n) passed to propertiesToUpdate:") }
                    guard let a = e._all[i] as? NSAttributeDescription else { return nil }
                    if let x = v as? NSExpression { if case .constant(let c) = x._own { return (i, a, nil, _Kept(c, as: a)) }; return (i, a, q.ask(x, e, [:], nil), .none) }
                    return (i, a, nil, _Kept(v, as: a))
                }
                var acts: [_Act] = []
                for case .row(let r, _) in who {
                    var all = r.values
                    for (i, a, ask, v) in sets { var x = v; if let ask, case .one(let k) = ask.read(.row(r, s)) { x = _Kept(k.plain(a.attributeType) ?? k.loose, as: a) }; if case .any(let t) = x { x = _Turning.out(t, a) }; all[i] = x }
                    acts.append(_Act(kind: .update, entity: r.entity, pk: r.pk, row: _Row(r.entity, r.pk, r.version + 1, all), changed: sets.map(\.0)))
                    ids.append(NSManagedObjectID(s._entities[Int(r.entity)]!, s, _Key(table: s._base + f.sorts[Int(r.entity)].root, pk: r.pk)))
                }
                try c.commit(s, f, acts)
            }
        }
        return NSBatchUpdateResult(resultType == .statusOnlyResultType ? NSNumber(value: true) : resultType == .updatedObjectsCountResultType ? NSNumber(value: ids.count) : ids, resultType)
    }
}
open class NSBatchDeleteRequest: NSPersistentStoreRequest, @unchecked Sendable {
    public let fetchRequest: NSFetchRequest<any NSFetchRequestResult>
    private var ids: [NSManagedObjectID]?
    open var resultType = NSBatchDeleteRequestResultType.resultTypeStatusOnly
    open override var requestType: NSPersistentStoreRequestType { .batchDeleteRequestType }
    /// It keeps a copy that asks for who they are and nothing else.
    public init(fetchRequest r: NSFetchRequest<any NSFetchRequestResult>) { fetchRequest = r.copy() as! NSFetchRequest<any NSFetchRequestResult>; (fetchRequest.resultType, fetchRequest.includesPropertyValues, fetchRequest.includesPendingChanges) = (.managedObjectIDResultType, false, false) }
    open override var description: String { "<NSBatchDeleteRequest : resultType : \(resultType.rawValue), fetch :\(fetchRequest) >" }
    public init(objectIDs all: [NSManagedObjectID]) { ids = all; fetchRequest = NSFetchRequest(); fetchRequest.entity = all.first?.entity }
    func _run(_ c: NSManagedObjectContext) throws -> NSBatchDeleteResult {
        var gone: [NSManagedObjectID] = []
        let e = ids?.isEmpty ?? false ? nil : c._entity(fetchRequest.entity, fetchRequest.entityName)
        for (s, f, _) in e.map({ c.shelves(self, $0) }) ?? [] {
            try f.together {
                var who: [_Row] = []
                if let ids { who = ids.compactMap { f.row($0._key.table - s._base, $0._key.pk) } }
                else {
                    let r = fetchRequest.copy() as! NSFetchRequest<any NSFetchRequestResult>
                    (r.includesPendingChanges, r.resultType, r.affectedStores) = (false, .managedObjectIDResultType, [s])
                    who = try c._fetch(r).compactMap { ($0 as? NSManagedObjectID).flatMap { f.row($0._key.table - s._base, $0._key.pk) } }
                }
                var acts: [_Act] = [], done = Set<_Link>(), changed: [_Link: [_Kept]] = [:], order: [_Link] = []
                var i = 0
                while i < who.count {
                    let r = who[i]
                    i += 1
                    guard done.insert(r.link).inserted, let e = s._entities[Int(r.entity)] else { continue }
                    acts.append(_Act(kind: .delete, entity: r.entity, pk: r.pk, left: f.tracks ? e._all.enumerated().compactMap { ($1 as? NSAttributeDescription)?.preservesValueInHistoryOnDeletion == true ? ($0, r.values[$0]) : nil } : []))
                    gone.append(NSManagedObjectID(e, s, _Key(table: s._base + f.sorts[Int(r.entity)].root, pk: r.pk)))
                    for p in e._all {
                        guard let d = p as? NSRelationshipDescription else { continue }
                        var there: [_Link] = []
                        if case .link(let l) = r.values[d._at] { there = [l] } else if case .links(let all) = r.values[d._at] { there = all } else if let m = f.sorts[Int(r.entity)].many.first(where: { $0.place == d._at }) { there = f.back(m, to: r.pk) }
                        if d.deleteRule == .cascadeDeleteRule { who += there.compactMap { f.row($0) } }
                        else if let back = d.inverseRelationship {
                            for l in there {
                                guard let x = f.row(l) else { continue }
                                if changed[l] == nil { order.append(l) }
                                var all = changed[l] ?? x.values
                                if case .links(let old) = all[back._at] { all[back._at] = .links(old.filter { $0 != r.link }) } else if case .link(let o) = all[back._at], o == r.link { all[back._at] = .none }
                                changed[l] = all
                            }
                        }
                    }
                }
                for l in order where !done.contains(l) { let x = f.row(l)!; acts.append(_Act(kind: .update, entity: l.entity, pk: l.pk, row: _Row(l.entity, l.pk, x.version + 1, changed[l]!))) }
                try c.commit(s, f, acts)
            }
        }
        return NSBatchDeleteResult(resultType == .resultTypeStatusOnly ? NSNumber(value: true) : resultType == .resultTypeCount ? NSNumber(value: gone.count) : gone, resultType)
    }
}

// MARK: History

extension NSManagedObjectContext {
    /// Forgets these transactions and no others, which only SwiftData asks for.
    public func _forget(_ gone: Set<Int64>) throws {
        for s in persistentStoreCoordinator?.persistentStores ?? [] { if let f = s._shelf, f.tracks { try f.together { try f.forgetDeeds(Set(gone.map { Int($0) })) } } }
    }
}

open class NSPersistentHistoryToken: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    open class var supportsSecureCoding: Bool { true }
    public final let _numbers: [String: Int]
    public init(_ n: [String: Int]) { _numbers = n }
    public override init() { _numbers = [:] }
    public required init?(coder c: NSCoder) { _numbers = (c.decodeObject(forKey: "numbers") as? [String: NSNumber])?.mapValues(\.intValue) ?? [:] }
    open func encode(with c: NSCoder) { c.encode(_numbers.mapValues { NSNumber(value: $0) } as NSDictionary, forKey: "numbers") }
    public func copy(with zone: NSZone? = nil) -> Any { self }
    open override func isEqual(_ o: Any?) -> Bool { (o as? NSPersistentHistoryToken)?._numbers == _numbers }
    open override var hash: Int { _numbers.hashValue }
    open override var description: String { "<NSPersistentHistoryToken - \(_numbers)>" }
}
@_foreign public enum NSPersistentHistoryChangeType: Int, Sendable { case insert = 0, update, delete }
@_foreign public enum NSPersistentHistoryResultType: Int, Sendable { case statusOnly = 0, objectIDs, count, transactionsOnly, changesOnly, transactionsAndChanges }
open class NSPersistentHistoryChange: NSObject, NSCopying, @unchecked Sendable {
    public let changeID: Int64, changedObjectID: NSManagedObjectID, changeType: NSPersistentHistoryChangeType, tombstone: [AnyHashable: Any]?, updatedProperties: Set<NSPropertyDescription>?
    open internal(set) weak var transaction: NSPersistentHistoryTransaction?
    init(_ n: Int64, _ a: _Act, _ s: NSPersistentStore, _ f: _Shelf) {
        let e = s._entities[Int(a.entity)]!
        changeID = n
        changedObjectID = NSManagedObjectID(e, s, _Key(table: s._base + f.sorts[Int(a.entity)].root, pk: a.pk))
        changeType = [.insert: .insert, .update: .update, .delete: .delete][a.kind]!
        updatedProperties = a.kind == .update ? Set(a.changed.map { e._all[$0] }) : nil
        tombstone = a.kind == .delete && !a.left.isEmpty ? Dictionary(a.left.compactMap { i, v in v.plain((e._all[i] as? NSAttributeDescription)?.attributeType ?? .undefinedAttributeType).map { (e._all[i].name as AnyHashable, $0) } }) { $1 } : nil
    }
    public func copy(with zone: NSZone? = nil) -> Any { self }
    nonisolated(unsafe) private static let entity_: NSEntityDescription = {
        let e = NSEntityDescription()
        e.name = "Change"
        e.properties = [("changeID", .integer64AttributeType), ("changedObjectID", .objectIDAttributeType), ("changeType", .integer64AttributeType), ("tombstone", .transformableAttributeType), ("updatedProperties", .transformableAttributeType)].map { n, t in let a = NSAttributeDescription(); (a.name, a.attributeType) = (n, t as NSAttributeType); return a }
        return e
    }()
    /// What a condition on changes may ask, as Apple names them
    final var _fields: [String: Any] { var d: [String: Any] = ["changeID": changeID, "changedObjectID": changedObjectID, "changeType": changeType.rawValue]; d["updatedProperties"] = updatedProperties; d["tombstone"] = tombstone; return d }
    open class var entityDescription: NSEntityDescription? { entity_ }
    open class func entityDescription(with c: NSManagedObjectContext) -> NSEntityDescription? { entity_ }
    open class var fetchRequest: NSFetchRequest<any NSFetchRequestResult>? { let r = NSFetchRequest<any NSFetchRequestResult>(entityName: "Change"); r.entity = entity_; return r }
    open override var description: String { "<NSPersistentHistoryChange: \(changeID) \(changedObjectID) \(changeType)>" }
}
open class NSPersistentHistoryTransaction: NSObject, NSCopying, @unchecked Sendable {
    public let timestamp: Date, transactionNumber: Int64, storeID: String, bundleID: String, processID: String, contextName: String?, author: String?, token: NSPersistentHistoryToken
    init(_ d: _Deed, _ s: NSPersistentStore, _ f: _Shelf, changes with: Bool) {
        (timestamp, transactionNumber, storeID, bundleID, processID, contextName, author) = (d.when, Int64(d.number), s.identifier, d.bundle, d.process, d.context, d.author)
        token = NSPersistentHistoryToken([s.identifier: d.number])
        // Those that came, those that changed and those that went. Among each Apple's have no order that means anything; of two the last is first.
        let all = with ? d.acts.reversed() : []
        changes = with ? (all.filter { $0.kind == .insert } + all.filter { $0.kind == .update } + all.filter { $0.kind == .delete }).enumerated().map { NSPersistentHistoryChange(Int64(d.first + $0), $1, s, f) } : nil
        super.init()
        for c in changes ?? [] { c.transaction = self }
    }
    public func copy(with zone: NSZone? = nil) -> Any { self }
    open private(set) var changes: [NSPersistentHistoryChange]?
    /// With those of its changes that fit, or not at all
    final func _only(_ p: NSPredicate) -> Self? { changes = changes?.filter { p.evaluate(with: $0._fields) }; return changes?.isEmpty ?? true ? nil : self }
    open func objectIDNotification() -> Notification {
        func ids(_ t: NSPersistentHistoryChangeType) -> Set<NSManagedObjectID> { Set((changes ?? []).filter { $0.changeType == t }.map(\.changedObjectID)) }
        let all = [NSInsertedObjectIDsKey: ids(.insert), NSUpdatedObjectIDsKey: ids(.update), NSDeletedObjectIDsKey: ids(.delete)]
        return Notification(name: .NSManagedObjectContextDidSaveObjectIDs, object: nil, userInfo: all.filter { !$0.value.isEmpty })
    }
    /// What a condition on transactions may ask, as Apple names them
    final var _fields: [String: Any] { var d: [String: Any] = ["timestamp": timestamp, "transactionNumber": transactionNumber, "storeID": storeID, "bundleID": bundleID, "processID": processID, "token": token]; d["author"] = author; d["contextName"] = contextName; return d }
    nonisolated(unsafe) private static let entity_: NSEntityDescription = {
        let e = NSEntityDescription()
        e.name = "Transaction"
        e.properties = [("author", .stringAttributeType), ("contextName", .stringAttributeType), ("bundleID", .stringAttributeType), ("processID", .stringAttributeType), ("storeID", .stringAttributeType), ("timestamp", .dateAttributeType), ("transactionNumber", .integer64AttributeType), ("token", .integer64AttributeType)].map { (n: String, t: NSAttributeType) in let a = NSAttributeDescription(); (a.name, a.attributeType) = (n, t); return a }
        return e
    }()
    open class var entityDescription: NSEntityDescription? { entity_ }
    open class func entityDescription(with c: NSManagedObjectContext) -> NSEntityDescription? { entity_ }
    open class var fetchRequest: NSFetchRequest<any NSFetchRequestResult>? { let r = NSFetchRequest<any NSFetchRequestResult>(entityName: "Transaction"); r.entity = entity_; return r }
    open override var description: String { "<NSPersistentHistoryTransaction: \(transactionNumber) author \(author ?? "(null)") changes \(changes?.count ?? 0)>" }
}
open class NSPersistentHistoryResult: NSPersistentStoreResult, @unchecked Sendable { public let result: Any?, resultType: NSPersistentHistoryResultType; init(_ r: Any?, _ t: NSPersistentHistoryResultType) { (result, resultType) = (r, t) } }
open class NSPersistentHistoryChangeRequest: NSPersistentStoreRequest, @unchecked Sendable {
    private enum What { case after(Date?, [String: Int]?), of([NSPersistentHistoryTransaction]), asked(NSFetchRequest<any NSFetchRequestResult>) }
    private let what: What, deletes: Bool
    open var resultType = NSPersistentHistoryResultType.transactionsAndChanges
    open var fetchRequest: NSFetchRequest<any NSFetchRequestResult>?, token: NSPersistentHistoryToken?
    private init(_ w: What, deletes d: Bool) { (what, deletes) = (w, d); super.init(); if d { resultType = .statusOnly } }
    open class func fetchHistory(after d: Date) -> NSPersistentHistoryChangeRequest { NSPersistentHistoryChangeRequest(.after(d, nil), deletes: false) }
    open class func fetchHistory(after t: NSPersistentHistoryToken?) -> NSPersistentHistoryChangeRequest { let r = NSPersistentHistoryChangeRequest(.after(nil, t?._numbers ?? [:]), deletes: false); r.token = t; return r }
    open class func fetchHistory(after t: NSPersistentHistoryTransaction?) -> NSPersistentHistoryChangeRequest { fetchHistory(after: t?.token) }
    open class func fetchHistory(withFetch r: NSFetchRequest<any NSFetchRequestResult>) -> NSPersistentHistoryChangeRequest { let h = NSPersistentHistoryChangeRequest(.asked(r), deletes: false); h.fetchRequest = r; return h }
    open class func deleteHistory(before d: Date) -> NSPersistentHistoryChangeRequest { NSPersistentHistoryChangeRequest(.after(d, nil), deletes: true) }
    open class func deleteHistory(before t: NSPersistentHistoryToken?) -> NSPersistentHistoryChangeRequest { NSPersistentHistoryChangeRequest(.after(nil, t?._numbers ?? [:]), deletes: true) }
    open class func deleteHistory(before t: NSPersistentHistoryTransaction?) -> NSPersistentHistoryChangeRequest { deleteHistory(before: t?.token) }

    func _run(_ c: NSManagedObjectContext) throws -> NSPersistentStoreResult {
        var all: [NSPersistentHistoryTransaction] = []
        for s in c.persistentStoreCoordinator?.persistentStores ?? [] where affectedStores?.contains(where: { $0 === s }) ?? true {
            guard let f = s._shelf, f.tracks else { continue }
            f.catchUp()
            if deletes {
                var until = 0
                switch what {
                case .after(let d?, _): until = f.deeds.first { $0.when >= d }?.number ?? f.lastDeed + 1
                case .after(nil, let t): until = t?[s.identifier] ?? 0
                default: break
                }
                try f.together { try f.forgetDeeds(before: until) }
                continue
            }
            let with = resultType == .transactionsAndChanges || resultType == .changesOnly || resultType == .objectIDs || resultType == .count
            for d in f.deeds {
                switch what {
                case .after(let date?, _): if d.when <= date { continue }
                case .after(nil, let t): if d.number <= t?[s.identifier] ?? 0 { continue }
                default: break
                }
                all.append(NSPersistentHistoryTransaction(d, s, f, changes: with))
            }
            if case .after(nil, let t?) = what, let n = t[s.identifier], let first = f.deeds.first?.number, n < first - 1, n > 0 { throw _wrong(NSPersistentHistoryTokenExpiredError, [:]) }
        }
        if deletes { return NSPersistentHistoryResult(NSNumber(value: true), resultType) }
        if case .asked(let r) = what, let p = r.predicate { if r.entityName == "Change" { all = all.compactMap { $0._only(p) } } else { all = all.filter { p.evaluate(with: $0._fields) } } }
        let out: Any? = switch resultType {
        case .statusOnly: NSNumber(value: !all.isEmpty)
        case .objectIDs: all.flatMap { ($0.changes ?? []).map(\.changedObjectID) }
        case .count: NSNumber(value: all.reduce(0) { $0 + ($1.changes?.count ?? 0) })
        case .changesOnly: all.flatMap { $0.changes ?? [] }
        default: all
        }
        return NSPersistentHistoryResult(out, resultType)
    }
}
