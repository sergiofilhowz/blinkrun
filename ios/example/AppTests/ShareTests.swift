import XCTest
@_spi(Fingers) import UIKit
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

    /// Large letters have it as high as the screen, with a row for each thing that it does; on its side a phone leaves a tenth of the screen free at both sides.
    func testItStandsInLargeLettersAndOnItsSide() async throws {
        let w = UIWindow.ofThePhone(), c = UIActivityViewController(activityItems: ["Words"], applicationActivities: nil)
        XCTAssertEqual(c.preferredContentSize, CGSize(width: 384, height: 364))
        w.rootViewController = UIViewController()
        w.makeKeyAndVisible()
        defer { w.isHidden = true }
        w.rootViewController!.present(c, animated: false)
        await until { c.view.bounds.width == 384 }
        w.layoutIfNeeded()
        XCTAssertEqual(cells(c).map(\.0), ["Copy", "Save to Files"])
        w.traitOverrides.preferredContentSizeCategory = .accessibilityLarge
        await until { c.view.bounds.width == 402 }
        w.layoutIfNeeded()
        XCTAssertEqual(c.view.convert(c.view.bounds, to: nil), CGRect(x: 0, y: 63, width: 402, height: 811))
        XCTAssertEqual(cells(c).map { $0.1.convert($0.1.bounds, to: nil).minY.rounded() }, [293, 363])
        XCTAssertEqual(cells(c).map(\.1.bounds.width), [370, 370])
    }
    /// What the app hears as it goes: the one who shared it after it is gone, and the delegate only of a tap beside it.
    func testWhoHearsThatItWent() async throws {
        final class Hears: NSObject, UIAdaptivePresentationControllerDelegate {
            var all: [String] = []
            func presentationControllerWillDismiss(_ c: UIPresentationController) { all.append("will") }
            func presentationControllerDidDismiss(_ c: UIPresentationController) { all.append("did") }
        }
        for (pulls, said) in [(false, ["will", "completion, gone", "did"]), (true, ["completion, gone"])] {
            let w = UIWindow.ofThePhone(), c = UIActivityViewController(activityItems: ["Words"], applicationActivities: nil), h = Hears()
            let root = UIViewController()
            w.rootViewController = root
            w.makeKeyAndVisible()
            c.presentationController?.delegate = h
            c.completionWithItemsHandler = { _, _, _, _ in h.all.append("completion, " + (root.presentedViewController == nil ? "gone" : "there")) }
            root.present(c, animated: false)
            await until { c.view.bounds.width == 384 }
            let f = Finger(CGPoint(x: 200, y: pulls ? 530 : 200), in: w)
            let t = ProcessInfo.processInfo.systemUptime
            f.down(at: t)
            if pulls { for i in 1...16 { f.move(to: CGPoint(x: 200, y: 530 + 20 * CGFloat(i)), at: t + 0.02 * Double(i)) } }
            f.up(at: t + 0.4)
            await until { h.all.count == said.count }
            XCTAssertEqual(h.all, said)
            w.isHidden = true
        }
    }
    /// A link stands for all that is shared with it, and an app to open it in is there only if there is nothing else. A document has its first page at its head.
    func testWhatStandsAtItsHead() async throws {
        let u = FileManager.default.temporaryDirectory.appendingPathComponent("Two pages.pdf")
        try UIGraphicsPDFRenderer(bounds: CGRect(x: 0, y: 0, width: 300, height: 400)).writePDF(to: u) { $0.beginPage(); $0.beginPage() }
        func head(_ items: [Any]) async -> (words: [String], picture: CGFloat, apps: [String], does: [String]) {
            let c = UIActivityViewController(activityItems: items, applicationActivities: nil), w = open(c)
            defer { w.isHidden = true }
            await until { c.view.bounds.width == 384 }
            w.layoutIfNeeded()
            let words = all(c.view, UILabel.self).filter { !($0.superview is UIControl) }
            return (words.compactMap(\.text), words.first?.superview?.subviews.first?.frame.width ?? 0, all(c.view, UIControl.self).filter { $0.accessibilityIdentifier == "shareCell" }.compactMap(\.accessibilityLabel), cells(c).map(\.0))
        }
        let link = URL(string: "https://example.com/a")!, both = await head(["Some words", link, UIImage()]), one = await head([link]), paper = await head([u])
        XCTAssertEqual(both.words, ["example.com"])
        XCTAssertEqual(both.apps, ["Reminders", "More"])
        XCTAssertEqual(one.apps, ["Reminders", "Safari", "More"])
        XCTAssertEqual(paper.words.first, "Two pages")
        XCTAssertEqual(paper.picture, 48)
        XCTAssertEqual(paper.apps, ["Preview", "More"])
        XCTAssertEqual(paper.does, ["Copy", "Markup", "Print", "Save to Files"])
    }

    private struct Note: Transferable {
        let words: String
        static var transferRepresentation: some TransferRepresentation { DataRepresentation(exportedContentType: .json) { Data($0.words.utf8) }.suggestedFileName("note") }
    }
    private func all<V: UIView>(_ v: UIView, _ t: V.Type) -> [V] { (v as? V).map { [$0] } ?? v.subviews.flatMap { all($0, t) } }
    /// Taps the link, and says what stands at the head of the sheet once it is there, and what it offers.
    private func sheet(_ link: some View) async throws -> (head: [String], picture: CGSize, offers: [String]) {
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
            guard let c = h.presentedViewController as? UIActivityViewController, !c.activityItems.isEmpty, !cells(c).isEmpty else { continue }
            try await Task.sleep(for: .milliseconds(50))
            w.layoutIfNeeded()
            // At the head stand its words, and before them its picture.
            let words = all(c.view, UILabel.self).filter { !($0.superview is UIControl) }
            return (words.compactMap(\.text), words.first?.superview?.subviews.first?.frame.size ?? .zero, cells(c).map(\.0))
        }
        XCTFail("no sheet")
        return ([], .zero, [])
    }
    /// A link of SwiftUI shares what the app's types become, and shows what the app says of it.
    func testALinkOfSwiftUI() async throws {
        let red = UIGraphicsImageRenderer(size: CGSize(width: 10, height: 20)).image { UIColor.red.setFill(); $0.fill(CGRect(x: 0, y: 0, width: 10, height: 20)) }
        let picture = try await sheet(ShareLink(item: Image(uiImage: red), preview: SharePreview("My code", image: Image(uiImage: red))))
        XCTAssertEqual(picture.head.first, "My code")
        XCTAssertEqual(picture.picture, CGSize(width: 32, height: 64))
        XCTAssertEqual(picture.offers, ["Copy", "Assign to Contact", "Print", "View More"])
        let note = try await sheet(ShareLink(item: Note(words: "{}"), preview: SharePreview("A note", icon: Image(uiImage: red))))
        XCTAssertEqual(note.head.first, "A note")
        XCTAssertEqual(note.picture, CGSize(width: 32, height: 64))
        XCTAssertTrue(note.offers.contains("Save to Files"), "\(note.offers)")
        let words = try await sheet(ShareLink(item: "Words", subject: Text("A subject"), message: Text("A message")))
        XCTAssertEqual(words.head.first, "Words")
        XCTAssertEqual(words.offers, ["Copy", "Save to Files"])
    }
}
