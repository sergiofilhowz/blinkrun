import XCTest
enum Bad: Error { case a }
final class PhasesJ: XCTestCase {
    override func record(_ i: XCTIssue) {
        print("SAID type \(i.type.rawValue) severity \(i.severity.rawValue) | \(i.compactDescription) | \(i.detailedDescription ?? "nil") | \(i.associatedError.map { "\($0)" } ?? "nil") | \(i.sourceCodeContext.location.map { "\($0.fileURL.lastPathComponent):\($0.lineNumber)" } ?? "nowhere") | \(i.attachments.count) | \(i.sourceCodeContext.callStack.isEmpty)")
        super.record(i); print("SAID after")
    }
    func bad() throws -> Int { throw Bad.a }
    func test01() { XCTAssertEqual(try bad(), 1) }
    func test02() { XCTAssertEqual(1, 2, "m") }
    func test03() { XCTAssertNoThrow(try bad()) }
    func test04() { XCTAssertThrowsError(1) }
    func test05() throws { _ = try XCTUnwrap(nil as Int?) }
    func test06() throws { _ = try XCTUnwrap(try bad() as Int?) }
    func test07() throws { _ = try bad() }
    func test08() { XCTFail() }
    func test09() { wait(for: [expectation(description: "x")], timeout: 0.01) }
    func test10() { _ = expectation(description: "x") }
    func test11() { XCTAssertTrue(try bad() == 1) }
    func test12() { XCTAssertNil(1); XCTAssertNotNil(nil as Int?); XCTAssertFalse(true) }
    func test13() { continueAfterFailure = false; XCTFail("x") }
    func test14() { let e = expectation(description: "x"); e.isInverted = true; e.fulfill(); wait(for: [e], timeout: 0.01) }
    func test15() { XCTExpectFailure("k"); }
    func test16() { recordFailure(withDescription: "old", inFile: "/a/b.swift", atLine: 3, expected: true); recordFailure(withDescription: "odd", inFile: "/a/b.swift", atLine: 3, expected: false) }
    func test17() { let e = expectation(description: "x"); e.fulfill(); e.fulfill() }
    func test18() { let e = expectation(description: "x"); e.fulfill(); wait(for: [e], timeout: 1); wait(for: [e], timeout: 1) }
    func test19() { let e = expectation(description: "x"); e.expectedFulfillmentCount = 0 }
    func test20() { XCTAssertEqual(1.0, 2.0, accuracy: 0.5); XCTAssertEqual(try bad(), 1, accuracy: 1) }
}
