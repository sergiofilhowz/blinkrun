import CloudKit
import CoreData
import CoreSpotlight
import XCTest

/// Core Data together with the search of the phone and with iCloud, and its notifications as messages
final class CoreDataNamesTests: XCTestCase {
    private func container(_ name: String = "Notes") throws -> NSPersistentCloudKitContainer {
        func attribute(_ n: String, _ t: NSAttributeType, _ isFound: Bool) -> NSAttributeDescription { let a = NSAttributeDescription(); (a.name, a.attributeType, a.isOptional, a.isIndexedBySpotlight) = (n, t, true, isFound); return a }
        let note = NSEntityDescription(), m = NSManagedObjectModel()
        note.name = "Note"
        note.properties = [attribute("title", .stringAttributeType, true), attribute("text", .stringAttributeType, true), attribute("secret", .stringAttributeType, false)]
        note.coreSpotlightDisplayNameExpression = NSExpression(forKeyPath: "title")
        m.entities = [note]
        let c = NSPersistentCloudKitContainer(name: name, managedObjectModel: m), d = NSPersistentStoreDescription(url: FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID().uuidString).sqlite"))
        d.setOption(true as NSNumber, forKey: NSPersistentHistoryTrackingKey)
        c.persistentStoreDescriptions = [d]
        var failed: (any Error)?
        c.loadPersistentStores { failed = $1 }
        if let failed { throw failed }
        return c
    }
    @discardableResult private func note(_ t: String, _ c: NSManagedObjectContext) -> NSManagedObject { let o = NSEntityDescription.insertNewObject(forEntityName: "Note", into: c); o.setValue(t, forKey: "title"); o.setValue("about \(t)", forKey: "text"); o.setValue("hush", forKey: "secret"); return o }

    func testWhatIsSavedIsFound() async throws {
        let c = try container(), d = NSCoreDataCoreSpotlightDelegate(forStoreWith: c.persistentStoreDescriptions[0], coordinator: c.persistentStoreCoordinator), view = c.viewContext
        let id = d.domainIdentifier()
        XCTAssertEqual(id, c.persistentStoreCoordinator.persistentStores[0].identifier)
        func found(_ q: String) async throws -> [CSSearchableItem] {
            let x = CSSearchQueryContext(); x.fetchAttributes = ["displayName"]
            var all: [CSSearchableItem] = []
            for try await r in CSSearchQuery(queryString: "domainIdentifier == \"\(id)\" && (\(q))", queryContext: x).results { all.append(r.item) }
            return all
        }
        func next() -> XCTestExpectation { expectation(forNotification: NSCoreDataCoreSpotlightDelegate.indexDidUpdateNotification, object: d) }
        try await MainActor.run { note("One", view); try view.save() }
        var told = next()
        d.startSpotlightIndexing()
        XCTAssertTrue(d.isIndexingEnabled)
        await fulfillment(of: [told], timeout: 10)
        let one = try await found("displayName == \"One\"")
        XCTAssertEqual(one.count, 1)
        XCTAssertEqual(c.persistentStoreCoordinator.managedObjectID(for: try XCTUnwrap(one.first).uniqueIdentifier)?.entity.name, "Note")

        told = next()
        try await MainActor.run { let o = try view.fetch(NSFetchRequest<NSManagedObject>(entityName: "Note"))[0]; o["title"] = "Two"; note("Three", view); try view.save() }
        await fulfillment(of: [told], timeout: 10)
        let names = try await found("displayName == \"*\"").compactMap(\.attributeSet.displayName).sorted(), secret = try await found("** == \"hush\"")
        XCTAssertEqual(names, ["Three", "Two"])
        XCTAssertEqual(secret, [])
        d.stopSpotlightIndexing()
    }
    @MainActor func testMessages() throws {
        let c = try container(), center = NotificationCenter.default
        var saved: [String] = [], ids = 0, changed = 0
        let tokens = [
            center.addObserver(of: c.viewContext, for: NSManagedObjectContext.DidSaveMessage.self) { m in saved += m.inserted.compactMap { $0["title"] as? String } },
            center.addObserver(of: c.viewContext, for: NSManagedObjectContext.DidSaveObjectIDsMessage.self) { ids += $0.insertedIDs.count },
            center.addObserver(of: c.viewContext, for: NSManagedObjectContext.ObjectsDidChangeMessage.self) { changed += $0.inserted.count },
        ]
        note("One", c.viewContext)
        try c.viewContext.save()
        XCTAssertEqual(saved, ["One"]); XCTAssertEqual(ids, 1); XCTAssertEqual(changed, 1)
        tokens.forEach(center.removeObserver)
    }
    @MainActor func testOnlySomeChanges() throws {
        let c = try container(), view = c.viewContext, a = note("One", view)
        note("Two", view)
        try view.save()
        view.delete(a)
        try view.save()
        let r = try XCTUnwrap(NSPersistentHistoryChange.fetchRequest)
        r.predicate = NSPredicate(format: "changeType == %d", NSPersistentHistoryChangeType.delete.rawValue)
        let h = NSPersistentHistoryChangeRequest.fetchHistory(withFetch: r)
        h.resultType = .changesOnly
        let all = try XCTUnwrap((view.execute(h) as? NSPersistentHistoryResult)?.result as? [NSPersistentHistoryChange])
        XCTAssertEqual(all.map(\.changeType), [.delete])
    }
    @MainActor func testNobodyIsSignedIn() async throws {
        let c = try container(), o = note("One", c.viewContext)
        try c.viewContext.save()
        XCTAssertNil(c.record(for: o.objectID)); XCTAssertEqual(try c.fetchShares(in: nil), [])
        do { _ = try await c.share([o], to: nil); XCTFail("nobody is there to share it") } catch { XCTAssertEqual((error as? CKError)?.code, .notAuthenticated) }
        let told = expectation(description: "told")
        c.share([o], to: nil) { ids, share, container, error in XCTAssertNil(share); XCTAssertEqual((error as? CKError)?.code, .notAuthenticated); told.fulfill() }
        await fulfillment(of: [told], timeout: 10)
        let events = try c.viewContext.execute(NSPersistentCloudKitContainerEventRequest.fetchEvents(after: Date.distantPast)) as? NSPersistentCloudKitContainerEventResult
        XCTAssertEqual((events?.result as? [NSPersistentCloudKitContainer.Event])?.count, 0)
        let options = NSPersistentCloudKitContainerOptions(containerIdentifier: "iCloud.example")
        XCTAssertEqual(options.databaseScope, .private)
        options.databaseScope = .shared
        XCTAssertEqual(options.databaseScope, .shared)
    }
    /// What a request is to call is there to be called, for whatever kind of result.
    @MainActor func testWhatARequestCalls() throws {
        let c = try container(), f = NSFetchRequest<NSManagedObject>(entityName: "Note")
        var heard = 0
        let r = NSAsynchronousFetchRequest(fetchRequest: f) { heard += 1 + ($0.finalResult?.count ?? 0) }
        let out = try XCTUnwrap(c.viewContext.execute(r) as? NSAsynchronousFetchResult<NSManagedObject>)
        XCTAssertNotNil(r.completionBlock)
        XCTAssertNil(NSAsynchronousFetchRequest(fetchRequest: f).completionBlock)
        XCTAssertTrue(out.fetchRequest === r)
        let end = Date(timeIntervalSinceNow: 5)
        while heard == 0, Date() < end { RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.01)) }
        XCTAssertEqual(heard, 1)
    }
    /// The key that an app would look by is another word than the one they are under, so they are found as what lies under the error.
    @MainActor func testSeveralErrorsAreUnderTheOne() throws {
        let m = NSManagedObjectModel(), e = NSEntityDescription(), all = ["a", "b"].map { n in let a = NSAttributeDescription(); (a.name, a.attributeType, a.isOptional) = (n, .stringAttributeType, false); return a }
        (e.name, e.properties) = ("Thing", all)
        m.entities = [e]
        let c = NSPersistentStoreCoordinator(managedObjectModel: m), x = NSManagedObjectContext(.mainQueue)
        try c.addPersistentStore(ofType: NSInMemoryStoreType, configurationName: nil, at: nil)
        x.persistentStoreCoordinator = c
        _ = NSEntityDescription.insertNewObject(forEntityName: "Thing", into: x)
        XCTAssertThrowsError(try x.save()) { e in
            XCTAssertNil((e as NSError).userInfo[NSDetailedErrorsKey])
            XCTAssertEqual((e as NSError).underlyingErrors.map { ($0 as NSError).code }, [NSValidationMissingMandatoryPropertyError, NSValidationMissingMandatoryPropertyError])
        }
        x.name = "mine"
        XCTAssertTrue(x.description.hasSuffix(">: mine"), x.description)
        let f = NSFetchRequest<any NSFetchRequestResult>(entityName: "Thing")
        f.fetchLimit = 2
        let b = NSBatchDeleteRequest(fetchRequest: f)
        XCTAssertTrue(b.description.hasSuffix("limit: 2; type: NSManagedObjectIDResultType; includesPropertyValues: NO; includesPendingChanges: NO; ) >"), b.description)
        XCTAssertEqual(f.resultType, .managedObjectResultType)
    }

    func testWhatAModelAndAContextAreBesides() {
        let m = NSManagedObjectModel()
        m.entities = ["B", "A"].map { let e = NSEntityDescription(); e.name = $0; return e }
        var names: [String] = [], all = NSFastEnumerationIterator(m)
        while let e = all.next() { names.append((e as? NSEntityDescription)?.name ?? "") }
        XCTAssertEqual(names.sorted(), ["A", "B"])
        XCTAssertNotEqual(NSManagedObjectContext.ConcurrencyType.mainQueue, .privateQueue)
        XCTAssertEqual(NSManagedObjectContext(.mainQueue).concurrencyType, .mainQueueConcurrencyType)
        let e = NSFetchRequestExpression.expression(forFetch: NSExpression(forConstantValue: NSFetchRequest<NSManagedObject>(entityName: "A")), context: NSExpression(forConstantValue: nil), countOnly: true)
        XCTAssertEqual((e.copy() as? NSFetchRequestExpression)?.isCountOnlyRequest, true)
        XCTAssertFalse(e.copy() as AnyObject === e)
        XCTAssertEqual("\(NSDeleteRule.cascadeDeleteRule)", "NSDeleteRule(rawValue: 2)")
    }
}
