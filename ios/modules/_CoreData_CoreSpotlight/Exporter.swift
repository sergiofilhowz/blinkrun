// What Core Data has for the search of the phone: everything in a store whose model says so is found there, and follows what is saved.

import CoreData
import CoreSpotlight

open class NSCoreDataCoreSpotlightDelegate: NSObject, @unchecked Sendable {
    public static let indexDidUpdateNotification = Notification.Name("NSCoreDataCoreSpotlightDelegateIndexDidUpdateNotification")
    private let about: NSPersistentStoreDescription, queue = DispatchQueue(label: "NSCoreDataCoreSpotlightDelegate")
    private var root: NSPersistentStoreCoordinator?, done: NSPersistentHistoryToken?, listeners: [any NSObjectProtocol] = []
    open private(set) var isIndexingEnabled = false

    public init(forStoreWith d: NSPersistentStoreDescription, coordinator c: NSPersistentStoreCoordinator) { (about, root) = (d, c) }
    /// The coordinator is the one that opens a store which has this among its options. Then it begins by itself.
    public convenience init(forStoreWith d: NSPersistentStoreDescription, model m: NSManagedObjectModel) {
        self.init(forStoreWith: d, coordinator: NSPersistentStoreCoordinator(managedObjectModel: m))
        root = nil
        listeners = [NotificationCenter.default.addObserver(forName: .NSPersistentStoreCoordinatorStoresDidChange, object: nil, queue: nil) { [weak self] n in
            guard let self, root == nil, let c = n.object as? NSPersistentStoreCoordinator, c.persistentStores.contains(where: { $0.options?[NSCoreDataCoreSpotlightExporter] as AnyObject === self }) else { return }
            root = c
            startSpotlightIndexing()
        }]
    }
    public convenience init(forStoreWithDescription d: NSPersistentStoreDescription, coordinator c: NSPersistentStoreCoordinator) { self.init(forStoreWith: d, coordinator: c) }
    public convenience init(forStoreWithDescription d: NSPersistentStoreDescription, model m: NSManagedObjectModel) { self.init(forStoreWith: d, model: m) }
    deinit { for l in listeners { NotificationCenter.default.removeObserver(l) } }

    private var store: NSPersistentStore? { about.url.flatMap { root?.persistentStore(for: $0) } }
    private var index: CSSearchableIndex { indexName().map { CSSearchableIndex(name: $0) } ?? .default() }
    open func domainIdentifier() -> String { store?.identifier ?? "" }
    open func indexName() -> String? { nil }
    /// The name that the model tells for it, and the texts of all that is to be found. Where Apple's puts numbers and dates isn't told: here they
    /// are under the names that the model has for them.
    open func attributeSet(for o: NSManagedObject) -> CSSearchableItemAttributeSet? {
        let a = CSSearchableItemAttributeSet(contentType: .text)
        var texts: [String] = []
        for (n, p) in o.entity.attributesByName.sorted(by: { $0.key < $1.key }) where p.isIndexedBySpotlight {
            guard let v = o.value(forKey: n) else { continue }
            if let s = v as? String { texts.append(s) }
            if let v = v as? any NSSecureCoding, let k = CSCustomAttributeKey(keyName: n) { a.setValue(v, forCustomKey: k) }
        }
        let said = o.entity.coreSpotlightDisplayNameExpression
        a.displayName = (said.expressionType == .keyPath && said.keyPath.isEmpty ? nil : said.expressionValue(with: o, context: nil) as? String) ?? texts.first
        a.textContent = texts.joined(separator: "\n")
        return a
    }

    open func startSpotlightIndexing() {
        if isIndexingEnabled { return }
        guard let root else { NSLog("CoreData: no coordinator has opened the store of this NSCoreDataCoreSpotlightDelegate yet"); return }
        if let store, store.type != NSSQLiteStoreType || !((store.options?[NSPersistentHistoryTrackingKey] as? NSNumber)?.boolValue ?? false) { fatalError("NSCoreDataCoreSpotlightDelegate needs a store of type NSSQLiteStoreType that has NSPersistentHistoryTrackingKey among its options: \(store)") }
        isIndexingEnabled = true
        listeners.append(NotificationCenter.default.addObserver(forName: .NSManagedObjectContextDidSaveObjectIDs, object: root, queue: nil) { [weak self] _ in self?.follow() })
        follow()
    }
    open func stopSpotlightIndexing() { isIndexingEnabled = false; for l in listeners { NotificationCenter.default.removeObserver(l) }; listeners = [] }
    open func deleteSpotlightIndex(completionHandler f: @escaping @Sendable ((any Error)?) -> Void) { done = nil; index.deleteSearchableItems(withDomainIdentifiers: [domainIdentifier()], completionHandler: f) }
    open func searchableIndex(_ i: CSSearchableIndex, reindexAllSearchableItemsWithAcknowledgementHandler f: @escaping () -> Void) { queue.async { self.done = nil; self.catchUp(); f() } }
    open func searchableIndex(_ i: CSSearchableIndex, reindexSearchableItemsWithIdentifiers all: [String], acknowledgementHandler f: @escaping () -> Void) {
        queue.async { self.look { c in self.put(all.compactMap { self.root?.managedObjectID(for: $0) }, c) }; f() }
    }

    private func follow() { queue.async { [weak self] in if let self, isIndexingEnabled { catchUp() } } }
    private func look(_ f: (NSManagedObjectContext) -> Void) {
        guard let root else { return }
        let c = NSManagedObjectContext(concurrencyType: .privateQueueConcurrencyType)
        c.persistentStoreCoordinator = root
        c.performAndWait { f(c) }
    }
    private func isFound(_ e: NSEntityDescription) -> Bool { e.propertiesByName.values.contains(where: \.isIndexedBySpotlight) }
    private func put(_ all: [NSManagedObjectID], _ c: NSManagedObjectContext) {
        var items: [CSSearchableItem] = [], gone: [String] = []
        for i in all where isFound(i.entity) {
            let name = i.uriRepresentation().absoluteString
            if let o = try? c.existingObject(with: i), let a = attributeSet(for: o) { items.append(CSSearchableItem(uniqueIdentifier: name, domainIdentifier: domainIdentifier(), attributeSet: a)) } else { gone.append(name) }
        }
        if !items.isEmpty { index.indexSearchableItems(items) }
        if !gone.isEmpty { index.deleteSearchableItems(withIdentifiers: gone) }
    }
    /// The first time everything, and then what was done since
    private func catchUp() {
        guard let store, let now = root?.currentPersistentHistoryToken(fromStores: [store]) else { return }
        look { c in
            var all: [NSManagedObjectID] = []
            if let done {
                let r = NSPersistentHistoryChangeRequest.fetchHistory(after: done)
                (r.affectedStores, r.resultType) = ([store], .objectIDs)
                all = ((try? c.execute(r)) as? NSPersistentHistoryResult)?.result as? [NSManagedObjectID] ?? []
            } else {
                for e in root?.managedObjectModel.entities ?? [] where isFound(e) {
                    let r = NSFetchRequest<NSManagedObjectID>(entityName: e.name ?? "")
                    (r.resultType, r.includesSubentities, r.affectedStores) = (.managedObjectIDResultType, false, [store])
                    all += (try? c.fetch(r)) ?? []
                }
            }
            put(Array(Set(all)), c)
        }
        done = now
        NotificationCenter.default.post(name: Self.indexDidUpdateNotification, object: self, userInfo: [NSStoreUUIDKey: store.identifier!, NSPersistentHistoryTokenKey: now])
    }

    public struct IndexDidUpdateMessage: NotificationCenter.AsyncMessage, @unchecked Sendable {
        public typealias Subject = NSCoreDataCoreSpotlightDelegate
        public static var name: Notification.Name { indexDidUpdateNotification }
        public let storeUUID: String, historyToken: NSPersistentHistoryToken?
        public static func makeMessage(_ n: Notification) -> Self? { (n.userInfo?[NSStoreUUIDKey] as? String).map { Self(storeUUID: $0, historyToken: n.userInfo?[NSPersistentHistoryTokenKey] as? NSPersistentHistoryToken) } }
        public static func makeNotification(_ m: Self) -> Notification { Notification(name: name, object: nil, userInfo: ([NSStoreUUIDKey: m.storeUUID, NSPersistentHistoryTokenKey: m.historyToken] as [String: Any?]).compactMapValues { $0 }) }
    }
}
extension NSPersistentStore {
    public final var coreSpotlightExporter: NSCoreDataCoreSpotlightDelegate {
        guard let d = options?[NSCoreDataCoreSpotlightExporter] as? NSCoreDataCoreSpotlightDelegate else { fatalError("The store has no NSCoreDataCoreSpotlightExporter among its options: \(self)") }
        return d
    }
}
