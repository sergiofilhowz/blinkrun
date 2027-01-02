// A document whose file is a folder with a store of Core Data's in it

import CoreData
import UIKit

/// In the folder `StoreContent` lies the store, and in `AdditionalContent` what else an app has to say. What the document has is changed in
/// its context, on the main thread; that writes into another one, which writes to the disk beside it.
@MainActor @preconcurrency open class UIManagedDocument: UIDocument {
    open class var persistentStoreName: String { "persistentStore" }
    open var persistentStoreOptions: [AnyHashable: Any]?, modelConfiguration: String?
    private lazy var model: NSManagedObjectModel = NSManagedObjectModel.mergedModel(from: [.main]) ?? NSManagedObjectModel()
    open var managedObjectModel: NSManagedObjectModel { model }
    private lazy var keeper: NSPersistentStoreCoordinator = NSPersistentStoreCoordinator(managedObjectModel: managedObjectModel)
    private var hears: (any NSObjectProtocol)?
    open private(set) lazy var managedObjectContext: NSManagedObjectContext = {
        let below = NSManagedObjectContext(concurrencyType: .privateQueueConcurrencyType), c = NSManagedObjectContext(concurrencyType: .mainQueueConcurrencyType)
        below.persistentStoreCoordinator = keeper
        c.parent = below
        hears = NotificationCenter.default.addObserver(forName: .NSManagedObjectContextObjectsDidChange, object: c, queue: nil) { [weak self, weak c] _ in MainActor.assumeIsolated { if c?.hasChanges == true { self?.updateChangeCount(.done) } } }
        return c
    }()
    open func persistentStoreType(forFileType t: String) -> String { NSSQLiteStoreType }
    open func configurePersistentStoreCoordinator(for u: URL, ofType t: String, modelConfiguration c: String?, storeOptions o: [AnyHashable: Any]? = nil) throws {
        try keeper.addPersistentStore(ofType: persistentStoreType(forFileType: t), configurationName: c, at: u, options: o)
    }
    open nonisolated func readAdditionalContent(from u: URL) throws {}
    /// That an app has nothing more to say
    private final class Nothing: NSObject, @unchecked Sendable { static let one = Nothing() }
    open func additionalContent(for u: URL) throws -> Any { Nothing.one }
    open nonisolated func writeAdditionalContent(_ c: Any, to u: URL, originalContentsURL: URL?) throws {}

    /// What is written: what the context below has by then, and what the app says besides
    private final class Written: @unchecked Sendable {
        let below: NSManagedObjectContext, keeper: NSPersistentStoreCoordinator, more: Any, name: String
        init(_ b: NSManagedObjectContext, _ k: NSPersistentStoreCoordinator, _ m: Any, _ n: String) { (below, keeper, more, name) = (b, k, m, n) }
    }
    private nonisolated static func store(in u: URL, _ name: String) -> URL { u.appendingPathComponent("StoreContent").appendingPathComponent(name) }
    private nonisolated static func more(in u: URL) -> URL { u.appendingPathComponent("AdditionalContent") }
    private nonisolated func onMain<T>(_ f: @MainActor () throws -> T) throws -> T {
        nonisolated(unsafe) var all: Result<T, any Error>?
        if Thread.isMainThread { all = MainActor.assumeIsolated { Result { try f() } } } else { DispatchQueue.main.sync { all = MainActor.assumeIsolated { Result { try f() } } } }
        return try all!.get()
    }
    private func begins(at u: URL) throws { try configurePersistentStoreCoordinator(for: Self.store(in: u, Self.persistentStoreName), ofType: fileType ?? "", modelConfiguration: modelConfiguration, storeOptions: persistentStoreOptions) }

    open override func contents(forType t: String) throws -> Any {
        if managedObjectContext.hasChanges { try managedObjectContext.save() }
        return Written(managedObjectContext.parent!, keeper, try additionalContent(for: Self.more(in: fileURL)), Self.persistentStoreName)
    }
    open override nonisolated func read(from u: URL) throws {
        try onMain {
            for s in keeper.persistentStores { try keeper.remove(s) }
            managedObjectContext.parent?.reset()
            managedObjectContext.reset()
            try begins(at: u)
        }
        try readAdditionalContent(from: Self.more(in: u))
    }
    /// Its store is changed where it is; only what goes elsewhere is a new folder.
    open override nonisolated func writeContents(_ c: Any, andAttributes a: [AnyHashable: Any]? = nil, safelyTo u: URL, for o: SaveOperation) throws {
        guard let c = c as? Written else { return try super.writeContents(c, andAttributes: a, safelyTo: u, for: o) }
        let files = FileManager.default, at = Self.store(in: u, c.name), old = files.fileExists(atPath: u.path) ? u : nil
        if c.keeper.persistentStore(for: at) == nil {
            try files.createDirectory(at: at.deletingLastPathComponent(), withIntermediateDirectories: true)
            if let s = c.keeper.persistentStores.first { _ = try c.keeper.migratePersistentStore(s, to: at, options: s.options, withType: s.type) } else { try onMain { try begins(at: u) } }
        }
        try c.below.performAndWait { if c.below.hasChanges { try c.below.save() } }
        guard !(c.more is Nothing) else { return }
        try files.createDirectory(at: Self.more(in: u), withIntermediateDirectories: true)
        try writeAdditionalContent(c.more, to: Self.more(in: u), originalContentsURL: old.map(Self.more(in:)))
    }
    open override func close(completionHandler done: ((Bool) -> Void)? = nil) {
        super.close { [self] ok in
            if ok { for s in keeper.persistentStores { try? keeper.remove(s) }; managedObjectContext.parent?.reset(); managedObjectContext.reset() }
            done?(ok)
        }
    }
}
