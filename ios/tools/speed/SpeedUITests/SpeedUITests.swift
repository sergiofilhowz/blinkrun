import XCTest

/// What tests of an interface do all day, each in an app of its own.
final class SpeedUITests: XCTestCase {
    private func opened(_ screen: String) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchEnvironment["SCREEN"] = screen
        app.launch()
        return app
    }

    override func setUp() { continueAfterFailure = false }

    func testRowsAreScrolled() {
        let app = opened("rows")
        XCTAssertTrue(app.staticTexts["Row 0"].waitForExistence(timeout: 5))
        for _ in 0..<3 { app.swipeUp() }
        XCTAssertFalse(app.staticTexts["Row 0"].isHittable)
        for _ in 0..<5 { app.swipeDown() }
        XCTAssertTrue(app.staticTexts["Row 0"].isHittable)
    }

    func testButtonsArePressed() {
        let app = opened("buttons")
        let count = app.staticTexts["count"]
        for n in 1...10 {
            app.buttons["More"].tap()
            XCTAssertEqual(count.label, "\(n)")
        }
        app.buttons["Less"].tap()
        XCTAssertEqual(count.label, "9")
    }

    func testWordsAreTyped() {
        let app = opened("buttons"), field = app.textFields["Name"]
        field.tap()
        field.typeText("Somebody")
        XCTAssertEqual(field.value as? String, "Somebody")
    }

    func testPagesComeAndGo() {
        let app = opened("buttons")
        for _ in 0..<3 {
            app.buttons["Next page"].tap()
            XCTAssertTrue(app.staticTexts["Another page"].waitForExistence(timeout: 5))
            app.navigationBars.buttons.firstMatch.tap()
            XCTAssertTrue(app.buttons["More"].waitForExistence(timeout: 5))
        }
    }
}

final class SpeedLaterUITests: XCTestCase {
    /// What an app shows late is there when it is there.
    func testWhatComesLate() {
        let app = XCUIApplication()
        app.launchEnvironment["SCREEN"] = "buttons"
        app.launch()
        app.buttons["Later"].tap()
        XCTAssertTrue(app.staticTexts["Here it is"].waitForExistence(timeout: 5))
    }
}
