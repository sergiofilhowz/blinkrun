import XCTest
final class PhasesB: XCTestCase {
    func p(_ s: String) { print("SAID", method, s) }
    var method: String { String(name.split(separator: " ")[1].dropLast()) }
    override func setUp() { continueAfterFailure = false }
    func there(_ n: Int = 1) { let s = DispatchSemaphore(value: 0); DispatchQueue.global().async { for _ in 0..<n { XCTFail("there") }; s.signal() }; s.wait() }
    func testA() { there(); p("goes on"); let e = expectation(description: "a"); e.fulfill(); p("made"); wait(for: [e], timeout: 1); p("waited") }
    func testB() { there(); p("goes on"); let e = expectation(description: "a"); DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { e.fulfill() }; wait(for: [e], timeout: 1); p("waited") }
    func testC() { there(); let e = XCTestExpectation(); e.fulfill(); _ = XCTWaiter.wait(for: [e], timeout: 1); p("waited") }
    func testD() { there(); let e = XCTestExpectation(); e.fulfill(); _ = XCTWaiter().wait(for: [e], timeout: 1); p("waited") }
    func testE() { there(); RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.05)); p("ran"); XCTAssertEqual(1, 1); p("good"); _ = expectation(description: "x"); p("made") }
    func testF() { let e = expectation(description: "a"); DispatchQueue.global().asyncAfter(deadline: .now() + 0.05) { XCTFail("there"); DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { self.p("later"); e.fulfill() } }; wait(for: [e], timeout: 1); p("waited") }
    func testG() { addTeardownBlock { self.p("block"); let e = self.expectation(description: "a"); self.p("made"); e.fulfill(); self.wait(for: [e], timeout: 1); self.p("waited") }; XCTFail("x") }
    func testH() { addTeardownBlock { self.p("block"); let e = XCTestExpectation(); _ = XCTWaiter().wait(for: [e], timeout: 0.05); self.p("waited") }; XCTFail("x") }
    func testI() { there(2); p("end") }
    func testJ() throws { there(); p("goes on"); throw CocoaError(.fileNoSuchFile) }
    func testK() throws { there(); p("goes on"); throw XCTSkip("s") }
    func testL() { there(); measure { p("in") }; p("measured") }
    func testM() { there(); p(String(testRun!.failureCount)); addTeardownBlock { self.p(String(self.testRun!.failureCount)) } }
    func testN() { continueAfterFailure = true; there(); p(String(testRun!.failureCount)); addTeardownBlock { self.p(String(self.testRun!.failureCount)) }; XCTAssertTrue(true); p(String(testRun!.failureCount)) }
    func testO() { XCTExpectFailure("k") { there(); p("in") }; p("out") }
    func testP() { XCTExpectFailure("k"); there(); p("goes on"); XCTFail("here"); p("still") }
    func testQ() { _ = expectation(description: "left"); p("end") }
    func testR() { do { _ = try XCTUnwrap(nil as Int?) } catch { p("caught") } }
    func testS() { XCTAssertNoThrow(try { throw CocoaError(.fileNoSuchFile) }()); p("on") }
    func testT() { continueAfterFailure = true; let e = expectation(description: "a"); DispatchQueue.main.async { self.continueAfterFailure = false; XCTFail("in the loop"); self.p("after"); e.fulfill() }; wait(for: [e], timeout: 1); p("waited") }
    func testU() { Timer.scheduledTimer(withTimeInterval: 0.01, repeats: false) { _ in XCTFail("in a timer"); self.p("after") }; RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.1)); p("ran") }
    func testV() { DispatchQueue.main.async { XCTFail("in the queue"); self.p("after") }; RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.1)); p("ran") }
}
final class PhasesC: XCTestCase {
    func p(_ s: String) { print("SAID", method, s) }
    var method: String { String(name.split(separator: " ")[1].dropLast()) }
    struct Bad: Error {}
    override func setUp(completion: @escaping ((any Error)?) -> Void) { p("setUp(completion)"); completion(name.contains("test1") ? Bad() : nil) }
    override func setUpWithError() throws { p("setUpWithError"); if name.contains("test2") { throw Bad() }; if name.contains("testSkip2") { throw XCTSkip("x") } }
    override func setUp() { p("setUp") }
    override func tearDown() { p("tearDown"); if name.contains("test3") { XCTFail("t") }; p("after") }
    override func tearDownWithError() throws { p("tearDownWithError"); if name.contains("test4") { throw Bad() }; if name.contains("testSkip4") { throw XCTSkip("x") } }
    override func tearDown(completion: @escaping ((any Error)?) -> Void) { p("tearDown(completion)"); completion(name.contains("test5") ? Bad() : nil) }
    func test1() { p("runs") }
    func test2() { p("runs") }
    func test3() { p("runs") }
    func test4() { addTeardownBlock { self.p("block"); throw Bad() }; p("runs") }
    func test5() { p("runs") }
    func test6() { continueAfterFailure = false; addTeardownBlock { self.p("block"); throw Bad() }; p("runs") }
    func testSkip2() { p("runs") }
    func testSkip4() { p("runs") }
}
final class PhasesD: XCTestCase {
    func p(_ s: String) { print("SAID", method, s) }
    var method: String { String(name.split(separator: " ")[1].dropLast()) }
    override func setUp() async throws { continueAfterFailure = false; p("setUp async"); if name.contains("test1") { XCTFail("s") }; p("after") }
    override func tearDown() async throws { p("tearDown async"); if name.contains("test2") { XCTFail("t") }; p("after") }
    func test1() { p("runs") }
    func test2() { p("runs") }
    func test3() { addTeardownBlock { self.p("block"); XCTFail("b"); self.p("after") }; p("runs") }
}
