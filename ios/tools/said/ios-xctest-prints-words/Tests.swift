import XCTest
func say(_ s: String) { print("§ \(s)") }
class JMeasure: XCTestCase {
    private func o(_ i: XCTMeasureOptions.InvocationOptions, _ n: Int = 1) -> XCTMeasureOptions { let o = XCTMeasureOptions(); o.invocationOptions = i; o.iterationCount = n; return o }
    func testStartInAutoNew() { measure(options: o([])) { say("in"); startMeasuring() } }
    func testStopInAutoNew() { measure(options: o([])) { say("in"); stopMeasuring() } }
    func testStartTwice() { measure(options: o([.manuallyStart])) { startMeasuring(); usleep(20000); startMeasuring(); usleep(1000) } }
    func testStopTwice() { measure(options: o([.manuallyStop])) { usleep(1000); stopMeasuring(); usleep(20000); stopMeasuring() } }
    func testStartStopStart() { measure(options: o([.manuallyStart, .manuallyStop])) { startMeasuring(); usleep(1000); stopMeasuring(); startMeasuring(); usleep(20000); stopMeasuring() } }
    func testOldStopTwice() { measure { usleep(1000); stopMeasuring(); usleep(3000); stopMeasuring() } }
    func testOldStopStart() { measure { usleep(1000); stopMeasuring(); usleep(3000); startMeasuring() } }
    func testOldManualStopFirst() { measureMetrics([.wallClockTime], automaticallyStartMeasuring: false) { stopMeasuring(); startMeasuring() } }
    func testOldStartTwice() { measureMetrics([.wallClockTime], automaticallyStartMeasuring: false) { startMeasuring(); startMeasuring() } }
    func testOldUnknownMetric() { measureMetrics([XCTPerformanceMetric("own")], automaticallyStartMeasuring: true) { }; say("after") }
    func testOldInOld() { measure { say("in"); self.measure { say("inner") } } }
    func testNewThenOld() { measure(options: o([])) { }; say("once"); measure { }; say("twice") }
    func testZeroThenMore() { measure(options: o([], 0)) { }; say("once"); measure(options: o([])) { }; say("twice") }
    func testThrowsIn() throws { throw XCTSkip("x") }
    func testMissingInOneTurn() { var n = 0; measure(options: o([.manuallyStart], 3)) { n += 1; say("\(n)"); if n != 2 { startMeasuring() } } }
}
class JWords: XCTestCase {
    func testRuns() {
        say("\(testRun!) | \(testRun!.debugDescription)")
        let s = XCTestSuite(name: "Mine"); say("\(s.testRun!) | \(s) | \(s.debugDescription)")
        s.addTest(JWords(selector: #selector(testNothing))); say("\(s)"); s.run(); say("\(s.testRun!)"); let first = s.testRun!; s.run(); say("same \(first === s.testRun!) \(s.testRun!.executionCount)")
        say("\(XCTestCaseRun(test: self)) | \(XCTestSuiteRun(test: s)) | \(XCTestRun(test: self))")
    }
    @objc func testNothing() {}
    func testContext() { XCTContext.runActivity(named: "A") { a in say("\(a.name) \(a)") } ; say("\(self as XCTActivity) | \((self as XCTActivity).name)") }
    func testErrors() { let e = XCTestError(.failureWhileWaiting), n = e as NSError; say("\(e)"); say(String(reflecting: e)); say("\(n)"); say("\(e.code) \(e.userInfo) \(e.errorCode) \(e.hashValue == n.hash)"); let b = (n as Error); say("\(b) \(b is XCTestError)"); if let x = b as? XCTestError { say("\(x)") } }
    func testIssueWords() {
        let i = XCTIssue(type: .assertionFailure, compactDescription: "c", detailedDescription: "d", sourceCodeContext: XCTSourceCodeContext(location: XCTSourceCodeLocation(filePath: "/a/b.swift", lineNumber: 3)), associatedError: nil, attachments: [])
        say("\(i)"); say(String(reflecting: i).prefix(300).description); say("\(i.sourceCodeContext)"); say("\(i.sourceCodeContext.location!)")
        say("\(XCTSourceCodeSymbolInfo(imageName: "i", symbolName: "s", location: nil))"); say("\(XCTSourceCodeFrame(address: 16, symbolInfo: nil))")
        say("\(XCTSourceCodeContext().callStack.isEmpty) \(XCTSourceCodeContext(location: nil).callStack.isEmpty) \(XCTSourceCodeContext().location == nil)")
        let j = XCTIssue(type: .system, compactDescription: "c"); say("\(j.sourceCodeContext.callStack.isEmpty) \(j.sourceCodeContext.location.map { "\($0)" } ?? "nil")")
        let o = XCTExpectedFailure.Options(); say("\(o.isEnabled) \(o.isStrict) \(o.issueMatcher(j))")
    }
    func testAttachments() {
        let a = XCTAttachment(string: "x"); say("\(a.uniformTypeIdentifier) \(a.lifetime.rawValue) \(a.name ?? "nil")"); a.name = "n"
        for n in ["a.swift", "a.png", "a.JPG", "a.pdf", "a.mov", "a.html", "a.nothing", "a", "a.log", "a.csv", "a.xcresult", "a.plist", "a.json", "a.zip", "a.heic", "a.md"] { let u = FileManager.default.temporaryDirectory.appendingPathComponent(n); try? Data("x".utf8).write(to: u); let f = XCTAttachment(contentsOfFile: u); say("\(n): \(f.uniformTypeIdentifier) \(f.name ?? "nil")") }
        say(XCTAttachment(contentsOfFile: URL(fileURLWithPath: "/nowhere/x.txt")).uniformTypeIdentifier)
    }
    func testAllowance() { executionTimeAllowance = 10; say("\(executionTimeAllowance)"); executionTimeAllowance = 90; say("\(executionTimeAllowance)"); executionTimeAllowance = 0; say("\(executionTimeAllowance)") }
    func testSkipWords() throws { do { try XCTSkipIf(true, "a") } catch { say("\(error) | \(error.localizedDescription) | \(String(reflecting: error).prefix(80))") }; do { try XCTSkipUnless(false) } catch { say("\(error) | \((error as! XCTSkip).message ?? "nil")") } }
    func testMemory() { class A {}; weak var w: A?; do { let a = A(); w = a }; XCTAssertNil(w) }
}
