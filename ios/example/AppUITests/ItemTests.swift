import XCTest

/// What an app calls the items of its bars, the actions of its menus and those of its alerts is what a test finds them by.
final class ItemTests: XCTestCase {
    private let app = XCUIApplication()
    override func setUp() {
        continueAfterFailure = false
        app.launchArguments = ["-screen", "items"]
        app.launch()
    }
    func testAMenuHasItsNames() {
        let heard = app.staticTexts["heard"]
        app.buttons["more"].tap()
        XCTAssertTrue(app.buttons["menu.copy"].waitForExistence(timeout: 2))
        // What the menu is over is still found, and a look at the whole leaves it out.
        XCTAssertTrue(heard.exists)
        XCTAssertFalse(heard.isHittable)
        func has(_ s: any XCUIElementSnapshot) -> Bool { s.identifier == "heard" || s.children.contains(where: has) }
        XCTAssertEqual(try? has(app.snapshot()), false)
        app.buttons["menu.delete"].tap()
        XCTAssertEqual(heard.label, "Delete")
        XCTAssertEqual(try? has(app.snapshot()), true)
    }
    func testAnAlertHasItsNames() {
        app.navigationBars.buttons["Keep"].tap()
        app.alerts["Sure?"].buttons["sure.yes"].tap()
        XCTAssertEqual(app.staticTexts["heard"].label, "yes")
    }
}
