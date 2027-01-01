import XCTest

/// Texts in other letters, by ICU's names: each answer is what an iPhone gives, with what ICU does not mean to do as well.
final class WritingTests: XCTestCase {
    private func turned(_ s: String, _ name: String, _ reverse: Bool = false) -> String? { s.applyingTransform(StringTransform(name), reverse: reverse) }

    func testAConstantHasItsOwnName() {
        XCTAssertEqual(StringTransform.toLatin.rawValue, ")kCFStringTransformToLatin")
        // The constant leaves ASCII alone, the name of ICU's does not.
        XCTAssertEqual("aé".applyingTransform(.toXMLHex, reverse: false), "a&#xE9;")
        XCTAssertEqual(turned("aé", "Any-Hex/XML"), "&#x61;&#xE9;")
    }
    func testANameIsFoundByItsWriting() {
        XCTAssertEqual(turned("Привет", "ru-Latn"), "Privet")
        XCTAssertEqual(turned("Privet", "Latin-Cyrillic/BGN"), "Привет")
        XCTAssertEqual(turned("ψυχή", "Any-el", true), "psychí̱")
        XCTAssertEqual(turned("ψυχή", "Any-Cyrillic"), "ψυχή")
        XCTAssertEqual(turned("Привет", "Any-Latin", true), "Привет")
        for n in ["Any-Latin/BGN", "Any-ru_Latn", "Any-Han", "Any-Hex/Plain", "Nope"] { XCTAssertNil(turned("a", n), n) }
    }
    func testTheFirstFilterIsForAll() {
        XCTAssertEqual(turned("A, B", "[:P:] Remove; Lower"), "A B")
        XCTAssertEqual(turned("A, B", "[:^ccc=0:] Remove; Lower"), "A, B")
        XCTAssertEqual(turned("é שָׁ", "[:Latin:] NFD; [:Nonspacing Mark:] Remove; NFC"), "e שָׁ")
        XCTAssertEqual(turned("ﬁ שָׁ", "Hebrew-Latin"), "ﬁ şá̌")
    }
    func testRowsOfRulesBackwards() {
        XCTAssertEqual(turned("ㄇㄢ ㄅㄞˊ", "Bopomofo-Latin"), "man1 bai2")
        XCTAssertEqual(turned("ab 12", "Spacedhan-Han"), "ａｂ　１２")
        XCTAssertEqual(turned("jumps;", "Latin-Ethiopic/SERA"), "ጁምፕስ፤")
    }
    func testWhatIsADiacritic() {
        XCTAssertEqual("é ñ ά й".applyingTransform(.stripDiacritics, reverse: false), "e n α и")
        for s in ["नमस्ते", "สวัสดี", "ガパ", "أ آ"] { XCTAssertEqual(s.applyingTransform(.stripDiacritics, reverse: false), s) }
        XCTAssertEqual(turned("a\u{301}\u{323}", "FCD")?.unicodeScalars.map { $0.value }, [0x61, 0x323, 0x301])
        XCTAssertEqual(turned("a\u{323}\u{30a} \u{e9}", "FCC")?.unicodeScalars.map { $0.value }, [0x1ea1, 0x30a, 0x20, 0xe9])
        XCTAssertEqual(turned("Ψυχή", "el-Upper"), "ΨΥΧΗ")
    }
}
