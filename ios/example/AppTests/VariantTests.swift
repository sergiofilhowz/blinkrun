@_spi(Fingers) @_spi(Modules) import UIKit
@_spi(Modules) import SwiftUI
import XCTest

/// The other ways to make controls and lists, to ask something, and what a view can ask about how things scroll.
@MainActor final class VariantTests: XCTestCase {
    private var window: UIWindow!
    override func setUp() async throws { window = .ofThePhone(); window.isHidden = false }
    override func tearDown() async throws { window.isHidden = true; window = nil }
    private func show(_ v: some View) { window.rootViewController = UIHostingController(rootView: v); window.layoutIfNeeded() }
    private func tap(_ x: CGFloat, _ y: CGFloat) { let f = Finger(CGPoint(x: x, y: y), in: window); f.down(); f.up() }
    private func scroll(in v: UIView) -> UIScrollView? { v as? UIScrollView ?? v.subviews.lazy.compactMap { self.scroll(in: $0) }.first }
    private func said(_ v: UIView) -> [String] {
        var all: [String] = []
        func look(_ one: Any) {
            guard let o = one as? NSObject else { return }
            if o.isAccessibilityElement { all.append([o.accessibilityLabel, o.accessibilityValue].compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: "=")); return }
            if let inner = o.accessibilityElements { inner.forEach(look) } else { (o as? UIView)?.subviews.forEach(look) }
        }
        look(v)
        return all
    }

    // MARK: Asking

    private struct Bad: LocalizedError { let text: String; var errorDescription: String? { text } }
    private final class Kept { var item: String?, error: Bad?, heard: [String] = [] }
    private struct Asks: View {
        let kept: Kept, sheet: Bool, byError: Bool
        @State private var item: String? = "one"
        @State private var error: Bad? = Bad(text: "It broke")
        var body: some View {
            Group {
                if byError { Color.white.alert(error: $error) { e in Button("Again") { kept.heard.append(e.text) } } message: { Text("of \($0.text)") } }
                else if sheet { Color.white.confirmationDialog("Which", item: $item, titleVisibility: .visible) { i in Button("Take \(i)") { kept.heard.append(i) } } message: { Text("It is \($0)") } }
                else { Color.white.alert("Which", item: $item) { i in Button("Take \(i)") { kept.heard.append(i) } } }
            }
            .onChange(of: item, initial: true) { kept.item = item }
            .onChange(of: error?.text, initial: true) { kept.error = error }
        }
    }
    func testWhatIsThereIsAskedAbout() async throws {
        for (sheet, byError, title, button) in [(false, false, "Which", "Take one"), (true, false, "Which", "Take one"), (false, true, "It broke", "Again")] {
            let kept = Kept()
            show(Asks(kept: kept, sheet: sheet, byError: byError))
            await until { window.rootViewController?.presentedViewController != nil }
            let c = try XCTUnwrap(window.rootViewController?.presentedViewController as? UIAlertController)
            XCTAssertEqual(c.title, title)
            XCTAssertEqual(c.message, sheet ? "It is one" : byError ? "of It broke" : nil)
            let b = try XCTUnwrap(c.actions.first { $0.title == button })
            XCTAssertNotNil(byError ? kept.error?.text : kept.item)
            c.view.layoutIfNeeded()
            await arrives()
            let at = try XCTUnwrap(find(b.title!, in: window))
            tap(at.x, at.y)
            await until { window.rootViewController?.presentedViewController == nil && (byError ? kept.error == nil : kept.item == nil) }
            XCTAssertNil(byError ? kept.error?.text : kept.item)
            XCTAssertEqual(kept.heard, [byError ? "It broke" : "one"])
        }
    }
    private func find(_ name: String, in v: UIView) -> CGPoint? {
        func look(_ one: Any) -> CGPoint? {
            guard let o = one as? NSObject else { return nil }
            if o.isAccessibilityElement, o.accessibilityLabel == name { let r = o.accessibilityFrame; return CGPoint(x: r.midX, y: r.midY) }
            return o.accessibilityElements.flatMap { $0.lazy.compactMap(look).first } ?? (o as? UIView)?.subviews.reversed().lazy.compactMap(look).first
        }
        return look(v)
    }

    // MARK: Pickers

    private struct Two { var one: Binding<Int>, name: String }
    private final class Numbers { var a = 1, b = 1 }
    func testAPickerOfSeveral() throws {
        let n = Numbers(), a = Binding(get: { n.a }, set: { n.a = $0 }), b = Binding(get: { n.b }, set: { n.b = $0 })
        let all = [Two(one: a, name: "a"), Two(one: b, name: "b")]
        func made() -> some View { List { Picker("Size", sources: all, selection: \.one) { Text("Small").tag(1); Text("Large").tag(2) }.pickerStyle(.inline) } }
        show(made())
        XCTAssertEqual(said(window).filter { !$0.isEmpty }, ["Size", "Small", "Large"])
        let large = try XCTUnwrap(find("Large", in: window))
        tap(large.x, large.y)
        XCTAssertEqual([n.a, n.b], [2, 2])
    }
    private struct Opens: View {
        let n: Numbers
        @State private var size = 1
        var body: some View {
            NavigationStack {
                List {
                    Picker("Size", selection: $size) { Text("Small").tag(1); Text("Large").tag(2); Text("Huge").tag(3) }.pickerStyle(.navigationLink)
                    Picker(selection: $size) { Text("Small").tag(1) } label: { Text("Own") } currentValueLabel: { Text("number \(size)") }.pickerStyle(.navigationLink)
                }
            }
            .onChange(of: size) { n.a = size }
        }
    }
    func testAPickerWithAScreen() async throws {
        let n = Numbers()
        show(Opens(n: n))
        let bars = try XCTUnwrap(stack(of: window.rootViewController!))
        XCTAssertTrue(said(window).contains { $0.contains("Size") && $0.contains("Small") }, "\(said(window))")
        XCTAssertTrue(said(window).contains { $0.contains("number 1") }, "\(said(window))")
        tap(200, try XCTUnwrap(row(1)))
        await until { bars.viewControllers.count == 2 && bars.transitionCoordinator == nil }
        XCTAssertEqual(bars.viewControllers.count, 2)
        await until { find("Huge", in: window) != nil }
        let huge = try XCTUnwrap(find("Huge", in: window), "\(said(window))")
        tap(huge.x, huge.y)
        await until { bars.viewControllers.count == 1 && bars.transitionCoordinator == nil }
        XCTAssertEqual(bars.viewControllers.count, 1)
        XCTAssertEqual(n.a, 3)
        XCTAssertTrue(said(window).contains { $0.contains("number 3") }, "\(said(window))")
    }
    private func stack(of c: UIViewController) -> UINavigationController? { c as? UINavigationController ?? c.children.lazy.compactMap { self.stack(of: $0) }.first }
    private func row(_ n: Int) -> CGFloat? { scroll(in: window).map { $0.convert(CGPoint(x: 0, y: CGFloat(n - 1) * 52 + 26 + 35), to: nil).y } }

    // MARK: Rows that are edited

    private struct Thing: Identifiable, Equatable { let id: Int; var name: String }
    private final class Things { var all: [Thing] = [] }
    private struct Edits: View {
        let things: Things, actions: EditActions<[Thing]>
        @State private var all = (1...4).map { Thing(id: $0, name: "thing \($0)") }
        var body: some View {
            List($all, editActions: actions) { $one in TextField("name", text: $one.name) }.listStyle(.plain)
                .onChange(of: all, initial: true) { things.all = all }
        }
    }
    func testRowsThatAnAppLetsGo() async throws {
        let things = Things()
        show(Edits(things: things, actions: .delete))
        XCTAssertEqual(things.all.map(\.id), [1, 2, 3, 4])
        let y = try XCTUnwrap(find("name", in: window) ?? find("thing 2", in: window)).y
        let f = Finger(CGPoint(x: 380, y: y), in: window)
        f.down()
        for x in stride(from: 370.0, through: 20, by: -25) { f.move(to: CGPoint(x: x, y: y)); try await Task.sleep(for: .milliseconds(8)) }
        f.up()
        await until { things.all.count == 3 }
        XCTAssertEqual(things.all.count, 3)
        XCTAssertEqual(EditActions<[Int]>.all, [.delete, .move])
        XCTAssertEqual(EditActions<Set<Int>>(rawValue: 0), [])
    }

    // MARK: How it scrolls

    private final class Said { var all: [String] = [] }
    private struct Scrolls: View {
        let said: Said
        @Environment(\.horizontalScrollIndicatorVisibility) private var across
        @Environment(\.verticalScrollIndicatorVisibility) private var down
        @Environment(\.verticalScrollBounceBehavior) private var back
        @Environment(\.scrollDismissesKeyboardMode) private var keys
        var body: some View { Color.red.frame(width: 50, height: 50).onAppear { said.all = ["\(across == .hidden)", "\(down == .hidden)", "\(back == .basedOnSize)", "\(keys == .immediately)"] } }
    }
    func testEachWayForItself() throws {
        let said = Said()
        show(ScrollView([.horizontal, .vertical]) { Scrolls(said: said) }.scrollIndicators(.hidden, axes: .vertical).scrollBounceBehavior(.basedOnSize).environment(\.scrollDismissesKeyboardMode, .immediately))
        // Whether it shows its bars is its own affair.
        XCTAssertEqual(said.all, ["false", "false", "true", "true"])
        let v = try XCTUnwrap(scroll(in: window))
        XCTAssertEqual([v.showsHorizontalScrollIndicator, v.showsVerticalScrollIndicator, v.alwaysBounceHorizontal, v.alwaysBounceVertical], [true, false, true, false])
        XCTAssertEqual(v.keyboardDismissMode, .onDrag)
        show(ScrollView(.horizontal) { Scrolls(said: said) }.scrollBounceBehavior(.basedOnSize, axes: .horizontal))
        let h = try XCTUnwrap(scroll(in: window))
        XCTAssertEqual([h.alwaysBounceHorizontal, h.alwaysBounceVertical], [false, false])
    }

    // MARK: A height of the app's own

    private struct Third: CustomPresentationDetent { static func height(in c: Context) -> CGFloat? { c.dynamicTypeSize.isAccessibilitySize ? nil : c.maxDetentValue / 3 } }
    private struct Sheets: View { var body: some View { Color.white.sheet(isPresented: .constant(true)) { Color.red.presentationDetents([.custom(Third.self)]).presentationBackground(alignment: .top) { Color.blue.frame(height: 40) } } } }
    func testASheetAThirdHigh() async throws {
        show(Sheets())
        await until { window.rootViewController?.presentedViewController != nil }
        let c = try XCTUnwrap(window.rootViewController?.presentedViewController)
        await until { c.transitionCoordinator == nil }
        let sheet = try XCTUnwrap(c.sheetPresentationController)
        XCTAssertEqual(sheet.detents.count, 1)
        XCTAssertEqual(PresentationDetent.custom(Third.self), .custom(Third.self))
        XCTAssertNotEqual(PresentationDetent.custom(Third.self), .large)
        XCTAssertEqual(c.view.convert(c.view.bounds, to: nil).height, 270, accuracy: 12)
    }
}

// MARK: What the numbers are

@MainActor final class OddValueTests: XCTestCase {
    func testLinesOfSeveral() {
        XCTAssertEqual(VerticalAlignment.firstTextBaseline.combineExplicit([3, nil, 9]), 3)
        XCTAssertEqual(VerticalAlignment.lastTextBaseline.combineExplicit([3, nil, 9]), 9)
        XCTAssertNil(VerticalAlignment.center.combineExplicit([3, nil, 9]))
        XCTAssertEqual(HorizontalAlignment.leading.combineExplicit([3, nil, 9]), 6)
        XCTAssertNil(HorizontalAlignment.leading.combineExplicit([nil]))
    }
    func testSprings() {
        let s = Spring(duration: 0.5, bounce: 0.2), a = CGPoint(x: 1, y: 2), b = CGPoint(x: 11, y: 22)
        let f = s.force(fromValue: a, toValue: b, position: CGPoint(x: 6, y: 12), velocity: .zero)
        XCTAssertEqual(f.x, s.force(target: 10, position: 6, velocity: 0), accuracy: 1e-9)
        XCTAssertEqual(s.settlingDuration(fromValue: 0.0, toValue: 1.0, initialVelocity: 0, epsilon: 0.001), s.settlingDuration, accuracy: 1e-9)
        XCTAssertEqual(Animation.interactiveSpring(), .interactiveSpring(duration: 0.15, extraBounce: 0))
    }
    func testNames() {
        XCTAssertEqual(ColorSchemeContrast(UIAccessibilityContrast.high), .increased)
        XCTAssertNil(ColorSchemeContrast(UIAccessibilityContrast.unspecified))
        XCTAssertEqual(LegibilityWeight(UILegibilityWeight.bold), .bold)
        XCTAssertEqual(Alignment.trailingLastTextBaseline, Alignment(horizontal: .trailing, vertical: .lastTextBaseline))
        XCTAssertNotEqual(HorizontalAlignment.listRowSeparatorLeading, .leading)
        XCTAssertEqual(HorizontalDirection.Set.all, [.leading, .trailing])
    }
}
