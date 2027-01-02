import SwiftUI
import UIKit
import XCTest

/// Texts that go with the clock, and the styles they have.
@MainActor final class LiveTests: XCTestCase {
    private let start = Date(timeIntervalSinceReferenceDate: 731_337_840), us = Locale(identifier: "en_US")
    private func said(_ s: some DiscreteFormatStyle<Date, AttributedString>, _ after: Double) -> String { String(s.locale(us).format(start + after).characters) }

    func testTimers() {
        let r = start..<start + 4000
        XCTAssertEqual([-5, 0, 0.5, 1, 399, 400, 3940.5, 4000, 5000].map { said(.timer(countingDownIn: r), $0) }, ["1:06:40", "1:06:40", "1:06:40", "1:06:39", "1:00:01", "1:00:00", "1:00", "0:00", "0:00"])
        XCTAssertEqual([0, 0.9, 59.9, 60, 3600, 5000].map { said(.timer(countingUpIn: r), $0) }, ["0:00", "0:00", "0:59", "1:00", "1:00:00", "1:06:40"])
        XCTAssertEqual(said(.timer(countingUpIn: r, showsHours: false), 3600), "60:00")
        // Without seconds there is no clock.
        XCTAssertEqual(said(.timer(countingUpIn: r, maxFieldCount: 2), 3960), "1 hour, 6 minutes")
        XCTAssertEqual([0, 1.239, 61, 3661.5].map { said(.stopwatch(startingAt: start), $0) }, ["00:00.00", "00:01.23", "01:01.00", "01:01:01.50"])
    }
    func testHowFar() {
        let all: [(Double, String)] = [(0, "0 seconds"), (-61, "\u{2212}1 minute, 1 second"), (60, "1 minute, 0 seconds"), (3600, "1 hour, 0 minutes"), (86400, "1 day"), (90061, "1 day, 1 hour")]
        for (s, w) in all { XCTAssertEqual(said(.offset(to: start), s), w) }
        XCTAssertEqual(said(.offset(to: start, sign: .always()), 60), "+1 minute, 0 seconds")
        XCTAssertEqual(said(.offset(to: start, sign: .never), -60), "1 minute, 0 seconds")
    }
    func testWhenItIsAnother() {
        let down = SystemFormatStyle.Timer.timer(countingDownIn: start..<start + 90), watch = SystemFormatStyle.Stopwatch.stopwatch(startingAt: start, maxPrecision: .seconds(1)), far = SystemFormatStyle.DateOffset.offset(to: start)
        XCTAssertEqual(down.discreteInput(after: start + 2.5), start + 3)
        XCTAssertNil(down.discreteInput(after: start + 90))
        XCTAssertNil(down.discreteInput(before: start))
        XCTAssertEqual(watch.discreteInput(after: start + 2.5), start + 3)
        XCTAssertEqual(far.discreteInput(after: start + 3700), start + 3720)
        XCTAssertEqual(far.discreteInput(after: start + 90061), start + 93600)
    }
    /// What a screen shows goes on by itself, in a text of its own, in one with other words, and not any more at its end.
    func testTheScreenGoesOn() async {
        let now = Date(), window = UIWindow.ofThePhone()
        window.rootViewController = UIHostingController(rootView: VStack {
            Text(.currentDate, format: .stopwatch(startingAt: now - 100, maxPrecision: .seconds(1)))
            Text("Left: \(.currentDate, format: .timer(countingDownIn: now - 100..<now + 2))")
            Text(timerInterval: now - 100...now + 1000, countsDown: false)
            Text(now - 200, style: .timer)
            Text("Still")
        })
        window.makeKeyAndVisible()
        func words() -> [String] {
            var all: [String] = []
            func look(_ o: NSObject) { if let l = o.accessibilityLabel { all.append(l) }; for e in o.accessibilityElements ?? [] { if let e = e as? NSObject { look(e) } }; for v in (o as? UIView)?.subviews ?? [] { look(v) } }
            look(window)
            return all
        }
        await until { words().contains("Still") }
        let first = words()
        XCTAssertTrue(first.contains { $0.hasPrefix("01:4") }, "\(first)")
        await until { words().contains("Left: 0:00") }
        XCTAssertTrue(words().contains("Left: 0:00"), "\(words())")
        let later = words()
        XCTAssertEqual(first.count, later.count)
        XCTAssertEqual(zip(first, later).filter { $0 == $1 }.map { $0.0 }, ["Still"])
        window.isHidden = true
    }
}
