@_spi(Fingers) @_spi(Modules) import UIKit
@_spi(Modules) import QuartzCore
import XCTest
@testable import App

/// Bars that get lower as what is under them is scrolled. The numbers are those of an iPhone 17.
@MainActor final class BarTests: XCTestCase {
    private var window: UIWindow!
    override func setUp() async throws { window = UIWindow.ofThePhone() }
    override func tearDown() async throws { window.isHidden = true }
    private func wait(_ t: TimeInterval) { RunLoop.main.run(until: Date(timeIntervalSinceNow: t)) }
    private func scroll() -> UIScrollView {
        let s = UIScrollView(frame: CGRect(x: 0, y: 0, width: 402, height: 874))
        s.contentSize = CGSize(width: 402, height: 3000)
        return s
    }
    private func screen(_ make: (UIViewController) -> Void) -> UINavigationController {
        let c = UIViewController(), n = UINavigationController(rootViewController: c)
        c.title = "Things"
        n.navigationBar.prefersLargeTitles = true
        make(c)
        window.rootViewController = n
        window.makeKeyAndVisible()
        window.layoutIfNeeded()
        return n
    }
    /// How high the bar is, and where the content is.
    private func at(_ n: UINavigationController, _ s: UIScrollView) -> [CGFloat] { window.layoutIfNeeded(); return [n.navigationBar.frame.height, n.topViewController!.view.safeAreaInsets.top, s.contentOffset.y] }

    func testALargeTitleGoesWithWhatIsLowest() {
        let s = scroll(), n = screen { $0.view = s }
        XCTAssertEqual(at(n, s), [106, 168, -168])
        s.contentOffset.y = 132
        XCTAssertEqual(at(n, s), [54, 116, 184])
        // It stays away until the page begins lower than the bar ends.
        s.contentOffset.y = -116
        XCTAssertEqual(at(n, s), [54, 116, -116])
        s.contentOffset.y -= 52
        XCTAssertEqual(at(n, s), [106, 168, -220])
        // What isn't the first view of a screen has to be named.
        let t = scroll(), m = screen { $0.view.addSubview(UILabel()); $0.view.addSubview(t) }
        t.contentOffset.y = 132
        XCTAssertEqual(at(m, t), [106, 168, 132])
        m.topViewController!.setContentScrollView(t)
        m.view.setNeedsLayout()
        _ = at(m, t)
        t.contentOffset.y = 300
        XCTAssertEqual(at(m, t)[0], 54)
    }
    /// It goes on under the buttons, and once it is all there the small one takes its place in a time of its own, with the finger wherever it is.
    func testALargeTitleGivesWayInItsOwnTime() {
        let s = scroll(), n = screen { $0.view = s }
        s.backgroundColor = .white
        XCTAssertEqual(at(n, s), [106, 168, -168])
        Frame.stands = CACurrentMediaTime()
        defer { Frame.stands = nil }
        let f = Finger(CGPoint(x: 200, y: 600), in: window)
        f.down(); f.move(to: CGPoint(x: 200, y: 590))
        /// How dark the letters of both titles are at their darkest, above the page
        func inks(_ far: CGFloat, after t: Double) -> (large: Int, small: Int) {
            Frame.stands! += t
            f.move(to: CGPoint(x: 200, y: 590 - far))
            window.layoutIfNeeded()
            let p = Pixels(UIGraphicsImageRenderer(bounds: window.bounds).image { _ in window.drawHierarchy(in: window.bounds, afterScreenUpdates: true) })
            func darkest(_ r: CGRect) -> Int { stride(from: r.minY, to: r.maxY, by: 1 / 3.0).flatMap { y in stride(from: r.minX, to: r.maxX, by: 1 / 3.0).map { Int(p.at($0, y)[1]) } }.min() ?? 255 }
            return (darkest(CGRect(x: 16, y: 64, width: 70, height: 50)), darkest(CGRect(x: 180, y: 64, width: 42, height: 50)))
        }
        let under = inks(40, after: 0.1)
        XCTAssertLessThan(under.large, 10); XCTAssertGreaterThan(under.small, 235)
        XCTAssertGreaterThan(inks(53, after: 0.1).small, 235)
        let soon = inks(53, after: 0.06), later = inks(53, after: 0.14), done = inks(53, after: 1)
        XCTAssertTrue((60...180).contains(soon.large), "\(soon)"); XCTAssertGreaterThan(soon.small, 190)
        XCTAssertGreaterThan(later.large, 235); XCTAssertTrue((40...180).contains(later.small), "\(later)")
        XCTAssertLessThan(done.small, 10)
        // Back again as soon as it is below the edge
        _ = inks(50, after: 0.1)
        let back = inks(50, after: 1)
        XCTAssertLessThan(back.large, 10); XCTAssertGreaterThan(back.small, 235)
        f.up()
    }
    func testAFingerTakesTheSearchAwayAndThenTheTitle() {
        let s = scroll(), n = screen {
            $0.view = s
            $0.navigationItem.searchController = UISearchController(searchResultsController: nil)
            $0.navigationItem.preferredSearchBarPlacement = .stacked
        }
        XCTAssertEqual(at(n, s), [106, 168, -168])
        let f = Finger(CGPoint(x: 200, y: 400), in: window)
        func drag(to y: CGFloat) { f.move(to: CGPoint(x: 200, y: y)) }
        f.down(); drag(to: 410)
        drag(to: 440)
        XCTAssertEqual(at(n, s), [136, 198, -198])
        drag(to: 464)
        XCTAssertEqual(at(n, s), [160, 222, -222])
        drag(to: 380)
        XCTAssertEqual(at(n, s), [76, 138, -138])
        drag(to: 300)
        XCTAssertEqual(at(n, s), [54, 116, -58])
        f.up()
    }
    func testATapOnTheClock() {
        let s = scroll(), n = screen { $0.view = s }
        s.contentOffset.y = 900
        _ = at(n, s)
        let f = Finger(CGPoint(x: 200, y: 20), in: window)
        f.down(); f.up()
        wait(0.3)
        XCTAssertTrue((-160 ..< 300).contains(s.contentOffset.y))
        wait(0.9)
        XCTAssertEqual(at(n, s), [106, 168, -168])
        // One within another doesn't count while it is at its top.
        let t = UIScrollView(frame: CGRect(x: 0, y: 400, width: 402, height: 100))
        s.addSubview(t)
        s.contentOffset.y = 300
        f.down(); f.up()
        wait(1.2)
        XCTAssertEqual(at(n, s), [106, 168, -168])
    }
    /// Of two beside each other the one under the finger goes, and of two over each other first the upper one.
    func testATapOnTheClockWithTwo() {
        let v = UIView(frame: window.bounds), all = [CGRect(x: 0, y: 0, width: 201, height: 874), CGRect(x: 201, y: 0, width: 201, height: 400), CGRect(x: 201, y: 400, width: 201, height: 474)].map { UIScrollView(frame: $0) }
        for s in all { s.contentInsetAdjustmentBehavior = .never; s.contentSize = CGSize(width: 201, height: 3000); s.contentOffset.y = 900; v.addSubview(s) }
        window.rootViewController = UIViewController()
        window.rootViewController!.view = v
        window.makeKeyAndVisible()
        func tap(_ x: CGFloat) -> [CGFloat] { let f = Finger(CGPoint(x: x, y: 20), in: window); f.down(); f.up(); wait(1.2); return all.map(\.contentOffset.y) }
        XCTAssertEqual(tap(300), [900, 0, 900])
        XCTAssertEqual(tap(300), [900, 0, 0])
        XCTAssertEqual(tap(60), [0, 0, 0])
    }

    /// Says when it comes and goes.
    private final class Found: UIViewController {
        var log: [String] = []
        func take() -> [String] { defer { log = [] }; return log }
        override func viewWillAppear(_ a: Bool) { super.viewWillAppear(a); log.append("will") }
        override func viewDidAppear(_ a: Bool) { super.viewDidAppear(a); log.append("did") }
        override func viewWillDisappear(_ a: Bool) { super.viewWillDisappear(a); log.append("leaves") }
        override func viewDidDisappear(_ a: Bool) { super.viewDidDisappear(a); log.append("left") }
    }
    func testASearchIsPresentedByItsScreen() {
        let found = Found(), by = UISearchController(searchResultsController: found), n = screen { $0.navigationItem.searchController = by; $0.navigationItem.preferredSearchBarPlacement = .stacked }, home = n.topViewController!
        by.searchBar.scopeButtonTitles = ["All", "Some"]
        UIView.performWithoutAnimation { by.isActive = true }
        XCTAssertTrue(home.presentedViewController === by && by.presentingViewController === home && found.parent === by)
        // It is there from the beginning, and seen once there is something to look for.
        XCTAssertEqual(found.take(), ["will", "did"])
        XCTAssertTrue(found.view.isHidden)
        XCTAssertFalse(by.searchBar.showsScopeBar)
        by.searchBar.text = "a"
        window.layoutIfNeeded()
        XCTAssertFalse(found.view.isHidden)
        XCTAssertTrue(by.searchBar.showsScopeBar)
        XCTAssertEqual(n.navigationBar.frame.height, 90)
        // Another screen comes over it, and goes again.
        n.pushViewController(UIViewController(), animated: false)
        window.layoutIfNeeded()
        XCTAssertEqual(found.take(), ["leaves", "left"])
        n.popViewController(animated: false)
        window.layoutIfNeeded()
        XCTAssertEqual(found.take(), ["will", "did"])
        XCTAssertFalse(found.view.isHidden)
        UIView.performWithoutAnimation { home.dismiss(animated: false) }
        XCTAssertFalse(by.isActive)
        XCTAssertNil(home.presentedViewController)
        XCTAssertEqual(found.take(), ["leaves", "left"])
    }
    func testAFieldOfASearchAsATitle() {
        let b = UISearchBar(), n = screen { $0.navigationItem.titleView = b }
        func field() -> CGRect { window.layoutIfNeeded(); return b.searchTextField.convert(b.searchTextField.bounds, to: nil) }
        XCTAssertEqual(field(), CGRect(x: 16, y: 72, width: 370, height: 44))
        n.topViewController!.navigationItem.rightBarButtonItem = UIBarButtonItem(systemItem: .add)
        XCTAssertEqual(field(), CGRect(x: 16, y: 72, width: 318, height: 44))
        b.showsCancelButton = true
        XCTAssertEqual(field(), CGRect(x: 16, y: 72, width: 263, height: 44))
    }
}
