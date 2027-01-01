import XCTest
class Base: XCTestCase {
    func p(_ s: String) { print("SAID", method, s) }
    var method: String { String(name.split(separator: " ")[1].dropLast()) }
    func there(_ n: Int = 1) { let s = DispatchSemaphore(value: 0); DispatchQueue.global().async { for _ in 0..<n { XCTFail("there") }; s.signal() }; s.wait() }
}
final class PhasesF: Base {
    override func setUp() { continueAfterFailure = false }
    func test01() async throws { XCTFail("one"); p("goes on"); try await Task.sleep(for: .milliseconds(300)); p("still") }
    func test02() async { await withCheckedContinuation { c in DispatchQueue.main.async { XCTFail("one"); self.p("goes on"); c.resume() } }; p("still") }
    @MainActor func test03() async { await withCheckedContinuation { c in DispatchQueue.main.async { XCTFail("one"); self.p("goes on"); c.resume() } }; p("still") }
    func test04() async { await MainActor.run { XCTFail("one"); p("goes on") }; p("still") }
    func test05() async throws { let n: Int? = nil; _ = try XCTUnwrap(n); p("goes on") }
    func test06() async throws { throw CocoaError(.fileNoSuchFile) }
    func test07() async { await fulfillment(of: [expectation(description: "x")], timeout: 0.05); p("goes on") }
    @MainActor func test08() async { await fulfillment(of: [expectation(description: "x")], timeout: 0.05); p("goes on") }
    @MainActor func test09() async throws { throw CocoaError(.fileNoSuchFile) }
    func test10() async { continueAfterFailure = true; XCTFail("one"); p("goes on") }
    func test11() async throws { XCTFail("one"); throw XCTSkip("x") }
    func test12() async { XCTExpectFailure("k"); XCTFail("one"); p("goes on") }
}
final class PhasesG: Base {
    override func setUp() { continueAfterFailure = false }
    override func tearDown() async throws { p("tearDown async") }
    func test01() { XCTFail("one"); p("goes on") }
    func test02() { addTeardownBlock { () async throws in self.p("block") }; XCTFail("one"); p("goes on") }
    func test03() { p("runs") }
}
final class PhasesH: Base {
    override func record(_ issue: XCTIssue) { p("record \(Thread.isMainThread) \(issue.compactDescription)"); super.record(issue) }
    func test01() { there(); p("goes on") }
    func test02() { XCTExpectFailure("k") { there(); p("in") }; p("out") }
    func test03() { XCTExpectFailure("k"); there(); p("goes on") }
    func test04() { let o = XCTExpectedFailure.Options(); o.isStrict = false; XCTExpectFailure("k", options: o) { there(); p("in") }; p("out") }
    func test05() async { XCTFail("x"); p("goes on") }
    func test06() { XCTExpectFailure("k") { XCTFail("here"); p("in") }; XCTFail("out"); p("out") }
    func test07() async { XCTExpectFailure("k"); await Task.detached { XCTFail("there") }.value; p("out") }
    func test08() { XCTExpectFailure(); XCTFail("x") }
    func test09() { XCTExpectFailure("") { XCTFail("x") } }
    func test10() { XCTExpectFailure("never"); p("end") }
    func test11() { XCTExpectFailure("never") { p("in") }; p("end") }
    func test12() { let o = XCTExpectedFailure.Options(); o.isEnabled = false; XCTExpectFailure("k", options: o) { XCTFail("x") }; p("end") }
    func test13() { let o = XCTExpectedFailure.Options(); o.issueMatcher = { $0.compactDescription.contains("b") }; XCTExpectFailure("k", options: o) { XCTFail("a"); XCTFail("b") }; p("end") }
    func test14() { XCTExpectFailure("outer") { XCTExpectFailure("inner") { XCTFail("a") }; XCTFail("b") }; p("end") }
    func test15() throws { XCTExpectFailure("k"); throw CocoaError(.fileNoSuchFile) }
    func test16() throws { try XCTExpectFailure("k") { XCTFail("x"); throw CocoaError(.fileNoSuchFile) } }
    func test17() { record(XCTIssue(type: .assertionFailure, compactDescription: "w", severity: .warning)); p("end") }
    func test18() { XCTExpectFailure("k"); record(XCTIssue(type: .assertionFailure, compactDescription: "w", severity: .warning)); p("end") }
    func test19() throws { throw XCTSkip() }
    func test20() throws { try XCTSkipIf(true); p("end") }
    func test21() throws { try XCTSkipUnless(false, "because"); p("end") }
    func test22() throws { addTeardownBlock { self.p("block") }; throw XCTSkip("x") }
}
final class PhasesI: Base {
    override class func setUp() { print("SAID class setUp"); XCTFail("in class setUp") }
    override class func tearDown() { print("SAID class tearDown"); XCTFail("in class tearDown") }
    func test01() { p("runs") }
}
