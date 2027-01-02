import XCTest

/// Where the bars are that say how far something has scrolled, as measured on an iPhone 17 with iOS 27.3: out of the round corners of the
/// screen, and of a sheet, on the edges that they run along.
final class BarredTests: XCTestCase {
    private let app = XCUIApplication()
    override func setUp() { continueAfterFailure = false }
    override func tearDown() { XCUIDevice.shared.orientation = .portrait }

    private func said(_ way: String, _ i: Int = 0) -> XCUIElement { app.otherElements.matching(NSPredicate(format: "label BEGINSWITH %@", way + " scroll bar")).element(boundBy: i) }
    private func bar(_ name: String, _ way: String = "Vertical") -> CGRect {
        app.launchArguments = ["-screen", "barred", "-barred", name]
        app.launch()
        let bar = said(way)
        XCTAssertTrue(bar.waitForExistence(timeout: 5), name)
        return bar.frame
    }
    private func check(_ a: CGRect, _ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, line: UInt = #line) {
        for (one, other) in [(a.minX, x), (a.minY, y), (a.width, w), (a.height, h)] { XCTAssertEqual(one, other, accuracy: 0.34, "\(a)", line: line) }
    }
    func testUpright() {
        check(bar("rows"), 369, 62, 30, 750)
        check(bar("nav"), 369, 116, 30, 696)
        // In the middle no corner is in its way, but the camera is.
        check(bar("middle"), 198, 50.667, 26, 823.333)
    }
    /// A large title counts where the bar has a ground that always shows.
    func testUnderABarThatShows() { check(bar("solid"), 369, 168, 30, 644) }
    /// Whoever turns pages over has a bar at the side, which says how many there are.
    func testPages() {
        check(bar("pages"), 369, 62, 30, 578)
        XCTAssertEqual(said("Vertical", 0).label, "Vertical scroll bar, 4 pages")
        XCTAssertEqual(said("Vertical", 2).label, "Vertical scroll bar, 2 pages")
        XCTAssertEqual(said("Vertical", 2).value as? String, "0%")
        check(said("Vertical", 2).frame, 369, 640, 30, 172)
    }
    func testAnEditorHasNoneUnderIt() {
        _ = bar("editor")
        XCTAssertFalse(said("Horizontal").exists)
    }
    func testAcross() {
        check(bar("across", "Horizontal"), 0, 89, 402, 30)
        check(bar("around", "Horizontal"), 62, 841, 278, 30)
    }
    func testOnItsSide() {
        XCUIDevice.shared.orientation = .landscapeLeft
        check(bar("rows"), 841, 62, 30, 278)
        // A list whose rows haven't been scrolled yet keeps its bar out of the way of the camera.
        check(bar("list"), 779, 62, 30, 278)
        app.swipeUp()
        check(said("Vertical").frame, 841, 62, 30, 278)
    }

    /// The corners of a phone on its side are beside its keys, and read before them.
    func testKeysOnItsSide() {
        XCUIDevice.shared.orientation = .landscapeLeft
        app.launchArguments = ["-screen", "barred", "-barred", "letters"]
        app.launch()
        XCTAssertTrue(app.keys["space"].waitForExistence(timeout: 5))
        check(app.keyboards.firstMatch.frame, 75, 222, 724, 177)
        XCTAssertFalse(app.keyboards.buttons["Dictate"].exists)
        let order = app.descendants(matching: .any).matching(NSPredicate(format: "label IN %@", ["Dictate", "space"])).allElementsBoundByIndex.map(\.label)
        XCTAssertEqual(order.first, "Dictate")
        XCTAssertEqual(order.last, "space")
    }
    func testNumbersOnItsSide() {
        XCUIDevice.shared.orientation = .landscapeLeft
        app.launchArguments = ["-screen", "barred", "-barred", "numbers"]
        app.launch()
        XCTAssertTrue(app.keys["5"].waitForExistence(timeout: 5))
        check(app.keys["5"].frame, 368.333, 279, 143.333, 40)
        check(app.keys["Delete"].frame, 511.667, 359, 143.333, 40)
    }
    /// A menu never leaves the screen, wherever the place is that it is for.
    func testAMenuStaysOnTheScreen() {
        XCUIDevice.shared.orientation = .landscapeLeft
        app.launchArguments = ["-screen", "barred", "-barred", "menu"]
        app.launch()
        let copy = app.menuItems["Copy"]
        XCTAssertTrue(copy.waitForExistence(timeout: 5))
        check(copy.frame, 87.333, 338, 68, 44)
        // It hides nothing and needs no window of its own. Its words are in a view each, and so is the line between two of them.
        XCTAssertEqual(app.windows.count, 1)
        XCTAssertEqual(app.windows.firstMatch.children(matching: .other).count, 3)
        XCTAssertEqual(copy.descendants(matching: .any).allElementsBoundByIndex.map(\.elementType), [.other, .staticText])
        XCTAssertEqual(app.collectionViews.firstMatch.children(matching: .any).allElementsBoundByIndex.map(\.elementType), [.menuItem, .other, .menuItem, .other, .menuItem])
    }
    /// Pages end where their view does, and are turned by as much as that is wide.
    func testPagesOnItsSide() {
        XCUIDevice.shared.orientation = .landscapeLeft
        check(bar("pages"), 779, 0, 30, 182)
        XCTAssertTrue(app.staticTexts["Page 0"].exists)
        let pages = app.collectionViews.firstMatch
        check(pages.frame, 62, 0, 750, 182)
        pages.swipeLeft()
        let second = app.staticTexts["Page 1"]
        XCTAssertTrue(second.waitForExistence(timeout: 2))
        XCTAssertEqual(second.frame.midX, 437, accuracy: 1)
    }
    /// A month is never wider than on a phone that stands.
    func testAMonthOnItsSide() {
        XCUIDevice.shared.orientation = .landscapeLeft
        app.launchArguments = ["-screen", "barred", "-barred", "month"]
        app.launch()
        let ahead = app.buttons["Next Month"]
        XCTAssertTrue(ahead.waitForExistence(timeout: 5))
        XCTAssertEqual(app.datePickers.firstMatch.frame.width, 742, accuracy: 20)
        check(app.datePickers.collectionViews.firstMatch.frame, 245.667, app.datePickers.collectionViews.firstMatch.frame.minY, 391, 281.333)
        XCTAssertEqual(ahead.frame.minX, 599.333, accuracy: 0.34)
        XCTAssertEqual(app.buttons["Previous Month"].frame.minX, 556, accuracy: 0.34)
    }
    func testTheTabToSearchInBeginsTheSearch() {
        app.launchArguments = ["-screen", "barred", "-barred", "linked"]
        app.launch()
        app.tabBars.buttons["Two"].tap()
        XCTAssertTrue(app.staticTexts["Second"].waitForExistence(timeout: 2))
        app.tabBars.buttons["Search"].tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 2))
        app.buttons["Close"].tap()
        XCTAssertTrue(app.staticTexts["Second"].waitForExistence(timeout: 2))
        XCTAssertTrue(app.tabBars.buttons["Two"].isSelected)
        XCTAssertFalse(app.keyboards.firstMatch.exists)
        // Chosen once more it begins again.
        app.tabBars.buttons["Search"].tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 2))
    }
}
