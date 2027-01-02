// What SwiftUI has for SwiftData: `@Query`, which shows what a container has as it changes, and the container of a view and all below it

import CoreData
import SwiftData
import SwiftUI

private final class NoContext: @unchecked Sendable { @MainActor static let one = try! ModelContainer(for: Schema([]), configurations: ModelConfiguration(isStoredInMemoryOnly: true)) }
private struct ContextKey: EnvironmentKey { static var defaultValue: ModelContext? { nil } }
/// Who keeps the container of that context
private struct ContainerKey: EnvironmentKey { static var defaultValue: ModelContainer? { nil } }
extension EnvironmentValues { public var modelContext: ModelContext { get { self[ContextKey.self] ?? MainActor.assumeIsolated { NoContext.one.mainContext } } set { self[ContextKey.self] = newValue } } }

/// A container is made once for a view, and lives as long as the view.
private struct Contained: ViewModifier {
    final class Kept { var container: ModelContainer?, isTold = false }
    let types: [any PersistentModel.Type], inMemory: Bool, autosaves: Bool, undoes: Bool, onSetup: (Result<ModelContainer, any Error>) -> Void
    @State private var kept = Kept()
    @Environment(\.undoManager) private var undoManager
    func body(content: Content) -> some View {
        let c = container()
        if undoes, c?.mainContext.undoManager == nil { c?.mainContext.undoManager = undoManager ?? UndoManager() }
        return content.transformEnvironment(\.self) { if let c { $0.modelContext = c.mainContext; $0[ContainerKey.self] = c } }
    }
    private func container() -> ModelContainer? {
        if kept.isTold { return kept.container }
        kept.isTold = true
        let made = Result { try ModelContainer(for: Schema(types), configurations: ModelConfiguration(isStoredInMemoryOnly: inMemory)) }
        if case .success(let c) = made { kept.container = c; c.mainContext.autosaveEnabled = autosaves }
        onSetup(made)
        if case .failure(let e) = made { print("SwiftData: a container couldn't be made: \(e)") }
        return kept.container
    }
}
extension View {
    public func modelContainer(_ c: ModelContainer) -> some View { transformEnvironment(\.self) { $0.modelContext = c.mainContext; $0[ContainerKey.self] = c } }
    public func modelContext(_ c: ModelContext) -> some View { environment(\.modelContext, c) }
    public func modelContainer(for t: any PersistentModel.Type, inMemory: Bool = false, isAutosaveEnabled: Bool = true, isUndoEnabled: Bool = false, onSetup: @escaping (Result<ModelContainer, any Error>) -> Void = { _ in }) -> some View { modelContainer(for: [t], inMemory: inMemory, isAutosaveEnabled: isAutosaveEnabled, isUndoEnabled: isUndoEnabled, onSetup: onSetup) }
    public func modelContainer(for types: [any PersistentModel.Type], inMemory: Bool = false, isAutosaveEnabled: Bool = true, isUndoEnabled: Bool = false, onSetup: @escaping (Result<ModelContainer, any Error>) -> Void = { _ in }) -> some View { modifier(Contained(types: types, inMemory: inMemory, autosaves: isAutosaveEnabled, undoes: isUndoEnabled, onSetup: onSetup)) }
}
extension Scene {
    public func modelContainer(_ c: ModelContainer) -> some Scene { KeptScene(own: self) { $0.modelContainer(c) } }
    public func modelContext(_ c: ModelContext) -> some Scene { KeptScene(own: self) { $0.modelContext(c) } }
    public func modelContainer(for t: any PersistentModel.Type, inMemory: Bool = false, isAutosaveEnabled: Bool = true, isUndoEnabled: Bool = false, onSetup: @escaping (Result<ModelContainer, any Error>) -> Void = { _ in }) -> some Scene { modelContainer(for: [t], inMemory: inMemory, isAutosaveEnabled: isAutosaveEnabled, isUndoEnabled: isUndoEnabled, onSetup: onSetup) }
    public func modelContainer(for types: [any PersistentModel.Type], inMemory: Bool = false, isAutosaveEnabled: Bool = true, isUndoEnabled: Bool = false, onSetup: @escaping (Result<ModelContainer, any Error>) -> Void = { _ in }) -> some Scene { KeptScene(own: self) { $0.modelContainer(for: types, inMemory: inMemory, isAutosaveEnabled: isAutosaveEnabled, isUndoEnabled: isUndoEnabled, onSetup: onSetup) } }
}

/// What a query keeps while its view is there
private final class Queried<Element: PersistentModel> {
    var models: [Element] = [], error: (any Error)?, tell: () -> Void = {}
    private var objects: [NSManagedObject] = [], asked: FetchDescriptor<Element>?, listeners: [any NSObjectProtocol] = []
    private weak var context: ModelContext?
    deinit { for l in listeners { NotificationCenter.default.removeObserver(l) } }

    func look(_ d: FetchDescriptor<Element>, _ c: ModelContext) {
        if c === context, let asked, asked._isSame(d) { return }
        asked = d
        if c !== context {
            context = c
            for l in listeners { NotificationCenter.default.removeObserver(l) }
            listeners = [
                NotificationCenter.default.addObserver(forName: .NSManagedObjectContextObjectsDidChange, object: c._core, queue: nil) { [weak self] n in self?.changed(n) },
                // What another context saves is asked for; the models that are here become what they are there.
                NotificationCenter.default.addObserver(forName: .NSManagedObjectContextDidSave, object: nil, queue: nil) { [weak self, weak core = c._core] n in
                    guard let from = n.object as? NSManagedObjectContext, let core, from !== core, from.persistentStoreCoordinator === core.persistentStoreCoordinator else { return }
                    DispatchQueue.main.async { if let self, self.fetch() { self.tell() } }
                },
            ]
        }
        _ = fetch()
    }
    /// Whether it is another list now
    private func fetch() -> Bool {
        guard let asked, let context else { return false }
        do {
            let now = try context._core.fetch(asked._request() as NSFetchRequest<NSManagedObject>)
            error = nil
            if now.elementsEqual(objects, by: ===) { return false }
            (objects, models) = (now, context._models(now))
        } catch {
            self.error = error is _Unsupported ? SwiftDataError.unsupportedPredicate : error
            (objects, models) = ([], [])
        }
        return true
    }
    private func changed(_ n: Notification) {
        let kind = Element.self as AnyClass
        let isOurs = [NSInsertedObjectsKey, NSUpdatedObjectsKey, NSDeletedObjectsKey, NSRefreshedObjectsKey, NSInvalidatedObjectsKey].contains { k in (n.userInfo?[k] as? Set<NSManagedObject>)?.contains { $0.entity._isOf(kind) } ?? false }
        // A condition may be about what others have.
        if isOurs || asked?.predicate != nil || n.userInfo?[NSInvalidatedAllObjectsKey] != nil { if fetch() { tell() } }
    }
}

@MainActor @preconcurrency @propertyWrapper public struct Query<Element: PersistentModel, Result>: DynamicProperty {
    @Environment(\.modelContext) private var context
    @State private var kept = Queried<Element>()
    @State private var turn = 0
    private let descriptor: FetchDescriptor<Element>, transaction: Transaction
    public init() where Result == [Element] { self.init(FetchDescriptor(), nil as Transaction?) }
    fileprivate init(_ d: FetchDescriptor<Element>, _ t: Transaction?) { (descriptor, transaction) = (d, t ?? Transaction()) }
    public var modelContext: ModelContext { context }
    public var fetchError: (any Error)? { _ = turn; return kept.error }
    public var wrappedValue: Result { _ = turn; return kept.models as! Result }
    public mutating func update() {
        let turn = _turn, t = transaction
        kept.tell = { withTransaction(t) { turn.wrappedValue += 1 } }
        kept.look(descriptor, context)
    }
}
extension Query where Result == [Element] {
    public init(animation: Animation) { self.init(FetchDescriptor(), Transaction(animation: animation)) }
    public init(transaction: Transaction) { self.init(FetchDescriptor(), transaction as Transaction?) }
    public init(_ d: FetchDescriptor<Element>, animation: Animation) { self.init(d, Transaction(animation: animation) as Transaction?) }
    public init(_ d: FetchDescriptor<Element>, transaction: Transaction? = nil) { self.init(d, transaction) }
    public init(filter: Predicate<Element>? = nil, sort: [SortDescriptor<Element>] = [], animation: Animation) { self.init(FetchDescriptor(predicate: filter, sortBy: sort), Transaction(animation: animation) as Transaction?) }
    public init(filter: Predicate<Element>? = nil, sort: [SortDescriptor<Element>] = [], transaction: Transaction? = nil) { self.init(FetchDescriptor(predicate: filter, sortBy: sort), transaction) }
    public init<Value: Comparable>(filter: Predicate<Element>? = nil, sort: KeyPath<Element, Value>, order: SortOrder = .forward, animation: Animation) { self.init(FetchDescriptor(predicate: filter, sortBy: [SortDescriptor(sort, order: order)]), Transaction(animation: animation) as Transaction?) }
    public init<Value: Comparable>(filter: Predicate<Element>? = nil, sort: KeyPath<Element, Value>, order: SortOrder = .forward, transaction: Transaction? = nil) { self.init(FetchDescriptor(predicate: filter, sortBy: [SortDescriptor(sort, order: order)]), transaction) }
    public init<Value: Comparable>(filter: Predicate<Element>? = nil, sort: KeyPath<Element, Value?>, order: SortOrder = .forward, animation: Animation) { self.init(FetchDescriptor(predicate: filter, sortBy: [SortDescriptor(sort, order: order)]), Transaction(animation: animation) as Transaction?) }
    public init<Value: Comparable>(filter: Predicate<Element>? = nil, sort: KeyPath<Element, Value?>, order: SortOrder = .forward, transaction: Transaction? = nil) { self.init(FetchDescriptor(predicate: filter, sortBy: [SortDescriptor(sort, order: order)]), transaction) }
}
