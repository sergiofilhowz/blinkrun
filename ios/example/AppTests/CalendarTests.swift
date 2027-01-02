import XCTest
import UIKit

/// A month whose days are chosen and marked, and wheels with views of the app's own.
@MainActor final class CalendarTests: XCTestCase {
    private final class Ears: NSObject, UICalendarViewDelegate, UICalendarSelectionSingleDateDelegate, UICalendarSelectionMultiDateDelegate, UIPickerViewDataSource, UIPickerViewDelegate {
        var asked: [Int] = [], chosen: [String] = [], made = 0
        func calendarView(_ v: UICalendarView, decorationFor d: DateComponents) -> UICalendarView.Decoration? { asked.append(d.day ?? 0); return d.day == 3 ? .default(color: .red) : nil }
        func calendarView(_ v: UICalendarView, didChangeVisibleDateComponentsFrom d: DateComponents) { chosen.append("from \(d.month ?? 0)") }
        func dateSelection(_ s: UICalendarSelectionSingleDate, didSelectDate d: DateComponents?) { chosen.append("\(d?.day ?? 0)") }
        func dateSelection(_ s: UICalendarSelectionSingleDate, canSelectDate d: DateComponents?) -> Bool { d?.day != 9 }
        func multiDateSelection(_ s: UICalendarSelectionMultiDate, didSelectDate d: DateComponents) { chosen.append("+\(d.day ?? 0)") }
        func multiDateSelection(_ s: UICalendarSelectionMultiDate, didDeselectDate d: DateComponents) { chosen.append("-\(d.day ?? 0)") }
        func numberOfComponents(in v: UIPickerView) -> Int { 2 }
        func pickerView(_ v: UIPickerView, numberOfRowsInComponent c: Int) -> Int { 1000 }
        func pickerView(_ v: UIPickerView, rowHeightForComponent c: Int) -> CGFloat { 50 }
        func pickerView(_ v: UIPickerView, widthForComponent c: Int) -> CGFloat { c == 0 ? 80 : 120 }
        func pickerView(_ v: UIPickerView, viewForRow r: Int, forComponent c: Int, reusing old: UIView?) -> UIView { XCTAssertNil(old); made += 1; let l = UILabel(); l.text = "\(c).\(r)"; return l }
    }
    private var window: UIWindow!
    private func put(_ v: UIView) { window = UIWindow(frame: CGRect(x: 0, y: 0, width: 402, height: 874)); window.isHidden = false; window.addSubview(v); window.layoutIfNeeded() }
    private func day(_ n: Int, in v: UIView) -> UIControl? {
        func all(_ v: UIView) -> [UIControl] { v.subviews.flatMap { ($0 as? UIControl).map { [$0] } ?? all($0) } }
        return all(v).first { $0.accessibilityLabel?.hasSuffix(" \(n)") == true }
    }

    func testADayIsChosenAndMarked() throws {
        let c = UICalendarView(frame: CGRect(x: 16, y: 100, width: 370, height: 400)), ears = Ears(), one = UICalendarSelectionSingleDate(delegate: ears)
        c.calendar = Calendar(identifier: .gregorian)
        c.locale = Locale(identifier: "en_US")
        c.delegate = ears
        c.visibleDateComponents = DateComponents(year: 2027, month: 2)
        c.selectionBehavior = one
        XCTAssertEqual(c.intrinsicContentSize.height, 484.333, accuracy: 0.001)
        XCTAssertEqual(c.sizeThatFits(CGSize(width: 402, height: 900)).width, 391)
        put(c)
        XCTAssertEqual(ears.asked, Array(1...28))
        XCTAssertFalse(try XCTUnwrap(day(9, in: c)).isEnabled)
        try XCTUnwrap(day(16, in: c)).sendActions(for: .touchUpInside)
        XCTAssertEqual(ears.chosen, ["16"])
        XCTAssertEqual(one.selectedDate?.month, 2)
        XCTAssertEqual(c.visibleDateComponents.month, 2)
        window.layoutIfNeeded()
        XCTAssertTrue(try XCTUnwrap(day(16, in: c)).isSelected)
    }
    func testManyDaysAreChosenAndLetGo() throws {
        let c = UICalendarView(frame: CGRect(x: 16, y: 100, width: 370, height: 400)), ears = Ears(), many = UICalendarSelectionMultiDate(delegate: ears)
        c.calendar = Calendar(identifier: .gregorian)
        c.locale = Locale(identifier: "en_US")
        c.visibleDateComponents = DateComponents(year: 2027, month: 2)
        many.selectedDates = [DateComponents(year: 2027, month: 2, day: 8)]
        c.selectionBehavior = many
        put(c)
        try XCTUnwrap(day(10, in: c)).sendActions(for: .touchUpInside)
        try XCTUnwrap(day(8, in: c)).sendActions(for: .touchUpInside)
        XCTAssertEqual(ears.chosen, ["+10", "-8"])
        XCTAssertEqual(many.selectedDates.map(\.day), [10])
    }
    func testAWheelShowsViewsOfTheApp() throws {
        let p = UIPickerView(frame: CGRect(x: 0, y: 100, width: 402, height: 216)), ears = Ears()
        (p.dataSource, p.delegate) = (ears, ears)
        put(p)
        XCTAssertEqual(p.rowSize(forComponent: 0), CGSize(width: 80, height: 50))
        XCTAssertEqual(p.rowSize(forComponent: 1).width, 120)
        XCTAssertEqual((p.view(forRow: 2, forComponent: 1) as? UILabel)?.text, "1.2")
        XCTAssertNil(p.view(forRow: 40, forComponent: 1))
        p.selectRow(500, inComponent: 1, animated: false)
        XCTAssertEqual((p.view(forRow: 500, forComponent: 1) as? UILabel)?.text, "1.500")
        XCTAssertEqual(p.view(forRow: 500, forComponent: 1)?.frame.minY ?? 0, 83, accuracy: 0.001)
        XCTAssertNil(p.view(forRow: 2, forComponent: 1))
        // Only those that can be seen are made.
        XCTAssertLessThan(ears.made, 20)
    }
}
