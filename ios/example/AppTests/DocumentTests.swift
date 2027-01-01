import WebKit
import XCTest

/// Texts with looks out of HTML and RTF, and back into them.
final class DocumentTests: XCTestCase {
    private func html(_ s: String) throws -> NSAttributedString { try NSAttributedString(data: Data(s.utf8), options: [.documentType: NSAttributedString.DocumentType.html, .characterEncoding: String.Encoding.utf8.rawValue], documentAttributes: nil) }
    private func font(_ t: NSAttributedString, at word: String) -> UIFont? { t.attribute(.font, at: (t.string as NSString).range(of: word).location, effectiveRange: nil) as? UIFont }

    func testAPageBecomesParagraphs() throws {
        let t = try html("<h1>Title</h1>\n<p>One <b>two</b>\n   <i>three</i> &amp; caf&eacute;<br>four</p>\n<ul><li>a</li><li>b</li></ul>")
        XCTAssertEqual(t.string, "Title\nOne two three & café\u{2028}four\n\t•\ta\n\t•\tb\n")
        XCTAssertEqual(font(t, at: "Title")?.pointSize, 24)
        XCTAssertEqual(font(t, at: "One")?.fontName, "TimesNewRomanPSMT")
        XCTAssertEqual(font(t, at: "two")?.fontName, "TimesNewRomanPS-BoldMT")
        XCTAssertEqual(font(t, at: "three")?.fontName, "TimesNewRomanPS-ItalicMT")
        let list = t.attribute(.paragraphStyle, at: t.length - 2, effectiveRange: nil) as? NSParagraphStyle
        XCTAssertEqual(list?.textLists.map(\.markerFormat), [.disc])
        XCTAssertEqual(list?.headIndent, 36)
    }

    func testSheetsSayHowItLooks() throws {
        let t = try html("<style>p { color: #ff0000; font: bold 20px Helvetica } p.a b, #c { color: rgb(0, 0, 255) }</style><p>red</p><p class=\"a\">and <b>blue</b> <a href=\"https://example.com/a?b=1&amp;c=2\">link</a></p><p id=\"c\" style=\"font-size: 10px; text-align: center\">small</p>")
        func ink(_ w: String) -> UIColor? { t.attribute(.foregroundColor, at: (t.string as NSString).range(of: w).location, effectiveRange: nil) as? UIColor }
        func parts(_ c: UIColor?) -> [CGFloat] { var (r, g, b, a): (CGFloat, CGFloat, CGFloat, CGFloat) = (0, 0, 0, 0); c?.getRed(&r, green: &g, blue: &b, alpha: &a); return [r, g, b] }
        XCTAssertEqual(parts(ink("red")), [1, 0, 0])
        XCTAssertEqual(parts(ink("blue")), [0, 0, 1])
        XCTAssertEqual(parts(ink("small")), [0, 0, 1])
        XCTAssertEqual(font(t, at: "red")?.fontName, "Helvetica-Bold")
        XCTAssertEqual(font(t, at: "red")?.pointSize, 20)
        XCTAssertEqual(font(t, at: "small")?.pointSize, 10)
        let at = (t.string as NSString).range(of: "link").location
        XCTAssertEqual(t.attribute(.link, at: at, effectiveRange: nil) as? URL, URL(string: "https://example.com/a?b=1&c=2"))
        XCTAssertEqual((t.attribute(.paragraphStyle, at: t.length - 1, effectiveRange: nil) as? NSParagraphStyle)?.alignment, .center)
    }

    func testRichTextIsReadAndWritten() throws {
        let p = NSMutableParagraphStyle()
        (p.alignment, p.headIndent, p.paragraphSpacing) = (.right, 20, 8)
        let t = NSMutableAttributedString(string: "Plain café 漢字 {x} ", attributes: [.font: UIFont(name: "Helvetica", size: 14)!, .paragraphStyle: p])
        t.append(NSAttributedString(string: "bold", attributes: [.font: UIFont(name: "Georgia-Bold", size: 18)!, .foregroundColor: UIColor(red: 1, green: 0, blue: 0, alpha: 1), .underlineStyle: 1, .paragraphStyle: p]))
        t.append(NSAttributedString(string: " link", attributes: [.font: UIFont(name: "Helvetica", size: 14)!, .link: URL(string: "https://example.com")!, .paragraphStyle: p]))
        let d = try t.data(from: NSRange(location: 0, length: t.length), documentAttributes: [.documentType: NSAttributedString.DocumentType.rtf])
        XCTAssertTrue(String(decoding: d, as: UTF8.self).hasPrefix("{\\rtf1\\ansi"))
        var known: NSDictionary?
        let again = try NSAttributedString(data: d, options: [:], documentAttributes: &known)
        XCTAssertEqual(known?["DocumentType"] as? String, NSAttributedString.DocumentType.rtf.rawValue)
        XCTAssertEqual(again.string, t.string)
        XCTAssertEqual(font(again, at: "Plain"), font(t, at: "Plain"))
        XCTAssertEqual(font(again, at: "bold"), font(t, at: "bold"))
        let at = (t.string as NSString).range(of: "bold").location, style = again.attribute(.paragraphStyle, at: at, effectiveRange: nil) as? NSParagraphStyle
        XCTAssertEqual(again.attribute(.underlineStyle, at: at, effectiveRange: nil) as? Int, 1)
        XCTAssertEqual([style?.headIndent, style?.paragraphSpacing], [20, 8])
        XCTAssertEqual(style?.alignment, .right)
        XCTAssertEqual(again.attribute(.link, at: again.length - 1, effectiveRange: nil) as? URL, URL(string: "https://example.com"))
        XCTAssertNil(again.attribute(.link, at: 0, effectiveRange: nil))
    }

    func testAPageIsWritten() throws {
        let t = NSMutableAttributedString(string: "a < b\n", attributes: [.font: UIFont(name: "Helvetica", size: 12)!])
        t.append(NSAttributedString(string: "bold", attributes: [.font: UIFont(name: "Helvetica-Bold", size: 12)!]))
        let s = String(decoding: try t.data(from: NSRange(location: 0, length: t.length), documentAttributes: [.documentType: NSAttributedString.DocumentType.html]), as: UTF8.self)
        XCTAssertTrue(s.hasPrefix("<!DOCTYPE html"))
        XCTAssertTrue(s.contains("a &lt; b"))
        XCTAssertEqual(try html(s).string, "a < b\nbold\n")
    }

    @MainActor func testWebKitReadsAPageToo() async throws {
        let (t, known) = try await NSAttributedString.fromHTML("<b>x</b>")
        XCTAssertEqual(t.string, "x")
        XCTAssertEqual(known[.documentType] as? String, NSAttributedString.DocumentType.html.rawValue)
    }

    func testFilesAreHeldInFolders() throws {
        let f = FileWrapper(directoryWithFileWrappers: [:]), at = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        XCTAssertEqual(f.addRegularFile(withContents: Data("one".utf8), preferredFilename: "a.txt"), "a.txt")
        XCTAssertNotEqual(f.addRegularFile(withContents: Data("two".utf8), preferredFilename: "a.txt"), "a.txt")
        try f.write(to: at, options: .atomic, originalContentsURL: nil)
        let back = try FileWrapper(url: at)
        XCTAssertTrue(back.isDirectory)
        XCTAssertEqual(back.fileWrappers?.count, 2)
        XCTAssertEqual(back.fileWrappers?["a.txt"]?.regularFileContents, Data("one".utf8))
        try FileManager.default.removeItem(at: at)
    }
}
