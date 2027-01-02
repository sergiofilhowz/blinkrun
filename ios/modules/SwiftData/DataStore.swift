import CoreData

// Stores that an app makes itself. They are asked for snapshots of models and given them, and what they give is put where the rows of our own
// stores are.

public typealias DataStoreSnapshotValue = Codable & Sendable
public enum DataStoreError: Error, Sendable { case invalidPredicate, preferInMemoryFilter, preferInMemorySort, unsupportedFeature }
/// Who asks
public struct EditingState: Identifiable, Hashable, Sendable {
    public let id: UUID
    public var author: String?
    public static func == (a: Self, b: Self) -> Bool { a.id == b.id }
    public func hash(into h: inout Hasher) { h.combine(id) }
}
public struct DataStoreFetchRequest<T: PersistentModel> { public let descriptor: FetchDescriptor<T>, editingState: EditingState }
public struct DataStoreFetchResult<ModelType: PersistentModel, SnapshotType: DataStoreSnapshot> {
    public let descriptor: FetchDescriptor<ModelType>, fetchedSnapshots: [SnapshotType], relatedSnapshots: [PersistentIdentifier: SnapshotType]
    public init(descriptor: FetchDescriptor<ModelType>, fetchedSnapshots: [SnapshotType], relatedSnapshots: [PersistentIdentifier: SnapshotType] = [:]) { (self.descriptor, self.fetchedSnapshots, self.relatedSnapshots) = (descriptor, fetchedSnapshots, relatedSnapshots) }
}
public struct DataStoreSaveChangesRequest<SnapshotType: DataStoreSnapshot> { public let editingState: EditingState, inserted: [SnapshotType], updated: [SnapshotType], deleted: [SnapshotType] }
public final class DataStoreSaveChangesResult<T: DataStoreSnapshot> {
    public let storeIdentifier: String, remappedIdentifiers: [PersistentIdentifier: PersistentIdentifier], snapshotsToReregister: [PersistentIdentifier: T], historyToken: (any HistoryToken)?
    public convenience init(for s: String, remappedIdentifiers r: [PersistentIdentifier: PersistentIdentifier] = [:], snapshotsToReregister a: [PersistentIdentifier: T] = [:]) { self.init(for: s, remappedIdentifiers: r, snapshotsToReregister: a, historyToken: nil) }
    public init(for s: String, remappedIdentifiers r: [PersistentIdentifier: PersistentIdentifier] = [:], snapshotsToReregister a: [PersistentIdentifier: T] = [:], historyToken t: (any HistoryToken)?) { (storeIdentifier, remappedIdentifiers, snapshotsToReregister, historyToken) = (s, r, a, t) }
}
public struct DataStoreBatchDeleteRequest<T: PersistentModel> { public let editingState: EditingState, predicate: Predicate<T>?, includeSubclasses: Bool }

public protocol DataStore: AnyObject {
    associatedtype Configuration: DataStoreConfiguration
    associatedtype Snapshot: DataStoreSnapshot
    init(_ configuration: Configuration, migrationPlan: (any SchemaMigrationPlan.Type)?) throws
    var configuration: Configuration { get }
    var identifier: String { get }
    var schema: Schema { get }
    func fetch<T: PersistentModel>(_ request: DataStoreFetchRequest<T>) throws -> DataStoreFetchResult<T, Snapshot>
    func fetchCount<T: PersistentModel>(_ request: DataStoreFetchRequest<T>) throws -> Int
    func fetchIdentifiers<T: PersistentModel>(_ request: DataStoreFetchRequest<T>) throws -> [PersistentIdentifier]
    func save(_ request: DataStoreSaveChangesRequest<Snapshot>) throws -> DataStoreSaveChangesResult<Snapshot>
    func erase() throws
    func initializeState(for editingState: EditingState)
    func invalidateState(for editingState: EditingState)
    func cachedSnapshots(for persistentIdentifiers: [PersistentIdentifier], editingState: EditingState) throws -> [PersistentIdentifier: Snapshot]
}
extension DataStore {
    public func fetchCount<T: PersistentModel>(_ r: DataStoreFetchRequest<T>) throws -> Int { try fetch(r).fetchedSnapshots.count }
    public func fetchIdentifiers<T: PersistentModel>(_ r: DataStoreFetchRequest<T>) throws -> [PersistentIdentifier] { try fetch(r).fetchedSnapshots.map(\.persistentIdentifier) }
    public func erase() throws { throw DataStoreError.unsupportedFeature }
    public func initializeState(for editingState: EditingState) {}
    public func invalidateState(for editingState: EditingState) {}
    public func cachedSnapshots(for persistentIdentifiers: [PersistentIdentifier], editingState: EditingState) throws -> [PersistentIdentifier: Snapshot] { [:] }
}
public protocol DataStoreBatching: DataStore { func delete<T: PersistentModel>(_ request: DataStoreBatchDeleteRequest<T>) throws }

// MARK: What a model has at one time

public protocol DataStoreSnapshot: Decodable, Encodable, Sendable {
    init(from backingData: any BackingData, relatedBackingDatas: inout [PersistentIdentifier: any BackingData])
    var persistentIdentifier: PersistentIdentifier { get }
    func copy(persistentIdentifier: PersistentIdentifier, remappedIdentifiers: [PersistentIdentifier: PersistentIdentifier]?) -> Self
}
public enum DataStoreSnapshotCodingKey: CodingKey, Sendable {
    case persistentIdentifier, modeledProperty(String)
    public var stringValue: String { switch self { case .persistentIdentifier: "persistentIdentifier"; case .modeledProperty(let n): n } }
    public init?(stringValue s: String) { self = s == "persistentIdentifier" ? .persistentIdentifier : .modeledProperty(s) }
    public var intValue: Int? { nil }
    public init?(intValue: Int) { nil }
}
public struct DefaultSnapshot: DataStoreSnapshot, @unchecked Sendable {
    public let persistentIdentifier: PersistentIdentifier
    /// By the names of the variables. Of others there are only identifiers.
    let values: [String: Any]
    private init(_ i: PersistentIdentifier, _ v: [String: Any]) { (persistentIdentifier, values) = (i, v) }
    public init(from b: any BackingData, relatedBackingDatas: inout [PersistentIdentifier: any BackingData]) { self.init((b as! any Backed).object) }
    init(_ o: _Object) {
        var all: [String: Any] = [:]
        for (i, p) in o.entity._properties.enumerated() {
            switch o._get(i) {
            case .none: continue
            case .one(let x): all[p.name] = PersistentIdentifier(x.objectID)
            case .many(let m): all[p.name] = (m?.list ?? []).map { PersistentIdentifier($0.objectID) }
            case .any(let t): all[p.name] = t.value
            case let k: all[p.name] = k
            }
        }
        for f in o.kind?.all ?? [] { if let k = all[f.name] as? _Kept { all[f.name] = (f.bare as? any _Plain.Type).map { $0.init(_kept: k) as Any } } }
        self.init(PersistentIdentifier(o.objectID), all)
    }
    public func copy(persistentIdentifier i: PersistentIdentifier, remappedIdentifiers new: [PersistentIdentifier: PersistentIdentifier]? = nil) -> DefaultSnapshot {
        guard let new else { return DefaultSnapshot(i, values) }
        return DefaultSnapshot(i, values.mapValues { v in if let x = v as? PersistentIdentifier { return new[x] ?? x }; if let all = v as? [PersistentIdentifier] { return all.map { new[$0] ?? $0 } }; return v })
    }
    public init(from d: any Decoder) throws {
        let c = try d.container(keyedBy: DataStoreSnapshotCodingKey.self), i = try c.decode(PersistentIdentifier.self, forKey: .persistentIdentifier)
        guard let m = _Model.named[i.entityName] else { throw SwiftDataError.unknownSchema }
        var all: [String: Any] = [:]
        for f in m.all {
            let k = DataStoreSnapshotCodingKey.modeledProperty(f.name)
            if f.target != nil { all[f.name] = f.isMany ? try c.decodeIfPresent([PersistentIdentifier].self, forKey: k) : try c.decodeIfPresent(PersistentIdentifier.self, forKey: k) }
            else if let t = f.bare as? any Decodable.Type { func one<T: Decodable>(_: T.Type) throws -> Any? { try c.decodeIfPresent(T.self, forKey: k) }; all[f.name] = try one(t) }
        }
        self.init(i, all)
    }
    public func encode(to e: any Encoder) throws {
        var c = e.container(keyedBy: DataStoreSnapshotCodingKey.self)
        try c.encode(persistentIdentifier, forKey: .persistentIdentifier)
        for (n, v) in values { if let v = v as? any Encodable { try c.encode(v, forKey: .modeledProperty(n)) } else { throw EncodingError.invalidValue(v, .init(codingPath: e.codingPath, debugDescription: "\(persistentIdentifier.entityName).\(n) can't be encoded")) } }
    }
}
protocol Backed { var object: _Object { get } }
extension _KKMDBackingData: Backed {}
extension DataStoreSnapshot {
    /// One of an app's own says what it has as it encodes itself.
    fileprivate func plain() throws -> DefaultSnapshot { try self as? DefaultSnapshot ?? JSONDecoder().decode(DefaultSnapshot.self, from: JSONEncoder().encode(self)) }
}

// MARK: Between both

final class Bridge: NSIncrementalStore, @unchecked Sendable {
    nonisolated(unsafe) private static var coming: (any DataStore)?
    let store: any DataStore
    /// What is known of each, and what those are called that wait to be saved
    private var known: [NSManagedObjectID: DefaultSnapshot] = [:], early: [PersistentIdentifier: PersistentIdentifier] = [:]
    override init(persistentStoreCoordinator c: NSPersistentStoreCoordinator?, configurationName n: String?, at u: URL, options o: [AnyHashable: Any]? = nil) { store = Self.coming!; super.init(persistentStoreCoordinator: c, configurationName: n, at: u, options: o) }
    static func open(_ c: any DataStoreConfiguration, _ schema: Schema, _ plan: (any SchemaMigrationPlan.Type)?, _ root: NSPersistentStoreCoordinator, _ name: String?) throws -> NSPersistentStore {
        func make<C: DataStoreConfiguration>(_ c: C) throws -> any DataStore {
            var c = c
            if c.schema == nil { c.schema = schema }
            try c.validate()
            guard let own = c as? C.Store.Configuration else { throw SwiftDataError.loadIssueModelContainer }
            return try C.Store(own, migrationPlan: plan)
        }
        coming = try make(c)
        defer { coming = nil }
        NSPersistentStoreCoordinator.registerStoreClass(Bridge.self, forStoreType: "SwiftData.DataStore")
        return try root.addPersistentStore(ofType: "SwiftData.DataStore", configurationName: name, at: URL(fileURLWithPath: "/dev/null"), options: nil)
    }
    override func loadMetadata() throws { metadata = [NSStoreUUIDKey: store.identifier, NSStoreTypeKey: type] }

    private func id(_ i: PersistentIdentifier) -> NSManagedObjectID? { persistentStoreCoordinator?.managedObjectModel.entitiesByName[i.entityName].map { _id($0, i.key) } }
    private func state(_ c: NSManagedObjectContext) -> EditingState { (c._owner as? ModelContext)?.editingState ?? EditingState(id: UUID(), author: c.transactionAuthor) }
    /// What is wanted, in the order in which the store gives it. If it can't look for something or sort by itself it is asked for all.
    override func _find(_ r: NSFetchRequest<any NSFetchRequestResult>, _ c: NSManagedObjectContext) throws -> [Any] {
        func find<T: PersistentModel, S: DataStore>(_: T.Type, _ s: S) throws -> [Any] {
            var d = r._origin as? FetchDescriptor<T> ?? FetchDescriptor<T>(), predicate: Predicate<T>?, isSorted = true
            if r.resultType.contains(.countResultType), let n = try? s.fetchCount(DataStoreFetchRequest(descriptor: d, editingState: state(c))) { return [NSNumber(value: n)] }
            if r.resultType.contains(.managedObjectIDResultType), let all = try? s.fetchIdentifiers(DataStoreFetchRequest(descriptor: d, editingState: state(c))) { return all.compactMap(id) }
            let (from, most) = (d.fetchOffset ?? 0, d.fetchLimit)
            var found: DataStoreFetchResult<T, S.Snapshot>?
            while found == nil {
                do { found = try s.fetch(DataStoreFetchRequest(descriptor: d, editingState: state(c))) }
                catch DataStoreError.preferInMemoryFilter where predicate == nil && d.predicate != nil { predicate = d.predicate; (d.predicate, d.fetchLimit, d.fetchOffset) = (nil, nil, nil) }
                catch DataStoreError.preferInMemorySort where isSorted && !d.sortBy.isEmpty { isSorted = false; (d.sortBy, d.fetchLimit, d.fetchOffset) = ([], nil, nil) }
            }
            for (_, x) in found!.relatedSnapshots { try learn(x.plain()) }
            let ids = try found!.fetchedSnapshots.compactMap { try learn($0.plain()) }
            var all = ids.map { (c.object(with: $0) as! _Object).of(T.self) }
            if let predicate { all = try all.filter { try predicate.evaluate($0) } }
            if !isSorted, let by = (r._origin as? FetchDescriptor<T>)?.sortBy { all.sort(using: by) }
            if predicate != nil || !isSorted { all = Array(most.map { all.dropFirst(from).prefix($0) } ?? all.dropFirst(from)) }
            if r.resultType.contains(.countResultType) { return [NSNumber(value: all.count)] }
            let objects = all.map(\._$o)
            return r.resultType.contains(.managedObjectIDResultType) ? objects.map(\.objectID) : objects
        }
        return try find(r.entity!._modelType as! any PersistentModel.Type, store)
    }
    @discardableResult private func learn(_ s: DefaultSnapshot) -> NSManagedObjectID? { guard let i = id(s.persistentIdentifier) else { return nil }; known[i] = s; return i }
    private func snapshot(_ i: NSManagedObjectID, _ c: NSManagedObjectContext) -> DefaultSnapshot? {
        if let s = known[i] { return s }
        func ask<S: DataStore>(_ s: S) -> DefaultSnapshot? { let p = PersistentIdentifier(i); return try? s.cachedSnapshots(for: [p], editingState: state(c))[p]?.plain() }
        if let s = ask(store) { known[i] = s; return s }
        let r = NSFetchRequest<any NSFetchRequestResult>(entityName: i.entity.name ?? "")
        r.entity = i.entity
        _ = try? _find(r, c)
        return known[i]
    }
    override func _rowNow(_ i: NSManagedObjectID, _ c: NSManagedObjectContext) -> _Row? {
        guard let s = snapshot(i, c) else { return nil }
        return _rowOf(i, 1) { p in let v = s.values[p.name]; return (v as? PersistentIdentifier).flatMap { self.id($0) } ?? v }
    }
    /// One that says nothing of who belongs to it is told by those.
    override func _links(_ i: NSManagedObjectID, _ r: NSRelationshipDescription, _ c: NSManagedObjectContext) -> [NSManagedObjectID] {
        if let all = snapshot(i, c)?.values[r.name] as? [PersistentIdentifier] { return all.compactMap(id) }
        guard let back = r.inverseRelationship?.name else { return [] }
        let me = PersistentIdentifier(i)
        return known.filter { ($0.value.values[back] as? PersistentIdentifier) == me }.map(\.key)
    }
    override func _knows(_ i: NSManagedObjectID, _ now: Bool) {}

    /// The store says what new ones are called, once it has them. Until then they have a name that nobody else has.
    override func _ids(_ all: [NSManagedObject]) throws -> [NSManagedObjectID] { all.map { o in let i = _id(o.entity, UUID().uuidString); early[PersistentIdentifier(i)] = PersistentIdentifier(o.objectID); return i } }
    override func _hands(_ c: NSManagedObjectContext, _ new: [NSManagedObject], _ changed: [NSManagedObject], _ gone: [NSManagedObject]) throws {
        func save<S: DataStore>(_ s: S) throws {
            func shot(_ o: NSManagedObject) -> S.Snapshot {
                var others: [PersistentIdentifier: any BackingData] = [:]
                let i = PersistentIdentifier(o.objectID)
                return S.Snapshot(from: (o as! _Object).backing, relatedBackingDatas: &others).copy(persistentIdentifier: early[i] ?? i, remappedIdentifiers: early)
            }
            let r = try s.save(DataStoreSaveChangesRequest(editingState: state(c), inserted: new.map(shot), updated: changed.map(shot), deleted: gone.map(shot)))
            for o in new { if let i = early.removeValue(forKey: PersistentIdentifier(o.objectID)), let to = r.remappedIdentifiers[i] { _rename(o.objectID, to.key) } }
            for o in gone { known[o.objectID] = nil }
            for o in new + changed { known[o.objectID] = DefaultSnapshot(o as! _Object) }
            for (_, x) in r.snapshotsToReregister { try learn(x.plain()) }
        }
        try save(store)
    }
}
extension _Object {
    var kind: _Model? { (entity._modelType as? any PersistentModel.Type)?._$model }
    fileprivate var backing: any BackingData { func of<T: PersistentModel>(_: T.Type) -> any BackingData { _KKMDBackingData<T>(self) }; return of(entity._modelType as! any PersistentModel.Type) }
}

// MARK: Ours, for a store of an app's own that hands on what it is asked

public final class DefaultStore: DataStore, DataStoreBatching, HistoryProviding {
    public typealias Configuration = ModelConfiguration
    public typealias Snapshot = DefaultSnapshot
    public typealias HistoryType = DefaultHistoryTransaction
    public typealias TokenType = DefaultHistoryToken
    public let configuration: ModelConfiguration, schema: Schema, identifier: String
    public var name: String { configuration.name }
    private let container: ModelContainer
    public init(_ c: ModelConfiguration, migrationPlan p: (any SchemaMigrationPlan.Type)?) throws {
        guard let s = c.schema else { throw SwiftDataError.loadIssueModelContainer }
        (configuration, schema, container) = (c, s, try ModelContainer(for: s, migrationPlan: p, configurations: c))
        identifier = container.coordinator.persistentStores[0].identifier
    }
    private func context(_ e: EditingState) -> ModelContext { let c = ModelContext(container); (c.autosaveEnabled, c.author) = (false, e.author); return c }
    public func fetch<T: PersistentModel>(_ r: DataStoreFetchRequest<T>) throws -> DataStoreFetchResult<T, DefaultSnapshot> { DataStoreFetchResult(descriptor: r.descriptor, fetchedSnapshots: try context(r.editingState).fetch(r.descriptor).map { DefaultSnapshot($0._$o) }) }
    public func fetchCount<T: PersistentModel>(_ r: DataStoreFetchRequest<T>) throws -> Int { try context(r.editingState).fetchCount(r.descriptor) }
    public func fetchIdentifiers<T: PersistentModel>(_ r: DataStoreFetchRequest<T>) throws -> [PersistentIdentifier] { try context(r.editingState).fetchIdentifiers(r.descriptor) }
    public func delete<T: PersistentModel>(_ r: DataStoreBatchDeleteRequest<T>) throws { try context(r.editingState).delete(model: T.self, where: r.predicate, includeSubclasses: r.includeSubclasses) }
    public func erase() throws { try container.erase() }
    public func cachedSnapshots(for all: [PersistentIdentifier], editingState e: EditingState) throws -> [PersistentIdentifier: DefaultSnapshot] {
        let c = context(e)
        return all.reduce(into: [:]) { out, i in if let o = i.key(in: container.coordinator).flatMap({ try? c._nsContext.existingObject(with: $0) }) as? _Object { out[i] = DefaultSnapshot(o) } }
    }
    public func save(_ r: DataStoreSaveChangesRequest<DefaultSnapshot>) throws -> DataStoreSaveChangesResult<DefaultSnapshot> {
        let c = context(r.editingState)
        var new: [PersistentIdentifier: _Object] = [:]
        for s in r.inserted { if let e = container.coordinator.managedObjectModel.entitiesByName[s.persistentIdentifier.entityName] { let o = _Object(entity: e, insertInto: c._nsContext); _ = o.model; new[s.persistentIdentifier] = o } }
        func there(_ i: PersistentIdentifier) -> _Object? { new[i] ?? i.key(in: container.coordinator).flatMap { c._nsContext.object(with: $0) as? _Object } }
        for s in r.inserted + r.updated {
            guard let o = there(s.persistentIdentifier) else { continue }
            for (n, p) in o.entity.propertiesByName {
                let v = s.values[n]
                if p is NSRelationshipDescription { o.setValue((v as? PersistentIdentifier).flatMap(there) ?? (v as? [PersistentIdentifier]).map { NSSet(array: $0.compactMap(there)) }, forKey: n) } else { o.setValue(v, forKey: n) }
            }
        }
        for s in r.deleted { if let o = there(s.persistentIdentifier) { c._nsContext.delete(o) } }
        try c.save()
        return DataStoreSaveChangesResult(for: identifier, remappedIdentifiers: new.mapValues { PersistentIdentifier($0.objectID) })
    }
    public func fetchHistory(_ d: HistoryDescriptor<DefaultHistoryTransaction>) throws -> [DefaultHistoryTransaction] { try ModelContext(container).fetchHistory(d) }
    public func deleteHistory(_ d: HistoryDescriptor<DefaultHistoryTransaction>) throws { try ModelContext(container).deleteHistory(d) }
}

extension NSManagedObjectModel {
    /// The model of some classes, for an app that has both SwiftData and Core Data
    public static func makeManagedObjectModel(for s: Schema, mergedWith m: NSManagedObjectModel? = nil) -> NSManagedObjectModel? { let made = s.made(); return m.map { NSManagedObjectModel(byMerging: [made, $0]) } ?? made }
    public static func makeManagedObjectModel(for t: [any PersistentModel.Type], mergedWith m: NSManagedObjectModel? = nil) -> NSManagedObjectModel? { makeManagedObjectModel(for: Schema(t), mergedWith: m) }
    public static func makeManagedObjectModel(for t: any PersistentModel.Type..., mergedWith m: NSManagedObjectModel? = nil) -> NSManagedObjectModel? { makeManagedObjectModel(for: Schema(t), mergedWith: m) }
}
