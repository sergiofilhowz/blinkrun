@_spi(Fingers) @_spi(Modules) import UIKit
import XCTest
@testable import App

/// The bar of a stack under a finger that swipes the page (hidesBarsOnSwipe), as Apple's simulator showed it
@MainActor final class SwipedBarTests: XCTestCase {
    private final class Page: UITableViewController {
        override func tableView(_ t: UITableView, numberOfRowsInSection s: Int) -> Int { 60 }
        override func tableView(_ t: UITableView, cellForRowAt i: IndexPath) -> UITableViewCell { UITableViewCell() }
    }
    private var window: UIWindow!, stack: UINavigationController!
    private var bar: CGFloat { (stack.navigationBar.layer.presentation() ?? stack.navigationBar.layer).position.y }
    private var page: UITableView { (stack.topViewController as! Page).tableView }
    override func setUp() async throws {
        window = .ofThePhone()
        stack = UINavigationController(rootViewController: Page())
        stack.topViewController!.navigationItem.title = "Page"
        stack.hidesBarsOnSwipe = true
        window.rootViewController = stack
        window.makeKeyAndVisible()
        await arrives()
    }
    override func tearDown() async throws { window.isHidden = true }
    /// Goes so far, a step each time, `pause` milliseconds apart.
    private func swipe(_ from: CGFloat, by: CGFloat, step: CGFloat, pause: Int, look: () -> Void = {}) async {
        let f = Finger(CGPoint(x: 200, y: from), in: window), n = Int(abs(by) / step)
        f.down()
        for k in 1...n { try? await Task.sleep(for: .milliseconds(pause)); f.move(to: CGPoint(x: 200, y: from + (by < 0 ? -step : step) * CGFloat(k))) }
        look()
        f.up()
    }
    func testASlowFingerTakesItAlongAndItComesBack() async {
        XCTAssertEqual(bar, 89)
        // 2 points each 20 ms: 100 points a second at the most
        await swipe(600, by: -40, step: 2, pause: 20) {
            XCTAssertTrue(stack.isNavigationBarHidden)
            XCTAssertEqual(bar, 89 - 18, accuracy: 2.1)
            XCTAssertEqual(stack.topViewController!.view.safeAreaInsets.top, 62)
            XCTAssertEqual(page.contentOffset.y, -62 + 18, accuracy: 2.1)
        }
        XCTAssertFalse(stack.isNavigationBarHidden)
        await until { page.contentOffset.y < -100 }
        // The page is where it was when the bar began to go.
        XCTAssertEqual(page.contentOffset.y, -116 + 10, accuracy: 2.1)
        await until { bar > 88.9 }
        XCTAssertEqual(bar, 89, accuracy: 0.1)
    }
    func testFromHalfOfItsWayItGoesOnByItself() async {
        await swipe(600, by: -70, step: 2, pause: 20)
        XCTAssertTrue(stack.isNavigationBarHidden)
        await until { bar < -26.9 }
        XCTAssertEqual(bar, -27, accuracy: 0.1)
        // Slowly down it stays away.
        await swipe(300, by: 100, step: 2, pause: 20)
        XCTAssertTrue(stack.isNavigationBarHidden)
    }
    func testAQuickOneTakesItAwayAndBringsItBack() async {
        await swipe(600, by: -300, step: 60, pause: 8)
        XCTAssertTrue(stack.isNavigationBarHidden)
        await until { bar < -26.9 && page.going == .stands }
        await swipe(300, by: 300, step: 60, pause: 8) { XCTAssertTrue(stack.isNavigationBarHidden) }
        XCTAssertFalse(stack.isNavigationBarHidden)
        await until { bar > 88.9 }
        XCTAssertEqual(bar, 89, accuracy: 0.1)
    }
}
