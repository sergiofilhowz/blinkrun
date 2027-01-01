// What SwiftUI has for Core Data: a view that shows what a store has, and the context that is in a view's environment

import CoreData
import SwiftUI

private final class NoContext: @unchecked Sendable { let context = NSManagedObjectContext(concurrencyType: .mainQueueConcurrencyType); static let one = NoContext() }
private struct ContextKey: EnvironmentKey { static var defaultValue: NSManagedObjectContext { NoContext.one.context } }
extension EnvironmentValues { public var managedObjectContext: NSManagedObjectContext { get { self[ContextKey.self] } set { self[ContextKey.self] = newValue } } }

/// What a view's request keeps while the view is there
final class Fetched<Result: NSFetchRequestResult>: NSObject, NSFetchedResultsControllerDelegate {
    private(set) var objects: [Result] = []
    var request: NSFetchRequest<Result>?, transaction = Transaction(), tell: () -> Void = {}
    private var given: NSFetchRequest<Result>?, controller: NSFetchedResultsController<Result>?
    private weak var context: NSManagedObjectContext?

    /// A view that is made again with another request fetches again; one that says the same leaves what was changed since.
    func look(_ r: NSFetchRequest<Result>, _ c: NSManagedObjectContext) {
        let isNew = given.map { $0 !== r && !same($0, r) } ?? true
        given = r
        if isNew { request = (r.copy() as! NSFetchRequest<Result>) } else if c === context { return }
        fetch(c)
    }
    private func same(_ a: NSFetchRequest<Result>, _ b: NSFetchRequest<Result>) -> Bool {
        a.entityName == b.entityName && a.predicate == b.predicate && a.sortDescriptors == b.sortDescriptors && a.fetchLimit == b.fetchLimit && a.fetchOffset == b.fetchOffset && a.fetchBatchSize == b.fetchBatchSize && a.includesSubentities == b.includesSubentities
    }
    func fetch(_ c: NSManagedObjectContext) {
        context = c
        guard let request, let model = c.persistentStoreCoordinator?.managedObjectModel else {
            print("CoreData: error: Context in environment is not connected to a persistent store coordinator: \(c)")
            return
        }
        if request.entityName == nil, let t = Result.self as? NSManagedObject.Type { request.entity = model._entity(of: t) }
        if request.sortDescriptors == nil { request.sortDescriptors = [] }
        let made = NSFetchedResultsController(_any: request.copy() as! NSFetchRequest<Result>, c, nil, nil)
        made.delegate = self
        controller = made
        do { try made.performFetch() } catch { print("CoreData: error: \(error)") }
        objects = made.fetchedObjects ?? []
    }
    func change(_ f: (NSFetchRequest<Result>) -> Void) {
        guard let request else { return }
        f(request)
        if let context { fetch(context) }
        tell()
    }
    func controllerDidChangeContent(_ c: NSFetchedResultsController<any NSFetchRequestResult>) {
        objects = controller?.fetchedObjects ?? []
        withTransaction(transaction) { tell() }
    }
}

/// The part that both wrappers have
struct Asked<Result: NSFetchRequestResult>: DynamicProperty {
    @Environment(\.managedObjectContext) var context
    @State var kept = Fetched<Result>()
    @State var turn = 0
    let request: NSFetchRequest<Result>, transaction: Transaction
    init(_ r: NSFetchRequest<Result>, _ t: Transaction) { (request, transaction) = (r, t) }
    init(_ r: NSFetchRequest<Result>, _ a: Animation?) { self.init(r, Transaction(animation: a)) }
    mutating func update() {
        kept.transaction = transaction
        let turn = _turn
        kept.tell = { turn.wrappedValue += 1 }
        kept.look(request, context)
    }
    var now: Fetched<Result> { _ = turn; return kept }
}
private func asking<R: NSFetchRequestResult>(_ e: NSEntityDescription?, _ sorts: [NSSortDescriptor], _ p: NSPredicate?) -> NSFetchRequest<R> {
    let r = NSFetchRequest<R>()
    if let e { r.entity = e }
    (r.sortDescriptors, r.predicate) = (sorts, p)
    return r
}

@MainActor @preconcurrency @propertyWrapper public struct FetchRequest<Result: NSFetchRequestResult>: DynamicProperty {
    private var asked: Asked<Result>
    public struct Configuration {
        public var nsSortDescriptors: [NSSortDescriptor], nsPredicate: NSPredicate?
    }
    public init(fetchRequest: NSFetchRequest<Result>, animation: Animation? = nil) { asked = Asked(fetchRequest, animation) }
    public init(fetchRequest: NSFetchRequest<Result>, transaction: Transaction) { asked = Asked(fetchRequest, transaction) }
    public init(entity: NSEntityDescription, sortDescriptors: [NSSortDescriptor], predicate: NSPredicate? = nil, animation: Animation? = nil) { asked = Asked(asking(entity, sortDescriptors, predicate), animation) }
    public var wrappedValue: FetchedResults<Result> { let k = asked.now; return FetchedResults(all: k.objects, kept: k) }
    public var projectedValue: Binding<Configuration> {
        let k = asked.now
        return Binding(get: { Configuration(nsSortDescriptors: k.request?.sortDescriptors ?? [], nsPredicate: k.request?.predicate) }, set: { new in k.change { ($0.sortDescriptors, $0.predicate) = (new.nsSortDescriptors, new.nsPredicate) } })
    }
    public mutating func update() {}
}
extension FetchRequest where Result: NSManagedObject {
    public init(sortDescriptors: [NSSortDescriptor], predicate: NSPredicate? = nil, animation: Animation? = nil) { asked = Asked(asking(nil, sortDescriptors, predicate), animation) }
    @_disfavoredOverload public init(sortDescriptors: [SortDescriptor<Result>], predicate: NSPredicate? = nil, animation: Animation? = nil) { asked = Asked(asking(nil, sortDescriptors.map { NSSortDescriptor($0) }, predicate), animation) }
}
extension FetchRequest.Configuration where Result: NSManagedObject {
    public var sortDescriptors: [SortDescriptor<Result>] { get { nsSortDescriptors.compactMap { SortDescriptor($0, comparing: Result.self) } } set { nsSortDescriptors = newValue.map { NSSortDescriptor($0) } } }
}

public struct FetchedResults<Result: NSFetchRequestResult>: RandomAccessCollection {
    let all: [Result], kept: Fetched<Result>
    public var startIndex: Int { 0 }
    public var endIndex: Int { all.count }
    public subscript(i: Int) -> Result { all[i] }
    public var nsPredicate: NSPredicate? { get { kept.request?.predicate } nonmutating set { kept.change { $0.predicate = newValue } } }
    public var nsSortDescriptors: [NSSortDescriptor] { get { kept.request?.sortDescriptors ?? [] } nonmutating set { kept.change { $0.sortDescriptors = newValue } } }
}
extension FetchedResults where Result: NSManagedObject {
    public var sortDescriptors: [SortDescriptor<Result>] { get { nsSortDescriptors.compactMap { SortDescriptor($0, comparing: Result.self) } } nonmutating set { nsSortDescriptors = newValue.map { NSSortDescriptor($0) } } }
}

@MainActor @preconcurrency @propertyWrapper public struct SectionedFetchRequest<SectionIdentifier: Hashable, Result: NSFetchRequestResult>: DynamicProperty {
    private var asked: Asked<Result>
    @State private var path: KeyPath<Result, SectionIdentifier>? = nil
    private let first: KeyPath<Result, SectionIdentifier>
    public struct Configuration {
        public var sectionIdentifier: KeyPath<Result, SectionIdentifier>, nsSortDescriptors: [NSSortDescriptor], nsPredicate: NSPredicate?
    }
    public init(fetchRequest: NSFetchRequest<Result>, sectionIdentifier: KeyPath<Result, SectionIdentifier>, animation: Animation? = nil) { (asked, first) = (Asked(fetchRequest, animation), sectionIdentifier) }
    public init(fetchRequest: NSFetchRequest<Result>, sectionIdentifier: KeyPath<Result, SectionIdentifier>, transaction: Transaction) { (asked, first) = (Asked(fetchRequest, transaction), sectionIdentifier) }
    public init(entity: NSEntityDescription, sectionIdentifier: KeyPath<Result, SectionIdentifier>, sortDescriptors: [NSSortDescriptor], predicate: NSPredicate? = nil, animation: Animation? = nil) { (asked, first) = (Asked(asking(entity, sortDescriptors, predicate), animation), sectionIdentifier) }
    public var wrappedValue: SectionedFetchResults<SectionIdentifier, Result> { let k = asked.now; return SectionedFetchResults(k, path ?? first, _path) }
    public var projectedValue: Binding<Configuration> {
        let k = asked.now, path = _path, first = first
        return Binding(get: { Configuration(sectionIdentifier: path.wrappedValue ?? first, nsSortDescriptors: k.request?.sortDescriptors ?? [], nsPredicate: k.request?.predicate) }, set: { new in
            path.wrappedValue = new.sectionIdentifier
            k.change { ($0.sortDescriptors, $0.predicate) = (new.nsSortDescriptors, new.nsPredicate) }
        })
    }
    public mutating func update() {}
}
extension SectionedFetchRequest where Result: NSManagedObject {
    public init(sectionIdentifier: KeyPath<Result, SectionIdentifier>, sortDescriptors: [NSSortDescriptor], predicate: NSPredicate? = nil, animation: Animation? = nil) { (asked, first) = (Asked(asking(nil, sortDescriptors, predicate), animation), sectionIdentifier) }
    @_disfavoredOverload public init(sectionIdentifier: KeyPath<Result, SectionIdentifier>, sortDescriptors: [SortDescriptor<Result>], predicate: NSPredicate? = nil, animation: Animation? = nil) { (asked, first) = (Asked(asking(nil, sortDescriptors.map { NSSortDescriptor($0) }, predicate), animation), sectionIdentifier) }
}
extension SectionedFetchRequest.Configuration where Result: NSManagedObject {
    public var sortDescriptors: [SortDescriptor<Result>] { get { nsSortDescriptors.compactMap { SortDescriptor($0, comparing: Result.self) } } set { nsSortDescriptors = newValue.map { NSSortDescriptor($0) } } }
}

/// Neighbours with the same value are a section, so the first of the sort descriptors is by it.
public struct SectionedFetchResults<SectionIdentifier: Hashable, Result: NSFetchRequestResult>: RandomAccessCollection {
    public struct Section: Identifiable, RandomAccessCollection {
        public let id: SectionIdentifier
        let all: ArraySlice<Result>
        public var startIndex: Int { 0 }
        public var endIndex: Int { all.count }
        public subscript(i: Int) -> Result { all[all.startIndex + i] }
    }
    let all: [Section], kept: Fetched<Result>, path: KeyPath<Result, SectionIdentifier>, place: State<KeyPath<Result, SectionIdentifier>?>
    init(_ k: Fetched<Result>, _ p: KeyPath<Result, SectionIdentifier>, _ s: State<KeyPath<Result, SectionIdentifier>?>) {
        var all: [Section] = [], from = 0
        let objects = k.objects
        var id = objects.first?[keyPath: p]
        for i in objects.indices {
            let next = i + 1 < objects.count ? objects[i + 1][keyPath: p] : nil
            if next == nil || next != id { all.append(Section(id: id!, all: objects[from...i])); (from, id) = (i + 1, next) }
        }
        (self.all, kept, path, place) = (all, k, p, s)
    }
    public var startIndex: Int { 0 }
    public var endIndex: Int { all.count }
    public subscript(i: Int) -> Section { all[i] }
    public var sectionIdentifier: KeyPath<Result, SectionIdentifier> { get { path } nonmutating set { place.wrappedValue = newValue } }
    public var nsPredicate: NSPredicate? { get { kept.request?.predicate } nonmutating set { kept.change { $0.predicate = newValue } } }
    public var nsSortDescriptors: [NSSortDescriptor] { get { kept.request?.sortDescriptors ?? [] } nonmutating set { kept.change { $0.sortDescriptors = newValue } } }
}
extension SectionedFetchResults where Result: NSManagedObject {
    public var sortDescriptors: [SortDescriptor<Result>] { get { nsSortDescriptors.compactMap { SortDescriptor($0, comparing: Result.self) } } nonmutating set { nsSortDescriptors = newValue.map { NSSortDescriptor($0) } } }
}
