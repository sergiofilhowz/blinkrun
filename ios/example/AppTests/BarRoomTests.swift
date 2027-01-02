@_spi(Modules) import UIKit
import XCTest

/// Which buttons of a bar lie on one piece of glass, where its title is, and what becomes of what has no room. Places are Apple's.
@MainActor final class BarRoomTests: XCTestCase {
    private func picture(_ n: String) -> UIBarButtonItem { UIBarButtonItem(image: UIImage(systemName: n), style: .plain, target: nil, action: nil) }
    private func word(_ n: String) -> UIBarButtonItem { UIBarButtonItem(title: n, style: .plain, target: nil, action: nil) }
    /// From left to right what is in the bar of a screen over another, and where
    private func bar(_ say: (UINavigationItem) -> Void) async -> [(label: String, frame: CGRect)] {
        let a = UIViewController(), c = UIViewController(), n = UINavigationController(rootViewController: a), w = UIWindow.ofThePhone()
        defer { w.isHidden = true }
        (a.title, c.title) = ("First", "Title")
        say(c.navigationItem)
        n.pushViewController(c, animated: false)
        w.rootViewController = n
        w.isHidden = false
        await arrives()
        return Asked.tree().filter { ($0.kind == .button || $0.kind == .staticText || $0.kind == .switch) && $0.frame.maxY < 117 && ($0.kind == .switch || !$0.label.isEmpty) }.map { (label: $0.label, frame: $0.frame) }.sorted { $0.frame.minX < $1.frame.minX }
    }
    private func gap(_ all: [(label: String, frame: CGRect)], _ i: Int) -> CGFloat { ((all[i + 1].frame.minX - all[i].frame.maxX) * 3).rounded() / 3 }

    /// Two on one piece are 16 apart, and two on two of them 20.
    func testWordsLieByThemselves() async {
        let all = await bar { $0.rightBarButtonItems = [picture("star"), picture("bell"), word("Word")] }
        XCTAssertEqual(all.map(\.label), ["First", "Title", "Word", "notifications", "favorite"])
        XCTAssertEqual(gap(all, 2), 20)
        XCTAssertEqual(gap(all, 3), 16)
        XCTAssertEqual(all[4].frame.maxX, 382, accuracy: 0.01)
    }
    func testGroupsOfOneShareTheirs() async {
        let all = await bar {
            $0.trailingItemGroups = [.fixedGroup(items: [picture("star"), picture("bell")]), picture("gear").creatingFixedGroup()]
            $0.pinnedTrailingGroup = picture("square.and.arrow.up").creatingFixedGroup()
        }.suffix(4)
        let of = Array(all)
        XCTAssertEqual(of.map(\.label), ["favorite", "notifications", "settings", "Share"])
        XCTAssertEqual([gap(of, 0), gap(of, 1), gap(of, 2)], [16, 20, 16])
    }
    /// The app's own views lie on glass as pictures do, in a room no narrower than that of one.
    func testViewsOfTheApp() async {
        let all = await bar { $0.rightBarButtonItems = [picture("star"), UIBarButtonItem(customView: UISwitch())] }
        XCTAssertEqual(all.suffix(2).map(\.label), ["", "favorite"])
        XCTAssertEqual(gap(Array(all.suffix(2)), 0), 16)
    }
    /// What is nearest to the edge goes first, and the title too where next to nothing is left.
    func testWhatHasNoRoomIsInAMenu() async {
        let a = word("A"), b = picture("star"), c = word("Some words")
        (a.width, b.width, c.possibleTitles) = (90, 70, ["Some words that are longer"])
        let all = await bar { $0.rightBarButtonItems = [a, b, c] }
        XCTAssertEqual(all.map(\.label), ["First", "Some words", "favorite", "More"])
        XCTAssertEqual(all[2].frame.width, 70)
        XCTAssertEqual(all[3].frame, CGRect(x: 346, y: 66, width: 36, height: 36))
    }
    /// Save and Done stand out by themselves, and not once the app says otherwise.
    func testWhatStandsOutByItself() {
        func style(_ k: UIBarButtonItem.SystemItem) -> UIBarButtonItem.Style { UIBarButtonItem(barButtonSystemItem: k, target: nil, action: nil).style }
        XCTAssertEqual([style(.save), style(.done), style(.add), UIBarButtonItem(systemItem: .save).style], [.done, .done, .plain, .done])
        func wide(_ t: UIBarButtonItem.Style?) -> CGFloat {
            let b = UIBarButtonItem(barButtonSystemItem: .save, target: nil, action: nil), c = UIViewController(), w = UIWindow(frame: CGRect(x: 0, y: 0, width: 402, height: 874))
            if let t { b.style = t }
            c.navigationItem.leftBarButtonItem = b
            w.rootViewController = UINavigationController(rootViewController: c); w.isHidden = false; w.layoutIfNeeded()
            defer { w.isHidden = true }
            func look(_ v: NSObject) -> CGFloat? { v.accessibilityLabel == "Save" && v.accessibilityFrame.width > 0 ? v.accessibilityFrame.width : ((v.accessibilityElements ?? []) + ((v as? UIView)?.subviews ?? [])).lazy.compactMap { ($0 as? NSObject).flatMap(look) }.first }
            return look(w) ?? 0
        }
        XCTAssertEqual(wide(nil), 187 / 3, accuracy: 0.2)
        XCTAssertEqual(wide(.plain), 185 / 3, accuracy: 0.2)
    }
    /// An editor's title is at the side, and what it has for the middle is in the menu.
    func testTheBarOfAnEditor() async {
        let all = await bar {
            $0.style = .editor
            $0.rightBarButtonItem = picture("star")
            $0.centerItemGroups = [picture("bell").creatingMovableGroup(customizationIdentifier: "a")]
        }
        XCTAssertEqual(all.map(\.label), ["First", "Title", "favorite", "More"])
        XCTAssertEqual(all[1].frame.minX, 72, accuracy: 0.4)
        XCTAssertEqual(gap(all, 2), 16)
    }
    func testWhatABadgeSays() async {
        let b = picture("star")
        b.badge = .count(1234)
        let all = await bar { $0.rightBarButtonItem = b }
        XCTAssertEqual(all.last?.label, "favorite")
        XCTAssertEqual(all.last?.frame, CGRect(x: 346, y: 66, width: 36, height: 36))
    }

    /// Words in a bar grow a little with the text of the phone, the large title and its row more.
    func testWordsOfABarGrowWithTheText() {
        func bar(_ c: UIContentSizeCategory, large: Bool) -> (UINavigationController, UIWindow) {
            let page = UIViewController(), nav = UINavigationController(rootViewController: page), w = UIWindow.ofThePhone()
            (page.title, nav.navigationBar.prefersLargeTitles) = ("Title", large)
            nav.traitOverrides.preferredContentSizeCategory = c
            w.rootViewController = nav; w.makeKeyAndVisible(); w.layoutIfNeeded()
            return (nav, w)
        }
        for (c, high) in [(UIContentSizeCategory.extraSmall, 106), (.large, 106), (.accessibilityLarge, 54 + 185 / 3.0), (.accessibilityExtraExtraExtraLarge, 54 + 197 / 3.0)] as [(UIContentSizeCategory, CGFloat)] {
            let (nav, w) = bar(c, large: true); XCTAssertEqual(nav.navigationBar.frame.height, high, accuracy: 0.01, c.rawValue); _ = w
        }
    }
    /// The line under a large title grows with the text, and the title stands as far over it; in the row of buttons both grow a little.
    func testTheLineUnderATitleGrowsWithTheText() {
        for (c, high) in [(UIContentSizeCategory.large, 376 / 3.0), (.extraExtraLarge, 391 / 3.0), (.accessibilityMedium, 142), (.accessibilityExtraLarge, 481 / 3.0)] as [(UIContentSizeCategory, CGFloat)] {
            let page = UIViewController(), nav = UINavigationController(rootViewController: page), w = UIWindow.ofThePhone()
            (page.title, page.navigationItem.subtitle, nav.navigationBar.prefersLargeTitles) = ("Roses", "Twelve of them", true)
            nav.traitOverrides.preferredContentSizeCategory = c
            w.rootViewController = nav; w.makeKeyAndVisible(); w.layoutIfNeeded()
            XCTAssertEqual(nav.navigationBar.frame.height, high, accuracy: 0.01, c.rawValue)
        }
    }
    /// A table that begins under a large title begins at once.
    func testTheFirstSectionUnderALargeTitleBeginsAtOnce() {
        final class Rows: NSObject, UITableViewDataSource {
            let title: String?
            init(_ t: String?) { title = t }
            func numberOfSections(in t: UITableView) -> Int { 2 }
            func tableView(_ t: UITableView, numberOfRowsInSection s: Int) -> Int { 2 }
            func tableView(_ t: UITableView, cellForRowAt p: IndexPath) -> UITableViewCell { UITableViewCell() }
            func tableView(_ t: UITableView, titleForHeaderInSection s: Int) -> String? { title }
        }
        for (title, large, first) in [("A header", false, 166 / 3.0), ("A header", true, 38), (nil, false, 35), (nil, true, 0)] as [(String?, Bool, CGFloat)] {
            let page = UITableViewController(style: .insetGrouped), nav = UINavigationController(rootViewController: page), w = UIWindow.ofThePhone(), rows = Rows(title)
            page.tableView.dataSource = rows; page.title = "Title"; nav.navigationBar.prefersLargeTitles = large
            w.rootViewController = nav; w.makeKeyAndVisible(); w.layoutIfNeeded()
            XCTAssertEqual(page.tableView.rectForRow(at: IndexPath(row: 0, section: 0)).minY, first, accuracy: 0.01, "\(title ?? "none") \(large)")
        }
    }
    /// The plates of a date and a time are at the end of what they are given, one over the other where words are very large.
    func testPlatesOfADateGrowWithTheText() {
        let p = UIDatePicker(); p.preferredDatePickerStyle = .compact; p.locale = Locale(identifier: "en_US")
        XCTAssertEqual(p.sizeThatFits(CGSize(width: 402, height: 100)), CGSize(width: 402, height: 36))
        p.traitOverrides.preferredContentSizeCategory = .accessibilityMedium; p.updateTraitsIfNeeded()
        XCTAssertEqual(p.sizeThatFits(CGSize(width: 402, height: 100)).height, 298 / 3.0, accuracy: 0.01)
    }
    /// The half of the day is last in English, where the form has an "at" before the hour, and minutes are said with both digits.
    func testWheelsOfATimeInTheirOrder() throws {
        let p = UIDatePicker(); p.preferredDatePickerStyle = .wheels; p.locale = Locale(identifier: "en_US"); p.timeZone = .gmt
        p.date = Date(timeIntervalSince1970: 1_800_000_000)
        for (mode, more) in [(.time, 0), (.dateAndTime, 1)] as [(UIDatePicker.Mode, Int)] {
            p.datePickerMode = mode
            p.layoutIfNeeded()
            let v = try XCTUnwrap(p.subviews.compactMap { $0 as? UIPickerView }.first)
            let said = (more..<v.numberOfComponents).map { v.delegate?.pickerView?(v, titleForRow: v.selectedRow(inComponent: $0), forComponent: $0) ?? "" }
            XCTAssertEqual(said, ["8 o’clock", "00 minutes", "AM"])
        }
    }
}
