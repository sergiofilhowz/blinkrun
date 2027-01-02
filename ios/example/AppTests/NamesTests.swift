@_spi(Modules) @_spi(Fingers) import UIKit
import XCTest

/// Names of UIKit's that an app seldom has: that they exist, and that they do what they say.
@MainActor final class NamesTests: XCTestCase {
    // MARK: Notifications that have a type

    func testWhatANotificationSaysHasAType() async {
        let w = UIWindow.ofThePhone(), c = UIViewController(), f = UITextField(frame: CGRect(x: 20, y: 100, width: 200, height: 40))
        w.rootViewController = c; c.view.addSubview(f); w.makeKeyAndVisible()
        var heard: [String] = []
        let all = [NotificationCenter.default.addObserver(of: f, for: .textDidBeginEditing) { _ in heard.append("begins") },
                   NotificationCenter.default.addObserver(of: f, for: .textDidChange) { _ in heard.append("changes") },
                   NotificationCenter.default.addObserver(of: f, for: .textDidEndEditing) { heard.append("ends, \($0.reason == .committed)") },
                   NotificationCenter.default.addObserver(of: UIScreen.self, for: .keyboardWillShow) { heard.append("keys as wide as \(Int($0.endFrame.width))") }]
        f.becomeFirstResponder(); f.insertText("a")
        await until { heard.contains { $0.hasPrefix("keys") } }
        f.resignFirstResponder()
        await until { heard.contains { $0.hasPrefix("ends") } }
        XCTAssertEqual(heard.filter { !$0.hasPrefix("keys") }, ["begins", "changes", "ends, true"])
        XCTAssert(heard.contains("keys as wide as \(Int(w.bounds.width))"), "\(heard)")
        all.forEach(NotificationCenter.default.removeObserver)
        w.isHidden = true
    }
    func testAMessageIsToldAsItsNotification() {
        var name: Notification.Name?
        let o = NotificationCenter.default.addObserver(forName: UIApplication.didReceiveMemoryWarningNotification, object: nil, queue: nil) { name = $0.name }
        NotificationCenter.default.post(UIApplication.DidReceiveMemoryWarningMessage(), subject: UIApplication.shared)
        XCTAssertEqual(name, UIApplication.didReceiveMemoryWarningNotification)
        NotificationCenter.default.removeObserver(o)
    }

    // MARK: What is said of a view

    func testWordsForAViewAreAskedWhenTheyAreNeeded() {
        let v = UIView()
        var n = 0
        v.accessibilityLabelBlock = { n += 1; return "asked \(n)" }
        XCTAssertEqual([v.accessibilityLabel, v.accessibilityLabel], ["asked 1", "asked 2"])
        v.accessibilityLabelBlock = nil
        v.accessibilityAttributedLabel = NSAttributedString(string: "with signs")
        XCTAssertEqual(v.accessibilityLabel, "with signs")
        v.accessibilityLabel = "plain"
        XCTAssertEqual(v.accessibilityAttributedLabel?.string, "plain")
        var did = false
        v.accessibilityActivateBlock = { did = true; return true }
        XCTAssert(v.accessibilityActivate() && did)
    }
    func testAnActionOfAnAppsOwnHasWordsWithSigns() {
        let a = UIAccessibilityCustomAction(attributedName: NSAttributedString(string: "Mark")) { _ in true }
        XCTAssertEqual(a.name, "Mark")
        XCTAssertEqual(a.actionHandler?(a), true)
    }

    // MARK: Sources whose names have no type

    func testAListOutOfNamesOfAnyKind() {
        let w = UIWindow.ofThePhone(), t = UITableView(frame: CGRect(x: 0, y: 0, width: 300, height: 400))
        w.addSubview(t); w.isHidden = false
        t.register(UITableViewCell.self, forCellReuseIdentifier: "c")
        let s = UITableViewDiffableDataSourceReference(tableView: t) { t, p, x in let c = t.dequeueReusableCell(withIdentifier: "c", for: p); c.textLabel?.text = "\(x)"; return c }
        let what = NSDiffableDataSourceSnapshotReference()
        what.appendSections(withIdentifiers: ["a", "b"])
        what.appendItems(withIdentifiers: [1, 2], intoSectionWithIdentifier: "a")
        what.appendItems(withIdentifiers: ["three"], intoSectionWithIdentifier: "b")
        what.insertItems(withIdentifiers: [0], beforeItemWithIdentifier: 1)
        s.applySnapshot(what, animatingDifferences: false)
        t.layoutIfNeeded()
        XCTAssertEqual(t.visibleCells.map { $0.textLabel?.text }, ["0", "1", "2", "three"])
        XCTAssertEqual(s.indexPath(forItemIdentifier: "three"), IndexPath(row: 0, section: 1))
        XCTAssertEqual(s.itemIdentifier(for: IndexPath(row: 2, section: 0)) as? Int, 2)
        w.isHidden = true
    }
    func testAnOutlineOutOfNamesOfAnyKind() {
        let s = NSDiffableDataSourceSectionSnapshotReference()
        s.appendItems(["fruit", "stone"]); s.appendItems(["apple", 7], intoParentItem: "fruit")
        XCTAssertEqual(s.visibleItems.count, 2)
        s.expandItems(["fruit"])
        XCTAssertEqual(s.visibleItems.map { "\($0)" }, ["fruit", "apple", "7", "stone"])
        XCTAssertEqual(s.expandedItems().map { "\($0)" }, ["fruit"])
        XCTAssertEqual(s.parent(ofChildItem: 7) as? String, "fruit")
        XCTAssertEqual(s.index(ofItem: "nothing"), NSNotFound)
    }

    // MARK: Scenes

    func testAPhoneHasOneSceneAndSaysSo() async {
        var wrong: (any Error)?
        UIApplication.shared.activateSceneSession(for: UISceneSessionActivationRequest()) { wrong = $0 }
        await until { wrong != nil }
        XCTAssertEqual((wrong as? UISceneError)?.code, .multipleScenesNotSupported)
    }
    func testAWindowOfItsOwnIsSomethingElseOnAPhone() {
        var did = false
        let a = UIWindowScene.ActivationAction(alternate: UIAction(title: "Open here") { _ in did = true }) { _ in nil }
        XCTAssertEqual(a.title, "Open here")
        a.performWithSender(nil, target: nil)
        XCTAssert(did)
        XCTAssert(UIWindowScene.ActivationAction { _ in nil }.attributes.contains(.hidden))
    }

    // MARK: Traits

    func testATraitIsSaidByItsType() {
        let t = UITraitCollection(UITraitUserInterfaceStyle.self, value: .dark)
        XCTAssertEqual(t.userInterfaceStyle, .dark)
        let all: [UITrait] = [UITraitHorizontalSizeClass.self, UITraitNavigationTitleAlignment.self]
        XCTAssertEqual(all.count, 2)
        XCTAssertEqual(UITraitCollection(hdrHeadroomUsageLimit: .active).hdrHeadroomUsageLimit, .active)
        XCTAssertEqual(UITraitCollection().verticalBarEdge, .unspecified)
    }

    // MARK: Two screens that share one

    private final class Plain: UIViewController { var size = CGSize.zero; override func loadView() { view = UIView() } }
    func testTwoScreensShareOneByHowItStands() {
        let w = UIWindow.ofThePhone(), all = UIArrangementViewController(), a = Plain(), b = Plain()
        all.setViewController(a, for: .primary); all.setViewController(b, for: .secondary)
        w.rootViewController = all; w.isHidden = false; w.layoutIfNeeded()
        let full = w.bounds
        XCTAssertEqual([a.view.frame, b.view.frame], [full, full])
        XCTAssertEqual(all.view.subviews, [b.view, a.view])
        var how = UISplitArrangement()
        all.updateArrangement(how); w.layoutIfNeeded()
        XCTAssertEqual([a.view.frame.height, b.view.frame.minY], [full.height / 2, full.height / 2])
        var one = how.defaultViewProperties
        one.height.preferred = .fractional(0.25)
        how.setViewProperties(one, for: .primary)
        all.updateArrangement(how); w.layoutIfNeeded()
        XCTAssertEqual(a.view.frame, CGRect(x: 0, y: 0, width: full.width, height: full.height / 4))
        one.height.minimum = .absolute(300)
        how.setViewProperties(one, for: .primary)
        all.updateArrangement(how); w.layoutIfNeeded()
        XCTAssertEqual([a.view.frame.height, b.view.frame.height], [300, full.height - 300])
        all.updateArrangement(UISplitArrangement().axes(.horizontal)); w.layoutIfNeeded()
        XCTAssertEqual(all.state(for: .secondary)?.isHidden, true)
        XCTAssertEqual(a.view.frame, full)
        XCTAssert(a.arrangementViewController === all && all.placement(for: b) == .secondary)
        w.isHidden = true
    }

    // MARK: Bars

    func testTheButtonThatMattersLeastGoesFirst() {
        let w = UIWindow.ofThePhone(), c = UIViewController(), n = UINavigationController(rootViewController: c)
        c.navigationItem.rightBarButtonItems = ["Alpha", "Bravo", "Gamma", "Delta", "Echo"].map { UIBarButtonItem(title: $0, primaryAction: UIAction { _ in }) }
        c.navigationItem.rightBarButtonItems![3].visibilityPriority = .low
        w.rootViewController = n; w.isHidden = false; w.layoutIfNeeded()
        func names() -> [String] { Asked.tree().map(\.label).filter { ["Alpha", "Bravo", "Gamma", "Delta", "Echo", "More"].contains($0) } }
        let all = names()
        XCTAssert(all.contains("More") && all.contains("Bravo") && !all.contains("Delta"), "\(all)")
        w.isHidden = true
    }
}
