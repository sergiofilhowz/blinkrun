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
    /// How wide and high what is in a text view and a label 190 wide is, and where the older layout has its lines.
    @MainActor private func laid(_ page: String) throws -> (view: CGSize, label: CGSize, lines: [CGRect], extra: CGRect, used: CGRect) {
        let t = try html(page), v = UITextView(frame: CGRect(x: 0, y: 0, width: 190, height: 300)), l = UILabel(), room = CGSize(width: 190, height: 1e4)
        v.attributedText = t
        l.numberOfLines = 0
        l.attributedText = t
        let size = v.sizeThatFits(room)
        XCTAssertNil(v.textLayoutManager)
        var lines: [CGRect] = []
        v.layoutManager.enumerateLineFragments(forGlyphRange: NSRange(location: 0, length: v.layoutManager.numberOfGlyphs)) { r, _, _, _, _ in lines.append(r) }
        return (size, l.sizeThatFits(room), lines, v.layoutManager.extraLineFragmentRect, v.layoutManager.usedRect(for: v.textContainer))
    }
    @MainActor private func check(_ page: String, view: (CGFloat, CGFloat), label: (CGFloat, CGFloat), _ lines: [[CGFloat]], extra: CGFloat, used: [CGFloat], line: UInt = #line) throws {
        let a = try laid(page)
        func same(_ r: CGRect, _ o: [CGFloat]) { for (x, y) in zip([r.minX, r.minY, r.width, r.height], o) { XCTAssertEqual(x, y, accuracy: 0.011, "\(page) \(r)", line: line) } }
        same(CGRect(origin: .zero, size: a.view), [0, 0, view.0, view.1])
        same(CGRect(origin: .zero, size: a.label), [0, 0, label.0, label.1])
        XCTAssertEqual(a.lines.count, lines.count, line: line)
        for (r, o) in zip(a.lines, lines) { same(r, o) }
        same(a.extra, [0, extra, 190, 13.799])
        same(a.used, used)
    }
    /// A table of a page is one in a text view: its columns are as wide as their widest cell, and what follows goes on under its last words.
    @MainActor func testATableHasColumnsAndRows() throws {
        try check("<table border=\"1\"><tr><td><p>One</p><p>Two</p></td><td>side</td><td valign=\"top\">top</td><td valign=\"bottom\">low</td></tr></table><p>after</p>", view: (108, 99.333), label: (102, 84.333), [[4, 4, 32, 25.799], [4, 29.799, 32, 25.799], [32, 16.899, 30, 13.799], [58, 4, 26, 13.799], [80, 29.799, 28, 13.799], [0, 43.598, 190, 25.799]], extra: 69.396, used: [0, 0, 108, 83.195])
        try check("<p>before</p><table border=\"3\" cellspacing=\"6\" cellpadding=\"2\"><tr><td>a</td><td>b</td></tr><tr><td>c</td></tr></table>", view: (47, 110.333), label: (42, 92.333), [[0, 0, 190, 25.799], [9, 34.799, 16, 13.799], [27, 34.799, 16, 13.799], [9, 60.598, 16, 13.799]], extra: 80.396, used: [0, 0, 47, 94.195])
        try check("<table style=\"margin: 10px 20px; border: 2px dashed blue; padding: 5px\"><tr><td style=\"padding: 1px 2px 3px 4px; border-left: 3px solid red\">words</td></tr></table><p>after</p>", view: (100, 88.667), label: (95, 75), [[35, 19, 40, 13.799], [0, 32.799, 190, 25.799]], extra: 58.598, used: [0, 0, 100, 72.396])
        // Half of a border that cells share is outside.
        try check("<style>table { border-collapse: collapse } td, th { border: 1px solid #c00; padding: 6px }</style><table><tr><th>Name</th><th>Size</th></tr><tr><td>One thing</td><td>12</td></tr></table><p>after</p>", view: (100.667, 103), label: (95.667, 91.333), [[7, 7, 58, 13.799], [68, 7, 31, 13.799], [7, 33.799, 58, 13.799], [68, 33.799, 31, 13.799], [0, 47.598, 190, 25.799]], extra: 73.396, used: [0, 0.5, 100.5, 86.695])
    }
    @MainActor func testCellsGoOverOthers() throws {
        try check("<table border=\"1\"><tr><td colspan=\"2\">across both of them</td></tr><tr><td>a</td><td>b</td></tr></table>", view: (108.333, 70.667), label: (103, 53), [[4, 4, 105, 13.799], [4, 23.799, 53, 13.799], [53, 23.799, 56, 13.799]], extra: 40.598, used: [0, 0, 108.312, 54.396])
        try check("<table border=\"1\"><tr><td rowspan=\"2\">down</td><td>a</td></tr><tr><td>b</td></tr></table><p>after</p>", view: (53, 93.333), label: (47, 78.333), [[4, 13.899, 37, 13.799], [37, 4, 16, 13.799], [37, 23.799, 16, 13.799], [0, 37.598, 190, 25.799]], extra: 63.396, used: [0, 0, 53, 77.195])
        try check("<table border=\"1\"><tr><td>out<table border=\"1\"><tr><td>in</td><td>side</td></tr></table></td><td>last</td></tr></table>", view: (81.667, 68.667), label: (76, 51), [[4, 4, 55, 13.799], [8, 21.799, 20, 13.799], [24, 21.799, 30, 13.799], [55, 12.899, 27, 13.799]], extra: 38.598, used: [0, 0, 81.664, 52.396])
    }
    /// Where there is no room all columns get narrower, and their words go on in more lines.
    @MainActor func testATableGetsNarrower() throws {
        let a = try laid("<table border=\"1\"><tr><td>A first cell with many words in it, more than there is room for</td><td>and a second one that has some of its own too</td></tr></table><p>after</p>")
        XCTAssertEqual(a.lines.map { $0.minX }, [4, 4, 4, 4, 105, 105, 105, 105, 0])
        XCTAssertEqual(a.lines[0].width, 105, accuracy: 0.01)
        XCTAssertEqual(a.lines[4].width, 80, accuracy: 0.01)
        XCTAssertEqual(a.view.height, 115, accuracy: 0.01)
        XCTAssertEqual(a.label.width, 189, accuracy: 0.01)
    }
    /// A table is one in a page, in RTF and in an archive that are written of it.
    @MainActor func testATableIsWrittenAndReadAgain() throws {
        let page = "<table border=\"1\"><tr><td>a<table><tr><td>in</td></tr></table></td><td bgcolor=\"#eeeeff\">b</td></tr><tr><td colspan=\"2\">over both</td></tr></table><p>after</p>"
        let t = try html(page), all = NSRange(location: 0, length: t.length)
        func places(_ t: NSAttributedString) -> [CGRect] {
            let v = UITextView(frame: CGRect(x: 0, y: 0, width: 190, height: 300))
            v.attributedText = t
            var found: [CGRect] = []
            v.layoutManager.enumerateLineFragments(forGlyphRange: NSRange(location: 0, length: t.length)) { r, _, _, _, _ in found.append(r) }
            return found
        }
        let first = places(t)
        XCTAssertGreaterThan(first[2].minX, first[1].minX)
        let rtf = try t.data(from: all, documentAttributes: [.documentType: NSAttributedString.DocumentType.rtf]), words = String(decoding: rtf, as: UTF8.self)
        XCTAssertTrue(words.contains("\\cf2 \\strokec2 in\\nestcell \\lastrow\\nestrow\\cell \n"), words)
        XCTAssertTrue(words.contains("over both\\cell \n\\pard\\intbl\\itap1\\cell \\lastrow\\row\n"), words)
        let again = try NSAttributedString(data: rtf, options: [.documentType: NSAttributedString.DocumentType.rtf], documentAttributes: nil)
        XCTAssertEqual(again.string, t.string)
        for (a, b) in zip(places(again), first) { XCTAssertEqual(a.minX, b.minX, accuracy: 0.01); XCTAssertEqual(a.minY, b.minY, accuracy: 0.01); XCTAssertEqual(a.width, b.width, accuracy: 0.01) }
        let written = String(decoding: try t.data(from: all, documentAttributes: [.documentType: NSAttributedString.DocumentType.html]), as: UTF8.self)
        XCTAssertTrue(written.contains("<td colspan=\"2\" valign=\"middle\" class=\"td4\">\n<p class=\"p1\"><span class=\"s1\">over both</span></p>\n</td>\n</tr>\n</tbody>\n</table>\n"), written)
        let kept = try XCTUnwrap(NSKeyedUnarchiver.unarchivedObject(ofClass: NSAttributedString.self, from: NSKeyedArchiver.archivedData(withRootObject: t, requiringSecureCoding: true)))
        XCTAssertEqual(places(kept), first)
    }
    /// What RTF says of widths and borders isn't read where no cell says how wide it wants to be.
    @MainActor func testRowsOfRtfAreATable() throws {
        let s = "{\\rtf1\\ansi{\\fonttbl\\f0 Times New Roman;}\\f0\\fs24 before\\par\\trowd\\trgaph108\\cellx2000\\cellx5000\\pard\\intbl one\\cell two\\cell\\row\\trowd\\cellx2000\\cellx5000\\pard\\intbl three\\cell four\\par five\\cell\\row\\pard after\\par}"
        let t = try NSAttributedString(data: Data(s.utf8), options: [.documentType: NSAttributedString.DocumentType.rtf], documentAttributes: nil)
        XCTAssertEqual(t.string, "before\none\ntwo\nthree\nfour\nfive\nafter\n")
        let v = UITextView(frame: CGRect(x: 0, y: 0, width: 190, height: 300))
        v.attributedText = t
        var found: [CGRect] = []
        v.layoutManager.enumerateLineFragments(forGlyphRange: NSRange(location: 0, length: t.length)) { r, _, _, _, _ in found.append(r) }
        for (a, b) in zip(found, [(0, 0, 190), (6, 14.799, 89), (96, 14.799, 89), (6, 36.497, 89), (96, 29.598, 89), (96, 43.396, 89), (0, 57.195, 190)] as [(CGFloat, CGFloat, CGFloat)]) {
            XCTAssertEqual(a.minX, b.0, accuracy: 0.01)
            XCTAssertEqual(a.minY, b.1, accuracy: 0.01)
            XCTAssertEqual(a.width, b.2, accuracy: 0.01)
        }
    }
    /// The ground and the borders are seen in a text view, and words in a cell have no ground of their own.
    @MainActor func testATableIsDrawn() throws {
        let t = try html("<table border=\"2\" cellspacing=\"0\" cellpadding=\"4\" style=\"border-color: #00f\"><tr><td bgcolor=\"#ff0000\" style=\"border: 0\">cell</td></tr></table>")
        XCTAssertNil(t.attribute(.backgroundColor, at: 0, effectiveRange: nil))
        let v = UITextView(frame: CGRect(x: 0, y: 0, width: 80, height: 60))
        (v.attributedText, v.textContainerInset, v.backgroundColor) = (t, .zero, .white)
        let f = UIGraphicsImageRendererFormat()
        f.scale = 1
        let image = try XCTUnwrap(UIGraphicsImageRenderer(size: v.bounds.size, format: f).image { _ in v.drawHierarchy(in: v.bounds, afterScreenUpdates: true) }.cgImage)
        let bytes = try XCTUnwrap(image.dataProvider?.data as Data?), isBlueFirst = image.bitmapInfo.contains(.byteOrder32Little)
        func ink(_ x: Int, _ y: Int) -> [UInt8] { let i = y * image.bytesPerRow + x * 4, p = Array(bytes[i..<i + 3]); return isBlueFirst ? p.reversed() : p }
        XCTAssertEqual(ink(6, 10), [0, 0, 255])
        XCTAssertEqual(ink(9, 4), [255, 0, 0])
        XCTAssertEqual(ink(70, 10), [255, 255, 255])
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
