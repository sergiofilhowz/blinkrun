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
    private func tables(_ v: UIView) -> [UITableView] { (v as? UITableView).map { [$0] } ?? v.subviews.flatMap { tables($0) } }
    private func open(_ c: UIActivityViewController) throws -> (UIWindow, UITableView, [String]) {
        let w = UIWindow(frame: CGRect(x: 0, y: 0, width: 402, height: 874))
        w.rootViewController = UIViewController()
        w.isHidden = false
        w.rootViewController?.present(c, animated: false)
        w.layoutIfNeeded()
        let t = try XCTUnwrap(tables(c.view).first)
        return (w, t, (0..<t.numberOfRows(inSection: 0)).map { t.dataSource?.tableView(t, cellForRowAt: IndexPath(row: $0, section: 0)).accessibilityLabel ?? "?" })
    }

    func testAnActivityOfTheAppDoesItsWork() throws {
        Own.heard = []
        let c = UIActivityViewController(activityItems: [Late()], applicationActivities: [Own("First"), Own("Never", may: false)])
        var told: [String] = []
        c.completionWithItemsHandler = { t, done, _, _ in told.append("\(t?.rawValue ?? "nil") \(done)") }
        let (w, t, names) = try open(c)
        XCTAssertEqual(names, ["First", "Copy"])
        t.delegate?.tableView?(t, didSelectRowAt: IndexPath(row: 0, section: 0))
        XCTAssertEqual(Own.heard.filter { !$0.hasPrefix("can") }, ["prepare First [\"for test.First\"]", "perform First"])
        XCTAssertEqual(told, ["test.First true"])
        withExtendedLifetime(w) {}
    }
    func testWordsAreCopiedAndSomeActionsAreLeftOut() throws {
        let c = UIActivityViewController(activityItems: ["Some words"], applicationActivities: nil)
        let (w, t, names) = try open(c)
        XCTAssertEqual(names, ["Copy"])
        t.delegate?.tableView?(t, didSelectRowAt: IndexPath(row: 0, section: 0))
        XCTAssertEqual(UIPasteboard.general.string, "Some words")
        let less = UIActivityViewController(activityItems: [UIImage()], applicationActivities: nil)
        less.excludedActivityTypes = [.copyToPasteboard, .print]
        w.rootViewController?.dismiss(animated: false)
        XCTAssertEqual(try open(less).2, ["Save Image", "Save to Files"])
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
