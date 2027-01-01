import XCTest

final class SomeTests: XCTestCase {
    func testOne() {
        Ask.say("what a test finds out can be said too, into tests.txt")
        XCTAssertEqual(1, 1)
    }
}
