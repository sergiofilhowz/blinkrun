@_spi(Fingers) import UIKit
import SwiftUI
import XCTest

/// What a transaction says of a scroll view that the app moves, or makes longer.
@MainActor final class PaceTests: XCTestCase {
    private var window: UIWindow!
    override func tearDown() async throws { window.isHidden = true }
    private final class Hold { var go: ((Transaction, ScrollPosition, CGFloat) -> Void)? }
    private struct Long: View {
        let hold: Hold
        @State private var place = ScrollPosition()
        @State private var high: CGFloat = 3000
        var body: some View {
            ScrollView { Color.red.frame(height: high) }.defaultScrollAnchor(.bottom, for: .sizeChanges).scrollPosition($place)
                .onAppear { hold.go = { t, p, h in withTransaction(t) { place = p; high = h } } }
        }
    }
    private func scroll(_ v: UIView) -> UIScrollView? { v as? UIScrollView ?? v.subviews.lazy.compactMap { self.scroll($0) }.first }
    private func long() -> (Hold, UIScrollView) {
        let h = Hold()
        window = .ofThePhone()
        window.rootViewController = UIHostingController(rootView: Long(hold: h).ignoresSafeArea())
        window.makeKeyAndVisible()
        window.layoutIfNeeded()
        return (h, scroll(window)!)
    }
    /// Who scrolls on stops where the app puts it, unless the app says that he goes on from there.
    func testAPositionThatIsSaidMayKeepThePace() {
        for keeps in [false, true] {
            let (h, v) = long(), f = Finger(CGPoint(x: 200, y: 700), in: window)
            f.down()
            for i in 1...6 { f.move(to: CGPoint(x: 200, y: 700 - 40 * i)); RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.016)) }
            f.up()
            XCTAssertTrue(v.isDecelerating)
            var t = Transaction()
            t.scrollPositionUpdatePreservesVelocity = keeps
            h.go!(t, ScrollPosition(y: 1000), 3000)
            window.layoutIfNeeded()
            XCTAssertEqual(v.contentOffset.y, 1000)
            XCTAssertEqual(v.isDecelerating, keeps)
            RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.1))
            XCTAssertEqual(v.contentOffset.y > 1010, keeps)
            window.isHidden = true
        }
    }
    /// What holds on to its end as it grows doesn't where the app says so.
    func testAnEndThatIsHeldMayBeLeft() {
        for stays in [false, true] {
            let (h, v) = long(), end = 3000 - v.bounds.height
            v.contentOffset.y = end
            var t = Transaction()
            if stays { t.scrollContentOffsetAdjustmentBehavior = .disabled }
            h.go!(t, ScrollPosition(), 3200)
            window.layoutIfNeeded()
            XCTAssertEqual(v.contentOffset.y, stays ? end : end + 200)
            window.isHidden = true
        }
    }
}
