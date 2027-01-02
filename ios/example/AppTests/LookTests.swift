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
    /// Over one colour a material is one colour too, whatever is made of it.
    func testWhatIsMadeOfAMaterial() {
        struct Effect: UIViewRepresentable {
            func makeUIView(context: Context) -> UIVisualEffectView {
                let v = UIVisualEffectView(effect: UIVibrancyEffect(blurEffect: UIBlurEffect(style: .systemMaterial), style: .label)), red = UIView(frame: CGRect(x: 0, y: 0, width: 60, height: 60))
                red.backgroundColor = .red
                v.contentView.addSubview(red)
                return v
            }
            func updateUIView(_ v: UIVisualEffectView, context: Context) {}
        }
        let y: CGFloat = 400
        func at(_ x: CGFloat, _ y: CGFloat, _ v: some View) -> some View { v.frame(width: 60, height: 60).position(x: x, y: y) }
        show(ZStack {
            Color(red: 0, green: 0.2, blue: 0.6)
            at(40, y, Rectangle().fill(.thinMaterial))
            at(110, y, Rectangle().fill(.thinMaterial).opacity(0.5))
            at(180, y, Rectangle().fill(.thinMaterial.opacity(0.5)))
            at(260, y, Circle().stroke(.thinMaterial, lineWidth: 20))
            at(350, y, Text("\u{2014}").font(.system(size: 120, weight: .black)).foregroundStyle(.thinMaterial).fixedSize())
            at(40, y + 100, Image(systemName: "circle.fill").resizable().foregroundStyle(.thinMaterial))
            at(110, y + 100, Rectangle().fill(.thinMaterial).rotation3DEffect(.degrees(40), axis: (0, 1, 0)))
            at(180, y + 100, Effect())
        }.ignoresSafeArea(), dark: false)
        let p = screen(), all = p.at(40, y).prefix(3).map(Int.init), half = zip(all, [0, 51, 153]).map { ($0 + $1 + 1) / 2 }
        XCTAssertGreaterThan(all[0], 100)
        check(p, 110, y, half, "half of it")
        check(p, 180, y, half, "an ink that is half of it")
        check(p, 230, y, all, "a line")
        check(p, 260, y - 37, all, "the part of a line that lies outside of its shape")
        check(p, 40, y + 100, all, "a symbol")
        check(p, 40, y + 75, all, "a symbol's edge, which is a line of its own")
        check(p, 110, y + 100, all, "one that is turned in space")
        check(p, 180, y + 100, [0, 2, 7], "what is vibrant is made of what lies below")
        XCTAssertTrue(stride(from: y - 40, to: y + 40, by: 1).contains { zip(p.at(350, $0), all).allSatisfy { abs(Int($0) - $1) <= 1 } }, "words")
    }
    /// The edge of small glass shows what lies farther in, a quarter of its height from it at most and half of it farther: as Apple's does a white line 14 points below its upper edge.
    func testTheEdgeOfGlassShowsWhatLiesFartherIn() {
        func rows(_ high: CGFloat, dark: Bool) -> [Int] {
            show(ZStack(alignment: .top) {
                Color.black
                Color.white.frame(height: 3).offset(y: 212.5)
                Color.clear.frame(width: 200, height: high).glassEffect().offset(y: 200)
            }.ignoresSafeArea(), dark: dark)
            let p = screen()
            return [1, 4, 8, 14].map { Int(p.at(201, 200 + $0)[1]) }
        }
        for dark in [false, true] {
            let low = rows(44, dark: dark), high = rows(88, dark: dark)
            XCTAssertGreaterThan(low[0], low[1] + 20, "the line is seen near the edge, \(low)")
            XCTAssertGreaterThan(low[3], low[2] + 8, "and where it is, \(low)")
            XCTAssertLessThan(high[0], high[1] + 14, "higher glass shows there what is below it, \(high)")
        }
    }
    /// Glass goes from small to large with its height, and then stays as it is: in the dark it gets darker over white.
    func testGlassGoesEvenlyFromSmallToLarge() {
        func level(_ high: CGFloat) -> Int {
            show(ZStack { Color.white; Color.clear.frame(width: 300, height: high).glassEffect(.regular, in: .rect(cornerRadius: 20)).position(x: 201, y: 400) }.ignoresSafeArea(), dark: true)
            return Int(screen().at(201, 400)[1])
        }
        let levels = [50, 60, 84, 110, 160].map { level($0) }
        XCTAssertEqual(levels[0], levels[1])
        XCTAssertGreaterThan(levels[1], levels[2] + 20, "\(levels)")
        XCTAssertGreaterThan(levels[2], levels[3] + 20, "\(levels)")
        XCTAssertLessThan(abs(levels[3] - levels[4]), 6, "\(levels)")
    }
    /// A tint lies over the glass: in the light it is as the app said over white and darker over black, in the dark as it was said over black and paler over white.
    func testATintGoesByWhatIsBelow() {
        func seen(_ ground: Color, dark: Bool, _ tint: Color = Color(.sRGB, red: 1, green: 0.4, blue: 0.4)) -> [Int] {
            show(ZStack { ground; Color.clear.frame(width: 60, height: 60).glassEffect(.regular.tint(tint)).position(x: 201, y: 400) }.ignoresSafeArea(), dark: dark)
            return screen().at(201, 400).prefix(3).map { Int($0) }
        }
        func near(_ a: [Int], _ b: [Int], _ line: UInt = #line) { XCTAssertTrue(zip(a, b).allSatisfy { abs($0 - $1) <= 4 }, "\(a) for \(b)", line: line) }
        near(seen(.white, dark: false), [254, 97, 97])
        near(seen(.black, dark: false), [244, 45, 45])
        near(seen(.black, dark: true), [255, 102, 102])
        near(seen(.white, dark: true), [252, 138, 138])
        near(seen(.black, dark: false, Color(white: 0.6)), [159, 158, 158])
        near(seen(.white, dark: false, Color(white: 0.6)), [193, 193, 193])
        near(seen(.white, dark: false, Color(white: 0).opacity(1.0 / 3)), [174, 173, 173])
    }
    /// Glasses of a container grow together where they are nearer than its spacing, and those of a union wherever they are.
    func testGlassesThatAreNearAreOne() {
        struct Pair: View {
            let gap: CGFloat, union: Bool
            @Namespace var space
            var body: some View { HStack(spacing: gap) { ForEach(0..<2) { _ in Color.clear.frame(width: 60, height: 60).glassEffect().glassEffectUnion(id: union ? 1 : nil, namespace: space) } } }
        }
        struct Effects: UIViewRepresentable {
            func makeUIView(context: Context) -> UIVisualEffectView {
                let e = UIGlassContainerEffect()
                e.spacing = 20
                let v = UIVisualEffectView(effect: e)
                for x in [0, 64] as [CGFloat] { let g = UIVisualEffectView(effect: UIGlassEffect()); g.frame = CGRect(x: x, y: 0, width: 60, height: 60); v.contentView.addSubview(g) }
                return v
            }
            func updateUIView(_ v: UIVisualEffectView, context: Context) {}
        }
        show(ZStack {
            Color(white: 0.25)
            GlassEffectContainer(spacing: 20) { Pair(gap: 4, union: false) }.position(x: 201, y: 150)
            GlassEffectContainer(spacing: 20) { Pair(gap: 30, union: false) }.position(x: 201, y: 250)
            GlassEffectContainer(spacing: 20) { Pair(gap: 30, union: true) }.position(x: 201, y: 350)
            Pair(gap: 4, union: false).position(x: 201, y: 450)
            Effects().frame(width: 124, height: 60).position(x: 201, y: 550)
        }.ignoresSafeArea(), dark: false)
        let p = screen()
        func isGlass(_ x: CGFloat, _ y: CGFloat) -> Bool { p.at(x, y)[0] > 120 }
        for y in [150, 250, 350, 450, 550] as [CGFloat] { XCTAssertTrue(isGlass(165, y), "\(y)") }
        XCTAssertTrue(isGlass(201, 150), "a neck between two that are near")
        XCTAssertFalse(isGlass(201, 130), "which is no higher than they are")
        XCTAssertFalse(isGlass(201, 250), "too far")
        XCTAssertTrue(isGlass(201, 350) && isGlass(201, 325), "one piece")
        XCTAssertFalse(isGlass(201, 450), "without a container")
        XCTAssertTrue(isGlass(201, 550), "UIKit's")
        XCTAssertTrue(isGlass(141, 522), "UIKit's glass has corners until somebody says how round they are")
    }
    /// Levels of ink on a material take their light from it: words one way, shapes another. What the app says stays.
    func testLevelsOnAMaterialAreMadeOfIt() {
        struct Half: UIViewRepresentable {
            func makeUIView(context: Context) -> UIView { let v = UIView(); v.backgroundColor = .black; v.alpha = 0.5; return v }
            func updateUIView(_ v: UIView, context: Context) {}
        }
        func at(_ x: CGFloat, _ y: CGFloat, _ v: some View) -> some View { v.frame(width: 40, height: 40).padding(10).background(.regularMaterial).position(x: x, y: y) }
        show(ZStack {
            Color(red: 0, green: 0.2, blue: 0.6)
            at(50, 200, Color.clear)
            at(130, 200, Image(systemName: "square.fill").resizable().foregroundStyle(.secondary))
            at(210, 200, Rectangle().fill(.secondary))
            at(290, 200, Rectangle().fill(Color(.secondaryLabel)))
            at(50, 300, Rectangle().fill(.red))
            Half().frame(width: 40, height: 40).position(x: 130, y: 300)
            Half().frame(width: 40, height: 40).opacity(0.5).position(x: 210, y: 300)
        }.ignoresSafeArea(), dark: false)
        let p = screen(), all = p.at(50, 200).prefix(3).map { Double($0) }, light = 0.2126 * all[0] + 0.7152 * all[1] + 0.0722 * all[2]
        func made(_ from: Double, _ by: Double, _ chroma: Double) -> [Int] { all.map { Int((from + by * light + chroma * ($0 - light)).rounded()) } }
        check(p, 130, 200, made(20.6, 0.46, 2.1), "a symbol, as words are")
        check(p, 210, 200, made(1.2, 0.844, 1.4), "a shape")
        check(p, 290, 200, zip(all, [60.0, 60, 67]).map { Int(($0 * 0.4 + $1 * 0.6).rounded()) }, "a colour of the app's")
        check(p, 50, 300, [255, 56, 60], "red")
        check(p, 130, 300, [0, 25, 76], "a view that is pale by itself")
        check(p, 210, 300, [0, 38, 115], "and in what is pale")
    }
    /// The styles that have a name, and the levels below them.
    func testStylesByName() throws {
        func ink(_ s: some ShapeStyle, _ dark: Bool) throws -> [UInt8] {
            let r = ImageRenderer(content: Rectangle().fill(s).frame(width: 4, height: 4).tint(.orange).foregroundStyle(.green, .purple).environment(\.colorScheme, dark ? .dark : .light))
            return Pixels(try XCTUnwrap(r.uiImage)).at(2, 2)
        }
        for dark in [false, true] {
            func same(_ a: some ShapeStyle, _ b: UIColor, _ what: String) throws { XCTAssertEqual(try ink(a, dark), try ink(Color(uiColor: b), dark), what) }
            try same(.fill, .systemFill, "fill")
            try same(.fill.secondary, .secondarySystemFill, "the second fill")
            try same(.fill.quaternary, .quaternarySystemFill, "the fourth fill")
            try same(.background.secondary, .secondarySystemBackground, "the second ground")
            try same(.fill.quaternary.secondary, .secondarySystemFill, "a level is said once")
            try same(.background.opacity(0.5).secondary, .secondarySystemBackground.withAlphaComponent(0.5), "the second ground, half gone")
            try same(.background.quaternary, dark ? .systemGray4 : .systemGray6, "the fourth ground")
            try same(.placeholder, .systemPurple, "a hint is the second of the words")
            try same(.link, .link, "a link")
            try same(.windowBackground, .systemBackground, "a window")
            try same(.selection, .systemBlue, "what is chosen, whatever the tint")
            try same(.foreground.secondary, .systemPurple, "the second of two that were said")
            try same(.foreground.quaternary, .systemPurple, "and the last one for all levels below")
            try same(.secondary, .systemPurple, "the same by itself")
            try same(HierarchicalShapeStyle.secondary.tertiary, .systemPurple, "and below itself")
            try same(Color.primary, .label, "the words' own colour")
            try same(Color.primary.secondary, .secondaryLabel, "with UIKit's levels")
            try same(Color.secondary.secondary, .secondaryLabel, "which aren't counted twice")
            try same(Color.secondary.tertiary, .tertiaryLabel, "the third")
            try same(Color(uiColor: .label).secondary, .label.withAlphaComponent(0.5), "where a colour of UIKit's gets paler")
            try same(.placeholder, .systemPurple, "a hint is of the second level")
            try same(Color.red.secondary, .systemRed.withAlphaComponent(0.5), "a level below a colour")
        }
    }
    /// What a `Text` says of its own level is a paler first style, where anything else takes the second of two.
    func testWordsPaleByThemselves() throws {
        func ink(_ v: some View) throws -> [UInt8] {
            let p = Pixels(try XCTUnwrap(ImageRenderer(content: v.font(.system(size: 80, weight: .black)).frame(width: 60, height: 60).foregroundStyle(.green, .purple)).uiImage)); return p.at(30, 30)
        }
        func alike(_ a: [UInt8], _ b: UIColor, _ what: String) throws { XCTAssertEqual(a, try ink(Rectangle().fill(Color(uiColor: b))), what) }
        try alike(ink(Text("I").foregroundStyle(.secondary)), .systemGreen.withAlphaComponent(0.5), "said to the words")
        try alike(ink(Text("I").foregroundStyle(.placeholder)), .systemGreen.withAlphaComponent(0.5), "a hint too")
        try alike(ink(Text("I").foregroundStyle(.primary)), .systemGreen, "the first")
        try alike(ink(Rectangle().fill(.secondary)), .systemPurple, "a shape")
    }
    func testAListOfCards() {
        for dark in [false, true] {
            show(List(0..<3) { i in HStack(spacing: 0) { Text("Row \(i)"); Rectangle().fill(.secondary).frame(width: 10, height: 10); Rectangle().fill(Color.secondary).frame(width: 10, height: 10) }.frame(width: 300, alignment: .trailing) }, dark: dark)
            let p = screen()
            check(p, 321, 123, dark ? [142, 142, 143] : [127, 127, 127], "the second level of words in a row: a half of the first")
            check(p, 331, 123, dark ? [152, 152, 159] : [138, 138, 142], "and that of the colour")
            check(p, 5, 300, dark ? [0, 0, 0] : [242, 242, 247], "the ground")
            check(p, 200, 125, dark ? [28, 28, 30] : [255, 255, 255], "a card")
        }
    }
    /// A bar over a list: a hard edge is there before anything has gone under it, any other isn't.
    func testAHardEdgeIsThereFromTheBeginning() {
        for hard in [true, false] {
            show(NavigationStack { List(0..<40) { Text("Row \($0)") }.navigationTitle("Title").navigationBarTitleDisplayMode(.inline).scrollEdgeEffectStyle(hard ? .hard : .automatic, for: .all) }, dark: false)
            let p = screen()
            // Apple's is 251, 251, 255 there.
            XCTAssertTrue(zip(p.at(20, 100), hard ? [251, 251, 255] : [242, 242, 247]).allSatisfy { abs(Int($0) - $1) <= 2 }, "under the title")
            check(p, 20, 120, [242, 242, 247], "below the bar")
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
