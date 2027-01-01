import SwiftUI
import UIKit
import XCTest

/// A month whose days are chosen, several at once.
@MainActor final class DaysTests: XCTestCase {
    private static func day(_ n: Int) -> DateComponents { DateComponents(calendar: Calendar(identifier: .gregorian), era: 1, year: 2026, month: 3, day: n) }
    private final class Kept: ObservableObject { @Published var all: Set<DateComponents> = [DaysTests.day(3), DaysTests.day(10)] }
    private struct Days: View {
        @ObservedObject var kept: Kept
        let range: Range<Date>
        var body: some View { MultiDatePicker("Days", selection: $kept.all, in: range).environment(\.calendar, Calendar(identifier: .gregorian)) }
    }
    private var window: UIWindow!
    private func find(_ v: UIView) -> UICalendarView? { v as? UICalendarView ?? v.subviews.lazy.compactMap { self.find($0) }.first }

    func testSeveralDays() throws {
        let c = Calendar(identifier: .gregorian), kept = Kept(), from = try XCTUnwrap(c.date(from: Self.day(5))), to = try XCTUnwrap(c.date(from: Self.day(20)))
        let host = UIHostingController(rootView: Days(kept: kept, range: from..<to))
        window = UIWindow(frame: CGRect(x: 0, y: 0, width: 402, height: 874))
        window.rootViewController = host; window.isHidden = false; window.layoutIfNeeded()
        let v = try XCTUnwrap(find(host.view)), s = try XCTUnwrap(v.selectionBehavior as? UICalendarSelectionMultiDate)
        XCTAssertEqual(v.visibleDateComponents.month, 3)
        XCTAssertEqual(v.visibleDateComponents.year, 2026)
        XCTAssertEqual(Set(s.selectedDates.map(\.day)), [3, 10])
        // What a finger does is said to who made it, and the set has it.
        s.delegate?.multiDateSelection(s, didSelectDate: Self.day(12))
        RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.1)); window.layoutIfNeeded()
        XCTAssertEqual(Set(kept.all.map(\.day)), [3, 10, 12])
        kept.all = [Self.day(15)]
        RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.1)); window.layoutIfNeeded()
        XCTAssertEqual(s.selectedDates.map(\.day), [15])
    }
    /// The numbers are those of the simulator of iOS 27.
    func testItsSize() {
        func size<V: View>(_ v: V, _ room: CGSize) -> CGSize { UIHostingController(rootView: v).sizeThatFits(in: room) }
        let days = MultiDatePicker("Days", selection: .constant([]))
        XCTAssertEqual(size(days.fixedSize(), CGSize(width: 402, height: 874)).width, 391, accuracy: 0.1)
        XCTAssertEqual(size(days.fixedSize(), CGSize(width: 402, height: 874)).height, 382.667, accuracy: 0.1)
        XCTAssertEqual(size(days, CGSize(width: 402, height: 778)).height, 778, accuracy: 0.1)
        XCTAssertEqual(size(days, CGSize(width: 402, height: 340)).height, 382.667, accuracy: 0.1)
    }
}
