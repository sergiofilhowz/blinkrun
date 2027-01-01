@_spi(Modules) import QuartzCore
import SwiftUI
@_spi(Fingers) @_spi(Modules) import UIKit
import XCTest

/// What the system draws by itself, once it has come to rest. The colours are those that an iPhone 17 has at the same places.
@MainActor final class LookTests: XCTestCase {
    private var window: UIWindow!
    override func tearDown() async throws { Frame.stands = nil; UIScreen.main.style = .light; window?.endEditing(true); window?.isHidden = true }
    private func show(_ v: some View, dark: Bool) {
        UIScreen.main.style = dark ? .dark : .light
        window = .ofThePhone()
        window.backgroundColor = .systemBackground
        window.rootViewController = UIHostingController(rootView: v)
        window.makeKeyAndVisible()
        window.layoutIfNeeded()
        // So many turns, however long a busy machine takes for one: a sheet comes in one of the first.
        for _ in 0..<5 { RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.01)) }
    }
    /// The whole screen as it is a second from now.
    private func screen() -> Pixels {
        Frame.stands = CACurrentMediaTime() + 1
        defer { Frame.stands = nil }
        return Pixels(window.screen.picture())
    }
    private func check(_ p: Pixels, _ x: CGFloat, _ y: CGFloat, _ c: [Int], _ what: String, line: UInt = #line) {
        let now = p.at(x, y).prefix(3).map(Int.init)
        XCTAssertTrue(zip(now, c).allSatisfy { abs($0 - $1) <= 1 }, "\(what) is \(now) and not \(c)", line: line)
    }

    func testSwitches() {
        for dark in [false, true] {
            show(VStack(spacing: 20) { Toggle("", isOn: .constant(true)); Toggle("", isOn: .constant(false)); Toggle("", isOn: .constant(true)).tint(.orange) }.labelsHidden().frame(width: 100, height: 200), dark: dark)
            let p = screen(), x: CGFloat = 201, y: CGFloat = 62 + (874 - 62 - 34) / 2
            check(p, x - 22, y - 48, dark ? [48, 209, 88] : [52, 199, 89], "on")
            check(p, x + 22, y, dark ? [70, 70, 73] : [197, 197, 199], "off")
            check(p, x - 22, y + 48, dark ? [255, 146, 48] : [255, 141, 40], "tinted")
            check(p, x + 12, y - 48, [255, 255, 255], "the knob")
        }
    }
    /// A view that says itself how it is on its way is asked before a picture of a later moment, and not only by its own clock.
    func testAPictureIsOfItsMoment() {
        struct Held: CustomAnimation { func animate<V: VectorArithmetic>(value: V, time: TimeInterval, context: inout AnimationContext<V>) -> V? { var v = value; v.scale(by: 0.5); return v } }
        struct Bar: View, Animatable {
            var n: Double
            var animatableData: Double { get { n } set { n = newValue } }
            var body: some View { HStack(spacing: 0) { Color.red.frame(width: n); Color.blue } }
        }
        final class Model: ObservableObject { @Published var on = false }
        struct Screen: View { @ObservedObject var m: Model; var body: some View { Bar(n: m.on ? 400 : 0).ignoresSafeArea() } }
        let m = Model()
        show(Screen(m: m), dark: false)
        withAnimation(Animation(Held())) { m.on = true }
        window.layoutIfNeeded()
        let p = screen()
        check(p, 190, 400, [255, 56, 60], "half of the way")
        check(p, 210, 400, [0, 136, 255], "the rest")
    }
    func testAListOfCards() {
        for dark in [false, true] {
            show(List(0..<3) { Text("Row \($0)") }, dark: dark)
            let p = screen()
            check(p, 5, 300, dark ? [0, 0, 0] : [242, 242, 247], "the ground")
            check(p, 200, 125, dark ? [28, 28, 30] : [255, 255, 255], "a card")
        }
    }
    func testASheetDarkensWhatIsBelow() {
        for dark in [false, true] {
            show(Color(uiColor: .systemBackground).sheet(isPresented: .constant(true)) { Color.clear.presentationDetents([.medium]) }, dark: dark)
            let p = screen()
            check(p, 200, 200, dark ? [0, 0, 0] : [204, 204, 204], "below")
            check(p, 200, 650, dark ? [32, 32, 32] : [231, 230, 231], "the sheet")
            // It doesn't touch the sides, where its shadow is.
            check(p, 3, 650, dark ? [0, 0, 0] : [195, 195, 195], "beside it")
        }
    }
    func testTheKeys() throws {
        for dark in [false, true] {
            show(TextField("Write", text: .constant("")).padding(), dark: dark)
            func field(_ v: UIView) -> UITextField? { v as? UITextField ?? v.subviews.lazy.compactMap { field($0) }.first }
            XCTAssertTrue(try XCTUnwrap(field(window)).becomeFirstResponder())
            RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.05))
            let p = screen()
            check(p, 200, 590, dark ? [32, 32, 32] : [226, 227, 232], "what the keys lie on")
            check(p, 200, 782, dark ? [68, 68, 68] : [255, 255, 255], "the space")
            check(p, 200, 500, dark ? [0, 0, 0] : [255, 255, 255], "above them")
        }
    }
    func testAnAlertDarkensWhatIsBelow() {
        show(Color.white.alert("Sure?", isPresented: .constant(true)) { Button("Yes") {} }, dark: false)
        let p = screen()
        check(p, 200, 200, [204, 204, 204], "below")
        XCTAssertGreaterThan(p.at(70, 440)[0], 225)
    }
}
