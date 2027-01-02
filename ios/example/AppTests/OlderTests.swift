import XCTest

/// What few apps ask of Foundation, with the values that an iPhone gave.
final class OlderTests: XCTestCase {
    func testWhatACharacterIsCalled() {
        func p(_ s: String) -> Unicode.Scalar.Properties { s.unicodeScalars.first!.properties }
        XCTAssertEqual(p("é").name, "LATIN SMALL LETTER E WITH ACUTE")
        XCTAssertEqual(p("漢").name, "CJK UNIFIED IDEOGRAPH-6F22")
        XCTAssertNil(p("\n").name)
        XCTAssertEqual(p("€").age?.major, 2)
        XCTAssertNil(p("\u{378}").age)
    }
    func testAPatternAsksWhatALetterIs() throws {
        let s = "ABC αβγ Жук abcd 12 😀"
        func found(_ p: String) throws -> [String] { try NSRegularExpression(pattern: p).matches(in: s, range: NSRange(s.startIndex..., in: s)).map { (s as NSString).substring(with: $0.range) } }
        XCTAssertEqual(try found("\\p{Lu}+"), ["ABC", "Ж"])
        XCTAssertEqual(try found("\\p{Script=Cyrillic}+"), ["Жук"])
        XCTAssertEqual(try found("[[:alpha:]&&[^a-c]]+"), ["ABC", "αβγ", "Жук", "d"])
        XCTAssertEqual(try found("\\p{Emoji_Presentation}+"), ["😀"])
        XCTAssertEqual(try found("\\N{GREEK SMALL LETTER ALPHA}"), ["α"])
    }
    func testAMonthWhereItStands() {
        let d = Date(timeIntervalSince1970: 1_709_600_000)
        func month(_ c: FormatStyleCapitalizationContext) -> String { d.formatted(Date.FormatStyle(locale: Locale(identifier: "es_ES"), timeZone: .gmt, capitalizationContext: c).month(.wide)) }
        XCTAssertEqual([month(.beginningOfSentence), month(.middleOfSentence), month(.unknown)], ["Marzo", "marzo", "marzo"])
    }
    func testOlderEncodings() {
        func there(_ s: String, _ e: UInt) -> [UInt8]? {
            let e = String.Encoding(rawValue: e)
            guard let d = s.data(using: e), String(data: d, encoding: e) == s else { return nil }
            return Array(d)
        }
        XCTAssertEqual(there("日本語", String.Encoding.shiftJIS.rawValue), [0x93, 0xFA, 0x96, 0x7B, 0x8C, 0xEA])
        XCTAssertEqual(there("日本語", String.Encoding.japaneseEUC.rawValue), [0xC6, 0xFC, 0xCB, 0xDC, 0xB8, 0xEC])
        XCTAssertEqual(there("Привет", String.Encoding.windowsCP1251.rawValue), [0xCF, 0xF0, 0xE8, 0xE2, 0xE5, 0xF2])
        XCTAssertEqual(there("Łódź", String.Encoding.isoLatin2.rawValue), [0xA3, 0xF3, 0x64, 0xBC])
        let chinese = CFStringConvertEncodingToNSStringEncoding(CFStringEncoding(CFStringEncodings.GB_18030_2000.rawValue)), korean = CFStringConvertEncodingToNSStringEncoding(CFStringEncoding(CFStringEncodings.EUC_KR.rawValue))
        XCTAssertEqual(there("中文", chinese), [0xD6, 0xD0, 0xCE, 0xC4])
        XCTAssertEqual(there("한국", korean), [0xC7, 0xD1, 0xB1, 0xB9])
        XCTAssertNil("日".data(using: .windowsCP1251))
    }
    func testAFeedInAnOlderEncoding() {
        final class Reader: NSObject, XMLParserDelegate { var text = ""; func parser(_ parser: XMLParser, foundCharacters string: String) { text += string } }
        let r = Reader(), p = XMLParser(data: "<?xml version=\"1.0\" encoding=\"windows-1251\"?><a>Привет</a>".data(using: .windowsCP1251)!)
        p.delegate = r
        XCTAssertTrue(p.parse())
        XCTAssertEqual(r.text, "Привет")
    }
    func testNumbersInASet() {
        let set = NSMutableIndexSet(indexesIn: NSRange(location: 3, length: 5))
        set.add(10); set.remove(5)
        XCTAssertEqual([set.count, set.firstIndex, set.lastIndex, set.indexGreaterThanIndex(7), set.countOfIndexes(in: NSRange(location: 0, length: 7))], [5, 3, 10, 10, 3])
        set.shiftIndexesStarting(at: 6, by: 2)
        XCTAssertEqual(set.map { $0 }, [3, 4, 8, 9, 12])
    }
    func testANameOfParts() {
        var n = PersonNameComponents()
        (n.namePrefix, n.givenName, n.middleName, n.familyName, n.nameSuffix, n.nickname) = ("Dra.", "Ana", "Maria", "Souza", "Jr.", "Aninha")
        let all = [PersonNameComponentsFormatter.Style.short, .medium, .long, .abbreviated].map { PersonNameComponentsFormatter.localizedString(from: n, style: $0, options: []) }
        XCTAssertEqual(all, ["Aninha", "Ana Souza", "Dra. Ana Maria Souza Jr.", "AS"])
    }
}
