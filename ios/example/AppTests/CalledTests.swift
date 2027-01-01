import XCTest

/// What languages, scripts and places are called, and what a locale says of itself: all of it as an iPhone in English answers.
final class CalledTests: XCTestCase {
    private func locale(_ id: String) -> Locale { Locale(identifier: id) }

    func testWhatALanguageHasNoNameForIsInTheUsers() {
        XCTAssertEqual(locale("ru").localizedString(forLanguageCode: "de"), "немецкий")
        XCTAssertEqual(locale("af").localizedString(forVariantCode: "PINYIN"), "Pinyin romanization")
        XCTAssertEqual(locale("pa_Arab").localizedString(forRegionCode: "IT"), "Italy")
        XCTAssertEqual(locale("en").localizedString(forLanguageCode: "no"), "Norwegian")
        XCTAssertEqual(locale("en").localizedString(forRegionCode: "CN"), "China mainland")
        XCTAssertNil(locale("pt").localizedString(forRegionCode: "QQ"))
    }
    func testAnUsualScriptIsLeftOut() {
        XCTAssertEqual(["az_Latn", "az_Cyrl", "zh_Hans", "zh_Hans_CN", "zh_Hant_TW", "sr_Cyrl_ME", "uz_Arab_AF"].map { locale($0).identifier }, ["az", "az-Cyrl", "zh-Hans", "zh_CN", "zh_TW", "sr_ME", "uz-Arab_AF"])
        // Azerbaijani in Cyrillic letters takes nothing from the one in Latin ones.
        XCTAssertEqual(locale("az_Cyrl").localizedString(forLanguageCode: "de"), "алман")
    }
    func testWhatALocaleSays() {
        XCTAssertEqual(["en_US", "en_GB", "my_MM", "pt_BR"].map { locale($0).measurementSystem.identifier }, ["ussystem", "uksystem", "uksystem", "metric"])
        XCTAssertEqual(["en_US", "sl_SI", "ar_DZ", "zh_Hans_CN"].map { locale($0).firstDayOfWeek }, [.sunday, .monday, .monday, .sunday])
        XCTAssertEqual(["en_NZ", "en_US", "es_MX", "pt_AO", "sr_Latn"].map { locale($0).language.parent?.maximalIdentifier }, ["en-Latn-AU", "en-Latn-US", "es-Latn-419", "pt-Latn-PT", "root"])
        XCTAssertEqual(Set(locale("he_IL").availableNumberingSystems.map(\.identifier)), ["latn", "hebr"])
        XCTAssertEqual(locale("ar").quotationBeginDelimiter, "\"")
        let letters = locale("es").exemplarCharacterSet!
        XCTAssertTrue(letters.isSuperset(of: CharacterSet(charactersIn: "abcñÑZ")))
        XCTAssertFalse(letters.contains("ß"))
    }
    func testWhatNSLocaleGives() {
        let l = NSLocale(localeIdentifier: "en_GB")
        XCTAssertEqual(l.object(forKey: .usesMetricSystem) as? NSNumber, 1)
        XCTAssertEqual(l.object(forKey: .collationIdentifier) as? String, "standard")
        XCTAssertEqual(l.displayName(forKey: .calendar, value: "ethiopic"), "Ethiopic Calendar")
        XCTAssertEqual(Locale(identifier: "ar@calendar=islamic-civil").calendar.identifier, .islamicCivil)
    }
    func testNumbersWhereThereIsNoEnglishOfItsOwn() {
        XCTAssertEqual(["en_US", "en_AW", "en_BF", "en_LI"].map { 12345.formatted(.number.locale(locale($0))) }, ["12,345", "12.345", "12\u{202f}345", "12'345"])
    }
}
/// What a MeasurementFormatter takes for a place when nothing is asked of it, and which of its `numberFormatter` counts.
final class PlacedMeasureTests: XCTestCase {
    private func said(_ v: Double, _ u: Dimension, _ id: String) -> String { let f = MeasurementFormatter(); f.locale = Locale(identifier: id); return f.string(from: Measurement(value: v, unit: u)) }

    func testEachPlaceHasItsUnit() {
        XCTAssertEqual(["en_US", "en_GB", "en_SE", "pt_BR"].map { said(5000, UnitLength.meters, $0) }, ["3.107 mi", "3.107 mi", "0,5 smi", "5 km"])
        XCTAssertEqual(["en_US", "en_GB", "en_AU"].map { said(1, UnitEnergy.kilocalories, $0) }, ["1 Cal", "1 kcal", "4.184 kJ"])
        XCTAssertEqual(["en_US", "en_GB", "en_AU"].map { said(2, UnitMass.shortTons, $0) }, ["4,000.004 lb", "2 ton", "1,814.37 kg"])
        XCTAssertEqual([UnitPressure.hectopascals, .gigapascals].map { said(1013, $0, "en_US") }, ["29.914 inHg", ""])
        XCTAssertEqual(said(3, UnitElectricCharge.coulombs, "en_US"), "")
    }
    func testOfItsNumbersWhatWasSetBeforeTheFirstTextCounts() {
        let f = MeasurementFormatter(), km = Measurement(value: 1234.5678, unit: UnitLength.kilometers)
        f.locale = Locale(identifier: "en_US")
        f.numberFormatter.maximumFractionDigits = 1
        XCTAssertEqual(f.string(from: km), "767.1 mi")
        f.numberFormatter.maximumFractionDigits = 0
        XCTAssertEqual(f.string(from: km), "767.1 mi")
        f.locale = Locale(identifier: "de_DE")
        XCTAssertEqual(f.string(from: km), "1.234,568 km")
    }
}
