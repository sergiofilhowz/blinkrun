import CoreText
import SwiftUI
import XCTest

/// How wide and high words are and where their letters stand, with the numbers that an iPhone gave.
@MainActor final class MeasureTests: XCTestCase {
    private let font = UIFont.systemFont(ofSize: 17), long = "The quick brown fox jumps over the lazy dog and runs away from it"
    private func text(_ s: String, _ set: (NSMutableParagraphStyle) -> Void = { _ in }) -> NSMutableAttributedString { let p = NSMutableParagraphStyle(); set(p); return NSMutableAttributedString(string: s, attributes: [.font: font, .paragraphStyle: p]) }
    private func wide(_ s: String, _ f: UIFont? = nil) -> CGFloat { (s as NSString).size(withAttributes: [.font: f ?? font]).width }
    private func fitting(_ v: some View, _ w: CGFloat) -> CGSize { UIHostingController(rootView: v.font(.system(size: 17))).sizeThatFits(in: CGSize(width: w, height: 1e4)) }
    /// The frames of paragraphs, and each of their lines with its units.
    private func pieces(_ t: NSAttributedString, _ w: CGFloat) -> (all: CGRect, kinds: [String], lines: [(NSRange, CGRect)]) {
        let k = NSTextContentStorage(), l = NSTextLayoutManager(), c = NSTextContainer(size: CGSize(width: w, height: 1e5))
        c.lineFragmentPadding = 0
        k.addTextLayoutManager(l)
        l.textContainer = c
        k.attributedString = t
        var kinds: [String] = [], lines: [(NSRange, CGRect)] = []
        l.enumerateTextLayoutFragments(from: nil, options: .ensuresLayout) { f in
            kinds.append("\(type(of: f.textElement!))")
            for x in f.textLineFragments { lines.append((x.characterRange, x.typographicBounds.offsetBy(dx: f.layoutFragmentFrame.minX, dy: f.layoutFragmentFrame.minY))) }
            return true
        }
        return (l.usageBoundsForTextContainer, kinds, lines)
    }

    /// Words whose blanks fill the room are as wide as it, and take the next pixel as soon as it is a hair more than a whole number of them.
    func testWordsThatFillTheirRoomEndOnAPixel() {
        struct Asks: Layout {
            let width: CGFloat, tell: (CGFloat) -> Void
            func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize { tell(subviews[0].sizeThatFits(ProposedViewSize(width: width, height: nil)).width); return .zero }
            func placeSubviews(in: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {}
        }
        for (room, width) in [(55, 55), (CGFloat(55).nextUp, 55 + 1 / 3), (200 / 3, 67), ((200 / 3 as CGFloat).nextDown, 200 / 3), (259 / 3, 259 / 3), (85, 85)] as [(CGFloat, CGFloat)] {
            var said: CGFloat = 0
            UIHostingController(rootView: Asks(width: room, tell: { said = $0 }) { Text("List all new or modified files") }).view.layoutIfNeeded()
            XCTAssertEqual(said, width, accuracy: 1e-9, "\(room)")
        }
    }
    func testALineThatIsCutEndsWhereTheDotsHaveRoom() {
        for (mode, w) in [(Text.TruncationMode.head, 97.0), (.tail, 88), (.middle, 94.67)] { XCTAssertEqual(fitting(Text(long).lineLimit(1).truncationMode(mode), 100).width, w, accuracy: 0.01) }
        let r = (long as NSString).boundingRect(with: CGSize(width: 100, height: 45), options: [.usesLineFragmentOrigin, .truncatesLastVisibleLine], attributes: [.font: font], context: nil)
        XCTAssertEqual(r.height, 40.57, accuracy: 0.01)
    }
    func testLettersShrinkByQuartersOfAPointAndComeNearer() {
        let t = Text("Sign in with your account").lineLimit(1)
        XCTAssertEqual(fitting(t.minimumScaleFactor(0.5), 150), CGSize(width: 147 + 2 / 3.0, height: 15))
        XCTAssertEqual(fitting(t.allowsTightening(true), 170).width, 165.33, accuracy: 0.01)
        XCTAssertEqual(fitting(t.allowsTightening(true), 180).width, 174.67, accuracy: 0.01)
    }
    /// One line too is set smaller where it is too high, and two are one where there is no room for both at their smallest. As a simulator says.
    func testWordsShrinkForTheirHeightToo() {
        func high(_ t: some View, _ w: CGFloat, _ h: CGFloat) -> String { let s = UIHostingController(rootView: t.font(.title2)).sizeThatFits(in: CGSize(width: w, height: h)); return String(format: "%.2fx%.2f", s.width, s.height) }
        let one = Text("Small enough to fit").lineLimit(1).minimumScaleFactor(0.5), two = Text("one\ntwo").minimumScaleFactor(0.5)
        XCTAssertEqual([30, 26.5, 24, 20.5, 19.5, 14, 5].map { high(one, 300, $0) }, ["177.00x26.33", "177.00x26.33", "163.33x24.00", "142.33x20.33", "137.67x19.67", "102.67x14.00", "98.67x13.33"])
        XCTAssertEqual(high(Text("Small enough to fit").lineLimit(1).minimumScaleFactor(0.1), 300, 0), "21.67x3.00")
        XCTAssertEqual([60, 52, 40, 30, 27].map { high(two, 300, $0) }, ["35.67x54.33", "34.33x52.00", "27.00x39.67", "21.00x29.67", "28.33x13.33"])
    }
    /// Letters come nearer to each other until the line fits, as they stand in pairs all the while. As a simulator says.
    func testASqueezedLineIsAsWideAsItsRoom() {
        let t = Text("A line that is squeezed a little").lineLimit(1).allowsTightening(true)
        for (room, wide) in [(222, 221.33), (220, 220), (218, 218), (216, 216), (214, 209), (206, 203.67), (202, 200), (198, 192.33)] as [(CGFloat, CGFloat)] { XCTAssertEqual(fitting(t, room).width, wide, accuracy: 0.01, "\(room)") }
        let sign = Text("Sign in with your account").lineLimit(1).allowsTightening(true)
        for (room, wide) in [(50, 46.33), (70, 63), (80, 79.67)] as [(CGFloat, CGFloat)] { XCTAssertEqual(fitting(sign, room).width, wide, accuracy: 0.01, "\(room)") }
        let b = UIButton(type: .system)
        b.setTitle("Accessibility", for: .normal)
        b.frame = CGRect(x: 0, y: 0, width: 200, height: 40)
        b.layoutIfNeeded()
        XCTAssertEqual(b.titleLabel?.frame.size, CGSize(width: 86, height: 18))
    }
    func testItemsOfAListStandBehindTheirMarks() {
        let one = NSTextList(markerFormat: .disc, options: 0), in2 = NSTextList(markerFormat: .circle, options: 0)
        let t = text("Before\n")
        t.append(text("First of the items in this list\nSecond\n") { $0.textLists = [one] })
        t.append(text("Deeper\n") { $0.textLists = [one, in2] })
        t.append(text("Third\n") { $0.textLists = [one] })
        t.append(text("After"))
        let p = pieces(t, 200)
        XCTAssertEqual(p.kinds, ["NSTextParagraph", "NSTextListElement", "NSTextListElement", "NSTextListElement", "NSTextListElement", "NSTextParagraph"])
        // The mark is between two tabs before the words.
        XCTAssertEqual(p.lines.map(\.0), [NSRange(location: 0, length: 7), NSRange(location: 0, length: 25), NSRange(location: 25, length: 10), NSRange(location: 0, length: 10), NSRange(location: 0, length: 10), NSRange(location: 0, length: 9), NSRange(location: 0, length: 5)])
        XCTAssertEqual(p.lines[1].1.maxX, 185.5, accuracy: 0.01)
        XCTAssertEqual(p.lines[2].1.minX, 36)
        XCTAssertEqual(p.lines[4].1.maxX, 127.75, accuracy: 0.01)
        XCTAssertEqual([1, 26, 27, 28].map { NSTextList(markerFormat: .lowercaseAlpha, options: 0).marker(forItemNumber: $0) }, ["a", "z", "a", "b"])
    }
    func testLinesOfAParagraphFillTheRoomButTheLast() {
        let p = pieces(text(long) { $0.alignment = .justified }, 200)
        XCTAssertEqual(p.lines.map { $0.1.width }, [200, 200, 162.76], accuracy: 0.01)
    }
    func testBlanksHaveTheirOwnWidths() {
        XCTAssertEqual(wide("a\u{2003}b") - wide("ab"), 17, accuracy: 0.5)
        XCTAssertEqual(wide("a\u{200B}b") - wide("a") - wide("b"), 0, accuracy: 0.01)
        XCTAssertEqual(fitting(Text(""), 100), CGSize(width: 0, height: 14))
    }
    func testACaretBetweenTwoDirectionsHasTwoPlaces() {
        let l = CTLineCreateWithAttributedString(NSAttributedString(string: "abc שלום def", attributes: [.font: font]))
        var other: CGFloat = 0
        func at(_ i: Int) -> CGFloat { CTLineGetOffsetForStringIndex(l, i, &other) }
        XCTAssertEqual(at(3), 28.04, accuracy: 0.01)
        let left = at(4), right = other
        XCTAssertEqual(left, 32.39, accuracy: 0.01)
        XCTAssertGreaterThan(right, left + 20)
        // Within the Hebrew word each place is further left.
        XCTAssertEqual([at(5), at(6), at(7)], [at(5), at(6), at(7)].sorted(by: >))
        XCTAssertEqual(CTLineGetStringIndexForPosition(l, CGPoint(x: right - 1, y: 0)), 4)
    }
    func testLettersOfEveryAlphabetStandByPairs() {
        // In the units of the font, which has 2048 of them.
        func nearer(_ a: String, _ b: String) -> Int { Int(((wide(a + b) - wide(a) - wide(b)) * 2048 / 17).rounded()) }
        XCTAssertEqual([nearer("Г", "А"), nearer("Г", "Д"), nearer("А", "Т"), nearer("Γ", "Α"), nearer("Α", "Τ")], [-200, -100, -150, -180, -150])
        XCTAssertEqual(nearer("Á", "V"), nearer("A", "V"))
        XCTAssertEqual(nearer("H", "H"), 0)
    }
    func testWordsAreCutByTheLanguageTheyAreIn() {
        let words = "Accessibility Verantwortung responsabilidad"
        func high(_ v: some View, _ w: CGFloat) -> CGFloat { UIHostingController(rootView: v).sizeThatFits(in: CGSize(width: w, height: 1e4)).height }
        let plain = Text(verbatim: words), german = plain.typesettingLanguage(Locale.Language(identifier: "de"))
        XCTAssertEqual(high(german, 80), 130.33, accuracy: 0.01)
        var a = AttributedString(words)
        a.languageIdentifier = "de"
        XCTAssertEqual(high(Text(a), 80), 130.33, accuracy: 0.01)
    }
    func testTheTitleOfAButtonIsCutInWordsAndCloseSet() {
        let b = UIButton(configuration: .plain())
        b.configuration?.contentInsets = .zero
        b.configuration?.title = "Accessibility internationalization responsibility"
        b.titleLabel?.numberOfLines = 0
        XCTAssertEqual(b.sizeThatFits(CGSize(width: 100, height: 1e4)).height, 100.33, accuracy: 0.01)
    }
    func testATextViewThatDoesntScrollIsAsHighAsItsLines() {
        let v = UITextView()
        v.font = font
        v.text = long
        v.isScrollEnabled = false
        func high(_ w: CGFloat) -> CGFloat { v.systemLayoutSizeFitting(CGSize(width: w, height: 0), withHorizontalFittingPriority: .required, verticalFittingPriority: .fittingSizeLevel).height }
        XCTAssertEqual(high(200), v.sizeThatFits(CGSize(width: 200, height: 1e4)).height)
        XCTAssertGreaterThan(high(100), high(200))
    }
    func testOnlyLinesThatFitInTheHeightCount() {
        let s = "Words that are too long for it" as NSString
        func box(_ w: CGFloat, _ o: NSStringDrawingOptions) -> CGRect { s.boundingRect(with: CGSize(width: w, height: 22), options: o, attributes: [.font: font], context: nil) }
        XCTAssertEqual([box(60, .usesLineFragmentOrigin).width, box(60, [.usesLineFragmentOrigin, .truncatesLastVisibleLine]).width, box(60, []).width, box(240, []).width], [49.07, 53.86, 60, 217.46], accuracy: 0.01)
        XCTAssertEqual(box(60, []).minY, -4.1, accuracy: 0.01)
    }
    func testTheDotsOfALineOfBothWaysStandWhereItsLettersWere() {
        let t = NSAttributedString(string: "abc שלום עולם def", attributes: [.font: font]), dots = CTLineCreateWithAttributedString(NSAttributedString(string: "\u{2026}", attributes: [.font: font]))
        let cut = CTLineCreateTruncatedLine(CTLineCreateWithAttributedString(t), 70, .end, dots)!, runs = CTLineGetGlyphRuns(cut) as! [CTRun]
        // What is cut off is Hebrew, so the dots are on the left of what stays of it.
        XCTAssertEqual(CTRunGetStringRange(runs[0]).location, 0)
        XCTAssertGreaterThan(runs.count, 2)
        XCTAssertFalse(CTRunGetStatus(runs.last!).isEmpty)
    }
    func testMarksOfMarkdownDontCountInValues() {
        let star = "*not*", to = "https://a.b/c?d=e&f"
        let marked = Text("a & b \\* **\(star)** ~~out~~ [it](\(to)) &amp;"), plain = Text(verbatim: "a & b * ") + Text(verbatim: "*not*").bold() + Text(verbatim: " ") + Text(verbatim: "out").strikethrough() + Text(verbatim: " it &")
        XCTAssertEqual(fitting(marked, 1000), fitting(plain, 1000))
    }
}
private func XCTAssertEqual(_ a: [CGFloat], _ b: [CGFloat], accuracy: CGFloat, file: StaticString = #filePath, line: UInt = #line) {
    XCTAssertEqual(a.count, b.count, file: file, line: line)
    for (x, y) in zip(a, b) { XCTAssertEqual(x, y, accuracy: accuracy, file: file, line: line) }
}
