@_spi(Fingers) @_spi(Modules) import UIKit
@_spi(Modules) import QuartzCore
import SwiftUI
import XCTest
@testable import App

/// Who has a finger, and until when.
@MainActor final class RoomTests: XCTestCase {
    private var window: UIWindow!
    override func setUp() async throws { window = .ofThePhone() }
    override func tearDown() async throws { window.isHidden = true }
    private func show(_ v: some View) { window.rootViewController = UIHostingController(rootView: v); window.makeKeyAndVisible(); window.layoutIfNeeded() }
    private func wait(_ s: Double) { RunLoop.main.run(until: Date(timeIntervalSinceNow: s)) }

    private func picture() -> Data { UIGraphicsImageRenderer(bounds: window.bounds).pngData { _ in window.drawHierarchy(in: window.bounds, afterScreenUpdates: true) } }
    /// What is beside a change is neither asked for nor measured again, though what goes down to it was said again: what it looks
    /// like, what it does, and where a value is that it may change.
    func testWhatIsBesideAChangeStays() {
        final class Count { var asked = 0, measured = 0 }
        struct Sized: Layout {
            let count: Count
            func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize { count.measured += 1; return subviews[0].sizeThatFits(proposal) }
            func placeSubviews(in r: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) { subviews[0].place(at: r.origin, proposal: proposal) }
        }
        struct Beside: View {
            let count: Count
            @Binding var on: Bool
            var body: some View { let _ = count.asked += 1; Sized(count: count) { Text("One") } }
        }
        struct Both: View {
            let n: Int, count: Count
            @State private var on = false
            var body: some View { VStack { Text(verbatim: "\(n)").frame(width: 100); Beside(count: count, on: $on).environment(\.lineLimit, 2).font(.body).onSubmit {} }.fixedSize() }
        }
        let count = Count(), c = UIHostingController(rootView: Both(n: 0, count: count))
        window.rootViewController = c
        window.makeKeyAndVisible()
        window.layoutIfNeeded()
        let was = count.measured
        XCTAssertEqual(count.asked, 1)
        for n in 1...5 { c.rootView = Both(n: n, count: count); window.layoutIfNeeded() }
        XCTAssertEqual(count.asked, 1)
        XCTAssertEqual(count.measured, was)
    }
    /// On an iPhone `defaultFocus` gives nobody the focus, as measured on Apple's: no keyboard comes by it.
    func testADefaultFocusAsksForNoKeyboard() {
        final class Seen { var at: [Int?] = [] }
        struct Form: View {
            let seen: Seen
            @State private var text = ""
            @FocusState private var at: Int?
            var body: some View {
                TextField("Name", text: $text).focused($at, equals: 1).defaultFocus($at, 1, priority: .userInitiated).onChange(of: at) { seen.at.append(at) }
                Button("Write") { at = 1 }
            }
        }
        let seen = Seen(), c = UIHostingController(rootView: Form(seen: seen))
        window.rootViewController = c
        window.makeKeyAndVisible()
        window.layoutIfNeeded()
        RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.3))
        XCTAssertTrue(seen.at.isEmpty)
    }
    /// What ignores the safe area goes under the edges that it touches, and begins there. All as measured on Apple's.
    func testOnlyATouchedEdgeIsIgnored() {
        var at = CGRect.zero
        func place(_ v: some View) -> CGRect {
            window.rootViewController = UIHostingController(rootView: v)
            window.makeKeyAndVisible()
            window.layoutIfNeeded()
            return at
        }
        func high(_ h: CGFloat, _ e: Edge.Set = .all) -> some View { Color.red.frame(width: 402, height: h).onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { at = $0 }.ignoresSafeArea(edges: e) }
        // The safe part goes from 62 to 840, and one that touches neither end of it stays in its middle.
        XCTAssertEqual(place(high(100)).minY, 401)
        XCTAssertEqual(place(high(800)).minY, 0)
        XCTAssertEqual(place(high(900)).minY, 0)
        XCTAssertEqual(place(high(1000)).minY, -49)
        XCTAssertEqual(place(high(778, .top)).minY, 0)
        XCTAssertEqual(place(high(778, .bottom)).minY, 96)
        XCTAssertEqual(place(high(874, .bottom)).minY, 14)
        XCTAssertEqual(place(VStack(spacing: 0) { high(100); Spacer(minLength: 0) }).minY, 0)
        XCTAssertEqual(place(VStack(spacing: 0) { Spacer(minLength: 0); high(100) }).minY, 740)
        let wide = place(Color.red.aspectRatio(0.5, contentMode: .fit).onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { at = $0 }.ignoresSafeArea())
        XCTAssertEqual(wide, CGRect(x: 6.5, y: 0, width: 402, height: 804))
    }
    /// A view that leaves its window stays as it was, and the app hears nothing of it. In another window it has the edges of that one.
    func testAViewOutOfAWindowKeepsItsRoom() {
        var said: [CGRect] = []
        let c = UIHostingController(rootView: Color.red.onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { said.append($0) })
        window.rootViewController = c
        window.makeKeyAndVisible()
        window.layoutIfNeeded()
        let whole = CGRect(x: 0, y: 62, width: 402, height: 778)
        XCTAssertEqual(said, [whole])
        window.rootViewController = UIViewController()
        window.layoutIfNeeded()
        c.view.setNeedsLayout()
        c.view.layoutIfNeeded()
        XCTAssertEqual(said, [whole])
        // Back where it was there is nothing new.
        window.rootViewController = c
        window.layoutIfNeeded()
        XCTAssertEqual(said, [whole])
        // Another one that doesn't reach the bottom of the screen has only the edge at the top.
        window.rootViewController = UIViewController()
        let low = UIWindow(frame: CGRect(x: 0, y: 0, width: 402, height: 500))
        low.windowScene = window.windowScene
        low.rootViewController = c
        low.isHidden = false
        low.layoutIfNeeded()
        XCTAssertEqual(said.last, CGRect(x: 0, y: 62, width: 402, height: 500 - low.safeAreaInsets.top - low.safeAreaInsets.bottom))
        XCTAssertEqual(said.count, 2)
        low.isHidden = true
    }
    private final class Page: UIViewController {
        var name = "", told: (String) -> Void = { _ in }
        private func say(_ s: String) { told("\(name) \(s)" + (isBeingPresented ? " as it comes" : isBeingDismissed ? " as it goes" : "")) }
        override func viewWillAppear(_ a: Bool) { super.viewWillAppear(a); say("will appear") }
        override func viewDidAppear(_ a: Bool) { super.viewDidAppear(a); say("did appear") }
        override func viewWillDisappear(_ a: Bool) { super.viewWillDisappear(a); say("will disappear") }
        override func viewDidDisappear(_ a: Bool) { super.viewDidDisappear(a); say("did disappear") }
    }
    /// What goes over a screen and away again tells all of them in this order, and waits for what is on its way.
    func testOneScreenOverAnother() {
        var log: [String] = []
        func page(_ n: String, _ s: UIModalPresentationStyle = .automatic) -> Page { let p = Page(); (p.name, p.told, p.modalPresentationStyle) = (n, { log.append($0) }, s); return p }
        func wait(_ t: Double) { RunLoop.main.run(until: Date(timeIntervalSinceNow: t)) }
        let root = page("root"), inner = page("inner"), a = page("a", .fullScreen), b = page("b")
        window.rootViewController = root
        root.addChild(inner); root.view.addSubview(inner.view); inner.didMove(toParent: root)
        window.makeKeyAndVisible()
        wait(0.1)
        log = []
        // All that it is in is under it, and it is there for both of them.
        inner.present(a, animated: false) { log.append("there") }
        XCTAssertEqual(log, [])
        XCTAssertTrue(root.presentedViewController === a && inner.presentedViewController === a && a.presentingViewController === root)
        wait(0.1)
        XCTAssertEqual(log, ["root will disappear", "inner will disappear", "a will appear as it comes", "a did appear as it comes", "root did disappear", "inner did disappear", "there"])
        log = []
        a.present(b, animated: true)
        root.dismiss(animated: true) { log.append("gone") }
        // It comes all the way, and then both go.
        XCTAssertTrue(b.isBeingPresented && !a.isBeingDismissed)
        wait(1.3)
        XCTAssertEqual(log, ["b will appear as it comes", "b did appear as it comes", "b will disappear as it goes", "a will disappear as it goes", "root will appear", "inner will appear", "b did disappear as it goes", "root did appear", "inner did appear", "a did disappear as it goes", "gone"])
        XCTAssertTrue(root.presentedViewController == nil && a.presentedViewController == nil && b.view.window == nil && a.view.window == nil)
        log = []
        root.present(a, animated: false); wait(0.1)
        root.dismiss(animated: true); root.present(b, animated: false)
        XCTAssertTrue(root.presentedViewController === a && a.isBeingDismissed)
        wait(1)
        XCTAssertTrue(root.presentedViewController === b)
        window.isHidden = true
        XCTAssertEqual(log.last, "b did appear as it comes")
    }
    /// Once it has come it lies where it belongs, and not where its spring is when that is told to stop.
    func testASheetThatHasComeIsInItsPlace() {
        window.rootViewController = UIViewController()
        window.makeKeyAndVisible()
        window.layoutIfNeeded()
        window.rootViewController!.present(UIHostingController(rootView: Color(red: 1, green: 0, blue: 0).ignoresSafeArea()), animated: true)
        RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.05))
        Frame.stands = CACurrentMediaTime() + 0.6
        defer { Frame.stands = nil; window.isHidden = true }
        let f = UIGraphicsImageRendererFormat()
        f.scale = 3
        let p = Pixels(UIGraphicsImageRenderer(size: CGSize(width: 402, height: 80), format: f).image { _ in window.drawHierarchy(in: window.bounds, afterScreenUpdates: false) })
        XCTAssertEqual(p.at(201, 62.1).prefix(3), [255, 0, 0])
        XCTAssertNotEqual(p.at(201, 61.9).prefix(3), [255, 0, 0])
    }
    /// The app takes a sheet away while a finger pulls it: the finger has nothing any more, and the sheet goes all the same.
    func testASheetGoesAwayUnderAFinger() {
        window.rootViewController = UIViewController()
        window.makeKeyAndVisible()
        window.layoutIfNeeded()
        let before = window.subviews.count
        window.rootViewController!.present(UIHostingController(rootView: Color.red), animated: false)
        window.layoutIfNeeded()
        let f = Finger(CGPoint(x: 200, y: 300), in: window)
        f.down()
        for i in 1...4 { f.move(to: CGPoint(x: 200, y: 300 + 15 * i)) }
        window.rootViewController!.dismiss(animated: true)
        for i in 5...40 { f.move(to: CGPoint(x: 200, y: 300 + 8 * i)); RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.02)) }
        f.up()
        XCTAssertNil(window.rootViewController!.presentedViewController)
        XCTAssertEqual(window.subviews.count, before)
    }
    /// The finger keeps what it has touched, and whoever listens to it, when the whole screen is another one.
    func testAScreenGoesAwayUnderAFinger() {
        let rows = List { ForEach(0..<30, id: \.self) { n in Text("row \(n)").swipeActions { Button("Go") {} } } }, words = Binding.constant("some words")
        let all: [(AnyView, CGPoint, CGFloat)] = [
            (AnyView(rows), CGPoint(x: 300, y: 300), -6), (AnyView(rows), CGPoint(x: 300, y: 300), 0),
            (AnyView(DatePicker("", selection: .constant(Date())).datePickerStyle(.wheel)), CGPoint(x: 201, y: 451), 0),
            (AnyView(TextEditor(text: words)), CGPoint(x: 60, y: 90), 0), (AnyView(Slider(value: .constant(0.5))), CGPoint(x: 201, y: 451), -6),
        ]
        for (v, at, across) in all {
            autoreleasepool { show(v) }
            let f = Finger(at, in: window)
            func move(_ i: Int) { f.move(to: CGPoint(x: at.x + across * CGFloat(i), y: at.y + (across == 0 ? 6 : 0) * CGFloat(i))); RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.01)) }
            f.down()
            for i in 1...4 { move(i) }
            window.rootViewController = UIViewController()
            window.layoutIfNeeded()
            for i in 5...8 { move(i) }
            f.up()
        }
    }
    /// The row of tabs is as dark as the tab that shows says, and then its tab has no tint.
    func testATabSaysHowDarkItsRowIs() {
        func look(_ dark: Binding<Bool>) -> some View {
            TabView {
                Tab("One", systemImage: "star") { Color.white.toolbarColorScheme(dark.wrappedValue ? .dark : nil, for: .tabBar) }
                Tab("Two", systemImage: "heart") { Color.white }
            }
        }
        struct Both: View { @State var dark = false; let look: (Binding<Bool>) -> AnyView; let give: (Binding<Bool>) -> Void; var body: some View { let _ = give($dark); look($dark) } }
        var dark: Binding<Bool>?
        show(Both(look: { AnyView(look($0)) }, give: { dark = $0 }).environment(\.colorScheme, .light))
        func ground() -> UInt8 { Pixels(UIGraphicsImageRenderer(bounds: window.bounds).image { _ in window.drawHierarchy(in: window.bounds, afterScreenUpdates: true) }).at(window.bounds.midX + 80, window.bounds.maxY - 52)[0] }
        XCTAssertGreaterThan(ground(), 240)
        dark?.wrappedValue = true
        window.layoutIfNeeded()
        XCTAssertEqual(Int(ground()), 185, accuracy: 12)
    }

    private final class Seen { var pressed: [Bool] = [], fired = 0 }
    private struct Dims: ButtonStyle {
        let seen: Seen
        func makeBody(configuration c: Configuration) -> some View { Dimmed(c: c, seen: seen) }
        struct Dimmed: View {
            let c: ButtonStyleConfiguration, seen: Seen
            var body: some View {
                c.label.overlay(Color.black.opacity(c.isPressed ? 0.5 : 0).allowsHitTesting(false)).animation(.easeOut(duration: 0.1), value: c.isPressed)
                    .onChange(of: c.isPressed) { _, now in seen.pressed.append(now) }
            }
        }
    }
    func testARowLetsGoOnceTheListMoves() {
        let seen = Seen()
        show(ScrollView { VStack(spacing: 0) { ForEach(0..<40) { n in Button { seen.fired += 1 } label: { Text("Row \(n)").frame(maxWidth: .infinity, minHeight: 50).contentShape(.rect) }.buttonStyle(Dims(seen: seen)) } } }.scrollIndicators(.hidden))
        wait(0.1)
        let before = picture()
        let f = Finger(CGPoint(x: 200, y: 500), in: window)
        // What scrolls keeps the finger to itself for a moment: then the row shows it.
        f.down(); wait(0.2)
        for y in stride(from: 490, through: 300, by: -10) { f.move(to: CGPoint(x: 200, y: y)); wait(0.01) }
        for y in stride(from: 310, through: 510, by: 10) { f.move(to: CGPoint(x: 200, y: y)); wait(0.01) }
        f.up(); wait(1.2)
        XCTAssertEqual(seen.pressed, [true, false])
        XCTAssertEqual(seen.fired, 0)
        XCTAssertEqual(picture(), before, "nothing is left of it")
    }
    func testAMaskTakesNoFinger() {
        let seen = Seen()
        show(VStack(spacing: 0) {
            Button { seen.fired += 1 } label: { Color.yellow.frame(height: 100) }
            Text("Seen through something large").frame(height: 40).mask { Rectangle().frame(width: 1000, height: 1000) }
        })
        let f = Finger(CGPoint(x: 200, y: 420), in: window)
        f.down(); f.up()
        XCTAssertEqual(seen.fired, 1)
    }
    /// Whether the front of a cell of 100 × 56 has a finger that is that far from its middle. As measured on Apple's.
    private func front<V: View>(_ x: CGFloat, _ y: CGFloat = 0, @ViewBuilder _ v: () -> V) -> Bool {
        let seen = Seen()
        // The ground has a tap of its own, as it had there: what a finger is on goes before what it is beside.
        show(Color.yellow.frame(width: 100, height: 56).onTapGesture {}.overlay { v().onTapGesture { seen.fired += 1 } }.frame(maxWidth: .infinity, maxHeight: .infinity).ignoresSafeArea())
        let f = Finger(CGPoint(x: window.bounds.midX + x, y: window.bounds.midY + y), in: window)
        f.down(); f.up()
        return seen.fired == 1
    }
    func testAFingerIsOnWhatIsSeenThere() {
        let wide = Rectangle().fill(.blue).frame(width: 80, height: 40), small = Rectangle().fill(.blue).frame(width: 40, height: 20)
        XCTAssertTrue(front(30) { small.scaleEffect(2) }, "larger than its place")
        XCTAssertFalse(front(30) { wide.scaleEffect(0.5) }, "smaller")
        XCTAssertTrue(front(20, 20) { Rectangle().fill(.blue).frame(width: 80, height: 10).rotationEffect(.degrees(45)) }, "turned")
        XCTAssertFalse(front(30) { Rectangle().fill(.blue).frame(width: 80, height: 10).rotationEffect(.degrees(45)) }, "turned away")
        XCTAssertFalse(front(0) { wide.scaleEffect(0) }, "nothing of it is left")
    }
    func testWhatIsCutOffCanStillBeTouched() {
        let wide = Rectangle().fill(.blue).frame(width: 80, height: 40).frame(width: 40, height: 40)
        XCTAssertTrue(front(30) { wide.clipped() })
        XCTAssertTrue(front(30) { wide.clipShape(.circle) })
        XCTAssertTrue(front(30) { wide.cornerRadius(4) })
        XCTAssertFalse(front(30) { wide.clipped().contentShape(.rect) }, "but not outside of the shape that the app says")
    }
    func testWhatIsAllClearTakesNoFinger() {
        XCTAssertFalse(front(0) { Color.clear })
        XCTAssertFalse(front(0) { Rectangle().fill(.clear) })
        XCTAssertFalse(front(0) { LinearGradient(colors: [.clear, .clear], startPoint: .top, endPoint: .bottom) })
        XCTAssertTrue(front(0) { Rectangle().fill(.blue.opacity(0.01)) })
    }
    func testColoursAndLinesLaidOnAViewTakeAFinger() {
        let small = Text("o").frame(width: 80, height: 60)
        XCTAssertFalse(front(30) { small }, "nothing is there")
        XCTAssertTrue(front(30) { small.background(.blue) })
        XCTAssertTrue(front(30) { small.background(.regularMaterial) })
        XCTAssertFalse(front(30) { small.background(.clear) })
        XCTAssertTrue(front(30) { small.overlay(.blue.opacity(0.1)) })
        XCTAssertFalse(front(38, 28) { small.background(.blue, in: .capsule) }, "outside of the shape")
        XCTAssertTrue(front(38) { small.border(.blue, width: 6) })
        XCTAssertFalse(front(30) { small.border(.blue, width: 6) }, "inside of the line")
        XCTAssertTrue(front(30) { Canvas { _, _ in }.frame(width: 80, height: 60) }, "a canvas is there wherever it has drawn or not")
    }
    func testAFingerGoesThroughATurnInSpaceAndThroughAVisualEffect() {
        let wide = Rectangle().fill(.blue).frame(width: 80, height: 40)
        XCTAssertFalse(front(17) { wide.rotation3DEffect(.degrees(60), axis: (x: 0, y: 1, z: 0)) }, "the far half is seen smaller")
        XCTAssertTrue(front(-30) { wide.rotation3DEffect(.degrees(60), axis: (x: 0, y: 1, z: 0)) }, "the near one larger")
        XCTAssertTrue(front(12) { wide.rotation3DEffect(.degrees(60), axis: (x: 0, y: 1, z: 0)) })
        XCTAssertTrue(front(60) { wide.visualEffect { v, _ in v.scaleEffect(2) } })
        XCTAssertTrue(front(60) { wide.visualEffect { v, _ in v.offset(x: 30) } })
        XCTAssertFalse(front(-30) { wide.visualEffect { v, _ in v.offset(x: 30) } })
    }
    func testAGestureInSomethingLargerCountsInItsOwnPoints() {
        var at = CGPoint.zero
        show(Color.blue.frame(width: 100, height: 100).onTapGesture(coordinateSpace: .local) { at = $0 }.scaleEffect(2).frame(maxWidth: .infinity, maxHeight: .infinity).ignoresSafeArea())
        let f = Finger(CGPoint(x: window.bounds.midX + 60, y: window.bounds.midY - 20), in: window)
        f.down(); f.up()
        XCTAssertEqual(at.x, 80, accuracy: 0.01)
        XCTAssertEqual(at.y, 40, accuracy: 0.01)
    }
    /// How light the middle of the line at the bottom of the screen is.
    private func line() -> Int {
        let c = UIScreen.main.picture().cgImage!.cropping(to: CGRect(x: 603, y: 2590, width: 1, height: 1))!
        var b = [UInt8](repeating: 0, count: 4)
        CGContext(data: &b, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!.draw(c, in: CGRect(x: 0, y: 0, width: 1, height: 1))
        return Int(b[0])
    }
    func testTheLineAtTheBottomIsDarkOnLightAndLightOnDarkAndGoneIfTheAppWants() {
        show(Color.white.ignoresSafeArea())
        XCTAssertEqual(line(), 102, accuracy: 3)
        show(Color.black.ignoresSafeArea())
        XCTAssertEqual(line(), 46, accuracy: 3)
        show(Color.white.ignoresSafeArea().persistentSystemOverlays(.hidden))
        XCTAssertEqual(line(), 255)
    }
    func testThePhoneTurnsDarkUnderAnOpenApp() {
        defer { UIScreen.main.style = .light }
        let own = UIView(frame: CGRect(x: 0, y: 0, width: 10, height: 10))
        own.backgroundColor = .systemBackground
        show(Color.clear)
        window.addSubview(own)
        XCTAssertEqual(own.layer.backgroundColor?.components?.first, 1)
        UIScreen.main.style = .dark
        XCTAssertEqual(own.layer.backgroundColor?.components?.first, 0)
        XCTAssertEqual(window.rootViewController?.traitCollection.userInterfaceStyle, .dark)
    }

    /// What a stack of UIKit's keeps clear for its bar goes for its pages too where the stack goes on under the phone's edges.
    func testAStackUnderTheEdgesHasItsBar() {
        final class Page: UIViewController {
            let scroll = UIScrollView()
            override func viewDidLoad() {
                super.viewDidLoad()
                (scroll.frame, scroll.autoresizingMask, scroll.contentSize) = (view.bounds, [.flexibleWidth, .flexibleHeight], CGSize(width: 100, height: 2000))
                view.addSubview(scroll)
            }
        }
        struct Stack: UIViewControllerRepresentable {
            let page: Page
            func makeUIViewController(context: Context) -> UINavigationController { UINavigationController(rootViewController: page) }
            func updateUIViewController(_ c: UINavigationController, context: Context) {}
        }
        let page = Page()
        show(Stack(page: page).ignoresSafeArea())
        XCTAssertEqual(page.view.safeAreaInsets.top, 116)
        XCTAssertEqual(page.scroll.contentOffset.y, -116)
    }
}
