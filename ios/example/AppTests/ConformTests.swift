import CoreLocation
import UIKit
import XCTest

/// What UIKit's types can be asked for as: copies, places of a popover, words written down
@MainActor final class ConformTests: XCTestCase {
    private func copied<T: NSObject & NSCopying>(_ o: T) -> T { o.copy() as! T }
    func testWhatACopyKeeps() {
        let a = UIAlertAction(title: "A", style: .destructive); a.isEnabled = false
        let b = copied(a); XCTAssertEqual(b.title, "A"); XCTAssertEqual(b.style, .destructive); XCTAssertFalse(b.isEnabled)
        let t = UITabBarAppearance(); t.stackedLayoutAppearance.normal.iconColor = .red; t.inlineLayoutAppearance.selected.titlePositionAdjustment.vertical = 3; (t.stackedItemSpacing, t.selectionIndicatorTintColor) = (5, .blue)
        let u = copied(t); XCTAssertEqual(u, t); XCTAssertEqual(u.stackedLayoutAppearance.normal.iconColor, .red); XCTAssertEqual(u.inlineLayoutAppearance.selected.titlePositionAdjustment.vertical, 3); XCTAssertEqual(u.stackedItemSpacing, 5)
        u.stackedLayoutAppearance.normal.iconColor = .green; XCTAssertEqual(t.stackedLayoutAppearance.normal.iconColor, .red, "one of its own"); XCTAssertNotEqual(u, t)
        XCTAssertEqual(UITabBarAppearance(barAppearance: t).stackedItemSpacing, 5)
        let p = UITableViewDropProposal(operation: .move, intent: .insertAtDestinationIndexPath); p.isPrecise = true
        XCTAssertEqual(copied(p).intent, .unspecified, "as on an iPhone, whose copy doesn't keep it"); XCTAssertTrue(copied(p).isPrecise)
        let m = UIViewPropertyAnimator(duration: 2, curve: .easeIn); m.addAnimations {}; m.isInterruptible = false
        XCTAssertEqual(copied(m).duration, 2); XCTAssertFalse(copied(m).isInterruptible); XCTAssertEqual(copied(m).state, .inactive)
        m.stopAnimation(true)
    }
    func testWrittenDown() throws {
        func back<T: Codable & Equatable>(_ v: T) throws { XCTAssertEqual(try JSONDecoder().decode([T].self, from: JSONEncoder().encode([v])), [v]) }
        try back(UIEdgeInsets(top: 1, left: 2, bottom: 3, right: 4.5)); try back(NSDirectionalEdgeInsets(top: 1, leading: 2, bottom: 3, trailing: 4.5)); try back(UIOffset(horizontal: 1, vertical: 2)); try back(UIFloatRange(minimum: 1, maximum: 2))
        XCTAssertEqual(max(UILayoutPriority.defaultLow, .required), .required); XCTAssertLessThan(UIFont.Weight.regular, .bold)
    }
    func testWhatIsSaidAsAnotherKind() {
        func heading(_ b: any CLBodyIdentifiable) -> Bool { b is UIView }
        XCTAssertTrue(heading(UILabel())); XCTAssertTrue((UIBarButtonItem() as Any) is any NSCoding); XCTAssertTrue((UIMenu() as Any) is any NSSecureCoding)
        XCTAssertEqual(Set([UITextDirection.storage(.forward), .storage(.forward)]).count, 1)
        let t = UITableView(); XCTAssertEqual(t.presentationIndexPath(forDataSourceIndexPath: [0, 2]), [0, 2]); XCTAssertNil(t.dataSourceIndexPath(forPresentationIndexPath: nil))
    }
    /// Who presents is made once, by the style of then: as measured.
    func testWhoPresentsIsMadeOnce() {
        let c = UIViewController(), one = c.presentationController
        XCTAssertTrue(one is UISheetPresentationController); XCTAssertNil(c.popoverPresentationController); XCTAssertTrue(c.sheetPresentationController === one)
        c.modalPresentationStyle = .popover; XCTAssertTrue(c.presentationController === one); XCTAssertNil(c.popoverPresentationController)
        let d = UIViewController(); d.modalPresentationStyle = .fullScreen; XCTAssertNil(d.sheetPresentationController); XCTAssertEqual(d.presentationController?.presentationStyle, .fullScreen)
        let e = UIViewController(); e.modalPresentationStyle = .custom; XCTAssertNil(e.presentationController)
        let a = UIAlertController(title: nil, message: nil, preferredStyle: .actionSheet); XCTAssertEqual(a.modalPresentationStyle, .popover); XCTAssertNotNil(a.popoverPresentationController); XCTAssertNil(a.sheetPresentationController)
    }
    func testAKidSaysHowItsParentCame() async {
        let w = UIWindow.ofThePhone(), root = UIViewController(), kid = UIViewController(), n = UINavigationController(rootViewController: kid); n.modalPresentationStyle = .pageSheet
        w.rootViewController = root; w.isHidden = false; defer { w.isHidden = true }
        root.present(n, animated: false); await arrives()
        XCTAssertTrue(kid.sheetPresentationController === n.sheetPresentationController); XCTAssertFalse(kid.presentationController === n.presentationController)
    }
    private final class Floats: NSObject, UIPopoverPresentationControllerDelegate { func adaptivePresentationStyle(for c: UIPresentationController, traitCollection t: UITraitCollection) -> UIModalPresentationStyle { .none } }
    func testAPopoverOutOfAButtonOfABar() async throws {
        let w = UIWindow.ofThePhone(), page = UIViewController(), floats = Floats(), c = UIViewController(), item = UIBarButtonItem(title: "Here", style: .plain, target: nil, action: nil)
        page.navigationItem.rightBarButtonItem = item
        w.rootViewController = UINavigationController(rootViewController: page); w.isHidden = false; defer { w.isHidden = true }
        w.layoutIfNeeded()
        c.modalPresentationStyle = .popover; c.preferredContentSize = CGSize(width: 150, height: 100)
        c.popoverPresentationController?.sourceItem = item; c.popoverPresentationController?.delegate = floats
        page.present(c, animated: false); await arrives()
        let at = try XCTUnwrap(item.frame(in: w)), stands = c.view.convert(c.view.bounds, to: w)
        XCTAssertGreaterThan(at.minX, 200); XCTAssertGreaterThan(stands.minY, at.maxY - 1); XCTAssertGreaterThan(stands.midX, 250)
    }
}
