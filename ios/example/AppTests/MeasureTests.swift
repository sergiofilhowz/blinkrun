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
