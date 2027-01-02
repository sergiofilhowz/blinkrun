import SwiftUI
import XCTest

/// Two views that share a screen, and how much of it each has.
@MainActor final class ArrangedTests: XCTestCase {
    private var window: UIWindow!
    private var places: [String: CGRect] = [:], said: [String: String] = [:]
    override func setUp() async throws { window = .ofThePhone(); places = [:]; said = [:] }
    override func tearDown() async throws { window.isHidden = true }
    private struct Part: View {
        let name: String, tell: (String, CGRect, String) -> Void
        @Environment(\.splitArrangementAxis) private var axis
        @Environment(\.overlayArrangementZIndex) private var z
        var body: some View { Color.red.onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { tell(name, $0, "\(axis.map { "\($0)" } ?? "none") \(z)") } }
    }
    private func part(_ n: String) -> some View { Part(name: n) { self.places[$0] = $1; self.said[$0] = $2 } }
    private func shows(_ v: some View, _ w: CGFloat = 400, _ h: CGFloat = 800) async -> [CGRect?] {
        (places, said) = ([:], [:])
        window.rootViewController = UIHostingController(rootView: v.frame(width: w, height: h).position(x: w / 2, y: h / 2).ignoresSafeArea())
        window.makeKeyAndVisible()
        window.layoutIfNeeded()
        await arrives()
        return [places["a"], places["b"]]
    }
    func testTheyStandAlongTheLongerSide() async {
        let v = ArrangementView { part("a") } secondary: { part("b") }
        var r = await shows(v)
        XCTAssertEqual(r, [CGRect(x: 0, y: 0, width: 400, height: 400), CGRect(x: 0, y: 400, width: 400, height: 400)])
        XCTAssertEqual(said, ["a": "vertical 0", "b": "vertical 0"])
        r = await shows(v, 400, 300)
        XCTAssertEqual(r, [CGRect(x: 0, y: 0, width: 200, height: 300), CGRect(x: 200, y: 0, width: 200, height: 300)])
        XCTAssertEqual(said["b"], "horizontal 0")
        // Where they may not be split that way there is only the first.
        r = await shows(v.arrangementViewStyle(.split.axes(.horizontal)))
        XCTAssertEqual(r, [CGRect(x: 0, y: 0, width: 400, height: 800), nil])
    }
    func testEachMaySayHowMuchItWants() async {
        var r = await shows(ArrangementView { part("a").splitArrangementLayoutRatio(0.3) } secondary: { part("b") })
        XCTAssertEqual(r.map { $0?.height }, [240, 560])
        r = await shows(ArrangementView { part("a") } secondary: { part("b").splitArrangementLayoutSize(minHeight: 100, idealHeight: 50) })
        XCTAssertEqual(r.map { $0?.height }, [700, 100])
        r = await shows(ArrangementView { part("a").splitArrangementLayoutRatio(0.9) } secondary: { part("b").splitArrangementLayoutRatio(0.4).layoutPriority(1) })
        XCTAssertEqual(r.map { $0?.height }, [480, 320])
        r = await shows(ArrangementView { part("a").frame(height: 90).splitArrangementFixedLayoutSize() } secondary: { part("b") })
        XCTAssertEqual(r.map { $0?.height }, [90, 710])
    }
    private struct Dimmed: ArrangementViewStyle { func makeBody(configuration: Configuration) -> some View { ArrangementView(configuration).opacity(0.5) } }
    func testTheFirstLiesOverTheSecond() async {
        let all = CGRect(x: 0, y: 0, width: 400, height: 800)
        let r = await shows(ArrangementView { part("a") } secondary: { part("b") }.arrangementViewStyle(Dimmed()).arrangementViewStyle(.overlay))
        XCTAssertEqual(r, [all, all])
        XCTAssertEqual(said, ["a": "none 1", "b": "none 0"])
    }
    func testThisPhoneHasNoHinge() async {
        var all: [String] = []
        _ = await shows(Color.red.onHingeChange { was, now in all.append("\(was.hinge == nil) \(now.hinge == nil)") }.onHingeChange(isEnabled: false) { _, _ in all.append("off") })
        XCTAssertEqual(all, ["true true"])
    }
}
