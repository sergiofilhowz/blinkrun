@_spi(Fingers) @_spi(Modules) import UIKit
import XCTest

/// What a bar of tabs has besides them. The places with something over the tabs are Apple's; those of the small row are SwiftUI's.
@MainActor final class TabMoreTests: XCTestCase {
    private final class Page: UIViewController {
        let list = UIScrollView()
        init(_ n: String) { super.init(nibName: nil, bundle: nil); title = n }
        required init?(coder: NSCoder) { nil }
        override func viewDidLoad() { super.viewDidLoad(); list.frame = view.bounds; list.contentSize = CGSize(width: 402, height: 3000); view.addSubview(list) }
    }
    private final class Hears: NSObject, UITabBarControllerDelegate {
        var said: [String] = []
        func tabBarController(_ c: UITabBarController, didSelectTab t: UITab, previousTab p: UITab?) { said.append("\(t.identifier) after \(p?.identifier ?? "none")") }
    }
    private func tab(_ n: String) -> UITab { UITab(title: n, image: UIImage(systemName: "star"), identifier: n) { _ in Page(n) } }
    private func shown(_ t: UITabBarController) -> UIWindow { let w = UIWindow.ofThePhone(); w.rootViewController = t; w.makeKeyAndVisible(); w.layoutIfNeeded(); return w }
    private func turn(_ s: TimeInterval = 0.6) { RunLoop.current.run(until: Date() + s) }

    func testAnAccessory() {
        let t = UITabBarController(tabs: [tab("One"), tab("Two")]), l = UILabel()
        t.bottomAccessory = UITabAccessory(contentView: l)
        let w = shown(t)
        XCTAssertEqual(l.convert(l.bounds, to: w), CGRect(x: 21, y: 735, width: 360, height: 48))
        XCTAssertEqual(l.traitCollection.tabAccessoryEnvironment, .regular)
        XCTAssertEqual(t.selectedViewController?.view.safeAreaInsets.bottom, 139)
        XCTAssertEqual(t.tabBar.subviews.filter { !$0.isHidden }.map(\.frame), [CGRect(x: 25, y: 4, width: 176, height: 54), CGRect(x: 201, y: 4, width: 176, height: 54)])
        t.bottomAccessory = nil
        w.layoutIfNeeded()
        XCTAssertNil(l.window)
        XCTAssertEqual(t.selectedViewController?.view.safeAreaInsets.bottom, 83)
    }
    func testARowThatGetsSmall() {
        let t = UITabBarController(tabs: [tab("One"), tab("Two")]), l = UILabel()
        t.bottomAccessory = UITabAccessory(contentView: l)
        t.tabBarMinimizeBehavior = .onScrollDown
        let w = shown(t), f = Finger(CGPoint(x: 200, y: 600), in: w)
        f.down()
        for y in stride(from: 590.0, through: 400, by: -10) { f.move(to: CGPoint(x: 200, y: y)) }
        turn()
        XCTAssertEqual(l.traitCollection.tabAccessoryEnvironment, .inline)
        XCTAssertEqual(l.convert(l.bounds, to: w), CGRect(x: 90, y: 798, width: 284, height: 48))
        XCTAssertEqual(t.selectedViewController?.view.safeAreaInsets.bottom, 83)
        f.up()
        let g = Finger(CGPoint(x: 52, y: 822), in: w)
        g.down(); g.up()
        turn()
        XCTAssertEqual(l.traitCollection.tabAccessoryEnvironment, .regular)
        XCTAssertEqual(t.selectedTab?.identifier, "One")
    }
    func testAGroup() {
        let h = Hears(), t = UITabBarController(), nav = UINavigationController(), three = tab("Three"), four = tab("Four")
        let g = UITabGroup(title: "Group", image: nil, identifier: "Group", children: [three, four]) { _ in Page("Own") }
        t.delegate = h
        t.tabs = [tab("One"), g]
        XCTAssertTrue(four.parent === g)
        XCTAssertTrue(t.tab(forIdentifier: "Four") === four)
        t.selectedTab = g
        XCTAssertEqual(t.selectedViewController?.title, "Own")
        XCTAssertTrue(t.selectedTab === g)
        t.selectedTab = four
        XCTAssertEqual(t.selectedViewController?.title, "Four")
        XCTAssertTrue(t.selectedTab === four)
        XCTAssertEqual(h.said, ["One after none", "Group after One", "Four after Group"])
        g.managingNavigationController = nav
        t.selectedTab = three
        XCTAssertTrue(t.selectedViewController === nav)
        XCTAssertEqual(nav.viewControllers.map(\.title), ["Own", "Three"])
    }
    func testTabsOfANarrowScreen() {
        let t = UITabBarController(tabs: [tab("One"), tab("Two"), tab("Three")])
        _ = shown(t)
        t.compactTabIdentifiers = ["Two", "Nobody"]
        XCTAssertEqual(t.tabBar.items?.map(\.title), ["Two"])
        XCTAssertEqual(t.selectedTab?.identifier, "One")
        XCTAssertNil(t.tabBar.selectedItem)
        t.compactTabIdentifiers = nil
        XCTAssertEqual(t.tabBar.items?.map(\.title), ["One", "Two", "Three"])
        XCTAssertEqual(t.tabBar.selectedItem?.title, "One")
    }
}
