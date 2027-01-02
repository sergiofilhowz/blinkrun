import XCTest
@_spi(Fingers) @_spi(Modules) import UIKit

/// A month whose days are chosen and marked, and wheels with views of the app's own.
@MainActor final class CalendarTests: XCTestCase {
    private final class Ears: NSObject, UICalendarViewDelegate, UICalendarSelectionSingleDateDelegate, UICalendarSelectionMultiDateDelegate, UIPickerViewDataSource, UIPickerViewDelegate {
        var asked: [Int] = [], chosen: [String] = [], made = 0
        func calendarView(_ v: UICalendarView, decorationFor d: DateComponents) -> UICalendarView.Decoration? { asked.append(d.day ?? 0); return d.day == 3 ? .default(color: .red) : d.day == 4 ? .image(nil) : d.day == 5 ? .customView { let l = UILabel(); l.text = "Too long for it"; return l } : nil }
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
        // A view under a day goes no further than that day, and a mark without a picture is a dot.
        let five = try XCTUnwrap(day(5, in: c)), own = try XCTUnwrap(five.subviews.first)
        XCTAssertTrue(own.clipsToBounds)
        XCTAssertEqual([own.frame.minX, own.frame.width, own.frame.height], [2, five.bounds.width - 4, 52 / 3.0])
        XCTAssertTrue(try XCTUnwrap(own.subviews.first).frame.width > own.frame.width)
        let low = CGPoint(x: day(4, in: c)!.bounds.midX, y: day(4, in: c)!.bounds.maxY - 26 / 3)
        XCTAssertLessThan(try grey(window, day(4, in: c)!.convert(low, to: nil)), 250)
        XCTAssertGreaterThan(try grey(window, day(6, in: c)!.convert(low, to: nil)), 250)
    }
    private func grey(_ w: UIWindow, _ p: CGPoint) throws -> Int {
        w.backgroundColor = .white
        let c = try XCTUnwrap(CGContext(data: nil, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        let i = try XCTUnwrap(UIGraphicsImageRenderer(bounds: CGRect(origin: p, size: CGSize(width: 1, height: 1))).image { _ in w.drawHierarchy(in: w.bounds, afterScreenUpdates: true) }.cgImage)
        c.draw(i, in: CGRect(x: 0, y: 0, width: 1, height: 1))
        return Int(try XCTUnwrap(c.data).load(as: UInt8.self))
    }
    /// It is as high as its width says from the first turn on, and a day is told in the calendar that it comes to.
    func testAMonthInAPage() {
        let w = UIWindow.ofThePhone(), page = UIViewController(), c = UICalendarView(), one = UICalendarSelectionSingleDate(delegate: nil)
        c.calendar = Calendar(identifier: .gregorian)
        c.calendar.locale = Locale(identifier: "pt_BR")
        one.selectedDate = DateComponents(calendar: Calendar(identifier: .gregorian), year: 2026, month: 3, day: 12)
        XCTAssertNil(one.selectedDate?.era)
        c.selectionBehavior = one
        XCTAssertEqual([one.selectedDate?.era, one.selectedDate?.day], [1, 12])
        c.translatesAutoresizingMaskIntoConstraints = false
        w.rootViewController = page
        page.view.addSubview(c)
        NSLayoutConstraint.activate([c.leadingAnchor.constraint(equalTo: page.view.leadingAnchor, constant: 16), c.trailingAnchor.constraint(equalTo: page.view.trailingAnchor, constant: -16), c.topAnchor.constraint(equalTo: page.view.topAnchor)])
        w.makeKeyAndVisible()
        w.layoutIfNeeded()
        XCTAssertEqual(c.frame.height, c.sizeThatFits(CGSize(width: 370, height: 0)).height, accuracy: 0.01)
        w.isHidden = true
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
    private func road(in v: UIView) -> UIScrollView? { v.subviews.lazy.compactMap { $0 as? UIScrollView ?? self.road(in: $0) }.first }
    private func title(_ v: UICalendarView) -> String? { Asked.tree().first { $0.name == "DatePicker.Show" }?.value }
    /// The months lie side by side: a finger pulls the next one in, and it is that one's turn as soon as more of it is seen.
    func testMonthsArePulledIn() async throws {
        let w = UIWindow.ofThePhone(), c = UICalendarView(frame: CGRect(x: 16, y: 100, width: 370, height: 420)), ears = Ears()
        c.calendar = Calendar(identifier: .gregorian)
        c.locale = Locale(identifier: "en_US")
        c.visibleDateComponents = DateComponents(year: 2026, month: 2)
        c.availableDateRange = DateInterval(start: c.calendar.date(from: DateComponents(year: 2026, month: 1, day: 5))!, end: c.calendar.date(from: DateComponents(year: 2026, month: 4, day: 2))!)
        c.delegate = ears
        w.addSubview(c)
        w.makeKeyAndVisible()
        w.layoutIfNeeded()
        let s = try XCTUnwrap(road(in: c))
        XCTAssertEqual([s.contentOffset.x, s.contentSize.width], [1110, 2590])
        XCTAssertEqual(s.frame.minY, 256 / 3, accuracy: 0.001)
        let f = Finger(CGPoint(x: 340, y: 350), in: w)
        f.down(at: 0)
        f.move(to: CGPoint(x: 300, y: 350), at: 0.1)
        f.move(to: CGPoint(x: 180, y: 350), at: 0.3)
        XCTAssertEqual(ears.chosen, [])
        f.move(to: CGPoint(x: 120, y: 350), at: 0.4)
        XCTAssertEqual(ears.chosen, ["from 2"])
        XCTAssertEqual(c.visibleDateComponents.month, 3)
        XCTAssertEqual(title(c), "March 2026")
        f.up(at: 1)
        await until { s.contentOffset.x == 1110 }
        XCTAssertEqual(c.visibleDateComponents.month, 3)
        // An arrow goes to the next one, which is the last that there is.
        let ahead = try XCTUnwrap(arrows(c).last)
        ahead.sendActions(for: .touchUpInside)
        XCTAssertEqual(ears.chosen, ["from 2", "from 3"])
        XCTAssertFalse(ahead.isEnabled)
        await until { s.contentInset.right == -1110 }
        XCTAssertEqual(s.contentInset.right, -1110)
        XCTAssertEqual(s.contentInset.left, 0)
        // By code nobody is told.
        c.setVisibleDateComponents(DateComponents(year: 2026, month: 1), animated: true)
        XCTAssertEqual(c.visibleDateComponents.month, 1)
        XCTAssertEqual(s.contentOffset.x, 2220, accuracy: 1)
        await until { s.contentOffset.x == 1110 }
        XCTAssertEqual(title(c), "January 2026")
        XCTAssertEqual(ears.chosen.count, 2)
        w.isHidden = true
    }
    private func arrows(_ v: UIView) -> [UIControl] { v.subviews.flatMap { ($0 as? UIControl).map { [$0] } ?? arrows($0) }.filter { $0.accessibilityLabel == "Previous Month" || $0.accessibilityLabel == "Next Month" } }
    /// Where weeks are chosen the first and the last have all of their days; where there is little room the names of the days keep theirs from the edges, and wide ones are letters.
    func testWeeksAndNarrowMonths() throws {
        let c = UICalendarView(frame: CGRect(x: 16, y: 100, width: 300, height: 400)), week = UICalendarSelectionWeekOfYear(delegate: nil)
        c.calendar = Calendar(identifier: .gregorian)
        c.locale = Locale(identifier: "fr_FR")
        c.visibleDateComponents = DateComponents(year: 2027, month: 2)
        c.selectionBehavior = week
        put(c)
        // Another language doesn't change the day that a week begins with.
        let before = try XCTUnwrap(day("dimanche 31 janvier", in: c)), after = try XCTUnwrap(day("samedi 6 mars", in: c))
        XCTAssertEqual(before.frame.minY, 1)
        XCTAssertEqual(before.frame.minX, 3.5, accuracy: 1)
        XCTAssertEqual(after.frame.maxX, 296, accuracy: 1)
        (before as? UIControl)?.sendActions(for: .touchUpInside)
        XCTAssertEqual(week.selectedWeekOfYear?.weekOfYear, 6)
        let p = UIDatePicker()
        p.datePickerMode = .date
        p.preferredDatePickerStyle = .inline
        XCTAssertEqual(p.sizeThatFits(CGSize(width: 370, height: 1000)), CGSize(width: 320, height: 324))
    }
    private func day(_ name: String, in v: UIView) -> UIView? { v.accessibilityLabel?.lowercased() == name ? v : v.subviews.lazy.compactMap { self.day(name, in: $0) }.first }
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
