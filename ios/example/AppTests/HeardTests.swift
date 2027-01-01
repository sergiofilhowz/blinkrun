import XCTest

/// What goes wrong off the main thread, and what is waited for there
final class HeardTests: XCTestCase {
    private func elsewhere(_ f: @escaping @Sendable () -> Void) { let s = DispatchSemaphore(value: 0); DispatchQueue.global().async { f(); s.signal() }; s.wait() }
    func testAFailureOnAnotherThreadIsHeard() {
        let options = XCTExpectedFailure.Options()
        options.issueMatcher = { $0.compactDescription.contains("is not equal to") && !Thread.isMainThread }
        XCTExpectFailure("it is another thread's", options: options)
        elsewhere { XCTAssertEqual(1, 2) }
    }
    func testAFailureOfATaskIsHeard() async {
        XCTExpectFailure("it is a task's")
        await Task.detached { XCTFail("there") }.value
    }
    func testAWaitThatFailsIsHeard() async {
        XCTExpectFailure("nobody fulfils it") { $0.compactDescription.contains("Exceeded timeout of 0.01 seconds, with unfulfilled expectations: \"never\"") }
        await fulfillment(of: [XCTestExpectation(description: "never")], timeout: 0.01)
    }
    func testErrorsHaveCodes() {
        let e: any Error = XCTestError(.timeoutWhileWaiting, userInfo: ["a": 1])
        switch e { case XCTestError.timeoutWhileWaiting: break; default: XCTFail("\(e)") }
        XCTAssertEqual((e as NSError).userInfo["a"] as? Int, 1)
        XCTAssertEqual((e as NSError).domain, XCTestErrorDomain)
    }
    /// As Apple's print them (measured)
    func testHowItIsPrinted() {
        XCTAssertEqual("\(XCTIssue(type: .system, compactDescription: "x"))", "System Error: x")
        XCTAssertEqual("\(XCTSourceCodeLocation(filePath: "/a b.swift", lineNumber: 2))", "XCTSourceCodeLocation file:///a%20b.swift:2")
        XCTAssertEqual("\(XCTWaiter.Result.timedOut) \(XCUIElement.ElementType.button)", "XCTWaiterResult(rawValue: 2) XCUIElementType(rawValue: 9)")
        XCTAssertEqual("\([XCTWaiter.Result.timedOut])", "[__C.XCTWaiterResult]")
        XCTAssertEqual(String(reflecting: XCTIssue.IssueType.system), "__C.XCTIssueType(rawValue: 4)")
    }
}
