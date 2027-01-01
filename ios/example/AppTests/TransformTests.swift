import XCTest

/// Texts turned by the names of ICU's transforms, bytes of somebody else's, and texts in order.
final class TransformTests: XCTestCase {
    func slug(_ s: String) -> String? {
        s.applyingTransform(StringTransform("Any-Latin; Latin-ASCII; Lower"), reverse: false)?.components(separatedBy: CharacterSet.alphanumerics.inverted).filter { !$0.isEmpty }.joined(separator: "-")
    }

    func testSlugs() {
        XCTAssertEqual(slug("Crème brûlée: 3 Œufs!"), "creme-brulee-3-oeufs")
        XCTAssertEqual(slug("Straße in Łódź"), "strasse-in-lodz")
        XCTAssertEqual(slug("Москва"), "moskva")
        XCTAssertEqual(slug("Αθήνα"), "athena")
        XCTAssertEqual(slug("東京 ラーメン"), "dong-jing-ramen")
        XCTAssertEqual("São Paulo".applyingTransform(StringTransform("Latin-ASCII; Lower"), reverse: false), "sao paulo")
        XCTAssertEqual("Ångström".applyingTransform(StringTransform("NFD; [:Nonspacing Mark:] Remove; NFC"), reverse: false), "Angstrom")
    }

    func testBothWays() {
        XCTAssertEqual("привет".applyingTransform(StringTransform("Cyrillic-Latin"), reverse: false), "privet")
        XCTAssertEqual("privet".applyingTransform(.latinToCyrillic, reverse: false), "привет")
        XCTAssertEqual("привет".applyingTransform(.latinToCyrillic, reverse: true), "privet")
        XCTAssertEqual("sakura".applyingTransform(.latinToHiragana, reverse: false), "さくら")
        XCTAssertEqual("annyeong".applyingTransform(StringTransform("[aeiou] Upper"), reverse: false), "AnnyEOng")
        XCTAssertNil("a".applyingTransform(StringTransform("Latin-Nowhere"), reverse: false))
    }

    func testInPlace() {
        let s = NSMutableString(string: "xx Straße yy")
        var now = NSRange(location: 0, length: 0)
        XCTAssertTrue(s.applyTransform(StringTransform("Latin-ASCII; Upper"), reverse: false, range: NSRange(location: 3, length: 6), updatedRange: &now))
        XCTAssertEqual(s, "xx STRASSE yy")
        XCTAssertEqual(now, NSRange(location: 3, length: 7))
        XCTAssertFalse(s.applyTransform(StringTransform("Nope"), reverse: false, range: now, updatedRange: nil))
        XCTAssertTrue(CFStringTransform(s, nil, "Lower" as CFString, false))
        XCTAssertEqual(s, "xx strasse yy")
    }

    func testBytesOfSomebodyElse() {
        let at = UnsafeMutableRawPointer.allocate(byteCount: 64, alignment: 8)
        at.initializeMemory(as: UInt8.self, repeating: 7, count: 64)
        var gone = 0
        do {
            let all = Data(bytesNoCopy: at, count: 64, deallocator: .custom { p, n in XCTAssertEqual(p, at); XCTAssertEqual(n, 64); gone += 1; p.deallocate() })
            XCTAssertTrue(all.withUnsafeBytes { $0.baseAddress == UnsafeRawPointer(at) })
            let some = all[10..<20]
            XCTAssertTrue(some.withUnsafeBytes { $0.baseAddress == UnsafeRawPointer(at + 10) })
            var other = all
            other[0] = 9
            XCTAssertEqual([all[0], other[0], some[10]], [7, 9, 7])
            XCTAssertFalse(other.withUnsafeBytes { $0.baseAddress == UnsafeRawPointer(at) })
            XCTAssertEqual(gone, 0)
        }
        XCTAssertEqual(gone, 1)
    }

    func testInOrder() {
        func order(_ l: String, _ all: [String], _ o: String.CompareOptions = []) -> [String] { all.sorted { $0.compare($1, options: o, locale: Locale(identifier: l)) == .orderedAscending } }
        XCTAssertEqual(order("sv", ["ö", "å", "z", "ä", "a"]), ["a", "z", "å", "ä", "ö"])
        XCTAssertEqual(order("de", ["ö", "z", "ä", "a", "o"]), ["a", "ä", "o", "ö", "z"])
        XCTAssertEqual(order("cs", ["cz", "ch", "h", "i", "c"]), ["c", "cz", "h", "ch", "i"])
        XCTAssertEqual("I".compare("i", options: .caseInsensitive, locale: Locale(identifier: "tr")), .orderedAscending)
        XCTAssertEqual("I".compare("i", options: .caseInsensitive, locale: Locale(identifier: "en")), .orderedSame)
        XCTAssertEqual("Ny".compare("ny", options: [], locale: Locale(identifier: "hu")), .orderedDescending)
        XCTAssertEqual("é".compare("e", options: .diacriticInsensitive, locale: Locale(identifier: "fr")), .orderedSame)
    }
}
