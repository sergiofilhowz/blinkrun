import SwiftUI
import UIKit
import XCTest

/// Writes down what a controller hears.
private final class Told: UIViewController {
    var all: [String] = [], may = UIInterfaceOrientationMask.allButUpsideDown
    override var supportedInterfaceOrientations: UIInterfaceOrientationMask { may }
    private func say(_ s: String) { all.append(s) }
    private func said(_ i: UIEdgeInsets) -> String { [i.top, i.left, i.bottom, i.right].map { "\(Int($0))" }.joined(separator: " ") }
    private var state: String { "\(Int(view.bounds.width))x\(Int(view.bounds.height)) \(traitCollection.verticalSizeClass == .compact ? "low" : "high")" }
    override func viewWillTransition(to size: CGSize, with c: any UIViewControllerTransitionCoordinator) {
        say("goes to \(Int(size.width))x\(Int(size.height)) from \(state)")
        super.viewWillTransition(to: size, with: c)
        c.animate { _ in self.say("along \(self.state)") } completion: { _ in self.say("there \(self.state)") }
    }
    override func viewSafeAreaInsetsDidChange() { super.viewSafeAreaInsetsDidChange(); say("clear of \(said(view.safeAreaInsets))") }
    override func viewDidLoad() {
        super.viewDidLoad()
        registerForTraitChanges([UITraitVerticalSizeClass.self]) { (c: Told, old: UITraitCollection) in c.say("class \(old.verticalSizeClass.rawValue) to \(c.traitCollection.verticalSizeClass.rawValue)") }
    }
}
private struct Room: View {
    let say: (String) -> Void
    @Environment(\.verticalSizeClass) private var tall
    var body: some View {
        GeometryReader { g in
            let now = "\(Int(g.size.width))x\(Int(g.size.height)) \(Int(g.safeAreaInsets.top)) \(Int(g.safeAreaInsets.leading)) \(Int(g.safeAreaInsets.bottom)) \(Int(g.safeAreaInsets.trailing))"
            Color.clear.onChange(of: now, initial: true) { _, v in say(v) }.onChange(of: tall) { _, v in say(v == .compact ? "low" : "high") }
        }
    }
}

private final class Rows: UITableViewController {
    override func tableView(_ t: UITableView, numberOfRowsInSection s: Int) -> Int { 3 }
    override func tableView(_ t: UITableView, titleForHeaderInSection s: Int) -> String? { "Head" }
    override func tableView(_ t: UITableView, cellForRowAt i: IndexPath) -> UITableViewCell {
        let c = UITableViewCell(style: .default, reuseIdentifier: nil)
        (c.textLabel!.text, c.imageView!.image, c.accessoryType) = ("Five", UIImage(systemName: "gear"), .disclosureIndicator)
        return c
    }
}

/// The phone on its side. The numbers are those of an iPhone 17.
@MainActor final class TurnTests: XCTestCase {
    private var window: UIWindow!, scene: UIWindowScene!
    private func open(_ c: UIViewController) { window = .ofThePhone(); scene = window.windowScene; window.rootViewController = c; window.makeKeyAndVisible(); window.layoutIfNeeded() }
    private func stand(_ m: UIInterfaceOrientationMask) async -> String? {
        var wrong: String?
        scene.requestGeometryUpdate(.iOS(interfaceOrientations: m)) { wrong = $0.localizedDescription }
        try? await Task.sleep(for: .milliseconds(900))
        return wrong
    }
    override func tearDown() async throws { if let scene { scene.requestGeometryUpdate(.iOS(interfaceOrientations: .portrait)) }; window?.isHidden = true; window = nil; try await Task.sleep(for: .milliseconds(700)) }

    /// A screen that wants to stay as it is: it is asked once, the phone doesn't turn it, the app's own word does.
    func testAScreenThatStays() async {
        final class Stays: UIViewController {
            var locked = true, asked = 0, margins: [UIEdgeInsets] = []
            override var prefersInterfaceOrientationLocked: Bool { asked += 1; return locked }
            override func viewLayoutMarginsDidChange() { super.viewLayoutMarginsDidChange(); margins.append(view.layoutMargins) }
        }
        let c = Stays(), k = Stays()
        open(c); c.addChild(k); c.view.addSubview(k.view); k.didMove(toParent: c); k.view.frame = c.view.bounds
        XCTAssertTrue(scene.effectiveGeometry.isInterfaceOrientationLocked)
        XCTAssertEqual(c.asked, 1)
        (c.margins, k.margins) = ([], [])
        let wrong = await stand(.landscapeRight)
        XCTAssertNil(wrong); XCTAssertEqual(c.view.bounds.width, 874)
        XCTAssertEqual(c.margins, [UIEdgeInsets(top: 0, left: 78, bottom: 20, right: 78)]); XCTAssertEqual(k.margins, c.margins)
        XCTAssertEqual(c.asked, 1)
        c.locked = false; c.setNeedsUpdateOfPrefersInterfaceOrientationLocked()
        XCTAssertFalse(scene.effectiveGeometry.isInterfaceOrientationLocked); XCTAssertEqual(c.view.bounds.width, 874)
    }
    func testAControllerHearsOfEachStep() async {
        let c = Told()
        open(c)
        XCTAssertEqual(c.all, ["clear of 62 0 34 0"])
        c.all = []
        let wrong = await stand(.landscapeRight)
        XCTAssertNil(wrong)
        XCTAssertEqual(scene.interfaceOrientation, .landscapeRight)
        XCTAssertEqual(UIScreen.main.bounds, CGRect(x: 0, y: 0, width: 874, height: 402))
        XCTAssertEqual(c.all.filter { !$0.hasSuffix("20 0") }, ["goes to 874x402 from 402x874 high", "class 2 to 1", "clear of 0 62 20 62", "along 874x402 low", "there 874x402 low"])
        c.all = []
        _ = await stand(.portrait)
        XCTAssertEqual(c.all.first, "goes to 402x874 from 874x402 low")
        XCTAssertEqual(c.all.last, "there 402x874 high")
    }
    /// The rows of a plain list are as wide as the phone, and what is in them keeps clear of its corners and its camera.
    func testTheContentOfRowsStaysClearOfTheSides() async throws {
        let c = Rows()
        open(c)
        func places() throws -> [CGRect] {
            let t = c.tableView!
            t.layoutIfNeeded()
            let cell = try XCTUnwrap(t.cellForRow(at: IndexPath(row: 0, section: 0)))
            cell.layoutIfNeeded()
            let head = try XCTUnwrap(t.headerView(forSection: 0))
            head.layoutIfNeeded()
            return [cell.frame, cell.contentView.frame, cell.textLabel!.convert(cell.textLabel!.bounds, to: cell), head.contentView.frame].map { CGRect(x: ($0.minX * 3).rounded() / 3, y: 0, width: ($0.width * 3).rounded() / 3, height: 0) }
        }
        func row(_ x: CGFloat, _ w: CGFloat) -> CGRect { CGRect(x: x, y: 0, width: w, height: 0) }
        func close(_ a: [CGRect], _ b: [CGRect], line: UInt = #line) { for (a, b) in zip(a, b) { XCTAssertEqual(a.minX, b.minX, accuracy: 0.4, line: line); XCTAssertEqual(a.width, b.width, accuracy: 0.4, line: line) } }
        close(try places(), [row(0, 402), row(0, 371.667), row(55, 308.667), row(0, 402)])
        _ = await stand(.landscapeRight)
        close(try places(), [row(0, 874), row(62, 723.667), row(117, 660.667), row(62, 750)])
        c.tableView.insetsContentViewsToSafeArea = false
        // The content goes to the edge, and what is in it stays where it was: measured.
        close(try places(), [row(0, 874), row(0, 785.667), row(117, 660.667), row(0, 874)])
        _ = await stand(.portrait)
        close(try places(), [row(0, 402), row(0, 371.667), row(55, 308.667), row(0, 402)])
    }
    func testAWayThatTheControllerDoesntStandIsAnError() async {
        let c = Told()
        c.may = .portrait
        open(c)
        let wrong = await stand(.landscapeRight)
        XCTAssertEqual(wrong, "None of the requested orientations are supported by the view controller. Requested: landscapeRight; Supported: portrait")
        XCTAssertEqual(scene.interfaceOrientation, .portrait)
    }
    func testAViewOfSwiftUISeesItsRoomThenItsClass() async {
        var all: [String] = []
        open(UIHostingController(rootView: Room { all.append($0) }))
        _ = await stand(.landscapeLeft)
        _ = await stand(.portrait)
        XCTAssertEqual(all, ["402x778 62 0 34 0", "750x382 0 62 20 62", "low", "402x778 62 0 34 0", "high"])
    }
    /// The bars are lower, and tabs have their picture beside their name.
    func testBarsGetLower() async {
        let root = UIViewController(), tabs = UITabBarController(), pages = UINavigationController(rootViewController: root)
        root.title = "One"
        pages.tabBarItem = UITabBarItem(title: "One", image: UIImage(systemName: "star"), tag: 0)
        tabs.viewControllers = [pages]
        open(tabs)
        XCTAssertEqual(root.view.safeAreaInsets, UIEdgeInsets(top: 116, left: 0, bottom: 83, right: 0))
        _ = await stand(.landscapeRight)
        XCTAssertEqual(root.view.safeAreaInsets, UIEdgeInsets(top: 78, left: 62, bottom: 64, right: 62))
    }
}
