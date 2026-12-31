import SwiftUI
import XCTest

/// What is closed goes: a tree, its views and what they keep.
@MainActor final class GoneTests: XCTestCase {
    private final class Kept {}
    private func gone<V: View>(_ name: String, window: Bool, read: Bool = false, _ make: (Kept) -> V) {
        weak var kept: Kept?, view: UIView?, controller: UIViewController?, seen: UIWindow?
        autoreleasepool {
            let k = Kept(), c = UIHostingController(rootView: make(k))
            (kept, controller, view) = (k, c, c.view)
            if window {
                let w = UIApplication.shared.connectedScenes.lazy.compactMap { $0 as? UIWindowScene }.first.map { UIWindow(windowScene: $0) } ?? UIWindow()
                w.frame = CGRect(x: 0, y: 0, width: 400, height: 800)
                seen = w
                w.rootViewController = c
                w.isHidden = false
                w.layoutIfNeeded()
                RunLoop.main.run(until: Date() + 0.02)
                @MainActor func all(_ o: NSObject) -> Int { (o.accessibilityElements as? [NSObject] ?? (o as? UIView)?.subviews ?? []).reduce(1) { $0 + all($1) } }
                if read { XCTAssertGreaterThan(all(w), 2) }
            } else { c.view.layoutIfNeeded() }
        }
        RunLoop.main.run(until: Date() + 0.02)
        XCTAssertNil(seen, name + ": the window"); XCTAssertNil(controller, name + ": the controller"); XCTAssertNil(view, name + ": the view"); XCTAssertNil(kept, name + ": what the view kept")
    }
    private struct Holds: View { let k: AnyObject; @State private var n = 0; var body: some View { Text("\(n)").onAppear { n = 1 } } }
    private struct Keeps: View { @State var k: AnyObject; var body: some View { Text("a").onDisappear { _ = k } } }
    func testAlone() { gone("alone", window: false) { Holds(k: $0) } }
    func testInAWindow() { gone("in a window", window: true) { Holds(k: $0) } }
    func testAState() { gone("a state", window: true) { Keeps(k: $0) } }
    func testAButton() { gone("a button", window: true) { k in Button("Buy") { _ = k } } }
    func testAGeometry() { gone("a geometry", window: true) { k in GeometryReader { g in Text("\(g.size.width)").onAppear { _ = k } } } }
    func testAScroll() { gone("a scroll view", window: true) { k in ScrollView { LazyVStack { ForEach(0..<30, id: \.self) { i in Text("\(i)").onAppear { _ = k } } } } } }
    func testAField() { gone("a field", window: true) { k in TextField("a", text: Binding(get: { _ = k; return "" }, set: { _ in })) } }
    func testATask() { gone("a task", window: true) { k in Text("a").task { _ = k; try? await Task.sleep(for: .seconds(60)) } } }
    private struct Field: UIViewRepresentable {
        let k: AnyObject
        final class Coordinator: NSObject, UITextViewDelegate { let of: Field; init(_ f: Field) { of = f } }
        func makeCoordinator() -> Coordinator { Coordinator(self) }
        func makeUIView(context: Context) -> UITextView { let v = UITextView(); v.delegate = context.coordinator; return v }
        func updateUIView(_ v: UITextView, context: Context) {}
    }
    private struct Focused: View { let k: AnyObject; @FocusState private var on: Bool; @State private var t = ""; var body: some View { TextField("a", text: $t).focused($on).onAppear { on = true }.onChange(of: on) { _ = k } } }
    private struct Sheets: View { let k: AnyObject; @State private var on = false; var body: some View { Text("a").onAppear { on = true }.sheet(isPresented: $on) { Text("b").onAppear { _ = k } } } }
    private struct Menus: View { let k: AnyObject; var body: some View { Menu("a") { Button("b") { _ = k } }.contextMenu { Button("c") { _ = k } } } }
    private struct Follows: View { let k: AnyObject; @State private var s = CGSize.zero; @State private var at: Int?; @Namespace private var n
        var body: some View { ScrollView { LazyVStack { ForEach(0..<9, id: \.self) { Text("\($0)").matchedGeometryEffect(id: $0, in: n) } }.scrollTargetLayout() }.scrollPosition(id: $at).onGeometryChange(for: CGSize.self, of: \.size) { s = $0; _ = k } } }
    private struct Reads: View { let k: AnyObject; var body: some View { ScrollViewReader { r in ScrollView { Text("a").id(1) }.onAppear { r.scrollTo(1); _ = k } } } }
    private struct Touches: View { let k: AnyObject; @GestureState private var d = false; var body: some View { Color.red.gesture(DragGesture().updating($d) { _, d, _ in d = true }.onEnded { _ in _ = k }).onLongPressGesture { _ = k } } }
    func testAFieldOfUIKit() { gone("a field of UIKit", window: true) { Field(k: $0) } }
    func testAFocus() { gone("a focus", window: true) { Focused(k: $0) } }
    func testASheet() { gone("a sheet", window: true) { Sheets(k: $0) } }
    func testAMenu() { gone("a menu", window: true) { Menus(k: $0) } }
    func testAPlace() { gone("a place", window: true) { Follows(k: $0) } }
    func testAReader() { gone("a reader", window: true) { Reads(k: $0) } }
    func testAGesture() { gone("a gesture", window: true) { Touches(k: $0) } }
    func testWhatWasRead() { gone("what was read", window: true, read: true) { k in VStack { Button("a") { _ = k }; Text("b") } } }
    func testAnAnimation() { gone("an animation", window: true) { k in Text("a").onAppear { withAnimation { _ = k } } } }
}
