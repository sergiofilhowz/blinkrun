import UIKit
import XCTest

/// One child in the place of another, and the guides of old
@MainActor final class ChildTests: XCTestCase {
    private final class Page: UIViewController {
        var did: [String] = []
        override func viewWillAppear(_ a: Bool) { did.append("will") }
        override func viewDidAppear(_ a: Bool) { did.append("did") }
        override func viewWillDisappear(_ a: Bool) { did.append("goes") }
        override func viewDidDisappear(_ a: Bool) { did.append("gone") }
    }
    private func wait(_ s: Double) { RunLoop.main.run(until: Date(timeIntervalSinceNow: s)) }

    func testOneTakesThePlaceOfAnother() {
        let w = UIWindow.ofThePhone(), root = UIViewController(), a = Page(), b = Page()
        w.rootViewController = root
        w.makeKeyAndVisible()
        for c in [a, b] { root.addChild(c) }
        root.view.addSubview(a.view)
        wait(0.05)
        (a.did, b.did) = ([], [])
        var done = false
        root.transition(from: a, to: b, duration: 0.05, options: [], animations: { b.view.alpha = 0.5 }) { _ in done = true }
        XCTAssertTrue(b.view.superview === root.view)
        wait(0.2)
        XCTAssertTrue(done)
        XCTAssertNil(a.view.superview)
        XCTAssertEqual(a.did, ["goes", "gone"])
        XCTAssertEqual(b.did, ["will", "did"])
        w.isHidden = true
    }
    func testTheGuidesOfOld() {
        let w = UIWindow.ofThePhone(), c = UIViewController(), v = UIView()
        w.rootViewController = c
        w.makeKeyAndVisible()
        v.translatesAutoresizingMaskIntoConstraints = false
        c.view.addSubview(v)
        NSLayoutConstraint.activate([v.topAnchor.constraint(equalTo: c.topLayoutGuide.bottomAnchor), v.bottomAnchor.constraint(equalTo: c.bottomLayoutGuide.topAnchor), v.leadingAnchor.constraint(equalTo: c.view.leadingAnchor), v.widthAnchor.constraint(equalToConstant: 50)])
        w.layoutIfNeeded()
        XCTAssertEqual(v.frame, CGRect(x: 0, y: 62, width: 50, height: 778))
        XCTAssertEqual(c.topLayoutGuide.length, 62)
        w.isHidden = true
    }
}
