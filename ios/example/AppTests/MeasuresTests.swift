import XCTest

/// Measures, names, lists and lengths of time in the words of a place: each text is what Apple's Foundation gives.
final class MeasuresTests: XCTestCase {
    private func place(_ s: String) -> Locale { Locale(identifier: s) }

    func testTheOldFormattersFitTheirUnit() {
        func lengths(_ l: String, _ v: [Double]) -> [String] { let f = LengthFormatter(); f.numberFormatter.locale = place(l); return v.map(f.string(fromMeters:)) }
        XCTAssertEqual(lengths("en_US", [0, 0.3048, 0.305, 0.9144, 0.92, 1609.344]), ["0 yd", "1 ft", "1.001 ft", "3 ft", "1.006 yd", "1,759.979 yd"])
        XCTAssertEqual(lengths("pt_BR", [0, 0.01, 0.02, 1, 1.5, 1000, 1200]), ["0 mm", "10 mm", "2 cm", "100 cm", "1,5 m", "1.000 m", "1,2 km"])
        let tall = LengthFormatter(); tall.isForPersonHeightUse = true; tall.numberFormatter.locale = place("en_US")
        XCTAssertEqual(tall.string(fromMeters: 1.8), "5 ft, 10.866 in")
        let m = MassFormatter(); m.numberFormatter.locale = place("en_US")
        XCTAssertEqual(m.string(fromKilograms: 75), "165.347 lb")
        m.unitStyle = .long
        XCTAssertEqual(m.unitString(fromValue: 2, unit: .stone), "stone")
        let e = EnergyFormatter(); e.isForFoodEnergyUse = true; e.numberFormatter.locale = place("en_US"); e.unitStyle = .long
        XCTAssertEqual(e.string(fromValue: 2, unit: .kilocalorie), "2 Calories")
    }
    func testMeasurementFormatterKnowsWhatAPlaceMeasuresIn() {
        func all(_ l: String, _ o: MeasurementFormatter.UnitOptions) -> [String] {
            let f = MeasurementFormatter(); f.locale = place(l); f.unitOptions = o
            return [f.string(from: Measurement(value: 1234.5678, unit: UnitLength.kilometers)), f.string(from: Measurement(value: 20.25, unit: UnitTemperature.celsius)), f.string(from: Measurement(value: 1500, unit: UnitMass.grams)),
                    f.string(from: Measurement(value: 3, unit: UnitVolume.cups))]
        }
        XCTAssertEqual(all("en_US", []), ["767.125 mi", "68.45°F", "3.307 lb", "0.19 gal"])
        XCTAssertEqual(all("pt_BR", []), ["1.234,568 km", "20,25\u{A0}°C", "1,5 kg", "0,72 l"])
        XCTAssertEqual(all("en_US", .temperatureWithoutUnit)[1], "20.25°")
    }
    func testWhatIsEatenIsCountedAsAPlaceCountsIt() {
        func food(_ l: String) -> String { Measurement<UnitEnergy>.FormatStyle(width: .abbreviated, locale: place(l), usage: .food).format(Measurement(value: 550, unit: .kilocalories)) }
        XCTAssertEqual(["en_US", "en_GB", "en_AU", "pt_BR", "pt_PT"].map(food), ["550 Cal", "550 kcal", "2,301 kJ", "550 cal", "550 kcal"])
        XCTAssertEqual(Measurement(value: 30, unit: UnitFuelEfficiency.milesPerGallon).formatted(.measurement(width: .abbreviated).locale(place("en_US"))), "7.8 L/100 km")
    }
    func testAPersonIsNamedAsALanguageOrdersIt() {
        let ana = PersonNameComponents(namePrefix: "Dr.", givenName: "Ana", middleName: "Maria", familyName: "Braga", nameSuffix: "Jr.")
        func said(_ l: String) -> [String] { [PersonNameComponents.FormatStyle.Style.long, .medium, .abbreviated].map { ana.formatted(.name(style: $0).locale(place(l))) } }
        XCTAssertEqual(said("en_US"), ["Dr. Ana Maria Braga Jr.", "Ana Braga", "AB"])
        XCTAssertEqual(said("hu_HU"), ["Dr. Braga Ana Maria Jr.", "Braga Ana", "BA"])
        XCTAssertEqual(PersonNameComponents(namePrefix: "Dr.", givenName: "太郎", familyName: "山田").formatted(.name(style: .long).locale(place("en_US"))), "Dr. 山田太郎")
    }
    func testTheTimeBetweenTwoDates() {
        let a = Date(timeIntervalSinceReferenceDate: 800_000_000)
        func said(_ l: String) -> [String] {
            var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(identifier: "GMT")!
            return [Date.ComponentsFormatStyle.Style.wide, .abbreviated, .condensedAbbreviated, .narrow].map { Date.ComponentsFormatStyle(style: $0, locale: place(l), calendar: c).format(a..<(a + 93784)) }
        }
        XCTAssertEqual(said("en_US"), ["1 day, 2 hours, 3 minutes, 4 seconds", "1 day, 2 hr, 3 min, 4 sec", "1day 2hr 3min 4sec", "1d 2h 3m 4s"])
        XCTAssertEqual(said("pt_BR"), ["1 dia, 2 horas, 3 minutos e 4 segundos", "1 dia, 2 h, 3 min e 4 seg", "1 dia 2h 3min 4seg", "1 dia 2h 3min 4s"])
    }
    func testListsAndSizes() {
        XCTAssertEqual(["en_US", "en_GB", "en_AU", "hi_IN"].map { ["A", "B", "C"].formatted(.list(type: .and).locale(place($0))) }, ["A, B, and C", "A, B and C", "A, B, and C", "A, B और C"])
        XCTAssertEqual(["A", "B"].formatted(.list(type: .and).locale(place("ar_EG"))), "\u{2068}A\u{2069} و\u{2068}B\u{2069}")
        XCTAssertEqual(5_000_000.formatted(.byteCount(style: .file, includesActualByteCount: true).locale(place("en_IN"))), "5 MB (50,00,000 bytes)")
        XCTAssertEqual(0.formatted(.byteCount(style: .file).locale(place("hi_IN"))), "शून्य kB")
    }
    func testKeysOfNumbersHaveNames() throws {
        struct Point: Codable { enum CodingKeys: Int, CodingKey { case x = 4, y }; var x: Int, y: Int }
        let e = JSONEncoder(); e.outputFormatting = .sortedKeys
        XCTAssertEqual(String(decoding: try e.encode(Point(x: 1, y: 2)), as: UTF8.self), #"{"x":1,"y":2}"#)
        XCTAssertEqual(Point.CodingKeys.y.intValue, 5)
        XCTAssertEqual(String(decoding: try e.encode(Measurement(value: 1.5, unit: UnitLength.kilometers)), as: UTF8.self), #"{"unit":{"converter":{"coefficient":1000,"constant":0},"symbol":"km"},"value":1.5}"#)
    }
}
