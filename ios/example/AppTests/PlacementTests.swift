@_spi(Fingers) @_spi(Modules) import UIKit
import SwiftUI
import XCTest
@testable import App

/// Where a bar has what an app puts in it, and how small values of SwiftUI are written. The numbers are an iPhone 17's.
@MainActor final class PlacementTests: XCTestCase {
    private var window: UIWindow!
    override func setUp() async throws { window = .ofThePhone(); window.isHidden = false; window.makeKeyAndVisible() }
    override func tearDown() async throws { Menus.close(); window.isHidden = true; window = nil; Asked.isOn = false }
    private func show(_ v: some View) { window.rootViewController = UIHostingController(rootView: v); window.layoutIfNeeded() }
    private func things() -> [(depth: Int, kind: Kind, label: String, frame: CGRect, name: String, value: String)] { Asked.isOn = true; defer { Asked.isOn = false }; return Asked.tree() }
    private func left(_ s: String, _ k: Kind = .button) -> CGFloat? { things().first { $0.kind == k && $0.label == s }.map { ($0.frame.minX * 10).rounded() / 10 } }
    private func bar() -> CGFloat? { things().first { $0.kind == .navigationBar && $0.name.hasPrefix("_TtGC7SwiftUI32") }?.frame.height }
    private func stack<C: ToolbarContent>(title: String? = nil, @ToolbarContentBuilder _ c: () -> C) -> some View {
        let c = c(), rows = List(0..<9, id: \.self) { Text("Row \($0)") }.toolbar { c }
        return NavigationStack { if let title { rows.navigationTitle(title).navigationBarTitleDisplayMode(.inline) } else { rows } }
    }
    /// Without a title a screen keeps no room for a large one, unless something stands in the middle of its bar.
    func testAFirstScreenWithoutATitle() {
        show(stack { ToolbarItem(placement: .topBarTrailing) { Button("End") {} } })
        XCTAssertEqual(bar(), 54)
        show(stack { ToolbarItem(placement: .principal) { Text("Middle") } })
        XCTAssertEqual(bar(), 106)
    }
    func testWhatIsSecondIsInTheMenu() async {
        show(stack(title: "Title") {
            ToolbarItem(placement: .secondaryAction) { Button("First", systemImage: "star") {} }
            ToolbarItem(placement: .primaryAction) { Button("Add", systemImage: "plus") {} }
            ToolbarItemGroup(placement: .secondaryAction) { Button("Second") {}; Divider(); Menu("Third") { Button("Inner") {} } }
        })
        XCTAssertNil(left("First")); XCTAssertNil(left("Second"))
        XCTAssertEqual(left("Add"), 290.7); XCTAssertEqual(left("More"), 344)
        let more = Finger(CGPoint(x: 363, y: 84), in: window); more.down(); more.up()
        await until { Menus.isOpen }
        // No lines between them, and no name by a picture.
        let rows = things().filter { $0.kind == .button && $0.frame.width == 250 }
        XCTAssertEqual(rows.map(\.label), ["First", "Second", "Third"]); XCTAssertEqual(rows.map(\.name), ["", "", ""])
        XCTAssertEqual(rows.map { $0.frame.minY - rows[0].frame.minY }, [0, 42, 84])
    }
    func testWhatDestroysIsLast() {
        show(stack(title: "Title") { ToolbarItem(placement: .destructiveAction) { Button("Destroy", role: .destructive) {} }; ToolbarItem(placement: .primaryAction) { Button("Main") {} } })
        XCTAssertEqual(left("Main"), 239.3); XCTAssertEqual(left("Destroy"), 307)
    }
    /// A phone shows what an app hides until somebody wants it, but not in the menu; what is always there is in that as well. A title that has no room in the middle is at the start.
    func testItemsThatSomebodyMayPutElsewhere() async {
        show(stack(title: "Title") {
            ToolbarItem(id: "a", placement: .topBarTrailing) { Button("Shown", systemImage: "star") {} }
            ToolbarItem(id: "b", placement: .topBarTrailing) { Button("Hidden", systemImage: "heart") {} }.defaultCustomization(.hidden)
            ToolbarItem(id: "c", placement: .topBarTrailing) { Button("Always", systemImage: "bolt") {} }.defaultCustomization(.hidden, options: .alwaysAvailable)
            ToolbarItem(id: "d", placement: .secondaryAction) { Button("Second", systemImage: "moon") {} }
            ToolbarItem(id: "e", placement: .secondaryAction) { Button("Second hidden", systemImage: "cloud") {} }.defaultCustomization(.hidden)
        })
        XCTAssertEqual(left("Title", .staticText), 16)
        XCTAssertEqual(["Shown", "Hidden", "Always", "More"].map { left($0) }, [176.7, 235, 292, 344])
        let more = Finger(CGPoint(x: 363, y: 84), in: window); more.down(); more.up()
        await until { Menus.isOpen }
        XCTAssertEqual(things().filter { $0.kind == .button && $0.frame.width == 250 }.map(\.label), ["Always", "Second"])
    }
    private struct Tabs: View {
        let searches: Bool
        @State private var at = 0
        var body: some View {
            TabView(selection: $at) {
                Tab("One", systemImage: "star", value: 0) { Text("First") }
                Tab("Two", systemImage: "heart", value: 1, role: .prominent) { Text("Second") }
                Tab("Three", systemImage: "bolt", value: 2) { Text("Third") }
                if searches { Tab(value: 3, role: .search) { Text("Fourth") } }
            }
        }
    }
    /// It is a circle beside the others, and that to search in is one of those then.
    func testATabThatStandsOut() {
        func tabs() -> [CGRect] { things().filter { $0.kind == .button }.map { CGRect(x: $0.frame.minX.rounded(), y: $0.frame.minY, width: $0.frame.width.rounded(), height: $0.frame.height) } }
        show(Tabs(searches: false))
        XCTAssertEqual(tabs(), [CGRect(x: 25, y: 795, width: 94, height: 54), CGRect(x: 111, y: 795, width: 94, height: 54), CGRect(x: 319, y: 791, width: 62, height: 62)])
        let f = Finger(CGPoint(x: 350, y: 820), in: window); f.down(); f.up(); window.layoutIfNeeded()
        XCTAssertTrue(things().contains { $0.label == "Second" })
        show(Tabs(searches: true))
        XCTAssertEqual(tabs(), [CGRect(x: 25, y: 795, width: 101, height: 54), CGRect(x: 116, y: 795, width: 101, height: 54), CGRect(x: 206, y: 795, width: 101, height: 54), CGRect(x: 319, y: 791, width: 62, height: 62)])
    }
    func testAnItemInThePlaceOfTheTitle() {
        show(NavigationStack { Color.clear.navigationTitle("Title").navigationSubtitle("Subtitle").navigationBarTitleDisplayMode(.inline).toolbar { ToolbarItem(placement: .title) { HStack { Image(systemName: "heart"); Text("Small item") } } } })
        XCTAssertEqual(things().first { $0.label == "Small item" }?.frame.minY ?? 0, 66.7, accuracy: 0.34)
        XCTAssertEqual(things().first { $0.label == "Subtitle" }?.frame.minY ?? 0, 88.7, accuracy: 0.34)
    }
    // MARK: Values
    private func json(_ v: some Encodable) -> String { (try? JSONEncoder().encode([v])).map { String(decoding: $0, as: UTF8.self) } ?? "none" }
    private func again<T: Codable>(_ v: T) throws -> T { try JSONDecoder().decode([T].self, from: JSONEncoder().encode([v]))[0] }
    func testHowValuesAreWritten() throws {
        let c = Color.Resolved(red: 1, green: 0.5, blue: 0.25, opacity: 0.5)
        XCTAssertEqual(json(Angle(radians: 0.5)), "[0.5]"); XCTAssertEqual(json(UnitPoint(x: 0.25, y: 2)), "[[0.25,2]]"); XCTAssertEqual(json(c), "[[1,0.5,0.25,0.5]]")
        XCTAssertEqual(json(Text.DateStyle.timer), #"[{"storage":4}]"#)
        XCTAssertEqual(try again(Angle(radians: 0.5)), Angle(radians: 0.5)); XCTAssertEqual(try again(UnitPoint(x: 0.25, y: 2)), UnitPoint(x: 0.25, y: 2)); XCTAssertEqual(try again(Text.DateStyle.date), .date)
        XCTAssertEqual(try again(Color.ResolvedHDR(c, headroom: 2)).headroom, 2); XCTAssertEqual(try again(c).green, 0.5, accuracy: 1e-6)
    }
    func testWhatValuesSayOfThemselves() {
        XCTAssertEqual("\(DropOperation.Set([.copy, .move])) \(DropOperation.Set([]))", "DropOperation.Set(copy, move) DropOperation.Set(cancel)"); XCTAssertEqual(DropOperation.Set.cancel.rawValue, 0)
        XCTAssertEqual("\(DropProposal(operation: .copy))", "DropProposal:(operationWithinApplication: copy, operationOutsideApplication: nil)")
        XCTAssertEqual("\(Edge.Corner.Set.top) \(KeyPress.Phases.down) \(KeyPress.Phases.all)", "[.topLeading, .topTrailing] .down .all")
        let g = ScrollGeometry(contentOffset: CGPoint(x: 1, y: 2), contentSize: CGSize(width: 3, height: 4), contentInsets: EdgeInsets(top: 5, leading: 6, bottom: 7, trailing: 8), containerSize: CGSize(width: 9, height: 10))
        XCTAssertEqual("\(g)", "<ScrollGeometry: contentOffset (1.0, 2.0), contentSize (3.0, 4.0), contentInsets <top: 5.0, leading: 6.0, bottom: 7.0, trailing: 8.0>, containerSize (9.0, 10.0), visibleRect (1.0, 2.0, 9.0, 10.0)>")
        let m = Mirror(reflecting: Animation.linear(duration: 2)); XCTAssertNil(m.displayStyle); XCTAssertEqual(m.children.map { $0.label ?? "" }, ["base"])
    }

    // MARK: What an app's own subclass keeps

    private final class Lifts: UIGestureRecognizer {
        override init(target: Any?, action: Selector?) { super.init(target: target, action: action); delaysTouchesEnded = false }
    }
    /// One that says only what its first beginning does still begins without anything.
    func testARecognizerOfAnAppBeginsWithNothing() { XCTAssertFalse(Lifts().delaysTouchesEnded) }

    // MARK: What an animation says of itself

    func testWhatAnAnimationSaysOfItself() {
        XCTAssertEqual(Animation.default.description, "DefaultAnimation()")
        XCTAssertEqual(Animation.default.debugDescription, "AnyAnimator(SwiftUI.DefaultAnimation())")
        let line = "BezierAnimation(duration: 0.35, curve: (extension in SwiftUI):SwiftUI.UnitCurve.CubicSolver(ax: -2.0, bx: 3.0, cx: 0.0, ay: -2.0, by: 3.0, cy: 0.0))"
        XCTAssertEqual(Animation.linear.debugDescription, "AnyAnimator(SwiftUI.\(line))")
        XCTAssertEqual(Animation.linear.repeatForever(autoreverses: false).description, "InternalCustomAnimationModifiedContent<BezierAnimation, RepeatAnimation>(_base: SwiftUI.CustomAnimationModifiedContent<SwiftUI.BezierAnimation, SwiftUI.RepeatAnimation>(base: SwiftUI.\(line), modifier: SwiftUI.RepeatAnimation(repeatCount: nil, autoreverses: false)))")
    }

    // MARK: Marks of a slider

    /// Steps alone have no marks, and a button stops at what it is near to where there are some.
    func testASliderInHundredsSaysPercent() {
        let host = UIHostingController(rootView: Slider(value: .constant(25), in: 0...100, step: 25)), w = UIWindow.ofThePhone()
        w.rootViewController = host; w.makeKeyAndVisible(); w.layoutIfNeeded()
        Asked.isOn = true
        XCTAssertTrue(Asked.tree().contains { $0.kind == .slider && $0.value == "25%" })
    }
}
