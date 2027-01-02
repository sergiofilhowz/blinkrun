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
    /// On a phone that stands, whatever their shape; one that lies has only the first.
    func testTheSecondIsUnderTheFirst() async {
        let v = ArrangementView { part("a") } secondary: { part("b") }
        var r = await shows(v)
        XCTAssertEqual(r, [CGRect(x: 0, y: 0, width: 400, height: 400), CGRect(x: 0, y: 400, width: 400, height: 400)])
        XCTAssertEqual(said, ["a": "none 0", "b": "none 0"])
        r = await shows(v, 400, 300)
        XCTAssertEqual(r, [CGRect(x: 0, y: 0, width: 400, height: 150), CGRect(x: 0, y: 150, width: 400, height: 150)])
        r = await shows(v.environment(\.verticalSizeClass, .compact), 400, 300)
        XCTAssertEqual(r, [CGRect(x: 0, y: 0, width: 400, height: 300), nil])
        XCTAssertEqual(said["a"], "horizontal 0")
        r = await shows(v.environment(\.horizontalSizeClass, .regular), 400, 300)
        XCTAssertEqual(r, [CGRect(x: 0, y: 0, width: 200, height: 300), CGRect(x: 200, y: 0, width: 200, height: 300)])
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
        XCTAssertEqual(said, ["a": "none 0", "b": "none 0"])
    }
    func testThisPhoneHasNoHinge() async {
        var all: [String] = []
        _ = await shows(Color.red.onHingeChange { was, now in all.append("\(was.hinge == nil) \(now.hinge == nil)") }.onHingeChange(isEnabled: false) { _, _ in all.append("off") })
        XCTAssertEqual(all, [])
    }
    /// A view keeps the room at its sides that the system's own do.
    func testTheMarginsOfTheContainer() {
        var at: [String: CGRect] = [:], read = EdgeInsets()
        func named(_ n: String, _ v: some View) -> some View { v.onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { at[n] = $0 } }
        for (wide, by) in [(402.0, 16.0), (440, 20)] {
            let w = UIWindow(frame: CGRect(x: 0, y: 0, width: wide, height: 800))
            w.rootViewController = UIHostingController(rootView: ZStack {
                GeometryReader { p in Color.clear.onAppear { read = p.contentMargins(for: .container, edges: [.top, .leading]) } }
                named("all", Color.red).contentMargins(for: .container, edges: .horizontal)
                named("one", Color.blue.frame(width: 50, height: 50)).contentMargins(for: .container, alignment: .bottomTrailing)
                named("none", Color.green).contentMargins(for: .container, edges: .trailing)
            }.ignoresSafeArea())
            w.makeKeyAndVisible()
            w.layoutIfNeeded()
            XCTAssertEqual(read, EdgeInsets(top: 0, leading: by, bottom: 0, trailing: 0))
            XCTAssertEqual(at["all"], CGRect(x: by, y: 0, width: wide - 2 * by, height: 800))
            XCTAssertEqual(at["one"], CGRect(x: wide - by - 50, y: 750, width: 50, height: 50))
            XCTAssertEqual(at["none"], CGRect(x: 0, y: 0, width: wide - by, height: 800))
            w.isHidden = true
        }
    }
}
