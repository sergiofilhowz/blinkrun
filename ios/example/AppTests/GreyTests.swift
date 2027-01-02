@_spi(Modules) import UIKit
import XCTest

/// Tints behind an alert or a sheet are grey, and so are those that an app dims. The numbers are Apple's.
@MainActor final class GreyTests: XCTestCase {
    private final class Hears: UIView { var said = 0; override func tintColorDidChange() { super.tintColorDidChange(); said += 1 } }
    private func rgba(_ c: UIColor) -> [CGFloat] { var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0; c.getRed(&r, green: &g, blue: &b, alpha: &a); return [r, g, b, a].map { ($0 * 1000).rounded() / 1000 } }

    func testADimmedTintIsAsBrightAsItWas() {
        let v = UIView(), inner = UIView(), own = UIView()
        v.addSubview(inner); v.addSubview(own)
        for (c, grey) in [(UIColor(red: 1, green: 0.22, blue: 0.235, alpha: 1), 0.541), (UIColor(red: 0.204, green: 0.78, blue: 0.349, alpha: 1), 0.682), (.black, 0), (.white, 1)] as [(UIColor, CGFloat)] {
            (v.tintColor, v.tintAdjustmentMode) = (c, .dimmed)
            for (a, b) in zip(rgba(v.tintColor), [grey, grey, grey, 0.8]) { XCTAssertEqual(a, b, accuracy: 0.002) }
            XCTAssertEqual(rgba(inner.tintColor), rgba(v.tintColor))
        }
        XCTAssertEqual(rgba({ v.tintColor = UIColor(red: 0.2, green: 0.4, blue: 0.9, alpha: 0.5); return v.tintColor }())[3], 0.4)
        XCTAssertEqual(inner.tintAdjustmentMode, .dimmed)
        (own.tintColor, own.tintAdjustmentMode) = (.red, .normal)
        XCTAssertEqual(rgba(own.tintColor), [1, 0, 0, 1])
        v.tintAdjustmentMode = .automatic
        XCTAssertEqual(v.tintAdjustmentMode, .normal)
    }
    func testBehindWhatIsPresented() async {
        let w = UIWindow.ofThePhone(), c = UIViewController(), v = Hears(frame: CGRect(x: 0, y: 100, width: 50, height: 50))
        w.rootViewController = c
        c.view.addSubview(v)
        w.makeKeyAndVisible()
        await arrives()
        let before = v.said
        c.present(UIAlertController(title: "One", message: nil, preferredStyle: .alert), animated: false)
        await until { v.tintAdjustmentMode == .dimmed }
        XCTAssertEqual(v.tintAdjustmentMode, .dimmed)
        XCTAssertEqual(v.said, before + 1)
        XCTAssertEqual(rgba(v.tintColor)[3], 0.8)
        XCTAssertEqual(c.presentedViewController?.view.tintAdjustmentMode, .normal)
        await arrives()
        c.dismiss(animated: false)
        await until { v.tintAdjustmentMode == .normal }
        XCTAssertEqual(v.tintAdjustmentMode, .normal)
        XCTAssertEqual(v.said, before + 2)
        // What can be used under a sheet keeps its colour.
        let s = UIViewController()
        s.sheetPresentationController?.detents = [.medium(), .large()]
        s.sheetPresentationController?.largestUndimmedDetentIdentifier = .medium
        c.present(s, animated: false)
        await until { s.view.window != nil }
        await arrives()
        XCTAssertEqual(v.tintAdjustmentMode, .normal)
        s.sheetPresentationController?.selectedDetentIdentifier = .large
        await until { v.tintAdjustmentMode == .dimmed }
        XCTAssertEqual(v.tintAdjustmentMode, .dimmed)
        w.isHidden = true
    }
    /// Its plate goes pale as that of one which is off does.
    func testAButtonWithAGround() {
        var k = UIButton.Configuration.filled()
        k.title = "Filled"
        let b = UIButton(configuration: k)
        b.tintAdjustmentMode = .dimmed
        XCTAssertEqual(k.updated(for: b).background.backgroundColor, .tertiarySystemFill)
        b.tintAdjustmentMode = .automatic
        XCTAssertNotEqual(k.updated(for: b).background.backgroundColor, .tertiarySystemFill)
    }
}
