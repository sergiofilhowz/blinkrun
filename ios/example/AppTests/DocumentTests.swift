import WebKit
import XCTest

/// Texts with looks out of HTML and RTF, and back into them.
final class DocumentTests: XCTestCase {
    private func html(_ s: String) throws -> NSAttributedString { try NSAttributedString(data: Data(s.utf8), options: [.documentType: NSAttributedString.DocumentType.html, .characterEncoding: String.Encoding.utf8.rawValue], documentAttributes: nil) }
    private func font(_ t: NSAttributedString, at word: String) -> UIFont? { t.attribute(.font, at: (t.string as NSString).range(of: word).location, effectiveRange: nil) as? UIFont }

    func testAPageBecomesParagraphs() throws {
        let t = try html("<h1>Title</h1>\n<p>One <b>two</b>\n   <i>three</i> &amp; caf&eacute;<br>four</p>\n<ul><li>a</li><li>b</li></ul>")
        XCTAssertEqual(t.string, "Title\nOne two three & café\u{2028}four\na\nb\n")
        XCTAssertEqual(font(t, at: "Title")?.pointSize, 24)
        XCTAssertEqual(font(t, at: "One")?.fontName, "TimesNewRomanPSMT")
        XCTAssertEqual(font(t, at: "two")?.fontName, "TimesNewRomanPS-BoldMT")
        XCTAssertEqual(font(t, at: "three")?.fontName, "TimesNewRomanPS-ItalicMT")
        let list = t.attribute(.paragraphStyle, at: t.length - 2, effectiveRange: nil) as? NSParagraphStyle
        XCTAssertEqual(list?.textLists.map(\.markerFormat), [.disc])
        XCTAssertEqual([list?.headIndent, list?.paragraphSpacing], [0, 0])
        XCTAssertEqual((t.attribute(.paragraphStyle, at: 0, effectiveRange: nil) as? NSParagraphStyle)?.paragraphSpacing, 16.078125)
        XCTAssertEqual((t.attribute(.paragraphStyle, at: 7, effectiveRange: nil) as? NSParagraphStyle)?.paragraphSpacing, 12)
    }
    /// As a simulator says.
    func testWhatIsEmptyAndWhatIsBrokenOnAPage() throws {
        for (page, text) in [("One<br>Two<br/>", "One\nTwo\n"), ("a</p>b", "a\n\nb"), ("<p></p><p>x</p>", "\nx\n"), ("<p>x<br></p><p>y</p>", "x\u{2028}\ny\n"), ("  <p> x </p>  <p> y </p> ", "x \ny \n"), ("before<hr>after", "before\n\nafter"), ("<q>quote</q>", "\u{201C}quote\u{201D}"), ("<img src=\"none.png\" width=\"20\">after", "after")] {
            XCTAssertEqual(try html(page).string, text, page)
        }
        let t = try html("x<sub>2</sub> <a href=\"https://example.com\">l</a> <span style=\"color: rgba(255, 0, 0, 0.5); letter-spacing: 3px\">c</span>")
        XCTAssertEqual(t.attribute(.init("NSSuperScript"), at: 1, effectiveRange: nil) as? Int, -1)
        XCTAssertEqual(font(t, at: "2")?.pointSize, 10)
        XCTAssertEqual((t.attribute(.link, at: 3, effectiveRange: nil) as? URL)?.absoluteString, "https://example.com/")
        XCTAssertEqual(t.attribute(.kern, at: 5, effectiveRange: nil) as? Double, 0)
        XCTAssertEqual((t.attribute(.foregroundColor, at: 5, effectiveRange: nil) as? UIColor)?.cgColor.alpha ?? 0, 128.0 / 255, accuracy: 1e-6)
        // Words after a list that is the first thing in an element are of that list too.
        XCTAssertEqual((try html("<ul><li>One</li></ul>after").attribute(.paragraphStyle, at: 5, effectiveRange: nil) as? NSParagraphStyle)?.textLists.count, 1)
        XCTAssertEqual((try html("before<ul><li>One</li></ul>after").attribute(.paragraphStyle, at: 12, effectiveRange: nil) as? NSParagraphStyle)?.textLists.count, 0)
    }
    /// Only what was said is there, and a list is kept with what numbers it.
    func testRichTextSaysNoMoreThanWasSaid() throws {
        func rtf(_ s: String) throws -> NSAttributedString { try NSAttributedString(data: Data(s.utf8), options: [.documentType: NSAttributedString.DocumentType.rtf], documentAttributes: nil) }
        XCTAssertTrue(try rtf("{\\rtf1 plain}").attributes(at: 0, effectiveRange: nil).isEmpty)
        let p = try rtf("{\\rtf1\\ansi\\pard\\qj\\li720\\ri360\\fi-360\\sl480\\slmult1 both}").attribute(.paragraphStyle, at: 0, effectiveRange: nil) as? NSParagraphStyle
        XCTAssertEqual([p?.headIndent, p?.firstLineHeadIndent, p?.tailIndent, p?.lineHeightMultiple, p?.defaultTabInterval], [36, 18, 414, 2, 36])
        for (s, code) in [("not rtf", CocoaError.Code.fileReadUnknown), ("{\\rtf1 open", .fileReadCorruptFile)] { XCTAssertThrowsError(try rtf(s)) { XCTAssertEqual(($0 as? CocoaError)?.code, code) } }
        let style = NSMutableParagraphStyle()
        style.textLists = [NSTextList(markerFormat: .decimal, options: 0)]
        let t = NSAttributedString(string: "One\nTwo\n", attributes: [.font: UIFont(name: "Helvetica", size: 12)!, .paragraphStyle: style]), d = try t.data(from: NSRange(location: 0, length: t.length), documentAttributes: [.documentType: NSAttributedString.DocumentType.rtf])
        XCTAssertTrue(String(decoding: d, as: UTF8.self).contains("{\\listtext\t1\t}One\\\n{\\listtext\t2\t}Two\\\n}"))
        let back = try rtf(String(decoding: d, as: UTF8.self))
        XCTAssertEqual(back.string, t.string)
        XCTAssertEqual((back.attribute(.paragraphStyle, at: 5, effectiveRange: nil) as? NSParagraphStyle)?.textLists.map(\.markerFormat), [.decimal])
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

    func testLinesOfAnItemAndOtherThingsOfPages() throws {
        func style(_ t: NSAttributedString, _ i: Int = 0) -> NSParagraphStyle? { t.attribute(.paragraphStyle, at: i, effectiveRange: nil) as? NSParagraphStyle }
        XCTAssertEqual(try html("<ul><li><p>One</p></li><li><div>Two</div></li><li>a<br>b</li></ul>").string, "One\u{2028}\nTwo\u{2028}\na\u{2028}b\n")
        // Parts of a table without the table are nothing.
        XCTAssertEqual(try html("<td>a<br>b</td>").string, "a\nb")
        XCTAssertEqual(style(try html("<ul></ul>x"), 1)?.textLists.count, 0)
        XCTAssertEqual(style(try html("<p style=\"margin-left: 10px; text-indent: 20px\">a</p>"))?.firstLineHeadIndent, 30)
        XCTAssertEqual(style(try html("<p style=\"text-indent: -20px; margin-left: 20px\">a</p>"))?.firstLineHeadIndent, 0)
        let some = try html("<p style=\"font: -apple-system-body\">a <b>b</b></p><p style=\"font: -apple-system-headline\">c</p>")
        XCTAssertEqual(["a", "b", "c"].map { font(some, at: $0)?.fontName }, [".SFUI-Regular", ".SFUI-Semibold", ".SFUI-Semibold"])
        XCTAssertEqual(font(some, at: "c")?.pointSize, 17)
        XCTAssertEqual(font(try html("<p style=\"font-family: Georgia; font-weight: 500\">a</p>"), at: "a")?.fontName, "Georgia")
        let quoted = try html("<blockquote>q</blockquote>after")
        XCTAssertNotNil(quoted.attribute(.presentationIntentAttributeName, at: 1, effectiveRange: nil))
        XCTAssertNil(quoted.attribute(.presentationIntentAttributeName, at: 2, effectiveRange: nil))
    }
    /// A picture is the file of its attachment, which shows it though it has no image.
    @MainActor func testAPictureOfAPageIsAFile() throws {
        let data = UIGraphicsImageRenderer(size: CGSize(width: 2, height: 2), format: { let f = UIGraphicsImageRendererFormat(); f.scale = 1; return f }()).pngData { $0.fill(CGRect(x: 0, y: 0, width: 2, height: 2)) }
        let t = try html("<img src=\"data:image/png;base64,\(data.base64EncodedString())\">"), a = try XCTUnwrap(t.attribute(.attachment, at: 0, effectiveRange: nil) as? NSTextAttachment)
        XCTAssertNil(a.image)
        XCTAssertNil(a.contents)
        XCTAssertEqual(a.fileWrapper?.preferredFilename, "unknown.png")
        XCTAssertEqual(a.fileWrapper?.regularFileContents, data)
        XCTAssertEqual(a.image(forBounds: a.bounds, textContainer: nil, characterIndex: 0)?.size, CGSize(width: 2, height: 2))
    }
    /// As old Macs had it where nothing else is said, and by its first letters whatever is said.
    func testPlainWordsAreWrittenAndRead() throws {
        func bytes(_ s: String) throws -> [UInt8] { Array(try NSAttributedString(string: s).data(from: NSRange(location: 0, length: s.utf16.count), documentAttributes: [.documentType: NSAttributedString.DocumentType.plain])) }
        XCTAssertEqual(try bytes("é€"), [0x8E, 0xDB])
        XCTAssertThrowsError(try bytes("漢"))
        func read(_ d: [UInt8], _ o: [NSAttributedString.DocumentReadingOptionKey: Any] = [:]) throws -> String { try NSAttributedString(data: Data(d), options: o, documentAttributes: nil).string }
        XCTAssertEqual(try read([0xE9, 0x41]), "ÈA")
        XCTAssertEqual(try read([0xEF, 0xBB, 0xBF, 0x41]), "A")
        let utf8: [NSAttributedString.DocumentReadingOptionKey: Any] = [.characterEncoding: String.Encoding.utf8.rawValue]
        XCTAssertEqual(try read([0xFF, 0xFE, 0xE9, 0x00, 0x22, 0x6F], utf8), "é漢")
        XCTAssertThrowsError(try read([0xE9, 0x41], utf8)) { XCTAssertEqual($0.localizedDescription, "The file couldn’t be opened using text encoding Unicode (UTF-8).") }
    }
    func testWhatIsWrittenSaysHowLettersAreDrawn() throws {
        let t = NSMutableAttributedString(string: "end ", attributes: [.font: UIFont(name: "Courier", size: 13.5)!, .strokeWidth: 3, .underlineStyle: 2])
        t.append(NSAttributedString(string: "\nlast", attributes: [.font: UIFont(name: "Times New Roman", size: 12)!, .foregroundColor: UIColor(red: 0.2, green: 0.4, blue: 0.6, alpha: 0.5)]))
        func write(_ k: NSAttributedString.DocumentType) throws -> String { String(decoding: try t.data(from: NSRange(location: 0, length: t.length), documentAttributes: [.documentType: k]), as: UTF8.self) }
        let page = try write(.html), rich = try write(.rtf)
        for s in ["end<span class=\"Apple-converted-space\">\u{A0}</span>", "color: rgba(0, 0, 0, 0); -webkit-text-stroke: 0.405px #000000", "font: 12.0px 'Times New Roman'; color: #336699; color: rgba(51, 102, 153, 0.5)}"] { XCTAssertTrue(page.contains(s), s) }
        for s in ["\\ulth \\ulc0 \\outl\\strokewidth60 \\strokec0 end ", "\\cssrgb\\c20000\\c40000\\c60000\\c50000;"] { XCTAssertTrue(rich.contains(s), s) }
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
