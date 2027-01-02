// What SwiftUI has for SwiftData: `@Query`, which shows what a container has as it changes, and the container of a view and all below it

import CoreData
import SwiftData
@_spi(Modules) import SwiftUI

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

@MainActor @preconcurrency @propertyWrapper public struct Query<Element: PersistentModel, Result>: DynamicProperty {
    @Environment(\.modelContext) private var context
    /// What it has while its view is there
    @State private var kept = Kept()
    private final class Kept { let found = _Results<Element>(); var sections: (round: Int, all: SectionedResults<Element, String>)? }
    @State private var turn = 0
    private let descriptor: FetchDescriptor<Element>, transaction: Transaction, section: _Sectioning<Element>?
    public init() where Result == [Element] { self.init(FetchDescriptor(), nil as Transaction?) }
    fileprivate init(_ d: FetchDescriptor<Element>, _ t: Transaction?) { (descriptor, transaction, section) = (d, t ?? Transaction(), nil) }
    fileprivate init(_ d: FetchDescriptor<Element>, _ t: Transaction?, _ s: _Sectioning<Element>) { (descriptor, transaction, section) = (s.sorts(d), t ?? Transaction(), s) }
    public var modelContext: ModelContext { context }
    public var fetchError: (any Error)? { _ = turn; return kept.found.error }
    public var wrappedValue: Result { _ = turn; return section == nil ? kept.found.models as! Result : sections as! Result }
    public var sections: SectionedResults<Element, String> {
        _ = turn
        if let s = kept.sections, s.round == kept.found.round { return s.all }
        let s = SectionedResults(_models: section == nil ? [] : kept.found.models) { section!.title($0) }
        kept.sections = (kept.found.round, s)
        return s
    }
    public mutating func update() {
        let turn = _turn, t = transaction
        kept.found.tell = { withTransaction(t) { turn.wrappedValue += 1 } }
        kept.found.look(descriptor, context)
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
extension Query where Result == SectionedResults<Element, String> {
    public init(_ d: FetchDescriptor<Element>, animation: Animation, sectionBy k: KeyPath<Element, String>) { self.init(d, Transaction(animation: animation), _Sectioning(k)) }
    public init(filter: Predicate<Element>? = nil, sort: [SortDescriptor<Element>] = [], animation: Animation, sectionBy k: KeyPath<Element, String>) { self.init(FetchDescriptor(predicate: filter, sortBy: sort), Transaction(animation: animation), _Sectioning(k)) }
    public init<Value: Comparable>(filter: Predicate<Element>? = nil, sort: KeyPath<Element, Value>, order: SortOrder = .forward, animation: Animation, sectionBy k: KeyPath<Element, String>) { self.init(FetchDescriptor(predicate: filter, sortBy: [SortDescriptor(sort, order: order)]), Transaction(animation: animation), _Sectioning(k)) }
    public init<Value: Comparable>(filter: Predicate<Element>? = nil, sort: KeyPath<Element, Value?>, order: SortOrder = .forward, animation: Animation, sectionBy k: KeyPath<Element, String>) { self.init(FetchDescriptor(predicate: filter, sortBy: [SortDescriptor(sort, order: order)]), Transaction(animation: animation), _Sectioning(k)) }
    public init(_ d: FetchDescriptor<Element>, transaction: Transaction? = nil, sectionBy k: KeyPath<Element, String>) { self.init(d, transaction, _Sectioning(k)) }
    public init(filter: Predicate<Element>? = nil, sort: [SortDescriptor<Element>] = [], transaction: Transaction? = nil, sectionBy k: KeyPath<Element, String>) { self.init(FetchDescriptor(predicate: filter, sortBy: sort), transaction, _Sectioning(k)) }
    public init<Value: Comparable>(filter: Predicate<Element>? = nil, sort: KeyPath<Element, Value>, order: SortOrder = .forward, transaction: Transaction? = nil, sectionBy k: KeyPath<Element, String>) { self.init(FetchDescriptor(predicate: filter, sortBy: [SortDescriptor(sort, order: order)]), transaction, _Sectioning(k)) }
    public init<Value: Comparable>(filter: Predicate<Element>? = nil, sort: KeyPath<Element, Value?>, order: SortOrder = .forward, transaction: Transaction? = nil, sectionBy k: KeyPath<Element, String>) { self.init(FetchDescriptor(predicate: filter, sortBy: [SortDescriptor(sort, order: order)]), transaction, _Sectioning(k)) }
    public init(_ d: FetchDescriptor<Element>, animation: Animation, sectionBy k: KeyPath<Element, String?>) { self.init(d, Transaction(animation: animation), _Sectioning(k)) }
    public init(filter: Predicate<Element>? = nil, sort: [SortDescriptor<Element>] = [], animation: Animation, sectionBy k: KeyPath<Element, String?>) { self.init(FetchDescriptor(predicate: filter, sortBy: sort), Transaction(animation: animation), _Sectioning(k)) }
    public init<Value: Comparable>(filter: Predicate<Element>? = nil, sort: KeyPath<Element, Value>, order: SortOrder = .forward, animation: Animation, sectionBy k: KeyPath<Element, String?>) { self.init(FetchDescriptor(predicate: filter, sortBy: [SortDescriptor(sort, order: order)]), Transaction(animation: animation), _Sectioning(k)) }
    public init<Value: Comparable>(filter: Predicate<Element>? = nil, sort: KeyPath<Element, Value?>, order: SortOrder = .forward, animation: Animation, sectionBy k: KeyPath<Element, String?>) { self.init(FetchDescriptor(predicate: filter, sortBy: [SortDescriptor(sort, order: order)]), Transaction(animation: animation), _Sectioning(k)) }
    public init(_ d: FetchDescriptor<Element>, transaction: Transaction? = nil, sectionBy k: KeyPath<Element, String?>) { self.init(d, transaction, _Sectioning(k)) }
    public init(filter: Predicate<Element>? = nil, sort: [SortDescriptor<Element>] = [], transaction: Transaction? = nil, sectionBy k: KeyPath<Element, String?>) { self.init(FetchDescriptor(predicate: filter, sortBy: sort), transaction, _Sectioning(k)) }
    public init<Value: Comparable>(filter: Predicate<Element>? = nil, sort: KeyPath<Element, Value>, order: SortOrder = .forward, transaction: Transaction? = nil, sectionBy k: KeyPath<Element, String?>) { self.init(FetchDescriptor(predicate: filter, sortBy: [SortDescriptor(sort, order: order)]), transaction, _Sectioning(k)) }
    public init<Value: Comparable>(filter: Predicate<Element>? = nil, sort: KeyPath<Element, Value?>, order: SortOrder = .forward, transaction: Transaction? = nil, sectionBy k: KeyPath<Element, String?>) { self.init(FetchDescriptor(predicate: filter, sortBy: [SortDescriptor(sort, order: order)]), transaction, _Sectioning(k)) }
}

/// Which model it was, for the next launch: as the JSON that an identifier is written as
extension AppStorage {
    private static func kept(_ key: String, _ u: UserDefaults) -> PersistentIdentifier? { u.data(forKey: key).flatMap { try? JSONDecoder().decode(PersistentIdentifier.self, from: $0) } }
    public init(wrappedValue: Value, _ key: String, store: UserDefaults? = nil) where Value == PersistentIdentifier { self.init(store, { Self.kept(key, $0) ?? wrappedValue }, { $0.set(try? JSONEncoder().encode($1), forKey: key) }) }
    public init(_ key: String, store: UserDefaults? = nil) where Value == PersistentIdentifier? { self.init(store, { Self.kept(key, $0) }, { u, i in u.set(i.flatMap { try? JSONEncoder().encode($0) }, forKey: key) }) }
}
