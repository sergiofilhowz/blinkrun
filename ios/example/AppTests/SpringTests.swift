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
    private func rest(over p: CGPoint, _ long: Double = 1.1) {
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
            rest(over: CGPoint(x: 100, y: 170), 2.2)
            XCTAssertEqual(said, on == .enabled ? ["opens"] : [])
        }
        show(page(Button { self.said.append("opens") } label: { Color.blue.frame(height: 100) }.springLoadingBehavior(.enabled)))
        rest(over: CGPoint(x: 100, y: 170), 0.2)
        XCTAssertEqual(said, [])
    }
    private struct Tabs: View {
        let off: Bool, say: (Int) -> Void
        @State private var at = 0
        var body: some View {
            TabView(selection: $at) {
                Tab("One", systemImage: "star", value: 0) { Color.red.ignoresSafeArea().draggable("word") }
                Tab("Two", systemImage: "circle", value: 1) { Color.green }.springLoadingBehavior(off ? .disabled : .automatic)
            }.onChange(of: at) { say(at) }
        }
    }
    func testATabOpensUnlessTheAppSaysOtherwise() {
        for off in [false, true] {
            said = []
            show(UIHostingController(rootView: Tabs(off: off) { self.said.append("tab \($0)") }))
            rest(over: CGPoint(x: 245, y: 825))
            XCTAssertEqual(said, off ? [] : ["tab 1"])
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
        rest(over: CGPoint(x: 100, y: 170)); rest(over: CGPoint(x: 300, y: 235)); rest(over: CGPoint(x: 300, y: 235))
        XCTAssertEqual(said, ["button", "segment 1"])
    }
}
