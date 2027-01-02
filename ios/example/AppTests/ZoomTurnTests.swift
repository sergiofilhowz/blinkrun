@_spi(Modules) import UIKit
import XCTest

/// Screens that grow out of a view. Nothing of it is measured yet but what an app is asked.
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
}
