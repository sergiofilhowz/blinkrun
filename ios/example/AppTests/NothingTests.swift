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
    /// Measured: what stands where, with a button that has a ground and one that has none
    func testWhereItAllStands() {
        var c = UIContentUnavailableConfiguration.empty()
        XCTAssertEqual([c.imageToTextPadding, c.textToSecondaryTextPadding, c.textToButtonPadding, c.buttonToSecondaryButtonPadding], [15, 3, 20, 15])
        XCTAssertEqual([c.textProperties.font.pointSize, c.secondaryTextProperties.font.pointSize], [22, 15])
        (c.text, c.secondaryText) = ("Nothing is here", "What you add is shown in this place, and there is room for two lines of it.")
        (c.button, c.secondaryButton) = (.borderedProminent(), .plain())
        (c.button.title, c.secondaryButton.title) = ("Add One", "Learn More")
        let v = UIContentUnavailableView(configuration: c)
        XCTAssertFalse(v.isScrollEnabled)
        XCTAssertEqual(v.intrinsicContentSize.height, 169, accuracy: 0.01)
        XCTAssertEqual(v.sizeThatFits(CGSize(width: 402, height: 800)).width, 401, accuracy: 0.01)
        XCTAssertEqual(v.systemLayoutSizeFitting(CGSize(width: 402, height: 0), withHorizontalFittingPriority: .required, verticalFittingPriority: .fittingSizeLevel).height, 189, accuracy: 0.01)
        v.frame = CGRect(x: 0, y: 0, width: 402, height: 800)
        v.layoutIfNeeded()
        let all = v.subviews[0].subviews.filter { $0 is UILabel || $0 is UIButton }
        XCTAssertEqual(all.map { ($0.frame.minY * 3).rounded() / 3 }, [964, 1052, 1226, 1353].map { CGFloat($0) / 3 })
    }
    /// A picture that may not be that large is pressed into its room, and a wheel is as large as its sign would be.
    func testItsPicture() {
        var c = UIContentUnavailableConfiguration.empty()
        c.image = UIGraphicsImageRenderer(size: CGSize(width: 90, height: 30)).image { $0.fill(CGRect(x: 0, y: 0, width: 90, height: 30)) }
        c.imageProperties.maximumSize = CGSize(width: 40, height: 40)
        let v = UIContentUnavailableView(configuration: c)
        v.frame = CGRect(x: 0, y: 0, width: 402, height: 800)
        v.layoutIfNeeded()
        XCTAssertEqual(v.subviews[0].subviews.first { $0 is UIImageView }?.frame.size, CGSize(width: 40, height: 30))
        v.configuration = UIContentUnavailableConfiguration.loading()
        v.layoutIfNeeded()
        XCTAssertEqual(v.subviews[0].subviews.first { $0 is UIActivityIndicatorView }?.frame.size, CGSize(width: 32, height: 32))
    }
}
