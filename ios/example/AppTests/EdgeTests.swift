@_spi(Fingers) import UIKit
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
    private final class Saying: UIWindow { var says = UIEdgeInsets.zero; override var safeAreaInsets: UIEdgeInsets { says } }
    /// What a window of an app's own says is clear goes for the screen in it, but the hour keeps its room and tabs keep theirs.
    func testAWindowSaysItselfWhatIsClear() {
        for (says, root, tabbed, far) in [(UIEdgeInsets(top: 20, left: 5, bottom: 30, right: 10), "54 5 30 10", "54 5 83 10", "0 0 30 10"), (.zero, "54 0 0 0", "54 0 83 0", "0 0 0 0"), (UIEdgeInsets(top: 70, left: 0, bottom: 0, right: 0), "70 0 0 0", "70 0 83 0", "0 0 0 0")] {
            let w = Saying(frame: CGRect(x: 0, y: 0, width: 320, height: 480)), c = UIViewController(), tabs = UITabBarController()
            func said(_ v: UIView) -> String { let e = v.safeAreaInsets; return [e.top, e.left, e.bottom, e.right].map { "\(Int($0))" }.joined(separator: " ") }
            w.says = says
            w.rootViewController = c; w.isHidden = false
            defer { w.isHidden = true }
            XCTAssertEqual(said(c.view), root)
            // However far it lies beyond an edge, it gets no more than there is at that edge.
            c.view.frame.origin = CGPoint(x: 10000, y: 10000)
            XCTAssertEqual(said(c.view), far)
            tabs.viewControllers = [UITableViewController(), UIViewController()]
            w.rootViewController = tabs; tabs.view.layoutIfNeeded()
            XCTAssertEqual(said(tabs.viewControllers![0].view), tabbed)
        }
    }
    /// The view of a window's controller that goes by constraints alone is held at the window's edges by the window, and alone it is as small as they let it.
    func testAScreenThatGoesByConstraintsFillsItsWindow() {
        let w = UIWindow(frame: CGRect(x: 0, y: 0, width: 320, height: 480)), c = UIViewController(), inner = UIView()
        c.view.translatesAutoresizingMaskIntoConstraints = false
        inner.translatesAutoresizingMaskIntoConstraints = false
        c.view.addSubview(inner)
        NSLayoutConstraint.activate([inner.topAnchor.constraint(equalTo: c.view.topAnchor), inner.bottomAnchor.constraint(equalTo: c.view.bottomAnchor), inner.leftAnchor.constraint(equalTo: c.view.leftAnchor), inner.rightAnchor.constraint(equalTo: c.view.rightAnchor)])
        let middle = c.view.center
        c.view.layoutIfNeeded()
        XCTAssertEqual(c.view.frame, CGRect(origin: middle, size: .zero))
        w.rootViewController = c; w.isHidden = false
        defer { w.isHidden = true }
        XCTAssertEqual(w.constraints.count, 4)
        w.layoutIfNeeded()
        XCTAssertEqual([c.view.frame, inner.frame], [w.bounds, w.bounds])
        w.frame.size = CGSize(width: 200, height: 300); w.layoutIfNeeded()
        XCTAssertEqual([c.view.frame, inner.frame], [w.bounds, w.bounds])
    }
    func testAScreenThatEndsOverToolsKeepsWhatTheyTakeBesides() {
        let c = UIViewController(), nav = UINavigationController(rootViewController: c)
        c.toolbarItems = [UIBarButtonItem(title: "Tool", style: .plain, target: nil, action: nil)]
        nav.isToolbarHidden = false
        let w = whole(nav)
        defer { w.isHidden = true }
        for (edges, want) in [(UIRectEdge.all, "0 874 116 86"), ([], "116 710 0 52"), (.top, "0 826 116 52"), (.bottom, "116 758 0 86")] {
            c.edgesForExtendedLayout = edges
            w.layoutIfNeeded()
            XCTAssertEqual(said(c.view), want, "\(edges)")
        }
    }
    func testAPictureIsNoHigherThanItsRow() {
        final class Rows: UITableViewController {
            override func tableView(_ t: UITableView, numberOfRowsInSection: Int) -> Int { 3 }
            override func tableView(_ t: UITableView, cellForRowAt i: IndexPath) -> UITableViewCell {
                let c = UITableViewCell(style: i.row == 1 ? .subtitle : .default, reuseIdentifier: nil), size = [CGSize(width: 750, height: 750), CGSize(width: 300, height: 100), CGSize(width: 20, height: 20)][i.row]
                c.textLabel?.text = "Row"
                c.detailTextLabel?.text = "More"
                c.imageView?.image = UIGraphicsImageRenderer(size: size).image { UIColor.red.setFill(); $0.fill(CGRect(origin: .zero, size: size)) }
                return c
            }
        }
        let c = Rows(), w = whole(c)
        defer { w.isHidden = true }
        XCTAssertEqual(c.tableView.visibleCells.map(\.frame.height), [52, 62, 52])
        XCTAssertEqual(c.tableView.visibleCells.map { $0.imageView!.frame }, [CGRect(x: 16, y: 0, width: 52, height: 52), CGRect(x: 16, y: 0, width: 186, height: 62), CGRect(x: 16, y: 16, width: 20, height: 20)])
        XCTAssertEqual(c.tableView.visibleCells[0].textLabel!.frame.minX, 83)
    }
    func testABarGoesUp() async throws {
        let c = UITableViewController(), nav = UINavigationController(rootViewController: c), w = whole(nav)
        defer { w.isHidden = true }
        XCTAssertEqual(c.tableView.contentOffset.y, -116)
        nav.setNavigationBarHidden(true, animated: true)
        XCTAssertEqual(nav.navigationBar.frame, CGRect(x: 0, y: -54, width: 402, height: 54))
        XCTAssertEqual(c.tableView.contentOffset.y, -62)
        XCTAssertFalse(nav.navigationBar.isHidden)
        // By the app's word it takes as long as the system says, whatever a finger does.
        XCTAssertEqual(nav.navigationBar.layer.animationKeys()?.compactMap { nav.navigationBar.layer.animation(forKey: $0)?.duration }.max(), UINavigationController.hideShowBarDuration)
        // It is up after that, and later on a machine with much to do.
        for _ in 0..<50 where !nav.navigationBar.isHidden { try await Task.sleep(for: .milliseconds(50)) }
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
        XCTAssertFalse(nav.isToolbarHidden, "the one at the bottom stays")
    }

    private final class Told: UIViewController {
        let ears: (String) -> Void
        init(_ t: String, _ f: @escaping (String) -> Void) { ears = f; super.init(nibName: nil, bundle: nil); title = t }
        required init?(coder: NSCoder) { nil }
        private func say(_ s: String) { ears("\(title!) \(s)") }
        override func viewDidLoad() { super.viewDidLoad(); say("load") }
        override func viewWillAppear(_ a: Bool) { super.viewWillAppear(a); say("will \(isMovingToParent)") }
        override func viewDidLayoutSubviews() { super.viewDidLayoutSubviews(); say("laid") }
        override func viewDidAppear(_ a: Bool) { super.viewDidAppear(a); say("did") }
        override func viewWillDisappear(_ a: Bool) { super.viewWillDisappear(a); say("goes \(isMovingFromParent)") }
        override func viewDidDisappear(_ a: Bool) { super.viewDidDisappear(a); say("gone") }
        override func didMove(toParent p: UIViewController?) { super.didMove(toParent: p); say("moved \(p != nil)") }
    }
    private final class Lays: UIView { var then: (() -> Void)?; override func layoutSubviews() { super.layoutSubviews(); then?() } }
    /// What a layout asks for waits for the next picture; who asks right after it is laid out at the end of that turn all the same.
    func testALayoutThatAsksForAnotherHoldsNobodyUp() async {
        let c = UIViewController(), w = whole(c), one = Lays(frame: CGRect(x: 0, y: 0, width: 10, height: 10)), two = Lays(frame: CGRect(x: 0, y: 20, width: 10, height: 10))
        defer { w.isHidden = true }
        [one, two].forEach(c.view.addSubview)
        await arrives()
        var all: [String] = []
        one.then = { [unowned one, unowned two] in
            one.then = nil
            one.setNeedsLayout()
            DispatchQueue.main.async {
                two.then = { all.append("laid") }
                two.setNeedsLayout()
                DispatchQueue.main.async { all.append("next") }
            }
        }
        one.setNeedsLayout()
        await arrives()
        XCTAssertEqual(all, ["laid", "next"])
    }
    func testWhatAControllerHearsAndWhen() async {
        let w = whole(UIViewController()), say: (String) -> Void = { [weak self] in self?.heard.append($0) }, a = Told("a", say), b = Told("b", say), c = Told("c", say), d = Told("d", say)
        defer { w.isHidden = true }
        func take() async -> [String] { heard.append("returns"); DispatchQueue.main.async { say("next") }; await arrives(); defer { heard = [] }; return heard }
        // One that another is pushed over before the stack is laid out isn't made. The main queue has its turn after the layout.
        let n = UINavigationController(rootViewController: a)
        n.pushViewController(b, animated: false)
        heard = []
        w.rootViewController = n
        var all = await take()
        XCTAssertFalse(a.isViewLoaded)
        XCTAssertEqual(all, ["returns", "b load", "b will true", "b laid", "next", "b did", "b moved true"])
        // Without a motion it is there before it is laid out.
        n.pushViewController(c, animated: false)
        all = await take()
        XCTAssertEqual(all.filter { $0 != "next" }, ["returns", "c load", "b goes false", "c will true", "b gone", "c did", "c moved true", "c laid"])
        // The view is made in the call, so that somebody can fill it.
        c.present(d, animated: false)
        XCTAssertEqual(heard, ["d load"])
        all = await take()
        XCTAssertEqual(all, ["d load", "returns", "d will false", "d laid", "next", "d did"])
        c.dismiss(animated: false)
        _ = await take()
        // A child that comes and goes by the app's word
        let e = Told("e", say)
        c.addChild(e)
        c.view.addSubview(e.view)
        e.didMove(toParent: c)
        all = await take()
        XCTAssertEqual(all.filter { !$0.hasPrefix("c ") }, ["e load", "e will true", "e moved true", "returns", "e laid", "e did", "e moved true", "next"])
        e.willMove(toParent: nil)
        e.view.removeFromSuperview()
        e.removeFromParent()
        all = await take()
        XCTAssertEqual(all.filter { !$0.hasPrefix("c ") }, ["e goes true", "e moved false", "returns", "e gone", "e moved false", "next"])
    }
}
