import XCTest

/// Letters with marks in the writings of the world: what one letter is, and what is found in a text.
final class SoughtTests: XCTestCase {
    private func cuts(_ s: String, _ o: NSString.EnumerationOptions) -> [String] {
        var out: [String] = []
        (s as NSString).enumerateSubstrings(in: NSRange(location: 0, length: s.utf16.count), options: o) { _, r, _, _ in out.append("\(r.location)+\(r.length)") }
        return out
    }
    private func found(_ n: String, _ s: String, _ o: String.CompareOptions = [], _ l: Locale? = Locale(identifier: "en_US")) -> String {
        s.range(of: n, options: o, range: nil, locale: l).map { let r = NSRange($0, in: s); return "\(r.location)+\(r.length)" } ?? "-"
    }

    func testWhatIsOneLetter() {
        // (word, composed characters, places of a caret, strokes of the delete key)
        let all: [(String, [String], [String], [String])] = [
            ("क्षत्रिय", ["0+3", "3+4", "7+1"], ["0+2", "2+1", "3+2", "5+2", "7+1"], (0..<8).map { "\($0)+1" }),
            ("தமிழ்", ["0+1", "1+2", "3+2"], ["0+1", "1+2", "3+2"], (0..<5).map { "\($0)+1" }),
            ("க்ஷ", ["0+3"], ["0+2", "2+1"], ["0+1", "1+1", "2+1"]),
            ("น้ำ", ["0+2", "2+1"], ["0+2", "2+1"], ["0+1", "1+1", "2+1"]),
            ("မြန်မာဘာသာ", ["0+2", "2+4", "6+2", "8+2"], ["0+2", "2+2", "4+2", "6+2", "8+2"], (0..<10).map { "\($0)+1" }),
            ("ខ្មែរ", ["0+4", "4+1"], ["0+2", "2+2", "4+1"], (0..<5).map { "\($0)+1" }),
            ("e\u{301}\u{302}", ["0+3"], ["0+3"], ["0+3"]),
            ("か\u{3099}", ["0+2"], ["0+2"], ["0+2"]),
            ("👨‍👩‍👧a", ["0+8", "8+1"], ["0+8", "8+1"], ["0+8", "8+1"]),
            ("x\r\ny", ["0+1", "1+1", "2+1", "3+1"], ["0+1", "1+1", "2+1", "3+1"], ["0+1", "1+1", "2+1", "3+1"]),
            ("a\u{200c}b", ["0+1", "1+1", "2+1"], ["0+1", "1+1", "2+1"], ["0+1", "1+1", "2+1"]),
        ]
        for (word, whole, caret, deleted) in all {
            XCTAssertEqual(cuts(word, .byComposedCharacterSequences), whole, word)
            XCTAssertEqual(cuts(word, .byCaretPositions), caret, word)
            XCTAssertEqual(cuts(word, .byDeletionClusters), deleted, word)
            XCTAssertEqual(cuts(word, [.byDeletionClusters, .reverse]), deleted.reversed(), word)
        }
        XCTAssertEqual(("क्षत्रिय" as NSString).rangeOfComposedCharacterSequence(at: 4), NSRange(location: 3, length: 4))
        XCTAssertEqual(("क्षत्रिय" as NSString).rangeOfComposedCharacterSequences(for: NSRange(location: 2, length: 2)), NSRange(location: 0, length: 7))
    }

    func testALanguageFindsLettersBelowTheirMarks() {
        // A vowel sign doesn't keep a letter from being found, a dot below it does; without regard to case that counts for nothing.
        XCTAssertEqual(found("क", "किताब"), "0+1")
        XCTAssertEqual(found("क", "किताब", [], nil), "-")
        XCTAssertEqual(found("क", "क़लम"), "-")
        XCTAssertEqual(found("क", "क़लम", .caseInsensitive), "0+2")
        XCTAssertEqual(found("\u{932}", "বাংলা"), "-", "the same letter of Hindi")
        XCTAssertEqual(found("ল", "বাংলা"), "3+1")
        XCTAssertEqual(found("ท", "ที่นี่"), "-")
        XCTAssertEqual(found("ท", "ที่นี่", .diacriticInsensitive), "0+1")
        XCTAssertEqual(found("ท", "ที่นี่", .diacriticInsensitive, nil), "0+3")
        XCTAssertEqual(found("كتاب", "كِتَاب"), "-")
        XCTAssertEqual(found("كتاب", "كِتَاب", .diacriticInsensitive), "0+6")
        XCTAssertEqual(found("שלום", "שָׁלוֹם", [.caseInsensitive, .diacriticInsensitive]), "0+7")
        XCTAssertEqual(found("احمد", "أحمد", .diacriticInsensitive), "-")
        XCTAssertTrue("שָׁלוֹם".localizedStandardContains("שלום"))
        XCTAssertTrue(("किताब" as NSString).contains("क"))
        XCTAssertFalse("किताब".contains("क"))
        XCTAssertFalse("🇧🇷".contains("🇧"))
        XCTAssertTrue(("🇧🇷" as NSString).contains("🇧"))
    }

    func testADigitIsFoundInEveryWriting() {
        XCTAssertEqual(found("12", "a ١٢٣"), "2+2")
        XCTAssertEqual(found("१२३", "123"), "0+3")
        XCTAssertEqual(found("12", "١٢٣", [], nil), "-")
        XCTAssertEqual(("१२३" as NSString).range(of: "2"), NSRange(location: 1, length: 1))
        XCTAssertEqual(found("2", "x²"), "-")
        XCTAssertEqual(found("2", "x²", .caseInsensitive), "1+1")
        XCTAssertEqual(found("1", "１"), "-")
        XCTAssertEqual(found("1", "①", .caseInsensitive), "0+1")
        XCTAssertEqual(found("1", "½", .caseInsensitive), "-")
        XCTAssertEqual(found("4", "Ⅳ", .caseInsensitive), "-")
    }

    func testANasalIsTheDotAboveTheLetterBefore() {
        XCTAssertEqual(found("हिंदी", "हिन्दी"), "0+6")
        XCTAssertEqual(found("हिन्दी", "हिंदी"), "0+5")
        XCTAssertEqual(found("हि", "हिन्दी"), "0+2")
        XCTAssertEqual(found("हि", "हिन्दी", .caseInsensitive), "-", "it would end before a nasal, which is one piece with what it goes with")
        XCTAssertEqual(found("संबंध", "सम्बन्ध", .caseInsensitive), "0+7")
        XCTAssertEqual(found("हिंदी", "हिन्दी", [], nil), "-")
    }

    func testCoreFoundationFindsADigitOfEveryWriting() {
        func find(_ n: String, _ s: String, _ o: CFStringCompareFlags) -> Int { CFStringFind(s as CFString, n as CFString, o).location }
        XCTAssertEqual(find("1", "١٢٣", []), -1)
        XCTAssertEqual(find("1", "١٢٣", .compareCaseInsensitive), 0)
        XCTAssertEqual(find("2", "x²", .compareCaseInsensitive), 1)
        XCTAssertEqual(find("كتاب", "كِتَاب", .compareCaseInsensitive), -1)
        XCTAssertEqual(find("كتاب", "كِتَاب", [.compareCaseInsensitive, .compareDiacriticInsensitive]), 0)
    }
}
