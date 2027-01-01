import XCTest

private func say(_ s: String, _ f: String = #function) { print("SAID \(f): \(s)") }
final class StopsTests: XCTestCase {
    override func setUp() { continueAfterFailure = name.contains("Goes") }
    override func tearDown() { print("SAID tearDown of \(name)") }
    private func background(_ f: @escaping () -> Void) { let s = DispatchSemaphore(value: 0); DispatchQueue.global().async { f(); s.signal() }; s.wait() }

    func testHere() { addTeardownBlock { print("SAID block") }; XCTFail("one"); say("goes on") }
    func testInAHelper() { func help() { XCTFail("one"); say("goes on in the helper") }; help(); say("goes on") }
    func testInDefer() { defer { say("defer") }; XCTFail("one"); say("goes on") }
    func testThreadThenNothing() { background { XCTFail("there"); say("goes on there", "other") }; say("goes on") }
    func testThreadThenAssert() { background { XCTFail("there") }; XCTAssertTrue(true); say("after a good one"); XCTFail("here"); say("after a bad one") }
    func testThreadThenWait() { let e = expectation(description: "x"); DispatchQueue.global().async { XCTFail("there"); e.fulfill() }; wait(for: [e], timeout: 5); say("goes on") }
    func testThreadThenActivity() { background { XCTFail("there") }; XCTContext.runActivity(named: "act") { _ in say("in the activity") }; say("goes on") }
    func testThreadThenExpectation() { background { XCTFail("there") }; let e = expectation(description: "x"); e.fulfill(); say("made"); wait(for: [e], timeout: 1); say("goes on") }
    func testLater() async { XCTFail("one"); say("goes on") }
    func testLaterAfterAPause() async { await Task.yield(); XCTFail("one"); say("goes on"); await Task.yield(); say("goes on still"); XCTFail("two") }
    @MainActor func testLaterOnMain() async { XCTFail("one"); say("goes on"); await Task.yield(); say("goes on still") }
    func testLaterInATask() async { await Task.detached { XCTFail("there"); say("goes on there", "task") }.value; say("goes on"); XCTFail("here") }
    func testLaterWait() async { let e = expectation(description: "never"); await fulfillment(of: [e], timeout: 0.2); say("goes on") }
    func testWait() { let e = expectation(description: "never"); wait(for: [e], timeout: 0.2); say("goes on") }
    func testThrows() throws { defer { say("defer") }; XCTFail("one"); say("goes on"); throw CocoaError(.fileNoSuchFile) }
    func testUnwrap() throws { let n: Int? = nil; _ = try XCTUnwrap(n); say("goes on") }
    func testCaughtUnwrap() { let n: Int? = nil; do { _ = try XCTUnwrap(n); say("goes on") } catch { say("caught") }; say("after it") }
    func testExpected() { XCTExpectFailure("known") { XCTFail("one"); say("in the block") }; say("goes on") }
    func testGoesThrow() { XCTAssertEqual(try { throw CocoaError(.fileNoSuchFile) }() as Int, 1); say("goes on") }
}
final class StopsInSetUpTests: XCTestCase {
    override func setUp() { continueAfterFailure = false; XCTFail("in setUp"); print("SAID setUp goes on") }
    override func setUpWithError() throws { print("SAID setUpWithError") }
    override func tearDown() { print("SAID tearDown"); XCTFail("in tearDown"); print("SAID tearDown goes on") }
    func testNothing() { say("runs") }
}
