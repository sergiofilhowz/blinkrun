import QuickLook
import SwiftUI
import UIKit
import UniformTypeIdentifiers
import XCTest

/// The system's screen for files. What it has is the folder `Files` in the app's home.
@MainActor final class FilesTests: XCTestCase {
    private final class Ear: NSObject, UIDocumentPickerDelegate {
        var said: [String] = [], got: [URL] = []
        func documentPicker(_ c: UIDocumentPickerViewController, didPickDocumentsAt all: [URL]) { got = all; said.append("picked \(all.map(\.lastPathComponent)) there \(c.presentingViewController != nil)") }
        func documentPickerWasCancelled(_ c: UIDocumentPickerViewController) { said.append("cancelled") }
    }
    /// Who knows the older way, for one
    private final class Old: NSObject, UIDocumentPickerDelegate {
        var said: [String] = []
        func documentPicker(_ c: UIDocumentPickerViewController, didPickDocumentAt u: URL) { said.append(u.lastPathComponent) }
    }
    private var window: UIWindow!, here: URL!
    private let shelf = URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent("Files")
    override func setUp() async throws {
        try? FileManager.default.removeItem(at: shelf)
        try FileManager.default.createDirectory(at: shelf.appendingPathComponent("Papers"), withIntermediateDirectories: true)
        for (n, s) in [("b.txt", "bee"), ("a.txt", "a"), ("c.png", ""), ("Papers/deep.txt", "deep")] { try Data(s.utf8).write(to: shelf.appendingPathComponent(n)) }
        window = .ofThePhone()
        window.rootViewController = UIViewController()
        window.makeKeyAndVisible()
    }
    override func tearDown() async throws { window.isHidden = true; window = nil; try? FileManager.default.removeItem(at: shelf) }
    private func rest() async { try? await Task.sleep(for: .milliseconds(700)) }
    private func open(_ c: UIDocumentPickerViewController, _ d: any UIDocumentPickerDelegate) async -> UINavigationController {
        c.delegate = d
        window.rootViewController!.present(c, animated: false)
        await rest()
        return c.children[0] as! UINavigationController
    }
    private func list(_ n: UINavigationController) -> UITableViewController { n.topViewController as! UITableViewController }
    private func rows(_ n: UINavigationController) -> [String] {
        let t = list(n).tableView!
        return (0..<t.numberOfRows(inSection: 0)).map { let c = t.dataSource!.tableView(t, cellForRowAt: IndexPath(row: $0, section: 0)); return (c.accessibilityIdentifier ?? "") + (c.isUserInteractionEnabled ? "" : " off") }
    }
    private func tap(_ n: UINavigationController, _ row: Int) { let t = list(n).tableView!; t.delegate!.tableView?(t, didSelectRowAt: IndexPath(row: row, section: 0)) }

    func testAFileIsPickedWhereItIs() async throws {
        let e = Ear(), n = await open(UIDocumentPickerViewController(forOpeningContentTypes: [.text]), e)
        XCTAssertEqual(rows(n), ["a, txt", "b, txt", "c, png off", "Papers"])
        tap(n, 3)
        await rest()
        XCTAssertEqual(rows(n), ["deep, txt"])
        tap(n, 0)
        await rest()
        XCTAssertEqual(e.said, [#"picked ["deep.txt"] there false"#])
        XCTAssertEqual(e.got.first?.deletingLastPathComponent().lastPathComponent, "Papers")
        XCTAssertNil(window.rootViewController!.presentedViewController)
    }
    func testACopyIsTheAppsOwn() async throws {
        let e = Old(), c = UIDocumentPickerViewController(forOpeningContentTypes: [.item], asCopy: true), n = await open(c, e)
        tap(n, 0)
        await rest()
        XCTAssertEqual(e.said, ["a.txt"])
        XCTAssertEqual(try FileManager.default.contentsOfDirectory(atPath: shelf.path).sorted(), ["Papers", "a.txt", "b.txt", "c.png"])
    }
    func testAFileIsPutAwayUnderANameThatIsFree() async throws {
        let from = FileManager.default.temporaryDirectory.appendingPathComponent("a.txt")
        try Data("new".utf8).write(to: from)
        let e = Ear(), n = await open(UIDocumentPickerViewController(forExporting: [from], asCopy: true), e), b = try XCTUnwrap(list(n).navigationItem.rightBarButtonItem)
        XCTAssertEqual(b.title, "Save")
        b.primaryAction!.performWithSender(nil, target: nil)
        await rest()
        XCTAssertEqual(e.said, [#"picked ["a 2.txt"] there false"#])
        XCTAssertEqual(try String(contentsOf: shelf.appendingPathComponent("a 2.txt"), encoding: .utf8), "new")
        XCTAssertTrue(FileManager.default.fileExists(atPath: from.path))
    }
    func testNothingIsPicked() async throws {
        let e = Ear(), n = await open(UIDocumentPickerViewController(forOpeningContentTypes: [.text]), e)
        list(n).navigationItem.leftBarButtonItem!.primaryAction!.performWithSender(nil, target: nil)
        await rest()
        XCTAssertEqual(e.said, ["cancelled"])
    }

    private final class Shown: NSObject, QLPreviewControllerDataSource, QLPreviewControllerDelegate {
        var all: [URL] = [], said: [String] = []
        func numberOfPreviewItems(in: QLPreviewController) -> Int { all.count }
        func previewController(_ c: QLPreviewController, previewItemAt i: Int) -> any QLPreviewItem { all[i] as NSURL }
        func previewControllerWillDismiss(_ c: QLPreviewController) { said.append("goes") }
        func previewControllerDidDismiss(_ c: QLPreviewController) { said.append("gone") }
    }
    func testFilesAreLookedAt() async throws {
        let d = Shown(), c = QLPreviewController()
        d.all = ["a.txt", "b.txt"].map { shelf.appendingPathComponent($0) }
        (c.dataSource, c.delegate, c.currentPreviewItemIndex) = (d, d, 1)
        window.rootViewController!.present(c, animated: false)
        await rest()
        func words(_ v: UIView) -> [String] { ((v as? UITextView)?.text).map { [$0] } ?? v.subviews.flatMap(words) }
        XCTAssertEqual(words(c.view), ["bee"])
        // The bar lies over the words, and they begin under it.
        func first(_ v: UIView) -> UITextView? { v as? UITextView ?? v.subviews.lazy.compactMap(first).first }
        XCTAssertEqual(first(c.view)?.adjustedContentInset.top, 70)
        let n = try XCTUnwrap(c.children.first as? UINavigationController), i = try XCTUnwrap(n.topViewController?.navigationItem)
        XCTAssertEqual(i.title, "b.txt")
        c.currentPreviewItemIndex = 0
        XCTAssertEqual(i.title, "a.txt")
        XCTAssertEqual((c.currentPreviewItem as? NSURL)?.lastPathComponent, "a.txt")
        i.leftBarButtonItem!.primaryAction!.performWithSender(nil, target: nil)
        await rest()
        XCTAssertEqual(d.said, ["goes", "gone"])
    }
    private final class Host: NSObject, UIDocumentInteractionControllerDelegate {
        let from: UIViewController
        var said: [String] = []
        init(_ c: UIViewController) { from = c }
        func documentInteractionControllerViewControllerForPreview(_ c: UIDocumentInteractionController) -> UIViewController { from }
        func documentInteractionControllerWillBeginPreview(_ c: UIDocumentInteractionController) { said.append("begins") }
        func documentInteractionControllerDidEndPreview(_ c: UIDocumentInteractionController) { said.append("ended") }
    }
    func testADocumentKnowsWhatItIs() async throws {
        let c = UIDocumentInteractionController(url: shelf.appendingPathComponent("a.txt"))
        XCTAssertEqual([c.name, c.uti], ["a.txt", "public.plain-text"])
        XCTAssertFalse(c.presentPreview(animated: false))
        let h = Host(window.rootViewController!)
        c.delegate = h
        XCTAssertTrue(c.presentPreview(animated: false))
        await rest()
        XCTAssertNotNil(h.from.presentedViewController)
        c.dismissPreview(animated: false)
        await rest()
        XCTAssertEqual(h.said, ["begins", "ended"])
    }
    private final class Chosen: ObservableObject { @Published var url: URL? }
    private struct Screen: View {
        @ObservedObject var chosen: Chosen
        let all: [URL]
        var body: some View { Text("Files").quickLookPreview($chosen.url, in: all) }
    }
    func testSwiftUIShowsAFile() async throws {
        let m = Chosen(), all = ["a.txt", "b.txt"].map { shelf.appendingPathComponent($0) }, h = UIHostingController(rootView: Screen(chosen: m, all: all))
        window.rootViewController = h
        await rest()
        m.url = all[1]
        await rest()
        func screens(_ c: UIViewController) -> [QLPreviewController] { (c as? QLPreviewController).map { [$0] } ?? c.children.flatMap(screens) }
        let q = try XCTUnwrap(screens(try XCTUnwrap(h.presentedViewController)).first)
        XCTAssertEqual((q.currentPreviewItem as? NSURL)?.lastPathComponent, "b.txt")
        let i = try XCTUnwrap((q.children.first as? UINavigationController)?.topViewController?.navigationItem)
        i.leftBarButtonItem!.primaryAction!.performWithSender(nil, target: nil)
        await rest()
        await rest()
        XCTAssertNil(m.url)
        XCTAssertNil(h.presentedViewController)
    }
    func testWhatIsSharedGoesIntoFiles() async throws {
        let c = UIActivityViewController(activityItems: [shelf.appendingPathComponent("b.txt")], applicationActivities: nil)
        var told: [String] = []
        c.completionWithItemsHandler = { t, done, _, _ in told.append("\(t?.rawValue ?? "nil") \(done)") }
        window.rootViewController!.present(c, animated: false)
        await rest()
        func table(_ v: UIView) -> UITableView? { v as? UITableView ?? v.subviews.lazy.compactMap(table).first }
        let t = try XCTUnwrap(table(c.view)), row = try XCTUnwrap((0..<t.numberOfRows(inSection: 0)).first { t.dataSource?.tableView(t, cellForRowAt: IndexPath(row: $0, section: 0)).accessibilityLabel == "Save to Files" })
        t.delegate?.tableView?(t, didSelectRowAt: IndexPath(row: row, section: 0))
        await rest()
        let p = try XCTUnwrap(c.presentedViewController as? UIDocumentPickerViewController)
        list(p.children[0] as! UINavigationController).navigationItem.rightBarButtonItem!.primaryAction!.performWithSender(nil, target: nil)
        await rest()
        await rest()
        XCTAssertEqual(told, ["com.apple.DocumentManagerUICore.SaveToFiles true"])
        XCTAssertTrue(FileManager.default.fileExists(atPath: shelf.appendingPathComponent("b 2.txt").path))
        XCTAssertNil(window.rootViewController!.presentedViewController)
    }
}
