@_spi(Fingers) @_spi(Modules) import UIKit
@_spi(Modules) import QuartzCore
@_spi(Modules) import SwiftUI
import XCTest

/// Where a view says it is, in numbers that an iPhone 17 with iOS 27 gave for the same screens.
@MainActor final class SpotTests: XCTestCase {
    private final class Kept { var all: [String: [CGRect]] = [:], heard: [String] = [], moves: [(name: String, at: CGRect)] = [] }
    private struct Told: ViewModifier {
        let kept: Kept, name: String, spaces: [String]
        func body(content: Content) -> some View {
            content.onGeometryChange(for: [CGRect].self) { g in [g.frame(in: .global)] + spaces.map { g.frame(in: .named($0)) } } action: { r in
                kept.all[name] = r
                kept.moves.append((name, r[0]))
            }
        }
    }
    private struct Push: GeometryEffect {
        var by: CGFloat
        func effectValue(size: CGSize) -> ProjectionTransform { ProjectionTransform(CGAffineTransform(translationX: by, y: by / 3).rotated(by: 0.2)) }
    }
    private var window: UIWindow!
    override func setUp() async throws { window = .ofThePhone(); window.isHidden = false }
    override func tearDown() async throws { window.isHidden = true; window = nil; Frame.stands = nil }
    private func show(_ v: some View) { window.rootViewController = UIHostingController(rootView: v); window.layoutIfNeeded() }
    private func check(_ kept: Kept, _ name: String, _ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, space i: Int = 0, line: UInt = #line) {
        guard let all = kept.all[name], i < all.count else { return XCTFail("\(name) wasn't told", line: line) }
        let r = all[i]
        for (a, b) in [(r.minX, x), (r.minY, y), (r.width, w), (r.height, h)] where abs(a - b) > 0.001 { return XCTFail("\(name) is at \(r) and not at \(x) \(y) \(w) \(h)", line: line) }
    }

    // MARK: What is turned

    /// What an effect is on begins at a whole pixel, and what has none doesn't; a space begins at a whole pixel too.
    func testWhatIsTurnedLiesOnWholePixels() async {
        let kept = Kept()
        func spot(_ n: String) -> some View { Color.blue.frame(width: 50, height: 20).modifier(Told(kept: kept, name: n, spaces: ["p"])) }
        show(VStack(spacing: 25) {
            spot("scale").scaleEffect(1.5)
            spot("corner").scaleEffect(x: 2, y: 0.5, anchor: .topLeading)
            spot("turn").rotationEffect(.degrees(30))
            spot("turned corner").rotationEffect(.degrees(30), anchor: .bottomTrailing)
            spot("both").padding(7).scaleEffect(1.3).rotationEffect(.degrees(20)).offset(x: 11, y: 3)
            spot("matrix").transformEffect(CGAffineTransform(a: 1, b: 0.3, c: 0, d: 1, tx: 9, ty: 2))
            spot("projection").projectionEffect(ProjectionTransform(CGAffineTransform(translationX: 20, y: 4)))
            spot("space").rotation3DEffect(.degrees(40), axis: (x: 0, y: 1, z: 0))
            spot("own").modifier(Push(by: 9))
            spot("own ignored").modifier(Push(by: 9).ignoredByLayout())
            spot("nothing").scaleEffect(0)
            spot("mirror").scaleEffect(x: -1)
        }.coordinateSpace(.named("p")))
        await until { kept.all.count == 12 }
        check(kept, "scale", 163.5, 181.6667, 75, 30); check(kept, "scale", -5.5, -5, 75, 30, space: 1)
        check(kept, "corner", 176, 231.6667, 100, 10); check(kept, "corner", 7, 45, 100, 10, space: 1)
        check(kept, "turn", 174.34936, 265.50641, 53.30127, 42.32051); check(kept, "turn", 5.34936, 78.83975, 53.30127, 42.32051, space: 1)
        check(kept, "turned corner", 182.69873, 299.34616, 53.30127, 42.32051)
        check(kept, "both", 177.01373, 363.33501, 69.97254, 46.66332)
        check(kept, "matrix", 185, 427.6667, 50, 35)
        check(kept, "projection", 196, 474.6667, 50, 20)
        check(kept, "space", 172.77876, 510.93058, 42.71436, 29.47217)
        check(kept, "own", 181.02661, 563.6667, 52.97672, 29.5348)
        check(kept, "own ignored", 176, 605.6667, 50, 20)
        check(kept, "nothing", 201, 660.6667, 0, 0)
        check(kept, "mirror", 176, 695.6667, 50, 20); check(kept, "mirror", 7, 509, 50, 20, space: 1)
    }
    /// A visual effect that only paints moves nothing to a pixel.
    func testAVisualEffectThatOnlyPaints() async {
        let kept = Kept()
        show(VStack(spacing: 25) {
            Color.blue.frame(width: 50, height: 20).modifier(Told(kept: kept, name: "moved", spaces: [])).visualEffect { e, _ in e.offset(x: 20, y: 5) }
            Color.blue.frame(width: 50, height: 20).modifier(Told(kept: kept, name: "painted", spaces: [])).visualEffect { e, _ in e.blur(radius: 2) }
            Color.blue.frame(width: 50, height: 20.3333).modifier(Told(kept: kept, name: "bare", spaces: []))
        }.offset(y: 0.1))
        await until { kept.all.count == 3 }
        let y = kept.all.mapValues { $0[0].minY }
        XCTAssertEqual(y["painted"]! - y["bare"]!, -45, accuracy: 0.001)
        XCTAssertEqual((y["moved"]! * 3).rounded() / 3, y["moved"]!, accuracy: 0.001)
        XCTAssertNotEqual((y["painted"]! * 3).rounded() / 3, y["painted"]!, accuracy: 0.01)
    }

    // MARK: Spaces

    /// What is said around a list, a page or a stack of screens isn't known to what is in it.
    func testSpacesEndAtListsPagesAndStacks() async {
        let kept = Kept()
        func row(_ n: String) -> some View { Text("Row").modifier(Told(kept: kept, name: n, spaces: ["p", "q", "r"])).coordinateSpace(.named("r")) }
        show(VStack {
            List { row("list") }.frame(height: 150).coordinateSpace(.named("p"))
            TabView { row("page") }.tabViewStyle(.page).frame(height: 100).coordinateSpace(.named("p"))
            NavigationStack { row("stack") }.frame(height: 200).coordinateSpace(.named("p"))
            ScrollView { row("scroll") }.frame(height: 50).coordinateSpace(.named("p"))
        }.coordinateSpace(.named("q")))
        await until { kept.all.count == 4 }
        await arrives()
        for n in ["list", "page", "stack"] {
            guard let r = kept.all[n] else { XCTFail("\(n) wasn't told"); continue }
            XCTAssertEqual(r[1], r[0], n)
            XCTAssertEqual(r[2], r[0], n)
            XCTAssertLessThan(abs(r[3].minY), 0.34, n)
        }
        XCTAssertEqual(kept.all["scroll"]![1].minY, 0, accuracy: 0.34)
        XCTAssertNotEqual(kept.all["scroll"]![2].minY, kept.all["scroll"]![0].minY, accuracy: 1)
    }
    /// A space that something is turned in has no bounds to tell.
    func testBoundsOfASpaceThroughATurn() async {
        let kept = Kept()
        show(VStack {
            GeometryReader { g in
                Color.green.onAppear { for n in ["p", "q", "none"] { kept.heard.append(g.bounds(of: .named(n)).map { "\($0.minX) \($0.minY) \($0.width) \($0.height)" } ?? "nil") } }
            }.frame(width: 60, height: 20).padding(10).coordinateSpace(.named("q")).rotationEffect(.degrees(30)).coordinateSpace(.named("p"))
        })
        await until { kept.heard.count == 3 }
        XCTAssertEqual(kept.heard, ["nil", "-10.0 -10.0 80.0 40.0", "nil"])
    }
    /// For a finger a space that nobody has is the view's own; of gestures at once the one that was added last hears first.
    func testAFingerInASpaceThatIsNot() async {
        let kept = Kept()
        func heard(_ n: String, _ space: some CoordinateSpaceProtocol) -> some Gesture {
            DragGesture(minimumDistance: 0, coordinateSpace: space).onEnded { kept.heard.append("\(n) \(Int($0.location.x.rounded())) \(Int($0.location.y.rounded()))") }
        }
        show(Color.orange.frame(width: 120, height: 40)
            .gesture(heard("global", .global).simultaneously(with: heard("local", .local)).simultaneously(with: heard("p", .named("p"))).simultaneously(with: heard("none", .named("none"))))
            .scaleEffect(1.5).coordinateSpace(.named("p")).position(x: 200, y: 400).ignoresSafeArea())
        await arrives()
        let f = Finger(CGPoint(x: 200, y: 400), in: window)
        f.down(); f.move(to: CGPoint(x: 230, y: 412)); f.up()
        XCTAssertEqual(kept.heard, ["none 80 28", "p 90 32", "local 80 28", "global 230 412"])
    }

    // MARK: While it moves

    private struct Moving: View {
        let kept: Kept
        @State private var on = false
        var body: some View {
            VStack(spacing: 40) {
                Color.red.frame(width: 60, height: 20).modifier(Told(kept: kept, name: "scaled", spaces: [])).scaleEffect(on ? 2 : 1, anchor: .leading)
                Color.red.frame(width: 60, height: 20).modifier(Told(kept: kept, name: "offset", spaces: [])).offset(x: on ? 50 : 0)
            }.task { kept.moves = []; withAnimation(.linear(duration: 0.1)) { on = true } completion: { kept.heard.append("done") } }
        }
    }
    /// What grows is told of at every picture, and what is only elsewhere at once.
    func testWhatGrowsIsToldOfOnItsWay() async {
        let kept = Kept()
        show(Moving(kept: kept))
        await until { !kept.heard.isEmpty }
        await arrives()
        let wide = kept.moves.filter { $0.name == "scaled" }.map(\.at.width), far = kept.moves.filter { $0.name == "offset" }
        XCTAssertEqual(far.count, 1)
        XCTAssertEqual(wide.last, 120)
        XCTAssertGreaterThan(wide.count, 2)
        XCTAssertLessThan(wide.count, 10)
        XCTAssertEqual(wide, wide.sorted())
        // As high as it is wide at one moment
        for one in kept.moves where one.name == "scaled" { XCTAssertEqual(one.at.width, one.at.height * 3, accuracy: 1e-9) }
    }

    // MARK: A stack in the middle of a screen

    /// Its bar is ten points lower, on a whole pixel.
    func testAStackThatDoesNotBeginAtTheTop() async {
        let kept = Kept()
        func stack(_ n: String) -> some View { NavigationStack { GeometryReader { _ in Color.red.modifier(Told(kept: kept, name: n, spaces: [])) }.navigationTitle("Title").navigationBarTitleDisplayMode(.inline) } }
        show(stack("top"))
        await until { kept.all["top"] != nil }
        XCTAssertEqual(kept.all["top"]![0].minY, 116, accuracy: 0.001)
        show(VStack(spacing: 0) { Color.blue.frame(height: 100); stack("low") })
        await until { kept.all["low"] != nil }
        XCTAssertEqual(kept.all["low"]![0].minY, 226, accuracy: 0.001)
        show(VStack(spacing: 0) { Color.blue.frame(height: 0); stack("under") })
        await until { kept.all["under"] != nil }
        XCTAssertEqual(kept.all["under"]![0].minY, 116, accuracy: 0.001)
    }

    // MARK: Words

    /// What is under or over words is as far from them as their letters want, and a third of a point more or less for the pixels.
    func testTheRoomBetweenWordsAndOthers() async {
        let kept = Kept()
        show(VStack { Text("Over").modifier(Told(kept: kept, name: "over", spaces: [])); Color.red.modifier(Told(kept: kept, name: "red", spaces: [])); Text("Under").modifier(Told(kept: kept, name: "under", spaces: [])) })
        await until { kept.all.count == 3 }
        let over = kept.all["over"]![0], red = kept.all["red"]![0], under = kept.all["under"]![0]
        XCTAssertEqual(red.minY - over.maxY, 10.64242, accuracy: 0.0001)
        XCTAssertEqual(under.minY - red.maxY, 6.43392, accuracy: 0.0001)
    }
    /// Words that are none have the name they were given.
    func testNoWordsWithAName() async {
        show(VStack { Text("").accessibilityLabel("Nothing"); Text("").accessibilityIdentifier("bare"); Text("A").accessibilityLabel("Alpha") })
        await arrives()
        Asked.isOn = true; defer { Asked.isOn = false }
        XCTAssertEqual(Asked.tree().filter { "\($0.kind)" == "staticText" && $0.label != "0 to buy" }.map(\.label), ["Nothing", "", "Alpha"])
    }

    // MARK: Questions

    private struct Ask: ViewModifier {
        let titled: Bool
        @State private var on = false
        func body(content: Content) -> some View {
            content.confirmationDialog("Erase everything?", isPresented: $on, titleVisibility: titled ? .visible : .hidden) { Button("Erase", role: .destructive) {} } message: { if titled { Text("You can't undo this.") } }.task { on = true }
        }
    }
    private func balloon() async -> CGRect? {
        await until { window.rootViewController?.presentedViewController != nil }
        await arrives()
        guard let v = window.rootViewController?.presentedViewController?.view else { return nil }
        window.layoutIfNeeded()
        return v.convert(v.bounds, to: nil)
    }
    /// It is whole: over what it comes from where there is no room beside that, and in the middle of it where there is none at all.
    func testAQuestionThatIsOfSomethingLarge() async {
        func rows(_ n: Int = 30) -> some View { ForEach(0..<n, id: \.self) { Text("Row \($0)") } }
        show(NavigationStack { List { rows() }.modifier(Ask(titled: true)).navigationTitle("Title") })
        var r = await balloon()
        XCTAssertEqual(r ?? .zero, CGRect(x: 81, y: 62, width: 240, height: 152.3333), by: 0.001)
        show(NavigationStack { List { rows() }.modifier(Ask(titled: false)).navigationTitle("Title") })
        r = await balloon()
        XCTAssertEqual(r ?? .zero, CGRect(x: 81, y: 75, width: 240, height: 80), by: 0.001)
        show(ZStack { Color.yellow.ignoresSafeArea(); Text("Words") }.modifier(Ask(titled: true)))
        r = await balloon()
        XCTAssertEqual(r ?? .zero, CGRect(x: 81, y: 374, width: 240, height: 152.3333), by: 0.001)
        show(ScrollView { VStack { ForEach(0..<30, id: \.self) { i in Text("Row \(i)").frame(maxWidth: .infinity).frame(height: 60) } }.modifier(Ask(titled: true)) })
        r = await balloon()
        XCTAssertEqual(r ?? .zero, CGRect(x: 81, y: 687.6667, width: 240, height: 152.3333), by: 0.001)
    }
}
private func XCTAssertEqual(_ a: CGRect, _ b: CGRect, by: CGFloat, line: UInt = #line) {
    XCTAssertTrue(abs(a.minX - b.minX) < by && abs(a.minY - b.minY) < by && abs(a.width - b.width) < by && abs(a.height - b.height) < by, "\(a) is not \(b)", line: line)
}
