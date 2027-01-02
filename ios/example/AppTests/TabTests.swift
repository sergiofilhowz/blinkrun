@_spi(Fingers) @_spi(Modules) import UIKit
@_spi(Modules) import QuartzCore
import XCTest
@testable import App

private func said(_ v: CGFloat) -> String { let r = (v * 1000).rounded() / 1000; return r == r.rounded() ? "\(Int(r))" : "\(Double(r))" }
private func said(_ r: CGRect) -> String { [r.minX, r.minY, r.width, r.height].map { said($0) }.joined(separator: " ") }
private func said(_ i: UIEdgeInsets) -> String { "\(said(i.top)) \(said(i.bottom))" }

/// Says when it comes and goes.
private final class Telling: UIViewController {
    static var log: [String] = []
    static func take() -> [String] { defer { log = [] }; return log }
    init(_ n: String) { super.init(nibName: nil, bundle: nil); title = n }
    required init?(coder: NSCoder) { nil }
    private func tell(_ w: String) { Self.log.append("\(title!) \(w)") }
    override func viewWillAppear(_ a: Bool) { super.viewWillAppear(a); tell("will") }
    override func viewDidAppear(_ a: Bool) { super.viewDidAppear(a); tell("did") }
    override func viewWillDisappear(_ a: Bool) { super.viewWillDisappear(a); tell("leaves") }
    override func viewDidDisappear(_ a: Bool) { super.viewDidDisappear(a); tell("left") }
}

/// Screens that stand beside one another: under tabs, and as pages. The numbers are those of an iPhone 17.
@MainActor final class TabTests: XCTestCase {
    private var window: UIWindow!
    override func setUp() async throws { window = UIWindow.ofThePhone(); Telling.log = [] }
    override func tearDown() async throws { window.isHidden = true; Frame.stands = nil }
    private func show(_ c: UIViewController) { window.rootViewController = c; window.makeKeyAndVisible(); window.layoutIfNeeded() }
    private func touch(_ x: CGFloat, _ y: CGFloat) { let f = Finger(CGPoint(x: x, y: y), in: window); f.down(); f.up(); window.layoutIfNeeded() }
    private func tabs(_ n: Int, wrapped: Bool = false) -> UITabBarController {
        let t = UITabBarController()
        t.viewControllers = (0..<n).map { i in
            let c = Telling("T\(i)"), all = wrapped ? UINavigationController(rootViewController: c) : c
            all.tabBarItem = UITabBarItem(title: "T\(i)", image: UIImage(systemName: "star"), tag: i)
            return all
        }
        show(t)
        return t
    }

    func testWhereABarOfTabsIs() {
        let t = tabs(3, wrapped: true), n = t.viewControllers![0] as! UINavigationController
        XCTAssertEqual(said(t.tabBar.convert(t.tabBar.bounds, to: nil)), "0 791 402 83")
        XCTAssertEqual([n.view.safeAreaInsets, n.topViewController!.view.safeAreaInsets].map { said($0) }, ["62 83", "116 83"])
        t.setTabBarHidden(true, animated: false)
        window.layoutIfNeeded()
        XCTAssertEqual(said(n.view.safeAreaInsets), "62 34")
        t.setTabBarHidden(false, animated: false)
        let c = UIViewController()
        c.hidesBottomBarWhenPushed = true
        n.pushViewController(c, animated: false)
        window.layoutIfNeeded()
        XCTAssertEqual(said(c.view.safeAreaInsets), "116 34")
    }
    /// A screen that doesn't want the bar hides it as soon as it is pushed, also where nothing was ever shown.
    func testTheBarIsHiddenWhileAPushedScreenDoesntWantIt() {
        func pair() -> (UITabBarController, UINavigationController, UIViewController) {
            let t = UITabBarController(), n = UINavigationController(rootViewController: UIViewController()), c = UIViewController()
            t.viewControllers = [n]
            c.hidesBottomBarWhenPushed = true
            return (t, n, c)
        }
        let (t, n, c) = pair()
        XCTAssertFalse(t.tabBar.isHidden)
        n.pushViewController(c, animated: false)
        XCTAssertTrue(t.tabBar.isHidden)
        // A window without a scene knows of nothing that is kept clear; its bar is as high as the phone's.
        let (t2, n2, c2) = pair(), w = UIWindow(frame: UIScreen.main.bounds)
        w.rootViewController = t2
        w.isHidden = false
        defer { w.isHidden = true }
        w.layoutIfNeeded()
        XCTAssertEqual(t2.tabBar.frame, CGRect(x: 0, y: 791, width: 402, height: 83))
        n2.pushViewController(c2, animated: false)
        XCTAssertTrue(t2.tabBar.isHidden)
        w.layoutIfNeeded()
        XCTAssertTrue(t2.tabBar.isHidden)
        n2.popViewController(animated: false)
        XCTAssertFalse(t2.tabBar.isHidden)
    }
    private final class Page: UIViewController {
        let n: Int, heard: (String) -> Void
        init(_ n: Int, _ heard: @escaping (String) -> Void) { (self.n, self.heard) = (n, heard); super.init(nibName: nil, bundle: nil); hidesBottomBarWhenPushed = n > 1 }
        required init?(coder: NSCoder) { nil }
        private var hidden: String { tabBarController?.tabBar.isHidden == true ? "without a bar" : "with a bar" }
        override func viewSafeAreaInsetsDidChange() { super.viewSafeAreaInsetsDidChange(); heard("\(n) \(Int(view.safeAreaInsets.bottom))") }
        override func viewWillAppear(_ a: Bool) { super.viewWillAppear(a); heard("\(n) will \(hidden)") }
        override func viewDidAppear(_ a: Bool) { super.viewDidAppear(a); heard("\(n) did \(hidden)") }
    }
    /// Measured: a bar that goes or comes without a motion does so before the push returns, with all that the screens hear of it. With a motion the
    /// screen hears that it comes first, and then there is no bar any more, whose glass is seen for a moment after that.
    func testWhatScreensHearOfABarThatGoes() async {
        var all: [String] = []
        func heard() -> [String] { defer { all = [] }; return all }
        let t = UITabBarController(), n = UINavigationController(rootViewController: Page(1) { all.append($0) }), two = Page(2) { all.append($0) }, three = Page(3) { all.append($0) }
        t.viewControllers = [n, UIViewController()]
        show(t)
        await until { all.count == 3 }
        XCTAssertEqual(heard(), ["1 will with a bar", "1 83", "1 did with a bar"])
        n.pushViewController(two, animated: false)
        XCTAssertEqual(heard(), ["2 will with a bar", "2 83", "2 34", "2 did with a bar"])
        XCTAssertTrue(t.tabBar.isHidden)
        // It stays where it is.
        XCTAssertEqual(t.tabBar.frame.minY, 791)
        n.popViewController(animated: false)
        XCTAssertEqual(heard(), ["1 will without a bar", "1 34", "1 83", "1 did without a bar"])
        XCTAssertFalse(t.tabBar.isHidden)
        n.pushViewController(three, animated: true)
        XCTAssertFalse(t.tabBar.isHidden)
        await until { all.count > 1 }
        XCTAssertEqual(all.prefix(2), ["3 will with a bar", "3 34"])
        XCTAssertTrue(t.tabBar.isHidden)
        XCTAssertEqual(t.tabBar.alpha, 0)
        await until { t.tabBar.alpha == 1 && all.count > 2 }
        XCTAssertEqual(heard().last, "3 did without a bar")
        // What is said after the push changes nothing, and who is taken away keeps what it had to keep clear.
        three.hidesBottomBarWhenPushed = false
        window.layoutIfNeeded()
        XCTAssertTrue(t.tabBar.isHidden)
        t.selectedIndex = 1
        XCTAssertEqual(n.view.safeAreaInsets.bottom, 34)
    }
    /// The app's own word makes it see-through as well, and pushes and pops leave it so.
    func testABarThatTheAppHides() async {
        let t = tabs(2, wrapped: true), n = t.viewControllers![0] as! UINavigationController
        t.isTabBarHidden = true
        XCTAssertEqual([t.tabBar.isHidden ? 1 : 0, t.tabBar.alpha, n.view.safeAreaInsets.bottom], [1, 0, 34])
        let c = UIViewController()
        c.hidesBottomBarWhenPushed = true
        n.pushViewController(c, animated: false)
        n.popViewController(animated: false)
        XCTAssertTrue(t.tabBar.isHidden)
        t.setTabBarHidden(false, animated: true)
        XCTAssertEqual([t.tabBar.isHidden ? 1 : 0, t.tabBar.alpha, n.view.safeAreaInsets.bottom], [0, 1, 83])
    }
    func testAScreenIsMadeWhenItsTabIsChosen() async {
        let t = tabs(3), all = t.viewControllers!
        await arrives()
        XCTAssertEqual(all.map(\.isViewLoaded), [true, false, false])
        XCTAssertEqual(Telling.take(), ["T0 will", "T0 did"])
        t.selectedIndex = 2
        window.layoutIfNeeded()
        await arrives()
        XCTAssertEqual(all.map(\.isViewLoaded), [true, false, true])
        XCTAssertEqual(Telling.take(), ["T2 will", "T0 leaves", "T0 left", "T2 did"])
        XCTAssertTrue(t.selectedViewController === all[2])
        XCTAssertNil(all[0].view.window)
    }
    private final class Judge: NSObject, UITabBarControllerDelegate {
        var log: [String] = [], lets = true
        func tabBarController(_ t: UITabBarController, shouldSelect c: UIViewController) -> Bool { log.append("may \(c.title!)"); return lets }
        func tabBarController(_ t: UITabBarController, didSelect c: UIViewController) { log.append("did \(c.title!)") }
    }
    func testAFingerChoosesATab() {
        let t = tabs(3), d = Judge()
        t.delegate = d
        touch(287, 822)
        XCTAssertEqual(t.selectedIndex, 2)
        d.lets = false
        touch(115, 822)
        XCTAssertEqual(t.selectedIndex, 2)
        XCTAssertEqual(d.log, ["may T2", "did T2", "may T0"])
        // Nobody is asked about what the app does itself.
        t.selectedIndex = 0
        XCTAssertEqual(d.log.count, 3)
    }
    func testMoreTabsThanThereIsRoomFor() {
        let t = tabs(7)
        XCTAssertEqual(t.tabBar.items?.count, 5)
        t.selectedIndex = 6
        window.layoutIfNeeded()
        XCTAssertEqual(t.selectedIndex, 6)
        XCTAssertNotNil(t.viewControllers![6].view.window)
    }

    private final class Book: NSObject, UIPageViewControllerDataSource, UIPageViewControllerDelegate {
        let all = (0..<4).map { Telling("\($0)") }
        var turned: [String] = []
        private func by(_ c: UIViewController, _ d: Int) -> UIViewController? { let i = all.firstIndex { $0 === c }! + d; return all.indices.contains(i) ? all[i] : nil }
        func pageViewController(_ p: UIPageViewController, viewControllerBefore c: UIViewController) -> UIViewController? { by(c, -1) }
        func pageViewController(_ p: UIPageViewController, viewControllerAfter c: UIViewController) -> UIViewController? { by(c, 1) }
        func pageViewController(_ p: UIPageViewController, didFinishAnimating: Bool, previousViewControllers was: [UIViewController], transitionCompleted on: Bool) { turned.append("\(was[0].title!) \(on)") }
        func presentationCount(for p: UIPageViewController) -> Int { 4 }
        func presentationIndex(for p: UIPageViewController) -> Int { 0 }
    }
    func testPagesAndTheirDots() async {
        let b = Book(), p = UIPageViewController(transitionStyle: .scroll, navigationOrientation: .horizontal)
        (p.dataSource, p.delegate) = (b, b)
        p.setViewControllers([b.all[0]], direction: .forward, animated: false)
        show(p)
        await arrives()
        XCTAssertEqual(said(b.all[0].view.convert(b.all[0].view.bounds, to: nil)), "0 0 402 814.333")
        XCTAssertEqual(said(b.all[0].view.safeAreaInsets), "62 34")
        XCTAssertEqual(Telling.take(), ["0 will", "0 did"])
        p.setViewControllers([b.all[2]], direction: .forward, animated: false)
        window.layoutIfNeeded()
        XCTAssertEqual(p.viewControllers!.map { $0.title! }, ["2"])
        XCTAssertNil(b.all[0].view.window)
        XCTAssertEqual(b.turned, [])
    }
}

/// Columns beside one another, which are one stack of screens on a phone.
@MainActor final class SplitTests: XCTestCase {
    private var window: UIWindow!
    override func setUp() async throws { window = UIWindow.ofThePhone(); Telling.log = [] }
    override func tearDown() async throws { window.isHidden = true }
    private final class Judge: NSObject, UISplitViewControllerDelegate {
        var top = UISplitViewController.Column.secondary, log: [String] = []
        func splitViewController(_ s: UISplitViewController, topColumnForCollapsingToProposedTopColumn c: UISplitViewController.Column) -> UISplitViewController.Column { top }
        func splitViewController(_ s: UISplitViewController, willShow c: UISplitViewController.Column) { log.append("shows \(c.rawValue)") }
        func splitViewController(_ s: UISplitViewController, willHide c: UISplitViewController.Column) { log.append("hides \(c.rawValue)") }
        func take() -> [String] { defer { log = [] }; return log }
    }
    private func split(_ d: Judge? = nil) -> (UISplitViewController, UINavigationController) {
        let s = UISplitViewController(style: .doubleColumn)
        s.delegate = d
        s.setViewController(Telling("First"), for: .primary)
        s.setViewController(Telling("Second"), for: .secondary)
        window.rootViewController = s
        window.makeKeyAndVisible()
        window.layoutIfNeeded()
        return (s, s.viewController(for: .primary)!.navigationController!)
    }
    private func line(_ n: UINavigationController) -> [String] { n.viewControllers.map { ($0 as? UINavigationController)?.viewControllers.first?.title ?? $0.title ?? "" } }

    func testTheyAreOneStack() async {
        // What the test before this one showed may still be on its way.
        await arrives()
        _ = Telling.take()
        let (s, n) = split()
        await arrives()
        XCTAssertTrue(s.isCollapsed)
        XCTAssertEqual(line(n), ["First", "Second"])
        XCTAssertTrue(n.viewControllers[1] is UINavigationController)
        XCTAssertEqual(Telling.take(), ["Second will", "Second did"])
        XCTAssertTrue(s.viewController(for: .secondary)!.splitViewController === s)
        // One bar for all of them, with a way back
        XCTAssertEqual(n.navigationBar.items?.map { $0.title! }, ["First", "Second"])
    }
    func testWhichIsSeen() {
        let d = Judge()
        d.top = .primary
        let (s, n) = split(d)
        XCTAssertEqual(line(n), ["First"])
        _ = d.take()
        UIView.performWithoutAnimation { s.show(.secondary) }
        XCTAssertEqual([line(n), d.take()], [["First", "Second"], ["hides 0"]])
        UIView.performWithoutAnimation { s.show(.primary) }
        XCTAssertEqual([line(n), d.take()], [["First"], ["hides 2"]])
    }
    func testAnotherDetail() {
        let d = Judge()
        d.top = .primary
        let (s, n) = split(d)
        UIView.performWithoutAnimation { s.showDetailViewController(Telling("Third"), sender: nil) }
        XCTAssertEqual(line(n), ["First", "Third"])
        XCTAssertEqual(s.viewController(for: .secondary)?.title, "Third")
        // More screens go on from there.
        (n.viewControllers[1] as? UINavigationController)?.pushViewController(Telling("Deep"), animated: false)
        XCTAssertEqual(n.navigationBar.items?.map { $0.title! }, ["First", "Third", "Deep"])
        n.popToRootViewController(animated: false)
        XCTAssertEqual(line(n), ["First"])
    }
}
