import SwiftUI
import UIKit
import XCTest

/// Writes down what a controller hears.
private final class Told: UIViewController {
    var all: [String] = [], may = UIInterfaceOrientationMask.allButUpsideDown
    override var supportedInterfaceOrientations: UIInterfaceOrientationMask { may }
    private func say(_ s: String) { all.append(s) }
    private func said(_ i: UIEdgeInsets) -> String { [i.top, i.left, i.bottom, i.right].map { "\(Int($0))" }.joined(separator: " ") }
    private var state: String { "\(Int(view.bounds.width))x\(Int(view.bounds.height)) \(traitCollection.verticalSizeClass == .compact ? "low" : "high")" }
    override func viewWillTransition(to size: CGSize, with c: any UIViewControllerTransitionCoordinator) {
        say("goes to \(Int(size.width))x\(Int(size.height)) from \(state)")
        super.viewWillTransition(to: size, with: c)
        c.animate { _ in self.say("along \(self.state)") } completion: { _ in self.say("there \(self.state)") }
    }
    override func viewSafeAreaInsetsDidChange() { super.viewSafeAreaInsetsDidChange(); say("clear of \(said(view.safeAreaInsets))") }
    override func viewDidLoad() {
        super.viewDidLoad()
        registerForTraitChanges([UITraitVerticalSizeClass.self]) { (c: Told, old: UITraitCollection) in c.say("class \(old.verticalSizeClass.rawValue) to \(c.traitCollection.verticalSizeClass.rawValue)") }
    }
}
private struct Room: View {
    let say: (String) -> Void
    @Environment(\.verticalSizeClass) private var tall
    var body: some View {
        GeometryReader { g in
            let now = "\(Int(g.size.width))x\(Int(g.size.height)) \(Int(g.safeAreaInsets.top)) \(Int(g.safeAreaInsets.leading)) \(Int(g.safeAreaInsets.bottom)) \(Int(g.safeAreaInsets.trailing))"
            Color.clear.onChange(of: now, initial: true) { _, v in say(v) }.onChange(of: tall) { _, v in say(v == .compact ? "low" : "high") }
        }
    }
}

/// The phone on its side. The numbers are those of an iPhone 17.
@MainActor final class TurnTests: XCTestCase {
    private var window: UIWindow!, scene: UIWindowScene!
    private func open(_ c: UIViewController) { window = .ofThePhone(); scene = window.windowScene; window.rootViewController = c; window.makeKeyAndVisible(); window.layoutIfNeeded() }
    private func stand(_ m: UIInterfaceOrientationMask) async -> String? {
        var wrong: String?
        scene.requestGeometryUpdate(.iOS(interfaceOrientations: m)) { wrong = $0.localizedDescription }
        try? await Task.sleep(for: .milliseconds(900))
        return wrong
    }
    override func tearDown() async throws { if let scene { scene.requestGeometryUpdate(.iOS(interfaceOrientations: .portrait)) }; window?.isHidden = true; window = nil; try await Task.sleep(for: .milliseconds(700)) }

    func testAControllerHearsOfEachStep() async {
        let c = Told()
        open(c)
        XCTAssertEqual(c.all, ["clear of 62 0 34 0"])
        c.all = []
        let wrong = await stand(.landscapeRight)
        XCTAssertNil(wrong)
        XCTAssertEqual(scene.interfaceOrientation, .landscapeRight)
        XCTAssertEqual(UIScreen.main.bounds, CGRect(x: 0, y: 0, width: 874, height: 402))
        XCTAssertEqual(c.all.filter { !$0.hasSuffix("20 0") }, ["goes to 874x402 from 402x874 high", "class 2 to 1", "clear of 0 62 20 62", "along 874x402 low", "there 874x402 low"])
        c.all = []
        _ = await stand(.portrait)
        XCTAssertEqual(c.all.first, "goes to 402x874 from 874x402 low")
        XCTAssertEqual(c.all.last, "there 402x874 high")
    }
    func testAWayThatTheControllerDoesntStandIsAnError() async {
        let c = Told()
        c.may = .portrait
        open(c)
        let wrong = await stand(.landscapeRight)
        XCTAssertEqual(wrong, "None of the requested orientations are supported by the view controller. Requested: landscapeRight; Supported: portrait")
        XCTAssertEqual(scene.interfaceOrientation, .portrait)
    }
    func testAViewOfSwiftUISeesItsRoomThenItsClass() async {
        var all: [String] = []
        open(UIHostingController(rootView: Room { all.append($0) }))
        _ = await stand(.landscapeLeft)
        _ = await stand(.portrait)
        XCTAssertEqual(all, ["402x778 62 0 34 0", "750x382 0 62 20 62", "low", "402x778 62 0 34 0", "high"])
    }
    /// The bars are lower, and tabs have their picture beside their name.
    func testBarsGetLower() async {
        let root = UIViewController(), tabs = UITabBarController(), pages = UINavigationController(rootViewController: root)
        root.title = "One"
        pages.tabBarItem = UITabBarItem(title: "One", image: UIImage(systemName: "star"), tag: 0)
        tabs.viewControllers = [pages]
        open(tabs)
        XCTAssertEqual(root.view.safeAreaInsets, UIEdgeInsets(top: 116, left: 0, bottom: 83, right: 0))
        _ = await stand(.landscapeRight)
        XCTAssertEqual(root.view.safeAreaInsets, UIEdgeInsets(top: 78, left: 62, bottom: 64, right: 62))
    }
}
