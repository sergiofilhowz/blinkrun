import Charts
import SwiftUI
import XCTest

/// Charts: where their axes put things, and what somebody who listens hears of them.
@MainActor final class ChartTests: XCTestCase {
    private var window: UIWindow!
    override func setUp() async throws { window = .ofThePhone() }
    override func tearDown() async throws { window.isHidden = true }
    private struct Sale: Identifiable { let day: String, count: Int; var id: String { day } }
    private let sales = [Sale(day: "Mon", count: 10), Sale(day: "Tue", count: 20), Sale(day: "Wed", count: 15)]
    @Observable final class Held { var proxy: ChartProxy?; var plot = CGRect.zero }
    private func show(_ c: some View) { window.rootViewController = UIHostingController(rootView: c.frame(width: 300, height: 200)); window.makeKeyAndVisible(); window.layoutIfNeeded() }
    private func overlaid(_ h: Held) -> some View {
        Chart(sales) { BarMark(x: .value("Day", $0.day), y: .value("Count", $0.count)) }
            .chartYScale(domain: 0...20)
            .chartOverlay { p in GeometryReader { g in Color.clear.onAppear { h.proxy = p; h.plot = p.plotFrame.map { g[$0] } ?? .zero } } }
    }
    func testWhereValuesAre() async throws {
        let h = Held()
        show(overlaid(h))
        try await Task.sleep(for: .milliseconds(200))
        let p = try XCTUnwrap(h.proxy), size = p.plotSize
        XCTAssertEqual(h.plot.size, size)
        XCTAssertEqual(try XCTUnwrap(p.position(forY: 20)), 0, accuracy: 0.5)
        XCTAssertEqual(try XCTUnwrap(p.position(forY: 0)), size.height, accuracy: 0.5)
        XCTAssertEqual(try XCTUnwrap(p.position(forY: 10)), size.height / 2, accuracy: 0.5)
        XCTAssertEqual(try XCTUnwrap(p.position(forX: "Tue")), size.width / 2, accuracy: 0.5)
        XCTAssertEqual(p.value(atX: size.width / 6, as: String.self), "Mon")
        XCTAssertEqual(try XCTUnwrap(p.value(atY: size.height / 4, as: Double.self)), 15, accuracy: 0.1)
        XCTAssertEqual(p.xDomain(dataType: String.self), ["Mon", "Tue", "Wed"])
    }
    func testWhatRoomAnAxisTakes() async throws {
        func plot(_ c: some View) async throws -> CGRect {
            let h = Held()
            show(c.chartOverlay { p in GeometryReader { g in Color.clear.onAppear { h.plot = p.plotFrame.map { g[$0] } ?? .zero } } })
            try await Task.sleep(for: .milliseconds(100))
            return h.plot
        }
        func same(_ a: CGRect, _ w: CGFloat, _ h: CGFloat, _ line: UInt = #line) { XCTAssertEqual(a.width, w, accuracy: 0.5, line: line); XCTAssertEqual(a.height, h, accuracy: 0.5, line: line) }
        let bars = Chart(sales) { BarMark(x: .value("Day", $0.day), y: .value("Count", $0.count)) }
        // Its words, in whole points, and four of them in between: "20" beside the plot, and a line of words under it.
        let usual = try await plot(bars)
        same(usual, usual.width, 182); XCTAssertEqual(usual.width, 282, accuracy: 1)
        // What the app does with the axis is done to what is drawn, and the plot stays as large as it was.
        same(try await plot(bars.chartXAxisStyle { $0.frame(height: 60) }), usual.width, usual.height)
        same(try await plot(bars.chartYAxisStyle { $0.frame(width: 80) }), usual.width, usual.height)
        // Words that stand upright need as much height as they are long. A tick counts if it has a length of its own.
        let upright = try await plot(bars.chartXAxis { AxisMarks { AxisGridLine(); AxisValueLabel("September", orientation: .vertical) } })
        XCTAssertLessThan(upright.height, usual.height - 20)
        same(try await plot(bars.chartXAxis { AxisMarks { AxisGridLine(); AxisTick(); AxisValueLabel() } }), usual.width, usual.height)
        same(try await plot(bars.chartXAxis { AxisMarks { AxisGridLine(); AxisTick(length: 10); AxisValueLabel() } }), usual.width, usual.height - 10)
        same(try await plot(bars.chartXAxis(.hidden).chartYAxis(.hidden)), 300, 200)
        // Whether it shows is said apart from what is in it.
        same(try await plot(bars.chartXAxis { AxisMarks() }.chartXAxis(.hidden).chartYAxis(.hidden)), 300, 200)
    }
    func testWhatIsHeardOfIt() throws {
        // Names are as wide as their step, and a number is in one of some ten round steps.
        show(Chart(sales) { BarMark(x: .value("Day", $0.day), y: .value("Count", $0.count)) })
        func all(_ o: NSObject) -> [NSObject] { [o] + ((o.accessibilityElements as? [NSObject]) ?? (o as? UIView)?.subviews ?? []).flatMap(all) }
        let bars = all(window).filter { $0.accessibilityLabel == "Tue" }
        XCTAssertEqual(bars.first?.accessibilityValue, "20")
        show(Chart { PointMark(x: .value("x", 0), y: .value("y", 1)); PointMark(x: .value("x", 7), y: .value("y", 2)); PointMark(x: .value("x", 10), y: .value("y", 3)) })
        XCTAssertEqual(all(window).filter { $0.accessibilityValue == "2" }.first?.accessibilityLabel, "7 to 8")
    }
    func testBinsAreRoundNumbers() {
        let b = NumberBins(data: [1.0, 7, 12, 18, 23], desiredCount: 5)
        XCTAssertEqual(b.thresholds, [0, 5, 10, 15, 20, 25])
        XCTAssertEqual(b.index(for: 12), 2)
    }
    func testASignTooSmallForItsRimIsNowhere() {
        XCTAssertTrue(Circle().strokeBorder(lineWidth: 2).path(in: CGRect(x: 5, y: 5, width: 0, height: 0)).cgPath.boundingBox.width <= 2)
    }
    func testItsSignsAreItsOwn() {
        let r = Circle().strokeBorder(lineWidth: 2).path(in: CGRect(x: 0, y: 0, width: 10, height: 10)).boundingRect
        for (side, want) in [(r.minX, 0), (r.minY, 0), (r.maxX, 10), (r.maxY, 10)] as [(CGFloat, CGFloat)] { XCTAssertEqual(side, want, accuracy: 0.01) }
    }
}
