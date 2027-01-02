import CoreData

public struct FetchDescriptor<T: PersistentModel> {
    public var predicate: Predicate<T>?, sortBy: [SortDescriptor<T>]
    public var fetchLimit: Int?, fetchOffset: Int? = 0, includePendingChanges = true
    public var propertiesToFetch: [PartialKeyPath<T>] = [], relationshipKeyPathsForPrefetching: [PartialKeyPath<T>] = []
    // Nothing but their names is known, which Apple's text has.
    var returnModelsAsFutures = false, triggerObservationChanges = false
    public init(predicate: Predicate<T>? = nil, sortBy: [SortDescriptor<T>] = []) { (self.predicate, self.sortBy) = (predicate, sortBy) }

    /// The same for Core Data
    public func _request<R: NSFetchRequestResult>() -> NSFetchRequest<R> {
        let r = NSFetchRequest<R>(entityName: T._$model.name)
        if let p = predicate { r.predicate = NSPredicate(_says: p._says) { try p.evaluate(($0 as! _Object).of(T.self)) } }
        // Core Data has another name for who somebody is.
        r.sortDescriptors = sortBy.map { k in k.keyPath.map { $0 == \T.persistentModelID || $0 == \T.id } ?? false ? NSSortDescriptor(key: "objectID", ascending: k.order == .forward) : NSSortDescriptor(_named: k) }
        (r.fetchLimit, r.fetchOffset, r.includesPendingChanges) = (fetchLimit ?? 0, fetchOffset ?? 0, includePendingChanges)
        // What others have saved comes with what is fetched, and not by itself.
        r.shouldRefreshRefetchedObjects = true
        r._origin = self
        return r
    }
    /// Whether another asks for the same things
    public func _isSame(_ d: Self) -> Bool {
        func says(_ p: Predicate<T>?) -> [_Asked] { p.map { [$0._says] } ?? [] }
        return says(predicate) == says(d.predicate) && sortBy == d.sortBy && fetchLimit == d.fetchLimit && fetchOffset == d.fetchOffset && includePendingChanges == d.includePendingChanges
    }
}
/// Apple's calls no two alike that have a condition, not even one and itself.
extension FetchDescriptor: Equatable {
    public static func == (a: Self, b: Self) -> Bool { a.predicate == nil && a._isSame(b) && a.propertiesToFetch == b.propertiesToFetch && a.relationshipKeyPathsForPrefetching == b.relationshipKeyPathsForPrefetching }
}

/// What a fetch in batches gives: models come when they are asked for.
public struct FetchResultsCollection<Element>: RandomAccessCollection {
    private let all: [Any], one: (Any) -> Element
    public var startIndex: Int { 0 }
    public var endIndex: Int { all.count }
    public subscript(i: Int) -> Element { one(all[i]) }
}
extension FetchResultsCollection where Element: PersistentModel { init(all: [NSManagedObject]) { self.init(all: all) { ($0 as! _Object).of(Element.self) } } }

/// Where an app works with its models. Nothing that is done here is seen elsewhere until it is saved.
public class ModelContext: Equatable, CustomDebugStringConvertible {
    public static let willSave = Notification.Name("ModelContextWillSave"), didSave = Notification.Name("ModelContextDidSave")
    public enum NotificationKey: String, Sendable { case queryGeneration = "newQueryGeneration", invalidatedAllIdentifiers = "invalidatedAll", insertedIdentifiers = "inserted", updatedIdentifiers = "updated", deletedIdentifiers = "deleted", historyTokens }
    /// A context of one's own keeps its container. The main one is kept by the container, and ends with it even if somebody holds it.
    private let kept: ModelContainer?
    private weak var home: ModelContainer?
    private var hasEnded = false
    public var container: ModelContainer { if let home { return home }; isGone() }
    public let _nsContext: NSManagedObjectContext
    var core: NSManagedObjectContext { if hasEnded { isGone() }; return _nsContext }
    /// Apple's ends without a word, but for `save()`.
    private func isGone() -> Never { fatalError("The ModelContainer of this main context is gone, and the context with it. Keep the container for as long as the context is used: the context doesn't") }
    private var listeners: [any NSObjectProtocol] = [], isPlanned = false
    /// Who works with it from afar goes to where it was made.
    let isOfMain = Thread.isMainThread

    public convenience required init(_ container: ModelContainer) { self.init(container, main: false) }
    init(_ c: ModelContainer, main: Bool) {
        (home, kept) = (c, main ? nil : c)
        _nsContext = NSManagedObjectContext(concurrencyType: main ? .mainQueueConcurrencyType : .confinementConcurrencyType)
        _nsContext.persistentStoreCoordinator = c.coordinator
        _nsContext.mergePolicy = NSMergePolicy.overwrite
        autosaveEnabled = isOfMain
        _nsContext._owner = self
        _nsContext._showsAll = true
        listen()
        for b in c.bridges { b.store.initializeState(for: editingState) }
    }
    deinit {
        for l in listeners { NotificationCenter.default.removeObserver(l) }
        if NSPersistentStore._isOwn { for b in _nsContext.persistentStoreCoordinator?.persistentStores ?? [] { (b as? Bridge)?.store.invalidateState(for: EditingState(id: who, author: nil)) } }
    }
    /// The container goes, and the models lose what they had.
    func end() {
        autosaveEnabled = false
        _nsContext.reset()
        hasEnded = true
    }

    /// The entity of an object that comes in
    func entity(_ o: _Object) -> NSEntityDescription {
        guard let e = container.coordinator.managedObjectModel.entitiesByName[o.entity.name ?? ""], e._modelType == o.entity._modelType else { fatalError("Failed to find any currently loaded container for \(o.entity.name ?? ""))") }
        return e
    }

    // MARK: Changes

    /// Models that were in the store already when they were inserted: they count as new ones until something is saved.
    private var again: [NSManagedObject] = []
    public var hasChanges: Bool { _nsContext.hasChanges || !again.isEmpty }
    func isNew(_ o: NSManagedObject) -> Bool { again.contains(o) }
    public var autosaveEnabled: Bool { didSet { if autosaveEnabled { listen(); plan() } } }
    public var undoManager: UndoManager? { get { core.undoManager } set { core.undoManager = newValue } }
    public var author: String? { get { core.transactionAuthor } set { core.transactionAuthor = newValue } }
    private let who = UUID()
    /// By which a store of an app's own tells one context from another
    public var editingState: EditingState { get { EditingState(id: who, author: author) } set { author = newValue.author } }
    public var insertedModelsArray: [any PersistentModel] { models(core._newObjects + again) }
    public var changedModelsArray: [any PersistentModel] { models(core._changedObjects) }
    public var deletedModelsArray: [any PersistentModel] { core.processPendingChanges(); return models(core._goneObjects) }
    private func models(_ all: [NSManagedObject]) -> [any PersistentModel] { all.map { ($0 as! _Object).model } }

    public func insert<T: PersistentModel>(_ m: T) {
        let o = m._$o
        if let c = o.managedObjectContext, c !== core { fatalError("Illegal attempt to insert a model in to a different model context. Model \(m.persistentModelID) is already bound to \(String(describing: m.modelContext)) but insert was called on \(self)") }
        if o.managedObjectContext == nil {
            guard core._takesBack(o) else { o.enter(self); return }
            _noted("\(type(of: m)): a model that was deleted and saved is inserted again. SwiftData says that it is in the context, and doesn't save it; a new one would be saved.")
        }
        core.insert(o)
        if !o.isInserted, !again.contains(o) { again.append(o) }
    }
    public func delete<T: PersistentModel>(_ m: T) { let o = m._$o; if o.managedObjectContext === core { core.delete(o); core.processPendingChanges() } }
    /// Goes straight to the store: this is no change of the context that waits to be saved, and what the context has of them it keeps.
    public func delete<T: PersistentModel>(model t: T.Type, where p: Predicate<T>? = nil, includeSubclasses: Bool = true) throws {
        let c = NSManagedObjectContext(concurrencyType: .confinementConcurrencyType)
        (c.persistentStoreCoordinator, c.transactionAuthor) = (core.persistentStoreCoordinator, author)
        let r = FetchDescriptor<T>(predicate: p)._request() as NSFetchRequest<NSManagedObject>
        r.includesSubentities = includeSubclasses
        for b in container.bridges { if let s = b.store as? any DataStoreBatching { try s.delete(DataStoreBatchDeleteRequest(editingState: editingState, predicate: p, includeSubclasses: includeSubclasses)); r.affectedStores = (r.affectedStores ?? container.coordinator.persistentStores).filter { $0 !== b } } }
        for o in try asked({ try c.fetch(r) }) { c.delete(o) }
        try c.save()
    }
    public func processPendingChanges() { core.processPendingChanges() }
    public func rollback() { again = []; core.rollback() }
    public func transaction(block: () throws -> Void) throws { try block(); try save() }
    public func save() throws {
        if home == nil { fatalError("ModelContext.save() called after its ModelContainer has been deallocated") }
        NotificationCenter.default.post(name: Self.willSave, object: self)
        guard hasChanges else { return }
        var about: [AnyHashable: Any] = [:]
        func ids(_ all: [NSManagedObject]) -> [PersistentIdentifier] { all.map { PersistentIdentifier($0.objectID) } }
        core.processPendingChanges()
        let new = core._newObjects.filter { !$0.isDeleted } + again, changed = core._changedObjects, gone = ids(core._goneObjects.filter { !$0.isInserted })
        try core.save()
        again = []
        about[NotificationKey.insertedIdentifiers.rawValue] = ids(new)
        about[NotificationKey.updatedIdentifiers.rawValue] = ids(changed)
        about[NotificationKey.deletedIdentifiers.rawValue] = gone
        about[NotificationKey.historyTokens.rawValue] = (core.persistentStoreCoordinator?.currentPersistentHistoryToken(fromStores: nil)?._numbers ?? [:]).reduce(into: [String: any HistoryToken]()) { $0[$1.key] = DefaultHistoryToken(tokenValue: [$1.key: Int64($1.value)]) }
        NotificationCenter.default.post(name: Self.didSave, object: self, userInfo: about)
    }
    private func listen() {
        if !listeners.isEmpty || !isOfMain { return }
        listeners = [NotificationCenter.default.addObserver(forName: .NSManagedObjectContextObjectsDidChange, object: _nsContext, queue: nil) { [weak self] _ in self?.plan() }]
            + ["UIApplicationDidEnterBackgroundNotification", "UIApplicationWillTerminateNotification", "UIApplicationWillResignActiveNotification", "UISceneWillDeactivateNotification", "UISceneDidEnterBackgroundNotification"].map { NotificationCenter.default.addObserver(forName: Notification.Name($0), object: nil, queue: nil) { [weak self] _ in self?.autosave() } }
    }
    /// What was changed is saved 15 seconds later, or when the app or a window of it is left: an app that wants it sooner says `save()`.
    private func plan() {
        if !autosaveEnabled || isPlanned || !hasChanges { return }
        isPlanned = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 15) { [weak self] in
            self?.isPlanned = false
            self?.autosave()
        }
    }
    private func autosave() {
        if autosaveEnabled, hasChanges { do { try save() } catch { print("SwiftData: autosave failed: \(error)") } }
    }

    // MARK: What is there

    public func _models<T: PersistentModel>(_ all: [NSManagedObject]) -> [T] { all.map { unsafeDowncast($0, to: _Object.self).of(T.self) } }
    private func asked<R>(_ f: () throws -> R) throws -> R { do { return try f() } catch let e as _Unsupported { throw SwiftDataError._refusing(e) } }
    public func fetch<T: PersistentModel>(_ d: FetchDescriptor<T>) throws -> [T] { try asked { _models(try core.fetch(d._request() as NSFetchRequest<NSManagedObject>)) } }
    public func fetch<T: PersistentModel>(_ d: FetchDescriptor<T>, batchSize: Int) throws -> FetchResultsCollection<T> {
        if d.includePendingChanges { throw SwiftDataError.includePendingChangesWithBatchSize }
        return try asked { FetchResultsCollection(all: try core.fetch(d._request() as NSFetchRequest<NSManagedObject>)) }
    }
    public func fetchCount<T: PersistentModel>(_ d: FetchDescriptor<T>) throws -> Int { try asked { try core.count(for: d._request() as NSFetchRequest<NSManagedObject>) } }
    public func fetchIdentifiers<T: PersistentModel>(_ d: FetchDescriptor<T>) throws -> [PersistentIdentifier] {
        // Identifiers come from the store, which knows nothing of what waits here.
        if d.includePendingChanges, !d.sortBy.isEmpty { throw SwiftDataError.sortingPendingChangesWithIdentifiers }
        let r: NSFetchRequest<NSManagedObjectID> = d._request()
        r.resultType = .managedObjectIDResultType
        return try asked { try core.fetch(r).map { PersistentIdentifier($0) } }
    }
    public func fetchIdentifiers<T: PersistentModel>(_ d: FetchDescriptor<T>, batchSize: Int) throws -> FetchResultsCollection<PersistentIdentifier> {
        if d.includePendingChanges { throw SwiftDataError.includePendingChangesWithBatchSize }
        return FetchResultsCollection(all: try fetchIdentifiers(d)) { $0 as! PersistentIdentifier }
    }
    /// Goes over what was saved.
    public func enumerate<T: PersistentModel>(_ d: FetchDescriptor<T>, batchSize: Int = 5000, allowEscapingMutations: Bool = false, block: (T) throws -> Void) throws {
        var d = d
        d.includePendingChanges = false
        for m in try fetch(d) { try block(m) }
    }
    public func model(for id: PersistentIdentifier) -> any PersistentModel {
        guard let k = id.key(in: container.coordinator) else { fatalError("There is no model of \(id) in this container") }
        return (core.object(with: k) as! _Object).model
    }
    public func registeredModel<T: PersistentModel>(for id: PersistentIdentifier) -> T? { id.key(in: container.coordinator).flatMap { core.registeredObject(for: $0) as? _Object }.flatMap { $0.model as? T } }

    public static func == (a: ModelContext, b: ModelContext) -> Bool { a === b }
    public var debugDescription: String { "SwiftData.ModelContext" }
}

// MARK: Actors with a context of their own

public protocol ModelExecutor: Executor { var modelContext: ModelContext { get } }
public protocol SerialModelExecutor: ModelExecutor, SerialExecutor {}
public final class DefaultSerialModelExecutor: SerialModelExecutor, @unchecked Sendable {
    public let modelContext: ModelContext
    private let queue: DispatchQueue
    /// What an actor changes is saved when it says so.
    public init(modelContext: ModelContext) { modelContext.autosaveEnabled = false; (self.modelContext, queue) = (modelContext, modelContext.isOfMain ? .main : DispatchQueue(label: "SwiftData.ModelContext")) }
    public func enqueue(_ job: consuming ExecutorJob) { let j = UnownedJob(job), e = asUnownedSerialExecutor(); queue.async { j.runSynchronously(on: e) } }
    public func asUnownedSerialExecutor() -> UnownedSerialExecutor { UnownedSerialExecutor(ordinary: self) }
}
public protocol ModelActor: Actor {
    nonisolated var modelContainer: ModelContainer { get }
    nonisolated var modelExecutor: any ModelExecutor { get }
}
extension ModelActor {
    public var modelContext: ModelContext { modelExecutor.modelContext }
    public nonisolated var unownedExecutor: UnownedSerialExecutor { (modelExecutor as? any SerialModelExecutor)?.asUnownedSerialExecutor() ?? UnownedSerialExecutor() }
    public subscript<T: PersistentModel>(id: PersistentIdentifier, as t: T.Type) -> T? {
        guard let k = id.key(in: modelContainer.coordinator), let o = try? modelContext.core.existingObject(with: k) as? _Object else { return nil }
        return o.model as? T
    }
}
