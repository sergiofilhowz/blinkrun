@_spi(Modules) import QuartzCore
import SwiftUI
@_spi(Modules) @_spi(Fingers) import UIKit
import XCTest

/// Screens that grow out of a view, and go back into it, also with a finger.
@MainActor final class ZoomTurnTests: XCTestCase {
    private final class Near: UIViewController { let small = UIView(frame: CGRect(x: 40, y: 200, width: 120, height: 90)); override func viewDidLoad() { super.viewDidLoad(); small.backgroundColor = .systemBlue; small.layer.cornerRadius = 16; view.addSubview(small) } }
    private func turn(_ s: TimeInterval = 0.7) { RunLoop.current.run(until: Date() + s) }

    func testPushed() {
        let near = Near(), far = UIViewController(), nav = UINavigationController(rootViewController: near), w = UIWindow.ofThePhone()
        w.rootViewController = nav
        w.makeKeyAndVisible()
        w.layoutIfNeeded()
        var asked: [String] = []
        far.preferredTransition = .zoom { c in asked.append("\(c.sourceViewController === near) \(c.zoomedViewController === far)"); return near.small }
        nav.pushViewController(far, animated: true)
        XCTAssertEqual(asked, ["true true"])
        turn()
        XCTAssertNotNil(far.view.window)
        XCTAssertNil(near.view.window)
        nav.popViewController(animated: true)
        turn()
        XCTAssertEqual(asked.count, 2)
        XCTAssertNotNil(near.view.window)
        XCTAssertFalse(near.small.isHidden)
    }
    func testPresented() {
        let near = Near(), far = UIViewController(), w = UIWindow.ofThePhone(), o = UIViewController.Transition.ZoomOptions()
        w.rootViewController = near
        w.makeKeyAndVisible()
        w.layoutIfNeeded()
        var parts = 0
        o.alignmentRectProvider = { c in parts += 1; XCTAssertTrue(c.sourceView === near.small); return CGRect(x: 0, y: 100, width: 402, height: 300) }
        far.view.backgroundColor = .systemOrange
        far.modalPresentationStyle = .fullScreen
        far.preferredTransition = .zoom(options: o) { _ in near.small }
        var there = false
        near.present(far, animated: true) { there = true }
        turn()
        XCTAssertTrue(there)
        XCTAssertEqual(parts, 1)
        XCTAssertEqual(far.view.frame, w.bounds)
        XCTAssertTrue(far.view.transform.isIdentity)
        far.dismiss(animated: true)
        turn()
        XCTAssertNil(near.presentedViewController)
        XCTAssertNil(far.view.window)
    }
    /// The newer word counts for more than the older one, and a screen without a source comes all the same.
    func testOtherWays() {
        let near = Near(), far = UIViewController(), w = UIWindow.ofThePhone()
        w.rootViewController = near
        w.makeKeyAndVisible()
        w.layoutIfNeeded()
        for way in [UIViewController.Transition.crossDissolve, .coverVertical, .zoom { _ in nil }] {
            far.modalPresentationStyle = .fullScreen
            far.preferredTransition = way
            near.present(far, animated: true)
            turn()
            XCTAssertNotNil(far.view.window)
            XCTAssertEqual(far.view.alpha, 1)
            far.dismiss(animated: true)
            turn()
            XCTAssertNil(far.view.window)
        }
    }
    /// What lies over the other screen meanwhile may be an effect.
    func testOverWhatIsLeftBehind() {
        let near = Near(), far = UIViewController(), nav = UINavigationController(rootViewController: near), w = UIWindow.ofThePhone(), o = UIViewController.Transition.ZoomOptions()
        near.view.backgroundColor = .white
        w.rootViewController = nav
        w.makeKeyAndVisible()
        w.layoutIfNeeded()
        o.dimmingVisualEffect = UIBlurEffect(style: .systemThickMaterialDark)
        far.preferredTransition = .zoom(options: o) { _ in near.small }
        nav.pushViewController(far, animated: true)
        turn(0.15)
        let p = Pixels(UIGraphicsImageRenderer(size: w.bounds.size).image { _ in w.drawHierarchy(in: w.bounds, afterScreenUpdates: false) })
        XCTAssertLessThan(p.at(10, 860)[0], 200)
        turn()
        XCTAssertNotNil(far.view.window)
    }
    override func tearDown() async throws { Frame.stands = nil; window?.isHidden = true; window = nil }
    private var window: UIWindow!
    private func show(_ c: UIViewController) { window = .ofThePhone(); window.rootViewController = c; window.makeKeyAndVisible(); window.layoutIfNeeded() }
    /// Where the piece of the large screen is that is orange all over, by what is on the screen: its sides in the middle of its height, and its ends in the middle of its width.
    private func piece(x: CGFloat, y: CGFloat) -> [CGFloat] {
        let p = Pixels(UIGraphicsImageRenderer(size: window.bounds.size).image { _ in window.drawHierarchy(in: window.bounds, afterScreenUpdates: false) }), k: CGFloat = 3
        func isIn(_ x: Int, _ y: Int) -> Bool { let c = p.at(CGFloat(x) / k, CGFloat(y) / k); return Int(c[0]) - Int(c[2]) > 40 }
        var (a, b, top, end) = (Int(x * k), Int(x * k), Int(y * k), Int(y * k))
        let (wide, high) = (Int(window.bounds.width * k), Int(window.bounds.height * k)), (mx, my) = (a, top)
        while a > 0, isIn(a - 1, my) { a -= 1 }
        while b < wide - 1, isIn(b + 1, my) { b += 1 }
        while top > 0, isIn(mx, top - 1) { top -= 1 }
        while end < high - 1, isIn(mx, end + 1) { end += 1 }
        return [a, top, b + 1, end + 1].map { CGFloat($0) / k }
    }
    private func near(_ a: [CGFloat], _ b: [CGFloat], _ by: CGFloat = 1.2, line: UInt = #line) { XCTAssertTrue(zip(a, b).allSatisfy { abs($0 - $1) <= by }, "\(a) isn't \(b)", line: line) }
    private final class Orange: UIViewController { var shown = 0, gone = 0; override func viewDidLoad() { super.viewDidLoad(); view.backgroundColor = .systemOrange }; override func viewDidAppear(_ a: Bool) { super.viewDidAppear(a); shown += 1 }; override func viewDidDisappear(_ a: Bool) { super.viewDidDisappear(a); gone += 1 } }
    /// So many seconds after it began, by Apple's simulator
    func testWhereItIsOnItsWay() {
        let near = UIViewController(), small = UIView(frame: CGRect(x: 141, y: 168, width: 120, height: 90)), far = Orange(), nav = UINavigationController(rootViewController: near)
        small.backgroundColor = .systemOrange
        near.view.backgroundColor = .white
        near.view.addSubview(small)
        show(nav)
        far.preferredTransition = .zoom { _ in small }
        Frame.stands = 1000
        nav.pushViewController(far, animated: true)
        window.layoutIfNeeded()
        for (t, x, y, w, h) in [(0.0786, 79.4, 144, 243.2, 333.7), (0.1286, 42.7, 93.3, 316.5, 551.6), (0.2286, 10.3, 25.8, 381.5, 789.8)] as [(Double, CGFloat, CGFloat, CGFloat, CGFloat)] {
            Frame.stands = 1000 + t
            self.near(piece(x: 201, y: y + h / 2), [x, y, x + w, y + h], 2.5)
        }
        Frame.stands = 1001
        turn(0.8)
        nav.popViewController(animated: true)
        window.layoutIfNeeded()
        for (t, x, y, w, h) in [(0.0731, 58.1, 80.6, 285.8, 551), (0.1231, 98.6, 123.3, 204.8, 325.7)] as [(Double, CGFloat, CGFloat, CGFloat, CGFloat)] {
            Frame.stands = 1001 + t
            self.near(piece(x: 201, y: y + h / 2), [x, y, x + w, y + h], 2)
        }
    }
    private func pull(_ d: CGPoint, from a: CGPoint = CGPoint(x: 120.6, y: 437), then: () throws -> Void = {}) async throws {
        let f = Finger(a, in: window)
        f.down()
        for i in 1...20 { f.move(to: CGPoint(x: a.x + d.x * CGFloat(i) / 20, y: a.y + d.y * CGFloat(i) / 20)); try await Task.sleep(for: .milliseconds(5)) }
        for _ in 1...5 { try await Task.sleep(for: .milliseconds(20)); f.move(to: CGPoint(x: a.x + d.x, y: a.y + d.y)) }
        window.layoutIfNeeded()
        try then()
        f.up()
        try await Task.sleep(for: .milliseconds(1000))
        window.layoutIfNeeded()
    }
    /// It gets smaller as a finger draws it down or to the right, goes along with that, and back into its place if that went far enough.
    func testAFingerTakesItBack() async throws {
        let near = UIViewController(), small = UIView(frame: CGRect(x: 141, y: 168, width: 120, height: 90)), far = Orange(), nav = UINavigationController(rootViewController: near)
        small.backgroundColor = .systemBlue
        near.view.backgroundColor = .white
        near.view.addSubview(small)
        show(nav)
        nav.isNavigationBarHidden = true
        nav.interactivePopGestureRecognizer?.isEnabled = true
        for (d, place, goes) in [(CGPoint(x: 0, y: 80), [6.2, 89.1, 387.5, 872.6], false), (CGPoint(x: 0, y: 160), [13.8, 195, 369.8, 867.4], true), (CGPoint(x: 160, y: 0), [183.4, 108.7, 402, 765.3], true), (CGPoint(x: 140, y: 140), [0, 0, 402, 874], false)] as [(CGPoint, [CGFloat], Bool)] {
            far.preferredTransition = .zoom { _ in small }
            nav.setViewControllers([near, far], animated: false)
            window.layoutIfNeeded()
            (far.shown, far.gone) = (0, 0)
            try await pull(d) { self.near(piece(x: 300, y: 500), place, 4) }
            XCTAssertEqual(nav.viewControllers.count == 1, goes, "\(d)")
            XCTAssertEqual(far.view.window == nil, goes, "\(d)")
            XCTAssertEqual(far.gone, goes ? 1 : 0, "\(d)")
            self.near(goes ? [CGFloat(window.subviews.count)] : piece(x: 300, y: 500), goes ? [1] : [0, 0, 402, 874], 0.1)
        }
    }
    /// The app may say when.
    func testTheAppSaysWhetherAFingerMay() async throws {
        let near = Near(), far = Orange(), o = UIViewController.Transition.ZoomOptions()
        show(near)
        far.modalPresentationStyle = .fullScreen
        far.preferredTransition = .zoom(options: o) { _ in near.small }
        near.present(far, animated: true)
        turn()
        var asked: [Bool] = [], may = false
        o.interactiveDismissShouldBegin = { c in asked.append(c.willBegin); return may }
        try await pull(CGPoint(x: 0, y: 200))
        XCTAssertEqual(asked, [true])
        XCTAssertTrue(near.presentedViewController === far)
        may = true
        try await pull(CGPoint(x: 0, y: 60))
        XCTAssertTrue(near.presentedViewController === far)
        XCTAssertNotNil(far.view.window)
        try await pull(CGPoint(x: 0, y: 200))
        XCTAssertNil(near.presentedViewController)
        XCTAssertNil(far.view.window)
        XCTAssertEqual(asked.count, 3)
    }
    private struct Pages: View {
        let cover: Bool, long: Bool, told: (String) -> Void
        @Namespace private var space
        @State private var path = [Int]()
        @State private var on = false
        private var far: some View { ScrollView { Color.orange.frame(height: long ? 3000 : 700) }.ignoresSafeArea().onDisappear { told("gone") }.navigationTransition(.zoom(sourceID: 1, in: space)) }
        private var source: some View { Color.blue.frame(width: 120, height: 90).matchedTransitionSource(id: 1, in: space) }
        var body: some View {
            if cover { VStack { source; Spacer() }.fullScreenCover(isPresented: $on) { far }.onAppear { on = true }.onChange(of: on) { told("on \(on)") } }
            else { NavigationStack(path: $path) { VStack { source; Spacer() }.navigationDestination(for: Int.self) { _ in far } }.onAppear { path = [1] }.onChange(of: path) { told("path \(path)") } }
        }
    }
    /// In SwiftUI too, pushed and as a cover; and what scrolls goes first as long as it isn't at its start.
    func testAFingerTakesItBackInSwiftUI() async throws {
        for cover in [false, true] {
            var said: [String] = []
            show(UIHostingController(rootView: Pages(cover: cover, long: true) { said.append($0) }))
            turn(1.2)
            said = []
            try await pull(CGPoint(x: 0, y: -200))
            try await pull(CGPoint(x: 0, y: 160))
            XCTAssertEqual(said, [], "\(cover)")
            try await pull(CGPoint(x: 0, y: 300))
            try await pull(CGPoint(x: 0, y: 70))
            XCTAssertEqual(said, [], "\(cover)")
            try await pull(CGPoint(x: 0, y: 200))
            turn(0.5)
            XCTAssertEqual(said.sorted(), ["gone", cover ? "on false" : "path []"], "\(cover)")
        }
    }
    private struct Shop: View {
        @Namespace private var space
        @State var path = [1]
        var body: some View {
            NavigationStack(path: $path) {
                ScrollView { Color(red: 0, green: 0, blue: 1).frame(width: 402, height: 200).matchedTransitionSource(id: 1, in: space) }.toolbar(.hidden)
                    .navigationDestination(for: Int.self) { _ in
                        VStack { Spacer(); Button { } label: { Color(red: 1, green: 0, blue: 0).frame(width: 300, height: 200) }.buttonStyle(.plain); Spacer() }.toolbar(.hidden).navigationTransition(.zoom(sourceID: 1, in: space))
                    }
            }
        }
    }
    /// While a finger has it, what it grew out of isn't on the screen behind, that is darker, and it has a shadow; and a button that the finger landed on isn't pressed any more.
    func testAScreenThatAFingerHas() {
        show(UIHostingController(rootView: Shop()))
        turn(1.2)
        let f = Finger(CGPoint(x: 201, y: 437), in: window)
        f.down()
        turn(0.1)
        for i in 1...20 { f.move(to: CGPoint(x: 201, y: 437 + 10 * CGFloat(i))); turn(0.017) }
        turn(0.2)
        let p = Pixels(window.screen.picture())
        XCTAssertEqual(p.at(201, 70), [217, 217, 217, 255], "what it grew out of")
        XCTAssertEqual(p.at(201, 400), [255, 255, 255, 255])
        XCTAssertEqual(p.at(201, 620), [255, 0, 0, 255], "the button")
        XCTAssertLessThan(p.at(201, 232)[0], 205, "the shadow")
        f.up()
        turn(0.8)
        XCTAssertEqual(Pixels(window.screen.picture()).at(201, 70), [0, 0, 255, 255])
    }
}
