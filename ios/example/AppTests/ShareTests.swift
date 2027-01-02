import XCTest
import UIKit
import SwiftUI
import UniformTypeIdentifiers

/// The sheet that shares: what it offers, and what the app hears of it.
@MainActor final class ShareTests: XCTestCase {
    private final class Own: UIActivity {
        static var heard: [String] = []
        let name: String, may: Bool
        init(_ n: String, may: Bool = true) { (name, self.may) = (n, may) }
        override var activityType: ActivityType? { ActivityType(rawValue: "test.\(name)") }
        override var activityTitle: String? { name }
        override func canPerform(withActivityItems a: [Any]) -> Bool { Own.heard.append("can \(name) \(a)"); return may }
        override func prepare(withActivityItems a: [Any]) { Own.heard.append("prepare \(name) \(a)") }
        override func perform() { Own.heard.append("perform \(name)"); activityDidFinish(true) }
    }
    private final class Late: NSObject, UIActivityItemSource {
        func activityViewControllerPlaceholderItem(_ c: UIActivityViewController) -> Any { "soon" }
        func activityViewController(_ c: UIActivityViewController, itemForActivityType t: UIActivity.ActivityType?) -> Any? { "for \(t?.rawValue ?? "nobody")" }
    }
    /// What can be done with it, as somebody finds it on the screen
    private func cells(_ c: UIActivityViewController) -> [(String, UIControl)] {
        func all(_ v: UIView) -> [UIControl] { (v as? UIControl).map { [$0] } ?? v.subviews.flatMap { all($0) } }
        return all(c.view).filter { $0.accessibilityIdentifier == "actionGroupCell" }.sorted { ($0.frame.minY, $0.frame.minX) < ($1.frame.minY, $1.frame.minX) }.map { ($0.accessibilityLabel ?? "?", $0) }
    }
    private func open(_ c: UIActivityViewController) -> UIWindow {
        let w = UIWindow(frame: CGRect(x: 0, y: 0, width: 402, height: 874))
        w.rootViewController = UIViewController()
        w.isHidden = false
        w.rootViewController?.present(c, animated: false)
        w.layoutIfNeeded()
        return w
    }
    private func tap(_ n: String, _ c: UIActivityViewController) throws { try XCTUnwrap(cells(c).first { $0.0 == n }?.1).sendActions(for: .touchUpInside) }

    func testAnActivityOfTheAppDoesItsWork() async throws {
        Own.heard = []
        let c = UIActivityViewController(activityItems: [Late()], applicationActivities: [Own("First"), Own("Never", may: false)])
        var told: [String] = []
        c.completionWithItemsHandler = { t, done, _, _ in told.append("\(t?.rawValue ?? "nil") \(done)") }
        let w = open(c)
        XCTAssertEqual(cells(c).map(\.0), ["Copy", "First", "Save to Files"])
        try tap("First", c)
        XCTAssertEqual(Own.heard.filter { !$0.hasPrefix("can") }, ["prepare First [\"for test.First\"]", "perform First"])
        // The app hears of it when the sheet is gone.
        await until { !told.isEmpty }
        XCTAssertEqual(told, ["test.First true"])
        XCTAssertNil(w.rootViewController?.presentedViewController)
    }
    func testWordsAreCopiedAndSomeActionsAreLeftOut() async throws {
        let c = UIActivityViewController(activityItems: ["Some words"], applicationActivities: nil)
        let w = open(c)
        XCTAssertEqual(cells(c).map(\.0), ["Copy", "Save to Files"])
        try tap("Copy", c)
        XCTAssertEqual(UIPasteboard.general.string, "Some words")
        await until { w.rootViewController?.presentedViewController == nil }
        let less = UIActivityViewController(activityItems: [UIImage()], applicationActivities: nil)
        less.excludedActivityTypes = [.copyToPasteboard, .print, .saveToCameraRoll]
        _ = open(less)
        XCTAssertEqual(cells(less).map(\.0), ["Assign to Contact", "Add to Shared Album", "Create Watch Face", "Save to Files"])
    }
    /// It says that it is a popover. It is as high as its rows, a little off all edges, and the rest of its actions are there once it is pulled up.
    func testItStandsAsHighAsItsRows() async throws {
        let c = UIActivityViewController(activityItems: [UIImage()], applicationActivities: nil)
        XCTAssertEqual(c.modalPresentationStyle, .popover)
        XCTAssertNil(c.sheetPresentationController)
        XCTAssertNotNil(c.popoverPresentationController)
        let w = open(c)
        await until { c.view.bounds.width > 0 }
        XCTAssertEqual(c.view.convert(c.view.bounds, to: nil), CGRect(x: 9, y: 501, width: 384, height: 364))
        XCTAssertEqual(cells(c).map(\.0).last, "View More")
        try tap("View More", c)
        await until { c.view.bounds.width == 402 }
        w.layoutIfNeeded()
        XCTAssertEqual(cells(c).map(\.0)[3...].map { $0 }.first, "View Less")
        XCTAssertEqual(cells(c).last?.0, "Save to Files")
        XCTAssertEqual(cells(c).last?.1.frame.size, CGSize(width: 370, height: 151.0 / 3))
    }

    private struct Note: Transferable {
        let words: String
        static var transferRepresentation: some TransferRepresentation { DataRepresentation(exportedContentType: .json) { Data($0.words.utf8) }.suggestedFileName("note") }
    }
    private func all<V: UIView>(_ v: UIView, _ t: V.Type) -> [V] { (v as? V).map { [$0] } ?? v.subviews.flatMap { all($0, t) } }
    /// Taps the link, and says what stands at the head of the sheet once it is there, and what it offers.
    private func sheet(_ link: some View) async throws -> (head: [String], picture: UIImage?, offers: [String]) {
        let w = UIWindow(frame: CGRect(x: 0, y: 0, width: 402, height: 874)), h = UIHostingController(rootView: link)
        w.rootViewController = h
        w.isHidden = false
        defer { w.isHidden = true }
        w.layoutIfNeeded()
        func button(_ v: NSObject) -> NSObject? { v.accessibilityTraits.contains(.button) ? v : ((v.accessibilityElements as? [NSObject] ?? []) + ((v as? UIView)?.subviews ?? [])).lazy.compactMap(button).first }
        XCTAssertTrue(try XCTUnwrap(button(h.view)).accessibilityActivate())
        for _ in 0..<200 {
            try await Task.sleep(for: .milliseconds(5))
            w.layoutIfNeeded()
            guard let c = h.presentedViewController as? UIActivityViewController, !c.activityItems.isEmpty, let t = tables(c.view).first else { continue }
            let offers = (0..<t.numberOfRows(inSection: 0)).map { t.dataSource?.tableView(t, cellForRowAt: IndexPath(row: $0, section: 0)).accessibilityLabel ?? "?" }
            try await Task.sleep(for: .milliseconds(50))
            return (c.view.subviews.filter { !($0 is UITableView) }.flatMap { all($0, UILabel.self) }.compactMap(\.text), c.view.subviews.filter { !($0 is UITableView) }.flatMap { all($0, UIImageView.self) }.first { $0.frame.width == 48 }?.image, offers)
        }
        XCTFail("no sheet")
        return ([], nil, [])
    }
    /// A link of SwiftUI shares what the app's types become, and shows what the app says of it.
    func testALinkOfSwiftUI() async throws {
        let red = UIGraphicsImageRenderer(size: CGSize(width: 10, height: 20)).image { UIColor.red.setFill(); $0.fill(CGRect(x: 0, y: 0, width: 10, height: 20)) }
        let picture = try await sheet(ShareLink(item: Image(uiImage: red), preview: SharePreview("My code", image: Image(uiImage: red))))
        XCTAssertEqual(picture.head.first, "My code")
        XCTAssertEqual(picture.picture?.size.height, 20)
        XCTAssertEqual(picture.offers, ["Copy", "Save Image", "Save to Files", "Print"])
        let note = try await sheet(ShareLink(item: Note(words: "{}"), preview: SharePreview("A note", icon: Image(uiImage: red))))
        XCTAssertEqual(note.head.first, "A note")
        XCTAssertEqual(note.picture?.size.height, 20)
        XCTAssertTrue(note.offers.contains("Save to Files"), "\(note.offers)")
        let words = try await sheet(ShareLink(item: "Words", subject: Text("A subject"), message: Text("A message")))
        XCTAssertEqual(words.head.first, "Words")
        XCTAssertEqual(words.offers, ["Copy"])
    }
}
