import UIKit
import XCTest
@testable import App

/// Constraints that are written as one sees them
@MainActor final class VisualFormatTests: XCTestCase {
    private func lay(size: CGSize = CGSize(width: 300, height: 200), count n: Int = 3, _ formats: [(String, NSLayoutConstraint.FormatOptions)], _ metrics: [String: Any]? = nil, before: (UIView) -> Void = { _ in }) -> [CGRect] {
        let box = UIView(frame: CGRect(origin: .zero, size: size)), all = (0..<n).map { _ in UIView() }
        before(box)
        for v in all { v.translatesAutoresizingMaskIntoConstraints = false; box.addSubview(v) }
        let names = Dictionary(uniqueKeysWithValues: zip(["a", "b", "c"], all as [Any]))
        for (f, o) in formats { NSLayoutConstraint.activate(NSLayoutConstraint.constraints(withVisualFormat: f, options: o, metrics: metrics, views: names)) }
        box.layoutIfNeeded()
        return all.map(\.frame)
    }
    func testARowFromEdgeToEdge() {
        XCTAssertEqual(lay([("H:|-10-[a(40)]-[b]-(gap)-[c(a)]|", [.alignAllTop, .alignAllBottom]), ("V:|[a(20)]", [])], ["gap": 12]), [CGRect(x: 10, y: 0, width: 40, height: 20), CGRect(x: 58, y: 0, width: 190, height: 20), CGRect(x: 260, y: 0, width: 40, height: 20)])
    }
    /// What keeps the usual room from the view around goes as far as its margins.
    func testAColumnWithinTheMargins() {
        let all = lay([("V:|-[a(30)]-[b(>=20)]-[c(30)]-|", [.alignAllLeading, .alignAllTrailing]), ("|-[a]-|", [])]) { $0.layoutMargins = UIEdgeInsets(top: 1, left: 2, bottom: 3, right: 4) }
        XCTAssertEqual(all, [CGRect(x: 2, y: 1, width: 294, height: 30), CGRect(x: 2, y: 39, width: 294, height: 120), CGRect(x: 2, y: 167, width: 294, height: 30)])
    }
    func testAWeakRuleGivesWay() {
        let all = lay(size: CGSize(width: 100, height: 50), count: 1, [("|[a(200@250)]-(>=10)-|", []), ("V:|[a]|", [])])
        XCTAssertEqual(all, [CGRect(x: 0, y: 0, width: 90, height: 50)])
    }
    func testFromLeftAndFromRight() {
        func one(_ o: NSLayoutConstraint.FormatOptions) -> CGFloat { lay(size: CGSize(width: 100, height: 50), count: 1, [("|-5-[a(10)]", o), ("V:|[a]|", [])]) { $0.semanticContentAttribute = .forceRightToLeft }[0].minX }
        XCTAssertEqual(one([]), 85)
        XCTAssertEqual(one(.directionLeftToRight), 5)
    }
    func testWhatEachRuleSays() {
        let a = UIView(), b = UIView(), c = NSLayoutConstraint.constraints(withVisualFormat: "[a(>=70,<=b@250)]-(>=8)-[b]", metrics: nil, views: ["a": a, "b": b])
        XCTAssertEqual(c.map(\.relation), [.greaterThanOrEqual, .lessThanOrEqual, .greaterThanOrEqual])
        XCTAssertEqual(c.map(\.constant), [70, 0, 8])
        XCTAssertEqual(c.map(\.priority.rawValue), [1000, 250, 1000])
        XCTAssertTrue(c[1].secondItem === b && c[2].firstItem === b && c[2].secondItem === a)
    }
    /// A place comes before a length, and the margins are those of the guide.
    func testInWhichOrderTheyAre() {
        let box = UIView(), a = UIView(), b = UIView()
        box.addSubview(a); box.addSubview(b)
        let c = NSLayoutConstraint.constraints(withVisualFormat: "|-[a(50)]-[b(a)]-|", options: [.alignAllTop, .alignAllBottom], metrics: nil, views: ["a": a, "b": b])
        XCTAssertEqual(c.map(\.firstAttribute), [.leading, .width, .leading, .width, .trailing, .top, .bottom])
        XCTAssertTrue(c[0].secondItem === box.layoutMarginsGuide); XCTAssertTrue(c[4].firstItem === box.layoutMarginsGuide)
        XCTAssertEqual(c[0].secondAttribute, .leading)
    }
}
