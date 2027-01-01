import UIKit
import XCTest

/// What falls, is pushed, hangs and hits something. Where the things are, and when, is as Apple's simulator has it, by the animator's own clock.
@MainActor final class DynamicsTests: XCTestCase {
    private var window: UIWindow!
    override func setUp() async throws { window = UIWindow.ofThePhone(); window.rootViewController = UIViewController(); window.makeKeyAndVisible(); window.layoutIfNeeded() }
    override func tearDown() async throws { window.isHidden = true }
    private func box(_ x: CGFloat, _ y: CGFloat, _ side: CGFloat = 50) -> UIView { let v = UIView(frame: CGRect(x: x, y: y, width: side, height: side)); window.rootViewController!.view.addSubview(v); return v }
    /// Where the first of them is after so many pictures of a sixtieth of a second, and how it is turned. A computer with much to do leaves
    /// pictures out: then it is all done again.
    private func run(_ v: UIView, _ times: [Int], _ all: () -> [UIDynamicBehavior]) async -> [Int: (x: CGFloat, y: CGFloat, turn: CGFloat)] {
        let was = v.center
        for _ in 0..<20 { (v.transform, v.center) = (.identity, was); let at = await once(v, all(), times); if times.allSatisfy({ at[$0] != nil }) { return at } }
        return [:]
    }
    private func once(_ v: UIView, _ all: [UIDynamicBehavior], _ times: [Int]) async -> [Int: (x: CGFloat, y: CGFloat, turn: CGFloat)] {
        let a = UIDynamicAnimator(referenceView: window.rootViewController!.view), watch = UIDynamicBehavior()
        var seen: [Int: (x: CGFloat, y: CGFloat, turn: CGFloat)] = [:]
        watch.action = { seen[Int((a.elapsedTime * 60).rounded())] = (v.center.x, v.center.y, atan2(v.transform.b, v.transform.a)) }
        for b in all + [watch] { a.addBehavior(b) }
        let end = Date().addingTimeInterval(4)
        while a.isRunning, a.elapsedTime * 60 < Double(times.max()!) + 0.5, Date() < end { try? await Task.sleep(for: .milliseconds(5)) }
        a.removeAllBehaviors()
        return seen
    }
    func testWhatFallsIsPushedAndHangs() async {
        let falls = box(100, 100), pushed = box(20, 300), spins = box(100, 300), hangs = box(200, 200)
        var at = await run(falls, [6, 30]) { [UIGravityBehavior(items: [falls])] }
        XCTAssertEqual(at[6]?.y ?? 0, 129.667, accuracy: 0.01)
        var p: UIPushBehavior?
        at = await run(pushed, [6, 12]) { let one = UIPushBehavior(items: [pushed], mode: .instantaneous); one.setAngle(0, magnitude: 1); p = one; return [one] }
        XCTAssertEqual(at[6]?.x ?? 0, 81.333, accuracy: 0.01)
        XCTAssertEqual(p?.active, false)
        // Beside its middle it turns it too.
        at = await run(spins, [6]) {
            let q = UIPushBehavior(items: [spins], mode: .instantaneous)
            q.pushDirection = CGVector(dx: 1, dy: 0)
            q.setTargetOffsetFromCenter(UIOffset(horizontal: 0, vertical: -20), for: spins)
            return [q]
        }
        XCTAssertEqual(at[6]?.turn ?? 0, 1.751, accuracy: 0.002)
        var rod: UIAttachmentBehavior?
        at = await run(hangs, [6]) { let one = UIAttachmentBehavior(item: hangs, attachedToAnchor: CGPoint(x: 150, y: 150)); rod = one; return [UIGravityBehavior(items: [hangs]), one] }
        XCTAssertEqual(rod?.length ?? 0, 106.066, accuracy: 0.01)
        XCTAssertEqual(at[6]?.x ?? 0, 222.667, accuracy: 0.4)
    }
    private final class Ears: NSObject, UICollisionBehaviorDelegate, UIDynamicAnimatorDelegate {
        var said: [String] = []
        func collisionBehavior(_ b: UICollisionBehavior, beganContactFor i: any UIDynamicItem, withBoundaryIdentifier id: (any NSCopying)?, at p: CGPoint) { said.append("meets \(id as? String ?? "nil")") }
        func collisionBehavior(_ b: UICollisionBehavior, endedContactFor i: any UIDynamicItem, withBoundaryIdentifier id: (any NSCopying)?) { said.append("leaves") }
        func dynamicAnimatorDidPause(_ a: UIDynamicAnimator) { said.append("rests") }
        func dynamicAnimatorWillResume(_ a: UIDynamicAnimator) { said.append("goes") }
    }
    func testWhatHitsTheFloorBouncesAndRests() async {
        let v = box(100, 660), c = UICollisionBehavior(items: [v]), ears = Ears(), a = UIDynamicAnimator(referenceView: window.rootViewController!.view)
        c.addBoundary(withIdentifier: "floor" as NSString, from: CGPoint(x: 0, y: 740), to: CGPoint(x: 402, y: 740))
        (c.collisionDelegate, a.delegate) = (ears, ears)
        a.addBehavior(UIGravityBehavior(items: [v]))
        a.addBehavior(c)
        let end = Date().addingTimeInterval(4)
        while a.isRunning, Date() < end { try? await Task.sleep(for: .milliseconds(20)) }
        XCTAssertEqual(ears.said.first, "goes")
        XCTAssertEqual(ears.said.last, "rests")
        XCTAssertEqual(ears.said.dropFirst().first, "meets floor")
        XCTAssertEqual(v.center.y, 714, accuracy: 1.2)
        XCTAssertEqual(v.center.x, 125, accuracy: 0.4)
    }
}
