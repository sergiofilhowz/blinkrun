import SwiftUI
import XCTest
@testable import App

/// Anchors by themselves: what a constraint says of its ends, and how far it is from one to another.
@MainActor final class AnchorTests: XCTestCase {
    private func box(_ n: Int) -> (UIView, [UIView]) {
        let v = UIView(frame: CGRect(x: 0, y: 0, width: 200, height: 100)), all = (0..<n).map { _ in UIView() }
        for one in all { one.translatesAutoresizingMaskIntoConstraints = false; v.addSubview(one) }
        return (v, all)
    }
    func testAConstraintGivesItsAnchorsBack() {
        let (v, all) = box(1), c = all[0].leadingAnchor.constraint(equalTo: v.leadingAnchor, constant: 3), w = all[0].widthAnchor.constraint(equalToConstant: 5)
        XCTAssertEqual(c.firstAnchor, all[0].leadingAnchor)
        XCTAssertEqual(c.secondAnchor, v.leadingAnchor)
        XCTAssertNotEqual(c.firstAnchor, c.secondAnchor)
        XCTAssertNotEqual(c.firstAnchor, all[0].leftAnchor)
        XCTAssertEqual(c.firstAnchor, NSLayoutConstraint(item: all[0], attribute: .leading, relatedBy: .equal, toItem: nil, attribute: .notAnAttribute, multiplier: 1, constant: 0).firstAnchor)
        XCTAssertEqual(w.firstAnchor, all[0].widthAnchor)
        XCTAssertNil(w.secondAnchor)
    }
    /// A quarter of the height from the top, as a panel stands; and the gaps at both sides as wide as each other.
    func testHowFarItIsFromOneToAnother() {
        let (v, all) = box(2), a = all[0], b = all[1]
        NSLayoutConstraint.activate([
            v.topAnchor.anchorWithOffset(to: a.topAnchor).constraint(equalTo: v.heightAnchor, multiplier: 0.25), a.heightAnchor.constraint(equalToConstant: 10),
            a.widthAnchor.constraint(equalToConstant: 40), b.widthAnchor.constraint(equalToConstant: 30), b.heightAnchor.constraint(equalToConstant: 10),
            a.bottomAnchor.anchorWithOffset(to: b.topAnchor).constraint(equalToConstant: -4),
            v.leadingAnchor.anchorWithOffset(to: a.leadingAnchor).constraint(equalTo: a.trailingAnchor.anchorWithOffset(to: b.leadingAnchor)),
            b.trailingAnchor.anchorWithOffset(to: v.trailingAnchor).constraint(equalTo: v.leadingAnchor.anchorWithOffset(to: a.leadingAnchor), multiplier: 2, constant: 10),
        ])
        v.layoutIfNeeded()
        XCTAssertEqual(a.frame, CGRect(x: 30, y: 25, width: 40, height: 10))
        XCTAssertEqual(b.frame, CGRect(x: 100, y: 31, width: 30, height: 10))
        v.semanticContentAttribute = .forceRightToLeft
        v.setNeedsLayout(); v.tiedAgain(); v.layoutIfNeeded()
        XCTAssertEqual(a.frame.minX, 130)
        XCTAssertEqual(b.frame.minX, 70)
    }
    func testWhatIsTakenAwayTiesNothingAnyMore() {
        let (v, all) = box(2), c = v.topAnchor.anchorWithOffset(to: all[0].topAnchor).constraint(equalTo: all[1].heightAnchor)
        c.isActive = true
        all[1].removeFromSuperview()
        XCTAssertFalse(c.isActive)
    }
    private struct Dresses: PreviewModifier { func body(content: Content, context: Void) -> some View { content.padding() } }
    func testATraitOfAPreviewIsMadeOfAModifier() {
        func trait() -> PreviewTrait<Preview.ViewTraits> { .modifier(Dresses()) }
        _ = trait()
    }
}
private extension UIView { func tiedAgain() { let c = widthAnchor.constraint(equalToConstant: bounds.width); c.priority = .init(1); c.isActive = true; c.isActive = false } }
