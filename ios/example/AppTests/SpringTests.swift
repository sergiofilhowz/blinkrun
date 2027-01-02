@_spi(Fingers) import UIKit
import SwiftUI
import XCTest

/// What opens by itself when something that is carried rests over it.
@MainActor final class SpringTests: XCTestCase {
    private var window: UIWindow!, said: [String] = []
    override func setUp() async throws { window = .ofThePhone(); said = [] }
    override func tearDown() async throws { window.isHidden = true }
    private func wait(_ t: TimeInterval) { RunLoop.main.run(until: Date(timeIntervalSinceNow: t)) }
    private func show(_ c: UIViewController) { window.rootViewController = c; window.makeKeyAndVisible(); window.layoutIfNeeded() }
    /// Carries something there, rests, and goes back to let go.
    private func rest(over p: CGPoint, _ long: Double = 1.5) {
        let f = Finger(CGPoint(x: 200, y: 80), in: window)
        f.down()
        wait(0.7)
        for i in 1...6 { f.move(to: CGPoint(x: 200 + (p.x - 200) * CGFloat(i) / 6, y: 80 + (p.y - 80) * CGFloat(i) / 6)); wait(0.01) }
        wait(long)
        f.move(to: CGPoint(x: 200, y: 80))
        f.up()
        wait(0.1)
    }
    private func page(_ b: some View) -> UIViewController { UIHostingController(rootView: VStack(spacing: 0) { Color.red.frame(height: 120).draggable("word"); b }.frame(maxHeight: .infinity, alignment: .top).ignoresSafeArea()) }

    func testAButtonOpensOnceIfTheAppSaysSo() {
        for on in [SpringLoadingBehavior.automatic, .enabled, .disabled] {
            said = []
            show(page(Button { self.said.append("opens") } label: { Color.blue.frame(height: 100) }.springLoadingBehavior(on)))
            rest(over: CGPoint(x: 100, y: 170), 3.6)
            XCTAssertEqual(said, on == .enabled ? ["opens"] : [])
        }
        show(page(Button { self.said.append("opens") } label: { Color.blue.frame(height: 100) }.springLoadingBehavior(.enabled)))
        rest(over: CGPoint(x: 100, y: 170), 1.5)
        XCTAssertEqual(said, [])
    }
    /// As on a phone: a button looks pressed after half a second, and not any more once it has opened or the finger has gone.
    func testAButtonLooksPressedUntilItOpens() {
        struct Says: ButtonStyle { let f: (Bool) -> Void; func makeBody(configuration c: Configuration) -> some View { c.label.onChange(of: c.isPressed) { f(c.isPressed) } } }
        show(page(Button { self.said.append("opens") } label: { Color.blue.frame(height: 100) }.buttonStyle(Says { self.said.append($0 ? "down" : "up") }).springLoadingBehavior(.enabled)))
        rest(over: CGPoint(x: 100, y: 170), 0.3)
        XCTAssertEqual(said, [])
        rest(over: CGPoint(x: 100, y: 170), 0.8)
        XCTAssertEqual(said, ["down", "up"])
        rest(over: CGPoint(x: 100, y: 170), 2)
        XCTAssertEqual(Set(said.suffix(3)), ["down", "opens", "up"])
        XCTAssertEqual(said.count, 5)
    }
    /// What opens a menu or a group doesn't, whatever the app says.
    func testSegmentsOpenAndMenusAndGroupsDoNot() {
        struct All: View {
            let say: (String) -> Void
            @State private var pick = 0
            @State private var open = false
            var body: some View {
                VStack(spacing: 0) {
                    Picker("", selection: $pick) { Text("one").tag(0); Text("two").tag(1) }.pickerStyle(.segmented).frame(height: 40)
                    DisclosureGroup("group", isExpanded: $open) { Text("inner") }.frame(height: 40, alignment: .top)
                }.springLoadingBehavior(.enabled).onChange(of: pick) { say("pick \(pick)") }.onChange(of: open) { say("open \(open)") }
            }
        }
        show(page(All { self.said.append($0) }))
        rest(over: CGPoint(x: 300, y: 140), 1.6)
        rest(over: CGPoint(x: 100, y: 175), 2.2)
        XCTAssertEqual(said, ["pick 1"])
    }
    private struct Tabs: View {
        let how: SpringLoadingBehavior, say: (Int) -> Void
        @State private var at = 0
        var body: some View {
            TabView(selection: $at) {
                Tab("One", systemImage: "star", value: 0) { Color.red.ignoresSafeArea().draggable("word") }
                Tab("Two", systemImage: "circle", value: 1) { Color.green }.springLoadingBehavior(how)
            }.onChange(of: at) { say(at) }
        }
    }
    func testATabOpensIfTheAppSaysSo() {
        for how in [SpringLoadingBehavior.automatic, .enabled, .disabled] {
            said = []
            show(UIHostingController(rootView: Tabs(how: how) { self.said.append("tab \($0)") }))
            rest(over: CGPoint(x: 245, y: 825), 2)
            XCTAssertEqual(said, how == .enabled ? ["tab 1"] : [])
        }
    }
    func testControlsOfUIKit() {
        let b = UIButton(primaryAction: UIAction { _ in self.said.append("button") }), s = UISegmentedControl(items: ["a", "b"]), red = UIView(frame: CGRect(x: 0, y: 0, width: 402, height: 120)), c = UIViewController()
        final class Gives: NSObject, UIDragInteractionDelegate { func dragInteraction(_ i: UIDragInteraction, itemsForBeginning s: any UIDragSession) -> [UIDragItem] { [UIDragItem(itemProvider: NSItemProvider(object: "word" as NSString))] } }
        let gives = Gives(), drag = UIDragInteraction(delegate: gives)
        drag.isEnabled = true
        red.addInteraction(drag)
        s.addAction(UIAction { _ in self.said.append("segment \(s.selectedSegmentIndex)") }, for: .valueChanged)
        s.selectedSegmentIndex = 0
        (b.frame, s.frame) = (CGRect(x: 0, y: 150, width: 402, height: 50), CGRect(x: 0, y: 220, width: 402, height: 32))
        for v in [red, b, s] { c.view.addSubview(v) }
        show(c)
        rest(over: CGPoint(x: 100, y: 170)); rest(over: CGPoint(x: 300, y: 235))
        XCTAssertEqual(said, [])
        (b.isSpringLoaded, s.isSpringLoaded) = (true, true)
        let many = b.layer.sublayers?.count ?? 0
        rest(over: CGPoint(x: 100, y: 170), 0.5)
        XCTAssertEqual(said, [])
        rest(over: CGPoint(x: 100, y: 170)); rest(over: CGPoint(x: 300, y: 235)); rest(over: CGPoint(x: 300, y: 235))
        // Nothing stays of what was seen meanwhile.
        XCTAssertEqual(b.layer.sublayers?.count ?? 0, many)
        XCTAssertEqual(said, ["button", "segment 1"])
    }
}
