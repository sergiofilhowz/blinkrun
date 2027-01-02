import CoreData

// Who wants to know what a container has as it changes: a list of models, also in sections, and what others have done.

/// A list of models that is fetched again whenever something of it may have changed
public final class _Results<Element: PersistentModel> {
    /// `round` tells one list from the next.
    public private(set) var models: [Element] = [], error: (any Error)?, round = 0
    /// Called when it is another list
    public var tell: () -> Void = {}
    /// How to get to where the context is used, for what is heard from elsewhere
    public var goes: (@escaping () -> Void) -> Void = { f in DispatchQueue.main.async(execute: f) }
    private(set) var objects: [NSManagedObject] = [], asked: FetchDescriptor<Element>?
    private var listeners: [any NSObjectProtocol] = []
    private weak var context: ModelContext?
    public init() {}
    deinit { for l in listeners { NotificationCenter.default.removeObserver(l) } }

    public func look(_ d: FetchDescriptor<Element>, _ c: ModelContext) {
        if c === context, let asked, asked._isSame(d) { return }
        asked = d
        if c !== context {
            context = c
            for l in listeners { NotificationCenter.default.removeObserver(l) }
            listeners = [
                NotificationCenter.default.addObserver(forName: .NSManagedObjectContextObjectsDidChange, object: c._core, queue: nil) { [weak self] n in self?.changed(n) },
                // What another context saves is asked for; the models that are here become what they are there.
                NotificationCenter.default.addObserver(forName: .NSManagedObjectContextDidSave, object: nil, queue: nil) { [weak self, weak core = c._core] n in
                    guard let self, let from = n.object as? NSManagedObjectContext, let core, from !== core, from.persistentStoreCoordinator === core.persistentStoreCoordinator else { return }
                    goes { [weak self] in if let self, self.fetch() { self.tell() } }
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
            (objects, models, round) = (now, context._models(now), round + 1)
        } catch {
            self.error = (error as? _Unsupported).map(SwiftDataError._refusing) ?? error
            (objects, models, round) = ([], [], round + 1)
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

/// Models that have the same title
public struct ResultsSection<Element: PersistentModel, SectionTitle: Hashable>: RandomAccessCollection, Identifiable, Equatable {
    public let title: SectionTitle
    let all: ArraySlice<Element>
    public var id: SectionTitle { title }
    public var startIndex: Int { 0 }
    public var endIndex: Int { all.count }
    public subscript(i: Int) -> Element { all[all.startIndex + i] }
    public static func == (a: Self, b: Self) -> Bool { a.title == b.title && a.all.elementsEqual(b.all, by: ===) }
}
/// The sections in the order in which their first models come
public struct SectionedResults<Element: PersistentModel, SectionTitle: Hashable>: RandomAccessCollection, Equatable {
    private var all: [ResultsSection<Element, SectionTitle>] = [], places: [SectionTitle: Int] = [:]
    public init(_models m: [Element], by title: (Element) -> SectionTitle) {
        var from = 0, last: SectionTitle?
        for i in 0...m.count {
            let t = i < m.count ? title(m[i]) : nil
            if i > from, let l = last, t != l { places[l] = all.count; all.append(ResultsSection(title: l, all: m[from..<i])); from = i }
            last = t
        }
    }
    public var startIndex: Int { 0 }
    public var endIndex: Int { all.count }
    public subscript(i: Int) -> ResultsSection<Element, SectionTitle> { all[i] }
    public var sectionTitles: [SectionTitle] { all.map(\.title) }
    public func contains(sectionTitle t: SectionTitle) -> Bool { places[t] != nil }
    public func index(ofSectionTitled t: SectionTitle) -> Int? { places[t] }
    public subscript(sectionTitle t: SectionTitle) -> ResultsSection<Element, SectionTitle>? { places[t].map { all[$0] } }
    public static func == (a: Self, b: Self) -> Bool { a.all == b.all }
}
/// By what a list is parted. Models of a section have to come one after the other, so that it is sorted by this first.
public struct _Sectioning<Element: PersistentModel> {
    let path: PartialKeyPath<Element>, first: SortDescriptor<Element>
    public let title: (Element) -> String
    public init(_ k: KeyPath<Element, String>) { (path, first, title) = (k, SortDescriptor(k), { $0[keyPath: k] }) }
    /// Who has none is in a section without a name.
    public init(_ k: KeyPath<Element, String?>) { (path, first, title) = (k, SortDescriptor(k), { $0[keyPath: k] ?? "" }) }
    public func sorts(_ d: FetchDescriptor<Element>) -> FetchDescriptor<Element> { var d = d; if d.sortBy.first?.keyPath != path { d.sortBy.insert(first, at: 0) }; return d }
}

/// A list for who isn't a view
@Observable public final class ResultsObserver<Element: PersistentModel, SectionTitle: Hashable> {
    public internal(set) var results = FetchResultsCollection<Element>(all: [])
    public internal(set) var sections: SectionedResults<Element, SectionTitle>?
    public let modelContext: ModelContext
    public private(set) var fetchDescriptor: FetchDescriptor<Element>
    private let found = _Results<Element>(), section: _Sectioning<Element>?
    public var sectionBy: PartialKeyPath<Element>? { section?.path }
    public var filterBy: Predicate<Element>? { get { fetchDescriptor.predicate } set { fetchDescriptor.predicate = newValue; try? look() } }
    public var sortBy: [SortDescriptor<Element>] { get { fetchDescriptor.sortBy } set { fetchDescriptor.sortBy = newValue; try? look() } }

    fileprivate init(_ d: FetchDescriptor<Element>, _ s: _Sectioning<Element>?, _ c: ModelContext, _ who: (any Actor)?) throws {
        (fetchDescriptor, section, modelContext) = (d, s, c)
        if let who, who !== MainActor.shared { found.goes = { f in nonisolated(unsafe) let f = f; Task { [weak who] in if let who { await Self.on(who, f) } } } }
        found.tell = { [weak self] in self?.show() }
        try look()
    }
    private static func on(_ who: isolated any Actor, _ f: () -> Void) { f() }
    /// Two that are alike in all that it is sorted by come in the order of their identifiers.
    private func look() throws {
        if let section { fetchDescriptor = section.sorts(fetchDescriptor) }
        if !fetchDescriptor.sortBy.contains(where: { $0.keyPath == \Element.persistentModelID }) { fetchDescriptor.sortBy.append(SortDescriptor(\Element.persistentModelID)) }
        found.look(fetchDescriptor, modelContext)
        show()
        if let e = found.error { throw e }
    }
    private func show() {
        results = FetchResultsCollection(all: found.objects)
        if let section { sections = SectionedResults(_models: found.models) { section.title($0) as! SectionTitle } }
    }
    public func element(at i: IndexPath) -> Element? { guard let s = sections, i.count == 2, s.indices.contains(i[0]), s[i[0]].indices.contains(i[1]) else { return nil }; return s[i[0]][i[1]] }
    public func indexPath(for m: Element) -> IndexPath? {
        guard let s = sections, let section, let at = s.index(ofSectionTitled: section.title(m) as! SectionTitle), let i = s[at].firstIndex(where: { $0 === m }) else { return nil }
        return IndexPath(indexes: [at, i])
    }
}
extension ResultsObserver: CustomDebugStringConvertible { public var debugDescription: String { "ResultsObserver<\(Element.self), \(SectionTitle.self)>(\(results.count) results)" } }
extension ResultsObserver where SectionTitle == Never {
    public convenience init(fetchDescriptor d: FetchDescriptor<Element> = FetchDescriptor<Element>(), modelContext c: ModelContext, isolation: isolated (any Actor)? = #isolation) throws { try self.init(d, nil, c, isolation) }
    public convenience init(fetchDescriptor d: FetchDescriptor<Element> = FetchDescriptor<Element>(), modelContainer c: ModelContainer, isolation: isolated (any Actor)? = #isolation) throws { try self.init(d, nil, ModelContext(c), isolation) }
    public convenience init(filterBy p: Predicate<Element>? = nil, sortBy s: [SortDescriptor<Element>]? = nil, modelContext c: ModelContext, isolation: isolated (any Actor)? = #isolation) throws { try self.init(FetchDescriptor(predicate: p, sortBy: s ?? []), nil, c, isolation) }
    public convenience init(filterBy p: Predicate<Element>? = nil, sortBy s: [SortDescriptor<Element>]? = nil, modelContainer c: ModelContainer, isolation: isolated (any Actor)? = #isolation) throws { try self.init(FetchDescriptor(predicate: p, sortBy: s ?? []), nil, ModelContext(c), isolation) }
}
extension ResultsObserver where SectionTitle == String {
    public convenience init(fetchDescriptor d: FetchDescriptor<Element> = FetchDescriptor<Element>(), sectionBy k: KeyPath<Element, String>, modelContext c: ModelContext, isolation: isolated (any Actor)? = #isolation) throws { try self.init(d, _Sectioning(k), c, isolation) }
    public convenience init(filterBy p: Predicate<Element>? = nil, sortBy s: [SortDescriptor<Element>]? = nil, sectionBy k: KeyPath<Element, String>, modelContext c: ModelContext, isolation: isolated (any Actor)? = #isolation) throws { try self.init(FetchDescriptor(predicate: p, sortBy: s ?? []), _Sectioning(k), c, isolation) }
    public convenience init(fetchDescriptor d: FetchDescriptor<Element> = FetchDescriptor<Element>(), sectionBy k: KeyPath<Element, String>, modelContainer c: ModelContainer, isolation: isolated (any Actor)? = #isolation) throws { try self.init(d, _Sectioning(k), ModelContext(c), isolation) }
    public convenience init(filterBy p: Predicate<Element>? = nil, sortBy s: [SortDescriptor<Element>]? = nil, sectionBy k: KeyPath<Element, String>, modelContainer c: ModelContainer, isolation: isolated (any Actor)? = #isolation) throws { try self.init(FetchDescriptor(predicate: p, sortBy: s ?? []), _Sectioning(k), ModelContext(c), isolation) }
    public convenience init(fetchDescriptor d: FetchDescriptor<Element> = FetchDescriptor<Element>(), sectionBy k: KeyPath<Element, String?>, modelContext c: ModelContext, isolation: isolated (any Actor)? = #isolation) throws { try self.init(d, _Sectioning(k), c, isolation) }
    public convenience init(filterBy p: Predicate<Element>? = nil, sortBy s: [SortDescriptor<Element>]? = nil, sectionBy k: KeyPath<Element, String?>, modelContext c: ModelContext, isolation: isolated (any Actor)? = #isolation) throws { try self.init(FetchDescriptor(predicate: p, sortBy: s ?? []), _Sectioning(k), c, isolation) }
    public convenience init(fetchDescriptor d: FetchDescriptor<Element> = FetchDescriptor<Element>(), sectionBy k: KeyPath<Element, String?>, modelContainer c: ModelContainer, isolation: isolated (any Actor)? = #isolation) throws { try self.init(d, _Sectioning(k), ModelContext(c), isolation) }
    public convenience init(filterBy p: Predicate<Element>? = nil, sortBy s: [SortDescriptor<Element>]? = nil, sectionBy k: KeyPath<Element, String?>, modelContainer c: ModelContainer, isolation: isolated (any Actor)? = #isolation) throws { try self.init(FetchDescriptor(predicate: p, sortBy: s ?? []), _Sectioning(k), ModelContext(c), isolation) }
}

/// Counts what was saved of some models or by some authors, from now on or from where somebody has stopped.
@Observable public final class HistoryObserver {
    public private(set) var eventCounter = 0
    public let modelContainer: ModelContainer, observedModels: [any PersistentModel.Type], authors: Set<String>
    @ObservationIgnored private var seen: [String: Int64]
    @ObservationIgnored private var listener: (any NSObjectProtocol)?
    public convenience init(historyTokens t: [String: any HistoryToken]? = nil, observedModels m: [any PersistentModel.Type] = [], authors a: Set<String> = [], modelContainer c: ModelContainer, isolation: isolated (any Actor)? = #isolation) throws { self.init(t, m, a, c, isolation) }
    private init(_ t: [String: any HistoryToken]?, _ m: [any PersistentModel.Type], _ a: Set<String>, _ c: ModelContainer, _ who: (any Actor)?) {
        (modelContainer, observedModels, authors) = (c, m, a)
        seen = t?.values.reduce(into: [:]) { all, one in all.merge((one as? DefaultHistoryToken)?.tokenValue ?? [:]) { $1 } } ?? (c.coordinator.currentPersistentHistoryToken(fromStores: nil)?._numbers ?? [:]).mapValues { Int64($0) }
        listener = NotificationCenter.default.addObserver(forName: .NSPersistentStoreRemoteChange, object: c.coordinator, queue: nil) { [weak self, weak who] _ in
            if let who, who !== MainActor.shared { Task { [weak self] in await Self.on(who) { self?.look() } } } else { DispatchQueue.main.async { self?.look() } }
        }
        if t != nil { look() }
    }
    private static func on(_ who: isolated any Actor, _ f: () -> Void) { f() }
    deinit { if let listener { NotificationCenter.default.removeObserver(listener) } }
    private func look() {
        guard let all = try? ModelContext(modelContainer).fetchHistory(HistoryDescriptor<DefaultHistoryTransaction>()) else { return }
        let names = Set(observedModels.map { Schema.entityName(for: $0) })
        var isOne = false
        for t in all { for (s, n) in t.token.tokenValue ?? [:] where n > seen[s] ?? 0 {
            seen[s] = n
            if (authors.isEmpty || t.author.map(authors.contains) ?? false) && (names.isEmpty || t.changes.contains { names.contains($0.changedPersistentIdentifier.entityName) }) { isOne = true }
        } }
        if isOne { eventCounter += 1 }
    }
}
