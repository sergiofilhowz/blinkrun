import SwiftUI
@_spi(Fingers) import UIKit
import XCTest

/// A finger that draws the upper screen of a stack away.
@MainActor final class BackTests: XCTestCase {
    private var window: UIWindow!
    private func show(_ c: UIViewController) { window = .ofThePhone(); window.rootViewController = c; window.makeKeyAndVisible(); window.layoutIfNeeded() }
    private func pull(from a: CGPoint, by d: CGPoint, slow: Bool = true, then: () -> Void = {}) async throws {
        let f = Finger(a, in: window)
        f.down()
        for i in 1...15 { f.move(to: CGPoint(x: a.x + d.x * CGFloat(i) / 15, y: a.y + d.y * CGFloat(i) / 15)); try await Task.sleep(for: .milliseconds(5)) }
        if slow { for _ in 1...5 { try await Task.sleep(for: .milliseconds(20)); f.move(to: CGPoint(x: a.x + d.x, y: a.y + d.y)) } }
        then()
        f.up()
        try await Task.sleep(for: .milliseconds(700))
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

    private final class Told { var path: [Int] = [], seen: [String] = [], set: (([Int]) -> Void)?, kept = "" }
    private struct Pages: View {
        let told: Told
        @State private var path = [1, 2]
        struct Page: View {
            let n: Int, told: Told
            @State private var words = ""
            var body: some View {
                Text("Page \(n)").navigationTitle("\(n)").onAppear { told.seen.append("+\(n)"); if words.isEmpty { words = "kept \(n)" } else { told.kept = words } }.onDisappear { told.seen.append("-\(n)") }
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
        try await Task.sleep(for: .milliseconds(50))
        XCTAssertEqual(told.path, [1, 2])
        told.seen = []
        try await pull(from: CGPoint(x: 3, y: 400), by: CGPoint(x: 90, y: 0)) { XCTAssertEqual(told.path, [1, 2]) }
        XCTAssertEqual(told.path, [1, 2])
        // It is the same view as before, with its state.
        XCTAssertEqual(told.kept, "kept 2")
        try await pull(from: CGPoint(x: 100, y: 400), by: CGPoint(x: 280, y: 0)) { XCTAssertEqual(told.path, [1, 2]) }
        XCTAssertEqual(told.path, [1])
        try await pull(from: CGPoint(x: 100, y: 400), by: CGPoint(x: 100, y: 0)) { told.set?([1, 7, 8]) }
        XCTAssertEqual(told.path, [1, 7, 8])
        try await pull(from: CGPoint(x: 100, y: 400), by: CGPoint(x: 150, y: 0), slow: false)
        XCTAssertEqual(told.path, [1, 7])
    }
}
