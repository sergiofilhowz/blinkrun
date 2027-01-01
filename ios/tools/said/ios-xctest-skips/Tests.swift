import Foundation
import XCTest

private func say(_ s: String) { print("§ \(s)") }
private struct Plain: Error {}
private func skips(_ why: String? = "no reason at all") throws -> Int { throw XCTSkip(why) }
private func skipsBool() throws -> Bool { throw XCTSkip("a truth") }
private func skipsIf() throws -> Int { try XCTSkipIf(true, "by XCTSkipIf"); return 1 }
private func later() async throws -> Int { await Task.yield(); throw XCTSkip("later") }
private func equal(_ why: String? = "no reason at all") { XCTAssertEqual(try skips(why), 1) }
private func helper() { XCTAssertEqual(try skips(), 1, "in a helper") }

final class Watcher: NSObject, XCTestObservation {
    func testCase(_ c: XCTestCase, didRecord i: XCTIssue) { say("issue of \(c.name): type \(i.type.rawValue) | \(i.compactDescription) | \(i.detailedDescription ?? "-") | error \(i.associatedError.map { "\(($0 as NSError).domain) \(($0 as NSError).code)" } ?? "-")") }
    func testCaseDidFinish(_ c: XCTestCase) { let r = c.testRun!; say("over \(c.name): succeeded \(r.hasSucceeded) skipped \(r.hasBeenSkipped) failures \(r.failureCount) unexpected \(r.unexpectedExceptionCount)") }
}
private let watcher: Watcher = { let w = Watcher(); XCTestObservationCenter.shared.addTestObserver(w); return w }()

class Base: XCTestCase {
    override class func setUp() { _ = watcher }
    override func tearDown() { say("tearDown of \(name)") }
}
final class ASkips: Base {
    func testEqual() { XCTAssertEqual(try skips(), 1); say("goes on") }
    func testEqualRight() { XCTAssertEqual(1, try skips(), "with words"); say("goes on") }
    func testNotEqual() { XCTAssertNotEqual(try skips(), 1); say("goes on") }
    func testAccuracy() { XCTAssertEqual(Double(try skips()), 1, accuracy: 0.1); say("goes on") }
    func testGreater() { XCTAssertGreaterThan(try skips(), 1); say("goes on") }
    func testLess() { XCTAssertLessThanOrEqual(try skips(), 1); say("goes on") }
    func testTrue() { XCTAssertTrue(try skipsBool()); say("goes on") }
    func testFalse() { XCTAssertFalse(try skipsBool()); say("goes on") }
    func testAssert() { XCTAssert(try skipsBool()); say("goes on") }
    func testNil() { XCTAssertNil(try skips()); say("goes on") }
    func testNotNil() { XCTAssertNotNil(try skips()); say("goes on") }
    func testIdentical() { XCTAssertIdentical(try { throw XCTSkip("object") }() as AnyObject?, nil); say("goes on") }
    func testNoThrow() { XCTAssertNoThrow(try skips()); say("goes on") }
    func testThrows() { XCTAssertThrowsError(try skips()) { say("handler \(type(of: $0)) \(($0 as? XCTSkip)?.message ?? "-")") }; say("goes on") }
    func testUnwrap() throws { _ = try XCTUnwrap(try skips() as Int?); say("goes on") }
    func testUnwrapCaught() { do { _ = try XCTUnwrap(try skips() as Int?, "words") } catch { say("caught \(type(of: error)) \((error as NSError).domain) \((error as NSError).code)") }; say("goes on") }
    func testNoReason() { XCTAssertEqual(try skips(nil), 1); say("goes on") }
    func testBySkipIf() { XCTAssertEqual(try skipsIf(), 1); say("goes on") }
    func testHelper() { helper(); say("goes on") }
    func testTwice() { XCTAssertEqual(try skips("first"), 1); XCTAssertEqual(try skips("second"), 1); say("goes on") }
    func testAndAFailure() { XCTAssertEqual(try skips(), 1); XCTAssertEqual(1, 2); say("goes on") }
    func testFailureBefore() { XCTAssertEqual(1, 2); XCTAssertEqual(try skips(), 1); say("goes on") }
    func testAndThrown() throws { XCTAssertEqual(try skips("first"), 1); throw XCTSkip("thrown too") }
    func testStops() { continueAfterFailure = false; XCTAssertEqual(try skips(), 1); say("goes on") }
    func testStopsThrowing() throws { continueAfterFailure = false; XCTAssertEqual(try skips(), 1); say("goes on") }
    func testLater() async throws { XCTAssertEqual(try skips(), 1); await Task.yield(); say("goes on") }
    func testLaterValue() async throws { let v = try await later(); XCTAssertEqual(v, 1); say("goes on") }
    func testStopsLater() async throws { continueAfterFailure = false; XCTAssertEqual(try skips(), 1); say("goes on") }
    func testOnAThread() { let e = expectation(description: "x"); DispatchQueue.global().async { equal(); e.fulfill() }; wait(for: [e], timeout: 5); say("goes on") }
    func testExpected() { XCTExpectFailure("known"); XCTAssertEqual(try skips(), 1); say("goes on") }
    func testExpectedAround() { XCTExpectFailure("known") { equal() }; say("goes on") }
    func testPlainError() { XCTAssertEqual(try { throw Plain() }() as Int, 1); say("goes on") }
    func testInABlock() { addTeardownBlock { XCTAssertEqual(try skips("in a block"), 1); say("the block goes on") }; say("body") }
    func testInAnActivity() { XCTContext.runActivity(named: "activity") { _ in equal() }; say("goes on") }
    func testSkipWhole() throws { let s = XCTSkip("whole"); say("\(s) | \(s.localizedDescription) | \((s as NSError).userInfo.keys.sorted())") }
}
final class BSetUp: Base {
    override func setUp() { if name.contains("Plain") { XCTAssertEqual(try skips("in setUp"), 1); say("setUp goes on") } }
    override func setUpWithError() throws { if name.contains("WithError") { XCTAssertEqual(try skips("in setUpWithError"), 1); say("setUpWithError goes on") } }
    override func setUp() async throws { if name.contains("Later") { XCTAssertEqual(try skips("in setUp async"), 1); say("setUp async goes on") } }
    override func tearDownWithError() throws { if name.contains("Down") { XCTAssertEqual(try skips("in tearDownWithError"), 1); say("tearDownWithError goes on") } }
    func testPlain() { say("body") }
    func testWithError() { say("body") }
    func testLater() { say("body") }
    func testDown() { say("body") }
}
