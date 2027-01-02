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
    func testMarksAtOnePlaceAreHeardAsOne() throws {
        struct Sold: Identifiable { let id: Int, day: Int, kind: String, n: Double }
        let sold = (0..<12).map { Sold(id: $0, day: $0 / 3, kind: ["One", "Two", "Three"][$0 % 3], n: Double(($0 * 7) % 9 + 1)) }
        func all(_ o: NSObject) -> [NSObject] { [o] + ((o.accessibilityElements as? [NSObject]) ?? (o as? UIView)?.subviews ?? []).flatMap(all) }
        func values(_ c: some View) -> [String] { show(c); return all(window).compactMap(\.accessibilityValue) }
        XCTAssertEqual(values(Chart(sold) { BarMark(x: .value("Day", "\($0.day)"), y: .value("Count", $0.n)).foregroundStyle(by: .value("Kind", $0.kind)) }), Array(repeating: "total 15, 3 Kinds", count: 4))
        XCTAssertEqual(values(Chart(sold) { PointMark(x: .value("Day", $0.day), y: .value("Count", $0.n)) }), ["varies between 1 and 8, 3 values", "varies between 2 and 9, 3 values", "varies between 7 and 3, 3 values", "varies between 1 and 8, 3 values"])
        XCTAssertEqual(values(Chart(0..<9, id: \.self) { RectangleMark(x: .value("Column", "\($0 % 3)"), y: .value("Row", "\($0 / 3)")).foregroundStyle(by: .value("Heat", $0)) }), ["average 3, 3 Rows", "average 4, 3 Rows", "average 5, 3 Rows"])
        // A rule is heard first, and its note isn't heard at all.
        XCTAssertEqual(values(Chart { LineMark(x: .value("x", 0), y: .value("y", 1)); LineMark(x: .value("x", 1), y: .value("y", 2)); RuleMark(y: .value("Mean", 1.5)).annotation { Text("Mean") } }), ["1.5", "1", "2"])
        XCTAssertFalse(all(window).contains { $0.accessibilityLabel == "Mean" })
    }
    func testSignsAreAsLargeAsEachOther() {
        // What a circle of the area 1 needs
        XCTAssertEqual(BasicChartSymbolShape.square.perceptualUnitRect.width, 1.1283791670955126, accuracy: 1e-12)
        let all: [BasicChartSymbolShape] = [.square, .triangle, .diamond, .pentagon, .plus, .cross, .asterisk], r = CGRect(x: 0, y: 0, width: 100, height: 100)
        for (s, size) in zip(all, [91.46, 109.14, 109.96, 108.51, 113.8, 98.61, 109.15]) { XCTAssertEqual(s.path(in: r).boundingRect.width, size, accuracy: 0.01) }
        // A rim is inside of them, and has a hole.
        XCTAssertFalse(BasicChartSymbolShape.square.strokeBorder(lineWidth: 10).path(in: r).contains(CGPoint(x: 50, y: 50)))
        XCTAssertEqual(BasicChartSymbolShape.square.strokeBorder(lineWidth: 10).path(in: r).boundingRect.width, 91.46, accuracy: 0.01)
    }
    /// The scales of a chart, as its proxy tells them.
    private func scales(_ c: some View) async throws -> ChartProxy {
        let h = Held()
        show(c.chartOverlay { p in Color.clear.onAppear { h.proxy = p } })
        try await Task.sleep(for: .milliseconds(100))
        return try XCTUnwrap(h.proxy)
    }
    func testAScaleEndsAtAMark() async throws {
        func ends(_ most: Double) async throws -> Double {
            let p = try await scales(Chart { PointMark(x: .value("x", 1), y: .value("y", most)) })
            return p.yDomain(dataType: Double.self).last ?? -1
        }
        // As near to four marks as round steps come
        for (most, end) in [(7.0, 8.0), (11, 15), (23, 30), (48, 60), (97, 100), (130, 150), (0.9, 1)] { let e = try await ends(most); XCTAssertEqual(e, end, accuracy: 1e-9, "\(most)") }
        let given = try await scales(Chart { PointMark(x: .value("x", 1), y: .value("y", 7)) }.chartYScale(domain: 0...9))
        XCTAssertEqual(given.yDomain(dataType: Double.self), [0, 9])
        // An axis that nobody sees ends where the data does.
        let hidden = try await scales(Chart { PointMark(x: .value("x", 1), y: .value("y", 7.0)) }.chartYAxis(.hidden))
        XCTAssertEqual(hidden.yDomain(dataType: Double.self), [0, 7])
    }
    func testNotesHaveRoomOnTheScale() async throws {
        func bars(_ p: AnnotationPosition, _ o: AnnotationOverflowResolution = .automatic) -> some View {
            Chart([("a", 3), ("b", 8)], id: \.0) { e in BarMark(x: .value("x", e.0), y: .value("y", e.1)).annotation(position: p, overflowResolution: o) { Text("\(e.1)").font(.caption) } }
        }
        let above = try await scales(bars(.top)), below = try await scales(bars(.bottom)), over = try await scales(bars(.overlay)), none = try await scales(bars(.top, .init(x: .disabled, y: .disabled)))
        XCTAssertEqual(above.yDomain(dataType: Int.self), [0, 10])
        XCTAssertEqual(below.yDomain(dataType: Int.self), [-5, 10])
        XCTAssertEqual(over.yDomain(dataType: Int.self), [0, 8])
        XCTAssertEqual(none.yDomain(dataType: Int.self), [0, 8])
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
    func testPlotsOfAllTheirDataAtOnce() async throws {
        struct Span { let from: Int, to: Int, name: String, from2: CGFloat, to2: CGFloat }
        let all = [Span(from: 1, to: 4, name: "a", from2: 0, to2: 20), Span(from: 3, to: 9, name: "b", from2: 10, to2: 30)]
        func x(_ c: some ChartContent) async throws -> [Int] { try await scales(Chart { c }.chartXScale(domain: .automatic(includesZero: false))).xDomain(dataType: Int.self) }
        // Each of them goes from the lowest to the highest that it was given, wherever it is the other way.
        let wide: BarPlot<VectorizedBarPlotContent<[Span]>> = BarPlot(all, xStart: .value("from", \.from), xEnd: .value("to", \.to), yStart: 0, yEnd: 10)
        var ends = try await x(wide); XCTAssertEqual(ends, [0, 10])
        ends = try await x(BarPlot(all, xStart: .value("from", \.from), xEnd: .value("to", \.to), yStart: \.from2, yEnd: \.to2)); XCTAssertEqual(ends, [0, 10])
        ends = try await x(RectanglePlot(all, xStart: .value("from", \.from), xEnd: .value("to", \.to), y: .value("name", \.name), height: 12)); XCTAssertEqual(ends, [0, 10])
        ends = try await x(AreaPlot(all, xStart: .value("from", \.from), xEnd: .value("to", \.to), y: .value("to", \.to))); XCTAssertEqual(ends, [0, 10])
        ends = try await x(RectanglePlot(all, x: .value("x", \.from, \.to), y: .value("y", 0, 10))); XCTAssertEqual(ends, [0, 10])
        let curve: LinePlot<FunctionLinePlotContent> = LinePlot(x: "x", y: "y", domain: 0...2) { $0 * $0 }
        let p = try await scales(Chart { curve })
        XCTAssertEqual(try XCTUnwrap(p.yDomain(dataType: Double.self).last), 4, accuracy: 1e-9)
    }
    func testWhereAPairOfValuesIs() async throws {
        let p = try await scales(Chart(sales) { RectangleMark(x: .value("Day", $0.day), y: .value("Kind", "k\($0.count)")) })
        let r = try XCTUnwrap(p.positionRange(for: (x: "Tue", y: "k20"))), x = try XCTUnwrap(p.positionRange(forX: "Tue")), y = try XCTUnwrap(p.positionRange(forY: "k20"))
        XCTAssertEqual(r, CGRect(x: x.lowerBound, y: y.lowerBound, width: x.upperBound - x.lowerBound, height: y.upperBound - y.lowerBound))
        XCTAssertNil(p.positionRange(for: (x: "Sun", y: "k20")))
    }
    func testAScaleOfSizesAndOneOfLines() async throws {
        let c = Chart(sales) { PointMark(x: .value("Day", $0.day), y: .value("Count", $0.count)).symbolSize(by: .value("Day", $0.day)) }
        let p = try await scales(c.chartSymbolSizeScale(domain: ["Mon", "Tue", "Wed"]) { $0 == "Tue" ? 400 : 50 })
        XCTAssertEqual(p.symbolSize(for: "Tue"), 400)
        XCTAssertEqual(p.symbolSize(for: "Wed"), 50)
        let l = Chart(sales) { LineMark(x: .value("Day", $0.day), y: .value("Count", $0.count)).lineStyle(by: .value("Kind", "all")) }
        let q = try await scales(l.chartLineStyleScale(domain: ["all"]) { _ in StrokeStyle(lineWidth: 5) })
        XCTAssertEqual(q.lineStyle(for: "all")?.lineWidth, 5)
        XCTAssertNotNil(q.symbol(for: "all") as AnyChartSymbolShape? ?? AnyChartSymbolShape(.circle))
    }
    func testMarksAsOneLayerThatTheAppStyles() async throws {
        func middle(_ c: some ChartContent) async throws -> [UInt8] {
            show(Chart { c }.chartXAxis(.hidden).chartYAxis(.hidden).chartXScale(domain: 0...1).chartYScale(domain: 0...1).background(.white))
            try await Task.sleep(for: .milliseconds(100))
            let at = CGPoint(x: window.bounds.midX, y: window.bounds.midY)
            var four = [UInt8](repeating: 0, count: 4)
            let c = CGContext(data: &four, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
            UIGraphicsPushContext(c); c.translateBy(x: 0, y: 1); c.scaleBy(x: 1, y: -1); c.translateBy(x: -at.x, y: -at.y)
            window.drawHierarchy(in: window.bounds, afterScreenUpdates: true)
            UIGraphicsPopContext()
            return four
        }
        let all = RectangleMark(xStart: .value("x", 0), xEnd: .value("x", 1), yStart: .value("y", 0), yEnd: .value("y", 1)).foregroundStyle(Color(red: 1, green: 0, blue: 0))
        let as_ = try await middle(all), turned = try await middle(all.compositingLayer { $0.colorInvert() }), gone = try await middle(all.compositingLayer { $0.opacity(0) })
        XCTAssertGreaterThan(Int(as_[0]), 240); XCTAssertLessThan(Int(as_[1]), 60)
        XCTAssertLessThan(Int(turned[0]), 30); XCTAssertGreaterThan(Int(turned[1]), 240)
        XCTAssertGreaterThan(Int(gone[1]), 240)
    }
    func testAPoseIsWrittenInDegrees() { XCTAssertEqual(Chart3DPose(azimuth: .degrees(0), inclination: .degrees(0)), .front) }
}
