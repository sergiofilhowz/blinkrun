@testable import App
import SwiftUI
@_spi(Fingers) import UIKit
import XCTest

/// Whole screens: a view in a window, what it keeps, where its parts are.
@MainActor final class ScreenTests: XCTestCase {
    private var window: UIWindow?
    override func tearDown() { window?.isHidden = true; window = nil; super.tearDown() }

    /// In a window without a scene, whose controller keeps 54 points clear at the top: 746 are left.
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
        XCTAssertEqual(place("a"), CGRect(x: 10, y: 64, width: 100, height: 50))
    }
    func testAFrameOffersTheRoomItTurnedOutToHave() {
        struct Asks: Layout {
            let size: CGSize, seen: Seen
            final class Seen { var last: ProposedViewSize? }
            func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize { size }
            func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) { seen.last = proposal }
        }
        func offered(_ size: CGSize, _ v: (AnyLayout) -> some View) -> ProposedViewSize? {
            let seen = Asks.Seen()
            show(v(AnyLayout(Asks(size: size, seen: seen))).frame(width: 300, height: 300))
            return seen.last
        }
        let tall = CGSize(width: 100, height: 400), low = CGSize(width: 40, height: 20)
        XCTAssertEqual(offered(tall) { all in all { Color.red }.frame(maxHeight: 50).fixedSize() }, ProposedViewSize(width: nil, height: 50))
        XCTAssertEqual(offered(low) { all in all { Color.red }.frame(maxHeight: 50).fixedSize() }, ProposedViewSize(width: nil, height: nil))
        XCTAssertEqual(offered(low) { all in all { Color.red }.frame(minHeight: 50).fixedSize() }, ProposedViewSize(width: nil, height: 50))
        XCTAssertEqual(offered(low) { all in all { Color.red }.frame(maxHeight: 50) }, ProposedViewSize(width: 40, height: 50))
        XCTAssertEqual(offered(tall) { all in all { Color.red }.frame(height: 50) }, ProposedViewSize(width: 300, height: 50))
    }
    func testALineOverAPartOfARowStands() {
        var line = CGSize.zero
        show(HStack { Text("a").overlay { Divider().onGeometryChange(for: CGSize.self, of: \.size) { line = $0 } } }.frame(height: 40))
        XCTAssertLessThan(line.width, 1)
        XCTAssertGreaterThan(line.height, 10)
    }
    func testAStackSharesWhatIsLeft() {
        show(HStack(spacing: 10) { Mark(name: "a").frame(width: 50); Mark(name: "b"); Mark(name: "c") }.frame(width: 300, height: 40))
        XCTAssertEqual(place("a"), CGRect(x: 50, y: 407, width: 50, height: 40))
        XCTAssertEqual(place("b"), CGRect(x: 110, y: 407, width: 115, height: 40))
        XCTAssertEqual(place("c"), CGRect(x: 235, y: 407, width: 115, height: 40))
    }
    func testASpacerPushes() {
        show(VStack(spacing: 0) { Mark(name: "a").frame(width: 20, height: 20); Spacer(); Mark(name: "b").frame(height: 30) })
        XCTAssertEqual(place("a"), CGRect(x: 190, y: 54, width: 20, height: 20))
        XCTAssertEqual(place("b"), CGRect(x: 0, y: 770, width: 400, height: 30))
    }
    func testAnOverlayAndABackground() {
        show(Color.clear.frame(width: 100, height: 100).overlay(alignment: .bottomTrailing) { Mark(name: "a").frame(width: 10, height: 10) }.background { Mark(name: "b").padding(-5) })
        XCTAssertEqual(place("a"), CGRect(x: 240, y: 467, width: 10, height: 10))
        XCTAssertEqual(place("b"), CGRect(x: 145, y: 372, width: 110, height: 110))
    }

    /// A slider is as high as its thumb in a list, and a little higher in a form.
    func testASliderInARow() {
        show(List { Slider(value: .constant(0.5)).background(Mark(name: "a")) })
        XCTAssertEqual(place("a")?.height, 22)
        show(Form { Slider(value: .constant(0.5)).background(Mark(name: "b")) })
        XCTAssertEqual(place("b")?.height, 31)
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
        XCTAssertEqual(place("y")?.minY, 427)
        let was = window.flatMap { $0.rootViewController?.view.subviews.first { $0.accessibilityIdentifier == "y" } }
        m.on = true; m.names = ["y", "z"]
        settle()
        XCTAssertEqual(place("on")?.minY, 402)
        XCTAssertEqual(place("y")?.minY, 412)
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
        XCTAssertEqual(place("a"), CGRect(x: 0, y: 327, width: 200, height: 40))
        XCTAssertEqual(seen, 200)
    }
    func testAScrollViewShowsARow() throws {
        var proxy: ScrollViewProxy?
        show(ScrollViewReader { p in ScrollView { LazyVStack(spacing: 0) { ForEach(0..<100, id: \.self) { Mark(name: "\($0)").frame(height: 50) } } }.onAppear { proxy = p } })
        let scroll = try XCTUnwrap(first(UIScrollView.self))
        XCTAssertEqual(scroll.contentSize.height, 5000)
        proxy?.scrollTo(50, anchor: .top)
        settle()
        XCTAssertEqual(scroll.contentOffset.y, 2500 - 54)
        XCTAssertEqual(place("50")?.minY, 54)
    }
    /// What a stack's first screen asks for as it comes: a list goes there, a lazy stack has no size yet.
    func testAListGoesToARowAsItComes() throws {
        struct Screen<C: View>: View { @ViewBuilder let what: C; var body: some View { NavigationStack { ScrollViewReader { p in what.onAppear { p.scrollTo(12, anchor: .top) } } } } }
        show(Screen { List(0..<40) { Text("Row \($0)").id($0) } })
        XCTAssertEqual(try XCTUnwrap(first(UIScrollView.self)).contentOffset.y > 300, true)
        show(Screen { ScrollView { LazyVStack { ForEach(0..<40) { Text("Row \($0)").id($0).frame(height: 50) } } } })
        XCTAssertEqual(try XCTUnwrap(first(UIScrollView.self)).contentOffset.y < 0, true)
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
    /// A view is asked for its body again only when what it was given isn't the same. (Apple's asks also for an `any` or an array that is
    /// made anew, which can't be seen.)
    func testAViewGivenTheSameIsNotAskedAgain() {
        final class Count { var n = 0 }
        struct Dog: Animal { var name = "Rex" }
        struct Inner: View { let pet: any Animal, tag: (any Animal)?, words: [String], count: Count; var body: some View { count.n += 1; return Text(pet.name) } }
        struct Outer: View { let count: Count, hand: Hand; @State private var n = 0; @State private var dog = Dog(); var body: some View { hand.set = { n += $0 }; hand.name = { dog.name = $0 }; return VStack { Text("\(n)"); Inner(pet: dog, tag: nil, words: ["a"], count: count) } } }
        final class Hand { var set: ((Int) -> Void)?, name: ((String) -> Void)? }
        let count = Count(), hand = Hand()
        show(Outer(count: count, hand: hand))
        XCTAssertEqual(count.n, 1)
        hand.set?(1); settle()
        XCTAssertEqual(count.n, 1)
        hand.name?("Bob"); settle()
        XCTAssertEqual(count.n, 2)
    }

    // MARK: Fingers and VoiceOver

    private func tap(_ p: CGPoint, taps: Int = 1) { let f = Finger(p, in: window!, taps: taps); f.down(); f.up() }
    func testAButtonIsPressed() {
        var count = 0
        show(VStack(spacing: 0) { Button("Buy") { count += 1 }.frame(height: 40); Button("Sell") { count += 10 }.disabled(true).frame(height: 40) })
        tap(CGPoint(x: 200, y: 407))
        XCTAssertEqual(count, 1)
        tap(CGPoint(x: 200, y: 447))
        XCTAssertEqual(count, 1)
        let f = Finger(CGPoint(x: 200, y: 407), in: window!)
        f.down(); f.move(to: CGPoint(x: 200, y: 700)); f.up()
        XCTAssertEqual(count, 1)
    }
    /// A button over another that is off once it was pressed: a second press of it isn't one of what is under it.
    func testAButtonThatIsOffKeepsAPressFromWhatIsUnderIt() {
        @Observable @MainActor final class Said { var isStopping = false; @ObservationIgnored var stops = 0; @ObservationIgnored var opens = 0 }
        struct Look: ButtonStyle { func makeBody(configuration: Configuration) -> some View { configuration.label.opacity(configuration.isPressed ? 0.5 : 1) } }
        struct Tile: View {
            let said: Said
            var body: some View {
                Color.gray.frame(width: 200, height: 60).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading).contentShape(RoundedRectangle(cornerRadius: 8))
                    .modifier(Press { said.opens += 1 }).accessibilityElement(children: .ignore).accessibilityLabel("Tile")
                    .overlay(alignment: .topTrailing) {
                        ZStack { if said.isStopping { Circle().trim(from: 0, to: 0.5).stroke(.red).frame(width: 12, height: 12) } else { Color.red.frame(width: 9, height: 9) } }.frame(width: 36, height: 36).contentShape(Rectangle())
                            .modifier(Press { said.stops += 1; said.isStopping = true }).accessibilityElement(children: .ignore).accessibilityLabel("Stop").disabled(said.isStopping).padding(.top, 4)
                    }
                    .frame(width: 200, height: 60)
            }
        }
        struct Press: ViewModifier {
            let f: () -> Void
            func body(content: Content) -> some View { Button(action: f) { content.contentShape(Rectangle()) }.buttonStyle(Look()).disabled(false) }
        }
        let said = Said()
        show(Tile(said: said))
        let middle = CGPoint(x: 200 + 100 - 18, y: 427 - 30 + 22)
        for _ in 0..<2 { tap(middle); RunLoop.main.run(until: Date() + 0.25) }
        XCTAssertEqual(said.stops, 1)
        XCTAssertEqual(said.opens, 0)
        // In the label of one, it is that one's.
        var log: [String] = []
        show(Button { log.append("out") } label: { Color.gray.frame(width: 200, height: 60).overlay { Button { log.append("in") } label: { Color.red.frame(width: 60, height: 40) }.disabled(true) } })
        tap(CGPoint(x: 200, y: 427))
        show(Color.gray.frame(width: 200, height: 60).onTapGesture { log.append("under") }.overlay { Button { log.append("over") } label: { Color.red.frame(width: 60, height: 40) }.disabled(true) })
        tap(CGPoint(x: 200, y: 427))
        tap(CGPoint(x: 130, y: 427))
        XCTAssertEqual(log, ["out", "under"])
    }
    func testTheInnerTapWinsAndADragIsFollowed() {
        var log: [String] = []
        show(Color.red.frame(width: 100, height: 100).onTapGesture { log.append("in") }.frame(maxWidth: .infinity, maxHeight: .infinity).contentShape(Rectangle()).onTapGesture { log.append("out") }
            .gesture(DragGesture().onChanged { log.append("\(Int($0.translation.width))") }.onEnded { _ in log.append("end") }))
        tap(CGPoint(x: 200, y: 400)); tap(CGPoint(x: 10, y: 70))
        XCTAssertEqual(log, ["in", "out"])
        log = []
        let f = Finger(CGPoint(x: 10, y: 70), in: window!)
        f.down(); f.move(to: CGPoint(x: 15, y: 70)); f.move(to: CGPoint(x: 70, y: 70)); f.up()
        XCTAssertEqual(log, ["60", "end"])
    }
    func testAFingerScrolls() throws {
        var taps = 0
        show(ScrollView { VStack(spacing: 0) { ForEach(0..<100, id: \.self) { n in Button("\(n)") { taps += 1 }.frame(maxWidth: .infinity).frame(height: 50) } } })
        // So short that it isn't thrown, however long this computer takes. It counts from where the finger was when it had gone ten points.
        let f = Finger(CGPoint(x: 200, y: 425), in: window!), t = ProcessInfo.processInfo.systemUptime
        f.down(at: t); f.move(to: CGPoint(x: 200, y: 400), at: t + 0.01); f.move(to: CGPoint(x: 200, y: 300), at: t + 0.02); f.up(at: t + 0.02)
        XCTAssertEqual(try XCTUnwrap(first(UIScrollView.self)).contentOffset.y, 100 - 54)
        XCTAssertEqual(taps, 0)
        settle()
        tap(CGPoint(x: 200, y: 425))
        XCTAssertEqual(taps, 1)
    }
    func testAPressThatLasts() async throws {
        var log: [String] = []
        show(Color.blue.onLongPressGesture(minimumDuration: 0.05) { log.append("long") }.onTapGesture { log.append("tap") })
        let f = Finger(CGPoint(x: 200, y: 400), in: window!)
        f.down()
        try await Task.sleep(for: .milliseconds(120))
        f.up()
        XCTAssertEqual(log, ["long"])
        tap(CGPoint(x: 200, y: 400))
        XCTAssertEqual(log, ["long", "tap"])
    }
    /// A tap inside has the finger until it can't be one, however soon the press around it would be happy.
    func testATapInsideGoesBeforeAPress() async throws {
        var log: [String] = []
        show(Color.blue.onTapGesture { log.append("tap") }.onLongPressGesture(minimumDuration: 0.05) { log.append("long") })
        let f = Finger(CGPoint(x: 200, y: 400), in: window!)
        f.down()
        try await Task.sleep(for: .milliseconds(120))
        f.up()
        XCTAssertEqual(log, ["tap"])
    }
    /// An app's own `==` may leave something out: what it leaves out is shown all the same.
    func testWhatIsEqualOnlyByNameIsShownAgain() {
        struct Row: Equatable { let id: Int; var name: String; static func == (a: Row, b: Row) -> Bool { a.id == b.id } }
        final class Seen { var all: [String: String] = [:], set: ((String) -> Void)?, keep: ((String) -> Void)? }
        struct One: View { let row: Row, seen: Seen; var body: some View { seen.all["one"] = row.name; return Text(row.name) } }
        struct Many: View { let rows: [Row], seen: Seen; var body: some View { seen.all["many"] = rows[0].name; return Text(rows[0].name) } }
        struct Outer: View {
            let seen: Seen
            @State private var name = "Rex"
            @State private var kept = Row(id: 1, name: "Rex")
            var body: some View {
                seen.set = { name = $0 }; seen.keep = { kept.name = $0 }; seen.all["kept"] = kept.name
                return VStack { Text(kept.name); One(row: Row(id: 1, name: name), seen: seen); Many(rows: [Row(id: 1, name: name)], seen: seen) }
            }
        }
        let seen = Seen()
        show(Outer(seen: seen))
        seen.set?("Bob"); seen.keep?("Tom"); settle()
        XCTAssertEqual(seen.all, ["one": "Bob", "many": "Bob", "kept": "Tom"])
    }

    func testVoiceOverFindsAndPresses() throws {
        var bought = 0
        struct Screen: View { let buy: () -> Void; @State private var on = false; var body: some View { VStack { Text("Basket").accessibilityAddTraits(.isHeader); Button(action: buy) { Label("Buy", systemImage: "cart") }; Toggle("Express", isOn: $on); Text("secret").accessibilityHidden(true) } } }
        let view = show(Screen { bought += 1 })
        func all() -> [NSObject] { view.accessibilityElements as? [NSObject] ?? [] }
        XCTAssertEqual(all().map { $0.accessibilityLabel }, ["Basket", "Buy", "Express"])
        XCTAssertEqual(all()[0].accessibilityTraits, [.staticText, .header])
        XCTAssertEqual(all()[1].accessibilityTraits, .button)
        XCTAssertTrue(all()[1].accessibilityActivate())
        XCTAssertEqual(bought, 1)
        XCTAssertEqual(all()[2].accessibilityValue, "0")
        XCTAssertTrue(all()[2].accessibilityActivate())
        XCTAssertEqual(all()[2].accessibilityValue, "1")
    }
    func testFocusGoesBothWays() throws {
        final class Hand { var set: ((String?) -> Void)?, now: String? }
        struct Screen: View { let hand: Hand; @State private var a = ""; @State private var b = ""; @FocusState private var at: String?; var body: some View { hand.set = { at = $0 }; return VStack { TextField("a", text: $a).focused($at, equals: "a"); TextField("b", text: $b).focused($at, equals: "b") }.onChange(of: at) { hand.now = at } } }
        let hand = Hand()
        show(Screen(hand: hand))
        var fields: [UITextField] = []
        func look(_ v: UIView) { if let f = v as? UITextField { fields.append(f) }; v.subviews.forEach(look) }
        look(window!)
        XCTAssertEqual(fields.count, 2)
        hand.set?("b"); settle()
        XCTAssertTrue(fields[1].isFirstResponder)
        tap(fields[0].convert(CGPoint(x: 5, y: 5), to: nil)); settle()
        XCTAssertTrue(fields[0].isFirstResponder)
        XCTAssertEqual(hand.now, "a")
        hand.set?(nil); settle()
        XCTAssertFalse(fields[0].isFirstResponder)
    }
    func testAPlaceIsToldOfTheOutermostViewToo() {
        final class Told { var all: [CGRect] = [] }
        let told = Told()
        show(Color.red.frame(width: 50, height: 20).onGeometryChange(for: CGRect.self, of: { $0.frame(in: .global) }) { told.all.append($0) })
        XCTAssertEqual(told.all, [CGRect(x: 175, y: 417, width: 50, height: 20)])
    }
    func testFromTheRight() {
        show(HStack(spacing: 0) {
            Mark(name: "a").frame(width: 50, height: 20)
            Mark(name: "b").frame(width: 70, height: 20).padding(.leading, 10)
            Mark(name: "c").frame(width: 20, height: 20).offset(x: 5)
        }.frame(width: 300, alignment: .leading).frame(width: 400, height: 800).environment(\.layoutDirection, .rightToLeft))
        XCTAssertEqual(place("a"), CGRect(x: 300, y: 417, width: 50, height: 20))
        XCTAssertEqual(place("b"), CGRect(x: 220, y: 417, width: 70, height: 20))
        XCTAssertEqual(place("c"), CGRect(x: 195, y: 417, width: 20, height: 20))
    }

    /// An asynchronous test turns the loop from within the main queue, which then gives nothing more to do until the test goes on.
    func testAScreenIsLaidOutWhileTheMainQueueIsBusy() async {
        struct Wide: View {
            @State private var wide: CGFloat = 0
            var body: some View { Color.red.onGeometryChange(for: CGFloat.self, of: { $0.size.width }) { wide = $0 }.overlay { if wide > 0 { Mark(name: "late").frame(width: wide / 2, height: 10) } } }
        }
        let w = UIWindow(frame: CGRect(x: 0, y: 0, width: 200, height: 40))
        w.rootViewController = UIHostingController(rootView: Wide())
        w.isHidden = false
        window = w
        RunLoop.main.run(until: Date().addingTimeInterval(0.2))
        XCTAssertEqual(place("late")?.width, 100)
    }

    private final class Made { nonisolated(unsafe) static var count = 0; let n: Int; init() { Made.count += 1; n = Made.count } }
    private struct One: View { let k: Int; @State private var made = Made(); var body: some View { Text("\(k) \(made.n)") } }
    private struct Ones: View { let k: Int; var body: some View { One(k: k); One(k: k) } }
    func testAStateIsMadeOnceTheViewShows() {
        _ = One(k: 0)
        XCTAssertEqual(Made.count, 0)
        let v = show(Ones(k: 1))
        XCTAssertEqual(Made.count, 2)
        (window?.rootViewController as! UIHostingController<Ones>).rootView = Ones(k: 2)
        v.layoutIfNeeded()
        XCTAssertEqual(Made.count, 2)
    }

    func testWhatAScrollViewShowsOfAView() throws {
        final class Told { var seen: CGRect?, at: CGRect? }
        let told = Told()
        show(ScrollView {
            VStack(spacing: 0) {
                Color.red.frame(height: 500)
                Color.blue.frame(height: 700).onGeometryChange(for: [CGRect?].self, of: { [$0.bounds(of: .scrollView), $0.frame(in: .scrollView)] }) { (told.seen, told.at) = ($0[0], $0[1]) }
            }
        }.frame(width: 400, height: 300))
        XCTAssertEqual(told.seen, CGRect(x: 0, y: -500, width: 400, height: 300))
        XCTAssertEqual(told.at, CGRect(x: 0, y: 500, width: 400, height: 700))
        try XCTUnwrap(first(UIScrollView.self)).contentOffset.y = 600; settle()
        XCTAssertEqual(told.seen, CGRect(x: 0, y: 100, width: 400, height: 300))
        XCTAssertEqual(told.at, CGRect(x: 0, y: -100, width: 400, height: 700))
    }

    // MARK: The app itself

    func testTheAppIsOpenBehindTheTests() throws {
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.first as? UIWindowScene)
        let window = try XCTUnwrap(scene.windows.first { $0.rootViewController != nil && $0 !== self.window })
        XCTAssertFalse(window.isHidden)
        XCTAssertEqual(window.bounds.size, UIScreen.main.bounds.size)
        window.layoutIfNeeded()
        XCTAssertFalse((window.rootViewController?.view.accessibilityElements ?? []).isEmpty, "its first screen shows")
    }

    // MARK: Lazy

    func testALazyStackMakesOnlyWhatShows() throws {
        final class Log { var made: Set<Int> = [], shown: Set<Int> = [], at: Int?, go: ((Int) -> Void)?, set: ((Int?) -> Void)? }
        struct Row: View { let n: Int, log: Log; var body: some View { log.made.insert(n); return Text("\(n)").frame(height: n % 2 == 0 ? 40 : 60).onAppear { log.shown.insert(n) }.onDisappear { log.shown.remove(n) } } }
        struct Screen: View {
            let log: Log
            @State private var at: Int?
            var body: some View {
                log.set = { at = $0 }
                return ScrollViewReader { p in
                    ScrollView { LazyVStack(spacing: 0) { ForEach(0..<1000, id: \.self) { Row(n: $0, log: log) } }.scrollTargetLayout() }
                        .scrollPosition(id: $at, anchor: .top).onAppear { log.go = { p.scrollTo($0, anchor: .top) } }.onChange(of: at) { log.at = at }
                }
            }
        }
        let log = Log()
        show(Screen(log: log))
        let scroll = try XCTUnwrap(first(UIScrollView.self)), tall = scroll.bounds.height
        XCTAssertLessThan(log.made.count, 40)
        XCTAssertTrue(log.shown.isSuperset(of: Set(0..<10)))
        XCTAssertEqual(scroll.contentSize.height, 50_000, accuracy: 5_000)
        log.go?(500); settle()
        XCTAssertTrue(log.shown.contains(500))
        XCTAssertFalse(log.shown.contains(0))
        XCTAssertLessThan(log.made.count, 120)
        log.set?(200); settle()
        XCTAssertTrue(log.shown.contains(200))
        XCTAssertFalse(log.shown.contains(500))
        // Where the app itself sends it, the binding keeps what it says: only a finger changes that.
        scroll.contentOffset.y += 100; settle()
        XCTAssertEqual(log.at, 200)
        XCTAssertGreaterThan(tall, 0)
    }
    /// Those out of sight have their room, one by one, and so does what stands between them; a view they have once they show.
    func testThousandsAreWhereTheyWouldBe() throws {
        final class Log { var made = 0, came: [Int] = [], went: [Int] = [], go: ((Int) -> Void)?, cut: (() -> Void)? }
        struct Row: View { let n: Int, log: Log; var body: some View { log.made += 1; return Text("\(n)").frame(width: 50, height: 50).onAppear { log.came.append(n) }.onDisappear { log.went.append(n) } } }
        struct Screen<V: View>: View {
            let log: Log
            @State private var all = Array(0..<20_000)
            @ViewBuilder let around: (ForEach<[Int], Int, Row>) -> V
            var body: some View {
                log.cut = { all.removeSubrange(15_001...15_003) }
                return ScrollViewReader { p in around(ForEach(all, id: \.self) { Row(n: $0, log: log) }).onAppear { log.go = { p.scrollTo($0, anchor: .topLeading) } } }
            }
        }
        func check<V: View>(_ what: String, _ whole: CGSize, _ at: CGPoint?, @ViewBuilder _ around: @escaping (ForEach<[Int], Int, Row>) -> V) throws {
            let log = Log()
            show(Screen(log: log, around: around)); settle()
            let scroll = try XCTUnwrap(first(UIScrollView.self)), across = whole.height == 0
            XCTAssertEqual(across ? scroll.contentSize.width : scroll.contentSize.height, across ? whole.width : whole.height, accuracy: 0.01, what)
            log.go?(15_000); settle()
            if let at { XCTAssertEqual(across ? scroll.contentOffset.x : scroll.contentOffset.y + scroll.adjustedContentInset.top, across ? at.x : at.y, accuracy: 0.34, what) }
            XCTAssertTrue(log.came.contains(15_000), what)
            XCTAssertLessThan(log.made, 90, what)
            log.went = []
            log.cut?(); settle()
            XCTAssertEqual(log.went, [15_003, 15_002, 15_001], what)
        }
        // Gone beyond what nobody has seen it counts one gap more: measured with the usual 8, not yet with others or across.
        try check("a stack", CGSize(width: 0, height: 20_000 * 57 - 7), CGPoint(x: 0, y: 15_000 * 57 + 7)) { rows in ScrollView { LazyVStack(spacing: 7) { rows } } }
        // The 20 points above count among those that the others are taken for: twice at first with the first row, and then three times with the fifteen in sight.
        try check("between others", CGSize(width: 0, height: (20 + 15 * 50 + 19_986 * (70 + 3 * 770) / 50 as CGFloat).rounded(.up)), nil) { rows in ScrollView { LazyVStack(spacing: 0) { Color.red.frame(height: 20); Section { rows } footer: { Color.red.frame(height: 30) } } } }
        try check("with room around each", CGSize(width: 0, height: 20_000 * 60), CGPoint(x: 0, y: 15_000 * 60 + 5)) { rows in ScrollView { LazyVStack(spacing: 0) { rows.padding(.vertical, 5) } } }
        try check("across", CGSize(width: 20_000 * 51 - 1, height: 0), CGPoint(x: 15_000 * 51 + 1, y: 0)) { rows in ScrollView(.horizontal) { LazyHStack(spacing: 1) { rows } } }
        // In a list those that nobody has seen are 52 high.
        try check("a list", CGSize(width: 0, height: 20_000 * 52 + 14 * 4), nil) { rows in List { rows.onDelete { _ in }.listRowInsets(EdgeInsets(top: 2, leading: 0, bottom: 4, trailing: 0)) }.listStyle(.plain) }
        try check("a list with room between rows", CGSize(width: 0, height: 20_000 * 56 + 9 * 28 - 4 + 55), nil) { rows in List { rows }.listRowSpacing(4) }
    }
    /// A step costs what those in sight cost, and not what all cost or all that were in sight: how often a name is asked for, a row made and put in its place says so on any machine.
    func testAStepCostsNoMoreWhereThereAreMore() throws {
        final class Log { var names = 0, made = 0, put = 0, sized = 0, one: (() -> Void)?; var all: Int { names + made + put }; func now() { (names, made, put, sized) = (0, 0, 0, 0) } }
        struct Item: Identifiable { let n: Int, log: Log; var more = 0; var id: Int { log.names += 1; return n } }
        struct Counts: Layout {
            let log: Log
            func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize { log.sized += 1; return subviews[0].sizeThatFits(proposal) }
            func placeSubviews(in r: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) { log.put += 1; subviews[0].place(at: r.origin, proposal: proposal) }
        }
        struct Row: View { let item: Item; var body: some View { item.log.made += 1; return Counts(log: item.log) { Color.red.frame(width: 50, height: 50 + CGFloat(item.more)) } } }
        struct Screen<V: View>: View {
            let log: Log
            @State var all: [Item]
            @ViewBuilder let around: (ForEach<[Item], Int, Row>) -> V
            var body: some View { log.one = { all[30].more += 1 }; return around(ForEach(all) { Row(item: $0) }) }
        }
        /// What 20 steps cost, the same after 60 screens more, and a change of one row
        func cost<V: View>(_ n: Int, _ around: @escaping (ForEach<[Item], Int, Row>) -> V) throws -> [Int] {
            let log = Log()
            show(Screen(log: log, all: (0..<n).map { Item(n: $0, log: log) }, around: around)); settle()
            let scroll = try XCTUnwrap(first(UIScrollView.self)), across = scroll.contentSize.width > scroll.contentSize.height
            func steps(_ k: Int, _ by: CGFloat) -> Int { log.now(); for _ in 0..<k { if across { scroll.contentOffset.x += by } else { scroll.contentOffset.y += by }; settle() }; return log.all }
            _ = steps(3, 200)
            let first = steps(20, 50)
            _ = steps(60, 700)
            let later = steps(20, 50)
            log.now(); log.one?(); settle()
            return [first, later, log.all, log.sized]
        }
        func check<V: View>(_ what: String, @ViewBuilder _ around: @escaping (ForEach<[Item], Int, Row>) -> V) throws {
            let few = try cost(6_000, around), many = try cost(60_000, around)
            for (a, b) in zip(few, many) { XCTAssertLessThanOrEqual(b, a + a / 10 + 10, "\(what): \(few) with 6000, \(many) with 60000") }
            XCTAssertLessThanOrEqual(many[1], many[0] + many[0] / 4 + 10, "\(what): \(many), more where more were in sight")
            // That row is far away by now: those that show are as large as they were, and nobody asks them.
            XCTAssertLessThanOrEqual(many[3], 2, what)
        }
        try check("a list") { rows in List { rows } }
        try check("a plain list with something around each") { rows in List { rows.onDelete { _ in }.listRowBackground(Color.yellow) }.listStyle(.plain) }
        try check("a stack") { rows in ScrollView { LazyVStack { Text("Top"); rows } } }
        try check("across") { rows in ScrollView(.horizontal) { LazyHStack(spacing: 3) { rows.padding(2) } } }
        try check("a grid") { rows in ScrollView { LazyVGrid(columns: [GridItem(), GridItem(), GridItem()]) { rows } } }
        try check("a section in a grid") { rows in ScrollView { LazyVGrid(columns: [GridItem(.adaptive(minimum: 80))]) { Section { rows } header: { Text("Head") } } } }
    }

    // MARK: Keys, and what comes over

    func testKeysGoToWhoHasTheFocus() throws {
        var log: [String] = []
        struct Screen: View {
            let log: (String) -> Void
            @State private var text = ""
            @FocusState private var at: Int?
            var body: some View {
                VStack {
                    TextField("Name", text: $text).focused($at, equals: 0).onKeyPress(.downArrow) { log("down"); return .handled }.onKeyPress(keys: ["q"]) { _ in log("q"); return .handled }
                    Color.red.frame(width: 40, height: 40).focusable().focused($at, equals: 1).onKeyPress(phases: .all) { log("red \($0.phase == .down ? "down" : "up")"); return .handled }
                    Button("Save") { log("saved") }.keyboardShortcut("s")
                    Button("Red") { at = 1 }.frame(height: 30)
                }
                .onAppear { at = 0 }
                .onChange(of: text) { log(text) }
            }
        }
        let view = show(Screen { log.append($0) })
        window!.type(.keyboardA, "a"); settle()
        window!.type(.keyboardQ, "q"); settle()
        window!.type(.keyboardDownArrow); settle()
        window!.type(.keyboardDeleteOrBackspace); settle()
        window!.type(.keyboardS, "s", holding: .command); settle()
        // The first letter of a text is large, by a key too.
        XCTAssertEqual(log, ["A", "q", "down", "", "saved"])
        log = []
        let red = (view.accessibilityElements as? [NSObject])?.first { $0.accessibilityLabel == "Red" }
        XCTAssertEqual(red?.accessibilityActivate(), true); settle()
        window!.type(.keyboardX, "x"); settle()
        XCTAssertEqual(log, ["red down", "red up"])
    }
    func testASheetComesAndGoes() throws {
        final class Hand { var set: ((Bool) -> Void)?, gone = 0, seen: [String] = [] }
        struct Inside: View { @Environment(\.dismiss) private var dismiss; let hand: Hand; var body: some View { Button("Done") { dismiss() }.onAppear { hand.seen.append("in") }.onDisappear { hand.seen.append("out") } } }
        struct Screen: View { let hand: Hand; @State private var on = false; var body: some View { hand.set = { on = $0 }; return Text("Under").sheet(isPresented: $on, onDismiss: { hand.gone += 1 }) { Inside(hand: hand) } } }
        let hand = Hand()
        show(Screen(hand: hand))
        let root = try XCTUnwrap(window?.rootViewController)
        XCTAssertNil(root.presentedViewController)
        hand.set?(true); settle()
        let sheet = try XCTUnwrap(root.presentedViewController)
        RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.6))
        XCTAssertEqual(hand.seen, ["in"])
        let done = (sheet.view.accessibilityElements as? [NSObject])?.first
        XCTAssertEqual(done?.accessibilityLabel, "Done")
        XCTAssertEqual(done?.accessibilityActivate(), true); settle()
        // It is there until it is under the screen.
        XCTAssertTrue(root.presentedViewController === sheet)
        XCTAssertEqual(hand.gone, 0)
        RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.6))
        XCTAssertNil(root.presentedViewController)
        XCTAssertEqual(hand.gone, 1)
        XCTAssertEqual(hand.seen, ["in", "out"])
    }
    func testAnAlertHasItsButtons() throws {
        final class Hand { var set: ((Bool) -> Void)?, now = false, did: [String] = [] }
        struct Screen: View {
            let hand: Hand
            @State private var on = false
            var body: some View {
                hand.set = { on = $0 }; hand.now = on
                return Text("Under").alert("Delete it?", isPresented: $on) { Button("Delete", role: .destructive) { hand.did.append("delete") }; Button("Keep", role: .cancel) {} } message: { Text("It can't come back.") }
            }
        }
        let hand = Hand()
        show(Screen(hand: hand))
        hand.set?(true); settle()
        let alert = try XCTUnwrap(window?.rootViewController?.presentedViewController as? UIAlertController)
        XCTAssertEqual(alert.title, "Delete it?")
        XCTAssertEqual(alert.message, "It can't come back.")
        XCTAssertEqual(alert.actions.map(\.title), ["Delete", "Keep"])
        XCTAssertEqual(alert.actions.map(\.style), [.destructive, .cancel])
    }
    private func first<V: UIView>(_ kind: V.Type) -> V? { func find(_ v: UIView) -> V? { if let f = v as? V { return f }; for s in v.subviews { if let f = find(s) { return f } }; return nil }; return window.flatMap(find) }

    /// A canvas is asked what it draws once it is in its place, and again when something that it read is another.
    func testACanvasIsAskedWhatItDraws() {
        @Observable final class Level { var now = 1 }
        final class Seen { var sizes: [CGSize] = [], levels: [Int] = [], label = CGSize.zero }
        struct Screen: View {
            let level: Level, seen: Seen
            var body: some View {
                Canvas { ctx, size in
                    seen.sizes.append(size)
                    seen.levels.append(level.now)
                    let t = ctx.resolve(Text("Label").font(.system(size: 20)))
                    seen.label = t.measure(in: size)
                    ctx.fill(Path(CGRect(origin: .zero, size: size)), with: .color(.red))
                    ctx.draw(t, at: .zero)
                }
                .frame(width: 120, height: 40)
            }
        }
        let level = Level(), seen = Seen(), window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 800))
        window.rootViewController = UIHostingController(rootView: Screen(level: level, seen: seen))
        XCTAssertEqual(seen.sizes, [])
        window.isHidden = false
        window.layoutIfNeeded()
        XCTAssertEqual(seen.sizes, [CGSize(width: 120, height: 40)])
        XCTAssertGreaterThan(seen.label.width, 30)
        XCTAssertGreaterThan(seen.label.height, 20)
        level.now = 2
        RunLoop.main.run(until: Date() + 0.1)
        XCTAssertEqual(seen.levels, [1, 2])
        window.isHidden = true
    }

    /// What shows nothing hasn't appeared: it does once there is something in it.
    func testNothingDoesNotAppear() {
        final class Out { var said: [String] = [], more: () -> Void = {} }
        struct Rows: View {
            let out: Out
            @State private var names: [String] = []
            var body: some View {
                VStack {
                    ForEach(names, id: \.self) { Text($0) }.onAppear { out.said.append("rows") }.onDisappear { out.said.append("no rows") }
                    EmptyView().onAppear { out.said.append("empty") }
                    Color.clear.onAppear { out.said.append("clear"); out.more = { names = names.isEmpty ? ["one"] : [] } }
                }
            }
        }
        let out = Out()
        show(Rows(out: out))
        XCTAssertEqual(out.said, ["clear"])
        out.more(); settle()
        XCTAssertEqual(out.said, ["clear", "rows"])
        out.more(); settle()
        XCTAssertEqual(out.said, ["clear", "rows", "no rows"])
    }

    /// What is under something that scrolls, and the one of several that fits, is read as well.
    func testAllThatShowsIsRead() throws {
        struct Fits: View {
            var words = ["Stop", "Restart"]
            var body: some View {
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 8) { ForEach(words, id: \.self) { w in Button(w) {}.frame(minWidth: 130) } }
                    VStack(spacing: 8) { ForEach(words, id: \.self) { w in Button(w) {} } }
                }
            }
        }
        struct Panel: View {
            var body: some View {
                VStack(spacing: 0) {
                    ScrollView { Text("Its versions") }
                    Fits().onAppear {}.padding(.top, 16)
                }
                .accessibilityElement(children: .contain).accessibilityIdentifier("panel")
            }
        }
        func names(_ o: NSObject) -> [String] { o.isAccessibilityElement ? [o.accessibilityLabel ?? "?"] : (o.accessibilityElements as? [NSObject] ?? (o as? UIView)?.subviews ?? []).flatMap(names) }
        XCTAssertEqual(names(show(Fits())), ["Stop", "Restart"])
        let group = try XCTUnwrap(show(HStack { Button("Mute") {}; Button("End") {} }.accessibilityElement(children: .contain).accessibilityLabel("The call")).accessibilityElements?.first as? NSObject)
        XCTAssertEqual(names(group), ["Mute", "End"], "a group's name is its own")
        XCTAssertEqual(group.accessibilityLabel, "The call")
        XCTAssertEqual(names(show(Panel())), ["Its versions", "Stop", "Restart"])
        XCTAssertEqual(names(show(ScrollView { Fits() })), ["Stop", "Restart"])
        XCTAssertEqual(names(show(GeometryReader { g in Button("\(Int(g.size.width)) wide") {} })), ["400 wide"])
    }

    /// A shape has the fingers that come down on it, its line only those on the line, and one finger presses one button: the innermost.
    func testAFingerIsForWhatIsThere() throws {
        final class Out { var said: [String] = [] }
        let out = Out()
        let view = show(Button { out.said.append("card") } label: {
            Button { out.said.append("open") } label: { Text("Open").frame(width: 100, height: 60).contentShape(Rectangle()) }
                .frame(width: 300, height: 300)
                .background { Rectangle().fill(.white) }
                .overlay { RoundedRectangle(cornerRadius: 12).strokeBorder(.gray, lineWidth: 1) }
        }.buttonStyle(.plain))
        // It is in the middle of 400 by 800.
        tap(CGPoint(x: 200, y: 400))
        tap(CGPoint(x: 80, y: 300))
        XCTAssertEqual(out.said, ["open", "card"])
        let card = try XCTUnwrap(view.accessibilityElements?.first as? NSObject), inner = try XCTUnwrap(card.accessibilityCustomActions?.first)
        XCTAssertEqual(inner.name, "Open", "the button in it is an action of it")
        XCTAssertEqual(inner.actionHandler?(inner), true)
        XCTAssertEqual(out.said, ["open", "card", "open"])
        _ = show(Color.red.frame(width: 200, height: 200).contentShape(Circle()).onTapGesture { out.said.append("round") })
        tap(CGPoint(x: 105, y: 305))
        XCTAssertEqual(out.said.count, 3, "a corner is out of the circle")
        tap(CGPoint(x: 200, y: 400))
        XCTAssertEqual(out.said.last, "round")
    }

    /// What a binding names stays in sight as those before it go.
    func testWhatIsNamedStaysInSight() throws {
        final class Out { var drop: () -> Void = {} }
        struct Pages: View {
            let out: Out
            @State private var page: Int? = 3
            @State private var all = [1, 2, 3]
            var body: some View {
                ScrollView(.horizontal) {
                    LazyHStack(spacing: 0) { ForEach(all, id: \.self) { Text("\($0)").containerRelativeFrame(.horizontal) } }.scrollTargetLayout()
                }
                .scrollPosition(id: $page)
                .onAppear { out.drop = { all.removeFirst() } }
            }
        }
        func find(_ v: UIView) -> UIScrollView? { (v as? UIScrollView) ?? v.subviews.lazy.compactMap(find).first }
        let out = Out(), scroll = try XCTUnwrap(find(show(Pages(out: out))))
        RunLoop.main.run(until: Date() + 0.05)
        XCTAssertEqual(scroll.contentOffset.x, 800, accuracy: 0.5)
        out.drop()
        RunLoop.main.run(until: Date() + 0.05)
        XCTAssertEqual(scroll.contentOffset.x, 400, accuracy: 0.5)
    }

    /// Told to scroll with an animation it is on its way for a while, and the end is told once it is there.
    func testItScrollsAlongAnAnimation() throws {
        final class Out { var go: (Animation?) -> Void = { _ in }; var ended = 0 }
        struct Screen: View {
            let out: Out
            @State private var page: Int? = 0
            var body: some View {
                ScrollView(.horizontal) {
                    LazyHStack(spacing: 0) { ForEach(0..<9, id: \.self) { Text("\($0)").containerRelativeFrame(.horizontal) } }.scrollTargetLayout()
                }
                .scrollPosition(id: $page)
                .onAppear { out.go = { a in withAnimation(a) { page = 3 } completion: { out.ended += 1 } } }
            }
        }
        for a in [Animation.easeInOut(duration: 0.3), nil] {
            let out = Out(), v = show(Screen(out: out))
            func find(_ v: UIView) -> UIScrollView? { (v as? UIScrollView) ?? v.subviews.lazy.compactMap(find).first }
            let scroll = try XCTUnwrap(find(v))
            var seen: Set<CGFloat> = []
            out.go(a)
            let began = Date()
            while Date().timeIntervalSince(began) < 0.6 { RunLoop.main.run(until: Date() + 0.01); seen.insert(scroll.contentOffset.x) }
            XCTAssertEqual(scroll.contentOffset.x, 1200, accuracy: 0.5)
            XCTAssertEqual(out.ended, 1)
            if a == nil { XCTAssertLessThan(seen.count, 3) } else { XCTAssertGreaterThan(seen.count, 5) }
        }
    }
}

private protocol Animal { var name: String { get } }
