import XCTest

func ask(_ app: XCUIApplication, _ answer: Answer) throws {
    answer.look("before")
    app.staticTexts.firstMatch.tap()
    answer.look("after")
    answer.say("\(app.staticTexts.count) texts")
}
