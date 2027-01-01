import XCTest

final class SomeUITests: XCTestCase {
    func testOne() {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.staticTexts.firstMatch.waitForExistence(timeout: 5))
    }
}
