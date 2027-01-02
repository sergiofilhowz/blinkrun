import LinkPresentation
import UIKit
import XCTest

/// Calls as Apple declares them: what is optional and what isn't, what has a value of its own, and of which kind it is. Most of it is that they compile.
@MainActor final class DeclaredTests: XCTestCase {
    private final class Row: UIStackView {
        var made = 0
        override init(frame: CGRect) { super.init(frame: frame) }
        required init(coder: NSCoder) { made = 1; super.init(coder: coder); made += 1 }
    }
    func testAStackComesOutOfAnArchiveForSure() throws {
        let old = Row(frame: CGRect(x: 1, y: 2, width: 3, height: 4)); old.spacing = 5
        let all = try NSKeyedArchiver.archivedData(withRootObject: old, requiringSecureCoding: false), c = try NSKeyedUnarchiver(forReadingFrom: all); c.requiresSecureCoding = false
        let new = try XCTUnwrap(c.decodeObject(forKey: NSKeyedArchiveRootObjectKey) as? Row)
        XCTAssertEqual(new.made, 2); XCTAssertEqual(new.frame, old.frame)
    }
    func testTheOptionsOfAnAccessory() {
        var o = UICellAccessory.CheckmarkOptions(), r = UICellAccessory.ReorderOptions(showsVerticalSeparator: false), l = UICellAccessory.LabelOptions()
        XCTAssertFalse(o.isHidden); XCTAssertEqual(o.reservedLayoutWidth, .standard); XCTAssertNil(o.tintColor)
        o.isHidden = true; o.reservedLayoutWidth = .custom(30); XCTAssertTrue(o.isHidden); XCTAssertEqual(o.reservedLayoutWidth, .custom(30))
        XCTAssertFalse(r.showsVerticalSeparator); r.showsVerticalSeparator.toggle(); XCTAssertTrue(r.showsVerticalSeparator)
        l.font = .systemFont(ofSize: 11); XCTAssertEqual(l.font.pointSize, 11); XCTAssertTrue(l.adjustsFontForContentSizeCategory)
        let v = UIView(), a = UICellAccessory.customView(configuration: .init(customView: v, placement: .leading(at: { $0.count })))
        guard case .customView(let own) = a.accessoryType else { return XCTFail("\(a.accessoryType)") }
        XCTAssertTrue(own === v)
    }
    private final class Both: NSObject, UISheetPresentationControllerDelegate, UIPopoverPresentationControllerDelegate {}
    func testDelegatesAreOfTheirKind() throws {
        let c = UIViewController(), d = Both(); c.modalPresentationStyle = .pageSheet
        c.sheetPresentationController!.delegate = d
        let s: (any UISheetPresentationControllerDelegate)? = c.sheetPresentationController?.delegate, p: (any UIAdaptivePresentationControllerDelegate)? = c.presentationController?.delegate
        XCTAssertTrue(s === d); XCTAssertTrue(p === d)
        let o = UIViewController(); o.modalPresentationStyle = .popover; o.presentationController!.delegate = d
        let q: (any UIPopoverPresentationControllerDelegate)? = o.popoverPresentationController?.delegate; XCTAssertTrue(q === d)
    }
    private func moves(_ v: UIView, _ f: () -> Void) { UIView.animate(withDuration: 0.1, delay: 0, options: [], animations: f); UIView.animate(withDuration: 0.1, animations: f) }
    func testWhatAnAnimationDoesNeedNotBeKept() { let v = UIView(); var n = 0; moves(v) { n += 1 }; XCTAssertEqual(n, 2) }
    func testAGuideIsOfTheViewThatItIsSaidToBeOf() {
        let v = UIView(), w = UIView(), g = UILayoutGuide()
        g.owningView = v; XCTAssertEqual(v.layoutGuides, [g])
        g.owningView = w; XCTAssertEqual(v.layoutGuides, []); XCTAssertEqual(w.layoutGuides, [g])
        g.owningView = nil; XCTAssertEqual(w.layoutGuides, []); XCTAssertNil(g.owningView)
    }
    func testADocumentSaysWhatItIs() {
        let d = UIDocumentProperties(url: URL(fileURLWithPath: "/a/Some words.txt")); XCTAssertEqual(d.metadata.originalURL?.lastPathComponent, "Some words.txt")
        let m = LPLinkMetadata(); m.title = "Mine"; d.metadata = m; m.title = "Other"; XCTAssertEqual(d.metadata.title, "Mine", "a copy of it")
        XCTAssertEqual(UIDocumentProperties(metadata: m).metadata.title, "Other")
    }
    func testSmallThings() {
        XCTAssertEqual(UIPointerAccessory.Position().offset, UIPointerAccessory.Position.defaultOffset)
        XCTAssertEqual(UIFontDescriptor.FeatureKey("a").rawValue, "a"); XCTAssertEqual(UIPasteboard.OptionsKey(rawValue: "b").rawValue, "b")
        let i = UIActivityItemsConfiguration(objects: []); i.localObject = 3; XCTAssertEqual(i.localObject as? Int, 3)
        i.applicationActivitiesProvider = { [UIActivity()] }; XCTAssertEqual(i.applicationActivitiesForActivityItemsConfiguration?.count, 1)
        let t: UITabBarItemAppearance = UITabBarItemAppearance().copy(), b: UIBarButtonItemAppearance = UIBarButtonItemAppearance().copy(); XCTAssertNotNil(t); XCTAssertNotNil(b)
        XCTAssertEqual(UISearchTab().identifier, UISearchTab.identifier)
        let s: NSArray = UIPasteboard.typeListString; XCTAssertTrue(s.contains("public.utf8-plain-text"))
        let e: any UIHoverEffect = UIHoverStyle().effect; XCTAssertTrue(e is UIHoverAutomaticEffect)
    }
}
