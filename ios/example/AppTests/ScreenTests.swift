@testable import App
import SwiftUI
import UIKit
import XCTest

/// Whole screens: a view in a window, what it keeps, where its parts are.
@MainActor final class ScreenTests: XCTestCase {
    private var window: UIWindow?
    override func tearDown() { window?.isHidden = true; window = nil; super.tearDown() }

    @discardableResult private func show(_ view: some View) -> UIView {
        let w = UIWindow(frame: CGRect(x: 0, y: 0, width: 400, height: 800)), c = UIHostingController(rootView: view)
        w.rootViewController = c
        w.isHidden = false
        window = w
        c.view.layoutIfNeeded()
        return c.view
    }
    private func settle() { window?.rootViewController?.view.layoutIfNeeded() }
    /// Marks its place in the window.
    private struct Mark: UIViewRepresentable {
        let name: String
        final class View: UIView {}
        func makeUIView(context: Context) -> View { let v = View(); v.accessibilityIdentifier = name; return v }
        func updateUIView(_ v: View, context: Context) {}
    }
    private func place(_ name: String) -> CGRect? {
        func find(_ v: UIView) -> UIView? { if v is Mark.View, v.accessibilityIdentifier == name { return v }; for s in v.subviews { if let f = find(s) { return f } }; return nil }
        return window.flatMap { w in find(w).map { $0.convert($0.bounds, to: nil) } }
    }

    func testAFrameAndItsAlignment() {
        show(Mark(name: "a").frame(width: 100, height: 50).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading).padding(10))
        XCTAssertEqual(place("a"), CGRect(x: 10, y: 10, width: 100, height: 50))
    }
    func testAStackSharesWhatIsLeft() {
        show(HStack(spacing: 10) { Mark(name: "a").frame(width: 50); Mark(name: "b"); Mark(name: "c") }.frame(width: 300, height: 40))
        XCTAssertEqual(place("a"), CGRect(x: 50, y: 380, width: 50, height: 40))
        XCTAssertEqual(place("b"), CGRect(x: 110, y: 380, width: 115, height: 40))
        XCTAssertEqual(place("c"), CGRect(x: 235, y: 380, width: 115, height: 40))
    }
    func testASpacerPushes() {
        show(VStack(spacing: 0) { Mark(name: "a").frame(width: 20, height: 20); Spacer(); Mark(name: "b").frame(height: 30) })
        XCTAssertEqual(place("a"), CGRect(x: 190, y: 0, width: 20, height: 20))
        XCTAssertEqual(place("b"), CGRect(x: 0, y: 770, width: 400, height: 30))
    }
    func testAnOverlayAndABackground() {
        show(Color.clear.frame(width: 100, height: 100).overlay(alignment: .bottomTrailing) { Mark(name: "a").frame(width: 10, height: 10) }.background { Mark(name: "b").padding(-5) })
        XCTAssertEqual(place("a"), CGRect(x: 240, y: 440, width: 10, height: 10))
        XCTAssertEqual(place("b"), CGRect(x: 145, y: 345, width: 110, height: 110))
    }

    private struct Counting: View {
        @State private var count = 0
        let told: (Int) -> Void, given: (@escaping () -> Void) -> Void
        var body: some View { given { count += 1 }; return Mark(name: "a").frame(width: CGFloat(10 + count), height: 10).onChange(of: count) { told(count) } }
    }
    func testStateIsKeptAndAsksAgain() {
        var tap: (() -> Void)?, seen: [Int] = []
        show(Counting(told: { seen.append($0) }, given: { tap = $0 }))
        XCTAssertEqual(place("a")?.width, 10)
        tap?(); tap?()
        settle()
        XCTAssertEqual(place("a")?.width, 12)
        XCTAssertEqual(seen, [2])
    }
    @Observable final class Model { var on = false; var names = ["x", "y"] }
    private struct Watching: View { let model: Model; var body: some View { VStack(spacing: 0) { if model.on { Mark(name: "on").frame(height: 10) }; ForEach(model.names, id: \.self) { Mark(name: $0).frame(height: 20) } } } }
    func testAModelIsWatched() {
        let m = Model()
        show(Watching(model: m))
        XCTAssertNil(place("on"))
        XCTAssertEqual(place("y")?.minY, 400)
        let was = window.flatMap { $0.rootViewController?.view.subviews.first { $0.accessibilityIdentifier == "y" } }
        m.on = true; m.names = ["y", "z"]
        settle()
        XCTAssertEqual(place("on")?.minY, 375)
        XCTAssertEqual(place("y")?.minY, 385)
        XCTAssertNil(place("x"))
        XCTAssertNotNil(was)
    }
    func testAppearingAndLeaving() {
        var log: [String] = []
        final class Switch: ObservableObject { @Published var on = true }
        struct Screen: View { @ObservedObject var s: Switch; let log: (String) -> Void; var body: some View { VStack { if s.on { Color.red.onAppear { log("in") }.onDisappear { log("out") } } else { Color.blue } } } }
        let s = Switch()
        show(Screen(s: s) { log.append($0) })
        XCTAssertEqual(log, ["in"])
        s.on = false
        settle()
        XCTAssertEqual(log, ["in", "out"])
    }
    func testAGeometryReaderAndAPreference() {
        struct Tall: PreferenceKey { static let defaultValue: CGFloat = 0; static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) { value = max(value, nextValue()) } }
        var seen: CGFloat = 0
        show(GeometryReader { g in Mark(name: "a").frame(width: g.size.width / 2, height: 40).preference(key: Tall.self, value: g.size.height) }.frame(height: 200).onPreferenceChange(Tall.self) { seen = $0 })
        XCTAssertEqual(place("a"), CGRect(x: 0, y: 300, width: 200, height: 40))
        XCTAssertEqual(seen, 200)
    }
    func testAScrollViewShowsARow() throws {
        var proxy: ScrollViewProxy?
        show(ScrollViewReader { p in ScrollView { LazyVStack(spacing: 0) { ForEach(0..<100, id: \.self) { Mark(name: "\($0)").frame(height: 50) } } }.onAppear { proxy = p } })
        let scroll = try XCTUnwrap(first(UIScrollView.self))
        XCTAssertEqual(scroll.contentSize.height, 5000)
        proxy?.scrollTo(50, anchor: .top)
        settle()
        XCTAssertEqual(scroll.contentOffset.y, 2500)
        XCTAssertEqual(place("50")?.minY, 0)
    }
    func testAFieldTellsItsBinding() throws {
        final class Box { var text = "one" }
        struct Screen: View { let box: Box; @State private var text = ""; var body: some View { TextField("Name", text: Binding(get: { text }, set: { text = $0; box.text = $0 })) } }
        let box = Box()
        show(Screen(box: box))
        let field = try XCTUnwrap(first(UITextField.self))
        XCTAssertEqual(field.placeholder, "Name")
        XCTAssertTrue(field.becomeFirstResponder())
        field.insertText("two")
        settle()
        XCTAssertEqual(box.text, "two")
        XCTAssertEqual(field.text, "two")
    }
    func testAnEnvironmentAndAStyle() {
        struct Asks: View { @Environment(\.isEnabled) var on; var body: some View { Mark(name: on ? "on" : "off").frame(width: 10, height: 10) } }
        struct Wide: ButtonStyle { func makeBody(configuration c: Configuration) -> some View { c.label.padding(20).background { Mark(name: "around") } } }
        show(Button(action: {}) { Asks() }.buttonStyle(Wide()).disabled(true))
        XCTAssertNotNil(place("off"))
        XCTAssertEqual(place("around")?.size, CGSize(width: 50, height: 50))
    }
    private func first<V: UIView>(_ kind: V.Type) -> V? { func find(_ v: UIView) -> V? { if let f = v as? V { return f }; for s in v.subviews { if let f = find(s) { return f } }; return nil }; return window.flatMap(find) }
}
