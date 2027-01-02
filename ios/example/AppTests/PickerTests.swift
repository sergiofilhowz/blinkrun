import ContactsUI
@_spi(Modules) import Foundation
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
        let w = UIWindow.ofThePhone(CGRect(x: 0, y: 0, width: 402, height: 874)), c = UIViewController(), well = UIColorWell(frame: CGRect(x: 100, y: 100, width: 28, height: 28))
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
        let w = UIWindow.ofThePhone(CGRect(x: 0, y: 0, width: 402, height: 874)), c = UIViewController(), p = UIColorPickerViewController()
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
        let w = UIWindow.ofThePhone(CGRect(x: 0, y: 0, width: 402, height: 874))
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
    /// Who wants a number of somebody gets it, and not the person; who wants the person gets that at once.
    func testSomebodyOrTheirNumberIsChosen() async throws {
        final class Ears: NSObject, CNContactPickerDelegate {
            var heard: [String] = []
            func contactPicker(_ p: CNContactPickerViewController, didSelect property: CNContactProperty) { heard.append("\(property.key) \((property.value as? CNPhoneNumber)?.stringValue ?? "-") \(property.contact.givenName)") }
        }
        final class WholeEars: NSObject, CNContactPickerDelegate {
            var heard: [String] = []
            func contactPicker(_ p: CNContactPickerViewController, didSelect contact: CNContact) { heard.append(contact.givenName) }
        }
        _Permissions.set("contacts", .granted)
        let store = CNContactStore(), ada = CNMutableContact(), made = CNSaveRequest()
        (ada.givenName, ada.familyName) = ("Ada", "Lovelace")
        ada.phoneNumbers = ["+1 555 0100", "+1 555 0101"].map { CNLabeledValue(label: CNLabelPhoneNumberMobile, value: CNPhoneNumber(stringValue: $0)) }
        ada.emailAddresses = [CNLabeledValue(label: CNLabelHome, value: "ada@example.com")]
        made.add(ada, toContainerWithIdentifier: nil)
        try store.execute(made)
        defer { let r = CNSaveRequest(); r.delete(ada); try? store.execute(r); _Permissions.set("contacts", .undetermined) }
        let w = UIWindow.ofThePhone(CGRect(x: 0, y: 0, width: 402, height: 874)), root = UIViewController()
        w.rootViewController = root
        w.isHidden = false
        func all(_ v: NSObject) -> [NSObject] { v.isAccessibilityElement ? [v] : ((v.accessibilityElements as? [NSObject]) ?? (v as? UIView)?.subviews ?? []).flatMap(all) }
        func press(_ words: String, in p: UIViewController) async throws {
            try XCTUnwrap(all(p.view).first { $0.accessibilityLabel?.contains(words) == true }, "\(all(p.view).compactMap(\.accessibilityLabel))").accessibilityActivate()
            try await Task.sleep(for: .seconds(0.8))
        }
        let ears = Ears(), p = CNContactPickerViewController()
        (p.delegate, p.displayedPropertyKeys) = (ears, [CNContactPhoneNumbersKey])
        p.predicateForSelectionOfProperty = NSPredicate(format: "key == 'phoneNumbers'")
        root.present(p, animated: false)
        try await Task.sleep(for: .seconds(0.3))
        try await press("Ada", in: p)
        XCTAssertFalse(all(p.view).contains { $0.accessibilityLabel?.contains("ada@example.com") == true })
        try await press("0101", in: p)
        XCTAssertEqual(ears.heard, ["phoneNumbers +1 555 0101 Ada"])
        XCTAssertNil(root.presentedViewController)
        let whole = WholeEars(), q = CNContactPickerViewController()
        q.delegate = whole
        root.present(q, animated: false)
        try await Task.sleep(for: .seconds(0.3))
        try await press("Ada", in: q)
        XCTAssertEqual(whole.heard, ["Ada"])
    }

    /// A time between its steps goes back to the one before, unless the app wants it as it is; a style gives the picker its size.
    func testAPickerGoesByItsSteps() {
        let d = UIDatePicker(), at = Calendar.current.date(from: DateComponents(year: 2026, month: 3, day: 4, hour: 10, minute: 7, second: 31))!
        d.date = at
        XCTAssertEqual(d.date, at)
        d.minuteInterval = 5
        XCTAssertEqual(d.date, at.addingTimeInterval(-120))
        d.minuteInterval = 15
        d.date = at
        XCTAssertEqual(d.date, at.addingTimeInterval(-420))
        d.roundsToMinuteInterval = false
        d.date = at
        XCTAssertEqual(d.date, at)
        let new = UIDatePicker()
        XCTAssertEqual(new.frame.size, new.intrinsicContentSize, "as large as it wants to be from the beginning")
        // How large that is goes by the day and the hour.
        new.date = Calendar.current.date(from: DateComponents(year: 2027, month: 1, day: 2, hour: 9, minute: 7))!
        XCTAssertEqual(new.intrinsicContentSize.width, 204.333, accuracy: 0.01)
        d.preferredDatePickerStyle = .compact
        XCTAssertEqual(d.frame.height, 36)
        XCTAssertGreaterThan(d.frame.width, 100)
    }
}
