import XCTest

/// What a test finds around the things of an app: the views of the system's own, which nobody sees. Compared with the simulator's.
final class AroundTests: XCTestCase {
    private let app = XCUIApplication()
    override func setUp() { continueAfterFailure = false; app.launchArguments = ["-screen", "tree"]; app.launch() }

    /// A line for each element: its kind, where it is and what it is called. Of `Other`s that are one in the other and as large as each other there is
    /// one line, with how many they are.
    private func bones(_ e: XCUIElement) -> String {
        var out: [(depth: Int, words: String, many: Int)] = []
        let all = e.debugDescription.split(separator: "\n")
        for line in all.drop(while: { !$0.contains("Element subtree") }).dropFirst().prefix(while: { !$0.hasPrefix("Path to") }) {
            let depth = line.prefix { $0 == " " }.count / 2, body = line.drop { $0 == " " || $0 == "→" }
            let kind = body.prefix { $0 != "," && $0 != "(" }.trimmingCharacters(in: .whitespaces)
            func word(_ name: String) -> String { body.range(of: name + ": '").map { " " + body[$0.upperBound...].prefix { $0 != "'" } } ?? "" }
            let at = body.range(of: "{{").map { body[$0.upperBound...].prefix { $0 != "," || true }.components(separatedBy: "}}")[0] } ?? ""
            let numbers = at.split { !"0123456789.-".contains($0) }.compactMap { Double($0) }.map { String(Int($0.rounded())) }.joined(separator: " ")
            let words = "\(kind) \(numbers)" + word("identifier") + word("label")
            if let last = out.last, last.words == words, last.depth + last.many == depth, kind == "Other" { out[out.count - 1].many += 1 } else { out.append((depth, words, 1)) }
        }
        return out.map { String(repeating: " ", count: $0.depth) + $0.words + ($0.many > 1 ? " x\($0.many)" : "") }.joined(separator: "\n")
    }
    /// The line of `words` and those that are in it
    private func part(_ all: String, _ words: String) -> String {
        let lines = all.split(separator: "\n"), from = lines.firstIndex { $0.drop { $0 == " " }.hasPrefix(words) }
        guard let from else { return "no \(words)" }
        let deep = lines[from].prefix { $0 == " " }.count
        return ([lines[from]] + lines[(from + 1)...].prefix { $0.prefix { $0 == " " }.count > deep }).map { String($0.dropFirst(deep)) }.joined(separator: "\n")
    }
    /// A row has its ground and its words, each in views of the system's; the lines between rows are beside them, each after the row that follows.
    func testRowsAndBars() {
        let all = bones(app), list = part(all, "CollectionView").split(separator: "\n").filter { !$0.contains("scroll bar") }.joined(separator: "\n")
        XCTAssertEqual(part(list, "Cell 16 208"), """
        Cell 16 208 370 52
         Other 16 208 370 52 x2
         Other 16 208 370 52 x3
            StaticText 16 208 370 52 One
        """)
        let kinds = list.split(separator: "\n").filter { $0.hasPrefix(" ") && !$0.hasPrefix("  ") }
        XCTAssertEqual(kinds.prefix(9).map { $0.dropFirst() }, ["Other -16 -1580 434 1910", "Other 0 0 402 874", "Other 0 0 402 874", "Cell 16 168 370 40", "Cell 16 208 370 52", "Cell 16 260 370 52", "Other 36 259 330 1", "Other -16 330 434 1838", "Cell 16 347 370 52"])
        // The row of the tabs is on its glass, and a tab has its picture.
        XCTAssertTrue(part(all, "TabBar").hasPrefix("""
        TabBar 0 791 402 83 Tab Bar
         Other 107 791 188 62
          Other 107 791 94 54
          Other 107 791 188 62
           Button 111 795 94 54 Rows
            Image 143 800 30 28 star.fill favorite
        """))
        XCTAssertEqual(part(all, "Toolbar"), "Toolbar 0 0 402 874 Toolbar Toolbar\n Other 0 0 402 874")
        // A row of the system's that fills the screen can be tapped in its middle, as what has the words can.
        XCTAssertTrue(app.cells.element(boundBy: 1).otherElements.firstMatch.isHittable)
    }
    /// What comes over the app leaves it there, and what the first of them needs stays: a window with nothing in it.
    func testWhatComesOver() {
        app.tabBars.buttons["Ways"].tap()
        XCTAssertEqual(app.windows.count, 1)
        app.buttons["Sheet"].tap()
        XCTAssertTrue(app.staticTexts["On the sheet"].waitForExistence(timeout: 2))
        XCTAssertTrue(app.buttons["Balloon"].exists)
        XCTAssertEqual(app.windows.count, 1)
        app.swipeDown(velocity: .fast)
        XCTAssertTrue(app.staticTexts["On the sheet"].waitForNonExistence(timeout: 2))
        app.buttons["Balloon"].tap()
        XCTAssertTrue(app.popovers.firstMatch.waitForExistence(timeout: 2))
        XCTAssertEqual(app.otherElements["PopoverDismissRegion"].label, "dismiss popup")
        XCTAssertEqual(app.windows.count, 2)
        app.otherElements["PopoverDismissRegion"].tap()
        XCTAssertTrue(app.popovers.firstMatch.waitForNonExistence(timeout: 2))
        XCTAssertEqual(app.windows.count, 2)
        XCTAssertEqual(app.windows.element(boundBy: 1).descendants(matching: .any).allElementsBoundByIndex.map(\.elementType), [.other, .other])
        app.buttons["Ask"].tap()
        // The words of an alert and its buttons each scroll, and have bars that nobody sees.
        let alert = app.alerts["Sure?"]
        XCTAssertTrue(alert.waitForExistence(timeout: 2))
        XCTAssertEqual(alert.scrollViews.count, 2)
        XCTAssertEqual(alert.otherElements.matching(NSPredicate(format: "label == 'Vertical scroll bar, 1 page'")).count, 4)
        alert.buttons["Yes"].tap()
        XCTAssertTrue(alert.waitForNonExistence(timeout: 2))
    }
    private func open(_ screen: String) { app.terminate(); app.launchArguments = ["-screen", screen]; app.launch() }
    /// Tabs go by their pictures only where they came to a screen that was there already.
    func testTabsThatCameLater() {
        XCTAssertEqual(app.tabBars.buttons.allElementsBoundByIndex.map(\.identifier), ["", ""])
        open("later")
        app.buttons["Show"].tap()
        XCTAssertTrue(app.tabBars.buttons["Rows"].waitForExistence(timeout: 2))
        XCTAssertEqual(app.tabBars.buttons.allElementsBoundByIndex.map(\.identifier), ["star", "heart"])
    }
    /// A day has a circle behind its number, a wheel something for each row that it has, and a box is one place.
    func testWhatIsMadeOfMany() {
        open("made")
        let day = app.datePickers.firstMatch.buttons["Tuesday, February 16"]
        XCTAssertTrue(day.isSelected)
        XCTAssertEqual(day.descendants(matching: .any).allElementsBoundByIndex.map(\.elementType), [.other, .other, .other, .staticText])
        XCTAssertEqual(day.otherElements.element(boundBy: 2).frame.size, CGSize(width: 44, height: 44))
        XCTAssertEqual(app.pickerWheels.firstMatch.otherElements.count, 7)
        XCTAssertEqual(app.otherElements.containing(.staticText, identifier: "Box").element(boundBy: app.otherElements.containing(.staticText, identifier: "Box").count - 1).staticTexts.count, 2)
    }
    /// A line that a row wants is there though the next row wants none; a row that has no ground of its own has the list's, and what nobody reads is one deeper.
    func testWhatRowsSay() {
        open("maderows")
        func row(_ n: String) -> XCUIElement { app.cells.containing(.staticText, identifier: n).firstMatch }
        let lines = app.collectionViews.firstMatch.children(matching: .other).allElementsBoundByIndex.map(\.frame).filter { $0.height == 1 }.map(\.minY)
        XCTAssertTrue(lines.contains(row("C").frame.minY - 1))
        XCTAssertFalse(lines.contains(row("B").frame.minY - 1))
        XCTAssertFalse(lines.contains(row("None").frame.minY - 1))
        XCTAssertEqual(["A", "None", "Red"].map { row($0).otherElements.count }, [7, 5, 7])
        XCTAssertEqual(app.cells.allElementsBoundByIndex.last!.otherElements.count, 6)
    }
    /// The buttons at the side of a row are beside it, not in it, and no line is over or under a row that was moved aside.
    func testARowThatIsMovedAside() {
        open("swiped")
        let list = app.collectionViews.firstMatch, row = app.cells.containing(.staticText, identifier: "Row 1").firstMatch, was = row.frame
        func lines() -> [CGFloat] { list.children(matching: .other).allElementsBoundByIndex.map(\.frame).filter { $0.height == 1 }.map(\.minY) }
        XCTAssertEqual(lines(), [was.minY - 1, was.maxY - 1])
        row.swipeLeft()
        XCTAssertEqual(row.buttons.count, 0)
        XCTAssertEqual(row.children(matching: .other).count, 3)
        XCTAssertEqual(was.minX - row.frame.minX, 133.333, accuracy: 0.4)
        XCTAssertEqual(list.buttons.allElementsBoundByIndex.map(\.label), ["Go", "Own"])
        XCTAssertEqual(app.buttons["Go"].frame.width, app.buttons["Own"].frame.width, accuracy: 0.7)
        XCTAssertEqual(app.buttons["Own"].frame.width, 51.667, accuracy: 0.4)
        XCTAssertEqual(lines(), [])
        app.buttons["Go"].tap()
        XCTAssertEqual(app.staticTexts["told"].label, "go 1")
        XCTAssertEqual(lines(), [was.minY - 1, was.maxY - 1])
        row.swipeRight()
        XCTAssertEqual(row.frame.minX - was.minX, 61.333, accuracy: 0.4)
        app.buttons["Go"].tap()
        XCTAssertEqual(app.staticTexts["told"].label, "first 1")
    }
    /// While a list is edited a row has its signs beside what is in it, and says what the sign does. Under a field in the bar the first row begins at once.
    func testSignsOfRows() {
        open("signs")
        func row(_ i: Int) -> XCUIElement { app.cells.element(boundBy: i) }
        XCTAssertEqual(app.cells.allElementsBoundByIndex.map { $0.staticTexts.firstMatch.label }, ["Remove, A", "Remove, B", "Remove, C", "D", "E"])
        XCTAssertEqual((0..<5).map { row($0).images.allElementsBoundByIndex.map(\.identifier) },
                       [["line.horizontal.3", "minus.circle.fill", "minus.circle.fill"], ["line.horizontal.3", "minus.circle.fill", "minus.circle.fill"], ["minus.circle.fill", "minus.circle.fill"], ["line.horizontal.3"], []])
        XCTAssertEqual(row(0).buttons.firstMatch.label, "Reorder A")
        XCTAssertEqual(row(0).buttons.firstMatch.frame.minX, 340.5, accuracy: 0.2)
        XCTAssertEqual((0..<5).map { row($0).children(matching: .other).element(boundBy: 1).frame.size.width }, [282, 282, 326, 326, 370])
        XCTAssertEqual(row(0).frame.minY, 170, accuracy: 0.1)
    }
    /// A finger has a width: 20 points to each side a button or words with a tap still have it, less to a corner, and of two the nearer one.
    func testAFingerBesideAButton() {
        open("reach")
        func tap(_ e: XCUIElement, _ x: CGFloat, _ y: CGFloat) -> String {
            let told = app.staticTexts["told"], was = told.label, r = e.frame
            app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: x < 0 ? r.minX + x : x > 0 ? r.maxX + x : r.midX, dy: y < 0 ? r.minY + y : y > 0 ? r.maxY + y : r.midY)).tap()
            return told.label == was ? "no" : String(told.label.prefix { $0 != " " })
        }
        let small = app.buttons["Small"], words = app.staticTexts["Words"], upper = app.buttons["Upper"], inner = app.buttons["Inner"]
        XCTAssertEqual([-4, -18, -20, -22, 4, 18, 20].map { tap(small, 0, $0) }, ["Small", "Small", "Small", "no", "Small", "Small", "no"])
        XCTAssertEqual([-18, -22, 18, 20].map { tap(small, $0, 0) }, ["Small", "no", "Small", "no"])
        XCTAssertEqual([4, 8, 12, 15].map { tap(small, $0, $0) }, ["Small", "Small", "no", "no"])
        XCTAssertEqual([4, 7, 9, 12].map { tap(upper, 0, $0) }, ["Upper", "Upper", "Lower", "Lower"])
        XCTAssertEqual([-18, -22].map { tap(words, $0, 0) }, ["Words", "no"])
        XCTAssertEqual([8, 30].map { tap(inner, $0, 0) }, ["Inner", "Row"])
    }
    /// The glass in a field to search in is there, but the field has the finger; and so it is with what is around a button of words in a bar.
    func testWhatIsCoveredInABar() {
        open("reach")
        let bar = app.navigationBars.firstMatch, field = bar.searchFields.firstMatch, around = bar.otherElements
        XCTAssertTrue(field.isHittable)
        XCTAssertTrue(field.images["magnifyingglass"].exists)
        XCTAssertFalse(field.images["magnifyingglass"].isHittable)
        XCTAssertTrue(bar.buttons["Left"].isHittable)
        XCTAssertEqual(around.allElementsBoundByIndex.map(\.isHittable), [true, false])
    }
    private func barred(_ name: String) { app.terminate(); app.launchArguments = ["-screen", "barred", "-barred", name]; app.launch() }
    /// What is typed goes to a field that has the keys; the focus is another thing, which a field has in a question of the system's only.
    func testWhoHasTheKeysAndWhoTheFocus() {
        barred("editor")
        let text = app.textViews.firstMatch
        XCTAssertEqual(part(bones(text), "Other 0 62 0 0 _UIText"), "no Other 0 62 0 0 _UIText")
        text.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 5))
        XCTAssertFalse(text.hasFocus)
        XCTAssertEqual(text.value(forKey: "hasKeyboardFocus") as? Bool, true)
        XCTAssertFalse(text.debugDescription.contains("Keyboard Focused, Focused"))
        XCTAssertEqual(part(bones(text), "Other 0 62 0 0 _UIText"), """
            Other 0 62 0 0 _UITextSelectionRangeAdjustmentContainerView
             Other 0 62 0 0 com.apple.text.grabber.leading
              Other -7 49 17 17
              Other 0 62 2 0
             Other 0 62 0 0 com.apple.text.grabber.leading
              Other -7 49 17 17
              Other 0 62 2 0
            """)
        barred("asks")
        let field = app.alerts.textFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        XCTAssertTrue(field.debugDescription.contains("Keyboard Focused, Focused"))
        XCTAssertTrue(field.hasFocus)
    }
    /// Words of a SwiftUI text that were chosen have the handles over them, and two more that are nowhere. Copying leaves them.
    func testChosenWordsHaveHandles() {
        barred("chosen")
        XCTAssertFalse(bones(app).contains("_UIText"))
        app.staticTexts["Words to choose"].press(forDuration: 1)
        XCTAssertTrue(app.menuItems["Copy"].waitForExistence(timeout: 2))
        let handles = """
            Other 137 441 129 20 _UITextSelectionRangeAdjustmentContainerView
             Other 190 440 17 22 com.apple.text.grabber.leading
              Other 183 427 17 17
              Other 190 440 2 22
             Other 204 440 17 22 com.apple.text.grabber.trailing
              Other 204 440 2 22
              Other 197 459 17 17
            """
        XCTAssertEqual(part(bones(app), "Other 137 441 129 20 _UIText"), handles)
        app.menuItems["Copy"].tap()
        XCTAssertTrue(app.menuItems["Copy"].waitForNonExistence(timeout: 2))
        let all = bones(app)
        XCTAssertEqual(part(all, "Other 137 441 129 20 _UIText"), handles)
        XCTAssertEqual(all.components(separatedBy: "Other 0 0 17 17").count, 3, all)
    }
    /// Under the keys lie the tabs, and what fades over them is there as before.
    func testWhatFadesUnderTheKeys() {
        barred("tabbed")
        app.searchFields.firstMatch.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 5))
        XCTAssertEqual(app.otherElements.allElementsBoundByIndex.map(\.frame).filter { $0 == CGRect(x: 0, y: 586, width: 402, height: 155) }.count, 2)
    }
    func testWhatFadesUnderWhatFloats() {
        barred("floats")
        let all = app.otherElements.allElementsBoundByIndex.map(\.frame)
        XCTAssertEqual(all.filter { $0 == CGRect(x: 0, y: 0, width: 402, height: 152) }.count, 2)
        XCTAssertEqual(all.filter { $0 == CGRect(x: 0, y: 720, width: 402, height: 154) }.count, 2)
        XCTAssertFalse(all.contains(CGRect(x: 0, y: 760, width: 402, height: 114)))
    }
    /// The way back comes before all else of a bar, a prompt above it too.
    func testAPromptComesAfterTheWayBack() {
        barred("prompted")
        let inside = app.navigationBars["Second"].children(matching: .any).allElementsBoundByIndex.map(\.label)
        XCTAssertEqual(inside, ["First", "What is asked", "Second", "Save"])
    }
    /// A menu with no delegate has what the system knows and the view says to be able to do, and what is chosen is done by the view.
    func testTheSystemSuggestsWhatAViewCanDo() {
        barred("suggested")
        app.buttons["Open"].tap()
        XCTAssertTrue(app.menuItems["Copy"].waitForExistence(timeout: 2))
        XCTAssertEqual(app.menuItems.allElementsBoundByIndex.map(\.label), ["Copy", "Paste", "Delete", "Format"])
        // The one that pastes is the system's own button, whose picture is there without a width.
        XCTAssertEqual(app.menuItems["Paste"].images["document.on.clipboard"].frame.width, 0)
        XCTAssertEqual(app.menuItems["Copy"].images.count, 0)
        // To ask what is next to it does nothing to it; a finger there sends it away.
        XCTAssertTrue(app.buttons["Increment"].isHittable)
        XCTAssertTrue(app.menuItems["Copy"].exists)
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.2)).tap()
        XCTAssertFalse(app.menuItems["Copy"].exists)
        app.buttons["Open"].tap()
        app.menuItems["Delete"].tap()
        XCTAssertTrue(app.staticTexts["Deleted"].waitForExistence(timeout: 2))
    }
    /// The words of a label are as large as the button that they are in, and come before its picture; a button that pastes is one thing.
    func testALabelsWordsAreAsLargeAsTheirButton() {
        barred("labelled")
        for name in ["Rename", "Ready", "Share…"] {
            let b = app.buttons[name], words = b.staticTexts.firstMatch
            XCTAssertEqual(words.frame, b.frame, name)
            XCTAssertEqual(b.children(matching: .any).allElementsBoundByIndex.map(\.elementType), [.staticText, .image], name)
        }
        XCTAssertEqual(app.buttons["Paste"].frame.height, 34.3, accuracy: 0.1)
        XCTAssertEqual(app.buttons["Paste"].children(matching: .any).count, 0)
    }
    /// An alert in the way of a test that says nothing of it is answered by its last usual button, whichever the app prefers; one without buttons stays.
    func testAnAlertInTheWay() {
        barred("answered")
        let told = app.staticTexts["told"]
        for (name, answer) in [("Two", "Last"), ("Destroys", "Keep")] {
            app.buttons[name].tap()
            XCTAssertTrue(app.alerts[name].waitForExistence(timeout: 2))
            told.tap()
            XCTAssertEqual(told.label, "Told \(answer)")
            XCTAssertEqual(app.alerts.count, 0)
        }
        app.buttons["None"].tap()
        XCTAssertTrue(app.alerts["None"].waitForExistence(timeout: 2))
        told.tap()
        XCTAssertEqual(app.alerts.count, 1)
    }
    /// What has no place on the screen, and can't be brought there, can't be touched.
    func testATapOnWhatIsNowhere() {
        barred("answered")
        continueAfterFailure = true
        for name in ["Nowhere", "Outside"] {
            let one = app.buttons[name], o = XCTExpectedFailure.Options()
            XCTAssertTrue(one.exists)
            XCTAssertFalse(one.isHittable)
            o.issueMatcher = { $0.compactDescription.contains("scroll to visible (by AX action) Button") }
            XCTExpectFailure("as nobody can", options: o) { one.tap() }
        }
        XCTAssertEqual(app.staticTexts["told"].label, "Told nothing")
    }
    /// A tap is for the place that the app says, if it says one.
    func testWhereAnElementIsTouched() {
        barred("reached")
        for (name, told) in [("up", "up upper"), ("down", "down lower")] {
            app.otherElements[name].tap()
            XCTAssertEqual(app.staticTexts["told"].label, "Told \(told)")
        }
        app.otherElements["off"].coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.25)).tap()
        XCTAssertEqual(app.staticTexts["told"].label, "Told off upper")
    }
    /// Each of a stepper's buttons has half of it, however wide it is.
    func testAWideStepperIsHalfAndHalf() {
        barred("suggested")
        let one = app.steppers.firstMatch
        XCTAssertEqual(one.frame.width, 402)
        XCTAssertEqual(one.buttons.allElementsBoundByIndex.map { [$0.frame.minX, $0.frame.width] }, [[0, 201], [201, 201]])
        one.buttons["Increment"].tap()
        one.coordinate(withNormalizedOffset: CGVector(dx: 0.6, dy: 0.5)).tap()
        XCTAssertTrue(app.staticTexts["Steps 2"].exists)
        one.coordinate(withNormalizedOffset: CGVector(dx: 0.4, dy: 0.5)).tap()
        XCTAssertTrue(app.staticTexts["Steps 1"].exists)
    }
    /// Words of a configuration are the cell's own; those of a row that can be moved end eight points before its handle; what an app has over the
    /// tabs is with them.
    func testRowsOfUIKitAndWhatIsOverItsTabs() {
        barred("kit")
        let all = bones(app)
        XCTAssertEqual(part(all, "StaticText 60 62"), "StaticText 60 62 287 52 Row 0")
        XCTAssertTrue(part(all, "Cell 0 166").contains("\n StaticText 60 182 40 20 Set 2"), part(all, "Cell 0 166"))
        XCTAssertTrue(part(all, "Other 0 735").hasPrefix("""
            Other 0 735 402 139
             Other 0 0 402 874
              Other 21 735 360 48
               StaticText 21 735 360 48 Accessory
              TabBar 0 791 402 83 Tab Bar
            """), part(all, "Other 0 735"))
    }
}
