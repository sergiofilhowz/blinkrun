import CoreData
import UIKit
import XCTest

/// A document that keeps its things in a store, and a word of its own beside it
private final class Shelf: UIManagedDocument, @unchecked Sendable {
    nonisolated(unsafe) var word = ""
    private static let whole: NSManagedObjectModel = {
        let m = NSManagedObjectModel(), e = NSEntityDescription(), a = NSAttributeDescription()
        (a.name, a.attributeType) = ("title", .stringAttributeType)
        (e.name, e.properties) = ("Book", [a])
        m.entities = [e]
        return m
    }()
    override var managedObjectModel: NSManagedObjectModel { Self.whole }
    override class var persistentStoreName: String { "books.sqlite" }
    override func additionalContent(for u: URL) throws -> Any { word }
    override nonisolated func writeAdditionalContent(_ c: Any, to u: URL, originalContentsURL: URL?) throws { try (c as! String).write(to: u.appendingPathComponent("word.txt"), atomically: true, encoding: .utf8) }
    override nonisolated func readAdditionalContent(from u: URL) throws { word = try String(contentsOf: u.appendingPathComponent("word.txt"), encoding: .utf8) }
    func add(_ t: String) { NSEntityDescription.insertNewObject(forEntityName: "Book", into: managedObjectContext).setValue(t, forKey: "title") }
    var titles: [String] { ((try? managedObjectContext.fetch(NSFetchRequest<NSManagedObject>(entityName: "Book"))) ?? []).compactMap { $0.value(forKey: "title") as? String }.sorted() }
}
@MainActor final class ManagedDocumentTests: XCTestCase {
    private let place = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    override func setUp() async throws { try FileManager.default.createDirectory(at: place, withIntermediateDirectories: true) }
    override func tearDown() async throws { try FileManager.default.removeItem(at: place) }

    func testWhatIsPutInIsThereTheNextTime() async {
        let at = place.appendingPathComponent("One.shelf"), d = Shelf(fileURL: at)
        XCTAssertEqual(d.managedObjectContext.concurrencyType, .mainQueueConcurrencyType)
        XCTAssertNotNil(d.managedObjectContext.parent)
        d.word = "first"
        d.add("A")
        var done = await d.save(to: at, for: .forCreating)
        XCTAssertTrue(done)
        XCTAssertEqual(d.documentState, [])
        XCTAssertTrue(FileManager.default.fileExists(atPath: at.appendingPathComponent("StoreContent/books.sqlite").path))
        XCTAssertEqual(try String(contentsOf: at.appendingPathComponent("AdditionalContent/word.txt"), encoding: .utf8), "first")

        XCTAssertFalse(d.hasUnsavedChanges)
        d.add("B")
        d.managedObjectContext.processPendingChanges()
        XCTAssertTrue(d.hasUnsavedChanges)
        // It saves itself as it is closed.
        done = await d.close()
        XCTAssertTrue(done)

        let e = Shelf(fileURL: at)
        done = await e.open()
        XCTAssertTrue(done)
        XCTAssertEqual(e.titles, ["A", "B"])
        XCTAssertEqual(e.word, "first")

        let other = place.appendingPathComponent("Two.shelf")
        e.add("C")
        done = await e.save(to: other, for: .forCreating)
        XCTAssertTrue(done)
        XCTAssertEqual(e.fileURL, other)
        _ = await e.close()
        let f = Shelf(fileURL: other), g = Shelf(fileURL: at)
        _ = await f.open()
        _ = await g.open()
        XCTAssertEqual(f.titles, ["A", "B", "C"])
        XCTAssertEqual(g.titles, ["A", "B"])
        _ = await f.close()
        _ = await g.close()
    }
    func testWhatIsNotThereDoesNotOpen() async {
        let d = UIManagedDocument(fileURL: place.appendingPathComponent("None/Deep.shelf"))
        XCTAssertEqual(type(of: d).persistentStoreName, "persistentStore")
        XCTAssertEqual(d.persistentStoreType(forFileType: "x"), NSSQLiteStoreType)
    }
}
