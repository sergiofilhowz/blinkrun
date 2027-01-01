import CoreText
import SwiftUI
import UIKit
import XCTest

private struct Marked: TextAttribute { var name = "" }
/// Keeps what it was given, and draws a box behind what is marked and the letters half a line lower.
private struct Listening: TextRenderer {
    final class Heard { var layout: Text.Layout? }
    let heard: Heard
    var low: CGFloat = 0
    var displayPadding: EdgeInsets { EdgeInsets(top: 0, leading: 0, bottom: low, trailing: 0) }
    func draw(layout: Text.Layout, in ctx: inout GraphicsContext) {
        heard.layout = layout
        for line in layout {
            for run in line {
                if run[Marked.self] != nil { ctx.fill(Path(run.typographicBounds.rect), with: .color(.red)) }
                var c = ctx
                c.translateBy(x: 0, y: low)
                for letter in run { c.draw(letter) }
            }
        }
    }
}

/// What an app is told of the lines of a text, and a text that the app draws by itself.
@MainActor final class LetterTests: XCTestCase {
    private func picture(_ v: some View) throws -> UIImage {
        let r = ImageRenderer(content: v.background(.white).environment(\.colorScheme, .light))
        r.scale = 2
        return try XCTUnwrap(r.uiImage)
    }

    func testAnAppIsToldOfLinesRunsAndLetters() throws {
        let heard = Listening.Heard(), words = Text("One ") + Text("two").customAttribute(Marked(name: "it")).bold() + Text("\nthree")
        let seen = Pixels(try picture(words.font(.system(size: 20)).textRenderer(Listening(heard: heard))))
        let l = try XCTUnwrap(heard.layout), font = UIFont.systemFont(ofSize: 20)
        XCTAssertEqual(l.count, 2)
        XCTAssertFalse(l.isTruncated)
        XCTAssertEqual(l[0].map(\.count), [4, 3])
        XCTAssertEqual(l[0][1][Marked.self]?.name, "it")
        XCTAssertNil(l[0][0][Marked.self])
        let first = l[0][0].typographicBounds, second = l[0][1].typographicBounds, line = l[0].typographicBounds
        XCTAssertGreaterThan(first.width, ("One" as NSString).size(withAttributes: [.font: font]).width + 3)
        XCTAssertEqual(second.origin.x, first.origin.x + first.width, accuracy: 0.01)
        XCTAssertEqual(line.width, first.width + second.width, accuracy: 0.01)
        XCTAssertEqual(l[1].origin.y - l[0].origin.y, font.lineHeight, accuracy: 0.5)
        XCTAssertEqual(l[0][1].characterIndices.count, 3)
        // The box is under the marked word alone.
        XCTAssertLessThan(seen.at(second.rect.maxX - 1, second.rect.minY + 1)[1], 100)
        XCTAssertEqual(seen.at(first.rect.minX + 1, first.rect.minY + 1), [255, 255, 255, 255])
    }

    func testAnAppsLettersGoAsFarAsItSaid() throws {
        func below(_ v: some View) throws -> Int { Pixels(try picture(v.fixedSize().padding(.bottom, 20))).ink(in: CGRect(x: 0, y: 26, width: 40, height: 16)) }
        let words = Text("HHHH").font(.system(size: 20))
        XCTAssertEqual(try below(words), 0)
        XCTAssertGreaterThan(try below(words.textRenderer(Listening(heard: .init(), low: 15))), 100)
    }

    func testAWordCutOffIsTold() throws {
        let heard = Listening.Heard()
        _ = try picture(Text("Several words that don't fit").lineLimit(1).frame(width: 100).textRenderer(Listening(heard: heard)))
        XCTAssertTrue(try XCTUnwrap(heard.layout).isTruncated)
        XCTAssertLessThanOrEqual(try XCTUnwrap(heard.layout)[0].typographicBounds.width, 100)
    }

    /// A word that is too long for a line is cut with a hyphen, by the syllables of its language, if its font is that of a text style.
    /// Where iOS 27.2 cut it in these widths.
    func testAWordTooLongForItsLineEndsInAHyphen() throws {
        func lines(_ words: String, _ font: Font?, _ width: CGFloat) throws -> [Int] {
            let heard = Listening.Heard()
            _ = try picture(Text(words).font(font).textRenderer(Listening(heard: heard)).frame(width: width))
            return try XCTUnwrap(heard.layout).map { $0.reduce(0) { $0 + $1.count } }
        }
        // The hyphen is a letter of its line, as an iPhone counts them.
        XCTAssertEqual(try lines("Accessibility", nil, 30), [3, 3, 5, 3])
        XCTAssertEqual(try lines("Accessibility", nil, 50), [3, 6, 6])
        XCTAssertEqual(try lines("Accessibility", .body, 60), [6, 8])
        XCTAssertEqual(try lines("Accessibility", nil, 70), [8, 6])
        // A soft hyphen is only seen where a line ends at it, and a word between `=` and `&` is one of its own.
        XCTAssertEqual(try lines("Access\u{AD}ibility", nil, 50), [3, 6, 6])
        XCTAssertEqual(try lines("Access\u{AD}ibility", .system(size: 17), 200), [13])
        XCTAssertEqual(try lines("one=two&three=four", nil, 80), [8, 9, 1])
        XCTAssertEqual(try lines("https://example", nil, 50).first, 7, "no letter is left alone before a sign")
        XCTAssertNotEqual(try lines("Accessibility", .system(size: 17), 60), [5, 8])
        // The hyphen takes its room, and is drawn.
        func wide(_ font: Font, _ width: CGFloat) -> CGFloat { UIHostingController(rootView: Text("Accessibility").font(font)).sizeThatFits(in: CGSize(width: width, height: 500)).width }
        let word = ("sibility" as NSString).size(withAttributes: [.font: UIFont.systemFont(ofSize: 17)]).width, cut = ("Acces-" as NSString).size(withAttributes: [.font: UIFont.systemFont(ofSize: 17)]).width
        XCTAssertEqual(wide(.body, 60), max(word, cut), accuracy: 0.5)
    }

    /// The sign of a label stands beside the first of its lines.
    func testTheSignOfALabelStaysByTheFirstLine() throws {
        func top(_ words: String) throws -> Int {
            let p = Pixels(try picture(Label { Text(words) } icon: { Color.red.frame(width: 10, height: 10) }.frame(width: 120, alignment: .leading)))
            return try XCTUnwrap((0..<200).first { p.at(5, CGFloat($0) / 2)[1] < 100 })
        }
        XCTAssertEqual(try top("one"), try top("one\ntwo\nthree"))
    }

    /// The same words in another look are another text, also in a part of it.
    func testAPartOfATextChangesItsLook() {
        XCTAssertEqual(Text("a") + Text("b").bold(), Text("a") + Text("b").bold())
        XCTAssertNotEqual(Text("a") + Text("b").bold(), Text("a") + Text("b"))
        var slanted = AttributedString("b")
        slanted.font = .body.italic()
        XCTAssertNotEqual(Text(slanted), Text(AttributedString("b")))
    }

    func testTheViewsAroundATextKnowItsLines() throws {
        final class Box { var lines: [CGRect] = [] }
        let box = Box(), words = Text("One\ntwo").font(.system(size: 20)).padding(10)
        _ = try picture(words.overlayPreferenceValue(Text.LayoutKey.self) { all in
            GeometryReader { g in
                let _ = box.lines = all.flatMap { one in one.layout.map { $0.typographicBounds.rect.offsetBy(dx: g[one.origin].x, dy: g[one.origin].y) } }
                Color.clear
            }
        })
        XCTAssertEqual(box.lines.count, 2)
        XCTAssertEqual(box.lines.first?.minX ?? 0, 10, accuracy: 0.5)
        XCTAssertEqual(box.lines.first?.minY ?? 0, 10, accuracy: 1)
    }
    /// Letters come nearer to each other by some 0.0137 of their size before a line is cut off, and by all of that once it is.
    func testLettersComeNearerBeforeALineIsCutOff() throws {
        final class Box { var cut = false, pens: [CGFloat] = [] }
        func line(_ less: CGFloat, _ on: Bool = true, least: CGFloat = 1) throws -> Box {
            let box = Box(), words = String(repeating: "H", count: 20), whole = (words as NSString).size(withAttributes: [.font: UIFont.systemFont(ofSize: 40)]).width
            _ = try picture(Text(words).font(.system(size: 40)).lineLimit(1).allowsTightening(on).minimumScaleFactor(least).frame(width: whole - less).overlayPreferenceValue(Text.LayoutKey.self) { all in
                let _ = (box.cut, box.pens) = (all.first!.layout.isTruncated, all.first!.layout.first!.flatMap { $0.map { $0.typographicBounds.rect.minX } })
                Color.clear
            })
            return box
        }
        let whole = try line(0), near = try line(10), cut = try line(11)
        XCTAssertFalse(near.cut); XCTAssertTrue(cut.cut); XCTAssertTrue(try line(1, false).cut)
        XCTAssertEqual(near.pens.count, 20)
        XCTAssertEqual(whole.pens[1] - near.pens[1], 10 / 19, accuracy: 0.01)
        XCTAssertEqual(whole.pens[1] - cut.pens[1], 0.01367 * 40, accuracy: 0.01)
        XCTAssertEqual(try line(5, least: 0.5).pens[1], try line(5, false, least: 0.5).pens[1], accuracy: 0.01, "smaller letters come first")
    }
    /// What is said nearest to the words wins, and a font says its weight only if nobody did. As measured on Apple's.
    func testWhoSaysHowHeavyWordsAre() {
        func wide(_ v: some View) -> CGFloat { UIHostingController(rootView: v).sizeThatFits(in: CGSize(width: 1000, height: 1000)).width }
        let t = Text("One two three")
        XCTAssertEqual(wide(t.font(.title).bold()), wide(t.font(.title.weight(.bold))))
        XCTAssertEqual(wide(t.bold().font(.title)), wide(t.font(.title).bold()), "whatever comes first")
        XCTAssertEqual(wide(t.font(.body).bold()), wide(t.font(.body.weight(.semibold))), "smaller styles are less heavy")
        XCTAssertEqual(wide(t.font(.system(size: 28, weight: .light)).bold()), wide(t.font(.system(size: 28, weight: .light))), "only what is regular gets heavier")
        XCTAssertEqual(wide(HStack { t.fontWeight(.light) }.bold()), wide(t.fontWeight(.light)))
        XCTAssertEqual(wide(HStack { t.bold(false) }.bold()), wide(t))
        XCTAssertEqual(wide(t.font(.title).font(.caption)), wide(t.font(.title)))
        XCTAssertEqual(wide(t.tracking(2).kerning(5)), wide(t.tracking(2)))
        XCTAssertEqual(UIFont.boldSystemFont(ofSize: 17).fontDescriptor.symbolicTraits.contains(.traitBold), true)
        XCTAssertEqual(("One two" as NSString).size(withAttributes: [.font: UIFont.boldSystemFont(ofSize: 17)]), ("One two" as NSString).size(withAttributes: [.font: UIFont.systemFont(ofSize: 17, weight: .semibold)]))
    }
    /// A line of CoreText gives its letters as they are seen, from the left.
    func testALineOfBothWays() {
        let l = CTLineCreateWithAttributedString(NSAttributedString(string: "One \u{5E9}\u{5DC}\u{5D5}\u{5DD} two", attributes: [.font: UIFont.systemFont(ofSize: 17)]))
        var seen: [CFIndex] = [], ways: [Bool] = [], at: [CGFloat] = []
        for r in CTLineGetGlyphRuns(l) as! [CTRun] {
            let n = CTRunGetGlyphCount(r)
            var i = [CFIndex](repeating: 0, count: n), p = [CGPoint](repeating: .zero, count: n)
            CTRunGetStringIndices(r, CFRange(), &i)
            CTRunGetPositions(r, CFRange(), &p)
            seen += i
            at += p.map(\.x)
            ways.append(CTRunGetStatus(r).contains(.rightToLeft))
        }
        XCTAssertEqual(seen, [0, 1, 2, 3, 7, 6, 5, 4, 8, 9, 10, 11])
        XCTAssertEqual(ways, [false, true, false])
        XCTAssertEqual(at, at.sorted())
    }
    /// An emoji is drawn in a square that is a quarter wider than small letters are large, and a little under the line.
    func testAnEmojiFillsItsBox() throws {
        let size: CGFloat = 12, f = UIGraphicsImageRendererFormat()
        f.scale = 4
        let p = Pixels(UIGraphicsImageRenderer(size: CGSize(width: 30, height: 30), format: f).image { _ in ("\u{1F7E5}" as NSString).draw(at: CGPoint(x: 5, y: 5), withAttributes: [.font: UIFont.systemFont(ofSize: size)]) })
        let cols = (0..<p.width).filter { x in (0..<p.height).contains { p.bytes[($0 * p.width + x) * 4 + 3] > 128 } }, rows = (0..<p.height).filter { y in (0..<p.width).contains { p.bytes[(y * p.width + $0) * 4 + 3] > 128 } }
        try XCTSkipIf(cols.count < 30, "no font of this machine has emoji")
        XCTAssertEqual(CGFloat(cols.count) / 4, 1.25 * size, accuracy: 2.5)
        XCTAssertEqual(CGFloat(rows.count) / 4, 1.25 * size, accuracy: 2.5)
    }
    /// The rows that the last line of some words ends in, in a picture of `scale` px a point. As measured on Apple's.
    private func foot(_ v: some View, _ scale: CGFloat) -> Int {
        let r = ImageRenderer(content: v.foregroundStyle(.black).background(.white))
        r.scale = scale
        let c = r.cgImage!
        var b = [UInt8](repeating: 0, count: c.width * c.height * 4)
        CGContext(data: &b, width: c.width, height: c.height, bitsPerComponent: 8, bytesPerRow: c.width * 4, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
            .draw(c, in: CGRect(x: 0, y: 0, width: c.width, height: c.height))
        return (0..<c.height).last { y in (0..<c.width).contains { let i = (y * c.width + $0) * 4; return b[i + 3] == 255 && b[i] < 200 } }! + 1
    }
    func testLettersStandOnThePxOfThePicture() {
        let one = Text("E").font(.system(size: 40))
        for (scale, off, want) in [(1, 0, 38), (1, 0.4, 38), (1, 0.5, 39), (2, 0, 76), (2, 0.4, 77), (2, 0.6, 77), (2, 0.75, 78), (3, 0.25, 115), (3, 0.9, 117)] as [(CGFloat, CGFloat, Int)] {
            XCTAssertEqual(foot(one.padding(.top, off), scale), want, "\(off) further down at \(scale)")
        }
        let two = Text("E\nE").font(.system(size: 40)).lineHeight(.exact(points: 42.4))
        for (scale, want) in [(1, 83), (2, 165), (3, 248)] as [(CGFloat, Int)] { XCTAssertEqual(foot(two, scale), want, "two lines at \(scale)") }
    }

    private func wide(_ s: String, _ f: UIFont = .systemFont(ofSize: 17)) -> CGFloat {
        CGFloat(CTLineGetTypographicBounds(CTLineCreateWithAttributedString(NSAttributedString(string: s, attributes: [.font: f])), nil, nil, nil))
    }
    /// As a simulator says, letter by letter.
    func testLettersOfOtherScriptsAreAsWideAsTheirFontsSay() {
        let large = UIFont.systemFont(ofSize: 34), bold = UIFont.boldSystemFont(ofSize: 17)
        for (letter, usual, two, heavy) in [("Ա", 12.103, 24.056, 12.344), ("ก", 10.299, 20.599, 10.326), ("क", 13.974, 26.928, 14.345), ("ა", 8.317, 16.353, 8.767), ("ខ", 10.202, 20.403, 10.202), ("ứ", 9.953, 18.976, 10.428), ("。", 16.851, 32.211, 16.851)] {
            XCTAssertEqual(wide(letter), usual, accuracy: 0.02, letter)
            XCTAssertEqual(wide(letter, large), two, accuracy: 0.02, letter)
            XCTAssertEqual(wide(letter, bold), heavy, accuracy: 0.02, letter)
        }
        XCTAssertEqual(wide("ế"), wide("e"), accuracy: 0.001)
        // Two Hebrew letters stand nearer than they are wide.
        XCTAssertEqual(wide("דב") - wide("ד") - wide("ב"), -1.328, accuracy: 0.01)
    }
    /// Consonants that a sign makes one, vowels that stand around their letter and words of Arabic are as wide as a simulator says, not as their letters are together.
    func testLettersThatAreJoinedAreAsWideAsWhatTheyBecome() {
        let large = UIFont.systemFont(ofSize: 34), bold = UIFont.boldSystemFont(ofSize: 17)
        for (word, usual, heavy, two) in [("स्त्र", 16.048, 16.382, 31.076), ("र्क", 13.974, 14.345, 26.928), ("ક્", 10.574, 10.558, 20.128), ("ന്ന", 18.020, 17.977, 36.040), ("ൻ്റ", 14.977, 15.063, 29.954), ("ශ්\u{200D}රී", 11.704, 11.854, 23.408),
                                          ("ស្ត្រ", 23.292, 23.292, 46.584), ("င်္ဂ", 11.356, 11.713, 22.712), ("ကျွန်", 33.167, 34.017, 66.334), ("لله", 16.353, 17.226, 31.887), ("في", 17.208, 18.403, 34.571), ("لا", 9.131, 9.598, 18.395)] {
            XCTAssertEqual(wide(word), usual, accuracy: 0.1, word)
            XCTAssertEqual(wide(word, bold), heavy, accuracy: 0.35, word)
            XCTAssertEqual(wide(word, large), two, accuracy: 0.2, word)
        }
    }
    /// What a text is typeset in says how high its lines are, and where its letters stand in them.
    func testLinesMakeRoomForTheLettersOfALanguage() {
        func high(_ s: String, _ l: String) -> CGFloat { UIHostingController(rootView: Text(s).font(.body).typesettingLanguage(.init(identifier: l)).fixedSize()).sizeThatFits(in: CGSize(width: 1000, height: 1000)).height }
        for (l, one, two) in [("en", 20.333, 42.333), ("ar", 22.333, 46.333), ("hi", 24.333, 50.333), ("ur", 27.333, 56.333), ("si", 22.667, 47)] {
            XCTAssertEqual(high("Agx", l), one, accuracy: 0.01, l)
            XCTAssertEqual(high("Agx\nAgx", l), two, accuracy: 0.01, l)
        }
    }
}
