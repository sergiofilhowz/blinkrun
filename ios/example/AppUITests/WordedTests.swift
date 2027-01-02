import XCTest

/// The system's own words are in the language of the app, and so are its numbers; what a test finds things by stays as it is.
final class WordedTests: XCTestCase {
    private func launched(_ language: String, _ place: String) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-screen", "worded", "-AppleLanguages", "(\(language))", "-AppleLocale", place]
        app.launch()
        return app
    }
    private func bars(_ app: XCUIApplication) -> [String] { app.otherElements.allElementsBoundByIndex.map(\.label).filter { $0.hasSuffix("1 page") || $0.hasSuffix("1 página") || $0.hasSuffix("صفحة واحدة") } }

    func testInPortuguese() {
        let app = launched("pt-BR", "pt_BR")
        XCTAssertTrue(app.navigationBars.buttons["Editar"].exists)
        XCTAssertEqual(app.searchFields.firstMatch.placeholderValue, "Buscar")
        XCTAssertEqual(["Decrement", "Increment"].map { app.buttons[$0].label }, ["N, Diminuir", "N, Aumentar"])
        XCTAssertTrue(app.buttons["Seletor de Data"].exists)
        XCTAssertEqual(app.sliders.firstMatch.value as? String, "25%")
        XCTAssertEqual(bars(app).first, "Barra de rolagem vertical, 1 página")
    }
    func testInArabic() {
        let app = launched("ar", "ar_EG")
        XCTAssertTrue(app.navigationBars.buttons["تعديل"].exists)
        XCTAssertEqual(app.searchFields.firstMatch.placeholderValue, "بحث")
        XCTAssertEqual(["Decrement", "Increment"].map { app.buttons[$0].label }, ["N, إنقاص", "N, زيادة"])
        XCTAssertEqual(app.steppers.firstMatch.value as? String, "٣")
        XCTAssertEqual(app.sliders.firstMatch.value as? String, "٢٥٪\u{061C}")
        XCTAssertEqual(app.progressIndicators.firstMatch.value as? String, "\u{200F}٥٠٪\u{061C}")
        XCTAssertTrue(app.buttons["منتقي التاريخ"].exists)
        XCTAssertEqual(bars(app).first, "شريط تمرير رأسي, صفحة واحدة")
    }
    /// In a language that the app doesn't have it is what it is developed in.
    func testInOneThatTheAppDoesNotSpeak() {
        let app = launched("de", "de_DE")
        XCTAssertTrue(app.navigationBars.buttons["Edit"].exists)
        XCTAssertEqual(app.buttons["Increment"].label, "N, Increment")
        XCTAssertEqual(bars(app).first, "Vertical scroll bar, 1 page")
    }
}
