import CoreData
import XCTest

/// Persistent stores of an app's own: one that is a file of its own kind, and one that is asked for each thing.
final class OwnStoreTests: XCTestCase {
    private func model() -> NSManagedObjectModel {
        func attribute(_ n: String, _ t: NSAttributeType) -> NSAttributeDescription { let a = NSAttributeDescription(); (a.name, a.attributeType, a.isOptional) = (n, t, true); return a }
        let shelf = NSEntityDescription(), book = NSEntityDescription(), books = NSRelationshipDescription(), home = NSRelationshipDescription()
        (shelf.name, book.name) = ("Shelf", "Book")
        (books.name, books.destinationEntity, books.maxCount, books.deleteRule, books.isOptional) = ("books", book, 0, .cascadeDeleteRule, true)
        (home.name, home.destinationEntity, home.maxCount, home.deleteRule, home.isOptional) = ("home", shelf, 1, .nullifyDeleteRule, true)
        (books.inverseRelationship, home.inverseRelationship) = (home, books)
        shelf.properties = [attribute("name", .stringAttributeType), books]
        book.properties = [attribute("title", .stringAttributeType), attribute("pages", .integer64AttributeType), home]
        let m = NSManagedObjectModel()
        m.entities = [shelf, book]
        return m
    }
    private func context(_ type: String, _ c: AnyClass, _ u: URL) throws -> NSManagedObjectContext {
        NSPersistentStoreCoordinator.registerStoreClass(c, type: .init(rawValue: type))
        let root = NSPersistentStoreCoordinator(managedObjectModel: model())
        try root.addPersistentStore(type: .init(rawValue: type), at: u)
        let c = NSManagedObjectContext(concurrencyType: .mainQueueConcurrencyType)
        c.persistentStoreCoordinator = root
        return c
    }
    private func all(_ c: NSManagedObjectContext, _ e: String, _ f: (NSFetchRequest<NSManagedObject>) -> Void = { _ in }) throws -> [NSManagedObject] { let r = NSFetchRequest<NSManagedObject>(entityName: e); f(r); return try c.fetch(r) }
    private func put(_ c: NSManagedObjectContext, _ e: String, _ v: [String: Any]) -> NSManagedObject { let o = NSEntityDescription.insertNewObject(forEntityName: e, into: c); o.setValuesForKeys(v); return o }

    // MARK: A file of an app's own kind

    final class Notes: NSAtomicStore, @unchecked Sendable {
        private var about: [String: Any] = [NSStoreUUIDKey: "NOTES", NSStoreTypeKey: "Notes"]
        override var type: String { "Notes" }
        override var metadata: [String: Any]! { get { about } set { about = newValue } }
        private func keep(_ n: NSAtomicStoreCacheNode, _ o: NSManagedObject) {
            for (k, p) in o.entity.propertiesByName {
                let v = o.value(forKey: k)
                if p is NSAttributeDescription { n.setValue(v, forKey: k) } else if let one = v as? NSManagedObject { n.setValue(cacheNode(for: one.objectID), forKey: k) } else if v is NSSet || v == nil { n.setValue(nil, forKey: k) }
            }
        }
        override func load() throws {
            let d = try Data(contentsOf: url!)
            guard !d.isEmpty, let rows = try JSONSerialization.jsonObject(with: d) as? [[String: Any]], let m = persistentStoreCoordinator?.managedObjectModel else { return }
            func node(_ r: [String: Any]) -> NSAtomicStoreCacheNode {
                let i = objectID(for: m.entitiesByName[r["entity"] as! String]!, withReferenceObject: r["id"] as! String)
                if let n = cacheNode(for: i) { return n }
                let n = NSAtomicStoreCacheNode(objectID: i)
                addCacheNodes([n])
                return n
            }
            for r in rows {
                let n = node(r)
                for (k, v) in r["values"] as! [String: Any] { n.setValue(v, forKey: k) }
                if let h = r["home"] as? String, let to = rows.first(where: { $0["id"] as? String == h }) { n.setValue(node(to), forKey: "home") }
            }
        }
        override func newReferenceObject(for o: NSManagedObject) -> Any { UUID().uuidString }
        override func newCacheNode(for o: NSManagedObject) -> NSAtomicStoreCacheNode { let n = NSAtomicStoreCacheNode(objectID: o.objectID); keep(n, o); return n }
        override func updateCacheNode(_ n: NSAtomicStoreCacheNode, from o: NSManagedObject) { keep(n, o) }
        override func save() throws {
            let rows = cacheNodes().map { n -> [String: Any] in
                var r: [String: Any] = ["entity": n.objectID.entity.name!, "id": referenceObject(for: n.objectID)], v: [String: Any] = [:]
                for k in n.objectID.entity.attributesByName.keys { v[k] = n.value(forKey: k) }
                r["values"] = v
                r["home"] = (n.value(forKey: "home") as? NSAtomicStoreCacheNode).map { referenceObject(for: $0.objectID) }
                return r
            }
            try JSONSerialization.data(withJSONObject: rows).write(to: url!)
        }
    }
    func testAFileOfAnAppsOwnKind() throws {
        let u = FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID().uuidString).notes")
        try Data().write(to: u)
        defer { try? FileManager.default.removeItem(at: u) }
        do {
            let c = try context("Notes", Notes.self, u), s = put(c, "Shelf", ["name": "Novels"])
            for (i, t) in ["Emma", "Middlemarch", "Persuasion"].enumerated() { _ = put(c, "Book", ["title": t, "pages": 100 * (i + 1), "home": s]) }
            try c.save()
            XCTAssertFalse(s.objectID.isTemporaryID)
            XCTAssertEqual(s.objectID.uriRepresentation().host, "NOTES")
            try all(c, "Book") { $0.predicate = NSPredicate(format: "title == 'Emma'") }.forEach(c.delete)
            try all(c, "Book") { $0.predicate = NSPredicate(format: "title == 'Persuasion'") }.first?.setValue(7, forKey: "pages")
            try c.save()
        }
        let c = try context("Notes", Notes.self, u)
        let books = try all(c, "Book") { $0.sortDescriptors = [NSSortDescriptor(key: "pages", ascending: true)] }
        XCTAssertEqual(books.map { $0.value(forKey: "title") as? String }, ["Persuasion", "Middlemarch"])
        XCTAssertEqual((books[0].value(forKey: "home") as? NSManagedObject)?.value(forKey: "name") as? String, "Novels")
        let shelf = try XCTUnwrap(all(c, "Shelf") { $0.predicate = NSPredicate(format: "ANY books.pages > 100") }.first)
        XCTAssertEqual((shelf.value(forKey: "books") as? Set<NSManagedObject>)?.count, 2)
        XCTAssertEqual(c.persistentStoreCoordinator?.managedObjectID(forURIRepresentation: books[0].objectID.uriRepresentation()), books[0].objectID)
    }

    // MARK: One that is asked for each thing

    final class Far: NSIncrementalStore, @unchecked Sendable {
        nonisolated(unsafe) static var rows: [String: [String: [String: Any]]] = [:], asked: [String] = []
        override func loadMetadata() throws { metadata = [NSStoreUUIDKey: "FAR", NSStoreTypeKey: "Far"] }
        private func values(_ o: NSManagedObject) -> [String: Any] {
            var v: [String: Any] = [:]
            for (k, p) in o.entity.propertiesByName { if p is NSAttributeDescription { v[k] = o.value(forKey: k) } else if let one = o.value(forKey: k) as? NSManagedObject { v[k] = referenceObject(for: one.objectID) } }
            return v
        }
        override func execute(_ r: NSPersistentStoreRequest, with c: NSManagedObjectContext?) throws -> Any {
            if let r = r as? NSSaveChangesRequest {
                Self.asked.append("save \(r.insertedObjects?.count ?? 0) \(r.updatedObjects?.count ?? 0) \(r.deletedObjects?.count ?? 0)")
                for o in (r.insertedObjects ?? []).union(r.updatedObjects ?? []) { Self.rows[o.entity.name!, default: [:]]["\(referenceObject(for: o.objectID))"] = values(o) }
                for o in r.deletedObjects ?? [] { Self.rows[o.entity.name!]?["\(referenceObject(for: o.objectID))"] = nil }
                return []
            }
            guard r.requestType == .fetchRequestType, let f = r as? NSFetchRequest<any NSFetchRequestResult>, let e = f.entity else { throw CocoaError(.featureUnsupported) }
            Self.asked.append("fetch \(e.name!)\(f.predicate.map { " \($0)" } ?? "")")
            let found = (Self.rows[e.name!] ?? [:]).filter { f.predicate?.evaluate(with: $0.value) ?? true }.sorted { $0.key < $1.key }.map(\.key)
            if f.resultType == .countResultType { return [NSNumber(value: found.count)] }
            let ids = found.map { newObjectID(for: e, referenceObject: $0) }
            return f.resultType == .managedObjectIDResultType ? ids : ids.map { c!.object(with: $0) }
        }
        override func newValuesForObject(with i: NSManagedObjectID, with c: NSManagedObjectContext) throws -> NSIncrementalStoreNode {
            let k = "\(referenceObject(for: i))"
            Self.asked.append("values \(k)")
            guard var v = Self.rows[i.entity.name!]?[k] else { throw CocoaError(.coreData) }
            if let h = v["home"] { v["home"] = newObjectID(for: i.entity.relationshipsByName["home"]!.destinationEntity!, referenceObject: h) }
            return NSIncrementalStoreNode(objectID: i, withValues: v, version: 1)
        }
        override func newValue(forRelationship r: NSRelationshipDescription, forObjectWith i: NSManagedObjectID, with c: NSManagedObjectContext?) throws -> Any {
            let k = "\(referenceObject(for: i))"
            if !r.isToMany { return NSNull() }
            Self.asked.append("\(r.name) \(k)")
            return (Self.rows["Book"] ?? [:]).filter { "\($0.value["home"] ?? "")" == k }.keys.sorted().map { newObjectID(for: r.destinationEntity!, referenceObject: $0) }
        }
        override func obtainPermanentIDs(for all: [NSManagedObject]) throws -> [NSManagedObjectID] { all.map { newObjectID(for: $0.entity, referenceObject: "\($0.entity.name!.first!)\($0.value(forKey: $0.entity.name == "Book" ? "title" : "name")!)") } }
    }
    func testOneThatIsAskedForEachThing() throws {
        (Far.rows, Far.asked) = ([:], [])
        let u = URL(string: "far://somewhere")!
        let c = try context("Far", Far.self, u), s = put(c, "Shelf", ["name": "Novels"])
        for (i, t) in ["Emma", "Persuasion"].enumerated() { _ = put(c, "Book", ["title": t, "pages": 100 * (i + 1), "home": s]) }
        try c.save()
        XCTAssertEqual(Far.asked, ["save 3 0 0"])
        XCTAssertEqual(s.objectID.uriRepresentation().absoluteString, "x-coredata://FAR/Shelf/pSNovels")
        XCTAssertEqual(Far.rows["Book"]?.keys.sorted(), ["BEmma", "BPersuasion"])

        let other = try context("Far", Far.self, u)
        Far.asked = []
        let found = try all(other, "Book") { $0.predicate = NSPredicate(format: "pages > 100") }
        XCTAssertEqual(Far.asked, ["fetch Book pages > 100"])
        XCTAssertTrue(found[0].isFault)
        XCTAssertEqual(found.map { $0.value(forKey: "title") as? String }, ["Persuasion"])
        XCTAssertEqual(Far.asked.last, "values BPersuasion")
        let home = try XCTUnwrap(found[0].value(forKey: "home") as? NSManagedObject)
        XCTAssertEqual(home.value(forKey: "name") as? String, "Novels")
        XCTAssertEqual((home.value(forKey: "books") as? Set<NSManagedObject>)?.count, 2)
        XCTAssertTrue(Far.asked.contains("books SNovels"))

        found[0].setValue("Evelina", forKey: "title")
        try other.delete(XCTUnwrap(all(other, "Book") { $0.predicate = NSPredicate(format: "title == 'Emma'") }.first))
        Far.asked = []
        try other.save()
        XCTAssertEqual(Far.asked.last, "save 0 2 1")
        XCTAssertEqual(Far.rows["Book"]?["BPersuasion"]?["title"] as? String, "Evelina")
        XCTAssertNil(Far.rows["Book"]?["BEmma"])
        XCTAssertEqual(try other.count(for: NSFetchRequest<NSManagedObject>(entityName: "Book")), 1)
    }
    func testAKindThatNobodyKnows() {
        let root = NSPersistentStoreCoordinator(managedObjectModel: model())
        XCTAssertThrowsError(try root.addPersistentStore(ofType: "Nobody's", configurationName: nil, at: URL(fileURLWithPath: "/dev/null"))) { XCTAssertEqual(($0 as NSError).code, NSPersistentStoreInvalidTypeError) }
    }

    /// A class of Objective-C's doesn't know what it is generic over, so that no cast finds fault with it.
    func testNobodyKnowsWhatItIsGenericOver() {
        let c = NSCache<NSString, NSNumber>()
        c.setObject(1, forKey: "one")
        let any: Any = c, other = any as? NSCache<NSString, NSString>, r: Any = NSFetchRequest<NSManagedObject>(entityName: "Note")
        XCTAssertTrue(other === c)
        XCTAssertNotNil(r as? NSFetchRequest<any NSFetchRequestResult>); XCTAssertTrue(r is NSFetchRequest<NSDictionary>); XCTAssertFalse(any is NSFetchRequest<NSDictionary>)
    }
}
