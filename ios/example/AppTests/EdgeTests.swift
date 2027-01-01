import UIKit
import XCTest

/// Where a screen lies under bars, in which order a view does things, and bars that go. The numbers are those of Apple's simulator.
@MainActor final class EdgeTests: XCTestCase {
    private func whole(_ c: UIViewController) -> UIWindow { let w = UIWindow(windowScene: UIApplication.shared.connectedScenes.first as! UIWindowScene); w.rootViewController = c; w.makeKeyAndVisible(); w.layoutIfNeeded(); return w }
    private func said(_ v: UIView) -> String { let r = v.convert(v.bounds, to: nil), e = v.safeAreaInsets; return [r.minY, r.height, e.top, e.bottom].map { "\(Int($0))" }.joined(separator: " ") }

    func testAViewGoesUnderBarsOrEndsAtThem() {
        let c = UIViewController(), nav = UINavigationController(rootViewController: c), tabs = UITabBarController()
        tabs.viewControllers = [nav, UIViewController()]
        let w = whole(tabs)
        defer { w.isHidden = true }
        for (edges, clear, want) in [(UIRectEdge.all, true, "0 874 116 83"), ([], true, "116 675 0 0"), (.top, true, "0 791 116 0"), (.bottom, true, "116 758 0 83"), (.all, false, "116 675 0 0"), (.bottom, false, "116 675 0 0")] {
            c.edgesForExtendedLayout = edges
            (nav.navigationBar.isTranslucent, tabs.tabBar.isTranslucent) = (clear, clear)
            w.layoutIfNeeded()
            XCTAssertEqual(said(c.view), want, "\(edges) \(clear)")
        }
        c.extendedLayoutIncludesOpaqueBars = true
        c.edgesForExtendedLayout = .all
        w.layoutIfNeeded()
        XCTAssertEqual(said(c.view), "0 874 116 34")
        // Tools without any take their room only from what doesn't go on under them.
        (nav.navigationBar.isTranslucent, tabs.tabBar.isTranslucent, nav.isToolbarHidden) = (true, true, false)
        w.layoutIfNeeded()
        XCTAssertEqual(said(c.view), "0 874 116 83")
        c.edgesForExtendedLayout = []
        w.layoutIfNeeded()
        XCTAssertEqual(said(c.view), "116 627 0 0")
    }
    func testABarGoesUp() async throws {
        let c = UITableViewController(), nav = UINavigationController(rootViewController: c), w = whole(nav)
        defer { w.isHidden = true }
        XCTAssertEqual(c.tableView.contentOffset.y, -116)
        nav.setNavigationBarHidden(true, animated: true)
        XCTAssertEqual(nav.navigationBar.frame, CGRect(x: 0, y: -54, width: 402, height: 54))
        XCTAssertEqual(c.tableView.contentOffset.y, -62)
        XCTAssertFalse(nav.navigationBar.isHidden)
        try await Task.sleep(for: .milliseconds(400))
        XCTAssertTrue(nav.navigationBar.isHidden)
        nav.setNavigationBarHidden(false, animated: false)
        w.layoutIfNeeded()
        XCTAssertEqual(c.tableView.contentOffset.y, -116)
    }

    private var heard: [String] = []
    private final class View: UIView {
        var name = "", ears: (String) -> Void = { _ in }
        override func updateProperties() { super.updateProperties(); ears("\(name) properties") }
        override func updateConstraints() { ears("\(name) constraints"); super.updateConstraints() }
        override func layoutSubviews() { super.layoutSubviews(); ears("\(name) layout") }
        override func traitCollectionDidChange(_ t: UITraitCollection?) { super.traitCollectionDidChange(t); ears("\(name) traits") }
        override func didMoveToWindow() { super.didMoveToWindow(); ears("\(name) window") }
        override func safeAreaInsetsDidChange() { super.safeAreaInsetsDidChange(); ears("\(name) safe") }
    }
    private final class Screen: UIViewController {
        var ears: (String) -> Void = { _ in }
        override func loadView() { let v = View(); v.name = "view"; v.ears = ears; view = v }
        override func viewWillAppear(_ a: Bool) { super.viewWillAppear(a); ears("will appear") }
        override func viewIsAppearing(_ a: Bool) { super.viewIsAppearing(a); ears("is appearing") }
        override func viewDidAppear(_ a: Bool) { super.viewDidAppear(a); ears("did appear") }
        override func viewWillLayoutSubviews() { super.viewWillLayoutSubviews(); ears("will layout") }
        override func viewDidLayoutSubviews() { super.viewDidLayoutSubviews(); ears("did layout") }
    }
    func testTheTurnOfEachView() async throws {
        let c = Screen(), w = whole(UIViewController())
        defer { w.isHidden = true }
        c.ears = { [weak self] in self?.heard.append($0) }
        func take() async throws -> [String] { try await Task.sleep(for: .milliseconds(60)); defer { heard = [] }; return heard }
        w.rootViewController = c
        var all = try await take()
        XCTAssertEqual(all.filter { $0 != "view safe" }, ["will appear", "view traits", "view window", "view properties", "is appearing", "will layout", "view layout", "did layout", "did appear"])
        // One in another: all of the outer one, and then all of the inner one. Nobody has constraints, and none is asked for any.
        let a = View(frame: CGRect(x: 0, y: 200, width: 50, height: 50)), b = View(frame: CGRect(x: 0, y: 0, width: 50, height: 50))
        for (v, n) in [(a, "a"), (b, "b")] { v.name = n; v.ears = c.ears }
        a.addSubview(b)
        c.view.addSubview(a)
        all = try await take()
        XCTAssertEqual(all, ["a traits", "b traits", "b window", "a window", "will layout", "view layout", "did layout", "a properties", "a layout", "b properties", "b layout"])
        a.setNeedsUpdateProperties()
        all = try await take()
        XCTAssertEqual(all, ["a properties"])
        // Who it is in may have to place others for its new size.
        a.frame.size.width = 80
        all = try await take()
        XCTAssertEqual(all, ["will layout", "view layout", "did layout", "a layout"])
    }
    func testByHandItIsToldInTwo() {
        let w = whole(UIViewController()), c = Screen()
        defer { w.isHidden = true }
        c.ears = { [weak self] in if $0.contains("appear") { self?.heard.append($0) } }
        c.beginAppearanceTransition(true, animated: false)
        XCTAssertEqual(heard, ["will appear"])
        c.endAppearanceTransition()
        XCTAssertEqual(heard, ["will appear", "is appearing", "did appear"])
    }
    private final class Rows: UITableViewController {
        override func tableView(_ t: UITableView, numberOfRowsInSection s: Int) -> Int { 60 }
        override func tableView(_ t: UITableView, cellForRowAt i: IndexPath) -> UITableViewCell { let c = UITableViewCell(); c.textLabel?.text = "Row \(i.row)"; return c }
    }
    func testATapTakesTheBarsAway() async throws {
        let c = Rows(), nav = UINavigationController(rootViewController: c), w = whole(nav)
        defer { w.isHidden = true }
        c.toolbarItems = [UIBarButtonItem(title: "Tool", style: .plain, target: nil, action: nil)]
        (nav.isToolbarHidden, nav.hidesBarsOnTap) = (false, true)
        try await Task.sleep(for: .milliseconds(50))
        let f = Finger(CGPoint(x: 200, y: 500), in: w); f.down(); f.up()
        try await Task.sleep(for: .milliseconds(400))
        XCTAssertTrue(nav.isNavigationBarHidden)
        XCTAssertTrue(nav.isToolbarHidden)
    }
}
