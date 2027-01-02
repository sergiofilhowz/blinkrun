import XCTest
import SwiftUI

/// What the same thing may be given as: a place of several, a size from a range, a track that goes one of two ways.
@MainActor final class SignatureTests: XCTestCase {
    private final class Seen { var points: [CGPoint] = [], corner: CGPoint??, sizes: [ControlSize] = [], widths: [CGFloat] = [] }
    private func show(_ v: some View) -> UIWindow {
        let w = UIWindow.ofThePhone()
        w.rootViewController = UIHostingController(rootView: v)
        w.makeKeyAndVisible()
        w.layoutIfNeeded()
        return w
    }
    private enum Home: Hashable { case one, two }

    private struct Corners: PreferenceKey { static var defaultValue: Anchor<[CGPoint]>? { nil }; static func reduce(value: inout Anchor<[CGPoint]>?, nextValue: () -> Anchor<[CGPoint]>?) { value = value ?? nextValue() } }
    private struct Perhaps: PreferenceKey { static var defaultValue: Anchor<CGPoint?>? { nil }; static func reduce(value: inout Anchor<CGPoint?>?, nextValue: () -> Anchor<CGPoint?>?) { value = value ?? nextValue() } }
    func testAnAnchorIsOfSeveralPlaces() {
        let seen = Seen()
        let w = show(Color.red.frame(width: 100, height: 40)
            .anchorPreference(key: Corners.self, value: .init([.topLeading, .center, .point(CGPoint(x: 3, y: 4))])) { $0 }
            .anchorPreference(key: Perhaps.self, value: .init(Anchor<CGPoint>.Source?.none)) { $0 }
            .padding(10)
            .overlayPreferenceValue(Corners.self) { a in GeometryReader { g in let _ = seen.points = a.map { g[$0] } ?? []; Color.clear } }
            .overlayPreferenceValue(Perhaps.self) { a in GeometryReader { g in let _ = seen.corner = a.map { g[$0] }; Color.clear } })
        XCTAssertEqual(seen.points, [CGPoint(x: 10, y: 10), CGPoint(x: 60, y: 30), CGPoint(x: 13, y: 14)])
        XCTAssertEqual(seen.corner, .some(.none))
        w.isHidden = true
    }

    func testASizeIsOfARange() {
        let seen = Seen()
        struct Says: View { @Environment(\.controlSize) var size; let seen: Seen; var body: some View { let _ = seen.sizes.append(size); Text("a") } }
        let w = show(VStack {
            Says(seen: seen).controlSize(.small ... .regular).controlSize(.large)
            Says(seen: seen).controlSize(ControlSize.large...).controlSize(.mini)
            Says(seen: seen).controlSize(...ControlSize.large)
        })
        XCTAssertEqual(seen.sizes, [.regular, .large, .regular])
        w.isHidden = true
    }

    func testATrackGoesOneOfTwoWays() {
        func line(_ far: Bool) -> KeyframeTimeline<CGPoint> {
            KeyframeTimeline(initialValue: CGPoint.zero) {
                KeyframeTrack(\.x) { if far { LinearKeyframe(100, duration: 1) } else { LinearKeyframe(10, duration: 2) } }
                KeyframeTrack(\.y) { for i in 1...3 { LinearKeyframe(CGFloat(i) * 10, duration: 1) } }
            }
        }
        XCTAssertEqual(line(true).value(time: 0.5), CGPoint(x: 50, y: 5))
        XCTAssertEqual(line(false).value(time: 1), CGPoint(x: 5, y: 10))
        XCTAssertEqual(line(false).duration, 3)
        let none = KeyframeTimeline(initialValue: 4.0) { if Bool(true) { LinearKeyframe(5.0, duration: 1); MoveKeyframe(7.0) } else { MoveKeyframe(1.0) } }
        XCTAssertEqual(none.value(time: 1.1), 7)
    }

    func testALayoutAsksOfSomeOfWhatIsInIt() {
        struct Every: Layout {
            let seen: Seen
            func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize { let some = subviews[[2, 0]]; seen.widths = some.map { $0.sizeThatFits(.unspecified).width }; return .zero }
            func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {}
        }
        let seen = Seen()
        let w = show(Every(seen: seen) { Color.red.frame(width: 10, height: 1); Color.red.frame(width: 20, height: 1); Color.red.frame(width: 30, height: 1) })
        XCTAssertEqual(seen.widths, [30, 10])
        w.isHidden = true
    }

    private struct Brand: ShapeStyle, Hashable { let name: String; func resolve(in e: EnvironmentValues) -> Color.Resolved { Color.Resolved(red: e.colorScheme == .dark ? 1 : 0, green: 0, blue: 1) } }
    func testAColourIsOfAStyle() {
        let c = Color(Brand(name: "a"))
        var e = EnvironmentValues()
        XCTAssertEqual(c.resolve(in: e), Color.Resolved(red: 0, green: 0, blue: 1))
        e.colorScheme = .dark
        XCTAssertEqual(c.resolve(in: e), Color.Resolved(red: 1, green: 0, blue: 1))
        XCTAssertEqual(c, Color(Brand(name: "a")))
        XCTAssertNotEqual(c, Color(Brand(name: "b")))
    }

    private struct Tabs: View {
        @State var at: Home? = .two
        var body: some View {
            TabView(selection: $at) {
                Tab("One", systemImage: "star", value: .one) { Text("First") }.badge(Optional("5"))
                Tab("Two", systemImage: "bolt", value: Home.two) { Text("Second") }.badge(nil as String?)
            }
        }
    }
    func testAChoiceOfTabsMayBeNone() async {
        let w = show(Tabs())
        await until { w.says("Second") }
        XCTAssertTrue(w.says("Second"))
        XCTAssertFalse(w.says("First"))
        w.isHidden = true
    }

    @objcMembers private final class Person: NSObject, Identifiable { let name: String, born: Date?; init(_ n: String, _ d: Date?) { (name, born) = (n, d) } }
    private struct People: View {
        @State var order = [SortDescriptor(\Person.name)]
        @AppStorage("SignatureTests.columns") var columns: TableColumnCustomization<Person>
        var body: some View {
            Table([Person("Ada", nil), Person("Bea", .now)].sorted(using: order), sortOrder: $order, columnCustomization: $columns) {
                TableColumn("Name", value: \.name).customizationID("name")
                TableColumn("Born", value: \.born) { Text($0.born == nil ? "Never" : "Once") }.customizationID("born")
            }
        }
    }
    func testATableGoesByDescriptorsAndKeepsItsColumns() {
        let w = show(People())
        XCTAssertTrue(w.says("Ada"))
        w.isHidden = true
        var c = TableColumnCustomization<Person>()
        c[visibility: "born"] = .hidden
        let kept = AppStorage<TableColumnCustomization<Person>>("SignatureTests.columns")
        XCTAssertEqual(kept.wrappedValue[visibility: "born"], .automatic)
        kept.wrappedValue = c
        XCTAssertEqual(AppStorage<TableColumnCustomization<Person>>("SignatureTests.columns").wrappedValue[visibility: "born"], .hidden)
        UserDefaults.standard.removeObject(forKey: "SignatureTests.columns")
    }

    func testAColourIsPickedForCoreGraphics() {
        var at = CGColor(red: 1, green: 0, blue: 0, alpha: 1)
        let picker = ColorPicker("Ink", selection: Binding(get: { at }, set: { at = $0 }))
        let w = show(picker)
        XCTAssertTrue(w.says("Ink"))
        w.isHidden = true
    }
}
private extension UIWindow {
    /// Whether some of its text is this.
    func says(_ s: String) -> Bool {
        func look(_ e: Any) -> Bool { let o = e as? NSObject; if o?.accessibilityLabel == s { return true }; if let v = e as? UIView, v.subviews.contains(where: look) { return true }; return (o?.accessibilityElements ?? []).contains { look($0) } }
        return look(self)
    }
}
