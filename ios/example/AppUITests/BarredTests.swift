import XCTest

/// Where the bars are that say how far something has scrolled, as measured on an iPhone 17 with iOS 27.3: out of the round corners of the
/// screen, and of a sheet, on the edges that they run along.
final class BarredTests: XCTestCase {
    private let app = XCUIApplication()
    override func setUp() { continueAfterFailure = false }
    override func tearDown() { XCUIDevice.shared.orientation = .portrait }

    private func bar(_ name: String, _ way: String = "Vertical") -> CGRect {
        app.launchArguments = ["-screen", "barred", "-barred", name]
        app.launch()
        let bar = app.otherElements.matching(NSPredicate(format: "label BEGINSWITH %@", way + " scroll bar")).firstMatch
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
    func testAcross() {
        check(bar("across", "Horizontal"), 0, 89, 402, 30)
        check(bar("around", "Horizontal"), 62, 841, 278, 30)
    }
    func testOnItsSide() {
        XCUIDevice.shared.orientation = .landscapeLeft
        check(bar("rows"), 841, 62, 30, 278)
    }
}
