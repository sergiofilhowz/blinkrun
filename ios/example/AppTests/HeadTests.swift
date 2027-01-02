@_spi(Modules) import UIKit
import XCTest

/// Headers and footers that nobody has seen yet, and those that stay at the ends of a plain table; rows with letters of an app's own. All of it as Apple's has it.
@MainActor final class HeadTests: XCTestCase, UITableViewDataSource, UITableViewDelegate {
    var faces = true, rows = 18, edits = false, font: UIFont?
    func numberOfSections(in t: UITableView) -> Int { 3 }
    func tableView(_ t: UITableView, numberOfRowsInSection s: Int) -> Int { rows }
    func tableView(_ t: UITableView, cellForRowAt i: IndexPath) -> UITableViewCell {
        let c = UITableViewCell(style: .default, reuseIdentifier: nil)
        if i.row == 1 { var k = c.defaultContentConfiguration(); k.text = "Own"; c.contentConfiguration = k } else { c.textLabel?.text = "Words"; if let font { c.textLabel?.font = font } }
        return c
    }
    private func face(_ t: UITableView, _ s: String) -> UIView? {
        guard faces else { return nil }
        let h = t.dequeueReusableHeaderFooterView(withIdentifier: "h")!
        var k = h.defaultContentConfiguration()
        k.text = s
        h.contentConfiguration = k
        return h
    }
    func tableView(_ t: UITableView, viewForHeaderInSection s: Int) -> UIView? { face(t, "Head") }
    func tableView(_ t: UITableView, viewForFooterInSection s: Int) -> UIView? { face(t, "Foot") }
    func tableView(_ t: UITableView, titleForHeaderInSection s: Int) -> String? { faces ? nil : "Head" }
    func tableView(_ t: UITableView, titleForFooterInSection s: Int) -> String? { faces ? nil : "Foot" }
    private func table(_ style: UITableView.Style = .plain) -> (UITableView, UIWindow) {
        let w = UIWindow.ofThePhone(), t = UITableView(frame: CGRect(x: 0, y: 0, width: 402, height: 874), style: style), c = UIViewController()
        t.register(UITableViewHeaderFooterView.self, forHeaderFooterViewReuseIdentifier: "h")
        (t.dataSource, t.delegate) = (self, self)
        w.rootViewController = c
        c.view.addSubview(t)
        w.isHidden = false
        t.isEditing = edits
        w.layoutIfNeeded()
        return (t, w)
    }
    /// One that is far off is guessed to be 28 points high, and is measured once somebody asks where it is.
    func testOneThatIsAskedFor() {
        let (t, w) = table(), guess = t.contentSize.height
        XCTAssertEqual(t.rectForHeader(inSection: 2).height, 40.333, accuracy: 0.01)
        XCTAssertEqual(t.rectForFooter(inSection: 2).height, 29.667, accuracy: 0.01)
        t.layoutIfNeeded()
        XCTAssertEqual(t.contentSize.height - guess, 40.333 + 29.667 - 56, accuracy: 0.01)
        XCTAssertNil(t.headerView(forSection: 2))
        w.isHidden = true
    }
    func testAFooterPushesAHeaderOut() {
        faces = false
        let (t, w) = table()
        let f = t.rectForFooter(inSection: 0)
        t.contentOffset.y = f.minY - t.adjustedContentInset.top - 20
        t.layoutIfNeeded()
        XCTAssertEqual(t.headerView(forSection: 0)!.frame.maxY, f.minY)
        t.contentOffset.y = f.minY - t.adjustedContentInset.top - 200
        t.layoutIfNeeded()
        XCTAssertEqual(t.headerView(forSection: 0)!.frame.minY, t.contentOffset.y + t.adjustedContentInset.top)
        w.isHidden = true
    }
    func testAGroupsFooterIsGuessedByItsWords() {
        (faces, rows) = (false, 4)
        let (t, w) = table(.insetGrouped)
        XCTAssertEqual(t.contentSize.height, 883, accuracy: 1)
        w.isHidden = true
    }
    /// The line under a cell that is edited begins with its words if they are those of a content.
    func testLinesOfWhatIsEdited() {
        (faces, rows, edits) = (false, 4, true)
        let (t, w) = table()
        XCTAssertEqual(t.cellForRow(at: [0, 0])?.separatorInset.left, 20)
        XCTAssertEqual(t.cellForRow(at: [0, 1])?.separatorInset.left, 60)
        w.isHidden = true
    }
    func testARowIsAsHighAsItsOwnLetters() {
        (faces, font) = (false, .systemFont(ofSize: 30))
        let (t, w) = table()
        XCTAssertEqual(t.rectForRow(at: [0, 0]).height, 72)
        XCTAssertEqual(t.rectForRow(at: [0, 1]).height, 53)
        w.isHidden = true
    }
}
