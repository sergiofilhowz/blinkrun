import CoreData
import XCTest

/// What managed objects tell of themselves, when they are saved, taken back, merged and watched. All of it was seen so on Apple's simulator.
@objc(Leaf) final class Leaf: NSManagedObject {
    @NSManaged var name: String?
    @NSManaged var width: Int64
    @NSManaged var tree: Tree?
    @NSManaged var flag: Bool
    nonisolated(unsafe) static var log: [String] = []
    private func note(_ s: String) { Leaf.log.append("\(s) \(primitiveValue(forKey: "name") as? String ?? "-")") }
    override func awakeFromFetch() { super.awakeFromFetch(); note("fetched") }
    override func awake(fromSnapshotEvents e: NSSnapshotEventType) { super.awake(fromSnapshotEvents: e); Leaf.log.append("event \(e.rawValue) \(isFault)") }
    override func willSave() { super.willSave(); note("willSave") }
    override func didSave() { super.didSave(); note("didSave") }
    override func validateForInsert() throws { note("insert?"); try super.validateForInsert() }
    override func validateForUpdate() throws { note("update?"); try super.validateForUpdate() }
    override func validateForDelete() throws { note("delete?"); try super.validateForDelete() }
    override func willTurnIntoFault() { super.willTurnIntoFault(); note("goes") }
    override func didTurnIntoFault() { super.didTurnIntoFault(); Leaf.log.append("gone") }
}
@objc(Tree) final class Tree: NSManagedObject {
    @NSManaged var name: String?
    @NSManaged var leaves: NSSet?
    @NSManaged var rows: NSOrderedSet?
}
@objc(Row) final class RowOfTree: NSManagedObject { @NSManaged var name: String?; @NSManaged var tree: Tree? }
private final class Listener: NSObject {
    var heard: [String] = []
    override func observeValue(forKeyPath p: String?, of o: Any?, change c: [NSKeyValueChangeKey: Any]?, context: UnsafeMutableRawPointer?) {
        func names(_ v: Any?) -> String {
            switch v {
            case nil: "-"
            case let s as NSSet: "{\(s.allObjects.map { ($0 as? NSManagedObject)?.value(forKey: "name") as? String ?? "?" }.sorted().joined(separator: " "))}"
            case let a as NSArray: "(\(a.map { ($0 as? NSManagedObject)?.value(forKey: "name") as? String ?? "?" }.joined(separator: " ")))"
            case let v?: "\(v)"
            }
        }
        heard.append("\(p!) \(c![.kindKey]!) \(names(c?[.oldKey])) \(names(c?[.newKey]))" + ((c?[.indexesKey] as? IndexSet).map { " at \(Array($0))" } ?? ""))
    }
    func take() -> [String] { defer { heard = [] }; return heard }
}

@MainActor final class ObjectsTests: XCTestCase {
    private func attribute(_ n: String, _ t: NSAttributeType, _ v: Any? = nil) -> NSAttributeDescription { let a = NSAttributeDescription(); (a.name, a.attributeType, a.isOptional, a.defaultValue) = (n, t, v == nil, v); return a }
    private func model(unique: Bool = false, width: NSAttributeType = .integer64AttributeType, _ none: Any = 0) -> NSManagedObjectModel {
        let leaf = NSEntityDescription(), tree = NSEntityDescription(), row = NSEntityDescription(), m = NSManagedObjectModel()
        for (e, n) in [(leaf, "Leaf"), (tree, "Tree"), (row, "Row")] { (e.name, e.managedObjectClassName) = (n, n) }
        func to(_ e: NSEntityDescription, _ n: String, many: Bool, ordered: Bool = false) -> NSRelationshipDescription {
            let r = NSRelationshipDescription()
            (r.name, r.destinationEntity, r.minCount, r.maxCount, r.isOrdered, r.deleteRule, r.isOptional) = (n, e, 0, many ? 0 : 1, ordered, .nullifyDeleteRule, true)
            return r
        }
        let leaves = to(leaf, "leaves", many: true), up = to(tree, "tree", many: false), rows = to(row, "rows", many: true, ordered: true), upper = to(tree, "tree", many: false)
        (leaves.inverseRelationship, up.inverseRelationship, rows.inverseRelationship, upper.inverseRelationship) = (up, leaves, upper, rows)
        leaf.properties = [attribute("name", .stringAttributeType), attribute("width", width, none), attribute("flag", .booleanAttributeType, false), up]
        tree.properties = [attribute("name", .stringAttributeType), leaves, rows]
        row.properties = [attribute("name", .stringAttributeType), upper]
        if unique { leaf.uniquenessConstraints = [["name"]] }
        m.entities = [leaf, tree, row]
        return m
    }
    private func coordinator(_ m: NSManagedObjectModel, at url: URL? = nil, _ options: [String: Any]? = nil) throws -> NSPersistentStoreCoordinator {
        let c = NSPersistentStoreCoordinator(managedObjectModel: m)
        try c.addPersistentStore(ofType: NSSQLiteStoreType, configurationName: nil, at: url ?? FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".sqlite"), options: options)
        return c
    }
    private func context(_ c: NSPersistentStoreCoordinator) -> NSManagedObjectContext { let x = NSManagedObjectContext(concurrencyType: .mainQueueConcurrencyType); x.persistentStoreCoordinator = c; return x }
    private func leaf(_ n: String?, _ width: Int64 = 0, in x: NSManagedObjectContext) -> Leaf { let l = NSEntityDescription.insertNewObject(forEntityName: "Leaf", into: x) as! Leaf; (l.name, l.width) = (n, width); return l }
    private func tree(_ n: String, in x: NSManagedObjectContext) -> Tree { let t = NSEntityDescription.insertNewObject(forEntityName: "Tree", into: x) as! Tree; t.name = n; return t }
    private func take() -> [String] { defer { Leaf.log = [] }; return Leaf.log }

    /// Those that go are asked first, then those that came and those that changed. One that is deleted is a fault in the end.
    func testASaveAsksEachAndTellsEach() throws {
        let x = context(try coordinator(model())), a = leaf("a", in: x), b = leaf("b", in: x)
        try x.save(); _ = take()
        a.name = "a2"; x.delete(b); let n = leaf("new", in: x)
        try x.save()
        XCTAssertEqual(take(), ["delete? b", "willSave b", "insert? new", "willSave new", "update? a2", "willSave a2", "didSave new", "didSave b", "didSave a2", "goes b", "gone"])
        XCTAssertTrue(b.isFault); XCTAssertNil(b.name); XCTAssertNil(b.managedObjectContext); XCTAssertFalse(b.isDeleted)
        XCTAssertEqual(n.name, "new")
    }
    func testWhatIsRefreshedComesTwiceWhenItHasChanges() throws {
        let x = context(try coordinator(model())), a = leaf("a", in: x)
        try x.save(); a.name = "c"; _ = take()
        x.refresh(a, mergeChanges: true)
        XCTAssertEqual(take(), ["goes c", "gone", "fetched a", "fetched c", "event 32 false"])
        x.refresh(a, mergeChanges: false)
        XCTAssertEqual(take(), ["goes c", "gone", "event 32 true"]); XCTAssertEqual(a.name, "a")
    }
    /// Whoever asks for what isn't there any more has it among the deleted ones.
    func testOneThatIsNotThereIsDeletedOnceItIsAsked() throws {
        let x = context(try coordinator(model())), a = leaf("a", in: x)
        try x.save(); let id = a.objectID; x.delete(a); try x.save()
        XCTAssertThrowsError(try x.existingObject(with: id)) { e in
            XCTAssertEqual((e as NSError).code, NSManagedObjectReferentialIntegrityError)
            XCTAssertEqual(((e as NSError).userInfo[NSAffectedObjectsErrorKey] as? [NSManagedObject])?.map(\.objectID), [id])
        }
        let ghost = x.object(with: id) as! Leaf
        XCTAssertNil(ghost.name); XCTAssertTrue(ghost.isDeleted); XCTAssertEqual(x.deletedObjects, [ghost])
    }
    /// Going back is told twice: while those that go are still there, and when they aren't.
    func testGoingBackIsToldTwice() throws {
        let x = context(try coordinator(model())), a = leaf("a", in: x), b = leaf("b", in: x)
        try x.save(); var log: [String] = []
        let t = NotificationCenter.default.addObserver(forName: .NSManagedObjectContextObjectsDidChange, object: x, queue: nil) { n in
            MainActor.assumeIsolated { log.append(["inserted", "updated", "deleted"].compactMap { k in (n.userInfo?[k] as? Set<NSManagedObject>).map { all in "\(k) \(all.map { "\($0.isDeleted) \($0.hasChanges)" }.sorted().joined(separator: " "))" } }.joined(separator: ", ")) }
        }
        defer { NotificationCenter.default.removeObserver(t) }
        a.name = "w"; x.delete(b); _ = leaf("n", in: x); x.processPendingChanges()
        x.rollback()
        XCTAssertEqual(log, ["inserted false true, updated false true, deleted true true", "inserted true true, updated false true, deleted true true", "inserted false false, updated false true, deleted false false"])
        XCTAssertEqual(a.name, "a"); XCTAssertFalse(x.hasChanges)
        log = []; x.rollback(); XCTAssertEqual(log, [])
    }
    /// What was saved and is taken back is a change that wants to be saved.
    func testWhatWasSavedIsUndone() throws {
        let x = context(try coordinator(model())); x.undoManager = UndoManager(); x.undoManager!.groupsByEvent = false
        x.undoManager!.beginUndoGrouping(); let a = leaf("a", in: x); x.processPendingChanges(); x.undoManager!.endUndoGrouping()
        try x.save()
        x.undo()
        XCTAssertTrue(a.isDeleted); XCTAssertTrue(x.hasChanges); XCTAssertNil(a.name)
        try x.save()
        XCTAssertEqual(try x.count(for: NSFetchRequest<Leaf>(entityName: "Leaf")), 0)
    }
    func testWhoWatchesHearsOfUndoAndOfGoingBack() throws {
        let x = context(try coordinator(model())), a = leaf("a", in: x), ear = Listener(); x.undoManager = UndoManager()
        try x.save(); x.undoManager!.removeAllActions()
        a.addObserver(ear, forKeyPath: "name", options: [.old, .new], context: nil)
        defer { a.removeObserver(ear, forKeyPath: "name") }
        a.name = "b"; x.processPendingChanges(); XCTAssertEqual(ear.take(), ["name 1 a b"])
        x.undo(); XCTAssertEqual(ear.take(), ["name 1 b a"])
        x.redo(); XCTAssertEqual(ear.take(), ["name 1 a b"])
        x.rollback(); XCTAssertEqual(ear.take(), ["name 1 b a"])
        x.refresh(a, mergeChanges: true); XCTAssertEqual(ear.take(), ["name 1 a a"])
    }
    /// Of a relationship to many only who comes and who goes is told.
    func testWhoWatchesHearsWhoComesAndGoes() throws {
        let x = context(try coordinator(model())), t = tree("t", in: x), a = leaf("a", in: x), ear = Listener()
        for k in ["leaves", "rows"] { t.addObserver(ear, forKeyPath: k, options: [.old, .new], context: nil) }
        defer { for k in ["leaves", "rows"] { t.removeObserver(ear, forKeyPath: k) } }
        a.tree = t; XCTAssertEqual(ear.take(), ["leaves 2 - {a}"])
        t.mutableSetValue(forKey: "leaves").remove(a); XCTAssertEqual(ear.take(), ["leaves 3 {a} -"]); XCTAssertNil(a.tree)
        for n in ["1", "2"] { let r = NSEntityDescription.insertNewObject(forEntityName: "Row", into: x) as! RowOfTree; r.name = n; r.tree = t }
        XCTAssertEqual(ear.take(), ["rows 2 - (1) at [0]", "rows 2 - (2) at [1]"])
        (t.rows!.firstObject as! RowOfTree).tree = nil; XCTAssertEqual(ear.take(), ["rows 3 (1) - at [0]"])
    }
    func testARelationshipIsFetchedWhenItIsAsked() throws {
        let c = try coordinator(model()), x = context(c), t = tree("t", in: x); leaf("a", in: x).tree = t; leaf("b", in: x).tree = t; try x.save(); x.reset()
        let r = NSFetchRequest<Tree>(entityName: "Tree"), u = try x.fetch(r)[0], set = u.leaves!
        XCTAssertTrue(u.hasFault(forRelationshipNamed: "leaves")); XCTAssertEqual(u.objectIDs(forRelationshipNamed: "leaves").count, 2); XCTAssertTrue(u.hasFault(forRelationshipNamed: "leaves"))
        XCTAssertTrue("\(set)".hasPrefix("Relationship 'leaves' fault on managed object"), "\(set)")
        XCTAssertEqual(set.count, 2); XCTAssertFalse(u.hasFault(forRelationshipNamed: "leaves"))
        x.reset(); r.relationshipKeyPathsForPrefetching = ["leaves"]; r.returnsObjectsAsFaults = false
        XCTAssertFalse(try x.fetch(r)[0].hasFault(forRelationshipNamed: "leaves"))
    }
    /// There may be one of a name. Who merges keeps what was there, who overwrites puts the new one in its place.
    func testOneOfANameStays() throws {
        for (policy, old, new, there) in [(NSMergePolicy.mergeByPropertyObjectTrump, 2, 0, 2), (.mergeByPropertyStoreTrump, 1, 0, 1), (.overwrite, 0, 2, 2), (.rollback, 1, 0, 1)] as [(NSMergePolicy, Int64, Int64, Int64)] {
            let c = try coordinator(model(unique: true)), x = context(c); x.mergePolicy = policy
            let a = leaf("a", 1, in: x); a.tree = tree("t", in: x); try x.save()
            let b = leaf("a", 2, in: x); try x.save()
            XCTAssertEqual([a.width, b.width], [old, new], "\(policy.mergeType)")
            XCTAssertEqual([a, b].map { $0.managedObjectContext == nil }, [old == 0, new == 0])
            let all = try context(c).fetch(NSFetchRequest<Leaf>(entityName: "Leaf"))
            XCTAssertEqual(all.map(\.width), [there]); XCTAssertEqual(all[0].tree?.name, there == 2 ? nil : "t")
        }
        let x = context(try coordinator(model(unique: true))); _ = (leaf("z", 1, in: x), leaf("z", 2, in: x))
        XCTAssertThrowsError(try x.save()) { XCTAssertEqual(($0 as NSError).code, NSManagedObjectConstraintMergeError) }
    }
    /// A store in a file compares as a database does: nothing is neither the same as a value nor another one.
    func testADatabaseKnowsNothingOfNothing() throws {
        let x = context(try coordinator(model())); for (i, n) in ["apple", "Ärger", nil, "Zebra"].enumerated() { _ = leaf(n, Int64(i), in: x) }; try x.save()
        func names(_ f: String) throws -> [String] { let r = NSFetchRequest<Leaf>(entityName: "Leaf"); r.predicate = NSPredicate(format: f); return try x.fetch(r).map { $0.name ?? "nil" }.sorted() }
        XCTAssertEqual(try names("name != 'apple'"), ["Zebra", "Ärger"]); XCTAssertEqual(try names("NOT (name == 'apple')"), ["Zebra", "Ärger"])
        XCTAssertEqual(try names("name != nil"), ["Zebra", "apple", "Ärger"]); XCTAssertEqual(try names("name == nil"), ["nil"])
        XCTAssertEqual(try names("name CONTAINS ''"), []); XCTAssertEqual(try names("width == '3'"), ["Zebra"])
        let r = NSFetchRequest<Leaf>(entityName: "Leaf"); r.sortDescriptors = [NSSortDescriptor(key: "name", ascending: true, selector: #selector(NSString.caseInsensitiveCompare(_:)))]
        XCTAssertEqual(try x.fetch(r).map { $0.name ?? "nil" }, ["nil", "apple", "Zebra", "Ärger"])
    }
    func testAFlagKeepsWhatItWasSetTo() throws {
        let x = context(try coordinator(model())), a = leaf("a", in: x)
        a.setValue(2, forKey: "flag"); XCTAssertTrue(a.flag); XCTAssertEqual((a.value(forKey: "flag") as? NSNumber)?.intValue, 2)
    }
    func testAStoreSaysWhatItIs() throws {
        let c = try coordinator(model()), s = c.persistentStores[0]
        XCTAssertEqual(NSStringFromClass(type(of: s)), "NSSQLCore"); XCTAssertEqual((s.metadata[NSStoreModelVersionHashesKey] as? [String: Data])?.keys.sorted(), ["Leaf", "Row", "Tree"])
        let m = NSPersistentStoreCoordinator(managedObjectModel: model()), t = try m.addPersistentStore(ofType: NSInMemoryStoreType, configurationName: nil, at: nil)
        XCTAssertEqual(NSStringFromClass(type(of: t)), "NSMemoryObjectStore"); XCTAssertEqual(t.url?.scheme, "memory")
    }
    /// What becomes of a number that is to be a text has to be said by a mapping model.
    func testAnotherTypeIsNotInferred() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".sqlite")
        try autoreleasepool { let x = context(try coordinator(model(), at: url)); _ = leaf("a", 3, in: x); try x.save() }
        let next = model(width: .stringAttributeType, "0")
        XCTAssertThrowsError(try coordinator(next, at: url, [NSMigratePersistentStoresAutomaticallyOption: true, NSInferMappingModelAutomaticallyOption: true])) { e in
            XCTAssertEqual((e as NSError).code, NSMigrationMissingMappingModelError)
            XCTAssertEqual(((e as NSError).userInfo[NSUnderlyingErrorKey] as? NSError)?.code, NSInferredMappingModelError)
        }
    }
    func testTheHistoryNumbersWhatHappened() throws {
        let c = try coordinator(model(), at: nil, [NSPersistentHistoryTrackingKey: true]), x = context(c)
        let a = leaf("a", in: x); try x.save(); a.name = "b"; _ = leaf("c", in: x); try x.save()
        func all(after t: NSPersistentHistoryToken?) throws -> [String] {
            let h = try (x.execute(NSPersistentHistoryChangeRequest.fetchHistory(after: t)) as? NSPersistentHistoryResult)?.result as? [NSPersistentHistoryTransaction] ?? []
            return h.flatMap { t in t.changes!.map { "\(t.transactionNumber) \($0.changeID) \($0.changeType.rawValue)" } }
        }
        XCTAssertEqual(try all(after: nil), ["1 1 0", "2 2 0", "2 3 1"])
    }
    /// A predicate that is read is what it turned out to be.
    func testAPredicateIsOfTheClassOfWhatItSays() {
        let one = NSPredicate(format: "width > 3"), both = NSPredicate(format: "width > 3 AND name != nil")
        XCTAssertEqual((one as? NSComparisonPredicate)?.leftExpression.keyPath, "width"); XCTAssertEqual((one as? NSComparisonPredicate)?.predicateOperatorType, .greaterThan)
        XCTAssertEqual((both as? NSCompoundPredicate)?.subpredicates.count, 2); XCTAssertNil(both as? NSComparisonPredicate); XCTAssertNil(NSPredicate(value: true) as? NSCompoundPredicate)
        XCTAssertEqual("\(NSPredicate(format: "size == 3")) \(NSPredicate(format: "#size == 3")) \(NSPredicate(format: "a.first == 3")) \(NSPredicate(format: "a[SIZE] == 3"))", "SIZE == 3 #size == 3 a.FIRST == 3 a[SIZE] == 3")
        XCTAssertFalse(NSPredicate(format: "size == 3").evaluate(with: ["size": 3])); XCTAssertTrue(NSPredicate(format: "%K == 3", "size").evaluate(with: ["size": 3]))
    }
}
