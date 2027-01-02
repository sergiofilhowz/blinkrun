import CoreData
import SwiftData
import SwiftUI
import XCTest

@Model final class Track {
    var name: String
    var album: String
    var number: Int
    @Relationship(deleteRule: .cascade, inverse: \Remark.track) var remarks: [Remark] = []
    init(_ name: String, _ album: String, _ number: Int) { (self.name, self.album, self.number) = (name, album, number) }
}
@Model final class Remark {
    var text: String
    var track: Track?
    init(_ text: String) { self.text = text }
}

/// A store of an app's own that keeps everything in one dictionary and can't sort
final class Drawer: DataStore {
    struct Configuration: DataStoreConfiguration {
        typealias Store = Drawer
        var name: String, schema: Schema?
        static func == (a: Self, b: Self) -> Bool { a.name == b.name }
        func hash(into h: inout Hasher) { h.combine(name) }
    }
    typealias Snapshot = DefaultSnapshot
    let configuration: Configuration, schema: Schema, identifier: String
    nonisolated(unsafe) static var kept: [PersistentIdentifier: DefaultSnapshot] = [:], log: [String] = [], next = 1
    init(_ c: Configuration, migrationPlan: (any SchemaMigrationPlan.Type)?) throws { (configuration, schema, identifier) = (c, c.schema!, c.name) }
    func fetch<T: PersistentModel>(_ r: DataStoreFetchRequest<T>) throws -> DataStoreFetchResult<T, DefaultSnapshot> {
        if r.descriptor.predicate != nil { Self.log.append("no filter"); throw DataStoreError.preferInMemoryFilter }
        if !r.descriptor.sortBy.isEmpty { Self.log.append("no sort"); throw DataStoreError.preferInMemorySort }
        Self.log.append("fetch")
        return DataStoreFetchResult(descriptor: r.descriptor, fetchedSnapshots: Self.kept.values.filter { $0.persistentIdentifier.entityName == Schema.entityName(for: T.self) })
    }
    func save(_ r: DataStoreSaveChangesRequest<DefaultSnapshot>) throws -> DataStoreSaveChangesResult<DefaultSnapshot> {
        Self.log.append("save \(r.inserted.count) \(r.updated.count) \(r.deleted.count) by \(r.editingState.author ?? "nobody")")
        var names: [PersistentIdentifier: PersistentIdentifier] = [:]
        for s in r.inserted { names[s.persistentIdentifier] = try .identifier(for: identifier, entityName: s.persistentIdentifier.entityName, primaryKey: Self.next); Self.next += 1 }
        for s in r.inserted { let i = names[s.persistentIdentifier]!; Self.kept[i] = s.copy(persistentIdentifier: i, remappedIdentifiers: names) }
        for s in r.updated { Self.kept[s.persistentIdentifier] = s }
        for s in r.deleted { Self.kept[s.persistentIdentifier] = nil }
        return DataStoreSaveChangesResult(for: identifier, remappedIdentifiers: names)
    }
}

/// SwiftData's lists for who isn't a view, lists in sections, and stores of an app's own
final class SwiftDataNamesTests: XCTestCase {
    private func container() throws -> ModelContainer { try ModelContainer(for: Track.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true)) }
    @MainActor private func fill(_ c: ModelContext) { for (n, a, i) in [("Blue", "Sea", 2), ("Green", "Wood", 1), ("Deep", "Sea", 1), ("Moss", "Wood", 2)] { c.insert(Track(n, a, i)) } }

    /// The way that articles and packages (SwiftDataKit) show to what is below, which no name leads to
    @MainActor func testCoreDataBelow() throws {
        func part(_ n: String, of x: Any) -> Any? { Mirror(reflecting: x).children.first { $0.label == n }?.value }
        let c = try container(), view = ModelContext(c)
        fill(view)
        try view.save()
        let core = try XCTUnwrap(part("_nsContext", of: view) as? NSManagedObjectContext), t = try XCTUnwrap(try view.fetch(FetchDescriptor<Track>(predicate: #Predicate { $0.name == "Blue" })).first)
        XCTAssertEqual(try core.count(for: NSFetchRequest<NSFetchRequestResult>(entityName: "Track")), 4)
        let id = try XCTUnwrap(part("managedObjectID", of: try XCTUnwrap(part("implementation", of: t.persistentModelID))) as? NSManagedObjectID)
        XCTAssertEqual(try core.existingObject(with: id).value(forKey: "name") as? String, "Blue")
        XCTAssertEqual((part("_managedObject", of: t.persistentBackingData) as? NSManagedObject)?.objectID, id)
    }

    @MainActor func testAStoreOfItsOwn() throws {
        (Drawer.kept, Drawer.log, Drawer.next) = ([:], [], 1)
        let c = try ModelContainer(for: Track.self, configurations: Drawer.Configuration(name: "my drawer/1", schema: nil)), view = ModelContext(c)
        XCTAssertEqual(c.configurationName(forStoreIdentifier: "my drawer/1"), "my drawer/1")
        view.author = "me"
        fill(view)
        let a = Track("Loud", "City", 1), r = Remark("too loud")
        view.insert(a)
        a.remarks.append(r)
        XCTAssertTrue(a.persistentModelID.isTemporary)
        try view.save()
        XCTAssertFalse(a.persistentModelID.isTemporary)
        XCTAssertEqual(Drawer.kept.count, 6)

        let other = ModelContext(c)
        let found = try other.fetch(FetchDescriptor<Track>(predicate: #Predicate { $0.number == 1 }, sortBy: [SortDescriptor(\.name)]))
        XCTAssertEqual(found.map(\.name), ["Deep", "Green", "Loud"])
        XCTAssertEqual(found.last?.remarks.map(\.text), ["too loud"])
        XCTAssertEqual(found.last?.remarks.first?.track?.name, "Loud")
        XCTAssertEqual(found.last?.persistentModelID, a.persistentModelID)
        XCTAssertEqual(try other.fetchCount(FetchDescriptor<Track>()), 5)
        other.insert(Track("Mild", "Sea", 9))
        XCTAssertEqual(try other.fetchCount(FetchDescriptor<Track>()), 6, "what waits is counted too")
        other.rollback()
        found[0].name = "Deeper"
        other.delete(found[2])
        try other.save()
        XCTAssertEqual(try ModelContext(c).fetch(FetchDescriptor<Track>(sortBy: [SortDescriptor(\.name)])).map(\.name), ["Blue", "Deeper", "Green", "Moss"])
        XCTAssertEqual(Drawer.kept.count, 4, "the remark goes along with its track")
        XCTAssertEqual(Drawer.log.filter { $0.hasPrefix("save") }, ["save 6 0 0 by me", "save 0 1 2 by nobody"])
    }
    @MainActor func testASnapshotAsText() throws {
        (Drawer.kept, Drawer.log, Drawer.next) = ([:], [], 1)
        let c = try ModelContainer(for: Track.self, configurations: Drawer.Configuration(name: "text", schema: nil)), view = ModelContext(c), t = Track("Blue", "Sea", 2)
        view.insert(t)
        t.remarks.append(Remark("wide"))
        try view.save()
        let s = try XCTUnwrap(Drawer.kept[t.persistentModelID]), back = try JSONDecoder().decode(DefaultSnapshot.self, from: JSONEncoder().encode(s))
        XCTAssertEqual(back.persistentIdentifier, t.persistentModelID)
        Drawer.kept[t.persistentModelID] = back
        let found = try XCTUnwrap(ModelContext(c).fetch(FetchDescriptor<Track>()).first)
        XCTAssertEqual(found.name, "Blue"); XCTAssertEqual(found.number, 2); XCTAssertEqual(found.remarks.map(\.text), ["wide"])
    }
    @MainActor func testTheFirmsOwnStore() throws {
        struct Ours: DataStoreConfiguration { typealias Store = Passing; var name = "ours", schema: Schema?; static func == (a: Self, b: Self) -> Bool { a.name == b.name }; func hash(into h: inout Hasher) { h.combine(name) } }
        final class Passing: DataStore {
            typealias Configuration = Ours; typealias Snapshot = DefaultSnapshot
            let configuration: Ours, schema: Schema, identifier: String, below: DefaultStore
            init(_ c: Ours, migrationPlan p: (any SchemaMigrationPlan.Type)?) throws { (configuration, schema) = (c, c.schema!); below = try DefaultStore(ModelConfiguration(schema: c.schema!, isStoredInMemoryOnly: true), migrationPlan: p); identifier = below.identifier }
            func fetch<T: PersistentModel>(_ r: DataStoreFetchRequest<T>) throws -> DataStoreFetchResult<T, DefaultSnapshot> { try below.fetch(r) }
            func save(_ r: DataStoreSaveChangesRequest<DefaultSnapshot>) throws -> DataStoreSaveChangesResult<DefaultSnapshot> { try below.save(r) }
        }
        let c = try ModelContainer(for: Track.self, configurations: Ours()), view = ModelContext(c)
        fill(view)
        try view.save()
        let other = ModelContext(c), all = try other.fetch(FetchDescriptor<Track>(predicate: #Predicate { $0.album == "Sea" }, sortBy: [SortDescriptor(\.number)]))
        XCTAssertEqual(all.map(\.name), ["Deep", "Blue"])
        all[0].remarks.append(Remark("dark"))
        all[0].number = 7
        try other.save()
        let again = try ModelContext(c).fetch(FetchDescriptor<Track>(predicate: #Predicate { $0.number == 7 }))
        XCTAssertEqual(again.map(\.name), ["Deep"]); XCTAssertEqual(again.first?.remarks.map(\.text), ["dark"])
    }
    func testWhatAStoreCallsThem() throws {
        let i = try PersistentIdentifier.identifier(for: "some store/1", entityName: "Track", primaryKey: "a b"), j = try PersistentIdentifier.identifier(for: "some store/1", entityName: "Track", primaryKey: "a b")
        XCTAssertEqual(i, j); XCTAssertEqual(i.entityName, "Track"); XCTAssertEqual(i.storeIdentifier, "some store/1"); XCTAssertFalse(i.isTemporary)
        XCTAssertNotEqual(i, try .identifier(for: "some store/1", entityName: "Track", primaryKey: "a c"))
        XCTAssertEqual(try JSONDecoder().decode(PersistentIdentifier.self, from: JSONEncoder().encode(i)), i)
        func caught(_ e: any Error) -> Bool { if case SwiftDataError.unsupportedPredicate = e { return true }; return false }
        XCTAssertTrue(caught(SwiftDataError.unsupportedPredicate)); XCTAssertFalse(caught(SwiftDataError.unknownSchema))
    }
    func testAModelForCoreData() throws {
        let m = try XCTUnwrap(NSManagedObjectModel.makeManagedObjectModel(for: [Track.self]))
        XCTAssertEqual(m.entities.compactMap(\.name).sorted(), ["Remark", "Track"])
        XCTAssertEqual(m.entitiesByName["Track"]?.attributesByName.keys.sorted(), ["album", "name", "number"])
    }

    @available(iOS 27, *) @MainActor func testAListForWhoIsntAView() throws {
        let c = try container(), view = c.mainContext
        fill(view)
        let o = try ResultsObserver<Track, String>(sortBy: [SortDescriptor(\.number)], sectionBy: \.album, modelContext: view)
        XCTAssertEqual(o.sections?.sectionTitles, ["Sea", "Wood"])
        XCTAssertEqual(o.results.map(\.name), ["Deep", "Blue", "Green", "Moss"])
        XCTAssertEqual(o.element(at: IndexPath(indexes: [1, 1]))?.name, "Moss")
        XCTAssertEqual(o.indexPath(for: o.results[1]), IndexPath(indexes: [0, 1]))
        XCTAssertNil(o.element(at: IndexPath(indexes: [2, 0])))
        nonisolated(unsafe) var told = 0
        withObservationTracking { _ = o.results } onChange: { told += 1 }
        view.insert(Track("Loud", "City", 1))
        view.processPendingChanges()
        XCTAssertEqual(told, 1)
        XCTAssertEqual(o.sections?.sectionTitles, ["City", "Sea", "Wood"]); XCTAssertEqual(o.sections?[sectionTitle: "Sea"]?.count, 2)
        o.filterBy = #Predicate { $0.number == 2 }
        XCTAssertEqual(o.results.map(\.name), ["Blue", "Moss"])
        let plain = try ResultsObserver<Track, Never>(sortBy: [SortDescriptor(\.name, order: .reverse)], modelContext: view)
        XCTAssertNil(plain.sections); XCTAssertEqual(plain.results.first?.name, "Moss")
        try view.save()
        let names = try view.fetch(FetchDescriptor<Track>(sortBy: [SortDescriptor(\.persistentModelID)])).map(\.name)
        XCTAssertEqual(names, try view.fetch(FetchDescriptor<Track>(sortBy: [SortDescriptor(\.persistentModelID, order: .reverse)])).reversed().map(\.name))
    }
    @available(iOS 27, *) @MainActor func testWhatOthersHaveDone() async throws {
        let u = FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID().uuidString).store"), c = try ModelContainer(for: Track.self, configurations: ModelConfiguration(url: u))
        let all = try HistoryObserver(modelContainer: c), mine = try HistoryObserver(authors: ["me"], modelContainer: c), remarks = try HistoryObserver(observedModels: [Remark.self], modelContainer: c)
        let other = ModelContext(c)
        other.author = "you"
        other.insert(Track("Blue", "Sea", 2))
        try other.save()
        for _ in 0..<100 where all.eventCounter == 0 { try await Task.sleep(for: .milliseconds(20)) }
        XCTAssertEqual(all.eventCounter, 1); XCTAssertEqual(mine.eventCounter, 0); XCTAssertEqual(remarks.eventCounter, 0)
        other.author = "me"
        other.insert(Remark("wide"))
        try other.save()
        for _ in 0..<100 where mine.eventCounter == 0 || remarks.eventCounter == 0 { try await Task.sleep(for: .milliseconds(20)) }
        XCTAssertEqual(mine.eventCounter, 1); XCTAssertEqual(remarks.eventCounter, 1)
    }
    @available(iOS 27, *) private struct Albums: View {
        @Query(sort: \Track.number, sectionBy: \.album) var albums: SectionedResults<Track, String>
        let seen: ([String]) -> Void
        var body: some View {
            let _ = seen(albums.map { "\($0.title): \($0.map(\.name).joined(separator: " "))" })
            List { ForEach(albums) { a in Section(a.title) { ForEach(a) { Text($0.name) } } } }
        }
    }
    @available(iOS 27, *) @MainActor func testAQueryInSections() async throws {
        let c = try container()
        fill(c.mainContext)
        nonisolated(unsafe) var last: [String] = []
        let w = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        w.rootViewController = UIHostingController(rootView: Albums { last = $0 }.modelContainer(c))
        w.isHidden = false
        w.layoutIfNeeded()
        XCTAssertEqual(last, ["Sea: Deep Blue", "Wood: Green Moss"])
        c.mainContext.insert(Track("Loud", "City", 1))
        for _ in 0..<100 where last.count < 3 { try await Task.sleep(for: .milliseconds(20)) }
        XCTAssertEqual(last, ["City: Loud", "Sea: Deep Blue", "Wood: Green Moss"])
    }

    private func name<T: Identifiable>(_ t: T) -> T.ID { t.id }
    @MainActor func testWhatIsComparedAndWrittenDown() throws {
        func ask(_ n: Int, _ f: (inout FetchDescriptor<Track>) -> Void = { _ in }) -> FetchDescriptor<Track> { var d = FetchDescriptor<Track>(sortBy: [SortDescriptor(\.name)]); d.fetchLimit = n; f(&d); return d }
        XCTAssertEqual(ask(1), ask(1))
        XCTAssertNotEqual(ask(1), ask(2))
        XCTAssertNotEqual(ask(1), ask(1) { $0.sortBy = [] })
        let one = ask(1) { $0.predicate = #Predicate { $0.number > 1 } }
        XCTAssertFalse(one == one, "no two that have a condition are the same, not even one and itself")

        let u = Schema.Unique<Track>([\.name], [\.name, \.album]), i = Schema.Index<Track>([\.name], [\.album, \.name])
        XCTAssertEqual(try JSONDecoder().decode(Schema.Unique<Track>.self, from: JSONEncoder().encode(u)).constraints, [[\.name], [\.name, \.album]])
        XCTAssertEqual(try JSONDecoder().decode(Schema.Index<Track>.self, from: JSONEncoder().encode(i)).indices.count, 2)
        XCTAssertEqual(Set([u, Schema.Unique<Track>([\.name], [\.name, \.album])]).count, 1)
        XCTAssertFalse(u == Schema.Unique<Track>([\.name]))
        XCTAssertEqual([u.name, i.name], ["Schema.Unique", "Schema.Index"])
        XCTAssertEqual(u.debugDescription, "Unique - constraints: [[\\Track.name], [\\Track.name, \\Track.album]]")
        XCTAssertEqual(String(decoding: try JSONEncoder().encode(Schema.Index<Track>(.rtree([\.number]))), as: UTF8.self), #"{"indices":[["r-tree","number"]]}"#)

        let x = ModelContext(try ModelContainer(for: Track.self, Remark.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true)))
        x.insert(Track("Blue", "Sea", 1))
        try x.save()
        if let t = try x.fetchHistory(HistoryDescriptor<DefaultHistoryTransaction>()).first { XCTAssertEqual(name(t), t.transactionIdentifier) }
    }
}
