import XCTest

/// What a layer's presentation is before the next picture, which of several movements comes first, and who hears first that they are over. Measured on an iPhone.
@MainActor final class LastPictureTests: XCTestCase {
    private var window: UIWindow!, v: UIView!
    override func setUp() async throws {
        window = .ofThePhone()
        window.isHidden = false
        v = UIView(frame: CGRect(x: 20, y: 200, width: 60, height: 60))
        window.addSubview(v)
        await arrives()
    }
    override func tearDown() async throws { window.isHidden = true }
    private var shown: CGFloat { v.layer.presentation()!.frame.minX }
    private func basic(_ key: String, _ from: CGFloat, _ to: CGFloat, _ d: Double = 1) -> CABasicAnimation { let a = CABasicAnimation(keyPath: key); (a.fromValue, a.toValue, a.duration) = (from, to, d); return a }

    func testItIsAsInTheLastPicture() {
        v.frame.origin.x = 120
        v.alpha = 0.5
        XCTAssertEqual(shown, 20)
        XCTAssertEqual(v.layer.presentation()!.opacity, 1)
        XCTAssertEqual(window.layer.presentation()!.sublayers!.last!.opacity, 1)
        CATransaction.flush()
        XCTAssertEqual(shown, 120)
        XCTAssertEqual(v.layer.presentation()!.opacity, 0.5)
    }
    /// Who takes a movement out may still ask where it was.
    func testWhatWasTakenOutIsStillThere() async {
        UIView.animate(withDuration: 1, delay: 0, options: .curveLinear) { v.frame.origin.x = 220 }
        XCTAssertEqual(shown, 20)
        await until { shown > 30 }
        v.layer.removeAllAnimations()
        XCTAssertNil(v.layer.animationKeys())
        XCTAssertEqual(v.frame.minX, 220)
        XCTAssertTrue((30..<220).contains(shown), "\(shown)")
        v.frame.origin.x = 20
        XCTAssertTrue((30..<220).contains(shown), "\(shown)")
        CATransaction.flush()
        XCTAssertEqual(shown, 20)
    }
    /// What came since the last picture goes before what was there, in its own order.
    func testTheOrderOfSeveral() {
        v.layer.add(basic("position.x", 100, 300, 20), forKey: "app")
        CATransaction.flush()
        UIView.animate(withDuration: 20) { v.frame.origin.x = 200 }
        XCTAssertEqual(v.layer.animationKeys(), ["position", "app"])
        CATransaction.flush()
        XCTAssertEqual(shown, 70, accuracy: 1, "the app's own says all of it")
        UIView.animate(withDuration: 20) { v.frame.origin.x = 20; v.alpha = 0.5 }
        XCTAssertEqual(v.layer.animationKeys(), ["position-2", "opacity", "position", "app"])
        CATransaction.flush()
        v.layer.add(basic("position.x", 0, 0), forKey: nil)
        XCTAssertEqual(v.layer.animationKeys(), ["position-2", "opacity", "position", "app"], "one without a key has none")
        CATransaction.flush()
        v.layer.add(basic("position.x", 50, 50, 20), forKey: "app")
        XCTAssertEqual(v.layer.animationKeys(), ["app", "position-2", "opacity", "position"])
        v.layer.add(basic("position.y", 50, 50, 20), forKey: "y")
        XCTAssertEqual(v.layer.animationKeys(), ["app", "y", "position-2", "opacity", "position"])
        v.layer.removeAllAnimations()
        XCTAssertNil(v.layer.animationKeys())
    }
    private final class Ears: NSObject, CAAnimationDelegate {
        let name: String, says: (String) -> Void
        init(_ n: String, _ f: @escaping (String) -> Void) { (name, says) = (n, f) }
        func animationDidStart(_ a: CAAnimation) { says("\(name) starts") }
        func animationDidStop(_ a: CAAnimation, finished: Bool) { says("\(name) stops \(finished)") }
    }
    /// The last layer first, and of a layer the last movement first; the transaction before those that were in it.
    func testWhoHearsFirst() async {
        var heard: [String] = []
        func add(_ n: String, _ to: UIView, _ d: Double = 0.05, key: String? = nil) { let a = basic("opacity", 0, 1, d); a.delegate = Ears(n) { heard.append($0) }; to.layer.add(a, forKey: key ?? n) }
        func transaction(_ n: String, flushes: Bool = false, _ f: () -> Void) {
            CATransaction.begin()
            CATransaction.setCompletionBlock { heard.append("\(n) over") }
            f()
            CATransaction.commit()
            if flushes { CATransaction.flush() }
        }
        let w = UIView(frame: v.frame)
        window.addSubview(w)
        await arrives()
        transaction("none") {}
        XCTAssertEqual(heard, [], "not while it is closed")
        await until { !heard.isEmpty }
        XCTAssertEqual(heard, ["none over"])
        heard = []
        transaction("all") { add("a", v); add("c", w); add("b", v) }
        await until { heard.count == 7 }
        XCTAssertEqual(heard, ["c starts", "b starts", "a starts", "c stops true", "b stops true", "all over", "a stops true"])
        heard = []
        transaction("one", flushes: true) { add("a", v) }
        XCTAssertEqual(heard, [], "who flushes goes on first")
        await until { heard.count == 3 }
        XCTAssertEqual(heard, ["a starts", "one over", "a stops true"])
        heard = []
        transaction("one") { add("a", v, 20, key: "x") }
        await until { heard == ["a starts"] }
        add("b", v, 20, key: "x")
        await until { heard.count == 4 }
        XCTAssertEqual(heard, ["a starts", "one over", "b starts", "a stops false"])
        v.layer.removeAllAnimations()
    }
    /// What is said of a transaction that nobody opened holds for this turn of the loop.
    func testWhatNobodyOpened() async {
        CATransaction.setAnimationDuration(3)
        CATransaction.setDisableActions(true)
        XCTAssertEqual(CATransaction.animationDuration(), 3)
        await until { !CATransaction.disableActions() }
        XCTAssertEqual(CATransaction.animationDuration(), 0.25)
    }
}
