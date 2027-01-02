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

/// Where the first section begins: by what a delegate says, under a view of the app's, and under a large title. As measured.
@MainActor final class FirstSectionTests: XCTestCase {
    private class Base: NSObject, UITableViewDataSource, UITableViewDelegate {
        func numberOfSections(in t: UITableView) -> Int { 2 }
        func tableView(_ t: UITableView, numberOfRowsInSection s: Int) -> Int { 2 }
        func tableView(_ t: UITableView, cellForRowAt p: IndexPath) -> UITableViewCell { let c = UITableViewCell(); c.textLabel?.text = "Row"; return c }
    }
    private final class None: Base { func tableView(_ t: UITableView, heightForHeaderInSection s: Int) -> CGFloat { 0 }; func tableView(_ t: UITableView, viewForHeaderInSection s: Int) -> UIView? { nil } }
    private final class Label: Base { func tableView(_ t: UITableView, viewForHeaderInSection s: Int) -> UIView? { let l = UILabel(); l.text = "Own"; return l } }
    private func shown(_ v: UIScrollView, large: Bool) -> UINavigationController {
        let w = UIWindow.ofThePhone(), c = UIViewController(), nav = UINavigationController(rootViewController: c); c.view = v; c.title = "Title"; nav.navigationBar.prefersLargeTitles = large
        w.rootViewController = nav; w.isHidden = false; w.layoutIfNeeded()
        return nav
    }
    private func rows(_ style: UITableView.Style, _ d: Base, large: Bool = false, head: Bool = false) -> [CGFloat] {
        let t = UITableView(frame: .zero, style: style); (t.dataSource, t.delegate) = (d, d)
        if head { t.tableHeaderView = UIView(frame: CGRect(x: 0, y: 0, width: 100, height: 40)) }
        let nav = shown(t, large: large); defer { nav.view.window?.isHidden = true }
        return (0..<2).map { (t.rectForRow(at: [$0, 0]).minY * 1000).rounded() / 1000 }
    }
    func testATable() {
        XCTAssertEqual(rows(.plain, Base()), [0, 104])
        XCTAssertEqual(rows(.plain, None()), [22, 148])
        XCTAssertEqual(rows(.plain, Label()), [42.333, 188.667])
        XCTAssertEqual(rows(.grouped, Base()), [35, 174])
        XCTAssertEqual(rows(.grouped, Base(), head: true), [40, 179])
        XCTAssertEqual(rows(.grouped, Base(), large: true), [0, 139])
        XCTAssertEqual(rows(.insetGrouped, Label()), [20.333, 162])
    }
    /// What began under a large title stays where it was when that gets small, until there is no bar.
    func testATitleThatGetsSmall() {
        let t = UITableView(frame: .zero, style: .insetGrouped), d = Base(); t.dataSource = d
        let nav = shown(t, large: true); defer { nav.view.window?.isHidden = true }
        func first() -> CGFloat { nav.view.layoutIfNeeded(); return t.rectForRow(at: [0, 0]).minY }
        XCTAssertEqual(first(), 0)
        nav.navigationBar.prefersLargeTitles = false; XCTAssertEqual(first(), 0)
        nav.setNavigationBarHidden(true, animated: false); XCTAssertEqual(first(), 35)
    }
    func testACollection() {
        func first(_ a: UICollectionLayoutListConfiguration.Appearance, large: Bool) -> CGFloat {
            let v = UICollectionView(frame: CGRect(x: 0, y: 0, width: 402, height: 874), collectionViewLayout: UICollectionViewCompositionalLayout.list(using: UICollectionLayoutListConfiguration(appearance: a)))
            let row = UICollectionView.CellRegistration<UICollectionViewListCell, Int> { c, _, _ in c.contentConfiguration = c.defaultContentConfiguration() }
            let d = UICollectionViewDiffableDataSource<Int, Int>(collectionView: v) { v, i, n in v.dequeueConfiguredReusableCell(using: row, for: i, item: n) }
            var s = NSDiffableDataSourceSnapshot<Int, Int>(); s.appendSections([0]); s.appendItems([1, 2]); d.apply(s, animatingDifferences: false)
            let nav = shown(v, large: large); defer { nav.view.window?.isHidden = true }
            return v.layoutAttributesForItem(at: [0, 0])?.frame.minY ?? -1
        }
        XCTAssertEqual([first(.insetGrouped, large: false), first(.insetGrouped, large: true), first(.plain, large: true)], [35, 0, 0])
    }
}
