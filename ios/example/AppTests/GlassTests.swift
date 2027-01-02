@_spi(Fingers) import UIKit
import XCTest
@testable import App

/// Whose a finger is that lands at the upper edge of the screen. The places are those that Apple's simulator was asked for.
@MainActor final class GlassTests: XCTestCase {
    private final class Feels: UIView {
        var felt: [CGPoint] = [], moves = 0
        override func touchesBegan(_ t: Set<UITouch>, with e: UIEvent?) { felt += t.map { $0.location(in: nil) } }
        override func touchesMoved(_ t: Set<UITouch>, with e: UIEvent?) { moves += 1 }
    }
    private final class Page: UIViewController {
        let bare: Bool
        init(bare: Bool) { self.bare = bare; super.init(nibName: nil, bundle: nil) }
        required init?(coder: NSCoder) { nil }
        override var prefersStatusBarHidden: Bool { bare }
        override func loadView() { view = Feels() }
    }
    private var window: UIWindow!
    override func setUp() async throws { window = .ofThePhone() }
    override func tearDown() async throws { window.isHidden = true }
    private func show(bare: Bool) -> Feels {
        window.rootViewController = Page(bare: bare)
        window.makeKeyAndVisible()
        window.layoutIfNeeded()
        return window.rootViewController!.view as! Feels
    }
    private func tap(_ x: CGFloat, _ y: CGFloat) { let p = CGPoint(x: x, y: y), f = Finger(p, in: UIWindow.under(p) ?? window); f.down(); f.up() }

    func testNoFingerReachesTheAppWhereTheHourIs() {
        let v = show(bare: false)
        for y in [3, 15, 30, 45, 53] as [CGFloat] { for x in [20, 100, 200, 300, 387] as [CGFloat] { tap(x, y) } }
        XCTAssertEqual(v.felt, [])
        for x in [20, 100, 200, 300, 387] as [CGFloat] { tap(x, 56) }
        XCTAssertEqual(v.felt.map(\.x), [20, 100, 200, 300, 387])
    }
    func testNorAWindowThatLiesOverTheHour() {
        _ = show(bare: false)
        let over = UIWindow(windowScene: window.windowScene!), c = Page(bare: false)
        (over.frame, over.windowLevel, over.rootViewController, over.isHidden) = (CGRect(x: 0, y: 0, width: 402, height: 200), .alert + 100, c, false)
        defer { over.isHidden = true }
        tap(100, 45); tap(100, 60)
        XCTAssertEqual((c.view as! Feels).felt, [CGPoint(x: 100, y: 60)])
    }
    /// Without the hour they reach it, but in the corners and on the island.
    func testWithoutTheHourOnlyTheGlassEnds() {
        let v = show(bare: true)
        for y in [3, 15, 30, 45, 53] as [CGFloat] { for x in [20, 100, 200, 300, 387] as [CGFloat] { tap(x, y) } }
        XCTAssertEqual(v.felt.map { "\(Int($0.x)) \(Int($0.y))" }, ["100 3", "200 3", "300 3", "100 15", "300 15", "20 30", "100 30", "300 30", "387 30", "20 45", "100 45", "300 45", "387 45", "20 53", "100 53", "200 53", "300 53", "387 53"])
    }
    func testAFingerKeepsWhatItLandedOn() {
        let v = show(bare: false), up = Finger(CGPoint(x: 100, y: 200), in: window)
        up.down(); up.move(to: CGPoint(x: 100, y: 20)); up.up()
        XCTAssertEqual(v.moves, 1)
        let down = Finger(CGPoint(x: 100, y: 20), in: window)
        down.down(); down.move(to: CGPoint(x: 100, y: 200)); down.up()
        XCTAssertEqual(v.moves, 1)
        XCTAssertEqual(v.felt.count, 1)
    }
    /// Where the hour is hidden its frame is of no height, and a tap there brings back what is scrolled all the same.
    func testAHiddenHourStillScrollsToTheTop() {
        let v = show(bare: true), m = window.windowScene!.statusBarManager!, s = UIScrollView(frame: CGRect(x: 0, y: 100, width: 402, height: 300))
        XCTAssertEqual(m.statusBarFrame.height, 0)
        (s.contentSize, s.contentInsetAdjustmentBehavior, s.contentOffset.y) = (CGSize(width: 402, height: 3000), .never, 600)
        v.addSubview(s)
        // A window over all the rest has its own, and isn't asked.
        let over = UIWindow(windowScene: window.windowScene!), c = UIViewController(), t = UIScrollView(frame: CGRect(x: 0, y: 0, width: 402, height: 90))
        (over.frame, over.windowLevel, over.rootViewController, over.isHidden) = (CGRect(x: 0, y: 0, width: 402, height: 90), .alert + 100, c, false)
        defer { over.isHidden = true }
        (t.contentSize, t.contentOffset.y) = (CGSize(width: 402, height: 3000), 600)
        c.view.addSubview(t)
        tap(80, 30)
        RunLoop.main.run(until: Date(timeIntervalSinceNow: 1.2))
        XCTAssertEqual(s.contentOffset.y, 0); XCTAssertEqual(t.contentOffset.y, 600)
        XCTAssertEqual(v.felt.count, 0)
    }
    /// The island has round ends.
    func testTheEndsOfTheIsland() {
        let v = show(bare: true)
        for (x, y) in [(136, 32), (138, 32), (264, 32), (266, 32), (142, 18), (150, 15), (200, 14), (200, 16), (200, 50), (200, 51)] as [(CGFloat, CGFloat)] { tap(x, y) }
        XCTAssertEqual(v.felt.map { "\(Int($0.x)) \(Int($0.y))" }, ["136 32", "266 32", "142 18", "150 15", "200 14", "200 51"])
    }
    /// A tap on the hour brings back what is scrolled, also under a window that has nothing to bring back.
    func testATapOnTheHourScrollsToTheTop() {
        final class Asked: NSObject, UIScrollViewDelegate {
            var lets = false, said: [String] = []
            func scrollViewShouldScrollToTop(_ s: UIScrollView) -> Bool { said.append("may it"); return lets }
            func scrollViewDidScrollToTop(_ s: UIScrollView) { said.append("is there") }
        }
        let v = show(bare: false), s = UIScrollView(frame: CGRect(x: 0, y: 100, width: 402, height: 300)), asked = Asked()
        (s.contentSize, s.contentInsetAdjustmentBehavior, s.contentOffset.y, s.delegate) = (CGSize(width: 402, height: 3000), .never, 600, asked)
        v.addSubview(s)
        let over = UIWindow(windowScene: window.windowScene!)
        (over.frame, over.windowLevel, over.rootViewController, over.isHidden) = (CGRect(x: 0, y: 0, width: 402, height: 90), .alert, UIViewController(), false)
        defer { over.isHidden = true }
        tap(80, 30)
        RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.1))
        XCTAssertEqual(asked.said, ["may it"]); XCTAssertEqual(s.contentOffset.y, 600)
        asked.lets = true
        tap(80, 30)
        for _ in 0..<50 where asked.said.count < 3 { RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.1)) }
        XCTAssertEqual(asked.said, ["may it", "may it", "is there"]); XCTAssertEqual(s.contentOffset.y, 0)
    }
}
