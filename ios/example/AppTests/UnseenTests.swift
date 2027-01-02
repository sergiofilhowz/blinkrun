import XCTest

/// What is in nothing that a screen shows has no picture, isn't drawn, and nothing in it moves. Measured on an iPhone.
@MainActor final class UnseenTests: XCTestCase {
    private func box(_ over: UIView?) -> UIView { let v = UIView(frame: CGRect(x: 0, y: 100, width: 50, height: 50)); over?.addSubview(v); return v }
    private func sceneless() -> UIWindow { let w = UIWindow(frame: CGRect(x: 0, y: 0, width: 402, height: 874)); w.rootViewController = UIViewController(); w.isHidden = false; w.layoutIfNeeded(); return w }

    /// Of a window without a scene, of one that is hidden, and of a view that is nowhere
    func testAnimationsAreOverAtOnce() async {
        let w = sceneless(), hidden = UIWindow.ofThePhone()
        for v in [box(w.rootViewController!.view), box(hidden), box(nil)] {
            let from = CACurrentMediaTime(), over = expectation(description: "over")
            UIView.animate(withDuration: 2) { v.frame.origin.x = 200 } completion: { XCTAssertFalse($0); over.fulfill() }
            XCTAssertNil(v.layer.presentation())
            XCTAssertEqual(v.layer.animationKeys(), ["position"])
            await fulfillment(of: [over], timeout: 1)
            XCTAssertLessThan(CACurrentMediaTime() - from, 1)
            XCTAssertNil(v.layer.animationKeys())
            XCTAssertEqual(v.frame.minX, 200)
        }
    }
    func testAnAnimatorIsAtItsEnd() async {
        let v = box(sceneless().rootViewController!.view), a = UIViewPropertyAnimator(duration: 2, curve: .linear) { v.frame.origin.x = 200 }, over = expectation(description: "over")
        a.addCompletion { XCTAssertEqual($0, .end); over.fulfill() }
        a.startAnimation()
        await fulfillment(of: [over], timeout: 1)
        XCTAssertEqual(a.state, .inactive)
        XCTAssertFalse(a.isRunning)
    }
    /// A delegate hears that it begins, and that it came to no end; a transaction that all in it is over.
    func testWhoWaitsIsTold() async {
        final class Ears: NSObject, CAAnimationDelegate {
            var heard: [String] = []
            func animationDidStart(_ a: CAAnimation) { heard.append("starts") }
            func animationDidStop(_ a: CAAnimation, finished: Bool) { heard.append("stops \(finished)") }
        }
        let v = box(sceneless().rootViewController!.view), ears = Ears(), a = CABasicAnimation(keyPath: "opacity"), over = expectation(description: "over")
        (a.fromValue, a.toValue, a.duration, a.repeatCount, a.delegate) = (0, 1, 2, .infinity, ears)
        CATransaction.begin()
        CATransaction.setCompletionBlock { over.fulfill() }
        v.layer.add(a, forKey: "a")
        CATransaction.commit()
        XCTAssertEqual(ears.heard, [])
        await fulfillment(of: [over], timeout: 1)
        XCTAssertEqual(ears.heard, ["starts", "stops false"])
    }
    /// A transaction is over when the last of what was set going in it is, and in those within it
    func testATransactionWaitsForThoseWithin() async {
        let w = UIWindow.ofThePhone()
        w.isHidden = false
        defer { w.isHidden = true }
        let v = box(w), over = expectation(description: "over")
        var inner = false
        func go(_ key: String, _ d: Double) { let a = CABasicAnimation(keyPath: key); (a.fromValue, a.toValue, a.duration) = (0, 1, d); v.layer.add(a, forKey: key) }
        CATransaction.begin()
        CATransaction.setCompletionBlock { XCTAssertTrue(inner); over.fulfill() }
        CATransaction.begin()
        CATransaction.setCompletionBlock { inner = true }
        go("opacity", 0.1)
        CATransaction.commit()
        CATransaction.commit()
        XCTAssertFalse(inner)
        await fulfillment(of: [over], timeout: 2)
        // One that is taken out is over, too.
        let taken = expectation(description: "taken")
        CATransaction.begin()
        CATransaction.setCompletionBlock { taken.fulfill() }
        go("opacity", 100)
        CATransaction.commit()
        v.layer.removeAllAnimations()
        await fulfillment(of: [taken], timeout: 1)
    }
    func testNobodyIsAskedToDraw() async {
        final class Drawn: UIView { var n = 0; override func draw(_ r: CGRect) { n += 1 } }
        let w = sceneless(), v = Drawn(frame: CGRect(x: 0, y: 0, width: 10, height: 10))
        w.addSubview(v)
        await arrives()
        XCTAssertEqual(v.n, 0)
        XCTAssertTrue(v.layer.needsDisplay())
        w.windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene
        await arrives()
        XCTAssertEqual(v.n, 1)
        XCTAssertNotNil(v.layer.presentation())
        w.isHidden = true
    }
    /// A screen is there within a few pictures.
    func testScreensComeAtOnce() async {
        let w = sceneless(), c = UIViewController(), over = expectation(description: "over"), from = CACurrentMediaTime()
        w.rootViewController!.present(c, animated: true) { over.fulfill() }
        await fulfillment(of: [over], timeout: 1)
        XCTAssertLessThan(CACurrentMediaTime() - from, 0.3)
        XCTAssertTrue(c.view.window === w)
    }
}
