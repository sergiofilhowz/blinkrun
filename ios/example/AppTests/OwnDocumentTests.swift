import UIKit
import XCTest

/// A document of an app's own: what it holds goes to a file and comes back.
@MainActor final class OwnDocumentTests: XCTestCase {
    private final class Doc: UIDocument {
        var text = "", fails = false, mains: [Bool] = []
        override func contents(forType: String) throws -> Any { if fails { throw CocoaError(.fileWriteUnknown) }; return Data(text.utf8) }
        override func load(fromContents c: Any, ofType: String?) throws { mains.append(Thread.isMainThread); text = String(decoding: c as! Data, as: UTF8.self) }
    }
    private var place = FileManager.default.temporaryDirectory
    override func setUp() async throws { place = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString); try FileManager.default.createDirectory(at: place, withIntermediateDirectories: true) }

    func testKept() async throws {
        let u = place.appendingPathComponent("Letter.txt"), d = Doc(fileURL: u)
        XCTAssertEqual(d.documentState, .closed)
        XCTAssertEqual(d.localizedName, "Letter")
        XCTAssertEqual(d.fileType, "public.plain-text")
        d.text = "one"
        var ok = await d.save(to: u, for: .forCreating)
        XCTAssertTrue(ok)
        XCTAssertEqual(d.documentState, .normal)
        XCTAssertEqual(try String(contentsOf: u, encoding: .utf8), "one")
        d.text = "two"
        d.updateChangeCount(.done)
        XCTAssertTrue(d.hasUnsavedChanges)
        ok = await d.close()
        XCTAssertTrue(ok)
        XCTAssertFalse(d.hasUnsavedChanges)
        XCTAssertEqual(d.documentState, .closed)
        let e = Doc(fileURL: u)
        ok = await e.open()
        XCTAssertTrue(ok)
        XCTAssertEqual(e.text, "two")
        XCTAssertEqual(e.mains, [true])
        ok = await e.close()
    }
    func testWhatFails() async {
        let d = Doc(fileURL: place.appendingPathComponent("none.txt"))
        var ok = await d.open()
        XCTAssertFalse(ok)
        XCTAssertEqual(d.documentState, .closed)
        d.fails = true
        ok = await d.save(to: d.fileURL, for: .forCreating)
        XCTAssertFalse(ok)
        XCTAssertFalse(FileManager.default.fileExists(atPath: d.fileURL.path))
    }
    /// What can be undone is a change, and undoing it takes that back.
    func testUndone() async {
        let d = Doc(fileURL: place.appendingPathComponent("a.txt"))
        _ = await d.save(to: d.fileURL, for: .forCreating)
        d.undoManager.beginUndoGrouping()
        d.undoManager.registerUndo(withTarget: d) { $0.text = "" }
        d.undoManager.endUndoGrouping()
        XCTAssertTrue(d.hasUnsavedChanges)
        d.undoManager.undo()
        XCTAssertFalse(d.hasUnsavedChanges)
        _ = await d.close()
    }
    /// Somebody else in the app writes to its file.
    func testWrittenByAnother() async throws {
        let d = Doc(fileURL: place.appendingPathComponent("b.txt"))
        d.text = "mine"
        _ = await d.save(to: d.fileURL, for: .forCreating)
        d.fileModificationDate = .distantPast
        NSFileCoordinator().coordinate(writingItemAt: d.fileURL, error: nil) { try? Data("theirs".utf8).write(to: $0) }
        for _ in 0..<50 where d.text == "mine" { try await Task.sleep(nanoseconds: 20_000_000) }
        XCTAssertEqual(d.text, "theirs")
        _ = await d.close()
    }
}
