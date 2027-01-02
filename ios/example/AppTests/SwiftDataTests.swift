import SwiftData
import SwiftUI
import XCTest

private enum Cover: String, Codable { case soft, hard }
private struct Size: Codable, Equatable { var width = 1.0, height = 2.0 }
@Model private final class Novelist {
    @Attribute(.unique) var name: String
    @Relationship(deleteRule: .cascade, inverse: \Novel.writer) var novels: [Novel] = []
    init(_ name: String) { self.name = name }
}
@Model private final class Novel {
    var title: String
    var pages: Int = 100
    var price: Double?
    var cover = Cover.soft
    var size: Size = Size()
    var tags: [String] = []
    var writer: Novelist?
    @Transient var opened = 0
    init(_ title: String, _ pages: Int = 100) { self.title = title; self.pages = pages }
}
@Model private final class Chapter {
    var title: String { didSet { if title.count > 5 { title = String(title.prefix(5)) } } }
    var lines: [String] = [] { willSet { before = lines.count } didSet { count = lines.count } }
    var count = 0
    var before = -1
    init(_ title: String) { self.title = title; lines = ["x"] }
}
@available(iOS 26, *) @Model private class Beast {
    var name: String
    var legs: Int = 4
    init(_ name: String) { self.name = name }
}
@available(iOS 26, *) @Model private final class Hound: Beast {
    var barks: Bool = true
    var age: Int = 1
    init(_ name: String, age: Int) { super.init(name); self.age = age }
}
private enum First: VersionedSchema {
    static var versionIdentifier: Schema.Version { Schema.Version(1, 0, 0) }
    static var models: [any PersistentModel.Type] { [Note.self] }
    @Model final class Note { var text: String; init(text: String) { self.text = text } }
}
private enum Second: VersionedSchema {
    static var versionIdentifier: Schema.Version { Schema.Version(2, 0, 0) }
    static var models: [any PersistentModel.Type] { [Note.self] }
    @Model final class Note { @Attribute(originalName: "text") var words: String; var length: Int = 0; init(words: String) { self.words = words } }
}
private enum Plan: SchemaMigrationPlan {
    static var schemas: [any VersionedSchema.Type] { [First.self, Second.self] }
    static var stages: [MigrationStage] { [.custom(fromVersion: First.self, toVersion: Second.self, willMigrate: nil, didMigrate: { c in for n in try c.fetch(FetchDescriptor<Second.Note>()) { n.length = n.words.count }; try c.save() })] }
}
@ModelActor private actor Clerk {
    func write(_ n: Int) throws -> PersistentIdentifier {
        var last: Novel?
        for i in 0..<n { let b = Novel("made \(i)", i); modelContext.insert(b); last = b }
        try modelContext.save()
        return last!.persistentModelID
    }
    var facts: (isOnMain: Bool, saves: Bool) { (Thread.isMainThread, modelContext.autosaveEnabled) }
    func takesItsTurn(_ log: Turns) { log.now += 1; for _ in 0..<1000 { _ = modelContext.hasChanges }; log.most = max(log.most, log.now); log.now -= 1; log.times += 1 }
}
private final class Turns: @unchecked Sendable { var now = 0, most = 0, times = 0 }

/// SwiftData as an app has it: classes with `@Model`, a container in a file, and views that ask with `@Query`
@MainActor final class SwiftDataTests: XCTestCase {
    private var window: UIWindow!, folder: URL!, kept: [ModelContainer] = []
    override func setUp() async throws {
        window = .ofThePhone()
        folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    }
    override func tearDown() async throws { window.isHidden = true; kept = []; try FileManager.default.removeItem(at: folder) }
    /// A context doesn't keep its container: who made it does.
    private func container(_ name: String = "Books") throws -> ModelContainer {
        let k = try ModelContainer(for: Novelist.self, configurations: ModelConfiguration(url: folder.appendingPathComponent(name + ".store")))
        kept.append(k)
        return k
    }

    func testWhatIsSavedIsThereForTheNext() throws {
        let c = try container().mainContext, w = Novelist("Ann"), b = Novel("One", 300)
        c.autosaveEnabled = false
        b.price = 9.5; b.cover = .hard; b.size.width = 7; b.tags = ["x", "y"]; b.opened = 3
        w.novels = [b, Novel("Two")]
        c.insert(w)
        XCTAssertTrue(b.writer === w)
        XCTAssertTrue(b.modelContext === c)
        XCTAssertEqual(c.insertedModelsArray.count, 3)
        try c.save()
        XCTAssertFalse(c.hasChanges)
        let other = ModelContext(try container()), found = try other.fetch(FetchDescriptor<Novel>(sortBy: [SortDescriptor(\.title)]))
        XCTAssertEqual(found.map(\.title), ["One", "Two"])
        XCTAssertEqual([found[0].price, found[1].price], [9.5, nil])
        XCTAssertEqual(found[0].cover, .hard)
        XCTAssertEqual(found[0].size, Size(width: 7, height: 2))
        XCTAssertEqual(found[0].tags, ["x", "y"])
        XCTAssertEqual(found[0].opened, 0)
        XCTAssertEqual(found[0].writer?.name, "Ann")
        XCTAssertEqual(found[0].writer?.novels.count, 2)
    }
    /// What belongs together does so before anybody keeps it.
    func testBothSidesKnowEachOther() {
        let w = Novelist("Ann"), a = Novel("One"), b = Novel("Two")
        w.novels.append(a)
        XCTAssertTrue(a.writer === w)
        b.writer = w
        XCTAssertEqual(w.novels.map(\.title), ["One", "Two"])
        a.writer = nil
        XCTAssertEqual(w.novels.map(\.title), ["Two"])
        XCTAssertFalse(w.hasChanges || a.hasChanges, "nobody is asked to save them")
    }
    /// Two contexts have a model each for the same row. What one saves the other has once it asks again, and who saves last has the last word.
    func testTwoContexts() throws {
        let k = try container(), c = k.mainContext, o = ModelContext(k), b = Novel("One", 1), all = FetchDescriptor<Novel>()
        c.autosaveEnabled = false
        var log: [String] = []
        let seen = [(ModelContext.willSave, "will"), (ModelContext.didSave, "did")].map { n, short in NotificationCenter.default.addObserver(forName: n, object: c, queue: nil) { _ in log.append(short) } }
        defer { for s in seen { NotificationCenter.default.removeObserver(s) } }
        c.insert(b)
        try c.save()
        try c.save()
        XCTAssertEqual(log, ["will", "did", "will"])
        let d = try XCTUnwrap(o.fetch(all).first)
        XCTAssertEqual(d.persistentModelID, b.persistentModelID)
        XCTAssertNotEqual(d, b, "the same row, but not the same model")
        d.pages = 2
        try o.save()
        XCTAssertEqual(b.pages, 1)
        XCTAssertEqual(try c.fetch(all).map(\.pages), [2])
        XCTAssertEqual(b.pages, 2)
        d.pages = 3
        try o.save()
        b.price = 9
        try c.save()
        let third = ModelContext(k)
        XCTAssertEqual(try third.fetch(all).map { [Double($0.pages), $0.price ?? 0] }, [[2, 9]], "all of it, also what it didn't change")
    }

    func testAFetchAsksTheStore() throws {
        let c = try container().mainContext, limit = 150
        c.autosaveEnabled = false
        for i in 1...6 { let b = Novel("n\(i)", i * 50); c.insert(b); if i > 4 { b.writer = Novelist("w\(i)") }; if i % 2 == 0 { b.price = Double(i) } }
        try c.save()
        func titles(_ p: Predicate<Novel>) throws -> [String] { try c.fetch(FetchDescriptor(predicate: p, sortBy: [SortDescriptor(\.title)])).map(\.title) }
        XCTAssertEqual(try titles(#Predicate { $0.pages > limit }), ["n4", "n5", "n6"])
        XCTAssertEqual(try titles(#Predicate { $0.writer?.name == "w5" }), ["n5"])
        XCTAssertEqual(try titles(#Predicate { ($0.price ?? 0) > 3 && $0.title != "n6" }), ["n4"])
        XCTAssertEqual(try c.fetchCount(FetchDescriptor<Novelist>(predicate: #Predicate { $0.novels.contains { $0.pages == 300 } })), 1)
        var d = FetchDescriptor<Novel>(sortBy: [SortDescriptor(\.pages, order: .reverse)])
        (d.fetchLimit, d.fetchOffset) = (2, 1)
        XCTAssertEqual(try c.fetch(d).map(\.title), ["n5", "n4"])
        try c.delete(model: Novel.self, where: #Predicate { $0.pages <= limit })
        try c.save()
        XCTAssertEqual(try c.fetchCount(FetchDescriptor<Novel>()), 3)
    }
    func testWhoWatchesAVariableHears() {
        let c = Chapter("The beginning")
        XCTAssertEqual(c.title, "The beginning")
        XCTAssertEqual(c.count, 0)
        c.title = "The end"
        c.lines.append("y")
        XCTAssertEqual(c.title, "The e")
        XCTAssertEqual([c.before, c.count], [1, 2])
    }
    func testDeletingAndGoingBack() throws {
        let c = try container().mainContext, w = Novelist("Ann")
        c.autosaveEnabled = false
        c.insert(w)
        w.novels = [Novel("One"), Novel("Two")]
        try c.save()
        w.novels[0].title = "changed"
        XCTAssertEqual(c.changedModelsArray.count, 1)
        c.rollback()
        XCTAssertEqual(Set(w.novels.map(\.title)), ["One", "Two"])
        c.delete(w)
        try c.save()
        XCTAssertEqual(try c.fetchCount(FetchDescriptor<Novel>()), 0)
    }
    /// Of two with the same name the newer one's values win, and the object that was there first stays the one that stands for them.
    func testOnlyOneOfAName() throws {
        let c = try container().mainContext, first = Novelist("Ann"), second = Novelist("Ann")
        c.autosaveEnabled = false
        c.insert(first)
        try c.save()
        c.insert(second)
        try c.save()
        XCTAssertTrue(try c.fetch(FetchDescriptor<Novelist>()) == [first])
        XCTAssertTrue(second.modelContext === c, "it stays where it was put, without a row")
        XCTAssertFalse(c.hasChanges)
    }
    /// What a context doesn't wait for, and what it waits for although nothing of it comes to be
    func testWhatCountsAsAChange() throws {
        let c = try container().mainContext, b = Novel("One"), gone = Novel("Two")
        c.autosaveEnabled = false
        c.insert(b)
        try c.save()
        c.insert(b)
        XCTAssertEqual(c.insertedModelsArray.count, 1, "inserted again, it counts again")
        c.rollback()
        XCTAssertFalse(c.hasChanges)
        c.insert(gone)
        c.delete(gone)
        XCTAssertTrue(gone.isDeleted && gone.modelContext === c)
        XCTAssertEqual([c.insertedModelsArray.count, c.deletedModelsArray.count], [1, 1])
        try c.save()
        try c.delete(model: Novel.self)
        XCTAssertFalse(c.hasChanges, "that is done in the store at once")
        XCTAssertEqual(try c.fetchCount(FetchDescriptor<Novel>()), 0)
        XCTAssertThrowsError(try c.fetchIdentifiers(FetchDescriptor<Novel>(sortBy: [SortDescriptor(\.title)])), "they come from the store, and what waits has no place among them")
    }
    func testAnActorWritesAndOthersSeeIt() async throws {
        let k = try container(), id = try await Clerk(modelContainer: k).write(20)
        XCTAssertEqual(try k.mainContext.fetchCount(FetchDescriptor<Novel>()), 20)
        XCTAssertEqual((k.mainContext.model(for: id) as? Novel)?.title, "made 19")
    }
    func testAnActorDoesOneThingAtATime() async throws {
        let k = try container(), log = Turns()
        for clerk in [Clerk(modelContainer: k), await Task.detached { Clerk(modelContainer: k) }.value] {
            await withTaskGroup(of: Void.self) { g in for _ in 0..<20 { g.addTask { await clerk.takesItsTurn(log) } } }
        }
        XCTAssertEqual([log.most, log.times, log.now], [1, 40, 0])
    }
    func testAPlanTakesAnOldFileAlong() throws {
        let u = folder.appendingPathComponent("notes.store")
        do { let c = ModelContext(try ModelContainer(for: Schema(versionedSchema: First.self), configurations: ModelConfiguration(url: u))); c.insert(First.Note(text: "hello")); try c.save() }
        let c = ModelContext(try ModelContainer(for: Schema(versionedSchema: Second.self), migrationPlan: Plan.self, configurations: ModelConfiguration(url: u)))
        XCTAssertEqual(try c.fetch(FetchDescriptor<Second.Note>()).map { "\($0.words) \($0.length)" }, ["hello 5"])
    }

    private final class Seen { var titles: [String] = [], rows: [String] = [], context: ModelContext?, error: (any Error)? }
    private struct Shelf: View {
        let seen: Seen
        @Environment(\.modelContext) private var context
        @Query private var novels: [Novel]
        init(_ seen: Seen, over n: Int = 0) { self.seen = seen; _novels = Query(filter: #Predicate { $0.pages > n }, sort: \.title, animation: .default) }
        struct Row: View {
            let novel: Novel, seen: Seen
            var body: some View { let _ = seen.rows.append(novel.title); Text("\(novel.title) \(novel.pages)") }
        }
        var body: some View {
            let _ = (seen.titles = novels.map(\.title))
            let _ = (seen.context = context)
            List(novels) { Row(novel: $0, seen: seen) }
        }
    }
    private func settle() async throws { window.layoutIfNeeded(); try await Task.sleep(nanoseconds: 50_000_000); window.layoutIfNeeded() }
    func testAClassBelowAnother() throws {
        guard #available(iOS 26, *) else { return }
        let c = ModelContext(try ModelContainer(for: Hound.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true)))
        c.insert(Hound("b", age: 3)); c.insert(Beast("a")); c.insert(Hound("c", age: 5))
        try c.save()
        let all = try c.fetch(FetchDescriptor<Beast>(sortBy: [SortDescriptor(\.name)]))
        XCTAssertEqual(all.map(\.name), ["a", "b", "c"])
        XCTAssertEqual(all.map { ($0 as? Hound)?.age }, [nil, 3, 5])
        XCTAssertEqual(try c.fetch(FetchDescriptor<Hound>(predicate: #Predicate { $0.age > 3 && $0.legs == 4 })).map(\.name), ["c"])
        try c.delete(model: Beast.self, includeSubclasses: false)
        XCTAssertEqual(try c.fetchCount(FetchDescriptor<Beast>()), 2)
    }
    func testASchemaHasWhatTheClassSaysInItsOrder() {
        let all = Schema([Novelist.self]).entitiesByName
        XCTAssertEqual(all["Novel"]?.properties.map(\.name), ["title", "pages", "price", "cover", "size", "tags", "writer"])
        XCTAssertEqual(all["Novel"]?.attributesByName["tags"]?.isTransformable, true)
        XCTAssertTrue(all["Novel"]?.attributesByName["size"] is Schema.CompositeAttribute)
        XCTAssertEqual(all["Novelist"]?.uniquenessConstraints, [["name"]])
        XCTAssertEqual(all["Novelist"]?.relationshipsByName["novels"]?.inverseName, "writer")
    }
    func testAnActorStaysWhereItWasMade() async throws {
        let k = try container(), here = Clerk(modelContainer: k), far = await Task.detached { Clerk(modelContainer: k) }.value
        let (a, b) = (await here.facts, await far.facts)
        XCTAssertEqual([a.isOnMain, b.isOnMain], [true, false])
        XCTAssertEqual([a.saves, b.saves, ModelContext(k).autosaveEnabled], [false, false, true])
    }
    func testAnErasedStoreLeavesEmptyFiles() throws {
        let u = FileManager.default.temporaryDirectory.appendingPathComponent("erased.store"), k = try ModelContainer(for: Novelist.self, configurations: ModelConfiguration(url: u)), c = ModelContext(k)
        defer { for end in ["", "-wal", "-shm"] { try? FileManager.default.removeItem(atPath: u.path + end) } }
        c.insert(Novelist("a"))
        try c.save()
        try k.erase()
        XCTAssertTrue(FileManager.default.fileExists(atPath: u.path))
        XCTAssertEqual(try ModelContext(ModelContainer(for: Novelist.self, configurations: ModelConfiguration(url: u))).fetchCount(FetchDescriptor<Novelist>()), 0)
    }
    func testWhatIsOnlyReadIsNotSaved() throws {
        let u = FileManager.default.temporaryDirectory.appendingPathComponent("read.store")
        defer { for end in ["", "-wal", "-shm"] { try? FileManager.default.removeItem(atPath: u.path + end) } }
        _ = try ModelContainer(for: Novelist.self, configurations: ModelConfiguration(url: u))
        let c = ModelContext(try ModelContainer(for: Novelist.self, configurations: ModelConfiguration(url: u, allowsSave: false)))
        c.insert(Novelist("a"))
        XCTAssertThrowsError(try c.save()) { XCTAssertEqual(($0 as NSError).code, CocoaError.fileWriteNoPermission.rawValue) }
    }
    func testAListFollowsTheContainer() async throws {
        let k = try container(), c = k.mainContext, seen = Seen()
        c.autosaveEnabled = false
        let b = Novel("b")
        c.insert(b); c.insert(Novel("c", 200))
        let host = UIHostingController(rootView: AnyView(Shelf(seen).modelContainer(k)))
        window.rootViewController = host
        window.makeKeyAndVisible()
        try await settle()
        XCTAssertTrue(seen.context === c)
        XCTAssertEqual(seen.titles, ["b", "c"])
        c.insert(Novel("a"))
        try await settle()
        XCTAssertEqual(seen.titles, ["a", "b", "c"])
        seen.rows = []
        b.pages = 101
        try await settle()
        XCTAssertEqual(seen.rows, ["b"])
        b.title = "d"
        try await settle()
        XCTAssertEqual(seen.titles, ["a", "c", "d"])
        XCTAssertTrue(seen.rows.contains("d"))
        host.rootView = AnyView(Shelf(seen, over: 150).modelContainer(k))
        try await settle()
        XCTAssertEqual(seen.titles, ["c"])
        c.delete(try c.fetch(FetchDescriptor<Novel>(predicate: #Predicate { $0.title == "c" }))[0])
        try await settle()
        XCTAssertEqual(seen.titles, [])
    }
}
