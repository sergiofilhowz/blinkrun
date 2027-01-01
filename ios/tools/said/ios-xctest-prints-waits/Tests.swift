import XCTest
func say(_ s: String) { print("§ \(s)") }
nonisolated(unsafe) var zero = Date()
func at() -> String { "\(Int((Date().timeIntervalSince(zero) * 10).rounded()))" }
final class Ear: NSObject, XCTWaiterDelegate {
    func waiter(_ w: XCTWaiter, didTimeoutWithUnfulfilledExpectations all: [XCTestExpectation]) { say("late \(all.map(\.expectationDescription))") }
    func waiter(_ w: XCTWaiter, fulfillmentDidViolateOrderingConstraintsFor e: XCTestExpectation, requiredExpectation r: XCTestExpectation) { say("order \(e.expectationDescription) needs \(r.expectationDescription)") }
    func waiter(_ w: XCTWaiter, didFulfillInvertedExpectation e: XCTestExpectation) { say("inverted \(e.expectationDescription)") }
    func nestedWaiter(_ w: XCTWaiter, wasInterruptedByTimedOutWaiter outer: XCTWaiter) { say("interrupted") }
}
class HPred: XCTestCase {
    override func setUp() { zero = Date() }
    private func p(_ after: Double = 0) -> XCTNSPredicateExpectation {
        XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in say("asked at \(at())"); return Date().timeIntervalSince(zero) >= after }, object: nil)
    }
    func testShort() { say("\(XCTWaiter().wait(for: [p()], timeout: 0.5).rawValue) at \(at())") }
    func testOne() { say("\(XCTWaiter().wait(for: [p()], timeout: 1.0).rawValue) at \(at())") }
    func testOneAndABit() { say("\(XCTWaiter().wait(for: [p()], timeout: 1.1).rawValue) at \(at())") }
    func testLater() { say("\(XCTWaiter().wait(for: [p(1.5)], timeout: 5).rawValue) at \(at())") }
    func testMadeBefore() { let e = p(); RunLoop.main.run(until: Date().addingTimeInterval(1.4)); say("waits at \(at())"); say("\(XCTWaiter().wait(for: [e], timeout: 5).rawValue) at \(at())") }
    func testMadeBeforeSlept() { let e = p(); Thread.sleep(forTimeInterval: 1.4); say("waits at \(at())"); say("\(XCTWaiter().wait(for: [e], timeout: 5).rawValue) at \(at())") }
    func testTwo() { let a = p(), b = p(1.5); say("\(XCTWaiter().wait(for: [a, b], timeout: 5).rawValue) at \(at())") }
    func testHandler() { let e = p(); var n = 0; e.handler = { n += 1; say("handler \(n) at \(at())"); return n == 2 }; say("\(XCTWaiter().wait(for: [e], timeout: 5).rawValue) at \(at())") }
    func testOfTheCase() { let e = expectation(for: NSPredicate { _, _ in say("asked at \(at())"); return true }, evaluatedWith: nil); _ = e; waitForExpectations(timeout: 3) { say("\($0 == nil) at \(at())") } }
    func testAsync() async { let e = p(); let r = await XCTWaiter().fulfillment(of: [e], timeout: 5); say("\(r.rawValue) at \(at())") }
    func testOffMain() { let e = expectation(description: "x"); DispatchQueue.global().async { let q = self.p(); say("\(XCTWaiter().wait(for: [q], timeout: 5).rawValue) at \(at())"); e.fulfill() }; wait(for: [e], timeout: 8) }
    func testNever() { say("\(XCTWaiter().wait(for: [p(9)], timeout: 2.5).rawValue) at \(at())") }
    func testKVOAndRest() { let o = NSMutableDictionary(); let e = XCTKVOExpectation(keyPath: "a", object: o, expectedValue: 1); DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { o["a"] = 1 }; say("\(XCTWaiter().wait(for: [e], timeout: 3).rawValue) at \(at())") }
}
class HOrder: XCTestCase {
    private func run(_ made: String, _ done: String, inverted: String = "") {
        let all = made.map { c in let e = XCTestExpectation(description: "\(c)"); e.isInverted = inverted.contains(c); return e }
        for c in done { all[Array(made).firstIndex(of: c)!].fulfill() }
        let w = XCTWaiter(delegate: ear); say("\(made) \(done): \(w.wait(for: all, timeout: 0.1, enforceOrder: true).rawValue) \(w.fulfilledExpectations.map(\.expectationDescription))")
    }
    private let ear = Ear()
    func testOrders() { run("abc", "abc"); run("abc", "cab"); run("abc", "acb"); run("abc", "bac"); run("abc", "ab"); run("abc", "ac"); run("abc", "b"); run("abc", "ba", inverted: "b"); run("abc", "ac", inverted: "b") }
    func testWords() { let a = expectation(description: "a"), b = expectation(description: "b"), c = expectation(description: "c"); c.fulfill(); a.fulfill(); b.fulfill(); wait(for: [a, b, c], timeout: 0.1, enforceOrder: true) }
    func testAsyncWords() async { let a = expectation(description: "a"), b = expectation(description: "b"); b.fulfill(); await fulfillment(of: [a, b], timeout: 0.1, enforceOrder: true) }
    func testNestedWait() {
        let a = expectation(description: "outer"), b = expectation(description: "inner")
        DispatchQueue.main.async { self.wait(for: [b], timeout: 1); say("inner over") }
        wait(for: [a], timeout: 0.2)
    }
    func testNestedWaiter() {
        let a = XCTestExpectation(description: "outer"), b = XCTestExpectation(description: "inner")
        DispatchQueue.main.async { say("inner \(XCTWaiter(delegate: self.ear).wait(for: [b], timeout: 1).rawValue)") }
        say("outer \(XCTWaiter(delegate: ear).wait(for: [a], timeout: 0.2).rawValue)")
    }
    func testUnwaitedThree() { _ = expectation(description: "a"); _ = expectation(description: "b"); _ = expectation(description: "") }
    func testUnwaitedButMet() { expectation(description: "a").fulfill() }
    func testUnwaitedInverted() { expectation(description: "a").isInverted = true }
    func testEmptyList() { wait(for: [], timeout: 0.1); say("went on"); say("\(XCTWaiter().wait(for: [], timeout: 0.1).rawValue)") }
    func testTimeoutZero() { let a = expectation(description: "a"); DispatchQueue.main.async { a.fulfill() }; wait(for: [a], timeout: 0) }
    func testTimeoutNegative() { let a = expectation(description: "a"); wait(for: [a], timeout: -1) }
    func testSameTwiceOfAWaiter() { let a = XCTestExpectation(description: "a"); a.fulfill(); say("\(XCTWaiter().wait(for: [a, a], timeout: 0.1).rawValue)") }
    func testTwiceOfAWaiter() { let a = XCTestExpectation(description: "a"); a.fulfill(); _ = XCTWaiter().wait(for: [a], timeout: 0.1); say("\(XCTWaiter().wait(for: [a], timeout: 0.1).rawValue)") }
    func testWaiterTwice() { let a = XCTestExpectation(description: "a"), b = XCTestExpectation(description: "b"), w = XCTWaiter(); a.fulfill(); b.fulfill(); _ = w.wait(for: [a], timeout: 0.1); say("\(w.wait(for: [b], timeout: 0.1).rawValue) \(w.fulfilledExpectations.count)") }
    func testOverInAWait() { let a = expectation(description: "a"); a.expectedFulfillmentCount = 2; a.fulfill(); a.fulfill(); a.assertForOverFulfill = false; a.fulfill(); wait(for: [a], timeout: 0.1) }
}
class HMeasure: XCTestCase {
    func testStartInAuto() { measure { startMeasuring() } }
    func testStopInAuto() { measure { stopMeasuring() } }
    func testStopFirst() { let o = XCTMeasureOptions(); o.invocationOptions = [.manuallyStart, .manuallyStop]; o.iterationCount = 1; measure(options: o) { say("in"); stopMeasuring(); startMeasuring() } }
    func testStopTwice() { let o = XCTMeasureOptions(); o.invocationOptions = [.manuallyStop]; o.iterationCount = 1; measure(options: o) { say("in"); stopMeasuring(); say("once"); stopMeasuring(); say("twice") } }
    func testStartTwice() { let o = XCTMeasureOptions(); o.invocationOptions = [.manuallyStart]; o.iterationCount = 1; measure(options: o) { say("in"); startMeasuring(); startMeasuring(); say("twice") } }
    func testZero() { let o = XCTMeasureOptions(); o.iterationCount = 0; measure(options: o) { say("in") }; say("after") }
    func testNegative() { let o = XCTMeasureOptions(); o.iterationCount = -1; measure(options: o) { say("in") }; say("after") }
    func testMeasureInMeasure() { let o = XCTMeasureOptions(); o.iterationCount = 1; measure(options: o) { say("in"); self.measure(options: o) { say("inner") } } }
    func testOldTwice() { measureMetrics([.wallClockTime], automaticallyStartMeasuring: true) { }; say("once"); measure { }; say("twice") }
    func testOldNeverBegun() { var n = 0; measureMetrics([.wallClockTime], automaticallyStartMeasuring: false) { n += 1; say("\(n)") } }
    func testOldNone() { measureMetrics([], automaticallyStartMeasuring: true) { say("in") }; say("after") }
    func testNoMetrics() { let o = XCTMeasureOptions(); o.iterationCount = 1; measure(metrics: [], options: o) { say("in") }; say("after") }
    func testSameMetricTwice() { let o = XCTMeasureOptions(); o.iterationCount = 1; measure(metrics: [XCTClockMetric(), XCTClockMetric()], options: o) { say("in") }; say("after") }
    func testFails() { continueAfterFailure = false; let o = XCTMeasureOptions(); o.iterationCount = 2; measure(options: o) { say("in"); XCTFail("x"); say("more") }; say("after") }
    func testStopOutside() { stopMeasuring(); say("after") }
    func testUnbegunCounts() { let o = XCTMeasureOptions(); o.invocationOptions = [.manuallyStart]; o.iterationCount = 3; var n = 0; measure(options: o) { n += 1; say("\(n)") } }
}
class HRaise: XCTestCase {
    func testRaise() { NSException(name: .genericException, reason: "own", userInfo: ["a": 1]).raise(); say("on") }
    func testNoReason() { NSException(name: NSExceptionName("Mine"), reason: nil, userInfo: nil).raise(); say("on") }
    func testArray() { _ = NSArray(array: [1, 2]).object(at: 5); say("on") }
    func testKey() { _ = NSObject().value(forKey: "nothing"); say("on") }
    func testInSetUp() {}
    override func setUp() { if name.contains("InSetUp") { NSException(name: .genericException, reason: "up", userInfo: nil).raise() } }
    override func tearDown() { say("tearDown") }
    func testAsync() async { NSException(name: .genericException, reason: "async", userInfo: nil).raise(); say("on") }
    func testMutating() { let a: NSArray = [1]; (a as! NSMutableArray).add(1) }
    func testInvalidArgument() { let d = NSMutableDictionary(); d.setValue(nil, forKey: "a"); d.perform(Selector("nothing")) ; say("on") }
}
