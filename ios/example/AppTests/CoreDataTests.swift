import CoreData
import SwiftUI
import XCTest

/// Core Data as an app has it: the classes that Xcode writes for a model, a store in a file, and lists that follow it.
@MainActor final class CoreDataTests: XCTestCase {
    private static let model = NSManagedObjectModel(contentsOf: Bundle(for: CoreDataTests.self).url(forResource: "Shelf", withExtension: "momd")!)!
    private var window: UIWindow!, folder: URL!
    override func setUp() async throws {
        window = .ofThePhone()
        folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    }
    override func tearDown() async throws { window.isHidden = true; try FileManager.default.removeItem(at: folder) }
    private func container(_ name: String = "Shelf") throws -> NSPersistentContainer {
        let c = NSPersistentContainer(name: "Shelf", managedObjectModel: Self.model)
        c.persistentStoreDescriptions = [NSPersistentStoreDescription(url: folder.appendingPathComponent(name + ".sqlite"))]
        var failed: (any Error)?
        c.loadPersistentStores { failed = $1 }
        if let failed { throw failed }
        return c
    }
    @discardableResult private func work(_ title: String, _ pages: Int32 = 100, of w: Writer? = nil, in c: NSManagedObjectContext) -> Work {
        let x = Work(context: c)
        (x.title, x.pages, x.writer, x.id) = (title, pages, w, UUID())
        return x
    }

    func testWhatIsSavedIsThereForTheNext() throws {
        let c = try container(), x = c.viewContext, ann = Writer(context: x)
        (ann.name, ann.born) = ("Ann", Date(timeIntervalSinceReferenceDate: 12.5))
        ann.addToWorks(work("One", 10, in: x))
        ann.addToWorks([work("Two", 20, in: x), work("Three", 30, in: x)])
        XCTAssertEqual(ann.works?.count, 3)
        XCTAssertTrue(ann.objectID.isTemporaryID)
        try x.save()
        XCTAssertFalse(ann.objectID.isTemporaryID)
        XCTAssertFalse(x.hasChanges)

        let y = try container().viewContext, r = Work.fetchRequest()
        r.sortDescriptors = [NSSortDescriptor(keyPath: \Work.pages, ascending: false)]
        r.predicate = NSPredicate(format: "writer.name BEGINSWITH[c] %@ AND pages >= 20", "a")
        let all = try y.fetch(r)
        XCTAssertEqual(all.map(\.title), ["Three", "Two"])
        XCTAssertEqual(all.map(\.pages), [30, 20])
        XCTAssertEqual(all[0].writer?.born, Date(timeIntervalSinceReferenceDate: 12.5))
        XCTAssertEqual(all[0].writer?.objectID.uriRepresentation(), ann.objectID.uriRepresentation())
        y.delete(all[0].writer!)
        try y.save()
        XCTAssertEqual(try y.count(for: Work.fetchRequest()), 0)
    }

    func testWhatIsWrongSaysSo() throws {
        let x = try container().viewContext
        let w = Work(context: x)
        XCTAssertEqual(w.pages, 100)
        XCTAssertThrowsError(try x.save()) { e in
            XCTAssertEqual((e as NSError).code, NSValidationMissingMandatoryPropertyError)
            XCTAssertEqual((e as NSError).userInfo[NSValidationKeyErrorKey] as? String, "title")
            XCTAssertTrue((e as NSError).userInfo[NSValidationObjectErrorKey] as AnyObject === w)
        }
        w.pages = 0
        XCTAssertThrowsError(try x.save()) { e in
            XCTAssertEqual((e as? CocoaError)?.code, .validationMultipleErrors)
            XCTAssertEqual(((e as NSError).userInfo["NSDetailedErrors"] as? [NSError])?.map(\.code).sorted(), [NSValidationMissingMandatoryPropertyError, NSValidationNumberTooSmallError])
        }
        x.rollback()
        XCTAssertFalse(x.hasChanges)
        XCTAssertNoThrow(try x.save())
    }

    /// What a save tells, and what it says of two who changed the same
    func testASaveTellsInOrder() throws {
        let c = try container(), x = c.viewContext, y = c.newBackgroundContext()
        var log: [String] = []
        let names: [(Notification.Name, String)] = [(.NSManagedObjectContextObjectsDidChange, "change"), (.NSManagedObjectContextWillSave, "will"), (.NSManagedObjectContextDidSave, "did"), (NSManagedObjectContext.didSaveObjectIDsNotification, "ids")]
        let all = names.map { n, short in
            NotificationCenter.default.addObserver(forName: n, object: nil, queue: nil) { n in
                let keys = (n.userInfo ?? [:]).keys.map { "\($0)" }.filter { $0 != "managedObjectContext" }.sorted()
                log.append(([short] + (n.object is NSPersistentStoreCoordinator ? ["of all"] : []) + keys).joined(separator: " "))
            }
        }
        defer { for o in all { NotificationCenter.default.removeObserver(o) } }
        let w = work("One", 5, in: x)
        try x.save()
        XCTAssertEqual(log, ["change inserted", "will", "ids of all inserted_objectIDs", "ids inserted_objectIDs", "did inserted"])
        log = []
        try x.save()
        XCTAssertEqual(log, ["will", "ids of all", "ids", "did"], "also when there is nothing to save")
        log = []
        x.delete(w)
        x.rollback()
        XCTAssertEqual(log, ["change deleted", "change inserted", "change inserted"], "who comes back is told of twice")

        let v = y.object(with: w.objectID) as! Work
        XCTAssertEqual(v.title, "One")
        w.pages = 6
        try x.save()
        v.title = "Two"
        XCTAssertThrowsError(try y.save()) { e in
            XCTAssertEqual((e as NSError).code, NSManagedObjectMergeError)
            XCTAssertEqual(e.localizedDescription, "Could not merge changes.")
            let k = ((e as NSError).userInfo[NSPersistentStoreSaveConflictsErrorKey] as? [NSMergeConflict])?.first
            XCTAssertEqual(k?.oldVersionNumber, 1)
            XCTAssertEqual(k?.newVersionNumber, 2)
            XCTAssertEqual(k?.objectSnapshot?["title"] as? String, "One", "what it was made from")
            XCTAssertEqual(k?.cachedSnapshot?["pages"] as? Int, 6, "what is there by now")
            XCTAssertNil(k?.persistedSnapshot)
        }
        // Who overwrites brings back what somebody else has deleted; for the others it is gone.
        for (policy, left) in [(NSMergePolicy.mergeByPropertyObjectTrump, 0), (.overwrite, 1)] {
            y.rollback()
            y.mergePolicy = policy
            let w = work("Gone \(left)", in: x)
            try x.save()
            let v = y.object(with: w.objectID) as! Work, r = Work.fetchRequest()
            XCTAssertEqual(v.pages, 100)
            x.delete(w)
            try x.save()
            v.pages = 7
            XCTAssertNoThrow(try y.save())
            r.predicate = NSPredicate(format: "title BEGINSWITH 'Gone'")
            XCTAssertEqual(try x.fetch(r).count, left)
            XCTAssertEqual(v.managedObjectContext != nil, left == 1)
        }
    }

    func testABackgroundsWorkComesToTheView() async throws {
        let c = try container()
        c.viewContext.automaticallyMergesChangesFromParent = true
        let w = work("First", in: c.viewContext)
        try c.viewContext.save()
        let id = w.objectID
        try await c.performBackgroundTask { x in
            XCTAssertFalse(Thread.isMainThread)
            (try x.existingObject(with: id) as! Work).title = "Second"
            self.add("Third", x)
            try x.save()
        }
        for _ in 0..<100 where w.title != "Second" { try await Task.sleep(nanoseconds: 10_000_000) }
        XCTAssertEqual(w.title, "Second")
        XCTAssertEqual(try c.viewContext.count(for: Work.fetchRequest()), 2)
    }
    nonisolated private func add(_ title: String, _ x: NSManagedObjectContext) { Work(context: x).title = title }

    private final class Listener: NSObject, NSFetchedResultsControllerDelegate {
        var log: [String] = []
        func controllerWillChangeContent(_ c: NSFetchedResultsController<any NSFetchRequestResult>) { log.append("will") }
        func controllerDidChangeContent(_ c: NSFetchedResultsController<any NSFetchRequestResult>) { log.append("did") }
        func controller(_ c: NSFetchedResultsController<any NSFetchRequestResult>, didChange o: Any, at: IndexPath?, for type: NSFetchedResultsChangeType, newIndexPath: IndexPath?) {
            log.append("\((o as! Work).title ?? "") \(type.rawValue) \(at.map { "\($0.section).\($0.row)" } ?? "-") \(newIndexPath.map { "\($0.section).\($0.row)" } ?? "-")")
        }
    }
    func testAControllerTellsWhatChanged() throws {
        let x = try container().viewContext, listener = Listener()
        let b = work("b", in: x), d = work("d", in: x)
        try x.save()
        let r = Work.fetchRequest()
        r.sortDescriptors = [NSSortDescriptor(key: "title", ascending: true)]
        let c = NSFetchedResultsController(fetchRequest: r, managedObjectContext: x, sectionNameKeyPath: nil, cacheName: nil)
        c.delegate = listener
        try c.performFetch()
        XCTAssertEqual(c.fetchedObjects, [b, d])
        let a = work("a", in: x)
        x.processPendingChanges()
        XCTAssertEqual(listener.log, ["will", "a 1 - 0.0", "did"])
        listener.log = []
        x.delete(b)
        x.processPendingChanges()
        XCTAssertEqual(listener.log, ["will", "b 2 1.0 -".replacingOccurrences(of: "1.0", with: "0.1"), "did"])
        XCTAssertEqual(c.fetchedObjects, [a, d])
        XCTAssertEqual(c.indexPath(forObject: d), IndexPath(row: 1, section: 0))
    }
    /// Whose sections are kept under a name may ask for something else once those were given up.
    func testAControllerWithACacheAsksForSomethingElse() throws {
        let x = try container().viewContext
        work("a", in: x); work("b", in: x)
        try x.save()
        let r = Work.fetchRequest()
        r.sortDescriptors = [NSSortDescriptor(key: "title", ascending: true)]
        let c = NSFetchedResultsController(fetchRequest: r, managedObjectContext: x, sectionNameKeyPath: nil, cacheName: "works")
        defer { NSFetchedResultsController<any NSFetchRequestResult>.deleteCache(withName: "works") }
        try c.performFetch()
        try c.performFetch()
        XCTAssertEqual(c.fetchedObjects?.map(\.title), ["a", "b"])
        // Another order isn't another question.
        c.fetchRequest.sortDescriptors = [NSSortDescriptor(key: "title", ascending: false)]
        try c.performFetch()
        XCTAssertEqual(c.fetchedObjects?.map(\.title), ["b", "a"])
        NSFetchedResultsController<any NSFetchRequestResult>.deleteCache(withName: "works")
        c.fetchRequest.predicate = NSPredicate(format: "title == 'b'")
        try c.performFetch()
        XCTAssertEqual(c.fetchedObjects?.map(\.title), ["b"])
        NSFetchedResultsController<any NSFetchRequestResult>.deleteCache(withName: nil)
        c.fetchRequest.predicate = NSPredicate(format: "title == 'a'")
        try c.performFetch()
        XCTAssertEqual(c.fetchedObjects?.map(\.title), ["a"])
    }
    /// The way of before there were index descriptions
    func testAnIndexIsAskedForTheOldWay() {
        let e = NSEntityDescription(), all = ["name", "size"].map { let a = NSAttributeDescription(); (a.name, a.attributeType) = ($0, .stringAttributeType); return a }
        e.properties = all
        e.compoundIndexes = [["name", "size"]]
        XCTAssertEqual(e.indexes.map(\.name), ["name_size"])
        XCTAssertEqual((e.compoundIndexes as? [[NSAttributeDescription]])?.map { $0.map(\.name) }, [["name", "size"]])
        e.compoundIndexes = []
        all[0].isIndexed = true
        XCTAssertEqual(e.indexes.map(\.name), ["name"])
        XCTAssertEqual(e.compoundIndexes.count, 0)
    }
    func testAnIndexIsCopiedWhole() throws {
        let e = NSEntityDescription(), a = NSAttributeDescription()
        (e.name, a.name, a.attributeType) = ("Word", "text", .stringAttributeType)
        e.properties = [a]
        let part = NSFetchIndexElementDescription(property: a, collationType: .binary), index = NSFetchIndexDescription(name: "byText", elements: [part])
        part.isAscending = false
        index.partialIndexPredicate = NSPredicate(format: "text != nil")
        e.indexes = [index]
        XCTAssertTrue(index.entity === e)
        let copy = (e.copy() as! NSEntityDescription).indexes[0]
        XCTAssertEqual(copy.name, "byText")
        XCTAssertEqual(copy.elements.map(\.propertyName), ["text"])
        XCTAssertEqual(copy.elements.map(\.isAscending), [false])
        XCTAssertEqual(copy.partialIndexPredicate, NSPredicate(format: "text != nil"))
    }
    private final class Sections: NSObject, NSFetchedResultsControllerDelegate {
        var log: [String] = []
        func controller(_ c: NSFetchedResultsController<any NSFetchRequestResult>, didChange o: Any, at: IndexPath?, for type: NSFetchedResultsChangeType, newIndexPath: IndexPath?) { log.append("\((o as! Work).title ?? "") \(type.rawValue) \((o as! Work).isDeleted)") }
        func controller(_ c: NSFetchedResultsController<any NSFetchRequestResult>, didChange s: any NSFetchedResultsSectionInfo, atSectionIndex i: Int, for type: NSFetchedResultsChangeType) { log.append("section \(s.name) \(type.rawValue)") }
    }
    /// A new section is told before who is in it, and one that goes after them. Who was deleted elsewhere is a deleted one while that is told.
    func testSectionsComeAndGo() throws {
        let k = try container(), x = k.viewContext, listener = Sections(), y = k.newBackgroundContext(), r = Work.fetchRequest()
        x.automaticallyMergesChangesFromParent = false
        work("a", 1, in: x)
        try x.save()
        r.sortDescriptors = [NSSortDescriptor(key: "pages", ascending: true), NSSortDescriptor(key: "title", ascending: true)]
        let c = NSFetchedResultsController(fetchRequest: r, managedObjectContext: x, sectionNameKeyPath: "pages", cacheName: nil)
        c.delegate = listener
        try c.performFetch()
        let b = work("b", 2, in: x)
        x.processPendingChanges()
        XCTAssertEqual(listener.log, ["section 2 1", "b 1 false"])
        try x.save()
        listener.log = []
        var note: Notification?
        let t = NotificationCenter.default.addObserver(forName: .NSManagedObjectContextDidSave, object: y, queue: nil) { note = $0 }
        defer { NotificationCenter.default.removeObserver(t) }
        try y.performAndWait { y.delete(try y.existingObject(with: b.objectID)); try y.save() }
        x.mergeChanges(fromContextDidSave: try XCTUnwrap(note))
        XCTAssertEqual(listener.log, ["b 2 true", "section 2 2"])
        XCTAssertEqual(c.sections?.map(\.name), ["1"])
        XCTAssertFalse(x.hasChanges)
    }
    /// What a request for values gives of an object itself, and the least and the greatest of a column
    func testValuesInsteadOfObjects() throws {
        let x = try container().viewContext, a = work("a", 1, in: x)
        work("b", 2, in: x)
        try x.save()
        func column(_ name: String, _ e: NSExpression, _ t: NSAttributeType) -> NSExpressionDescription { let d = NSExpressionDescription(); (d.name, d.expression, d.expressionResultType) = (name, e, t); return d }
        let r = NSFetchRequest<NSDictionary>(entityName: "Work")
        r.resultType = .dictionaryResultType
        r.predicate = NSPredicate(format: "title == %@", "a")
        r.propertiesToFetch = ["title", column("who", .expressionForEvaluatedObject(), .objectIDAttributeType)]
        let row = try XCTUnwrap(try x.fetch(r).first)
        XCTAssertEqual(row["who"] as? NSManagedObjectID, a.objectID)
        XCTAssertEqual(row["title"] as? String, "a")
        (r.predicate, r.propertiesToFetch) = (nil, [column("last", NSExpression(forFunction: "max:", arguments: [NSExpression(forKeyPath: "title")]), .stringAttributeType), column("least", NSExpression(forFunction: "min:", arguments: [NSExpression(forKeyPath: "pages")]), .integer32AttributeType)])
        XCTAssertEqual(try x.fetch(r), [["last": "b", "least": 1]])
        r.entity = a.entity
        r.propertiesToGroupBy = ["title"]
        XCTAssertEqual((r.propertiesToGroupBy as? [NSAttributeDescription])?.map(\.name), ["title"])
    }
    /// Apps copy, count and delete all three files of a store.
    func testAStoreHasFilesBesideIt() throws {
        let k = try container(), at = folder.appendingPathComponent("Shelf.sqlite").path
        work("a", in: k.viewContext)
        try k.viewContext.save()
        for end in ["", "-wal", "-shm"] { XCTAssertTrue(FileManager.default.fileExists(atPath: at + end), end) }
    }

    /// What another coordinator has saved in the same file is seen when it is fetched: until then a coordinator gives what it has read before.
    func testAnotherCoordinatorsSavesComeWithAFetch() throws {
        func opened() throws -> NSPersistentContainer {
            let c = NSPersistentContainer(name: "Shelf", managedObjectModel: Self.model)
            _ = try c.persistentStoreCoordinator.addPersistentStore(ofType: NSSQLiteStoreType, configurationName: nil, at: folder.appendingPathComponent("Shelf.sqlite"))
            return c
        }
        let here = try opened(), x = here.viewContext, y = try opened().viewContext, a = work("a", in: x)
        try x.save()
        let b = try y.fetch(Work.fetchRequest())[0]
        b.title = "b"; try y.save()
        XCTAssertEqual(a.title, "a")
        x.refresh(a, mergeChanges: false)
        XCTAssertEqual(a.title, "a")
        x.refresh(a, mergeChanges: true)
        XCTAssertEqual(a.title, "a")
        let z = here.newBackgroundContext()
        z.performAndWait { XCTAssertEqual((try? z.existingObject(with: a.objectID) as? Work)?.title, "a") }
        XCTAssertEqual(try x.fetch(Work.fetchRequest()).map(\.title), ["a"])
        x.refresh(a, mergeChanges: false)
        XCTAssertEqual(a.title, "b")

        b.title = "c"; try y.save()
        x.stalenessInterval = 0
        x.refreshAllObjects()
        XCTAssertEqual(a.title, "c")
        x.stalenessInterval = -1

        // Who saves over it hears what the coordinator had and what is there.
        b.pages = 5; try y.save(); a.pages = 9
        XCTAssertThrowsError(try x.save()) { e in
            let c = (e as NSError).userInfo["conflictList"] as? [NSMergeConflict]
            XCTAssertEqual(c?.count, 1)
            XCTAssertNil(c?.first?.objectSnapshot)
            XCTAssertEqual(c?.first?.cachedSnapshot?["pages"] as? Int, 100)
            XCTAssertEqual(c?.first?.persistedSnapshot?["pages"] as? Int, 5)
        }
        x.mergePolicy = NSMergePolicy.mergeByPropertyObjectTrump
        try x.save()
        y.reset()
        XCTAssertEqual(try y.fetch(Work.fetchRequest()).map(\.pages), [9])
    }
    /// What an app writes beside the objects is in the file with the next save that writes something.
    func testWhatAStoreSaysOfItselfWaitsForASave() throws {
        let c = try container(), all = c.persistentStoreCoordinator, x = c.viewContext, s = try XCTUnwrap(all.persistentStores.first), u = try XCTUnwrap(s.url)
        func inside() throws -> String? { try NSPersistentStoreCoordinator.metadataForPersistentStore(ofType: NSSQLiteStoreType, at: u)["mine"] as? String }
        func say(_ v: String) { var m = all.metadata(for: s); m["mine"] = v; all.setMetadata(m, for: s) }
        say("a")
        XCTAssertEqual(s.metadata["mine"] as? String, "a")
        try s.loadMetadata()
        XCTAssertNil(s.metadata["mine"])
        say("b"); work("One", in: x); try x.save()
        XCTAssertEqual(try inside(), "b")
        try s.loadMetadata()
        XCTAssertEqual(s.metadata["mine"] as? String, "b")
        let again = try container()
        XCTAssertEqual(again.persistentStoreCoordinator.persistentStores.first?.metadata["mine"] as? String, "b")
        XCTAssertEqual(try again.viewContext.count(for: Work.fetchRequest()), 1)
    }
    /// A store that is destroyed while it is open is the coordinator's no longer.
    func testAStoreIsDestroyed() throws {
        let c = try container(), all = c.persistentStoreCoordinator, x = c.viewContext, s = try XCTUnwrap(all.persistentStores.first), u = try XCTUnwrap(s.url), none = u.deletingLastPathComponent().appendingPathComponent("none.sqlite")
        defer { for f in [u, none] { for end in ["", "-wal", "-shm"] { try? FileManager.default.removeItem(atPath: f.path + end) } } }
        _ = Work(context: x)
        XCTAssertThrowsError(try all.addPersistentStore(ofType: NSSQLiteStoreType, configurationName: nil, at: none, options: [NSReadOnlyPersistentStoreOption: true])) { XCTAssertEqual(($0 as NSError).code, NSFileReadNoSuchFileError) }
        try all.destroyPersistentStore(at: u, ofType: NSSQLiteStoreType)
        XCTAssertEqual(all.persistentStores, [])
        XCTAssertTrue(FileManager.default.fileExists(atPath: u.path))
        XCTAssertThrowsError(try all.remove(s)) { XCTAssertEqual(($0 as NSError).code, NSCoreDataError) }
        try all.destroyPersistentStore(at: none, ofType: NSSQLiteStoreType)
        XCTAssertTrue(FileManager.default.fileExists(atPath: none.path))
    }
    /// A program may end at any byte of a save: then the store is as it was before, and takes the next one.
    func testASaveThatIsCutShortIsNone() throws {
        let c = try container(), x = c.viewContext, file = folder.appendingPathComponent("Shelf.sqlite")
        work("First", in: x)
        try x.save()
        let before = try Data(contentsOf: file).count
        guard try Data(contentsOf: file).starts(with: Data("blinkrun store".utf8)) else { throw XCTSkip("SQLite's own files are its own matter") }
        let w = Writer(context: x)
        w.name = "Ann"
        work("Second " + String(repeating: "x", count: 300), of: w, in: x)
        try x.save()
        let all = try Data(contentsOf: file)
        XCTAssertGreaterThan(all.count, before + 300)
        func titles(_ c: NSPersistentContainer) throws -> [String] { try c.viewContext.fetch(Work.fetchRequest()).map { String(($0.title ?? "").prefix(6)) }.sorted() }
        for n in stride(from: before, through: all.count, by: 1) { try autoreleasepool {
            try all.prefix(n).write(to: folder.appendingPathComponent("Cut.sqlite"))
            let cut = try container("Cut")
            XCTAssertEqual(try titles(cut), n == all.count ? ["First", "Second"] : ["First"], "after \(n) of \(all.count)")
            XCTAssertEqual(try cut.viewContext.count(for: Writer.fetchRequest()), n == all.count ? 1 : 0)
            guard n % 50 == 0, n < all.count else { return }
            work("Third", in: cut.viewContext)
            try cut.viewContext.save()
            XCTAssertEqual(try titles(container("Cut")), ["First", "Third"])
        } }
    }
    func testAClassHasRulesOfItsOwn() throws {
        let x = try container().viewContext, w = work("banned", in: x)
        XCTAssertThrowsError(try x.save()) { e in XCTAssertEqual((e as NSError).domain, "Shelf"); XCTAssertEqual((e as NSError).code, 7) }
        w.title = "fine"
        try x.save()
        var v: AnyObject? = "banned" as NSString
        XCTAssertThrowsError(try w.validateValue(&v, forKey: "title"))
        v = "other" as NSString
        XCTAssertNoThrow(try w.validateValue(&v, forKey: "title"))
        XCTAssertEqual(w.title, "fine")
    }

    /// A table that shows what a store has, as Apple's templates do it: the controller gives the whole as names.
    private final class Shows: NSObject, NSFetchedResultsControllerDelegate {
        let table = UITableView(frame: CGRect(x: 0, y: 0, width: 300, height: 400)), x: NSManagedObjectContext
        var log: [String] = []
        private lazy var source = UITableViewDiffableDataSource<String, NSManagedObjectID>(tableView: table) { [x] t, p, id in
            let cell = t.dequeueReusableCell(withIdentifier: "c", for: p)
            cell.textLabel?.text = ((try? x.existingObject(with: id)) as? Work)?.title
            return cell
        }
        init(_ x: NSManagedObjectContext) { self.x = x; super.init(); table.register(UITableViewCell.self, forCellReuseIdentifier: "c") }
        func controller(_ c: NSFetchedResultsController<any NSFetchRequestResult>, didChangeContentWith snapshot: NSDiffableDataSourceSnapshotReference) {
            log.append("snapshot \(snapshot.sectionIdentifiers) \(snapshot.numberOfItems)")
            source.apply(snapshot as NSDiffableDataSourceSnapshot<String, NSManagedObjectID>, animatingDifferences: false)
        }
        func controllerDidChangeContent(_ c: NSFetchedResultsController<any NSFetchRequestResult>) { log.append("did") }
        var texts: [String] { table.layoutIfNeeded(); return (0..<table.numberOfSections).flatMap { s in (0..<table.numberOfRows(inSection: s)).map { table.cellForRow(at: IndexPath(row: $0, section: s))?.textLabel?.text ?? "-" } } }
    }
    func testATableShowsWhatAControllerGivesAsNames() throws {
        let x = try container().viewContext, shows = Shows(x)
        _ = (work("b", in: x), work("c", in: x))
        try x.save()
        let r = Work.fetchRequest()
        r.sortDescriptors = [NSSortDescriptor(key: "title", ascending: true)]
        let c = NSFetchedResultsController(fetchRequest: r, managedObjectContext: x, sectionNameKeyPath: "title", cacheName: nil)
        c.delegate = shows
        try c.performFetch()
        XCTAssertEqual(shows.log, ["snapshot [b, c] 2"])
        XCTAssertEqual(shows.texts, ["b", "c"])
        _ = work("a", in: x)
        try x.save()
        XCTAssertEqual(shows.texts, ["a", "b", "c"])
        XCTAssertFalse(shows.log.contains("did"))
    }

    private final class Seen { var titles: [String] = [], rows: [String] = [], sections: [String] = [], setLong: ((Bool) -> Void)? }
    private struct Shelf: View {
        let seen: Seen
        @FetchRequest(sortDescriptors: [SortDescriptor(\.title)], animation: .default) private var works: FetchedResults<Work>
        @SectionedFetchRequest(sectionIdentifier: \.read, sortDescriptors: [SortDescriptor(\Work.read), SortDescriptor(\Work.title)]) private var parts: SectionedFetchResults<Bool, Work>
        struct Row: View {
            @ObservedObject var work: Work
            let seen: Seen
            var body: some View { let _ = seen.rows.append(work.title ?? ""); Text("\(work.title ?? "") \(work.pages)") }
        }
        var body: some View {
            let _ = (seen.titles = works.map { $0.title ?? "" })
            let _ = (seen.sections = parts.map { "\($0.id) \($0.count)" })
            let _ = (seen.setLong = { works.nsPredicate = $0 ? NSPredicate(format: "pages > 150") : nil })
            List(works) { Row(work: $0, seen: seen) }
        }
    }
    private func settle() async throws { window.layoutIfNeeded(); try await Task.sleep(nanoseconds: 50_000_000); window.layoutIfNeeded() }
    func testAListFollowsTheStore() async throws {
        let x = try container().viewContext, seen = Seen()
        let b = work("b", in: x)
        work("c", 200, in: x)
        try x.save()
        window.rootViewController = UIHostingController(rootView: Shelf(seen: seen).environment(\.managedObjectContext, x))
        window.makeKeyAndVisible()
        try await settle()
        XCTAssertEqual(seen.titles, ["b", "c"])
        XCTAssertEqual(seen.sections, ["false 2"])
        XCTAssertEqual(seen.rows.suffix(2).sorted(), ["b", "c"])
        work("a", in: x).read = true
        try await settle()
        XCTAssertEqual(seen.titles, ["a", "b", "c"])
        XCTAssertEqual(seen.sections, ["false 2", "true 1"])
        seen.rows = []
        b.title = "d"
        try await settle()
        XCTAssertEqual(seen.titles, ["a", "c", "d"])
        XCTAssertTrue(seen.rows.contains("d"))
        seen.setLong?(true)
        try await settle()
        XCTAssertEqual(seen.titles, ["c"])
        seen.setLong?(false)
        x.delete(b)
        try await settle()
        XCTAssertEqual(seen.titles, ["a", "c"])
    }
}

/// What is heard of a managed object that changes at once, and not by being set
private final class Ear: NSObject {
    var heard: [String] = []
    override func observeValue(forKeyPath p: String?, of o: Any?, change c: [NSKeyValueChangeKey: Any]?, context: UnsafeMutableRawPointer?) {
        heard.append(c?[.notificationIsPriorKey] != nil ? "\(p!) will" : "\(p!) \(c?[.oldKey] ?? "-") \(c?[.newKey] ?? "-")")
    }
    func take() -> [String] { defer { heard = [] }; return heard }
}
extension CoreDataTests {
    /// The last key that is told of a change to come is the first that is told that it came.
    func testWhoWatchesAnObjectHearsWhatChangesItAtOnce() throws {
        let e = NSEntityDescription(), m = NSManagedObjectModel(), ear = Ear(), upper = NSDerivedAttributeDescription()
        (e.name, e.managedObjectClassName) = ("Note", "NSManagedObject")
        e.properties = ["name", "other"].map { let a = NSAttributeDescription(); (a.name, a.attributeType, a.isOptional) = ($0, .stringAttributeType, true); return a } + [upper]
        (upper.name, upper.attributeType, upper.isOptional, upper.derivationExpression) = ("upper", .stringAttributeType, true, NSExpression(format: "uppercase:(name)"))
        m.entities = [e]
        let k = NSPersistentContainer(name: "Note", managedObjectModel: m)
        k.persistentStoreDescriptions = [NSPersistentStoreDescription(url: FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".sqlite"))]
        k.loadPersistentStores { XCTAssertNil($1) }
        let c = k.viewContext, o = NSEntityDescription.insertNewObject(forEntityName: "Note", into: c), keys = ["name", "other", "upper"]
        o.setValue("a", forKey: "name"); o.setValue("o", forKey: "other"); try c.save()
        for key in keys { o.addObserver(ear, forKeyPath: key, options: [.old, .new, .prior], context: nil) }
        defer { for key in keys { o.removeObserver(ear, forKeyPath: key) } }

        o.setValue("b", forKey: "name")
        XCTAssertEqual(ear.take(), ["name will", "name a b"])
        try c.save()
        XCTAssertEqual(ear.take(), ["upper will", "upper A B"])
        c.refresh(o, mergeChanges: true)
        XCTAssertEqual(ear.take(), ["name will", "other will", "upper will", "upper B B", "other o o", "name b b"])

        let below = NSManagedObjectContext(concurrencyType: .mainQueueConcurrencyType)
        below.parent = c
        let x = try below.existingObject(with: o.objectID)
        x.setValue("c", forKey: "name"); try below.save()
        XCTAssertEqual(ear.take(), ["name will", "name b c"])
        x.setValue("c", forKey: "name"); try below.save()
        XCTAssertEqual(ear.take(), [])
        try c.save()
        XCTAssertEqual(ear.take(), ["upper will", "upper B C"])

        c.refreshAllObjects()
        XCTAssertEqual(ear.take(), ["name will", "other will", "upper will", "upper C <null>", "other o <null>", "name c <null>"])
        XCTAssertTrue(o.isFault)
        _ = o.value(forKey: "name"); _ = ear.take()

        c.reset()
        XCTAssertEqual(ear.take(), ["name will", "other will", "upper will", "upper C <null>", "other o <null>", "name c <null>"])
        XCTAssertTrue(o.isFault); XCTAssertNil(o.managedObjectContext)
    }
}

/// What an app adds to a class that Xcode writes
extension Work {
    @objc func validateTitle(_ value: AutoreleasingUnsafeMutablePointer<AnyObject?>) throws {
        if value.pointee as? String == "banned" { throw NSError(domain: "Shelf", code: 7, userInfo: [NSLocalizedDescriptionKey: "Not that one"]) }
    }
}
