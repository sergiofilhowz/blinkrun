import XCTest

/// What offers words to choose, what asks, and where a title stands: numbers of an iPhone 17 with iOS 27.3.
final class PlayedTests: XCTestCase {
    private let app = XCUIApplication()
    override func setUp() { continueAfterFailure = false }
    override func tearDown() { XCUIDevice.shared.orientation = .portrait }

    private func open(_ name: String, lying: Bool = false) {
        XCUIDevice.shared.orientation = lying ? .landscapeLeft : .portrait
        app.launchArguments = ["-screen", "played", "-played", name]
        app.launch()
    }
    private func check(_ e: XCUIElement, _ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, near: CGFloat = 0.34, line: UInt = #line) {
        XCTAssertTrue(e.waitForExistence(timeout: 5), line: line)
        let a = e.frame
        for (one, other) in [(a.minX, x), (a.minY, y), (a.width, w), (a.height, h)] { XCTAssertEqual(one, other, accuracy: near, "\(e) \(a)", line: line) }
    }

    /// What is offered covers the screen while somebody searches, goes with what is typed, and what is chosen stands in the field.
    func testWordsThatAreOffered() {
        open("offers")
        check(app.searchFields["Search"], 28, 808, 346, 28)
        app.searchFields["Search"].tap()
        for (i, s) in ["Apple", "Apricot", "Banana", "Cherry"].enumerated() { check(app.buttons[s], 0, 62 + CGFloat(i) * 52, 402, 52) }
        check(app.searchFields["Search"], 8, 500, 326, 28)
        app.searchFields["Search"].typeText("a")
        XCTAssertTrue(app.buttons["Banana"].waitForNonExistence(timeout: 2))
        check(app.buttons["Apricot"], 0, 114, 402, 52)
        app.buttons["Apricot"].tap()
        XCTAssertTrue(app.buttons["Apricot"].waitForNonExistence(timeout: 2))
        XCTAssertEqual(app.searchFields["Search"].value as? String, "Apricot")
    }
    func testWordsInParts() {
        open("parts")
        check(app.searchFields["Search"], 16, 168, 370, 44)
        app.searchFields["Search"].tap()
        check(app.searchFields["Search"], 16, 62, 315, 44)
        check(app.staticTexts["Fruit"], 0, 138, 402, 40.333)
        check(app.buttons["Apple"], 0, 178.333, 402, 52)
        check(app.staticTexts["Other"], 0, 408.333, 402, 40.333)
        check(app.buttons["A button"], 0, 448.667, 402, 52)
    }
    /// The title of an editor and of a browser stands at the side.
    func testWhereATitleStands() {
        for (name, x) in [("editor", 72.0), ("browser", 72), ("usual", 170.667)] {
            open(name)
            check(app.navigationBars["Second"].staticTexts["Second"], x, 73.667, 60.333, 20.667)
            check(app.buttons["BackButton"], 16, 62, 44, 44)
        }
    }
    func testAQuestion() {
        open("asks")
        check(app.sheets["What now?"], 81, 346, 240, 208.333)
        check(app.buttons["Copy"], 97, 434.333, 208, 48)
        check(app.buttons["Delete"], 97, 490.333, 208, 48)
        app.buttons["Delete"].tap()
        XCTAssertTrue(app.staticTexts["Deleted"].waitForExistence(timeout: 2))
        XCTAssertFalse(app.sheets["What now?"].exists)
    }
    func testAQuestionWhenThePhoneLies() {
        open("asks", lying: true)
        check(app.sheets["What now?"], 317, 86, 240, 208.333)
        check(app.staticTexts["Choose one of these."], 347, 136, 180, 18)
        check(app.buttons["Delete"], 333, 230.333, 208, 48)
    }
    func testAPopover() {
        open("over")
        check(app.staticTexts["In a popover"], 153.333, 163.5, 94, 20.333, near: 0.67)
        open("over", lying: true)
        check(app.staticTexts["In a popover"], 389.333, 101.5, 94, 20.333, near: 0.67)
        app.otherElements["PopoverDismissRegion"].tap()
        XCTAssertTrue(app.staticTexts["In a popover"].waitForNonExistence(timeout: 3))
    }
}
