import XCTest
import UIKit

/// What a screen says where there is nothing in it.
@MainActor final class NothingTests: XCTestCase {
    private func words(_ v: UIView) -> [String] { ((v as? UILabel)?.text.map { [$0] } ?? []) + v.subviews.flatMap { words($0) } }

    func testAScreenSaysThatItIsEmpty() {
        final class Screen: UIViewController { var asked = 0; override func updateContentUnavailableConfiguration(using s: UIContentUnavailableConfigurationState) { asked += 1 } }
        let w = UIWindow(frame: CGRect(x: 0, y: 0, width: 402, height: 874)), c = Screen()
        w.rootViewController = c
        w.isHidden = false
        var empty = UIContentUnavailableConfiguration.empty()
        (empty.text, empty.secondaryText) = ("Nothing here", "Add something")
        c.contentUnavailableConfiguration = empty
        w.layoutIfNeeded()
        XCTAssertEqual(words(c.view).filter { !$0.isEmpty }, ["Nothing here", "Add something"])
        let before = c.asked
        c.setNeedsUpdateContentUnavailableConfiguration()
        w.layoutIfNeeded()
        XCTAssertEqual(c.asked, before + 1)
        c.contentUnavailableConfiguration = nil
        w.layoutIfNeeded()
        XCTAssertEqual(words(c.view), [])
    }
    func testAViewOfIt() {
        var search = UIContentUnavailableConfiguration.search()
        XCTAssertEqual(search.text, "No Results")
        search.text = "None"
        let v = UIContentUnavailableView(configuration: search)
        v.frame = CGRect(x: 0, y: 0, width: 402, height: 600)
        v.layoutIfNeeded()
        XCTAssertTrue(words(v).contains("None"))
        v.configuration = UIContentUnavailableConfiguration.loading()
        v.layoutIfNeeded()
        XCTAssertFalse(words(v).contains("None"))
    }
}
