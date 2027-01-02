@_spi(Fingers) @_spi(Modules) import UIKit
@_spi(Modules) import QuartzCore
import SwiftUI
import XCTest

/// What SwiftUI has had since iOS 26, as Apple's shows it.
@MainActor final class LatelyTests: XCTestCase {
    private var window: UIWindow!
    override func setUp() async throws { window = .ofThePhone(); window.isHidden = false }
    override func tearDown() async throws { window.isHidden = true; window = nil; Frame.stands = nil; Asked.isOn = false }
    private func show(_ v: some View) { window.rootViewController = UIHostingController(rootView: v); window.layoutIfNeeded() }
    private func picture() -> Pixels {
        let f = UIGraphicsImageRendererFormat()
        f.scale = 3
        return Pixels(UIGraphicsImageRenderer(bounds: window.bounds, format: f).image { _ in window.drawHierarchy(in: window.bounds, afterScreenUpdates: true) })
    }
    private func things() -> [(depth: Int, kind: Kind, label: String, frame: CGRect, name: String, value: String)] { Asked.isOn = true; defer { Asked.isOn = false }; return Asked.tree() }
    private func isBlue(_ p: [UInt8]) -> Bool { p[2] > 200 && p[0] < 60 }

    // MARK: Sliders

    /// The colour begins where the app says, and there are dots where the thumb may stand.
    func testASliderWithMarks() {
        show(VStack(spacing: 0) {
            Slider(value: .constant(0.75), in: 0...1, neutralValue: 0.5, enabledBounds: 0...1) { Text("From the middle") } currentValueLabel: { EmptyView() } ticks: { SliderTick(0); SliderTick(1) }
            Slider(value: .constant(0.5)).sliderThumbVisibility(.hidden)
        }.frame(width: 237).position(x: 201, y: 400).ignoresSafeArea())
        let p = picture(), sliders = things().filter { $0.kind == .slider }
        XCTAssertEqual(sliders.count, 2)
        guard sliders.count == 2 else { return }
        let a = sliders[0].frame, b = sliders[1].frame, y = a.midY
        // 18.5 + half of 200 is where nothing is, and the thumb's middle is 50 further.
        XCTAssertFalse(isBlue(p.at(a.minX + 60, y)))
        XCTAssertFalse(isBlue(p.at(a.minX + 117, y)))
        XCTAssertTrue(isBlue(p.at(a.minX + 122, y)))
        XCTAssertTrue(isBlue(p.at(a.minX + 145, y)))
        // The end at nothing is round.
        XCTAssertFalse(isBlue(p.at(a.minX + 119, y - 2.5)))
        XCTAssertTrue(isBlue(p.at(a.minX + 124, y - 2.5)))
        // A dot of 3 points under each end of the way, and none between them.
        XCTAssertLessThan(p.at(a.minX + 18, a.minY + 24)[0], 215)
        XCTAssertLessThan(p.at(a.minX + 218, a.minY + 24)[0], 215)
        XCTAssertGreaterThan(p.at(a.minX + 60, a.minY + 24)[0], 245)
        // With no thumb the track is a point higher, and full up to the value itself.
        XCTAssertTrue(isBlue(p.at(b.minX + 60, b.midY - 3.2)))
        XCTAssertTrue(isBlue(p.at(b.minX + 117, b.midY)))
        XCTAssertFalse(isBlue(p.at(b.minX + 120, b.midY)))
        XCTAssertFalse(isBlue(p.at(a.minX + 145, y - 3.2)))
    }

    // MARK: Buttons

    /// Who says that a button goes on and on while a finger is on it.
    func testAButtonThatGoesOn() async {
        final class Count: @unchecked Sendable { var again = 0, once = 0 }
        let n = Count()
        show(VStack(spacing: 20) {
            Button { n.again += 1 } label: { Color.red.frame(width: 100, height: 60) }.buttonRepeatBehavior(.enabled)
            Button { n.once += 1 } label: { Color.green.frame(width: 100, height: 60) }
        }.ignoresSafeArea())
        let t = ProcessInfo.processInfo.systemUptime
        // Who lets go soon has pressed it once.
        var f = Finger(CGPoint(x: 201, y: 397), in: window)
        f.down(at: t); f.up(at: t + 0.1)
        XCTAssertEqual(n.again, 1)
        f = Finger(CGPoint(x: 201, y: 397), in: window)
        f.down(at: t + 1)
        await until { n.again >= 3 }
        let held = n.again
        XCTAssertGreaterThanOrEqual(held, 3)
        // It has done what it does already, and isn't told once more.
        f.up(at: ProcessInfo.processInfo.systemUptime)
        XCTAssertEqual(n.again, held)
        f = Finger(CGPoint(x: 201, y: 477), in: window)
        f.down(at: t + 3)
        try? await Task.sleep(for: .milliseconds(700))
        XCTAssertEqual(n.once, 0)
        f.up(at: ProcessInfo.processInfo.systemUptime)
        XCTAssertEqual(n.once, 1)
    }
    /// As wide as there is room, for those with a shape of their own.
    func testHowWideAButtonIs() {
        show(VStack(spacing: 0) {
            Button("Bordered") {}.buttonStyle(.bordered).buttonSizing(.flexible)
            Button("Plain") {}.buttonSizing(.flexible)
            Button("Fitted") {}.buttonStyle(.bordered).buttonSizing(.fitted)
        }.frame(width: 300))
        let b = Dictionary(uniqueKeysWithValues: things().filter { $0.kind == .button }.map { ($0.label, $0.frame.width) })
        XCTAssertEqual(b["Bordered"], 300)
        XCTAssertLessThan(b["Plain"] ?? 300, 60)
        XCTAssertLessThan(b["Fitted"] ?? 300, 100)
    }

    // MARK: Rows

    /// A badge that asks for attention is on a red ground, and its words are as large as that.
    func testHowMuchABadgeAsksFor() {
        show(List { Text("One").badge(3).badgeProminence(.increased); Text("Two").badge(3); Text("Three").badge(Text("New")).badgeProminence(.increased) })
        let all = things(), p = picture()
        let three = all.filter { $0.label == "3" }.map(\.frame)
        XCTAssertEqual(three.count, 2)
        guard three.count == 2, let new = all.first(where: { $0.label == "New" })?.frame else { return XCTFail("the badges") }
        XCTAssertEqual(three[0].size, CGSize(width: 24, height: 24))
        XCTAssertLessThan(three[1].width, 12)
        XCTAssertEqual(new.width, 46.33, accuracy: 0.4)
        let red = p.at(three[0].minX + 3, three[0].midY), none = p.at(three[1].minX - 3, three[1].midY)
        XCTAssertGreaterThan(red[0], 220); XCTAssertLessThan(red[1], 90)
        XCTAssertEqual(none, [255, 255, 255, 255])
    }

    // MARK: Bars

    private func title(_ a: ToolbarTitleAlignment) -> CGRect? {
        show(NavigationStack { Text("In it").navigationTitle("Title").navigationBarTitleDisplayMode(.inline).toolbarTitleAlignment(a) })
        return things().first { $0.label == "Title" && $0.kind == .staticText }?.frame
    }
    func testWhereATitleStands() throws {
        XCTAssertEqual(try XCTUnwrap(title(.leading)).minX, 16)
        XCTAssertEqual(try XCTUnwrap(title(.center)).midX, 201, accuracy: 0.5)
        XCTAssertEqual(try XCTUnwrap(title(.automatic)).midX, 201, accuracy: 0.5)
    }
    /// Items that have no room go into a menu, from the last one on, and those that the app holds dear the last.
    func testWhatHasNoRoomInABar() {
        show(NavigationStack {
            Text("In it").toolbar { ForEach(1..<10) { i in ToolbarItem(placement: .topBarTrailing) { Button("Item \(i)", systemImage: "star") {} } } }
        })
        let all = things().filter { $0.kind == .button }
        XCTAssertEqual(all.filter { $0.name == "TopOverflowBarButtonItem" }.map(\.label), ["More"])
        XCTAssertLessThan(all.count, 10)
        XCTAssertTrue(all.allSatisfy { $0.frame.minX >= 0 && $0.frame.maxX <= 402 })
        Asked.isDeep = true
        defer { Asked.isDeep = false }
        let more = things().first { $0.label == "More" }?.frame
        XCTAssertEqual(more, CGRect(x: 344, y: 66, width: 38, height: 36))
    }
    /// What an app puts into the menu itself is there, and the others are beside it.
    func testAMenuForWhatIsSeldomUsed() {
        show(NavigationStack {
            Text("In it").toolbar {
                ToolbarItem(placement: .topBarTrailing) { Button("Add", systemImage: "plus") {} }
                ToolbarOverflowMenu { Button("Rename") {}; Button("Remove") {} }
            }
        })
        let names = things().filter { $0.kind == .button }.map(\.label)
        XCTAssertTrue(names.contains("Add"))
        XCTAssertTrue(names.contains("More"))
        XCTAssertFalse(names.contains("Rename"))
    }

    // MARK: Words to write

    /// An editor has a ground of its own unless it is told to have none.
    func testTheGroundOfAnEditor() {
        func ground(_ v: some View) -> [UInt8] {
            show(ZStack { Color.red; v.frame(width: 200, height: 100) }.ignoresSafeArea())
            return picture().at(290, 440)
        }
        XCTAssertEqual(ground(TextEditor(text: .constant("Words")).accessibilityLabel("white")), [255, 255, 255, 255])
        XCTAssertLessThan(ground(TextEditor(text: .constant("Words")).scrollContentBackground(.hidden))[1], 90)
        XCTAssertLessThan(ground(TextEditor(text: .constant("Words")).textEditorStyle(.plain))[1], 90)
    }
    func testAFieldWithABorder() {
        show(VStack(spacing: 0) { TextField("A", text: .constant("")).textFieldStyle(.bordered); TextField("B", text: .constant("")).textFieldStyle(.roundedBorder) }.frame(width: 200))
        let f = things().filter { $0.kind == .textField }.map(\.frame)
        XCTAssertEqual(f.map(\.size), [CGSize(width: 200, height: 34), CGSize(width: 200, height: 34)])
    }

    // MARK: Colours

    func testBrighterThanWhite() {
        let e = EnvironmentValues(), c = Color(.sRGBLinear, red: 0.5, green: 0.25, blue: 0.1)
        let twice = c.exposureAdjust(1).resolveHDR(in: e)
        XCTAssertEqual(twice.linearRed, 1, accuracy: 0.001)
        XCTAssertEqual(twice.linearGreen, 0.5, accuracy: 0.001)
        XCTAssertEqual(c.exposureAdjust(-1).resolveHDR(in: e).linearRed, 0.25, accuracy: 0.001)
        // Who doesn't ask for it doesn't see it.
        XCTAssertEqual(c.exposureAdjust(1).resolve(in: e), c.resolve(in: e))
    }
    func testWhatAColourIsCalled() {
        XCTAssertEqual("\(Color.red) \(Color.white) \(Color.clear)", "red white clear")
        XCTAssertEqual("\(Color(red: 0.2, green: 0.5, blue: 0.8))", "#3380CCFF")
        XCTAssertEqual("\(Color.blue.opacity(0.5))", "50% blue")
        // The system's colour is one that the app had from UIKit, and isn't SwiftUI's own.
        XCTAssertNotEqual(Color.red, Color(UIColor.systemRed))
        XCTAssertEqual(Color.red, Color.red)
    }

    // MARK: Numbers

    func testSprings() {
        XCTAssertEqual("\(Animation.interactiveSpring())", "FluidSpringAnimation(response: 0.15, dampingFraction: 0.85, blendDuration: 0.25, delay: 0.0)")
        let s = Spring(duration: 0.5, bounce: 0.3)
        XCTAssertEqual(s.force(fromValue: 10.0, toValue: -10, position: 4, velocity: 0), s.force(target: -20.0, position: 4, velocity: 0))
        // Who already goes there fast is there sooner than who goes away from it.
        XCTAssertEqual(s.settlingDuration(target: 5.0, initialVelocity: -1, epsilon: 0.001), 1.2299748837310562, accuracy: 1e-9)
    }
    func testLinesOfSeveral() {
        XCTAssertNil(HorizontalAlignment.center.combineExplicit([3, nil, 1]))
        XCTAssertNil(VerticalAlignment.center.combineExplicit([3, 1]))
        XCTAssertEqual(VerticalAlignment.firstTextBaseline.combineExplicit([3, nil, 1]), 1)
        XCTAssertEqual(VerticalAlignment.lastTextBaseline.combineExplicit([3, nil, 8]), 8)
    }
    func testEdges() {
        let a = EdgeInsets(top: 1, leading: 2, bottom: 3, trailing: 4)
        // At each edge the larger of the two corners there counts.
        let c = RectangleCornerInsets(topLeading: CGSize(width: 10, height: 20), topTrailing: CGSize(width: 30, height: 5), bottomLeading: CGSize(width: 40, height: 7), bottomTrailing: CGSize(width: 1, height: 8))
        XCTAssertEqual(a.inset(by: c), EdgeInsets(top: 21, leading: 42, bottom: 11, trailing: 34))
    }
    /// The way through an app is written with names that somebody can read, and the older ones are read all the same.
    func testAWayThatIsWritten() throws {
        var way = NavigationPath()
        way.append("a"); way.append(3)
        let said = try JSONEncoder().encode(XCTUnwrap(way.codable))
        XCTAssertEqual(String(decoding: said, as: UTF8.self), #"["Swift.Int","3","Swift.String","\"a\""]"#)
        XCTAssertEqual(NavigationPath(try JSONDecoder().decode(NavigationPath.CodableRepresentation.self, from: said)), way)
        XCTAssertEqual(NavigationPath(try JSONDecoder().decode(NavigationPath.CodableRepresentation.self, from: Data(#"["Si","3","SS","\"a\""]"#.utf8))), way)
    }
    /// What is said of a scroll view's own bar isn't said of those in it.
    func testWhatAScrollViewKeepsToItself() {
        final class Heard { var down: ScrollIndicatorVisibility?, across: ScrollIndicatorVisibility?, focus: Bool?, bar: TabBarPlacement? }
        struct Ear: View {
            let h: Heard
            @Environment(\.verticalScrollIndicatorVisibility) var down
            @Environment(\.horizontalScrollIndicatorVisibility) var across
            @Environment(\.isFocusEffectEnabled) var focus
            @Environment(\.tabBarPlacement) var bar
            var body: some View { let _ = { (h.down, h.across, h.focus, h.bar) = (down, across, focus, bar) }(); Text("Ear") }
        }
        let h = Heard()
        show(ScrollView(.horizontal) { Ear(h: h) }.scrollIndicators(.hidden).focusEffectDisabled())
        XCTAssertEqual(h.down, .hidden)
        XCTAssertEqual(h.across, .automatic)
        XCTAssertEqual(h.focus, false)
        XCTAssertNil(h.bar)
        show(TabView { Tab("One", systemImage: "star") { Ear(h: h) } })
        XCTAssertEqual(h.bar, .bottomBar)
    }
    /// It goes by the clock, and says how far to the nearest percent.
    func testTimeThatGoesOn() {
        let now = Date()
        show(ProgressView(timerInterval: now.addingTimeInterval(-306)...now.addingTimeInterval(694), countsDown: false).frame(width: 200))
        let bar = things().filter { $0.kind == .progressIndicator }
        XCTAssertEqual(bar.map(\.value), ["31%"])
    }
}
