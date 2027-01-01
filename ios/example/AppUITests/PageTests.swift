import XCTest

/// What a test finds in a page, and does there.
final class PageTests: XCTestCase {
    private let app = XCUIApplication()
    private var page: XCUIElement { app.webViews.firstMatch }

    override func setUp() {
        continueAfterFailure = false
        app.launchArguments = ["-screen", "page"]
        app.launch()
        XCTAssertTrue(page.staticTexts["Who are you?"].waitForExistence(timeout: 10))
    }

    func testAFormIsFilledIn() {
        let name = page.textFields["Name"]
        XCTAssertEqual(name.placeholderValue, "Anybody")
        name.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 5))
        name.typeText("Ana")
        XCTAssertEqual(name.value as? String, "Ana")
        XCTAssertTrue(page.secureTextFields["Secret"].exists)
        let agree = page.switches["I agree"]
        XCTAssertEqual(agree.value as? String, "0")
        agree.tap()
        XCTAssertEqual(agree.value as? String, "1")
        page.buttons["Send"].tap()
        XCTAssertTrue(page.staticTexts["Ana true"].waitForExistence(timeout: 2))
    }

    func testALinkIsFollowed() {
        page.links["about it"].tap()
        XCTAssertTrue(page.staticTexts["Another page"].waitForExistence(timeout: 5))
        XCTAssertFalse(page.links["about it"].exists)
    }

    func testWhatIsFarBelowIsScrolledTo() {
        let far = page.buttons["Far below"]
        XCTAssertTrue(far.exists)
        XCTAssertFalse(far.isHittable)
        far.tap()
        XCTAssertTrue(page.buttons["Found"].waitForExistence(timeout: 2))
    }
}
