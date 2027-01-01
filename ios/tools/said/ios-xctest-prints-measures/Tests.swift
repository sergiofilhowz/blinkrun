import XCTest
func say(_ s: String) { print("§ \(s)") }
class KMeasure: XCTestCase {
    private func o(_ i: XCTMeasureOptions.InvocationOptions, _ n: Int = 1) -> XCTMeasureOptions { let o = XCTMeasureOptions(); o.invocationOptions = i; o.iterationCount = n; return o }
    func testSecondRuns() { measure(options: o([])) { say("a") }; measure(options: o([])) { say("b") } }
    func testSecondOldRuns() { measure(options: o([])) { say("a") }; measure { say("b") } }
    func testOldThenNew() { measure { }; measure(options: o([])) { say("b") } }
    func testUnknownRuns() { measureMetrics([XCTPerformanceMetric("own")], automaticallyStartMeasuring: true) { say("in") } }
    func testNoStopInOne() { var n = 0; measure(options: o([.manuallyStop], 3)) { n += 1; say("\(n)"); if n != 2 { stopMeasuring() } } }
    func testStopInAutoInOne() { var n = 0; measure(options: o([], 3)) { n += 1; say("\(n)"); if n == 3 { stopMeasuring() } } }
    func testNoneStarted() { var n = 0; measure(options: o([.manuallyStart], 3)) { n += 1; say("\(n)"); if n == 1 { startMeasuring() } } }
    func testNeitherInManual() { measure(options: o([.manuallyStart, .manuallyStop])) { say("in") } }
    func testStartOnly() { measure(options: o([.manuallyStart, .manuallyStop])) { say("in"); startMeasuring() } }
    func testStopOnlyInStop() { measure(options: o([.manuallyStart])) { say("in"); stopMeasuring(); say("more") } }
    func testStopInStartMode() { measure(options: o([.manuallyStart])) { say("in"); startMeasuring(); stopMeasuring(); say("more") } }
    func testStartInStopMode() { measure(options: o([.manuallyStop])) { say("in"); usleep(20000); startMeasuring(); stopMeasuring(); say("more") } }
    func testNewInOld() { measure { say("in"); self.measure(options: self.o([])) { say("inner") } } }
    func testOldInNew() { measure(options: o([])) { say("in"); self.measure { say("inner") } } }
    func testFailsInOne() { var n = 0; measure(options: o([], 2)) { n += 1; say("\(n)"); if n == 2 { XCTFail("x") } } }
    func testRaisesInOne() { var n = 0; measure(options: o([], 2)) { n += 1; say("\(n)"); if n == 2 { NSException(name: .genericException, reason: "r").raise() } } }
    func testOfSetUp() { say("test"); measure { } }
    override func setUp() { if name.contains("OfSetUp") { measure { } } }
    private final class Less: NSObject, XCTMetric {
        nonisolated(unsafe) static var n = 0
        func copy(with zone: NSZone? = nil) -> Any { Less() }
        func reportMeasurements(from a: XCTPerformanceMeasurementTimestamp, to b: XCTPerformanceMeasurementTimestamp) throws -> [XCTPerformanceMeasurement] { Self.n += 1; return Self.n == 2 ? [] : [XCTPerformanceMeasurement(identifier: "a\(Self.n % 2)", displayName: "A", doubleValue: Double(Self.n), unitSymbol: "u")] }
    }
    func testUneven() { measure(metrics: [Less()], options: o([], 4)) { } }
    private final class Bad: NSObject, XCTMetric {
        nonisolated(unsafe) static var n = 0
        func copy(with zone: NSZone? = nil) -> Any { Bad() }
        func reportMeasurements(from a: XCTPerformanceMeasurementTimestamp, to b: XCTPerformanceMeasurementTimestamp) throws -> [XCTPerformanceMeasurement] { Self.n += 1; say("asked \(Self.n)"); if Self.n == 2 { throw CocoaError(.fileNoSuchFile) }; return [] }
    }
    func testThrowsInOne() { measure(metrics: [Bad()], options: o([], 3)) { } }
}
class KWait: XCTestCase {
    func testInvertedMet() { let e = expectation(description: "a"); e.isInverted = true; e.fulfill(); waitForExpectations(timeout: 0.1) { say("\($0.map { "\($0)" } ?? "nil")") } }
    func testOrderHandler() { _ = expectation(description: "a"); waitForExpectations(timeout: 0.1) { say("\($0.map { "\($0)" } ?? "nil")"); XCTFail("in handler") } }
    func testWaitForTwice() { expectation(description: "a").fulfill(); waitForExpectations(timeout: 0.1); waitForExpectations(timeout: 0.1) }
    func testTimesOfWords() { for t in [0.5, 1, 1.25, 10, 0.001, 100, 1e7, 0.123456789] { if t < 0.2 { let e = XCTestExpectation(description: "t"); wait(for: [e], timeout: t) } } }
    func testOneOfCount() { let e = expectation(description: "a"); e.expectedFulfillmentCount = 3; e.fulfill(); wait(for: [e], timeout: 0.05) }
    func testDarwin() { let e = XCTDarwinNotificationExpectation(notificationName: "dev.one.two"); say("\(e) | \(e.expectationDescription)"); say("\(XCTNSNotificationExpectation(name: Notification.Name("n")))"); say("\(XCTNSNotificationExpectation(name: Notification.Name("n"), object: "o" as NSString))"); let o = NSMutableDictionary(); say("\(XCTKVOExpectation(keyPath: "k", object: o))"); say("\(XCTKVOExpectation(keyPath: "k", object: o, expectedValue: 3))"); say("\(XCTNSPredicateExpectation(predicate: NSPredicate(format: "count == 1"), object: o))"); say("\(XCTNSPredicateExpectation(predicate: NSPredicate(format: "count == 1"), object: nil))") }
    func testChanged() { let e = expectation(description: "a"); e.expectationDescription = "b"; say("\(e)"); wait(for: [e], timeout: 0.01) }
}
