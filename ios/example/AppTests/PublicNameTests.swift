import CoreText
@_spi(Modules) import UIKit
import XCTest

/// Names of UIKit that a member of the same name on another type had hidden.
@MainActor final class PublicNameTests: XCTestCase {
    private final class Table: NSObject, UITableViewDelegate, UITableViewDataSource {
        func tableView(_ t: UITableView, numberOfRowsInSection s: Int) -> Int { 1 }
        func tableView(_ t: UITableView, cellForRowAt i: IndexPath) -> UITableViewCell { UITableViewCell() }
        func tableView(_ t: UITableView, contextMenuConfigurationForRowAt i: IndexPath, point p: CGPoint) -> UIContextMenuConfiguration? { nil }
    }
    private final class Presses: UIGestureRecognizer {
        var said: [String] = []
        override func pressesChanged(_ p: Set<UIPress>, with e: UIPressesEvent) { said.append("changed") }
        override func pressesCancelled(_ p: Set<UIPress>, with e: UIPressesEvent) { said.append("cancelled") }
        override func touchesEstimatedPropertiesUpdated(_ t: Set<UITouch>) { said.append("estimated") }
    }
    func testListsAndTheirMenus() {
        let t = UITableView(), own = Table()
        XCTAssertNil(t.contextMenuInteraction)
        t.delegate = own
        XCTAssertTrue(t.contextMenuInteraction?.view === t); XCTAssertTrue(t.contextMenuInteraction === t.contextMenuInteraction); XCTAssertEqual(t.contextMenuInteraction?.menuAppearance, .unknown)
        let c = UICollectionView(frame: .zero, collectionViewLayout: UICollectionViewFlowLayout()); c.allowsFocusDuringEditing = true
        XCTAssertNil(c.contextMenuInteraction); XCTAssertTrue(c.allowsFocusDuringEditing)
        var s = NSDiffableDataSourceSectionSnapshot<Int>()
        s.append([1, 2, 3]); s.append([4], to: 3); s.append([5], to: 1); s.expand([3, 1])
        XCTAssertEqual(s.expandedItems, [1, 3])
    }
    func testWhatAnObjectSaysToWhoHearsTheScreen() {
        let o = NSObject(), v = UIView()
        o.accessibilityDirectTouchOptions = .requiresActivation; v.accessibilityDirectTouchOptions = .silentOnTouch
        XCTAssertEqual(o.accessibilityDirectTouchOptions, .requiresActivation); XCTAssertEqual(v.accessibilityDirectTouchOptions, .silentOnTouch); XCTAssertEqual(NSObject().accessibilityDirectTouchOptions, [])
        XCTAssertEqual(NSAttributedString.Key.UIAccessibilityTextAttributeContext.rawValue, "UIAccessibilityTextAttributeContext")
    }
    func testPathsAndFonts() {
        let p = UIBezierPath(); p.setLineDash([3, 1, 2], count: 3, phase: 0.5)
        var n = 0, from: CGFloat = 0; p.getLineDash(nil, count: &n, phase: &from)
        var all = [CGFloat](repeating: 0, count: n); p.getLineDash(&all, count: nil, phase: nil)
        XCTAssertEqual(all, [3, 1, 2]); XCTAssertEqual(from, 0.5)
        let d = UIFontDescriptor(name: "Courier", matrix: CGAffineTransform(a: 2, b: 0, c: 0, d: 1, tx: 0, ty: 0))
        XCTAssertEqual(d.matrix.a, 2); XCTAssertEqual(d.postscriptName, "Courier"); XCTAssertEqual(CTFontGetMatrix(UIFont(descriptor: d, size: 10)).a, 2)
    }
    func testBarsAndTabs() {
        XCTAssertEqual(UINavigationBarAppearance(idiom: .pad).idiom, .pad); XCTAssertEqual(UIBarAppearance().idiom, .phone); XCTAssertEqual(UINavigationBarAppearance(barAppearance: UIBarAppearance(idiom: .pad)).idiom, .pad)
        let i = UINavigationItem(); XCTAssertEqual(i.titleAlignment, .automatic); i.titleAlignment = .center; XCTAssertEqual(i.titleAlignment, .center)
        XCTAssertEqual(UISearchTab.identifier, UISearchTab { _ in UIViewController() }.identifier)
    }
    func testPressesOfAGesture() {
        let g = Presses(), e = UIPressesEvent(); g.pressesChanged([], with: e); g.pressesCancelled([], with: e); g.touchesEstimatedPropertiesUpdated([])
        XCTAssertEqual(g.said, ["changed", "cancelled", "estimated"])
    }
    func testAnAnimatorThatDoesWhatIsDue() {
        let w = UIWindow.ofThePhone(), v = UIView(), a = UIViewPropertyAnimator(duration: 0.1, curve: .linear)
        w.isHidden = false; defer { w.isHidden = true }
        w.addSubview(v); v.translatesAutoresizingMaskIntoConstraints = false
        let wide = v.widthAnchor.constraint(equalToConstant: 10); wide.isActive = true; w.layoutIfNeeded()
        a.flushUpdates = true
        a.addAnimations { wide.constant = 50 }
        a.startAnimation()
        XCTAssertEqual(v.bounds.width, 50, "without a layoutIfNeeded of its own")
        a.stopAnimation(true)
    }
    func testOfAScene() {
        guard let s = UIApplication.shared.connectedScenes.first else { return }
        s.subtitle = "a"; XCTAssertEqual(s.subtitle, "a"); s.subtitle = ""; s.extendStateRestoration(); s.completeStateRestoration(); XCTAssertEqual(s.pointerLockState?.isLocked, false)
    }
    private final class Takes: UIView { override func canPaste(_ p: [NSItemProvider]) -> Bool { true } }
    /// As wide and high as on a phone; one button, whatever is on it
    func testTheButtonThatPastes() {
        func size(_ c: UIPasteControl.Configuration = .init(), _ f: (UIPasteControl.Configuration) -> Void) -> [CGFloat] { f(c); let s = UIPasteControl(configuration: c).intrinsicContentSize; return [s.width, s.height].map { ($0 * 3).rounded() / 3 } }
        XCTAssertEqual(size { _ in }, [262 / 3, 103 / 3]); XCTAssertEqual(size { $0.displayMode = .iconOnly }, [41, 103 / 3]); XCTAssertEqual(size { $0.displayMode = .labelOnly }, [199 / 3, 103 / 3])
        XCTAssertGreaterThan(size { $0.imagePlacement = .top }[1], 103 / 3)
        let c = UIPasteControl.Configuration(); c.imagePlacement = .trailing
        XCTAssertEqual((c.copy() as? UIPasteControl.Configuration)?.imagePlacement, .trailing)
        let w = UIWindow.ofThePhone(), p = UIPasteControl(configuration: c), to = Takes()
        w.isHidden = false; defer { w.isHidden = true }
        w.addSubview(p); p.frame = CGRect(x: 20, y: 80, width: 100, height: 40); w.layoutIfNeeded()
        XCTAssertNil(p.hitTest(CGPoint(x: 5, y: 5), with: nil), "nothing takes it")
        p.target = to
        XCTAssertTrue(p.hitTest(CGPoint(x: 5, y: 5), with: nil) === p)
        XCTAssertEqual(Asked.tree().filter { $0.label == "Paste" }.count, 1)
    }
}
