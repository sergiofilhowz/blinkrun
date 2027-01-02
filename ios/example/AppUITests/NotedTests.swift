import XCTest

final class NotedTests: XCTestCase {
    private let app = XCUIApplication(), phone = XCUIApplication(bundleIdentifier: "com.apple.springboard")

    override func setUp() {
        continueAfterFailure = false
        app.launchArguments = ["-screen", "noted"]
        app.launch()
        app.buttons["Ask"].tap()
        // It is asked once, and the next test finds it answered.
        let allow = phone.alerts.buttons["Allow"].firstMatch
        if allow.waitForExistence(timeout: 2) { allow.tap() }
        XCTAssertTrue(app.buttons["Note"].wait(for: \.isEnabled, toEqual: true, timeout: 5))
    }
    /// How light it is where nothing of the app is
    private func light(_ x: CGFloat, _ y: CGFloat) -> Int {
        let i = XCUIScreen.main.screenshot().image.cgImage!
        var px = [UInt8](repeating: 0, count: 4)
        let c = CGContext(data: &px, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        c.draw(i, in: CGRect(x: -x * 3, y: y * 3 + 1 - CGFloat(i.height), width: CGFloat(i.width), height: CGFloat(i.height)))
        return Int(px[0])
    }
    /// The plate lies over the app, whose own screen is black.
    private var isThere: Bool { light(300, 100) > 100 }
    private func waits(for there: Bool) -> Bool {
        let end = Date().addingTimeInterval(12)
        while isThere != there { if Date() > end { return false }; usleep(200_000) }
        return true
    }
    private var plate: XCUICoordinate { app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: 300, dy: 100)) }

    func testABannerComesAndGoes() {
        XCTAssertFalse(isThere)
        app.buttons["Note"].tap()
        XCTAssertTrue(waits(for: true))
        XCTAssertTrue(waits(for: false))
        XCTAssertEqual(app.staticTexts["told"].label, "Told nothing")
    }
    func testATouchedBannerTellsTheApp() {
        app.buttons["Note"].tap()
        XCTAssertTrue(waits(for: true))
        plate.tap()
        XCTAssertTrue(app.staticTexts["Told first opened"].waitForExistence(timeout: 3))
        XCTAssertTrue(waits(for: false))
    }
    func testABannerIsPushedAway() {
        app.buttons["Note"].tap()
        XCTAssertTrue(waits(for: true))
        sleep(1)
        plate.press(forDuration: 0.01, thenDragTo: app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: 300, dy: 20)), withVelocity: .fast, thenHoldForDuration: 0)
        usleep(600_000)
        XCTAssertFalse(isThere)
        XCTAssertEqual(app.staticTexts["told"].label, "Told nothing")
    }
}
