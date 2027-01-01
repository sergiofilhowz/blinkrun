import XCTest
struct Bad: Error {}
enum Worse: LocalizedError { case a(Int); var errorDescription: String? { "words of it" } }
final class Said: Error, CustomStringConvertible { var description: String { "said" } }
final class PhasesE: XCTestCase {
    func p(_ s: String) { print("SAID", method, s) }
    var method: String { String(name.split(separator: " ")[1].dropLast()) }
    override func setUpWithError() throws { if name.contains("testS1") { throw Bad() }; if name.contains("testS2") { throw Worse.a(1) } }
    override func tearDownWithError() throws { if name.contains("testT1") { throw Bad() } }
    func testA() throws { throw Bad() }
    func testB() throws { throw Worse.a(1) }
    func testC() throws { throw Said() }
    func testD() throws { throw NSError(domain: "d", code: 3, userInfo: [NSLocalizedDescriptionKey: "why"]) }
    func testE() throws { throw CocoaError(.fileNoSuchFile) }
    func testF() async throws { throw Bad() }
    func testG() async throws { throw Worse.a(1) }
    func testS1() {}
    func testS2() {}
    func testT1() {}
    func testU() { addTeardownBlock { throw Bad() } }
    func testV() { addTeardownBlock { () async throws in throw Worse.a(2) } }
    func testW() { XCTAssertEqual(try { throw Bad() }() as Int, 1) }
    func testX() { XCTAssertNoThrow(try { throw Worse.a(1) }()) }
    func testY() { _ = expectation(description: "left"); p("end") }
    func testZ() throws { let e = expectation(description: "left"); p("end"); throw Bad() }
    func testZ1() { record(XCTIssue(type: .system, compactDescription: "mine")) }
}
