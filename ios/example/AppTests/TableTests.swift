@_spi(Fingers) @_spi(Modules) import UIKit
@_spi(Modules) import QuartzCore
import XCTest
@testable import App

private func said(_ v: CGFloat) -> String { let r = (v * 1000).rounded() / 1000; return r == r.rounded() ? "\(Int(r))" : "\(Double(r))" }
private func said(_ r: CGRect) -> String { [r.minX, r.minY, r.width, r.height].map { said($0) }.joined(separator: " ") }

/// Rows that say all that is asked and told of them.
private class Rows: NSObject, UITableViewDataSource, UITableViewDelegate {
    var rows: [[String]], heads: [String?] = [], feet: [String?] = [], log: [String] = [], made = 0
    var make: ((UITableView, IndexPath) -> UITableViewCell)?
    init(_ r: [[String]]) { rows = r }
    func numberOfSections(in t: UITableView) -> Int { rows.count }
    func tableView(_ t: UITableView, numberOfRowsInSection s: Int) -> Int { rows[s].count }
    func tableView(_ t: UITableView, titleForHeaderInSection s: Int) -> String? { s < heads.count ? heads[s] : nil }
    func tableView(_ t: UITableView, titleForFooterInSection s: Int) -> String? { s < feet.count ? feet[s] : nil }
    func tableView(_ t: UITableView, cellForRowAt i: IndexPath) -> UITableViewCell {
        if let make { return make(t, i) }
        let c = t.dequeueReusableCell(withIdentifier: "row") ?? { made += 1; return UITableViewCell(style: .default, reuseIdentifier: "row") }()
        c.textLabel?.text = rows[i.section][i.row]
        return c
    }
    func tableView(_ t: UITableView, didEndDisplaying c: UITableViewCell, forRowAt i: IndexPath) { log.append("end \(i.section).\(i.row)") }
    func tableView(_ t: UITableView, didSelectRowAt i: IndexPath) { log.append("select \(i.section).\(i.row)") }
    func tableView(_ t: UITableView, didDeselectRowAt i: IndexPath) { log.append("deselect \(i.section).\(i.row)") }
}
private final class Edited: Rows {
    func tableView(_ t: UITableView, commit s: UITableViewCell.EditingStyle, forRowAt i: IndexPath) { log.append("\(s == .delete ? "delete" : "insert") \(i.section).\(i.row)"); rows[i.section].remove(at: i.row); t.deleteRows(at: [i], with: .automatic) }
    func tableView(_ t: UITableView, moveRowAt a: IndexPath, to b: IndexPath) { log.append("move \(a.section).\(a.row) \(b.section).\(b.row)"); rows[b.section].insert(rows[a.section].remove(at: a.row), at: b.row) }
}

/// Tables: where their rows are, which of them exist, and what changes and fingers do to them. The numbers are those of an iPhone 17
/// with the same tables.
@MainActor final class TableTests: XCTestCase {
    private var window: UIWindow!
    override func setUp() async throws {
        window = UIWindow(frame: UIScreen.main.bounds)
        window.rootViewController = UIViewController()
        window.makeKeyAndVisible()
    }
    override func tearDown() async throws { window.isHidden = true; Frame.stands = nil }
    private func table(_ d: Rows, _ style: UITableView.Style = .plain) -> UITableView {
        let t = UITableView(frame: UIScreen.main.bounds, style: style)
        (t.dataSource, t.delegate) = (d, d)
        window.rootViewController!.view.addSubview(t)
        t.layoutIfNeeded()
        return t
    }
    private func names(_ t: UITableView) -> [String] { t.visibleCells.map { $0.textLabel?.text ?? "" } }
    private func path(_ r: Int, _ s: Int = 0) -> IndexPath { IndexPath(row: r, section: s) }

    func testWhereRowsAre() {
        for (style, plain, titled) in [
            (UITableView.Style.plain, "402 312: 0 0 402 156, 0 156 402 104, 0 260 402 52", "402 468: 0 0 402 234, 0 234 402 154, 0 388 402 80"), (.grouped, "402 454.333: 0 35 402 173.333, 0 208.333 402 139, 0 347.333 402 87", "402 520.333: 0 0 402 241.333, 0 241.333 402 159.333, 0 400.667 402 99.667"), (.insetGrouped, "402 454.333: 0 35 402 173.333, 0 208.333 402 139, 0 347.333 402 87", "402 520.333: 0 0 402 241.333, 0 241.333 402 159.333, 0 400.667 402 99.667"),
        ] {
            let d = Rows([["a", "b", "c"], ["d", "e"], ["f"]])
            func all(_ t: UITableView) -> String { "\(said(t.contentSize.width)) \(said(t.contentSize.height)): " + (0..<3).map { said(t.rect(forSection: $0)) }.joined(separator: ", ") }
            let a = table(d, style)
            XCTAssertEqual(all(a), plain)
            (d.heads, d.feet) = (["First", "Second", nil], ["What is under it", nil, "Last words"])
            a.reloadData()
            a.layoutIfNeeded()
            XCTAssertEqual(all(a), titled)
            a.removeFromSuperview()
        }
    }
    func testAHundredThousandRowsCostAScreen() {
        let d = Rows([(0..<100_000).map { "\($0)" }]), t = table(d)
        XCTAssertEqual(t.contentSize.height, 5_200_000)
        XCTAssertEqual(d.made, 16, "as many as are seen")
        t.scrollToRow(at: path(50_000), at: .top, animated: false)
        XCTAssertEqual(names(t).first, "49998")
        for _ in 0..<200 { t.contentOffset.y += 300; t.layoutIfNeeded() }
        t.contentOffset.y = t.contentSize.height - 800
        t.layoutIfNeeded()
        XCTAssertEqual(names(t).last, "99999")
        XCTAssertLessThan(d.made, 40)
        XCTAssertLessThan(t.subviews.count, 40)
    }

    // MARK: Changes
    func testRowsAndSectionsComeAndGo() async {
        let d = Rows([["a", "b", "c"], ["d", "e"]]), t = table(d)
        t.performBatchUpdates({
            d.rows = [["new"], ["x", "c", "a"], ["e"]]
            t.insertSections([0], with: .fade)
            t.deleteRows(at: [path(1)], with: .left)
            t.moveRow(at: path(0), to: path(2, 1))
            t.insertRows(at: [path(0, 1)], with: .automatic)
            t.deleteRows(at: [path(0, 1)], with: .top)
        })
        t.layoutIfNeeded()
        XCTAssertEqual(names(t), ["new", "x", "c", "a", "e"])
        XCTAssertEqual(t.rectForRow(at: path(2, 1)), CGRect(x: 0, y: 156, width: 402, height: 52))
        d.rows[1][1] = "C"
        t.reloadRows(at: [path(1, 1)], with: .none)
        XCTAssertEqual(names(t), ["new", "x", "C", "a", "e"])
        d.rows.removeFirst()
        t.deleteSections([0], with: .automatic)
        XCTAssertEqual(names(t), ["x", "C", "a", "e"])
        XCTAssertEqual(t.contentSize.height, 208)
    }
    func testASnapshotBecomesAnother() async {
        let t = table(Rows([]))
        t.register(UITableViewCell.self, forCellReuseIdentifier: "c")
        var made = 0
        let d = UITableViewDiffableDataSource<String, Int>(tableView: t) { t, i, n in made += 1; let c = t.dequeueReusableCell(withIdentifier: "c", for: i); c.textLabel?.text = "\(n)"; return c }
        var s = NSDiffableDataSourceSnapshot<String, Int>()
        s.appendSections(["one", "two"])
        s.appendItems([1, 2, 3], toSection: "one")
        s.appendItems([4, 5])
        await d.apply(s, animatingDifferences: false)
        t.layoutIfNeeded()
        XCTAssertEqual(names(t), ["1", "2", "3", "4", "5"])
        XCTAssertEqual(d.indexPath(for: 5), path(1, 1))
        XCTAssertEqual(d.itemIdentifier(for: path(2)), 3)
        let was = t.cellForRow(at: path(0))
        made = 0
        s.deleteItems([2])
        s.moveItem(1, afterItem: 4)
        s.insertItems([6, 7], beforeItem: 3)
        s.appendSections(["three"])
        s.appendItems([8])
        await d.apply(s)
        t.layoutIfNeeded()
        XCTAssertEqual(names(t), ["6", "7", "3", "4", "1", "5", "8"])
        XCTAssertEqual(made, 3, "what stays isn't made anew")
        XCTAssertTrue(t.cellForRow(at: path(1, 1)) === was, "one that moves is the same")
        s.moveSection("three", beforeSection: "one")
        s.reconfigureItems([3])
        await d.apply(s)
        XCTAssertEqual(names(t), ["8", "6", "7", "3", "4", "1", "5"])
        XCTAssertEqual(d.snapshot().indexOfItem(4), 4)
        XCTAssertEqual(d.sectionIdentifier(for: 1), "one")
        s.deleteAllItems()
        await d.apply(s)
        XCTAssertEqual(t.visibleCells.count, 0)
    }

    // MARK: Fingers
    private func touch(_ p: CGPoint) { let f = Finger(p, in: window); f.down(); f.up() }
    private func middle(_ t: UITableView, _ i: IndexPath) -> CGPoint { let r = t.convert(t.rectForRow(at: i), to: nil); return CGPoint(x: r.midX, y: r.midY) }
    func testATapChoosesARow() {
        let d = Rows([["a", "b"], ["c"]]), t = table(d)
        touch(middle(t, path(0)))
        touch(middle(t, path(0, 1)))
        XCTAssertEqual(d.log, ["select 0.0", "deselect 0.0", "select 1.0"])
        XCTAssertEqual(t.indexPathForSelectedRow, path(0, 1))
        t.allowsMultipleSelection = true
        touch(middle(t, path(1)))
        XCTAssertEqual(t.indexPathsForSelectedRows, [path(1), path(0, 1)])
        touch(middle(t, path(1)))
        XCTAssertEqual(d.log.suffix(2), ["select 0.1", "deselect 0.1"])
    }
    func testARowIsSwipedAway() async throws {
        let d = Edited([["a", "b", "c"]]), t = table(d), p = middle(t, path(1)), f = Finger(CGPoint(x: 380, y: p.y), in: window)
        f.down()
        for i in 1...10 { f.move(to: CGPoint(x: 380 - CGFloat(i) * 15, y: p.y)) }
        f.up()
        try await Task.sleep(nanoseconds: 700_000_000)
        touch(CGPoint(x: 360, y: p.y))
        XCTAssertEqual(d.log.first, "delete 0.1")
        XCTAssertEqual(d.rows, [["a", "c"]])
        XCTAssertEqual(t.numberOfRows(inSection: 0), 2)
    }
    func testAnEditedTable() {
        let d = Edited([["a", "b", "c", "d"]]), t = table(d, .insetGrouped)
        t.setEditing(true, animated: false)
        t.layoutIfNeeded()
        let c = t.cellForRow(at: path(0))!
        XCTAssertEqual(c.convert(c.textLabel!.bounds, from: c.textLabel).minX, 60)
        let from = middle(t, path(0)), to = middle(t, path(2)), f = Finger(CGPoint(x: 350, y: from.y), in: window)
        f.down()
        for i in 1...10 { f.move(to: CGPoint(x: 350, y: from.y + (to.y - from.y) * CGFloat(i) / 10)) }
        f.up()
        XCTAssertEqual(d.log, ["move 0.0 0.2"])
        XCTAssertEqual(d.rows, [["b", "c", "a", "d"]])
    }

    // MARK: Cells
    func testACellIsAsHighAsWhatIsInIt() {
        final class Tied: UITableViewCell {
            let words = UILabel()
            override init(style: CellStyle, reuseIdentifier: String?) {
                super.init(style: style, reuseIdentifier: reuseIdentifier)
                (words.numberOfLines, words.translatesAutoresizingMaskIntoConstraints) = (0, false)
                contentView.addSubview(words)
                NSLayoutConstraint.activate([words.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 10), words.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -10), words.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16), words.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -16)])
            }
            required init?(coder: NSCoder) { nil }
        }
        let d = Rows([["short", String(repeating: "long ", count: 30)]]), t = table(d)
        d.make = { t, i in let c = t.dequeueReusableCell(withIdentifier: "t", for: i) as! Tied; c.words.text = d.rows[i.section][i.row]; return c }
        t.register(Tied.self, forCellReuseIdentifier: "t")
        t.reloadData()
        t.layoutIfNeeded()
        XCTAssertEqual(said(t.rectForRow(at: path(0))), "0 0 402 41.333")
        XCTAssertEqual(said(t.rectForRow(at: path(1))), "0 41.333 402 82")
    }

    // MARK: For a test of the interface
    /// Every row is there for one, and what is in those that aren't seen lies at the beginning of the content, as Apple's says.
    func testARowThatIsNotSeenIsFound() {
        let d = Rows([(0..<30).map { "a\($0)" }, (0..<30).map { "b\($0)" }]), t = table(d)
        d.heads = ["One", "Two"]
        t.reloadData()
        t.layoutIfNeeded()
        func cells() -> [CGRect] { Asked.tree().filter { $0.kind == .cell }.map(\.frame) }
        func words(_ w: String) -> CGRect? { Asked.tree().first { $0.kind == .staticText && $0.label == w }?.frame }
        let seen = t.visibleCells.count, all = cells()
        XCTAssertEqual(all.count, 60)
        XCTAssertEqual(all[59].minY, t.convert(t.rectForRow(at: path(29, 1)), to: nil).minY)
        XCTAssertEqual(words("b9")?.origin, t.convert(CGPoint.zero, to: nil))
        XCTAssertEqual(words("Two").map { said($0) }, said(t.convert(t.rectForHeader(inSection: 1), to: nil)))
        let made = d.made
        XCTAssertEqual(cells().count, 60)
        XCTAssertEqual(d.made, made, "one cell is enough for all of them")
        XCTAssertLessThan(made, 20)
        XCTAssertEqual(t.visibleCells.count, seen, "and the table has no more than before")
        d.rows[1].removeLast()
        t.deleteRows(at: [path(29, 1)], with: .none)
        XCTAssertEqual(cells().count, 59)
    }
    // MARK: With keys
    func testTheRowThatIsWrittenInIsOverTheKeys() async throws {
        final class Fields: UITableViewController {
            let fields = (0..<40).map { _ in UITextField(frame: CGRect(x: 20, y: 8, width: 300, height: 30)) }
            override func tableView(_ t: UITableView, numberOfRowsInSection s: Int) -> Int { 40 }
            override func tableView(_ t: UITableView, cellForRowAt i: IndexPath) -> UITableViewCell { let c = UITableViewCell(); c.contentView.addSubview(fields[i.row]); return c }
        }
        let c = Fields(style: .plain), t = c.tableView!
        window.rootViewController = c
        window.layoutIfNeeded()
        let start = t.contentOffset.y
        c.fields[2].becomeFirstResponder()
        try await Task.sleep(for: .milliseconds(20))
        let keys = UIScreen.main.bounds.maxY - Keyboard.top(in: window)
        XCTAssertGreaterThan(keys, 200)
        XCTAssertEqual(t.adjustedContentInset.bottom, keys)
        XCTAssertEqual(t.contentInset.bottom, 0)
        XCTAssertEqual(t.contentOffset.y, start, "it is seen already")
        c.fields[12].becomeFirstResponder()
        try await Task.sleep(for: .milliseconds(20))
        XCTAssertEqual(t.convert(t.rectForRow(at: path(12)), to: nil).maxY, Keyboard.top(in: window), accuracy: 0.01)
        c.fields[12].resignFirstResponder()
        try await Task.sleep(for: .milliseconds(20))
        XCTAssertEqual(t.adjustedContentInset.bottom, t.safeAreaInsets.bottom)
    }
}
