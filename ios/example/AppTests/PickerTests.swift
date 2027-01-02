import XCTest
@_spi(Modules) import UIKit

/// The system's screens to choose a colour and a font.
@MainActor final class PickerTests: XCTestCase {
    private final class Ears: NSObject, UIColorPickerViewControllerDelegate, UIFontPickerViewControllerDelegate {
        var heard: [String] = []
        func colorPickerViewController(_ v: UIColorPickerViewController, didSelect c: UIColor, continuously on: Bool) { heard.append(on ? "goes" : "chose") }
        func colorPickerViewControllerDidFinish(_ v: UIColorPickerViewController) { heard.append("done") }
        func fontPickerViewControllerDidPickFont(_ v: UIFontPickerViewController) { heard.append(v.selectedFontDescriptor?.postscriptName ?? "nil") }
    }
    private func find<V: UIView>(_ k: V.Type, in v: UIView) -> [V] { (v as? V).map { [$0] } ?? v.subviews.flatMap { find(k, in: $0) } }

    /// A date has less room than a time, a time alone where a month would be has more, and a month is as high as its width says, also in a stack.
    func testHowHighPickersOfDatesAre() {
        let w = UIWindow.ofThePhone(), c = UIViewController(), all = [(UIDatePicker.Mode.date, UIDatePickerStyle.compact), (.time, .compact), (.dateAndTime, .compact), (.date, .inline), (.time, .inline), (.date, .wheels)].map { m, k in let d = UIDatePicker(); (d.datePickerMode, d.preferredDatePickerStyle) = (m, k); return d }
        let s = UIStackView(arrangedSubviews: all)
        (s.axis, s.translatesAutoresizingMaskIntoConstraints) = (.vertical, false)
        w.rootViewController = c
        c.view.addSubview(s)
        NSLayoutConstraint.activate([s.topAnchor.constraint(equalTo: c.view.topAnchor), s.leadingAnchor.constraint(equalTo: c.view.leadingAnchor), s.widthAnchor.constraint(equalTo: c.view.widthAnchor)])
        w.makeKeyAndVisible()
        w.layoutIfNeeded()
        for (d, h) in zip(all, [103 / 3.0, 36, 36, 1124 / 3.0, 52, 216]) { XCTAssertEqual(d.frame.height, h, accuracy: 0.01) }
        w.isHidden = true
    }

    func testTheColourOfAWellIsChosen() async throws {
        let w = UIWindow(frame: CGRect(x: 0, y: 0, width: 402, height: 874)), c = UIViewController(), well = UIColorWell(frame: CGRect(x: 100, y: 100, width: 28, height: 28))
        w.rootViewController = c
        w.isHidden = false
        c.view.addSubview(well)
        well.selectedColor = UIColor(red: 1, green: 0, blue: 0, alpha: 1)
        well.supportsAlpha = false
        var told = 0
        well.addAction(UIAction { _ in told += 1 }, for: .valueChanged)
        XCTAssertTrue(well.accessibilityActivate())
        let p = try XCTUnwrap(c.presentedViewController as? UIColorPickerViewController)
        try await Task.sleep(for: .seconds(0.8))
        XCTAssertEqual(p.selectedColor, UIColor(red: 1, green: 0, blue: 0, alpha: 1))
        let kind = try XCTUnwrap(find(UISegmentedControl.self, in: p.view).first)
        XCTAssertEqual((0..<3).map { kind.titleForSegment(at: $0) }, ["Grid", "Spectrum", "Sliders"])
        // The words of its number are a colour too.
        let hex = try XCTUnwrap(find(UITextField.self, in: p.view).first { $0.text == "FF0000" })
        hex.text = "00FF00"
        hex.sendActions(for: .editingDidEnd)
        var g: CGFloat = 0
        well.selectedColor?.getRed(nil, green: &g, blue: nil, alpha: nil)
        XCTAssertEqual(g, 1)
        XCTAssertEqual(told, 1)
    }
    /// Its parts are where Apple's are, and a test reads how light each colour is too.
    func testTheScreenForAColour() async throws {
        let w = UIWindow(frame: CGRect(x: 0, y: 0, width: 402, height: 874)), c = UIViewController(), p = UIColorPickerViewController()
        w.rootViewController = c
        w.isHidden = false
        XCTAssertEqual(p.modalPresentationStyle, .formSheet)
        (p.title, p.supportsAlpha, p.selectedColor) = ("Ink", false, UIColor(red: 0, green: 195 / 255, blue: 208 / 255, alpha: 1))
        c.present(p, animated: false)
        try await Task.sleep(for: .seconds(0.1))
        XCTAssertEqual(find(UISegmentedControl.self, in: p.view).first?.frame, CGRect(x: 16, y: 70, width: 370, height: 32))
        let all = Asked.tree()
        XCTAssertNotNil(all.first { $0.label == "very light pastel chartreuse 97" })
        XCTAssertNotNil(all.first { $0.label == "dark azure 34" })
        XCTAssertNotNil(all.first { $0.label == "Add selected color to favorites" })
    }
    func testAFontIsChosen() throws {
        let p = UIFontPickerViewController(), ears = Ears()
        p.delegate = ears
        let w = UIWindow(frame: CGRect(x: 0, y: 0, width: 402, height: 874))
        w.rootViewController = p
        w.isHidden = false
        w.layoutIfNeeded()
        let t = try XCTUnwrap(find(UITableView.self, in: p.view).first)
        XCTAssertEqual((0..<t.numberOfSections).reduce(0) { $0 + t.numberOfRows(inSection: $1) }, UIFont.familyNames.count)
        // Where there are only the system's own letters there is no family to choose.
        guard !UIFont.familyNames.isEmpty else { return }
        t.delegate?.tableView?(t, didSelectRowAt: IndexPath(row: 0, section: 0))
        XCTAssertEqual(ears.heard.count, 1)
        XCTAssertNotNil(p.selectedFontDescriptor)
    }
}
