import Combine
import CoreTransferable
import Observation
@_spi(Modules) import SwiftUI
@_spi(Modules) import UIKit
import UniformTypeIdentifiers
import XCTest

private struct CountKey: ContainerValueKey { static var defaultValue: Int { -1 } }
private struct NoteKey: TransactionKey { static var defaultValue: String { "" } }
extension ContainerValues { fileprivate var count: Int { get { self[CountKey.self] } set { self[CountKey.self] = newValue } } }
extension Transaction { fileprivate var note: String { get { self[NoteKey.self] } set { self[NoteKey.self] = newValue } } }

/// Names of SwiftUI that few say, and what they do.
@MainActor final class LesserTests: XCTestCase {
    private final class Heard { var all: [String] = [], set: (Int) -> Void = { _ in } }
    @Observable final class Model { var n = 0 }
    private var window: UIWindow!
    override func setUp() async throws { window = UIWindow.ofThePhone(); window.isHidden = false }
    override func tearDown() async throws { window.isHidden = true }
    private func show(_ v: some View) { window.rootViewController = UIHostingController(rootView: v); settle() }
    private func settle(_ s: Double = 0.1) { window.layoutIfNeeded(); RunLoop.main.run(until: Date() + s); window.layoutIfNeeded() }
    private func find(_ name: String) -> CGRect? {
        func look(_ o: NSObject) -> CGRect? {
            if o.accessibilityLabel == name, o.accessibilityFrame.width > 0 { return o.accessibilityFrame }
            return (((o as? UIView)?.subviews ?? []) + (o.accessibilityElements ?? [])).lazy.compactMap { ($0 as? NSObject).flatMap(look) }.first
        }
        window.layoutIfNeeded()
        return look(window)
    }

    func testWhatIsSaidAround() {
        struct Says: View {
            let to: (EnvironmentValues) -> Void
            @Environment(\.self) private var e
            var body: some View { let _ = to(e); Color.clear }
        }
        struct Style: ButtonStyle { let to: (EnvironmentValues) -> Void; func makeBody(configuration: Configuration) -> some View { Says(to: to) } }
        var plain: EnvironmentValues?, said: EnvironmentValues?, button: EnvironmentValues?, link: EnvironmentValues?
        show(VStack {
            Says { plain = $0 }
            Says { said = $0 }.imageScale(.small).allowsTightening(true).autocorrectionDisabled().backgroundStyle(.red).contentTransition(.opacity).lineHeight(.loose).materialActiveAppearance(.active)
            Button("a") {}.buttonStyle(Style { button = $0 }).keyboardShortcut(.defaultAction).buttonRepeatBehavior(.enabled)
            Says { link = $0 }.navigationLinkIndicatorVisibility(.hidden)
        })
        XCTAssertEqual(plain?.imageScale, .medium)
        XCTAssertEqual(plain?.allowsTightening, false)
        XCTAssertEqual(plain?.autocorrectionDisabled, false)
        XCTAssertNil(plain?.backgroundStyle)
        XCTAssertNil(plain?.lineHeight)
        XCTAssertNil(plain?.keyboardShortcut)
        XCTAssertEqual(plain?.materialActiveAppearance, .automatic)
        XCTAssertEqual(plain?.buttonRepeatBehavior, .automatic)
        XCTAssertEqual(plain?.navigationLinkIndicatorVisibility, .automatic)
        XCTAssertEqual(said?.imageScale, .small)
        XCTAssertEqual(said?.allowsTightening, true)
        XCTAssertEqual(said?.autocorrectionDisabled, true)
        XCTAssertNotNil(said?.backgroundStyle)
        XCTAssertEqual(said?.contentTransition, .opacity)
        XCTAssertEqual(said?.lineHeight, .loose)
        XCTAssertEqual(said?.materialActiveAppearance, .active)
        XCTAssertEqual(button?.keyboardShortcut, .defaultAction)
        XCTAssertEqual(button?.buttonRepeatBehavior, .enabled)
        XCTAssertEqual(link?.navigationLinkIndicatorVisibility, .hidden)
        var e = EnvironmentValues()
        e.imageScale = .large; e.backgroundStyle = AnyShapeStyle(.blue); e.lineHeight = .tight
        XCTAssertEqual(e.imageScale, .large)
        XCTAssertNotNil(e.backgroundStyle)
        XCTAssertEqual(e.lineHeight, .tight)
    }

    func testAWayBackInSpace() {
        var t = ProjectionTransform()
        (t.m11, t.m12, t.m13, t.m21, t.m22, t.m23, t.m31, t.m32, t.m33) = (2, 1, 0, 0, 4, 0.5, 10, 20, 1)
        let one = t.concatenating(t.inverted())
        for (a, b) in zip([one.m11, one.m12, one.m13, one.m21, one.m22, one.m23, one.m31, one.m32, one.m33], [1, 0, 0, 0, 1, 0, 0, 0, 1] as [CGFloat]) { XCTAssertEqual(a, b, accuracy: 1e-12) }
        XCTAssertEqual(ProjectionTransform(CGAffineTransform(translationX: 3, y: 4)).concatenating(ProjectionTransform(CGAffineTransform(scaleX: 2, y: 5))), ProjectionTransform(CGAffineTransform(translationX: 3, y: 4).concatenating(CGAffineTransform(scaleX: 2, y: 5))))
        var flat = ProjectionTransform(CGAffineTransform(scaleX: 0, y: 1))
        XCTAssertFalse(flat.invert())
        XCTAssertEqual(flat, ProjectionTransform(CGAffineTransform(scaleX: 0, y: 1)))
    }

    func testCornersByName() {
        let r = RectangleCornerRadii(topLeading: 1, bottomLeading: 2, bottomTrailing: 3, topTrailing: 4)
        XCTAssertEqual(Edge.Corner.allCases.map { r[$0] }, [1, 4, 2, 3])
        XCTAssertEqual(RoundedRectangularShapeCorners.fixed(5)[.bottomTrailing], .fixed(5))
        XCTAssertEqual(RoundedRectangularShapeCorners.concentric[.topLeading], .concentric)
        XCTAssertEqual(RoundedRectangularShapeCorners.concentric(minimum: .fixed(4))[.topLeading], .concentric(minimum: .fixed(4)))
    }

    /// What can be done with a section is a row each after its others, in front of its footer.
    func testWhatASectionCanDo() throws {
        let h = Heard()
        show(List { Section { Text("Row") } header: { Text("Head") } footer: { Text("Foot") }.sectionActions { Button("Add") { h.all.append("add") }; Button("Clear") {} } })
        let all = try ["Row", "Add", "Clear", "Foot"].map { try XCTUnwrap(find($0), $0).midY }
        XCTAssertEqual(all, all.sorted())
        XCTAssertGreaterThan(all[1] - all[0], 40)
        struct Parts<C: View>: View {
            @ViewBuilder let content: C
            var body: some View { VStack { ForEach(sections: content) { s in HStack { s.header; Group(subviews: s.actions) { a in Text("\(s.content.count) and \(a.count)"); if a.count > 1 { a[1...] } } } } } }
        }
        show(Parts { Section("One") { Text("a"); Text("b") }.sectionActions { Button("First") {}; Button("Second") {} }; Section("Two") { Text("c") } })
        XCTAssertNotNil(find("2 and 2"))
        XCTAssertNotNil(find("1 and 0"))
        XCTAssertNil(find("First"))
        XCTAssertNotNil(find("Second"))
    }

    /// What an app puts where a title is goes before the words of `navigationTitle`.
    func testWhatStandsForATitle() {
        for large in [true, false] {
            show(NavigationStack { List(0..<50, id: \.self) { Text("Row \($0)") }.navigationTitle("Words").navigationBarTitleDisplayMode(large ? .large : .inline)
                .toolbar { ToolbarItem(placement: .largeTitle) { Text("Wide") }; ToolbarItem(placement: .title) { Text("Small") } } })
            XCTAssertNotNil(find(large ? "Wide" : "Small"))
            XCTAssertNil(find(large ? "Small" : "Wide"))
            XCTAssertNil(find("Words"))
        }
    }

    func testTheHourIsAPlaceOfAToolbar() throws {
        struct One: View { let seen: Visibility, scheme: ColorScheme?; var body: some View { NavigationStack { Color.red.toolbarVisibility(seen, for: .statusBar).toolbarColorScheme(scheme, for: .statusBar) } } }
        func says(_ v: One) throws -> (Bool, UIStatusBarStyle) { show(v); let c = try XCTUnwrap(window.rootViewController); return (c.prefersStatusBarHidden, c.preferredStatusBarStyle) }
        XCTAssertFalse(try says(One(seen: .automatic, scheme: nil)).0)
        XCTAssertTrue(try says(One(seen: .hidden, scheme: nil)).0)
        XCTAssertEqual(try says(One(seen: .visible, scheme: .dark)).1, .lightContent)
        XCTAssertEqual(try says(One(seen: .visible, scheme: .light)).1, .darkContent)
    }

    func testEffectsWithAMatrixAndABlend() throws {
        func picture(_ v: some View) throws -> Pixels { let r = ImageRenderer(content: v); return Pixels(try XCTUnwrap(r.uiImage)) }
        let moved = try picture(Color.red.frame(width: 20, height: 20).visualEffect { v, _ in v.transformEffect(CGAffineTransform(a: 0.5, b: 0, c: 0, d: 0.5, tx: 10, ty: 0)) })
        XCTAssertEqual(moved.at(5, 5)[3], 0)
        XCTAssertEqual(moved.at(15, 5)[3], 255)
        XCTAssertEqual(moved.at(15, 15)[3], 0)
        let mixed = try picture(ZStack { Color(red: 1, green: 1, blue: 0); Color(red: 0, green: 1, blue: 1).visualEffect { v, _ in v.blendMode(.multiply) } }.frame(width: 20, height: 20))
        XCTAssertEqual(mixed.at(10, 10).map { Int($0) }, [0, 255, 0, 255])
    }

    /// The modifier moves as it says, whoever changes it, and what is in it doesn't for that.
    func testAModifierThatMovesItself() throws {
        struct Wide: ViewModifier { let w: CGFloat; func body(content: Content) -> some View { content.frame(width: w, height: 20).accessibilityElement().accessibilityLabel(w < 150 || w == 300 ? "slow" : "fast") } }
        struct Screen: View {
            let on: Bool
            var body: some View { VStack { Color.red.modifier(Wide(w: on ? 300 : 100).animation(.linear(duration: 0.4))); Color.red.modifier(Wide(w: on ? 290 : 190).transaction { $0.animation = nil }) } }
        }
        let c = UIHostingController(rootView: Screen(on: false))
        window.rootViewController = c
        settle()
        withAnimation(.linear(duration: 0.4)) { c.rootView = Screen(on: true) }
        window.layoutIfNeeded()
        XCTAssertEqual(try XCTUnwrap(find("fast")).width, 290)
        settle(0.6)
        XCTAssertEqual(try XCTUnwrap(find("slow")).width, 300)
    }

    /// What a view of UIKit in it is told of the change that led there, and what `transaction` makes of it.
    func testWhatAViewOfUIKitIsToldOfAChange() {
        struct Kit: UIViewRepresentable {
            let n: Int, heard: Heard
            func makeUIView(context: Context) -> UIView { UIView() }
            func updateUIView(_ v: UIView, context: Context) { heard.all.append("\(n) \(context.transaction.animation == .linear(duration: 0.2)) \(context.transaction.disablesAnimations) \(context.transaction.note)"); context.animate { v.alpha = n == 1 ? 0.5 : 1 } completion: { heard.all.append("done \(n)") } }
        }
        struct Screen: View { @Binding var n: Int; let heard: Heard, changes: Bool; var body: some View { Kit(n: n, heard: heard).transaction { if changes { $0.note += "!"; $0.addAnimationCompletion { heard.all.append("end") } } } } }
        struct Holds: View { let heard: Heard, changes: Bool; @State var n = 0; var body: some View { let _ = heard.set = { n = $0 }; Screen(n: $n, heard: heard, changes: changes) } }
        let h = Heard()
        show(Holds(heard: h, changes: false))
        XCTAssertEqual(h.all, ["0 false false ", "done 0"])
        h.all = []
        var t = Transaction(animation: .linear(duration: 0.2))
        t.note = "why"
        withTransaction(t) { h.set(1) }
        settle(0.05)
        XCTAssertEqual(h.all, ["1 true false why"])
        settle(0.5)
        XCTAssertEqual(h.all.last, "done 1")
        h.all = []
        t.disablesAnimations = true
        withTransaction(t) { h.set(2) }
        settle(0.05)
        XCTAssertEqual(h.all.map { $0.suffix(9) }, [" true why", "done 2"])
        h.all = []
        show(Holds(heard: h, changes: true))
        h.all = []
        withTransaction(\.note, "so") { h.set(3) }
        settle(0.05)
        XCTAssertEqual(h.all, ["3 false false so!", "done 3", "end"])
    }

    func testAPictureThatTells() async throws {
        struct Shown: View { let m: Model; var body: some View { Text(String(repeating: "x", count: m.n + 1)) } }
        let m = Model(), r = ImageRenderer(content: Shown(m: m))
        var times = 0
        let c = r.objectWillChange.sink { times += 1 }
        defer { c.cancel() }
        let small = try XCTUnwrap(r.uiImage).size.width
        m.n += 1
        await arrives()
        XCTAssertEqual(times, 0)
        r.isObservationEnabled = true
        let more = try XCTUnwrap(r.uiImage).size.width
        XCTAssertGreaterThan(more, small)
        m.n += 1
        await arrives()
        XCTAssertEqual(times, 1)
        r.scale = 2
        XCTAssertEqual(times, 2)
    }

    /// A style of an app's own puts something around what the system makes.
    func testStylesOfOnesOwn() {
        struct Framed: NavigationSplitViewStyle { func makeBody(configuration: Configuration) -> some View { VStack { Text("Over"); BalancedNavigationSplitViewStyle().makeBody(configuration: configuration) } } }
        struct Noted: TableStyle { func makeBody(configuration: Configuration) -> some View { VStack { Text("Above"); InsetTableStyle().makeBody(configuration: configuration) } } }
        struct One: Identifiable { let id: Int }
        show(NavigationSplitView { Text("Side") } detail: { Text("Detail") }.navigationSplitViewStyle(Framed()))
        XCTAssertNotNil(find("Over"))
        XCTAssertNotNil(find("Side"))
        show(Table([One(id: 1)]) { TableColumn("Name") { Text("Cell \($0.id)") } }.tableStyle(Noted()))
        XCTAssertNotNil(find("Above"))
        XCTAssertNotNil(find("Cell 1"))
    }

    func testWhatALayoutReadsOfAView() {
        struct Counts: Layout {
            let heard: Heard
            func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize { heard.all = subviews.map { "\($0.containerValues.count)" }; return .zero }
            func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {}
        }
        let h = Heard()
        show(Counts(heard: h) { Text("a").containerValue(\.count, 3); Text("b"); Group { Text("c"); Text("d") }.containerValue(\.count, 5) })
        XCTAssertEqual(h.all, ["3", "-1", "5", "5"])
    }

    /// The nine places of a view that an anchor names
    func testPlacesOfAView() {
        struct Key: PreferenceKey { static var defaultValue: [Anchor<CGPoint>] { [] }; static func reduce(value: inout [Anchor<CGPoint>], nextValue: () -> [Anchor<CGPoint>]) { value += nextValue() } }
        let all: [Anchor<CGPoint>.Source] = [.topLeading, .top, .topTrailing, .leading, .center, .trailing, .bottomLeading, .bottom, .bottomTrailing]
        var seen: [CGPoint] = []
        show(ZStack { ForEach(0..<9, id: \.self) { i in Color.red.frame(width: 20, height: 40).anchorPreference(key: Key.self, value: all[i]) { [$0] } } }
            .overlayPreferenceValue(Key.self) { a in GeometryReader { g in let _ = seen = a.map { g[$0] }; Color.clear } })
        XCTAssertEqual(seen, [(0, 0), (10, 0), (20, 0), (0, 20), (10, 20), (20, 20), (0, 40), (10, 40), (20, 40)].map { CGPoint(x: $0.0, y: $0.1) })
    }

    func testAColourBehindWhatACellHosts() throws {
        let v = UITableViewCell(frame: CGRect(x: 0, y: 0, width: 60, height: 60))
        v.contentConfiguration = UIHostingConfiguration { Color.clear.frame(height: 30) }.margins(.all, 0).background(Color.blue)
        window.rootViewController = UIViewController()
        window.rootViewController!.view.addSubview(v)
        settle()
        let p = Pixels(UIGraphicsImageRenderer(bounds: v.bounds).image { _ in v.drawHierarchy(in: v.bounds, afterScreenUpdates: true) })
        XCTAssertGreaterThan(p.at(30, 30)[2], 200)
        XCTAssertLessThan(p.at(30, 30)[0], 60)
    }
    private final class Places { var frames: [String: CGRect] = [:], points: [String: CGPoint] = [:] }
    private struct Spot: PreferenceKey { static let defaultValue: [Anchor<CGPoint>] = []; static func reduce(value: inout [Anchor<CGPoint>], nextValue: () -> [Anchor<CGPoint>]) { value += nextValue() } }
    /// A view that is drawn larger or turned says where it's seen; who looks from in it says where it was laid out.
    func testWhereSomethingTurnedIs() {
        let heard = Places()
        func told(_ n: String, _ s: CoordinateSpace = .global) -> some View { Color.red.frame(width: 60, height: 20).onGeometryChange(for: CGRect.self) { $0.frame(in: s) } action: { heard.frames[n] = $0 } }
        show(ZStack(alignment: .topLeading) {
            Color.clear
            told("twice").scaleEffect(2, anchor: .topLeading)
            told("upright").rotationEffect(.degrees(90)).offset(y: 100)
            told("from in it", .named("in")).coordinateSpace(.named("in")).scaleEffect(2)
            told("from out of it", .named("out")).scaleEffect(2).coordinateSpace(.named("out"))
            Color.red.frame(width: 60, height: 20).anchorPreference(key: Spot.self, value: .bottomTrailing) { [$0] }.rotationEffect(.degrees(90), anchor: .topLeading).offset(x: 200)
        }.overlayPreferenceValue(Spot.self) { all in GeometryReader { g in let _ = all.first.map { heard.points["corner"] = g[$0] }; Color.clear } }.ignoresSafeArea())
        XCTAssertEqual(heard.frames["twice"], CGRect(x: 0, y: 0, width: 120, height: 40))
        XCTAssertEqual(heard.frames["from in it"], CGRect(x: 0, y: 0, width: 60, height: 20))
        XCTAssertEqual(heard.frames["from out of it"], CGRect(x: -30, y: -10, width: 120, height: 40))
        let up = heard.frames["upright"] ?? .zero, corner = heard.points["corner"] ?? .zero
        for (a, b): (CGFloat, CGFloat) in [(up.minX, 20), (up.minY, 80), (up.width, 20), (up.height, 60), (corner.x, 180), (corner.y, 60)] { XCTAssertEqual(a, b, accuracy: 1e-9) }
    }
    /// An iPhone's numbers: of several sizes in a row the largest says how far the next row is.
    func testRowsOfSeveralSizesAreAsFarAsTheirLargest() {
        let heard = Places()
        func row(_ n: String, _ a: Font, _ b: Font) -> some View { HStack { Text("Word").font(a); Text("Word").font(b) }.onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { heard.frames[n] = $0 } }
        show(VStack { row("0", .caption2, .largeTitle); row("1", .caption, .title); row("2", .footnote, .title2); row("3", .title3, .subheadline); row("4", .callout, .headline) })
        let all = (0..<5).compactMap { heard.frames["\($0)"] }
        XCTAssertEqual(zip(all, all.dropFirst()).map { (($1.minY - $0.maxY) * 100).rounded() / 100 }, [0.67, 2, 1.33, 2])
    }
    final class Shared: ObservableObject { @Published var on = false; @Published var name = "a" }
    /// What is published by an object of the environment can be bound to.
    func testAnObjectOfTheEnvironmentThatIsBoundTo() throws {
        struct Page: View {
            @EnvironmentObject var shared: Shared
            var body: some View {
                Toggle("Switch", isOn: $shared.on)
                let w: EnvironmentObject<Shared>.Wrapper = $shared
                Button("Name") { w.name.wrappedValue += "b" }
                Text(shared.on ? "It is on" : "It is off")
            }
        }
        let m = Shared()
        show(VStack { Page() }.environmentObject(m))
        XCTAssertNotNil(find("It is off"))
        let b = try XCTUnwrap(find("Switch")), c = try XCTUnwrap(find("Name"))
        for p in [CGPoint(x: b.maxX - 30, y: b.midY), CGPoint(x: c.midX, y: c.midY)] { let f = Finger(p, in: window); f.down(); f.up(); settle(0.3) }
        XCTAssertTrue(m.on)
        XCTAssertEqual(m.name, "ab")
        XCTAssertNotNil(find("It is on"))
    }
    /// An iPhone's: the edges of a picture that is askew show their steps if it is said so.
    func testAPictureWithHardEdges() {
        let red = UIGraphicsImageRenderer(size: CGSize(width: 40, height: 40)).image { UIColor.red.setFill(); $0.fill(CGRect(x: 0, y: 0, width: 40, height: 40)) }
        func between(_ v: some View) -> Int {
            let r = ImageRenderer(content: v.rotationEffect(.degrees(20)).frame(width: 80, height: 80).background(.white)); r.scale = 2
            guard let i = r.uiImage else { return -1 }
            let p = Pixels(i)
            return (0..<80).reduce(0) { n, y in n + (0..<80).filter { x in (20..<235).contains(Int(p.at(CGFloat(x), CGFloat(y))[1])) }.count }
        }
        XCTAssertGreaterThan(between(Image(uiImage: red)), 30)
        XCTAssertEqual(between(Image(uiImage: red).antialiased(false)), 0)
        XCTAssertGreaterThan(between(Image(uiImage: red).antialiased(true)), 30)
    }
    func testWhatIsSaidOfThingsMade() async throws {
        struct Jump: CustomAnimation { func animate<V: VectorArithmetic>(value: V, time: TimeInterval, context: inout AnimationContext<V>) -> V? { time < 1 ? .zero : nil } }
        XCTAssertTrue(Animation(Jump()).base is Jump)
        XCTAssertFalse(Animation.linear(duration: 2).base is Jump)
        XCTAssertTrue(AnyScrollTargetBehavior(.paging).base is PagingScrollTargetBehavior)
        XCTAssertEqual(Capsule(style: .circular).style, .circular)
        var drag = DragGesture(minimumDistance: 3, coordinateSpace: .global), tap = SpatialTapGesture(count: 2, coordinateSpace: .named("a"))
        XCTAssertEqual(drag.coordinateSpace, .global)
        XCTAssertEqual(tap.coordinateSpace, .named("a"))
        XCTAssertEqual(tap.count, 2)
        (drag.coordinateSpace, tap.coordinateSpace) = (.named("b"), .local)
        XCTAssertEqual(drag.coordinateSpace, .named("b"))
        XCTAssertEqual(tap.coordinateSpace, .local)
        XCTAssertEqual(Edge.Corner.Set.top.union(.bottom), .all)
        XCTAssertEqual(Edge.Corner.Set.leading.intersection(.top), .topLeading)
        XCTAssertTrue(Edge.Corner.Set.none.isEmpty)
        XCTAssertEqual(ForEach([1, 2], id: \.self) { Text(verbatim: "\($0)") }.content(2), Text(verbatim: "2"))
        let paint = ImagePaint(image: Image(systemName: "star"), scale: 0.5)
        XCTAssertEqual(paint.sourceRect, CGRect(x: 0, y: 0, width: 1, height: 1))
        XCTAssertEqual(paint.scale, 0.5)
        let d = try await Color(red: 1, green: 0.5, blue: 0).exported(as: UTType(importedAs: "com.apple.uikit.color"))
        let back = try await Color(importing: d, contentType: nil)
        XCTAssertEqual(back.resolve(in: EnvironmentValues()).green, 0.5, accuracy: 0.01)
    }
    /// One that isn't there keeps nobody else from a tap, neither beside another nor before it.
    func testAGestureThatIsntThere() {
        var heard: [String] = []
        func tap(_ on: Bool, _ n: String) -> (some Gesture)? { on ? TapGesture().onEnded { heard.append(n) } : nil }
        show(VStack {
            Color.red.frame(width: 100, height: 100).contentShape(Rectangle()).gesture(tap(false, "none")).onTapGesture { heard.append("below") }.accessibilityIdentifier("a")
            Color.green.frame(width: 100, height: 100).gesture(tap(true, "there"))
            Color.blue.frame(width: 100, height: 100).gesture(ExclusiveGesture(tap(false, "first"), TapGesture().onEnded { heard.append("second") }))
            Color.black.frame(width: 100, height: 100).gesture(SimultaneousGesture(tap(false, "first"), TapGesture().onEnded { heard.append("beside") }))
        })
        let mid = window.bounds.midX, top = window.safeAreaInsets.top, all = (window.bounds.height + top - window.safeAreaInsets.bottom) / 2
        for k in 0 ..< 4 { let f = Finger(CGPoint(x: mid, y: all + (CGFloat(k) - 1.5) * 108), in: window); f.down(); f.up(); settle() }
        XCTAssertEqual(heard, ["below", "there", "second", "beside"])
    }
    /// Groups of what isn't a view, and items of a bar that come from a list
    func testGroupsOfOtherThings() {
        struct Commanding: Commands { let on: Bool; var body: some Commands { Group { if on { CommandMenu("One") { Text("1") } }; EmptyCommands() } } }
        struct Bar: ToolbarContent { let n: Int; var body: some ToolbarContent { ForEach(0 ..< n, id: \.self) { i in ToolbarItem(placement: .topBarTrailing) { Button("B\(i)") {} } } } }
        struct Named: CustomizableToolbarContent { var body: some CustomizableToolbarContent { ToolbarItem(id: "one", placement: .topBarLeading) { Button("One") {} } } }
        XCTAssertEqual(ToolbarItem(id: "one") { Text("1") }.id, "one")
        show(NavigationStack { Text("In").toolbar { Bar(n: 2); Named() } })
        for n in ["B0", "B1", "One"] { XCTAssertNotNil(find(n), n) }
    }
}

/// What a small value of SwiftUI's can be used as: in a dictionary, in a file, in order. What is written is a guess until Apple's has answered (`ios-stage-1-coded`).
@MainActor final class ConformingTests: XCTestCase {
    private func back<T: Codable & Equatable>(_ v: T, line: UInt = #line) throws { XCTAssertEqual(try JSONDecoder().decode([T].self, from: JSONEncoder().encode([v])), [v], line: line) }
    func testWhatCanBeWritten() throws {
        try back(Angle(degrees: 30)); try back(UnitPoint(x: 0.25, y: 2)); try back(HorizontalEdge.trailing); try back(VerticalEdge.bottom); try back(HorizontalDirection.trailing); try back(VerticalDirection.down)
        for s in Font.TextStyle.allCases { try back(s) }
        for s in [Text.DateStyle.time, .date, .relative, .offset, .timer] { try back(s) }
        try back(Color.ResolvedHDR(Color.Resolved(red: 1, green: 0.5, blue: 0.25), headroom: 2))
    }
    func testWhatComesBefore() {
        XCTAssertEqual([ControlSize.large, .mini, .regular].sorted(), [.mini, .regular, .large])
        XCTAssertEqual([ToolbarItemVisibilityPriority.high, .low, .automatic].sorted(), [.low, .automatic, .high])
        XCTAssertLessThan(SliderTick(1.0), SliderTick(2.0))
        XCTAssertEqual(AccessibilityHeadingLevel.h2.rawValue, 2)
        XCTAssertEqual(GraphicsContext.BlendMode(rawValue: GraphicsContext.BlendMode.multiply.rawValue), .multiply)
    }
    func testWhatIsTheSame() {
        XCTAssertEqual(GridItem(.fixed(3)), GridItem(.fixed(3))); XCTAssertNotEqual(GridItem(.fixed(3)), GridItem(.adaptive(minimum: 3)))
        typealias Both = SimultaneousGesture<TapGesture, SpatialTapGesture>
        XCTAssertEqual(ReorderDifference<Int, Int>.Destination(position: .before(3), collectionID: 1), .init(position: .before(3), collectionID: 1))
        XCTAssertEqual(Swift.Set([RectangleCornerInsets(), RectangleCornerInsets()]).count, 1)
        XCTAssertEqual("\(Axis.vertical) \(Edge.Corner.topLeading) \(ScrollPhase.idle) \(DragSession.Phase.ended(.copy))", "vertical topLeading idle ended with operation copy")
    }
    func testWhatMoves() {
        var i = EdgeInsets(top: 1, leading: 2, bottom: 3, trailing: 4); i.animatableData = (i.animatableData + EdgeInsets(top: 10, leading: 10, bottom: 10, trailing: 10).animatableData)
        XCTAssertEqual(i, EdgeInsets(top: 11, leading: 12, bottom: 13, trailing: 14))
        var c = RoundedRectangularShapeCorners.fixed(10); c.animatableData.scale(by: 0.5)
        XCTAssertEqual(c, .fixed(5))
        var m = ModifiedContent(content: Angle(degrees: 1), modifier: UnitPoint(x: 1, y: 2)); m.animatableData = .zero
        XCTAssertEqual(m, ModifiedContent(content: .zero, modifier: .zero))
    }
}
