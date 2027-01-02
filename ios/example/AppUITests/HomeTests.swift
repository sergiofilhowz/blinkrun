import XCTest

/// The phone's home screen, which is there while the app isn't in front
final class HomeTests: XCTestCase {
    private let app = XCUIApplication(), board = XCUIApplication(bundleIdentifier: "com.apple.springboard")
    private var mine: XCUIElement { board.icons["App"].firstMatch }
    override func setUp() { continueAfterFailure = false }

    func testAnIconOpensTheApp() {
        app.launchArguments = ["-screen", "asking"]
        app.launch()
        XCTAssertEqual(board.icons.count, 0)
        XCTAssertFalse(mine.exists)
        app.buttons["Count"].tap()
        XCTAssertEqual(app.staticTexts["count"].label, "Counted 1")
        XCUIDevice.shared.press(.home)
        XCTAssertTrue(mine.waitForExistence(timeout: 5))
        XCTAssertTrue(mine.isHittable)
        XCTAssertTrue(app.wait(for: .runningBackground, timeout: 5) || app.state == .runningBackgroundSuspended)
        // It goes on where it was.
        mine.tap()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 5))
        XCTAssertEqual(app.staticTexts["count"].label, "Counted 1")
        // It begins anew, and without what the test gives it.
        app.terminate()
        board.activate()
        XCTAssertEqual(app.state, .notRunning)
        mine.tap()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 5))
        XCTAssertFalse(app.staticTexts["count"].exists)
    }
    /// The places are those of a new simulator of Apple's.
    func testWhereTheIconsAre() {
        app.terminate()
        board.activate()
        func at(_ name: String) -> [Int] { let r = board.icons[name].firstMatch.frame; return [r.minX, r.minY, r.width, r.height].map { Int(($0 * 10).rounded()) } }
        XCTAssertEqual(at("Fitness"), [283, 880, 680, 907])
        XCTAssertEqual(at("Files"), [3060, 880, 680, 907])
        XCTAssertEqual(at("Safari"), [1230, 7713, 680, 680])
        XCTAssertEqual(mine.frame.midX, 340, accuracy: 1)
        XCTAssertEqual(mine.frame.minY, 188.333, accuracy: 0.1)
        XCTAssertEqual(board.icons["Utilities"].label, "Utilities folder")
        XCTAssertEqual(board.icons["Utilities"].value as? String, "2 apps")
        XCTAssertEqual(board.pageIndicators.firstMatch.value as? String, "Page 2 of 2")
        XCTAssertFalse(board.icons["Settings"].isHittable)
        XCTAssertTrue(board.icons["AppUITests-Runner"].exists)
    }
}
