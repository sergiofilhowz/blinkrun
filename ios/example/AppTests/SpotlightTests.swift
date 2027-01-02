import AppIntents
import CoreSpotlight
import XCTest

/// What an app puts where the phone is searched, and how it finds it again. The queries are those that Apple's documentation explains.
final class SpotlightTests: XCTestCase {
    private var index: CSSearchableIndex!
    override func setUp() async throws { index = CSSearchableIndex(name: "tests-\(name)"); try await index.deleteAllSearchableItems() }
    override func tearDown() async throws { try await index.deleteAllSearchableItems() }
    private func item(_ id: String, _ title: String, _ f: (CSSearchableItemAttributeSet) -> Void = { _ in }) -> CSSearchableItem {
        let a = CSSearchableItemAttributeSet(contentType: .text); a.title = title; a.comment = "ours"; f(a)
        return CSSearchableItem(uniqueIdentifier: id, domainIdentifier: "notes", attributeSet: a)
    }
    private func found(_ q: String, _ attributes: [String] = []) async throws -> [CSSearchableItem] {
        let c = CSSearchQueryContext(); c.fetchAttributes = attributes
        var all: [CSSearchableItem] = []
        for try await r in CSSearchQuery(queryString: "(\(q)) && comment == \"ours\"", queryContext: c).results { all.append(r.item) }
        return all
    }
    private func ids(_ q: String) async throws -> [String] { try await found(q).map(\.uniqueIdentifier).sorted() }

    func testWordsInAQuery() async throws {
        try await index.indexSearchableItems([item("1", "Paris"), item("2", "paris"), item("3", "I love Paris"), item("4", "Comparison"), item("5", "paris-france.jpg"), item("6", "MyWindowClass"), item("7", "NSWindow"), item("8", "Broken Window"), item("9", "parisol")])
        let cases: [(String, [String])] = [
            ("title == \"Paris\"", ["1"]), ("title == \"Paris\"c", ["1", "2"]), ("title == \"Paris\"wc", ["1", "2", "3", "5"]), ("title == \"Window\"w", ["6", "8"]),
            ("title == 'paris'", ["2"]), ("title == \"paris*\"", ["2", "5", "9"]), ("title == \"*paris*\"", ["2", "4", "5", "9"]), ("title == \"*Paris\"", ["1", "3"]),
            ("title == \"Paris\" || title == \"NSWindow\"", ["1", "7"]), ("title == \"*aris*\" && title != \"Comparison\"", ["1", "2", "3", "5", "9"]), ("title == \"*aris\" && (title == \"I*\" || title == \"p*\")", ["2", "3"]),
        ]
        for (q, want) in cases { let got = try await ids(q); XCTAssertEqual(got, want, q) }
    }
    func testMarksAndSeveralValues() async throws {
        try await index.indexSearchableItems([item("1", "a") { $0.authorNames = ["Steve", "Frédéric"] }, item("2", "b") { $0.authorNames = ["Frederic"] }, item("3", "c")])
        for (q, want) in [("authorNames == \"Frédéric\"", ["1"]), ("authorNames == \"Frédéric\"cd", ["1", "2"]), ("authorNames == \"steve\"wc", ["1"]), ("authorNames == \"*\"", ["1", "2"]), ("authorNames != \"*\"", ["3"])] { let got = try await ids(q); XCTAssertEqual(got, want, q) }
    }
    func testNumbersAndDays() async throws {
        let day = 86400.0, now = Date()
        try await index.indexSearchableItems([item("1", "a") { $0.duration = 10; $0.completionDate = now }, item("2", "b") { $0.duration = 20; $0.completionDate = now - 5 * day }, item("3", "c") { $0.duration = 30.5; $0.completionDate = now - 30 * day }])
        let cases: [(String, [String])] = [("duration > 10", ["2", "3"]), ("duration >= 10 && duration < 30", ["1", "2"]), ("InRange(duration, 15, 40)", ["2", "3"]), ("InRange(completionDate,$time.today(-10),$time.today)", ["1", "2"]), ("completionDate < $time.today(-10)", ["3"]), ("completionDate == $time.today", ["1"]), ("completionDate > \((now - 6 * day).timeIntervalSinceReferenceDate)", ["1", "2"])]
        for (q, want) in cases { let got = try await ids(q); XCTAssertEqual(got, want, q) }
    }
    func testOnlyWhatIsAskedForComesBack() async throws {
        try await index.indexSearchableItems([item("1", "a") { $0.keywords = ["k"]; $0.rating = 4 }])
        let one = try await found("title == \"a\"", ["title", "rating"]).first
        XCTAssertEqual(one?.attributeSet.title, "a"); XCTAssertEqual(one?.attributeSet.rating, 4); XCTAssertNil(one?.attributeSet.keywords)
    }
    func testAQueryThatIsNone() async {
        do { _ = try await found("title = ("); XCTFail("that isn't a query") } catch { XCTAssertEqual((error as? CSSearchQueryError)?.code, .invalidQuery) }
    }
    func testAnUpdate() async throws {
        try await index.indexSearchableItems([item("1", "a") { $0.keywords = ["k"]; $0.rating = 4 }])
        let a = CSSearchableItemAttributeSet(contentType: .text); a.title = "b"; a.rating = nil
        let new = CSSearchableItem(uniqueIdentifier: "1", domainIdentifier: "notes", attributeSet: a), none = CSSearchableItem(uniqueIdentifier: "2", domainIdentifier: nil, attributeSet: a)
        new.isUpdate = true; none.isUpdate = true
        try await index.indexSearchableItems([new, none])
        let all = try await found("title == \"b\"", ["title", "keywords", "rating"])
        XCTAssertEqual(all.map(\.uniqueIdentifier), ["1"]); XCTAssertEqual(all.first?.attributeSet.keywords, ["k"]); XCTAssertNil(all.first?.attributeSet.rating)
    }
    func testABatch() async throws {
        index.beginBatch()
        try await index.indexSearchableItems([item("1", "a")])
        let early = try await ids("title == \"a\"")
        XCTAssertEqual(early, [])
        try await index.endBatch(withClientState: Data([7]))
        let state = try await index.fetchLastClientState(), got = try await ids("title == \"a\"")
        XCTAssertEqual(state, Data([7])); XCTAssertEqual(got, ["1"])
    }
    func testKeysOfAnApp() async throws {
        let k = try XCTUnwrap(CSCustomAttributeKey(keyName: "com_example_color", searchable: true, searchableByDefault: false, unique: false, multiValued: false))
        try await index.indexSearchableItems([item("1", "a") { $0.setValue("red" as NSString, forCustomKey: k) }, item("2", "b") { $0.setValue("blue" as NSString, forCustomKey: k) }])
        let got = try await ids("com_example_color == \"red\"")
        XCTAssertEqual(got, ["1"])
    }
    func testWhatSomebodyWrites() async throws {
        try await index.indexSearchableItems([item("1", "A house by the sea"), item("2", "Seaside"), item("3", "Mountains") { $0.contentDescription = "far from the sea" }, item("4", "Desert")])
        let c = CSUserQueryContext(); c.disableSemanticSearch = true; c.maxSuggestionCount = 3; c.filterQueries = ["comment == \"ours\""]; c.fetchAttributes = ["title"]
        var items: [String] = [], ways: [String] = []
        for try await r in CSUserQuery(userQueryString: "sea", userQueryContext: c).responses { switch r { case .item(let i): items.append(i.item.uniqueIdentifier); case .suggestion(let s): ways.append(String(s.suggestion.localizedAttributedSuggestion.characters)); @unknown default: break } }
        XCTAssertEqual(Set(items), ["1", "2", "3"]); XCTAssertEqual(items.last, "3")
        XCTAssertEqual(ways, ["seaside"])
    }
    func testAnActivityTellsWhatItIsAbout() {
        let a = NSUserActivity(activityType: "dev.blinkrun.read"), other = NSUserActivity(activityType: "dev.blinkrun.read"), s = CSSearchableItemAttributeSet(contentType: .text)
        XCTAssertNil(a.contentAttributeSet)
        a.contentAttributeSet?.relatedUniqueIdentifier = "nobody"
        XCTAssertNil(a.contentAttributeSet)
        (s.title, s.relatedUniqueIdentifier) = ("A house", "1")
        a.contentAttributeSet = s
        s.title = "Another"
        XCTAssertEqual(a.contentAttributeSet?.title, "A house")
        XCTAssertFalse(a.contentAttributeSet === s)
        a.contentAttributeSet?.relatedUniqueIdentifier = "2"
        XCTAssertEqual(a.contentAttributeSet?.relatedUniqueIdentifier, "2")
        XCTAssertNil(other.contentAttributeSet)
        a.contentAttributeSet = nil
        XCTAssertNil(a.contentAttributeSet)
    }
    func testAnArchive() throws {
        let i = item("1", "a") { $0.keywords = ["k"]; $0.startDate = Date(timeIntervalSinceReferenceDate: 5); $0.primaryRecipients = [CSPerson(displayName: "Ana", handles: ["a@example.com"], handleIdentifier: "emailAddresses")] }
        let back = try XCTUnwrap(NSKeyedUnarchiver.unarchivedObject(ofClass: CSSearchableItem.self, from: NSKeyedArchiver.archivedData(withRootObject: i, requiringSecureCoding: true)))
        XCTAssertEqual(back.uniqueIdentifier, "1"); XCTAssertEqual(back.attributeSet.keywords, ["k"]); XCTAssertEqual(back.attributeSet.startDate, i.attributeSet.startDate); XCTAssertEqual(back.attributeSet.primaryRecipients?.first?.displayName, "Ana")
    }

    struct Trail: IndexedEntity {
        static let typeDisplayRepresentation: TypeDisplayRepresentation = "Trail"
        static let defaultQuery = Trails()
        var id: Int, name: String
        var displayRepresentation: DisplayRepresentation { DisplayRepresentation(title: "\(name)") }
        var attributeSet: CSSearchableItemAttributeSet { let a = defaultAttributeSet; a.comment = "ours"; a.title = name; return a }
    }
    struct Trails: EntityQuery { func entities(for: [Int]) async throws -> [Trail] { [] }; func suggestedEntities() async throws -> [Trail] { [] } }
    func testThingsOfAnApp() async throws {
        try await index.indexAppEntities([Trail(id: 1, name: "River"), Trail(id: 2, name: "Hill")])
        let two = try await found("title == \"*\"").count
        XCTAssertEqual(two, 2)
        try await index.deleteAppEntities(identifiedBy: [1], ofType: Trail.self)
        let one = try await found("title == \"*\"", ["title"]).compactMap(\.attributeSet.title)
        XCTAssertEqual(one, ["Hill"])
    }
}
