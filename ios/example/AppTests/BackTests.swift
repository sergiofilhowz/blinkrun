@_spi(Modules) import QuartzCore
import SwiftUI
@_spi(Fingers) import UIKit
import XCTest

/// A finger that draws the upper screen of a stack away.
@MainActor final class BackTests: XCTestCase {
    private var window: UIWindow!
    override func tearDown() async throws { window?.isHidden = true }
    private func show(_ c: UIViewController) { window = .ofThePhone(); window.rootViewController = c; window.makeKeyAndVisible(); window.layoutIfNeeded() }
    private func pull(from a: CGPoint, by d: CGPoint, slow: Bool = true, wait: Int = 700, then: () -> Void = {}) async throws {
        let f = Finger(a, in: window)
        f.down()
        for i in 1...15 { f.move(to: CGPoint(x: a.x + d.x * CGFloat(i) / 15, y: a.y + d.y * CGFloat(i) / 15)); try await Task.sleep(for: .milliseconds(5)) }
        if slow { for _ in 1...5 { try await Task.sleep(for: .milliseconds(20)); f.move(to: CGPoint(x: a.x + d.x, y: a.y + d.y)) } }
        then()
        f.up()
        try await Task.sleep(for: .milliseconds(wait))
    }

    private final class Log { var all: [String] = [] }
    private final class Page: UIViewController {
        let log: Log
        init(_ t: String, _ l: Log) { log = l; super.init(nibName: nil, bundle: nil); title = t }
        required init?(coder: NSCoder) { nil }
        private func say(_ s: String) { log.all.append("\(title!) \(s)") }
        override func viewWillAppear(_ a: Bool) { super.viewWillAppear(a); say("will come") }
        override func viewDidAppear(_ a: Bool) { super.viewDidAppear(a); say("is there") }
        override func viewWillDisappear(_ a: Bool) {
            super.viewWillDisappear(a)
            say("will go")
            transitionCoordinator?.notifyWhenInteractionChanges { [log] in log.all.append($0.isCancelled ? "stays" : "goes") }
            transitionCoordinator?.animate(alongsideTransition: nil) { [log] in log.all.append("over \($0.isCancelled) \($0.isInteractive)") }
        }
        override func viewDidDisappear(_ a: Bool) { super.viewDidDisappear(a); say("is gone") }
        override func willMove(toParent p: UIViewController?) { super.willMove(toParent: p); if p == nil { say("is to leave") } }
    }
    private final class Ear: NSObject, UINavigationControllerDelegate {
        let log: Log
        init(_ l: Log) { log = l }
        func navigationController(_ n: UINavigationController, willShow c: UIViewController, animated: Bool) { log.all.append("will show \(c.title!) of \(n.viewControllers.count)") }
        func navigationController(_ n: UINavigationController, didShow c: UIViewController, animated: Bool) { log.all.append("shows \(c.title!)") }
    }
    func testAFingerDrawsAControllerAwayOrLetsItComeBack() async throws {
        let log = Log(), one = Page("one", log), two = Page("two", log), n = UINavigationController(rootViewController: one)
        n.pushViewController(two, animated: false)
        let ear = Ear(log)
        n.delegate = ear
        show(n)
        await arrives()
        log.all = []
        try await pull(from: CGPoint(x: 3, y: 400), by: CGPoint(x: 90, y: 0))
        XCTAssertEqual(n.viewControllers, [one, two])
        XCTAssertEqual(two.view.window, window)
        XCTAssertNil(one.view.window)
        XCTAssertEqual(log.all, ["two is to leave", "two will go", "one will come", "will show one of 1", "stays", "one will go", "one is gone", "two will come", "two is there", "will show two of 2", "shows two", "over true false", "over true false"])
        XCTAssertFalse(two.isMovingFromParent)
        XCTAssertNil(n.transitionCoordinator)
        log.all = []
        // From the middle of the screen it does so too.
        try await pull(from: CGPoint(x: 100, y: 400), by: CGPoint(x: 280, y: 0))
        XCTAssertEqual(n.viewControllers, [one])
        XCTAssertEqual(log.all, ["two is to leave", "two will go", "one will come", "will show one of 1", "goes", "two is gone", "one is there", "shows one", "over false false"])
        XCTAssertNil(two.parent)
        // There is nothing under the first one.
        try await pull(from: CGPoint(x: 3, y: 400), by: CGPoint(x: 380, y: 0))
        XCTAssertEqual(n.viewControllers, [one])
    }

    /// So far it has to go until it counts, and so far until the screen goes too.
    func testHowFarAFingerHasToGo() async throws {
        let one = UIViewController(), two = UIViewController(), n = UINavigationController(rootViewController: one)
        n.pushViewController(two, animated: false)
        show(n)
        await arrives()
        for (x, far, counts, goes) in [(3, 14, false, false), (3, 17, true, false), (100, 26, false, false), (100, 31, true, false), (3, 190, true, false), (3, 205, true, true)] as [(CGFloat, CGFloat, Bool, Bool)] {
            n.setViewControllers([one, two], animated: false)
            window.layoutIfNeeded()
            try await pull(from: CGPoint(x: x, y: 400), by: CGPoint(x: far, y: 0)) { XCTAssertEqual(n.viewControllers.count == 1, counts, "\(x) \(far)") }
            XCTAssertEqual(n.viewControllers.count == 1, goes, "\(x) \(far)")
        }
    }

    func testAFingerThatIsForSomethingElseLeavesTheScreenWhereItIs() async throws {
        let one = UIViewController(), two = UIViewController(), n = UINavigationController(rootViewController: one), s = UIScrollView(frame: CGRect(x: 0, y: 200, width: 402, height: 100))
        n.pushViewController(two, animated: false)
        show(n)
        s.contentSize = CGSize(width: 1000, height: 100)
        s.contentOffset.x = 300
        two.view.addSubview(s)
        // Over what scrolls to the side, up and down, and where another button than the one that leads back is.
        try await pull(from: CGPoint(x: 100, y: 250), by: CGPoint(x: 280, y: 0))
        XCTAssertLessThan(s.contentOffset.x, 100)
        try await pull(from: CGPoint(x: 100, y: 400), by: CGPoint(x: 100, y: 300))
        XCTAssertEqual(n.viewControllers, [one, two])
        two.navigationItem.hidesBackButton = true
        try await pull(from: CGPoint(x: 100, y: 400), by: CGPoint(x: 280, y: 0))
        XCTAssertEqual(n.viewControllers, [one, two])
        two.navigationItem.hidesBackButton = false
        try await pull(from: CGPoint(x: 100, y: 400), by: CGPoint(x: 100, y: 0)) { XCTAssertEqual(n.topViewController, one) }
        XCTAssertEqual(n.viewControllers, [one, two])
        // The app goes to another one while the finger has the screen.
        let three = UIViewController()
        try await pull(from: CGPoint(x: 100, y: 400), by: CGPoint(x: 100, y: 0)) { n.setViewControllers([one, three], animated: false) }
        XCTAssertEqual(n.viewControllers, [one, three])
        XCTAssertEqual(three.view.window, window)
        XCTAssertNil(two.view.window)
    }

    private final class Decides: NSObject, UIGestureRecognizerDelegate {
        weak var stack: UINavigationController?
        func gestureRecognizerShouldBegin(_ g: UIGestureRecognizer) -> Bool { (stack?.viewControllers.count ?? 0) > 1 }
    }
    private struct Reaches: UIViewControllerRepresentable {
        let found: (UINavigationController?) -> Void
        final class Inner: UIViewController {
            var found: ((UINavigationController?) -> Void)?
            override func viewWillAppear(_ a: Bool) { super.viewWillAppear(a); found?(navigationController) }
        }
        func makeUIViewController(context: Context) -> Inner { let c = Inner(); c.found = found; return c }
        func updateUIViewController(_ c: Inner, context: Context) {}
    }
    /// Who hides the button that leads back gives the finger leave by UIKit's controller, as many apps do.
    func testAnAppDecidesThroughTheControllerOfAStack() async throws {
        let told = Told(), says = Decides()
        struct Pages: View {
            let told: Told, says: Decides
            @State private var path = [1, 2, 3]
            var body: some View {
                NavigationStack(path: $path) { Text("First").navigationDestination(for: Int.self) { Text("Page \($0)").navigationBarBackButtonHidden().background { Reaches { says.stack = $0 } } } }.onChange(of: path, initial: true) { told.path = path }
            }
        }
        let c = UIHostingController(rootView: Pages(told: told, says: says))
        show(c)
        try await Task.sleep(for: .milliseconds(50))
        let n = try XCTUnwrap(says.stack)
        XCTAssertTrue(c.children.contains(n))
        XCTAssertEqual(n.viewControllers.count, 4)
        try await pull(from: CGPoint(x: 3, y: 400), by: CGPoint(x: 250, y: 0))
        XCTAssertEqual(told.path, [1, 2, 3])
        n.interactivePopGestureRecognizer?.delegate = says
        try await pull(from: CGPoint(x: 3, y: 400), by: CGPoint(x: 250, y: 0))
        XCTAssertEqual(told.path, [1, 2])
        XCTAssertNotNil(n.popViewController(animated: false))
        try await Task.sleep(for: .milliseconds(700))
        XCTAssertEqual(told.path, [1])
        XCTAssertEqual(n.popToRootViewController(animated: false)?.count, 1)
        try await Task.sleep(for: .milliseconds(700))
        XCTAssertEqual(told.path, [])
        try await pull(from: CGPoint(x: 3, y: 400), by: CGPoint(x: 250, y: 0))
        XCTAssertEqual(n.viewControllers.count, 1)
    }

    private func pixels() -> Pixels { Pixels(UIGraphicsImageRenderer(size: window.bounds.size, format: .init(for: UITraitCollection(displayScale: 1))).image { _ in window.drawHierarchy(in: window.bounds, afterScreenUpdates: true) }) }
    /// A large title that a finger leads back to is where it belongs from the start, over both screens.
    func testALargeTitleStandsWhileTheScreenGoes() async throws {
        let one = UIViewController(), two = UIViewController(), n = UINavigationController(rootViewController: one)
        (one.title, one.navigationItem.largeTitleDisplayMode, two.navigationItem.largeTitleDisplayMode) = ("IIIIII", .always, .never)
        n.navigationBar.prefersLargeTitles = true
        for c in [one, two] { c.view.backgroundColor = .white }
        func ink() -> Int { let p = pixels(); return (16..<80).filter { x in (122..<160).contains { p.at(CGFloat(x), CGFloat($0))[0] < 90 } }.count }
        show(n)
        let there = ink()
        XCTAssertGreaterThan(there, 15)
        n.pushViewController(two, animated: false)
        window.layoutIfNeeded()
        await arrives()
        XCTAssertEqual(ink(), 0)
        try await pull(from: CGPoint(x: 3, y: 400), by: CGPoint(x: 90, y: 0)) { XCTAssertEqual(ink(), there, accuracy: 4) }
        XCTAssertEqual(ink(), 0)
    }
    /// Where an app keeps what it scrolls out of the bars' way by itself, that lies under the bar also at rest, and a line is where the bar ends.
    func testALineIsUnderTheBarOfAPageWithoutInsets() {
        for (how, seen) in [(.automatic, false), (.never, true)] as [(UIScrollView.ContentInsetAdjustmentBehavior, Bool)] {
            let c = UIViewController(), s = UIScrollView(frame: CGRect(x: 0, y: 0, width: 402, height: 874))
            c.title = "Bar"
            (c.view.backgroundColor, s.contentInsetAdjustmentBehavior, s.contentSize) = (.white, how, CGSize(width: 402, height: 2000))
            c.view.addSubview(s)
            show(UINavigationController(rootViewController: c))
            let p = Pixels(UIGraphicsImageRenderer(size: CGSize(width: 402, height: 130), format: .init(for: UITraitCollection(displayScale: 3))).image { _ in window.drawHierarchy(in: window.bounds, afterScreenUpdates: true) })
            XCTAssertEqual(p.at(30, 115.8)[0] < 240, seen)
            XCTAssertEqual(p.at(30, 116.2)[0], 255)
        }
    }
    /// The row that led to a screen is marked while that comes and lies there, and a moment longer once it goes.
    private struct Rows: View {
        let told: Told
        @State private var path: [Int] = []
        var body: some View {
            NavigationStack(path: $path) { List(0..<4, id: \.self) { NavigationLink("Row \($0)", value: $0) }.navigationDestination(for: Int.self) { Text("Page \($0)") }.navigationBarTitleDisplayMode(.inline) }.onAppear { told.set = { path = $0 } }
        }
    }
    func testARowIsMarkedWhileItsScreenIsThere() async throws {
        let told = Told()
        defer { Frame.stands = nil }
        show(UIHostingController(rootView: Rows(told: told)))
        await until { told.set != nil }
        func mark(_ x: CGFloat = 30) -> Int { let p = pixels(); return (120..<350).map { Int(p.at(x, CGFloat($0))[0]) }.min()! }
        XCTAssertGreaterThan(mark(), 200)
        Frame.stands = 1000
        told.set?([2])
        await Task.yield()
        window.layoutIfNeeded()
        Frame.stands = 1000.1
        // So far the screen has gone into the dark a little, and the row is as dark as a chosen one.
        XCTAssertLessThan(mark(), 212)
        Frame.stands = 1001
        XCTAssertEqual(mark(), 255)
        told.set?([])
        await Task.yield()
        window.layoutIfNeeded()
        Frame.stands = 1001.05
        XCTAssertLessThan(mark(2), 212)
        Frame.stands = 1001.25
        XCTAssertGreaterThan(mark(), 225)
    }

    /// What goes along a slider is the slider's, also beside its thumb; from the edge the screen goes all the same.
    func testASliderKeepsTheFinger() async throws {
        let one = UIViewController(), two = UIViewController(), n = UINavigationController(rootViewController: one), s = UISlider(frame: CGRect(x: 20, y: 400, width: 360, height: 40))
        n.pushViewController(two, animated: false)
        two.view.addSubview(s)
        show(n)
        await arrives()
        try await pull(from: CGPoint(x: 200, y: 420), by: CGPoint(x: 150, y: 0)) { XCTAssertEqual(n.viewControllers, [one, two]) }
        try await pull(from: CGPoint(x: 200, y: 500), by: CGPoint(x: 100, y: 0)) { XCTAssertEqual(n.viewControllers, [one]) }
        try await pull(from: CGPoint(x: 3, y: 420), by: CGPoint(x: 250, y: 0))
        XCTAssertEqual(n.viewControllers, [one])
        let told = Told()
        show(UIHostingController(rootView: Sliding(told: told)))
        try await Task.sleep(for: .milliseconds(50))
        try await pull(from: CGPoint(x: 200, y: 136), by: CGPoint(x: 180, y: 0))
        XCTAssertEqual(told.path, [1])
        XCTAssertEqual(told.top, 0)
        try await pull(from: CGPoint(x: 200, y: 136), by: CGPoint(x: 0, y: -60))
        XCTAssertEqual(told.top, 60, accuracy: 12)
        try await pull(from: CGPoint(x: 3, y: 136), by: CGPoint(x: 250, y: 0))
        XCTAssertEqual(told.path, [])
    }
    private struct Sliding: View {
        let told: Told
        @State private var path = [1]
        var body: some View {
            NavigationStack(path: $path) {
                Text("First").navigationDestination(for: Int.self) { _ in
                    ScrollView { VStack { Slider(value: .constant(0.1)).frame(width: 360, height: 40); Color.red.frame(height: 2000) } }
                        .onScrollGeometryChange(for: CGFloat.self) { $0.contentOffset.y + $0.contentInsets.top } action: { _, y in told.top = y }
                }
            }.onChange(of: path, initial: true) { told.path = path }
        }
    }

    /// Segments keep a finger that goes along them, and the one it lifts from is chosen. A switch doesn't keep one: the screen goes back, and it isn't thrown.
    func testSegmentsKeepAFingerAndASwitchDoesNot() async throws {
        let one = UIViewController(), two = UIViewController(), n = UINavigationController(rootViewController: one), s = UISegmentedControl(items: ["One", "Two", "Three"]), w = UISwitch(frame: CGRect(x: 180, y: 300, width: 64, height: 28))
        n.pushViewController(two, animated: false)
        s.frame = CGRect(x: 20, y: 400, width: 360, height: 40)
        s.selectedSegmentIndex = 0
        two.view.addSubview(s); two.view.addSubview(w)
        show(n)
        await arrives()
        try await pull(from: CGPoint(x: 80, y: 420), by: CGPoint(x: 150, y: 0)) { XCTAssertEqual(n.viewControllers, [one, two]) }
        XCTAssertEqual(s.selectedSegmentIndex, 1)
        try await pull(from: CGPoint(x: 210, y: 314), by: CGPoint(x: 150, y: 0)) { XCTAssertEqual(n.viewControllers, [one]) }
        XCTAssertFalse(w.isOn)
        let told = Told()
        show(UIHostingController(rootView: Choosing(told: told)))
        try await Task.sleep(for: .milliseconds(50))
        try await pull(from: CGPoint(x: 80, y: 136), by: CGPoint(x: 250, y: 0))
        XCTAssertEqual(told.path, [1])
        XCTAssertEqual(told.chosen, 2)
        try await pull(from: CGPoint(x: 80, y: 136), by: CGPoint(x: 0, y: -60))
        XCTAssertEqual(told.top, 60, accuracy: 12)
        XCTAssertEqual(told.chosen, 2)
    }
    private struct Choosing: View {
        let told: Told
        @State private var path = [1]
        @State private var chosen = 0
        var body: some View {
            NavigationStack(path: $path) {
                Text("First").navigationDestination(for: Int.self) { _ in
                    ScrollView { VStack { Picker("", selection: $chosen) { ForEach(0..<3) { Text("\($0)").tag($0) } }.pickerStyle(.segmented).frame(width: 360, height: 40); Color.red.frame(height: 2000) } }
                        .onScrollGeometryChange(for: CGFloat.self) { $0.contentOffset.y + $0.contentInsets.top } action: { _, y in told.top = y }
                }
            }.onChange(of: path, initial: true) { told.path = path }.onChange(of: chosen) { told.chosen = chosen }
        }
    }

    private final class Told { var chosen = 0, top: CGFloat = 0, path: [Int] = [], seen: [String] = [], set: (([Int]) -> Void)? }
    private struct Pages: View {
        let told: Told
        @State private var path = [1, 2]
        struct Page: View {
            let n: Int, told: Told
            var body: some View {
                Text("Page \(n)").navigationTitle("\(n)").onAppear { told.seen.append("+\(n)") }.onDisappear { told.seen.append("-\(n)") }
            }
        }
        var body: some View {
            NavigationStack(path: $path) { Page(n: 0, told: told).navigationDestination(for: Int.self) { Page(n: $0, told: told) } }
                .onChange(of: path, initial: true) { told.path = path }
                .onAppear { told.set = { path = $0 } }
        }
    }
    func testThePathIsShorterOnceTheScreenIsAway() async throws {
        let told = Told()
        show(UIHostingController(rootView: Pages(told: told)))
        await until { told.seen.count > 2 }
        XCTAssertEqual(told.path, [1, 2])
        XCTAssertEqual(told.seen, ["+0", "+2", "-0"], "the first was there for a moment")
        told.seen = []
        try await pull(from: CGPoint(x: 3, y: 400), by: CGPoint(x: 90, y: 0)) { XCTAssertEqual(told.path, [1, 2]) }
        XCTAssertEqual(told.path, [1, 2])
        XCTAssertEqual(told.seen, ["+1", "-1"])
        told.seen = []
        try await pull(from: CGPoint(x: 100, y: 400), by: CGPoint(x: 280, y: 0), wait: 100) { XCTAssertEqual(told.path, [1, 2]) }
        // The path is shorter as the finger lets go, and the screen gone once it is away.
        XCTAssertEqual(told.path, [1])
        XCTAssertEqual(told.seen, ["+1"])
        await until { told.seen.count > 1 }
        XCTAssertEqual(told.seen, ["+1", "-2"])
        try await pull(from: CGPoint(x: 100, y: 400), by: CGPoint(x: 100, y: 0)) { told.set?([1, 7, 8]) }
        XCTAssertEqual(told.path, [1, 7, 8])
        try await pull(from: CGPoint(x: 100, y: 400), by: CGPoint(x: 150, y: 0), slow: false)
        XCTAssertEqual(told.path, [1, 7])
    }
}
