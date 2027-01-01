import XCTest
import UIKit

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
}
