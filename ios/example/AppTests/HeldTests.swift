@_spi(Fingers) @_spi(Modules) import UIKit
@_spi(Modules) import QuartzCore
import SwiftUI
import XCTest
@testable import App

/// Menus that open under a finger that rests, and what is seen over them.
@MainActor final class HeldTests: XCTestCase {
    private var window: UIWindow!
    override func setUp() async throws {
        window = .ofThePhone()
        window.overrideUserInterfaceStyle = .light
        window.rootViewController = UIViewController()
        window.makeKeyAndVisible()
    }
    override func tearDown() async throws { Menus.close(); window.isHidden = true }
    private func wait(_ t: Double) async throws { try await Task.sleep(nanoseconds: UInt64(t * 1e9)) }
    private func hold(_ x: CGFloat, _ y: CGFloat) async throws { let f = Finger(CGPoint(x: x, y: y), in: window); f.down(); try await wait(0.7); f.up() }
    private func tap(_ x: CGFloat, _ y: CGFloat) { let f = Finger(CGPoint(x: x, y: y), in: window); f.down(); f.up() }
    private func screen() -> Pixels { Pixels(UIGraphicsImageRenderer(bounds: window.bounds).image { _ in window.drawHierarchy(in: window.bounds, afterScreenUpdates: true) }) }
    private func colour(_ x: CGFloat, _ y: CGFloat) -> [UInt8] { screen().at(x, y) }

    private final class Shown: UIViewController {
        var log: (String) -> Void = { _ in }
        override func viewDidLoad() { view.backgroundColor = .green; log("loads") }
        override func viewWillAppear(_ a: Bool) { log("will appear") }
        override func viewDidDisappear(_ a: Bool) { log("gone") }
    }
    private final class Teller: NSObject, UIContextMenuInteractionDelegate, UITableViewDataSource, UITableViewDelegate {
        var log: [String] = [], own = false, wish: CGSize? = CGSize(width: 200, height: 120), empty = false, seen: () -> UITargetedPreview? = { nil }
        private func menu(_ id: String) -> UIContextMenuConfiguration {
            let preview: (() -> UIViewController?)? = !own ? nil : { [unowned self] in let c = Shown(); c.log = { [weak self] in self?.log.append($0) }; if let w = self.wish { c.preferredContentSize = w }; return c }
            return UIContextMenuConfiguration(identifier: id as NSString, previewProvider: preview) { [empty] _ in UIMenu(children: empty ? [] : [UIAction(title: "Copy") { _ in }]) }
        }
        func contextMenuInteraction(_ i: UIContextMenuInteraction, configurationForMenuAtLocation p: CGPoint) -> UIContextMenuConfiguration? { menu("box") }
        func contextMenuInteraction(_ i: UIContextMenuInteraction, configuration c: UIContextMenuConfiguration, highlightPreviewForItemWithIdentifier d: any NSCopying) -> UITargetedPreview? { log.append("lifts \(d)"); return seen() }
        func contextMenuInteraction(_ i: UIContextMenuInteraction, willPerformPreviewActionForMenuWith c: UIContextMenuConfiguration, animator a: any UIContextMenuInteractionCommitAnimating) { log.append("tapped \(a.previewViewController is Shown)"); a.addCompletion { [weak self] in self?.log.append("after") } }
        func tableView(_ t: UITableView, numberOfRowsInSection s: Int) -> Int { 5 }
        func tableView(_ t: UITableView, cellForRowAt i: IndexPath) -> UITableViewCell { let c = UITableViewCell(); c.textLabel!.text = "Row \(i.row)"; return c }
        func tableView(_ t: UITableView, contextMenuConfigurationForRowAt i: IndexPath, point: CGPoint) -> UIContextMenuConfiguration? { log.append("row \(i.row)"); return menu("row") }
    }
    private func box(_ t: Teller) -> UILabel {
        let b = UILabel(frame: CGRect(x: 131, y: 200, width: 140, height: 80))
        b.isUserInteractionEnabled = true
        b.addInteraction(UIContextMenuInteraction(delegate: t))
        window.rootViewController!.view.backgroundColor = .blue
        window.rootViewController!.view.addSubview(b)
        window.layoutIfNeeded()
        return b
    }
    /// What has no ground gets none, and isn't seen twice; its shadow is that of its words.
    func testWhatIsHeldIsLifted() async throws {
        let t = Teller(), b = box(t)
        (b.text, b.textAlignment) = ("Hold me", .center)
        try await hold(201, 240)
        XCTAssertTrue(Menus.isOpen)
        XCTAssertEqual(t.log, ["lifts box"])
        XCTAssertEqual(colour(140, 210), [0, 0, 204, 255])
        XCTAssertLessThan(colour(201, 228)[2], 204)
        XCTAssertTrue(b.layer.away)
        Menus.close()
        XCTAssertFalse(b.layer.away)
        XCTAssertEqual(colour(140, 210), [0, 0, 255, 255])
    }
    private final class Order: NSObject, UIContextMenuInteractionDelegate {
        var log: [String] = []
        func contextMenuInteraction(_ i: UIContextMenuInteraction, configurationForMenuAtLocation p: CGPoint) -> UIContextMenuConfiguration? { UIContextMenuConfiguration(identifier: "one" as NSString) { _ in UIMenu(children: [UIAction(title: "Copy") { _ in }]) } }
        func contextMenuInteraction(_ i: UIContextMenuInteraction, configuration c: UIContextMenuConfiguration, highlightPreviewForItemWithIdentifier d: any NSCopying) -> UITargetedPreview? { log.append("lifts"); return nil }
        func contextMenuInteraction(_ i: UIContextMenuInteraction, configuration c: UIContextMenuConfiguration, dismissalPreviewForItemWithIdentifier d: any NSCopying) -> UITargetedPreview? { log.append("goes back"); return nil }
        func contextMenuInteraction(_ i: UIContextMenuInteraction, willDisplayMenuFor c: UIContextMenuConfiguration, animator: (any UIContextMenuInteractionAnimating)?) { log.append("comes") }
        func contextMenuInteraction(_ i: UIContextMenuInteraction, willEndFor c: UIContextMenuConfiguration, animator: (any UIContextMenuInteractionAnimating)?) { log.append("ends") }
        func contextMenuInteraction(_ i: UIContextMenuInteraction, willPerformPreviewActionForMenuWith c: UIContextMenuConfiguration, animator a: any UIContextMenuInteractionCommitAnimating) { log.append("tapped \(a.preferredCommitStyle.rawValue)") }
    }
    /// What is asked comes before what is told, and a tap on what is lifted is told too.
    func testTheOrderOfWhatIsTold() async throws {
        let t = Order(), b = UIView(frame: CGRect(x: 131, y: 200, width: 140, height: 80))
        b.backgroundColor = .red
        b.addInteraction(UIContextMenuInteraction(delegate: t))
        window.rootViewController!.view.addSubview(b)
        window.layoutIfNeeded()
        try await hold(201, 240)
        XCTAssertEqual(t.log, ["lifts", "comes"])
        let f = Finger(CGPoint(x: 201, y: 240), in: window); f.down(); f.up()
        await until { t.log.count > 4 }
        XCTAssertEqual(t.log, ["lifts", "comes", "tapped 0", "ends", "goes back"])
        XCTAssertFalse(Menus.isOpen)
    }
    /// An app says what shape is lifted, and the ground of that.
    func testAShapeOfTheAppsIsLifted() async throws {
        let t = Teller(), b = box(t)
        t.seen = { let p = UIPreviewParameters(); p.visiblePath = UIBezierPath(ovalIn: CGRect(x: 30, y: 0, width: 80, height: 80)); p.backgroundColor = .red; return UITargetedPreview(view: b, parameters: p) }
        try await hold(201, 240)
        let p = screen()
        XCTAssertEqual(p.at(201, 240), [255, 0, 0, 255])
        XCTAssertNotEqual(p.at(165, 204), [255, 0, 0, 255], "the corner of what is round")
        Menus.close()
        try await wait(0.5)
        // Its shadow may be of another shape, and the ground is white where nobody says another.
        t.seen = { let p = UIPreviewParameters(); p.shadowPath = UIBezierPath(rect: CGRect(x: 0, y: -60, width: 140, height: 30)); return UITargetedPreview(view: b, parameters: p) }
        try await hold(201, 240)
        let q = screen()
        XCTAssertEqual(q.at(140, 210), [255, 255, 255, 255])
        XCTAssertLessThan(q.at(201, 150)[2], 180)
        XCTAssertEqual(q.at(290, 275), [0, 0, 204, 255], "no shadow beside it")
    }
    /// Without a wish for a size a preview is as wide as the screen, less 32, and 300 less high; a wish that is too much is made smaller in its proportions; without a menu it is in the middle of the screen.
    func testHowLargePreviewsAre() async throws {
        let t = Teller(), b = box(t), green: [UInt8] = [0, 255, 0, 255]
        t.own = true
        func there(_ r: CGRect, _ what: String) {
            let p = screen()
            for (x, y) in [(r.midX, r.minY + 2), (r.midX, r.maxY - 2), (r.minX + 2, r.midY), (r.maxX - 2, r.midY)] { XCTAssertEqual(p.at(x, y), green, "\(what): \(x) \(y)") }
            for (x, y) in [(r.midX, r.minY - 2), (r.midX, r.maxY + 2), (r.minX - 2, r.midY), (r.maxX + 2, r.midY)] { XCTAssertNotEqual(p.at(x, y), green, "\(what): beside \(x) \(y)") }
        }
        for (wish, empty, r, what) in [(nil, true, CGRect(x: 16, y: 173, width: 370, height: 528.33), "alone"), (CGSize(width: 804, height: 574), true, CGRect(x: 16, y: 305, width: 370, height: 264), "too wide"), (CGSize(width: 100, height: 1148), true, CGRect(x: 176, y: 150, width: 50, height: 574), "too high")] as [(CGSize?, Bool, CGRect, String)] {
            (t.wish, t.empty) = (wish, empty)
            try await hold(201, 240)
            there(r, what)
            Menus.close()
            try await wait(0.5)
        }
        withExtendedLifetime(b) {}
    }
    /// What is lifted may be a view that isn't on the screen, and is where the app says.
    func testAViewOfNowhereIsLifted() async throws {
        let t = Teller(), b = box(t)
        t.seen = {
            let v = UIView(frame: CGRect(x: 0, y: 0, width: 300, height: 60)); v.backgroundColor = .red
            let p = UITargetedPreview(view: v), there = p.retargetedPreview(with: UIPreviewTarget(container: b.superview!, center: CGPoint(x: 201, y: 400)))
            XCTAssertTrue(there.view === v && there.target.center.y == 400)
            return there
        }
        try await hold(201, 240)
        let p = screen()
        XCTAssertEqual(p.at(201, 400), [255, 0, 0, 255])
        XCTAssertEqual(p.at(60, 400), [255, 0, 0, 255])
        XCTAssertNotEqual(p.at(201, 440), [255, 0, 0, 255])
    }
    /// A controller of the app's over the menu, as large as it prefers to be: a tap on it is told, and sends the menu away.
    func testAPreviewOfTheApps() async throws {
        let t = Teller(), b = box(t)
        t.own = true
        try await hold(201, 240)
        withExtendedLifetime(b) {}
        XCTAssertEqual(t.log, ["loads", "lifts box", "will appear"])
        let p = screen()
        XCTAssertEqual(p.at(201, 240), [0, 255, 0, 255])
        XCTAssertEqual(p.at(110, 240), [0, 255, 0, 255])
        XCTAssertNotEqual(p.at(95, 240), [0, 255, 0, 255])
        tap(201, 240)
        XCTAssertFalse(Menus.isOpen)
        try await wait(0.1)
        XCTAssertEqual(t.log.dropFirst(3), ["tapped true", "gone", "after"])
    }
    /// It is over the menu wherever what was held is, and has appeared before what the app adds to its coming happens. A finger that goes along over it does nothing; after a tap it is gone before the menu says that it ends.
    func testAPreviewBeforeAndAfter() async throws {
        final class Teller: NSObject, UIContextMenuInteractionDelegate {
            var log: [String] = []
            final class Page: UIViewController {
                var log: (String) -> Void = { _ in }
                override func viewDidAppear(_ a: Bool) { log("there \(view.window != nil) \(a)") }
                override func viewDidDisappear(_ a: Bool) { log("gone \(a)") }
            }
            func contextMenuInteraction(_ i: UIContextMenuInteraction, configurationForMenuAtLocation p: CGPoint) -> UIContextMenuConfiguration? {
                UIContextMenuConfiguration(identifier: nil, previewProvider: { [unowned self] in let c = Page(); c.view.backgroundColor = .green; c.preferredContentSize = CGSize(width: 200, height: 150); c.log = { [weak self] in self?.log.append($0) }; return c }) { _ in UIMenu(children: [UIAction(title: "Copy") { _ in }]) }
            }
            private func add(_ a: (any UIContextMenuInteractionAnimating)?, _ n: String) { log.append("will \(n)"); a?.addAnimations { [weak self] in self?.log.append("along \(n)") }; a?.addCompletion { [weak self] in self?.log.append("after \(n)") } }
            func contextMenuInteraction(_ i: UIContextMenuInteraction, willDisplayMenuFor c: UIContextMenuConfiguration, animator a: (any UIContextMenuInteractionAnimating)?) { add(a, "come") }
            func contextMenuInteraction(_ i: UIContextMenuInteraction, willEndFor c: UIContextMenuConfiguration, animator a: (any UIContextMenuInteractionAnimating)?) { add(a, "end") }
            func contextMenuInteraction(_ i: UIContextMenuInteraction, willPerformPreviewActionForMenuWith c: UIContextMenuConfiguration, animator a: any UIContextMenuInteractionCommitAnimating) { add(a, "show \(a.preferredCommitStyle.rawValue)") }
        }
        let t = Teller(), b = UIView(frame: CGRect(x: 20, y: 770, width: 100, height: 44))
        b.addInteraction(UIContextMenuInteraction(delegate: t))
        window.rootViewController!.view.addSubview(b)
        window.layoutIfNeeded()
        try await hold(60, 790)
        XCTAssertEqual(t.log.prefix(3), ["will come", "there true false", "along come"])
        // 62 of menu, 16 between them and 16 to the end of the safe area.
        let p = screen(), y = CGFloat(840 - 16 - 62 - 16 - 150)
        XCTAssertEqual(p.at(116, y + 3), [0, 255, 0, 255])
        XCTAssertEqual(p.at(116, y + 147), [0, 255, 0, 255])
        XCTAssertNotEqual(p.at(116, y - 3), [0, 255, 0, 255])
        let f = Finger(CGPoint(x: 116, y: y + 100), in: window)
        f.down(); f.move(to: CGPoint(x: 116, y: y + 50)); f.up()
        XCTAssertTrue(Menus.isOpen)
        await until { t.log.last == "after come" }
        t.log = []
        tap(116, y + 50)
        await until { t.log.count > 6 }
        XCTAssertEqual(t.log, ["will show 1", "gone false", "will end", "along show 1", "along end", "after show 1", "after end"])
    }
    /// A table hears the first finger that rests on a row.
    func testARowIsHeld() async throws {
        let t = Teller(), table = UITableView(frame: window.bounds)
        (table.dataSource, table.delegate) = (t, t)
        window.rootViewController!.view.addSubview(table)
        window.layoutIfNeeded()
        let r = table.convert(table.rectForRow(at: IndexPath(row: 2, section: 0)), to: nil)
        try await hold(100, r.midY)
        XCTAssertEqual(t.log, ["row 2"])
        XCTAssertTrue(Menus.isOpen)
    }
    private final class Old: UITableViewController {
        var log: [String] = []
        override func tableView(_ t: UITableView, numberOfRowsInSection s: Int) -> Int { 3 }
        override func tableView(_ t: UITableView, cellForRowAt p: IndexPath) -> UITableViewCell { let c = UITableViewCell(); c.textLabel?.text = "Row \(p.row)"; return c }
        override func tableView(_ t: UITableView, shouldShowMenuForRowAt p: IndexPath) -> Bool { log.append("menu \(p.row)"); return p.row != 2 }
        override func tableView(_ t: UITableView, canPerformAction a: Selector, forRowAt p: IndexPath, withSender s: Any?) -> Bool { log.append("can \(a)"); return a == #selector(copy(_:)) }
        override func tableView(_ t: UITableView, performAction a: Selector, forRowAt p: IndexPath, withSender s: Any?) { log.append("does \(a)") }
        override func tableView(_ t: UITableView, didHighlightRowAt p: IndexPath) { log.append("lit") }
        override func tableView(_ t: UITableView, didUnhighlightRowAt p: IndexPath) { log.append("unlit") }
        override func tableView(_ t: UITableView, didSelectRowAt p: IndexPath) { log.append("chosen") }
    }
    /// The menu that rows had before: the app is asked for what the system knows, and the row stays lit for as long as the words are there.
    func testTheOldMenuOfARow() async throws {
        let c = Old(style: .plain); window.rootViewController = c; window.layoutIfNeeded()
        try await hold(200, 140)
        XCTAssertEqual(c.log, ["lit", "menu 1", "can cut:", "can copy:", "can paste:", "unlit"])
        XCTAssertEqual(c.tableView.cellForRow(at: IndexPath(row: 1, section: 0))?.isHighlighted, true)
        let copy = try XCTUnwrap(Asked.tree().first { $0.label == "Copy" }); XCTAssertEqual(copy.frame, CGRect(x: 171, y: 181, width: 68, height: 44))
        c.log = []; tap(copy.frame.midX, copy.frame.midY); try await wait(0.5)
        XCTAssertEqual(c.log, ["does copy:"])
        XCTAssertEqual(c.tableView.cellForRow(at: IndexPath(row: 1, section: 0))?.isHighlighted, false)
        // One that has none is chosen, as any other that somebody rests on.
        c.log = []; try await hold(200, 190); XCTAssertEqual(c.log, ["lit", "menu 2", "unlit", "chosen"])
    }
    /// A scroll view that has its insets to itself says that they changed.
    func testInsetsThatAreTheAppsOwnAreTold() async throws {
        final class Hears: NSObject, UIScrollViewDelegate { var log: [UIEdgeInsets] = []; func scrollViewDidChangeAdjustedContentInset(_ s: UIScrollView) { log.append(s.adjustedContentInset) } }
        let c = UIViewController(), s = UIScrollView(frame: window.bounds), h = Hears(); s.contentSize = CGSize(width: 402, height: 2000); s.delegate = h; c.view.addSubview(s); window.rootViewController = c; window.layoutIfNeeded()
        h.log = []; s.contentInsetAdjustmentBehavior = .never; s.layoutIfNeeded(); s.contentInset.bottom = 30; s.layoutIfNeeded()
        XCTAssertEqual(h.log, [.zero, UIEdgeInsets(top: 0, left: 0, bottom: 30, right: 0)])
    }
    /// What is told to be a sheet hangs on nothing; who listens to it is asked as what it is.
    func testASheetIsNoPopover() {
        for s in [UIModalPresentationStyle.pageSheet, .formSheet] { let c = UIViewController(); c.modalPresentationStyle = s; XCTAssertNil(c.popoverPresentationController); XCTAssertNotNil(c.sheetPresentationController) }
        let c = UIViewController(); c.modalPresentationStyle = .popover; XCTAssertNotNil(c.popoverPresentationController)
    }
    func testSwiftUIsPreviewAndShape() async throws {
        struct Two: View {
            var body: some View {
                VStack(spacing: 100) {
                    Color.red.frame(width: 60, height: 60).contextMenu { Button("Copy") {} } preview: { Color.green.frame(width: 200, height: 100) }
                    Color.red.frame(width: 100, height: 100).contentShape(.contextMenuPreview, Circle()).contextMenu { Button("Copy") {} }
                }.frame(maxHeight: .infinity, alignment: .top).padding(.top, 150).ignoresSafeArea()
            }
        }
        window.rootViewController = UIHostingController(rootView: Two())
        window.layoutIfNeeded()
        try await hold(201, 180)
        XCTAssertEqual(colour(201, 180), colour(120, 180))
        XCTAssertNotEqual(colour(201, 180), colour(90, 180))
        Menus.close()
        try await wait(0.1)
        try await hold(201, 360)
        let p = screen()
        XCTAssertEqual(p.at(201, 360), p.at(201, 312))
        XCTAssertNotEqual(p.at(201, 360), p.at(155, 314), "the corner of what is round")
    }
    /// A row leaves its place in a list, and has round corners all around while it is over the menu.
    func testARowIsLiftedOutOfItsList() async throws {
        struct Rows: View {
            var body: some View { List { Text("One").listRowBackground(Color.red).contextMenu { Button("Copy") {} }; Text("Two") }.scrollContentBackground(.hidden).background(.blue) }
        }
        window.rootViewController = UIHostingController(rootView: Rows())
        window.layoutIfNeeded()
        let top = (0..<600).first { colour(201, CGFloat($0))[2] < 200 }.map(CGFloat.init)!
        let red = colour(201, top + 20), corner = colour(18, top + 48)
        XCTAssertEqual(corner, red)
        try await hold(201, top + 26)
        XCTAssertTrue(Menus.isOpen)
        let p = screen()
        XCTAssertEqual(p.at(201, top + 20), red)
        XCTAssertLessThan(p.at(18, top + 50)[0], 20, "what is under the list")
    }

    /// Where the row with these words is, in the window.
    private func row(_ words: String) throws -> CGPoint {
        func look(_ v: UIView) -> UIView? { v.accessibilityLabel == words && v is UIControl ? v : v.subviews.lazy.compactMap(look).first }
        let r = try XCTUnwrap(look(window))
        return r.convert(CGPoint(x: r.bounds.midX, y: r.bounds.midY), to: nil)
    }
    /// The finger that opened a menu goes on to a row, and chooses it where it lifts. One that stays where it was leaves the menu there.
    func testAFingerGoesOnIntoItsMenu() async throws {
        var chosen: [String] = []
        let b = UIButton(configuration: .filled()), rows = ["One", "Two"].map { n in UIAction(title: n) { _ in chosen.append(n) } }
        (b.frame, b.menu, b.showsMenuAsPrimaryAction) = (CGRect(x: 100, y: 200, width: 200, height: 50), UIMenu(children: rows), true)
        window.rootViewController!.view.addSubview(b)
        window.layoutIfNeeded()
        var f = Finger(CGPoint(x: 200, y: 225), in: window)
        f.down(); try await wait(0.05)
        XCTAssertFalse(Menus.isOpen)
        try await wait(0.3)
        XCTAssertTrue(Menus.isOpen)
        f.move(to: CGPoint(x: 203, y: 227)); f.up()
        XCTAssertTrue(Menus.isOpen && chosen.isEmpty)
        Menus.close(); try await wait(0.5)
        f = Finger(CGPoint(x: 200, y: 225), in: window)
        f.down(); try await wait(0.3)
        let two = try row("Two")
        f.move(to: CGPoint(x: two.x, y: two.y - 20)); f.move(to: two); f.up()
        XCTAssertEqual(chosen, ["Two"])
        XCTAssertFalse(Menus.isOpen)
        // Beside all rows it does nothing.
        try await wait(0.5)
        f = Finger(CGPoint(x: 200, y: 225), in: window)
        f.down(); try await wait(0.3); f.move(to: CGPoint(x: 20, y: 800)); f.up()
        XCTAssertTrue(Menus.isOpen && chosen.count == 1)
    }

    func testAFingerGoesOnIntoAMenuOfSwiftUI() async throws {
        final class Said { var all: [String] = [] }
        let said = Said()
        window.rootViewController = UIHostingController(rootView: ScrollView {
            VStack {
                Menu("Press") { Button("One") { said.all.append("One") }; Button("Two") { said.all.append("Two") } }.frame(height: 100)
                Text("Hold").frame(width: 200, height: 100).contextMenu { Button("Three") { said.all.append("Three") } }
                Color.red.frame(height: 2000)
            }
        })
        window.layoutIfNeeded()
        try await wait(0.1)
        var f = Finger(CGPoint(x: 201, y: 112), in: window)
        f.down(); try await wait(0.3)
        XCTAssertTrue(Menus.isOpen)
        f.move(to: try row("One")); f.move(to: try row("Two")); f.up()
        XCTAssertEqual(said.all, ["Two"])
        try await wait(0.5)
        f = Finger(CGPoint(x: 201, y: 212), in: window)
        f.down(); try await wait(0.7)
        XCTAssertTrue(Menus.isOpen)
        let three = try row("Three")
        f.move(to: CGPoint(x: three.x, y: three.y - 20)); f.move(to: three); f.up()
        XCTAssertEqual(said.all, ["Two", "Three"])
        func scroll(_ v: UIView) -> UIScrollView? { v as? UIScrollView ?? v.subviews.lazy.compactMap(scroll).first }
        if let s = scroll(window.rootViewController!.view) { XCTAssertEqual(s.contentOffset.y, -62, "nothing scrolls under a menu") }
    }
}

/// What is called by an older name does what the newer one does.
@MainActor final class OlderNameTests: XCTestCase {
    private var window: UIWindow!
    override func setUp() async throws { window = .ofThePhone(); window.rootViewController = UIViewController(); window.makeKeyAndVisible() }
    override func tearDown() async throws { Menus.close(); window.isHidden = true }
    private final class Hit: UIView { var hits = 0; override func touchesBegan(_ t: Set<UITouch>, with e: UIEvent?) { hits += 1 } }
    private func tap(_ x: CGFloat, _ y: CGFloat) { let f = Finger(CGPoint(x: x, y: y), in: window); f.down(); f.up() }
    /// As often as the app asked for it
    func testFingersThatAreIgnored() {
        let v = Hit(frame: window.bounds), a = UIApplication.shared; window.rootViewController!.view.addSubview(v)
        a.beginIgnoringInteractionEvents(); a.beginIgnoringInteractionEvents(); a.endIgnoringInteractionEvents()
        XCTAssertTrue(a.isIgnoringInteractionEvents); tap(200, 300); XCTAssertEqual(v.hits, 0)
        a.endIgnoringInteractionEvents(); a.endIgnoringInteractionEvents()
        XCTAssertFalse(a.isIgnoringInteractionEvents); tap(200, 300); XCTAssertEqual(v.hits, 1)
    }
    /// What has no need to scroll lies under the bar if its screen says so, and what has keeps clear of it in any case.
    func testWhatScrollsUnderABar() {
        func inset(_ high: CGFloat, _ own: Bool) -> CGFloat {
            let c = UIViewController(), s = UIScrollView(frame: window.bounds); s.contentSize = CGSize(width: 402, height: high); c.automaticallyAdjustsScrollViewInsets = own; c.view.addSubview(s)
            window.rootViewController = UINavigationController(rootViewController: c); window.layoutIfNeeded()
            return s.adjustedContentInset.top
        }
        XCTAssertEqual([inset(100, true), inset(100, false), inset(2000, true), inset(2000, false)], [116, 0, 116, 116])
    }
    /// Who opens an address is asked by the newest name that it has.
    func testWhoOpensAnAddress() {
        final class Oldest: NSObject, UIApplicationDelegate { var was: URL?; func application(_ a: UIApplication, handleOpen u: URL) -> Bool { was = u; return true } }
        final class Older: NSObject, UIApplicationDelegate { var was: URL?; func application(_ a: UIApplication, open u: URL, sourceApplication: String?, annotation: Any) -> Bool { was = u; return sourceApplication == nil } }
        let (a, b, u) = (Oldest(), Older(), URL(string: "app://there")!)
        let own = UIApplication.shared.delegate; defer { UIApplication.shared.delegate = own }
        for d in [a, b] as [any UIApplicationDelegate] { UIApplication.shared.delegate = d; UIApplication.shared.take(u) }
        XCTAssertEqual([a.was, b.was], [u, u])
    }
    func testNamesForTheSame() {
        XCTAssertEqual(UI_USER_INTERFACE_IDIOM(), .phone); XCTAssertTrue(UIEdgeInsetsEqualToEdgeInsets(.zero, UIEdgeInsets()))
        let c = UIViewController(); c.isModalInPopover = true; XCTAssertTrue(c.isModalInPresentation)
        let s = UISearchController(searchResultsController: nil); s.dimsBackgroundDuringPresentation = true; XCTAssertTrue(s.obscuresBackgroundDuringPresentation)
        XCTAssertEqual(UIBarMetrics.landscapePhone, .compact); XCTAssertEqual(UIBarStyle.blackTranslucent.rawValue, 2)
        XCTAssertEqual(UIKeyCommand(input: "a", modifierFlags: .command, action: #selector(UIResponder.copy(_:)), discoverabilityTitle: "All").discoverabilityTitle, "All")
    }
}
