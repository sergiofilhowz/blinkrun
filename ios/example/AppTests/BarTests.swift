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
        // Nobody knows which of two is meant.
        let t = UIScrollView(frame: CGRect(x: 0, y: 400, width: 402, height: 100))
        s.addSubview(t)
        s.contentOffset.y = 300
        f.down(); f.up()
        wait(0.1)
        XCTAssertEqual(s.contentOffset.y, 352)
    }
}
