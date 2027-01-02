import UIKit
import XCTest

/// What apps still have from before there was something newer for it, as far as an iPhone goes along with it.
@MainActor final class OldNameTests: XCTestCase {
    private let window = UIWindow.ofThePhone()
    private var told: [String] = []
    @objc private func begins(_ id: String?, context: UnsafeMutableRawPointer?) { told.append("begins \(id ?? "nil")") }
    @objc private func ends(_ id: String?, finished: NSNumber?, context: UnsafeMutableRawPointer?) { told.append("ends \(id ?? "nil") \(finished?.boolValue ?? false)") }
    private func moves(_ name: String?, _ lasts: Double, _ change: () -> Void) {
        UIView.beginAnimations(name, context: nil); UIView.setAnimationDuration(lasts); UIView.setAnimationDelegate(self)
        UIView.setAnimationWillStart(#selector(begins(_:context:))); UIView.setAnimationDidStop(#selector(ends(_:finished:context:)))
        change()
        UIView.commitAnimations()
    }
    func testAnimationsTellTheirDelegate() async {
        let v = UIView(frame: CGRect(x: 0, y: 200, width: 40, height: 40))
        window.rootViewController = UIViewController(); window.isHidden = false; window.rootViewController!.view.addSubview(v); window.layoutIfNeeded()
        moves("first", 0.3) { v.frame.origin.x = 200 }
        XCTAssertEqual(v.layer.animation(forKey: "position")?.duration, 0.3)
        // Where nothing moves its end is told at once.
        moves("nothing", 0.3) {}
        XCTAssertEqual(told, ["ends nothing true"])
        await until { self.told.contains("ends first true") }
        XCTAssertEqual(told, ["ends nothing true", "begins first", "ends first true"])
    }
    func testWhoSaysNothingOfTheNewerWayHearsOfATurnInTheOlderOne() async {
        final class Old: UIViewController {
            var told: [String] = []
            override func willRotate(to o: UIInterfaceOrientation, duration: TimeInterval) { told.append("will \(o.rawValue) as \(interfaceOrientation.rawValue) \(Int(view.bounds.width))") }
            override func willAnimateRotation(to o: UIInterfaceOrientation, duration: TimeInterval) { told.append("along \(o.rawValue) as \(interfaceOrientation.rawValue) \(Int(view.bounds.width))") }
            override func didRotate(from o: UIInterfaceOrientation) { told.append("did from \(o.rawValue)") }
        }
        final class New: UIViewController { var told = 0; override func viewWillTransition(to s: CGSize, with c: any UIViewControllerTransitionCoordinator) {}; override func willRotate(to o: UIInterfaceOrientation, duration: TimeInterval) { told += 1 } }
        let root = UIViewController(), old = Old(), new = New()
        window.rootViewController = root; window.isHidden = false
        for c in [old, new] { root.addChild(c); c.view.frame = root.view.bounds; c.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]; root.view.addSubview(c.view); c.didMove(toParent: root) }
        window.makeKeyAndVisible(); window.layoutIfNeeded()
        func turn(_ m: UIInterfaceOrientationMask) { window.windowScene!.requestGeometryUpdate(.iOS(interfaceOrientations: m)) { _ in } }
        turn(.landscapeRight)
        await until { old.told.count == 3 }
        XCTAssertEqual(old.told, ["will 3 as 1 402", "along 3 as 3 874", "did from 1"]); XCTAssertEqual(new.told, 0)
        turn(.portrait)
        await until { old.told.count == 6 }
    }
    func testASheetOfOldIsOnlySaidToBeThere() {
        final class Hears: NSObject, UIActionSheetDelegate { var told: [String] = []; func willPresent(_ a: UIActionSheet) { told.append("will \(a.isVisible)") }; func didPresent(_ a: UIActionSheet) { told.append("did \(a.isVisible)") } }
        let h = Hears(), s = UIActionSheet(title: "A title", delegate: h, cancelButtonTitle: "Cancel", destructiveButtonTitle: "Delete")
        XCTAssertEqual([s.addButton(withTitle: "One"), s.cancelButtonIndex, s.destructiveButtonIndex, s.firstOtherButtonIndex, s.numberOfButtons], [2, 1, 0, -1, 3]); XCTAssertEqual(s.buttonTitle(at: 0), "Delete")
        s.show(in: window)
        XCTAssertEqual(h.told, ["will true", "did true"]); XCTAssertNil(s.superview)
    }
    /// The line of a view is that of the one that stands for it, by the oldest of the three names too.
    func testTheLineOfAView() {
        final class Own: UIView { let inner = UILabel(frame: CGRect(x: 0, y: 30, width: 100, height: 20)); override func forBaselineLayout() -> UIView { inner } }
        let v = Own(), b = UIView(), room = UIView(frame: CGRect(x: 0, y: 0, width: 402, height: 874))
        v.addSubview(v.inner); v.inner.text = "Words"
        for x in [v, b] { x.translatesAutoresizingMaskIntoConstraints = false; room.addSubview(x) }
        NSLayoutConstraint.activate([v.topAnchor.constraint(equalTo: room.topAnchor), v.leadingAnchor.constraint(equalTo: room.leadingAnchor), v.widthAnchor.constraint(equalToConstant: 100), v.heightAnchor.constraint(equalToConstant: 80),
                                     b.topAnchor.constraint(equalTo: v.lastBaselineAnchor), b.leadingAnchor.constraint(equalTo: room.leadingAnchor), b.widthAnchor.constraint(equalToConstant: 10), b.heightAnchor.constraint(equalToConstant: 10)])
        room.layoutIfNeeded()
        XCTAssertEqual(b.frame.minY, 46, accuracy: 0.4); XCTAssertTrue(v.forFirstBaselineLayout === v.inner)
    }
    func testTheMenuOfOldHasWhatTheSystemKnowsToo() async {
        final class Words: UILabel { override var canBecomeFirstResponder: Bool { true }; override func canPerformAction(_ a: Selector, withSender s: Any?) -> Bool { a == #selector(copy(_:)) || a == #selector(own) }; override func copy(_ s: Any?) {}; @objc func own() {} }
        let l = Words(frame: CGRect(x: 100, y: 300, width: 200, height: 40)), m = UIMenuController.shared
        window.rootViewController = UIViewController(); window.isHidden = false; window.rootViewController!.view.addSubview(l); window.layoutIfNeeded()
        var told: [String] = []
        let all = [UIMenuController.willShowMenuNotification, UIMenuController.didShowMenuNotification, UIMenuController.willHideMenuNotification, UIMenuController.didHideMenuNotification].map { n in NotificationCenter.default.addObserver(forName: n, object: nil, queue: nil) { x in MainActor.assumeIsolated { told.append("\(x.name.rawValue.dropFirst(16).prefix(8)) \(m.isMenuVisible) \(Int(m.menuFrame.width))") } } }
        m.menuItems = [UIMenuItem(title: "Own", action: #selector(Words.own))]
        l.becomeFirstResponder(); m.setTargetRect(l.bounds, in: l); m.setMenuVisible(true, animated: false)
        XCTAssertEqual(m.menuFrame.minX, 134.33, accuracy: 0.01); XCTAssertEqual(m.menuFrame.size.width, 131.33, accuracy: 0.01); XCTAssertEqual(m.menuFrame.minY, 355)
        m.setMenuVisible(false, animated: false)
        XCTAssertEqual(told, ["WillShow true 131", "DidShowM true 131", "WillHide true 131", "DidHideM false 0"])
        all.forEach(NotificationCenter.default.removeObserver); m.menuItems = nil
    }
}

/// What a copy is, and what is printed of the small things, as an iPhone has it.
@MainActor final class CopyTests: XCTestCase {
    func testCopiesAreEqualUntilOneChanges() {
        let a = UIAction(title: "A") { _ in }, b = a.copy() as! UIAction, m = UIMenu(title: "M", children: [a]), n = m.copy() as! UIMenu
        XCTAssertFalse(a === b); XCTAssertEqual(a, b); XCTAssertEqual(a.hash, b.hash); XCTAssertFalse(m === n); XCTAssertEqual(m, n)
        b.state = .on
        XCTAssertNotEqual(a, b)
        XCTAssertNotEqual(UIAction(title: "A") { _ in }, a)
        let c = UICubicTimingParameters(animationCurve: .easeIn), d = c.copy() as! UICubicTimingParameters
        XCTAssertFalse(c === d); XCTAssertEqual(c, d); XCTAssertEqual(d.animationCurve, .easeIn)
        let s = UISpringTimingParameters(dampingRatio: 0.5)
        XCTAssertEqual(s, s.copy() as? UISpringTimingParameters); XCTAssertNotEqual(s, UISpringTimingParameters(dampingRatio: 0.6))
        // Where a row comes to is lost in the copy.
        XCTAssertEqual((UITableViewDropProposal(operation: .move, intent: .insertAtDestinationIndexPath).copy() as? UITableViewDropProposal)?.intent, .unspecified)
    }
    func testWhatIsPrinted() {
        var b = UIBackgroundConfiguration.listCell(); b.cornerRadius = 7; b.strokeWidth = 2
        XCTAssertTrue("\(b)".hasSuffix("; Base Style = List Cell; cornerRadius = 7; strokeWidth = 2>"), "\(b)")
        var l = UIListContentConfiguration.cell(); l.text = "Hello"
        XCTAssertTrue("\(l)".hasSuffix("; text = 'H...o' (length = 5); Base Style = Cell; directionalLayoutMargins = {15, 16, 15, 8}; axesPreservingSuperviewLayoutMargins = [Horizontal]; imageToTextPadding = 16; textToSecondaryTextVerticalPadding = 4>"), "\(l)")
        XCTAssertEqual("\(UICornerConfiguration.corners(topLeftRadius: 8, bottomRightRadius: .containerConcentric()))", "UICornerConfiguration(topLeftRadius: .fixed(radius: 8.0), topRightRadius: .fixed(radius: 0.0), bottomLeftRadius: .fixed(radius: 0.0), bottomRightRadius: .containerConcentric(minimumRadius: 0.0))")
        XCTAssertEqual("\(UIShape.circle) \(UICornerCurve.continuous)", "UIShape.circle continuous")
    }
}
