import CoreData

public struct FetchDescriptor<T: PersistentModel> {
    public var predicate: Predicate<T>?, sortBy: [SortDescriptor<T>]
    public var fetchLimit: Int?, fetchOffset: Int?, includePendingChanges = true
    public var propertiesToFetch: [PartialKeyPath<T>] = [], relationshipKeyPathsForPrefetching: [PartialKeyPath<T>] = []
    public init(predicate: Predicate<T>? = nil, sortBy: [SortDescriptor<T>] = []) { (self.predicate, self.sortBy) = (predicate, sortBy) }

    /// The same for Core Data
    public func _request<R: NSFetchRequestResult>() -> NSFetchRequest<R> {
        let r = NSFetchRequest<R>(entityName: T._$model.name)
        if let p = predicate { r.predicate = NSPredicate(_says: p._says) { try p.evaluate(($0 as! _Object).of(T.self)) } }
        r.sortDescriptors = sortBy.map { NSSortDescriptor(_named: $0) }
        (r.fetchLimit, r.fetchOffset, r.includesPendingChanges) = (fetchLimit ?? 0, fetchOffset ?? 0, includePendingChanges)
        // What others have saved comes with what is fetched, and not by itself.
        r.shouldRefreshRefetchedObjects = true
        return r
    }
    /// Whether another asks for the same
    public func _isSame(_ d: Self) -> Bool {
        func says(_ p: Predicate<T>?) -> [_Asked] { p.map { [$0._says] } ?? [] }
        return says(predicate) == says(d.predicate) && sortBy == d.sortBy && fetchLimit == d.fetchLimit && fetchOffset == d.fetchOffset && includePendingChanges == d.includePendingChanges
    }
}

/// What a fetch in batches gives: models come when they are asked for.
public struct FetchResultsCollection<Element: PersistentModel>: RandomAccessCollection {
    let all: [NSManagedObject]
    public var startIndex: Int { 0 }
    public var endIndex: Int { all.count }
    public subscript(i: Int) -> Element { (all[i] as! _Object).of(Element.self) }
}

/// Where an app works with its models. Nothing that is done here is seen elsewhere until it is saved.
public class ModelContext: Equatable, CustomDebugStringConvertible {
    public static let willSave = Notification.Name("ModelContextWillSave"), didSave = Notification.Name("ModelContextDidSave")
    public enum NotificationKey: String, Sendable { case queryGeneration, invalidatedAllIdentifiers, insertedIdentifiers = "inserted", updatedIdentifiers = "updated", deletedIdentifiers = "deleted", refreshedIdentifiers = "refreshed", invalidatedIdentifiers = "invalidated" }
    /// The container has its main context and that has the container: as long as an app runs, they stay.
    public let container: ModelContainer
    public let _core: NSManagedObjectContext
    var core: NSManagedObjectContext { _core }
    private var listener: (any NSObjectProtocol)?, isPlanned = false
    /// Who works with it from afar goes to where it was made.
    let isOfMain = Thread.isMainThread

    public convenience required init(_ container: ModelContainer) { self.init(container, main: false) }
    init(_ c: ModelContainer, main: Bool) {
        container = c
        _core = NSManagedObjectContext(concurrencyType: main ? .mainQueueConcurrencyType : .confinementConcurrencyType)
        _core.persistentStoreCoordinator = c.coordinator
        _core.mergePolicy = NSMergePolicy.overwrite
        autosaveEnabled = main
        _core._owner = self
        if main { listen() }
    }
    deinit { listener.map { NotificationCenter.default.removeObserver($0) } }

    /// The entity of an object that comes in
    func entity(_ o: _Object) -> NSEntityDescription {
        guard let e = container.coordinator.managedObjectModel.entitiesByName[o.entity.name ?? ""], e._modelType == o.entity._modelType else { fatalError("Failed to find any currently loaded container for \(o.entity.name ?? ""))") }
        return e
    }

    // MARK: Changes

    public var hasChanges: Bool { core.hasChanges }
    public var autosaveEnabled: Bool { didSet { if autosaveEnabled { listen(); plan() } } }
    public var undoManager: UndoManager? { get { core.undoManager } set { core.undoManager = newValue } }
    public var author: String? { get { core.transactionAuthor } set { core.transactionAuthor = newValue } }
    public var insertedModelsArray: [any PersistentModel] { models(core._newObjects) }
    public var changedModelsArray: [any PersistentModel] { models(core._changedObjects) }
    public var deletedModelsArray: [any PersistentModel] { core.processPendingChanges(); return models(core._goneObjects) }
    private func models(_ all: [NSManagedObject]) -> [any PersistentModel] { all.map { ($0 as! _Object).model } }

    public func insert<T: PersistentModel>(_ m: T) {
        let o = m._$o
        if let c = o.managedObjectContext, c !== core { fatalError("Illegal attempt to insert a model in to a different model context. Model \(m.persistentModelID) is already bound to \(String(describing: m.modelContext)) but insert was called on \(self)") }
        if o.managedObjectContext == nil { o.enter(self) } else { core.insert(o) }
    }
    public func delete<T: PersistentModel>(_ m: T) { let o = m._$o; if o.managedObjectContext === core { core.delete(o); core.processPendingChanges() } }
    public func delete<T: PersistentModel>(model t: T.Type, where p: Predicate<T>? = nil, includeSubclasses: Bool = true) throws {
        for m in try fetch(FetchDescriptor<T>(predicate: p)) { core.delete(m._$o) }
        core.processPendingChanges()
    }
    public func processPendingChanges() { core.processPendingChanges() }
    public func rollback() { core.rollback() }
    public func transaction(block: () throws -> Void) throws { try block(); try save() }
    public func save() throws {
        NotificationCenter.default.post(name: Self.willSave, object: self)
        guard hasChanges else { return }
        var about: [AnyHashable: Any] = [:]
        func ids(_ all: [NSManagedObject]) -> [PersistentIdentifier] { all.map { PersistentIdentifier($0.objectID) } }
        core.processPendingChanges()
        let new = core._newObjects, changed = core._changedObjects, gone = ids(core._goneObjects)
        try core.save()
        about[NotificationKey.insertedIdentifiers.rawValue] = ids(new)
        about[NotificationKey.updatedIdentifiers.rawValue] = ids(changed)
        about[NotificationKey.deletedIdentifiers.rawValue] = gone
        NotificationCenter.default.post(name: Self.didSave, object: self, userInfo: about)
    }
    private func listen() {
        if listener != nil { return }
        listener = NotificationCenter.default.addObserver(forName: .NSManagedObjectContextObjectsDidChange, object: core, queue: nil) { [weak self] _ in self?.plan() }
    }
    /// What is changed is saved once the app has nothing else to do.
    private func plan() {
        if !autosaveEnabled || isPlanned || !hasChanges { return }
        isPlanned = true
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            isPlanned = false
            if autosaveEnabled { do { try save() } catch { print("SwiftData: autosave failed: \(error)") } }
        }
    }

    // MARK: What is there

    public func _models<T: PersistentModel>(_ all: [NSManagedObject]) -> [T] { all.map { unsafeDowncast($0, to: _Object.self).of(T.self) } }
    private func asked<R>(_ f: () throws -> R) throws -> R { do { return try f() } catch is _Unsupported { throw SwiftDataError.unsupportedPredicate } }
    public func fetch<T: PersistentModel>(_ d: FetchDescriptor<T>) throws -> [T] { try asked { _models(try core.fetch(d._request() as NSFetchRequest<NSManagedObject>)) } }
    public func fetch<T: PersistentModel>(_ d: FetchDescriptor<T>, batchSize: Int) throws -> FetchResultsCollection<T> {
        if d.includePendingChanges, hasChanges { throw SwiftDataError.includePendingChangesWithBatchSize }
        return try asked { FetchResultsCollection(all: try core.fetch(d._request() as NSFetchRequest<NSManagedObject>)) }
    }
    public func fetchCount<T: PersistentModel>(_ d: FetchDescriptor<T>) throws -> Int { try asked { try core.count(for: d._request() as NSFetchRequest<NSManagedObject>) } }
    public func fetchIdentifiers<T: PersistentModel>(_ d: FetchDescriptor<T>) throws -> [PersistentIdentifier] {
        let r: NSFetchRequest<NSManagedObjectID> = d._request()
        r.resultType = .managedObjectIDResultType
        return try asked { try core.fetch(r).map { PersistentIdentifier($0) } }
    }
    public func fetchIdentifiers<T: PersistentModel>(_ d: FetchDescriptor<T>, batchSize: Int) throws -> [PersistentIdentifier] { try fetchIdentifiers(d) }
    public func enumerate<T: PersistentModel>(_ d: FetchDescriptor<T>, batchSize: Int = 5000, allowEscapingMutations: Bool = false, block: (T) throws -> Void) throws {
        for m in try fetch(d) { try block(m) }
    }
    public func model(for id: PersistentIdentifier) -> any PersistentModel {
        guard let k = id._keptKey else { fatalError("There is no model of \(id) in this container") }
        return (core.object(with: k) as! _Object).model
    }
    public func registeredModel<T: PersistentModel>(for id: PersistentIdentifier) -> T? { id._keptKey.flatMap { core.registeredObject(for: $0) as? _Object }.flatMap { $0.model as? T } }

    public static func == (a: ModelContext, b: ModelContext) -> Bool { a === b }
    public var debugDescription: String { "SwiftData.ModelContext" }
}

// MARK: Actors with a context of their own

public protocol ModelExecutor: Executor { var modelContext: ModelContext { get } }
public protocol SerialModelExecutor: ModelExecutor, SerialExecutor {}
public final class DefaultSerialModelExecutor: SerialModelExecutor, @unchecked Sendable {
    public let modelContext: ModelContext
    private let queue: DispatchQueue
    public init(modelContext: ModelContext) { (self.modelContext, queue) = (modelContext, modelContext.isOfMain ? .main : DispatchQueue(label: "SwiftData.ModelContext")) }
    public func enqueue(_ job: consuming ExecutorJob) { let j = UnownedJob(job), e = asUnownedSerialExecutor(); queue.async { j.runSynchronously(on: e) } }
    public func asUnownedSerialExecutor() -> UnownedSerialExecutor { UnownedSerialExecutor(ordinary: self) }
}
public protocol ModelActor: Actor {
    nonisolated var modelContainer: ModelContainer { get }
    nonisolated var modelExecutor: any ModelExecutor { get }
}
extension ModelActor {
    public var modelContext: ModelContext { modelExecutor.modelContext }
    public subscript<T: PersistentModel>(id: PersistentIdentifier, as t: T.Type) -> T? {
        guard let k = id._keptKey, let o = try? modelContext.core.existingObject(with: k) as? _Object else { return nil }
        return o.model as? T
    }
}
