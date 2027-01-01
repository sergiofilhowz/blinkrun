@_spi(Fingers) @_spi(Modules) import UIKit
@_spi(Modules) import QuartzCore
import XCTest
@testable import App

/// UISearchController: what it says when, and what becomes of it with the screen that it searches. As an iPhone 17 does it.
@MainActor final class SeekTests: XCTestCase {
    private final class Ends: NSObject, UISearchResultsUpdating { var said: [String] = []; func updateSearchResults(for c: UISearchController) { said.append(c.searchBar.text ?? "nil") } }
    private var window: UIWindow!, ends = Ends(), seek: UISearchController!, nav: UINavigationController!
    override func setUp() async throws {
        window = UIWindow(frame: UIScreen.main.bounds)
        (ends, seek) = (Ends(), UISearchController(searchResultsController: nil))
        let c = UIViewController()
        c.title = "Home"
        c.navigationItem.searchController = seek
        seek.searchResultsUpdater = ends
        nav = UINavigationController(rootViewController: c)
        window.rootViewController = nav
        window.makeKeyAndVisible()
        window.layoutIfNeeded()
    }
    override func tearDown() async throws { window.isHidden = true; Frame.stands = nil }

    func testScopesStayUntilItEnds() {
        seek.searchBar.scopeButtonTitles = ["All", "Some"]
        UIView.performWithoutAnimation { seek.isActive = true }
        XCTAssertFalse(seek.searchBar.showsScopeBar)
        seek.searchBar.searchTextField.insertText("a")
        XCTAssertTrue(seek.searchBar.showsScopeBar)
        seek.searchBar.searchTextField.deleteBackward()
        XCTAssertTrue(seek.searchBar.showsScopeBar, "though nothing is typed any more")
        XCTAssertEqual(ends.said, ["", "a", ""])
        nav.topViewController!.dismiss(animated: false)
        XCTAssertFalse(seek.searchBar.showsScopeBar)
        XCTAssertEqual(ends.said, ["", "a", "", ""])
    }
    func testItEndsWithItsScreen() {
        UIView.performWithoutAnimation { seek.isActive = true }
        nav.pushViewController(UIViewController(), animated: false)
        window.layoutIfNeeded()
        XCTAssertTrue(seek.isActive, "a screen that another is over is still searched")
        nav.setViewControllers([UIViewController()], animated: false)
        window.layoutIfNeeded()
        XCTAssertFalse(seek.isActive)
        XCTAssertNil(nav.presentedViewController)
    }
}
