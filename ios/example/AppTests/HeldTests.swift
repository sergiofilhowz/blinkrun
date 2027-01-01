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
        var log: [String] = [], own = false, seen: () -> UITargetedPreview? = { nil }
        private func menu(_ id: String) -> UIContextMenuConfiguration {
            let preview: (() -> UIViewController?)? = !own ? nil : { let c = Shown(); c.log = { [weak self] in self?.log.append($0) }; c.preferredContentSize = CGSize(width: 200, height: 120); return c }
            return UIContextMenuConfiguration(identifier: id as NSString, previewProvider: preview) { _ in UIMenu(children: [UIAction(title: "Copy") { _ in }]) }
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
    /// What has no ground gets one, and isn't seen twice.
    func testWhatIsHeldIsLifted() async throws {
        let t = Teller(), b = box(t)
        (b.text, b.textAlignment) = ("Hold me", .center)
        try await hold(201, 240)
        XCTAssertTrue(Menus.isOpen)
        XCTAssertEqual(t.log, ["lifts box"])
        XCTAssertEqual(colour(140, 210), [255, 255, 255, 255])
        XCTAssertTrue(b.layer.away)
        Menus.close()
        XCTAssertFalse(b.layer.away)
        XCTAssertEqual(colour(140, 210), [0, 0, 255, 255])
    }
    /// An app says what shape is lifted, and the ground of that.
    func testAShapeOfTheAppsIsLifted() async throws {
        let t = Teller(), b = box(t)
        t.seen = { let p = UIPreviewParameters(); p.visiblePath = UIBezierPath(ovalIn: CGRect(x: 30, y: 0, width: 80, height: 80)); p.backgroundColor = .red; return UITargetedPreview(view: b, parameters: p) }
        try await hold(201, 240)
        let p = screen()
        XCTAssertEqual(p.at(201, 240), [255, 0, 0, 255])
        XCTAssertNotEqual(p.at(165, 204), [255, 0, 0, 255], "the corner of what is round")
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
        XCTAssertEqual(t.log.dropFirst(3), ["tapped true", "after", "gone"])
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
}
