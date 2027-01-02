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
    /// How far a line is below another one, or from an edge, by the letters that stand there. Measured on an iPhone.
    func testLinesOfLetters() {
        let box = UIView(frame: CGRect(x: 0, y: 0, width: 300, height: 600)), plain = UIView()
        func label(_ f: UIFont) -> UILabel { let l = UILabel(); (l.font, l.text) = (f, "Long"); l.translatesAutoresizingMaskIntoConstraints = false; box.addSubview(l); return l }
        func pixels(_ c: [NSLayoutConstraint]) -> [Int] { c.map { Int(($0.constant * 3).rounded()) } }
        func column(_ f: String, _ v: [String: Any]) -> [NSLayoutConstraint] { NSLayoutConstraint.constraints(withVisualFormat: "V:" + f, options: .spacingBaselineToBaseline, metrics: nil, views: v) }
        box.addSubview(plain)
        for (f, far) in [(UIFont.systemFont(ofSize: 11), [44, 40, 21]), (.systemFont(ofSize: 17), [67, 61, 32]), (.systemFont(ofSize: 28), [111, 101, 52]), (.systemFont(ofSize: 60), [237, 215, 110]), (.preferredFont(forTextStyle: .body), [67, 66, 32]), (UIFont(name: "Helvetica Neue", size: 24)!, [93, 86, 41])] {
            XCTAssertEqual(pixels(column("|-[l]-[m]-|", ["l": label(f), "m": label(f)])), far, "\(f)")
        }
        let l = label(.systemFont(ofSize: 17)), m = label(.systemFont(ofSize: 28)), all = column("|-[l]-[a]-[m]-|", ["l": l, "a": plain, "m": m])
        XCTAssertEqual(pixels(all), [67, 32, 111, 52])
        XCTAssertEqual(all.map(\.firstAttribute), [.firstBaseline, .firstBaseline, .firstBaseline, .bottom])
        XCTAssertEqual(all.map(\.secondAttribute), [.top, .lastBaseline, .lastBaseline, .lastBaseline])
        XCTAssertEqual(pixels(column("|[l]-30-[m]|", ["l": l, "m": m])), [0, 90, 0])
        let k = m.firstBaselineAnchor.constraint(equalToSystemSpacingBelow: l.lastBaselineAnchor, multiplier: 1)
        XCTAssertEqual(pixels([k, m.firstBaselineAnchor.constraint(equalToSystemSpacingBelow: l.lastBaselineAnchor, multiplier: 2), l.firstBaselineAnchor.constraint(equalToSystemSpacingBelow: m.lastBaselineAnchor, multiplier: 1)]), [93, 185, 69])
        XCTAssertEqual(pixels([l.firstBaselineAnchor.constraint(equalToSystemSpacingBelow: box.safeAreaLayoutGuide.topAnchor, multiplier: 1), plain.topAnchor.constraint(equalToSystemSpacingBelow: l.lastBaselineAnchor, multiplier: 1), plain.topAnchor.constraint(equalToSystemSpacingBelow: box.topAnchor, multiplier: 2)]), [67, 32, 48])
        // It goes with the letters that are there later.
        NSLayoutConstraint.activate([k, l.topAnchor.constraint(equalTo: box.topAnchor)])
        box.layoutIfNeeded()
        let line = m.frame.minY + UIFont.systemFont(ofSize: 28).ascender
        m.font = .systemFont(ofSize: 40)
        box.layoutIfNeeded()
        XCTAssertEqual(pixels([k]), [127])
        XCTAssertEqual(m.frame.minY + m.font.ascender - line, 127 / 3 - 31, accuracy: 0.7)
        k.constant = 50
        box.layoutIfNeeded()
        XCTAssertEqual(pixels([k]), [150])
    }
    /// A phone takes more without brackets than the grammar says.
    func testARuleWithoutBrackets() {
        let v: [String: Any] = ["a": UIView(), "b": UIView()]
        func one(_ f: String) -> NSLayoutConstraint { NSLayoutConstraint.constraints(withVisualFormat: f, metrics: ["gap": 12], views: v)[0] }
        XCTAssertEqual([one("[a]->=10-[b]").relation, one("[a]-==gap-[b]").relation], [.greaterThanOrEqual, .equal])
        XCTAssertEqual([one("[a]->=10-[b]").constant, one("[a]-==gap-[b]").constant, one("[a]-(-5)-[b]").constant], [10, 12, -5])
        XCTAssertEqual(one("[a]-10@300-[b]").priority.rawValue, 300)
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
