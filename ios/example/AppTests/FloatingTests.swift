@_spi(Fingers) @_spi(Modules) import UIKit
import XCTest

/// What stays at the ends of a table while its rows go on, and controls that have a menu of their own. The places are Apple's.
@MainActor final class FloatingTests: XCTestCase {
    private final class Source: NSObject, UITableViewDataSource, UITableViewDelegate {
        func numberOfSections(in t: UITableView) -> Int { 3 }
        func tableView(_ t: UITableView, numberOfRowsInSection s: Int) -> Int { 20 }
        func tableView(_ t: UITableView, cellForRowAt i: IndexPath) -> UITableViewCell { UITableViewCell() }
        func tableView(_ t: UITableView, titleForHeaderInSection s: Int) -> String? { "Head \(s)" }
        func tableView(_ t: UITableView, titleForFooterInSection s: Int) -> String? { "Foot \(s)" }
        func tableView(_ t: UITableView, heightForRowAt i: IndexPath) -> CGFloat { 50 }
        func tableView(_ t: UITableView, heightForHeaderInSection s: Int) -> CGFloat { 30 }
        func tableView(_ t: UITableView, heightForFooterInSection s: Int) -> CGFloat { 20 }
    }
    private func shown(_ style: UITableView.Style, _ body: (UITableView) -> Void) {
        let w = UIWindow.ofThePhone(), c = UIViewController(), t = UITableView(frame: CGRect(x: 0, y: 200, width: 402, height: 400), style: style), s = Source()
        // It asks for every height, and guesses none.
        (t.dataSource, t.delegate, t.sectionHeaderTopPadding, t.estimatedRowHeight) = (s, s, 0, 0)
        c.view.addSubview(t)
        w.rootViewController = c
        w.makeKeyAndVisible()
        w.layoutIfNeeded()
        body(t)
        w.isHidden = true
        withExtendedLifetime(s) {}
    }
    /// As its header stays at the upper end, the footer of what is seen last stays at the lower one: in a plain table alone.
    func testFootersStayAtTheLowerEnd() {
        shown(.plain) { t in
            XCTAssertEqual(t.footerView(forSection: 0)?.frame, CGRect(x: 0, y: 380, width: 402, height: 20))
            XCTAssertNil(t.footerView(forSection: 1))
            // The rows of the first end at 1030, and its footer goes with them.
            t.contentOffset.y = 660
            t.layoutIfNeeded()
            XCTAssertEqual(t.footerView(forSection: 0)?.frame.minY, 1030)
            XCTAssertEqual(t.headerView(forSection: 0)?.frame.minY, 660)
            // The next one's is pushed out below by its own header, for as long as there are no rows of it.
            t.contentOffset.y = 690
            t.layoutIfNeeded()
            XCTAssertEqual(t.headerView(forSection: 1)?.frame.minY, 1050)
            XCTAssertEqual(t.footerView(forSection: 1)?.frame.minY, 1080)
        }
        shown(.grouped) { t in
            XCTAssertNil(t.footerView(forSection: 0))
            t.contentOffset.y = 700
            t.layoutIfNeeded()
            XCTAssertEqual(t.footerView(forSection: 0)?.frame.minY, 1030)
        }
    }
    private final class Pops: UIControl {
        var log: [String] = []
        override func contextMenuInteraction(_ i: UIContextMenuInteraction, configurationForMenuAtLocation p: CGPoint) -> UIContextMenuConfiguration? {
            log.append("asks")
            return UIContextMenuConfiguration(actionProvider: { _ in UIMenu(children: [UIAction(title: "One") { [unowned self] _ in log.append("one") }]) })
        }
        override func contextMenuInteraction(_ i: UIContextMenuInteraction, willDisplayMenuFor c: UIContextMenuConfiguration, animator: (any UIContextMenuInteractionAnimating)?) { log.append("shows") }
        override func contextMenuInteraction(_ i: UIContextMenuInteraction, willEndFor c: UIContextMenuConfiguration, animator: (any UIContextMenuInteractionAnimating)?) { log.append("ends") }
    }
    /// Any control may have a menu: it is asked for it itself, at a touch if it says so.
    func testAControlHasAMenu() async {
        let w = UIWindow.ofThePhone(), c = UIViewController(), p = Pops(frame: CGRect(x: 100, y: 300, width: 100, height: 44))
        c.view.addSubview(p)
        w.rootViewController = c
        w.makeKeyAndVisible()
        defer { w.isHidden = true }
        w.layoutIfNeeded()
        func tap(_ at: CGPoint) { let f = Finger(at, in: w); f.down(); f.up(); w.layoutIfNeeded() }
        p.showsMenuAsPrimaryAction = true
        tap(CGPoint(x: 150, y: 320))
        XCTAssertEqual(p.log, [])
        XCTAssertFalse(p.interactions.contains { $0 === p.contextMenuInteraction })
        p.isContextMenuInteractionEnabled = true
        XCTAssertTrue(p.interactions.contains { $0 === p.contextMenuInteraction })
        p.addAction(UIAction { [unowned p] _ in p.log.append("menu") }, for: .menuActionTriggered)
        tap(CGPoint(x: 150, y: 320))
        try? await Task.sleep(for: .milliseconds(600))
        XCTAssertEqual(p.log.filter { $0 != "menu" }, ["asks", "shows"])
        XCTAssertTrue(p.log.contains("menu"))
        let row = Asked.tree().last { $0.kind == .button && $0.label == "One" }!
        tap(CGPoint(x: row.frame.midX, y: row.frame.midY))
        await until { p.log.contains("ends") }
        XCTAssertEqual(Set(p.log), ["asks", "menu", "shows", "one", "ends"])
        p.isContextMenuInteractionEnabled = false
        XCTAssertFalse(p.interactions.contains { $0 === p.contextMenuInteraction })
        // A button that is given a menu turns it on.
        let b = UIButton()
        XCTAssertFalse(b.isContextMenuInteractionEnabled)
        b.menu = UIMenu(children: [])
        XCTAssertTrue(b.isContextMenuInteractionEnabled)
    }
    /// Who says it for all that is shown within it has the last word on how that comes.
    func testWhoShowsSaysHowItComes() {
        let w = UIWindow.ofThePhone(), root = UIViewController(), next = UIViewController()
        w.rootViewController = root
        w.makeKeyAndVisible()
        defer { w.isHidden = true }
        (root.definesPresentationContext, root.providesPresentationContextTransitionStyle, root.modalTransitionStyle) = (true, true, .crossDissolve)
        next.modalPresentationStyle = .overCurrentContext
        root.present(next, animated: true)
        w.layoutIfNeeded()
        // What fades is where it will be from the first moment on; what rises begins below.
        XCTAssertEqual(next.view.convert(next.view.bounds, to: w).minY, 0)
        XCTAssertEqual(next.modalTransitionStyle, .coverVertical)
    }
}
