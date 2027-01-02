@_spi(Modules) import QuartzCore
import UIKit
import XCTest

/// Movements that may be held, turned round and moved by a finger, and those that are said step by step
@MainActor final class AnimatorTests: XCTestCase {
    private var window: UIWindow!, v: UIView!
    override func setUp() async throws {
        window = UIWindow.ofThePhone(UIScreen.main.bounds)
        window.rootViewController = UIViewController()
        window.isHidden = false
        v = UIView(frame: CGRect(x: 0, y: 200, width: 50, height: 50))
        window.rootViewController!.view.addSubview(v)
        Frame.stands = CACurrentMediaTime()
    }
    override func tearDown() async throws { Frame.stands = nil; window.isHidden = true }
    private func turn(_ s: Double = 0.01) { RunLoop.main.run(until: Date(timeIntervalSinceNow: s)) }
    private var x: CGFloat { v.layer.presentation()!.position.x }

    func testAFingerMovesIt() {
        let a = UIViewPropertyAnimator(duration: 1, curve: .linear) { self.v.center.x = 225; self.v.alpha = 0 }
        XCTAssertEqual(a.state, .inactive)
        XCTAssertEqual(v.center.x, 25)
        a.fractionComplete = 0.25
        XCTAssertEqual(a.state, .active)
        XCTAssertFalse(a.isRunning)
        XCTAssertEqual(v.center.x, 225)
        XCTAssertEqual(x, 75, accuracy: 0.001)
        XCTAssertEqual(v.layer.presentation()!.opacity, 0.75, accuracy: 0.001)
        a.fractionComplete = 0.5
        XCTAssertEqual(x, 125, accuracy: 0.001)
        a.stopAnimation(false)
        XCTAssertEqual(a.state, .stopped)
        XCTAssertEqual(v.center.x, 125, accuracy: 0.001)
        a.finishAnimation(at: .start)
        XCTAssertEqual(v.center.x, 25)
        XCTAssertEqual(v.alpha, 1)
        XCTAssertEqual(a.state, .inactive)
    }
    func testItTurnsRound() {
        var ended: [UIViewAnimatingPosition] = []
        let a = UIViewPropertyAnimator(duration: 0.1, curve: .linear) { self.v.center.x = 225; self.v.backgroundColor = .red }
        v.backgroundColor = .blue
        a.addCompletion { ended.append($0) }
        a.startAnimation()
        XCTAssertTrue(a.isRunning)
        Frame.stands! += 0.05
        XCTAssertEqual(x, 125, accuracy: 0.001)
        a.isReversed = true
        Frame.stands! += 0.025
        XCTAssertEqual(x, 75, accuracy: 0.001)
        turn(0.15)
        XCTAssertEqual(ended, [.start])
        XCTAssertEqual(v.center.x, 25)
        XCTAssertEqual(v.backgroundColor, .blue)
    }
    func testStepsGoOneAfterTheOther() {
        UIView.animateKeyframes(withDuration: 1, delay: 0, options: [], animations: {
            UIView.addKeyframe(withRelativeStartTime: 0, relativeDuration: 0.25) { self.v.center.x = 125 }
            UIView.addKeyframe(withRelativeStartTime: 0.5, relativeDuration: 0.5) { self.v.center.x = 25 }
        })
        let a = v.layer.animation(forKey: "position") as! CAKeyframeAnimation
        XCTAssertEqual(a.keyTimes, [0, 0.25, 0.5, 1])
        XCTAssertEqual(a.values?.map { ($0 as! CGPoint).x }, [25, 125, 125, 25])
    }
    func testWhatIsWithinAnotherLastsAsLong() {
        UIView.animate(withDuration: 0.6) { UIView.animate(withDuration: 0.1) { self.v.center.x = 125 } }
        XCTAssertEqual(v.layer.animation(forKey: "position")!.duration, 0.6)
    }
    func testOneMayWaitForIt() async {
        Frame.stands = nil
        let done = await UIView.animateKeyframes(withDuration: 0.02, delay: 0) { self.v.center.x = 125 }
        XCTAssertTrue(done)
        XCTAssertNil(v.layer.animationKeys())
    }
    /// What an app changes when it is told that the keys come goes as they do, whatever it asks for; where the keys are is there at once.
    func testWhatGoesWithTheKeys() async {
        let w = UIWindow.ofThePhone(), c = UIViewController(), f = UITextField(frame: CGRect(x: 20, y: 100, width: 200, height: 40)), a = UIView(frame: CGRect(x: 0, y: 200, width: 40, height: 40)), b = UIView(frame: CGRect(x: 60, y: 200, width: 40, height: 40))
        w.rootViewController = c
        w.makeKeyAndVisible()
        for v in [f, a, b] { c.view.addSubview(v) }
        var said: [String] = [], frames: [CGRect] = []
        let names = [("will", UIResponder.keyboardWillShowNotification), ("did", UIResponder.keyboardDidShowNotification), ("hides", UIResponder.keyboardWillHideNotification)]
        let heard = names.map { n, name in
            NotificationCenter.default.addObserver(forName: name, object: nil, queue: nil) { note in
                MainActor.assumeIsolated {
                    said.append("\(n) \(UIView.inheritedAnimationDuration)")
                    frames += [UIResponder.keyboardFrameBeginUserInfoKey, UIResponder.keyboardFrameEndUserInfoKey].compactMap { (note.userInfo?[$0] as? NSValue)?.cgRectValue }
                    guard n == "will" else { return }
                    a.center.y = 300
                    UIView.animate(withDuration: 2) { b.center.y = 300 }
                }
            }
        }
        defer { heard.forEach(NotificationCenter.default.removeObserver); w.isHidden = true }
        f.becomeFirstResponder()
        XCTAssertEqual(said, [], "one is told in the next turn")
        try? await Task.sleep(for: .milliseconds(20))
        XCTAssertEqual(said, ["will 0.3833"])
        XCTAssertEqual(frames.first, .zero)
        XCTAssertEqual(frames.last?.maxY, 874)
        for v in [a, b] {
            let s = v.layer.animation(forKey: "position") as? CASpringAnimation
            XCTAssertEqual(s?.stiffness ?? 0, 555.027, accuracy: 0.001)
            XCTAssertEqual(s?.damping ?? 0, 47.118, accuracy: 0.001)
            XCTAssertEqual(s?.duration, 0.3833)
        }
        try? await Task.sleep(for: .milliseconds(450))
        XCTAssertEqual(said, ["will 0.3833", "did 0.0"])
        UIView.performWithoutAnimation { _ = f.resignFirstResponder() }
        XCTAssertEqual(said.last, "hides 0.0")
    }
}
