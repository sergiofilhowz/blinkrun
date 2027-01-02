@_spi(Fingers) import UIKit
import XCTest

/// The letters at the side of a long list, and timers while a list scrolls
@MainActor final class SideTests: XCTestCase {
    private final class Source: NSObject, UITableViewDataSource {
        var titles: [String]? = ["A", "B", "C"], asked: [String] = []
        func numberOfSections(in t: UITableView) -> Int { 3 }
        func tableView(_ t: UITableView, numberOfRowsInSection s: Int) -> Int { 30 }
        func tableView(_ t: UITableView, cellForRowAt i: IndexPath) -> UITableViewCell { UITableViewCell() }
        func tableView(_ t: UITableView, titleForHeaderInSection s: Int) -> String? { "Section \(s)" }
        func sectionIndexTitles(for t: UITableView) -> [String]? { titles }
        func tableView(_ t: UITableView, sectionForSectionIndexTitle s: String, at i: Int) -> Int { asked.append(s); return i }
    }
    private func shown(_ t: UITableView, _ body: (UIWindow) -> Void) {
        let w = UIWindow(frame: CGRect(x: 0, y: 0, width: 402, height: 874))
        t.frame = w.bounds
        t.contentInsetAdjustmentBehavior = .never
        w.addSubview(t)
        w.isHidden = false
        w.layoutIfNeeded()
        body(w)
        w.isHidden = true
    }
    func testLettersAtTheSide() {
        let t = UITableView(), s = Source()
        t.dataSource = s
        shown(t) { w in
            let index = w.hitTest(CGPoint(x: 395, y: 437), with: nil)!
            XCTAssertEqual(index.accessibilityLabel, "Section index")
            XCTAssertEqual(index.convert(index.bounds, to: w), CGRect(x: 387, y: 0, width: 15, height: 874))
            // It stays at the side as the rows go by.
            t.contentOffset.y = 500
            t.layoutIfNeeded()
            XCTAssertEqual(index.convert(index.bounds, to: w), CGRect(x: 387, y: 0, width: 15, height: 874))
            // Too few rows need no letters.
            t.sectionIndexMinimumDisplayRowCount = 91
            t.layoutIfNeeded()
            XCTAssertNil(index.superview)
            t.sectionIndexMinimumDisplayRowCount = 90
            t.layoutIfNeeded()
            XCTAssertNotNil(index.superview)
            s.titles = nil
            t.reloadSectionIndexTitles()
            t.layoutIfNeeded()
            XCTAssertNil(index.superview)
        }
    }
    /// Measured: as wide as the widest of them needs, a finger finds the nearest from the middle of the first to that of the last, and cells end beside it.
    func testHowMuchRoomTheLettersTake() {
        let t = UITableView(), s = Source()
        s.titles = ["Aa", "Bbbbb", "C"]
        t.dataSource = s
        shown(t) { w in
            let index = w.hitTest(CGPoint(x: 395, y: 437), with: nil)!, wide = index.bounds.width
            XCTAssertGreaterThan(wide, 30)
            XCTAssertEqual(wide, wide.rounded())
            let cell = t.cellForRow(at: [0, 0])!
            XCTAssertEqual(cell.bounds.width, 402)
            XCTAssertEqual(cell.contentView.frame.maxX, 402 - wide)
            XCTAssertEqual(cell.contentView.layoutMargins.right, 8)
            // The middles of three rows of 13.787 points, in the middle of 874
            let f = Finger(CGPoint(x: 398, y: 437), in: w)
            f.down()
            XCTAssertEqual(s.asked, ["Bbbbb"])
            f.move(to: CGPoint(x: 398, y: 437 + 6))
            XCTAssertEqual(s.asked, ["Bbbbb"])
            f.move(to: CGPoint(x: 398, y: 437 + 8))
            XCTAssertEqual(s.asked, ["Bbbbb", "C"])
            f.move(to: CGPoint(x: 398, y: 200))
            XCTAssertEqual(s.asked, ["Bbbbb", "C", "Aa"])
            f.up()
        }
    }
}
