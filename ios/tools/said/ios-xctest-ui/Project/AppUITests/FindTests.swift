import XCTest

final class VFindTests: Base {
    override func setUp() { super.setUp(); open() }
    func testComesLate() { app.buttons["Grow"].tap(); timed("the tap") { app.buttons["Grown"].tap() }; say("heard \(app.staticTexts["heard"].label)") }
    func testReadComesLate() { app.buttons["Grow"].tap(); timed("the label") { say("label '\(app.buttons["Grown"].label)'") } }
    func testNeverTapped() { timed("the tap") { app.buttons["Nobody"].tap() }; say("after") }
    func testNeverRead() { timed("the label") { say("label '\(app.buttons["Nobody"].label)'") }; say("after") }
    func testNeverTyped() { timed("the text") { app.textFields["Nobody"].typeText("a") }; say("after") }
    func testNeverSwiped() { timed("the swipe") { app.tables["Nobody"].swipeUp() }; say("after") }
    func testNeverDragged() { timed("the drag") { app.buttons["Say"].press(forDuration: 0.2, thenDragTo: app.buttons["Nobody"]) }; say("after") }
    func testNeverTappedByPlace() { timed("the place") { app.buttons["Nobody"].coordinate(withNormalizedOffset: .zero).tap() }; say("after") }
    func testSnapshotOfNothing() { timed("the snapshot") { do { _ = try app.buttons["Nobody"].snapshot() } catch { let n = error as NSError; say("threw \(n.domain) \(n.code) \(n.localizedDescription)") } } }
    func testValuesOfNothing() { let e = app.buttons["Nobody"]; timed("values") { say("exists \(e.exists) hittable \(e.isHittable)") }; timed("enabled") { say("enabled \(e.isEnabled)") } }
    func testFrameOfNothing() { say("frame \(app.buttons["Nobody"].frame)") }
    func testAmbiguous() { timed("ambiguous") { app.buttons.element.tap() } }
    func testAmbiguousRead() { say("label \(app.buttons.element.label)") }
    func testWaits() {
        timed("exists, never") { say("\(app.buttons["Nobody"].waitForExistence(timeout: 2.2))") }
        timed("exists, at once") { say("\(app.buttons["Say"].waitForExistence(timeout: 2.2))") }
        app.buttons["Grow"].tap()
        timed("exists, later") { say("\(app.buttons["Grown"].waitForExistence(timeout: 5))") }
        timed("is gone, never") { say("\(app.buttons["Say"].waitForNonExistence(timeout: 1.2))") }
        timed("is gone, at once") { say("\(app.buttons["Nobody"].waitForNonExistence(timeout: 1.2))") }
        app.buttons["Go"].tap()
        timed("is gone, later") { say("\(app.buttons["Go"].waitForNonExistence(timeout: 5))") }
        timed("has a value, never") { say("\(app.staticTexts["said"].wait(for: \.label, toEqual: "Said 9", timeout: 1.2))") }
        timed("has a value, at once") { say("\(app.staticTexts["said"].wait(for: \.label, toEqual: "Said 0", timeout: 1.2))") }
        timed("has a value, of nothing") { say("\(app.staticTexts["Nobody"].wait(for: \.label, toEqual: "Said 0", timeout: 1.2))") }
        timed("expected, never") { let e = expectation(for: NSPredicate(format: "exists == true"), evaluatedWith: app.buttons["Nobody"]); say("\(XCTWaiter.wait(for: [e], timeout: 1.5).rawValue)") }
    }
    func testForms() throws {
        func tell(_ what: String, _ q: XCUIElementQuery) { say("\(what): \(q.count) \(q.allElementsBoundByIndex.prefix(4).map { "\($0.elementType.rawValue) '\($0.label)'" }) | \(plain(q.description))") }
        tell("buttons", app.buttons)
        tell("any below", app.descendants(matching: .any))
        tell("children", app.children(matching: .any))
        tell("windows", app.windows)
        tell("by identifier", app.descendants(matching: .any).matching(identifier: "said"))
        tell("of a kind by identifier", app.descendants(matching: .any).matching(.staticText, identifier: "said"))
        tell("of a kind", app.descendants(matching: .any).matching(.staticText, identifier: nil))
        tell("by words", app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'G'")))
        tell("enabled", app.buttons.matching(NSPredicate(format: "isEnabled == false")))
        tell("enabled of old", app.buttons.matching(NSPredicate(format: "enabled == false")))
        tell("by kind in words", app.descendants(matching: .any).matching(NSPredicate(format: "elementType == %d", XCUIElement.ElementType.switch.rawValue)))
        tell("holding", app.otherElements.containing(.button, identifier: "Say"))
        tell("holding by words", app.otherElements.containing(NSPredicate(format: "label == 'Say'")))
        tell("switches", app.switches)
        say("first \(app.buttons.firstMatch.label) | \(app.buttons.firstMatch) | \(app.buttons.element(boundBy: 2)) | \(app.buttons["Say"]) | \(app.buttons.element(matching: .button, identifier: "Say")) | \(app.buttons.element(matching: NSPredicate(format: "label == 'Say'"))) | \(app.buttons.element(boundBy: 2).firstMatch) | \(app!) | \(app.windows.element(boundBy: 0).buttons["Say"])")
        say("by accessibility \(app.buttons.allElementsBoundByAccessibilityElement.prefix(2).map { "\($0)" })")
        say("beyond \(app.buttons.element(boundBy: 99).exists) \(app.buttons.element(boundBy: 99))")
        say("by placeholder \(app.textFields["Name"].exists) value \(app.textFields["name"].value ?? "nil") placeholder \(app.textFields["name"].placeholderValue ?? "nil")")
        say("chain \(plain(app.buttons.matching(NSPredicate(format: "label == 'Say'")).debugDescription))")
        say("element \(plain(app.buttons["Say"].debugDescription))")
        say("coordinate \(app.buttons["Say"].coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).withOffset(CGVector(dx: 1, dy: 2)))")
        say("tree \(plain(app.debugDescription))")
    }
    func testLongName() { say("\(app.buttons[String(repeating: "a", count: 130)].exists)") }
    func testBeyond() { app.buttons.element(boundBy: 99).tap() }
    func testOff() { let b = app.buttons["Off"]; say("enabled \(b.isEnabled) hittable \(b.isHittable)"); b.tap(); say("after") }
    func testSliderOfAButton() { app.buttons["Say"].adjust(toNormalizedSliderPosition: 0.5); say("after") }
    func testWheelOfAButton() { app.buttons["Say"].adjust(toPickerWheelValue: "a"); say("after") }
}
final class VTypeTests: Base {
    override func setUp() { super.setUp(); open() }
    func testNoFocus() { app.textFields["name"].typeText("a"); say("after") }
    func testType() { let f = app.textFields["name"]; f.tap(); f.typeText("Hello"); say("value \(f.value ?? "nil")"); f.typeText(XCUIKeyboardKey.delete.rawValue); say("value \(f.value ?? "nil")"); app.typeText("p!"); say("value \(f.value ?? "nil")"); say("keyboard \(app.keyboards.count) keys \(app.keys.count)"); f.typeText("\n"); say("keyboard \(app.keyboards.count)") }
    func testKeys() { let f = app.textFields["name"]; f.tap(); f.typeKey("a", modifierFlags: []); f.typeKey("b", modifierFlags: .shift); f.typeKey(.leftArrow, modifierFlags: []); f.typeKey("c", modifierFlags: []); say("value \(f.value ?? "nil")"); f.typeKey("a", modifierFlags: .command); f.typeKey(.delete, modifierFlags: []); say("value \(f.value ?? "nil")"); XCUIElement.perform(withKeyModifiers: .shift) { f.typeKey("d", modifierFlags: []) }; say("value \(f.value ?? "nil")"); f.typeKey(.F13, modifierFlags: []); say("after F13") }
    func testPointer() { let b = app.buttons["Say"]; b.click(); say("\(app.staticTexts["said"].label)"); b.doubleClick(); say("\(app.staticTexts["said"].label)"); b.rightClick(); say("\(app.staticTexts["said"].label)"); b.hover(); b.click(forDuration: 0.1, thenDragTo: app.buttons["Later"]); say("after") }
}
