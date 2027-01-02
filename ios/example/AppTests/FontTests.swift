import CoreText
import SwiftUI
import UIKit
import XCTest

/// Fonts by name, and Core Text's lines and frames. The numbers are what an iPhone says.
final class FontTests: XCTestCase {
    private func words(_ s: String, _ f: UIFont, _ more: [NSAttributedString.Key: Any] = [:]) -> NSAttributedString {
        let own: [NSAttributedString.Key: Any] = [.font: f]
        return NSAttributedString(string: s, attributes: own.merging(more) { $1 })
    }
    private func line(_ s: String, _ f: UIFont) -> CTLine { CTLineCreateWithAttributedString(words(s, f)) }
    private func places(_ l: CTLine?) -> [CGFloat] {
        (l.map { CTLineGetGlyphRuns($0) as! [CTRun] } ?? []).flatMap { r in
            var all = [CGPoint](repeating: .zero, count: CTRunGetGlyphCount(r))
            CTRunGetPositions(r, CFRange(location: 0, length: 0), &all)
            return all.map(\.x)
        }
    }
    private func check(_ l: CTLine?, _ want: [CGFloat], file: StaticString = #filePath, at: UInt = #line) {
        let got = places(l)
        XCTAssertEqual(got.count, want.count, file: file, line: at)
        for (a, b) in zip(got, want) { XCTAssertEqual(a, b, accuracy: 0.02, file: file, line: at) }
    }

    func testAParagraphSaysHowItWasMade() {
        var way = CTTextAlignment.right, before: CGFloat = 7, more: CGFloat = 0, width = CTTextAlignment.left
        let p = withUnsafePointer(to: &way) { a in withUnsafePointer(to: &before) { b in
            CTParagraphStyleCreate([CTParagraphStyleSetting(spec: .alignment, valueSize: MemoryLayout<CTTextAlignment>.size, value: a), CTParagraphStyleSetting(spec: .paragraphSpacingBefore, valueSize: 8, value: b)], 2)
        } }
        XCTAssertTrue(CTParagraphStyleGetValueForSpecifier(p, .paragraphSpacingBefore, 8, &more))
        XCTAssertEqual(more, 7)
        XCTAssertTrue(CTParagraphStyleGetValueForSpecifier(p, CTParagraphStyleSpecifier(rawValue: 10)!, 8, &more))
        XCTAssertEqual(more, 0)
        XCTAssertTrue(CTParagraphStyleGetValueForSpecifier(p, .alignment, MemoryLayout<CTTextAlignment>.size, &width))
        XCTAssertEqual(width, .right)
        XCTAssertFalse(CTParagraphStyleGetValueForSpecifier(p, .paragraphSpacingBefore, 4, &more))
    }
    func testFontsAreFoundByTheirNames() throws {
        for (name, found) in [("Helvetica", "Helvetica"), ("helvetica", "Helvetica"), ("Helvetica Bold", "Helvetica-Bold"), ("Avenir Next", "AvenirNext-Regular"), ("Times", "TimesNewRomanPSMT"), ("Georgia-BoldItalic", "Georgia-BoldItalic")] {
            XCTAssertEqual(UIFont(name: name, size: 17)?.fontName, found, name)
        }
        XCTAssertNil(UIFont(name: "No such font", size: 17))
        // Some are there and in no list, some are another's name, and a few families mean another one than their usual font.
        for (name, found) in [("Courier-Bold", "Courier-Bold"), ("Times-Roman", "TimesNewRomanPSMT"), ("Heiti SC", "PingFangSC-Regular"), ("Hiragino Sans", "HiraginoSans-W4"), ("Seravek", "Seravek")] { XCTAssertEqual(UIFont(name: name, size: 17)?.fontName, found, name) }
        XCTAssertNil(UIFont(name: "New York", size: 17))
        XCTAssertFalse(UIFont.familyNames.contains("Courier"))
        XCTAssertEqual(Array(UIFont.familyNames.drop { $0 != "Didot" }.prefix(4)), ["Didot", "DIN Alternate", "DIN Condensed", "Euphemia UCAS"])
        // Core Text has an answer all the same.
        XCTAssertEqual(CTFontCopyPostScriptName(CTFontCreateWithName("No such font" as CFString, 17, nil)) as String, "Helvetica")
        XCTAssertEqual(UIFont(descriptor: UIFontDescriptor(fontAttributes: [.family: "Georgia"]), size: 17).familyName, "Georgia")
        XCTAssertTrue(UIFont.familyNames.contains("Helvetica Neue"))
        XCTAssertEqual(UIFont.fontNames(forFamilyName: "Georgia").sorted(), ["Georgia", "Georgia-Bold", "Georgia-BoldItalic", "Georgia-Italic"])
        XCTAssertEqual(UIFont.fontNames(forFamilyName: "No such font"), [])
    }
    func testWhatTheSystemsFontIsCalled() {
        XCTAssertEqual(UIFont.systemFont(ofSize: 17).fontName, ".SFUI-Regular")
        XCTAssertEqual(UIFont.systemFont(ofSize: 17, weight: .semibold).fontName, ".SFUI-Semibold")
        XCTAssertEqual(UIFont.boldSystemFont(ofSize: 17).fontName, ".SFUI-Semibold")
        XCTAssertEqual(UIFont.italicSystemFont(ofSize: 17).fontName, ".SFUI-RegularItalic")
        XCTAssertTrue(UIFont.systemFont(ofSize: 17).description.hasSuffix("> font-family: \".SFUI-Regular\"; font-weight: normal; font-style: normal; font-size: 17.00pt"))
    }
    /// A descriptor of the system's says what the font is for, and its size: names of these fonts find nothing.
    func testWhatASystemFontIsMadeOf() throws {
        let f = UIFont.systemFont(ofSize: 17, weight: .bold), d = f.fontDescriptor
        XCTAssertEqual(d.fontAttributes[UIFontDescriptor.AttributeName(rawValue: "NSCTFontUIUsageAttribute")] as? String, "CTFontBoldUsage")
        XCTAssertNil(d.fontAttributes[.name])
        XCTAssertEqual(d.pointSize, 17)
        XCTAssertEqual(UIFont(descriptor: d, size: 0), f)
        XCTAssertEqual(UIFont(descriptor: try XCTUnwrap(UIFont.systemFont(ofSize: 15).fontDescriptor.withSymbolicTraits(.traitItalic)), size: 0).pointSize, 15)
        XCTAssertEqual(UIFont.preferredFont(forTextStyle: .body).fontDescriptor.fontAttributes[UIFontDescriptor.AttributeName(rawValue: "NSCTFontUIUsageAttribute")] as? String, "UICTFontTextStyleBody")
        for (design, family, name) in [(.default, ".AppleSystemUIFont", ".SFUI-Bold"), (.serif, ".AppleSystemUIFontSerif", ".NewYork-Bold"), (.rounded, ".AppleSystemUIFontRounded", ".AppleSystemUIFontRounded-Bold"), (.monospaced, ".AppleSystemUIFontMonospaced", ".AppleSystemUIFontMonospaced-Bold")] as [(UIFontDescriptor.SystemDesign, String, String)] {
            let g = UIFont(descriptor: try XCTUnwrap(d.withDesign(design)), size: 0)
            XCTAssertEqual(g.familyName, family)
            XCTAssertEqual(g.fontName, name)
        }
        for (name, found) in [(".SFUI-Regular", "TimesNewRomanPSMT"), (".NewYork-Regular", "TimesNewRomanPSMT"), (".AppleSystemUIFont", ".SFUI-Regular"), (".AppleSystemUIFontSerif-Regular", ".NewYork-Regular")] { XCTAssertEqual(UIFont(name: name, size: 17)?.fontName, found) }
    }
    /// Only the usual weight gets heavier by being bold.
    func testASystemFontMadeBold() throws {
        for (w, name) in [(.light, ".SFUI-Light"), (.regular, ".SFUI-Semibold"), (.medium, ".SFUI-Medium"), (.heavy, ".SFUI-Heavy")] as [(UIFont.Weight, String)] {
            XCTAssertEqual(UIFont(descriptor: try XCTUnwrap(UIFont.systemFont(ofSize: 17, weight: w).fontDescriptor.withSymbolicTraits(.traitBold)), size: 0).fontName, name)
        }
    }
    func testWideAndNarrowLetters() {
        for (w, name, wide) in [(.compressed, "Compressed", 102.667), (.condensed, "Condensed", 121), (UIFont.Width(0.1), "SemiExpanded", 171.333), (.expanded, "Expanded", 191.667)] as [(UIFont.Width, String, CGFloat)] {
            let f = UIFont.systemFont(ofSize: 17, weight: .regular, width: w), l = UILabel()
            XCTAssertEqual(f.fontName, ".SFUI-\(name)Regular")
            (l.font, l.text) = (f, "Hamburgefonts 123")
            XCTAssertEqual(l.intrinsicContentSize.width, wide, accuracy: 0.34, name)
            XCTAssertEqual(f.lineHeight, UIFont.systemFont(ofSize: 17).lineHeight)
        }
        func width(_ f: Font) -> CGFloat { UIHostingController(rootView: Text("Hamburgefonts 123").font(f)).sizeThatFits(in: CGSize(width: 1000, height: 1000)).width }
        XCTAssertEqual(width(.body.width(.condensed)), 121, accuracy: 0.34)
        // The other designs have one width only.
        XCTAssertEqual(width(.system(size: 17, design: .serif).width(.condensed)), width(.system(size: 17, design: .serif)))
    }
    func testAFontByNameHasItsOwnMeasures() throws {
        let f = try XCTUnwrap(UIFont(name: "Helvetica", size: 17))
        XCTAssertEqual(f.ascender, 15.640, accuracy: 0.001)
        XCTAssertEqual(f.descender, -3.910, accuracy: 0.001)
        XCTAssertEqual(f.capHeight, 12.194, accuracy: 0.001)
        XCTAssertEqual(f.xHeight, 8.890, accuracy: 0.001)
        // To Core Text this one font stands lower.
        XCTAssertEqual(CTFontGetAscent(f), 13.090, accuracy: 0.001)
        check(line("The quick", f), [0, 10.384, 19.839, 29.293, 34.017, 43.471, 52.926, 56.703, 65.203])
        for (name, width, height) in [("Helvetica", 49, 19.667), ("Georgia", 50, 19.333), ("AvenirNext-Regular", 50.667, 23.333), ("Menlo-Regular", 51.333, 20), ("AmericanTypewriter", 51, 19.667)] as [(String, CGFloat, CGFloat)] {
            let l = UILabel()
            (l.font, l.text) = (UIFont(name: name, size: 17), "Words")
            XCTAssertEqual(l.intrinsicContentSize.width, width, accuracy: 0.01, name)
            XCTAssertEqual(l.intrinsicContentSize.height, height, accuracy: 0.01, name)
        }
    }
    func testAFamilysOtherFonts() throws {
        func turned(_ name: String, _ t: UIFontDescriptor.SymbolicTraits) throws -> String? { try XCTUnwrap(UIFont(name: name, size: 17)).fontDescriptor.withSymbolicTraits(t).map { UIFont(descriptor: $0, size: 0).fontName } }
        XCTAssertEqual(try turned("Helvetica", .traitBold), "Helvetica-Bold")
        XCTAssertEqual(try turned("Helvetica", .traitItalic), "Helvetica-Oblique")
        XCTAssertEqual(try turned("Helvetica", [.traitBold, .traitItalic]), "Helvetica-BoldOblique")
        XCTAssertNil(try turned("AmericanTypewriter", .traitItalic))
        XCTAssertEqual(try turned("AvenirNext-UltraLight", .traitItalic), "AvenirNext-Italic")
        XCTAssertEqual(try turned("AvenirNext-Heavy", []), "AvenirNext-Regular")
        func by(_ family: String, _ w: UIFont.Weight) -> String { UIFont(descriptor: UIFontDescriptor(fontAttributes: [.family: family, .traits: [UIFontDescriptor.TraitKey.weight: w]]), size: 17).fontName }
        XCTAssertEqual(by("Helvetica Neue", .heavy), "HelveticaNeue-Bold")
        // A narrow one where nothing else is as heavy.
        XCTAssertEqual(by("Helvetica Neue", .black), "HelveticaNeue-CondensedBlack")
        XCTAssertEqual(by("Avenir Next Condensed", .medium), "AvenirNextCondensed-Medium")
        XCTAssertTrue(try XCTUnwrap(UIFont(name: "Georgia-Bold", size: 17)).fontDescriptor.symbolicTraits.contains(.traitBold))
        func width(_ t: Text) -> CGFloat { UIHostingController(rootView: t).sizeThatFits(in: CGSize(width: 1000, height: 1000)).width }
        let next = Text("Hamburg").font(.custom("AvenirNext-Regular", fixedSize: 17)), bold = Text("Hamburg").font(.custom("AvenirNext-Bold", fixedSize: 17))
        XCTAssertEqual(width(next.bold()), width(bold))
        XCTAssertNotEqual(width(next), width(bold))
        XCTAssertEqual(width(Text("Hamburg").font(.custom("No such font", fixedSize: 17))), width(Text("Hamburg").font(.custom("Helvetica", fixedSize: 17))))
    }
    /// A font may want room between its lines: it gets it where somebody writes, under the last line too, but not in words that are shown.
    func testTheRoomBetweenLinesOfAFontByName() throws {
        let f = try XCTUnwrap(UIFont(name: "AppleSymbols", size: 30)), w = words("Words\nmore\nthree", f), huge = CGSize(width: 1000, height: 1000)
        XCTAssertEqual(f.leading, 2.505, accuracy: 0.001)
        let l = UILabel(), t = UITextView()
        (l.numberOfLines, l.attributedText, t.attributedText) = (0, w, w)
        XCTAssertEqual(l.sizeThatFits(huge).height, 82.667, accuracy: 0.01)
        XCTAssertEqual(t.sizeThatFits(huge).height, 106, accuracy: 0.01)
        XCTAssertEqual(w.boundingRect(with: huge, options: .usesLineFragmentOrigin, context: nil).height, 82.485, accuracy: 0.01)
        XCTAssertEqual(w.boundingRect(with: huge, options: [.usesLineFragmentOrigin, .usesFontLeading], context: nil).height, 90, accuracy: 0.01)
        XCTAssertEqual(CTFramesetterSuggestFrameSizeWithConstraints(CTFramesetterCreateWithAttributedString(w), CFRange(), nil, huge, nil).height, 90)
    }
    func testWordsWithoutAFont() {
        let bare = NSAttributedString(string: "Words of no font"), t = UITextView()
        XCTAssertEqual(bare.size().width, 87.83, accuracy: 0.02)
        XCTAssertEqual(bare.size().height, 13.8, accuracy: 0.001)
        XCTAssertNil(t.font)
        t.attributedText = bare
        XCTAssertNil(t.font)
        XCTAssertEqual(t.sizeThatFits(CGSize(width: 400, height: 400)).height, 30, accuracy: 0.01)
        t.font = .systemFont(ofSize: 17)
        XCTAssertEqual(t.textStorage.attribute(.font, at: 0, effectiveRange: nil) as? UIFont, .systemFont(ofSize: 17))
    }
    /// What a font lacks another one writes that is most like it.
    func testLettersThatAFontLacks() throws {
        func used(_ name: String, _ w: String) throws -> (String, CGFloat) {
            let l = line(w, try XCTUnwrap(UIFont(name: name, size: 17))), r = try XCTUnwrap((CTLineGetGlyphRuns(l) as! [CTRun]).first)
            return (CTFontCopyPostScriptName((CTRunGetAttributes(r) as NSDictionary)[kCTFontAttributeName] as! CTFont) as String, CTLineGetTypographicBounds(l, nil, nil, nil))
        }
        for (name, w, other, width) in [("Futura-Medium", "\u{448}", "Helvetica", 13.223), ("Georgia", "\u{2192}", "TimesNewRomanPSMT", 17), ("Helvetica", "\u{2192}", "HiraginoSans-W3", 17), ("Georgia", "\u{448}", "Georgia", 14.676)] as [(String, String, String, CGFloat)] {
            let (n, got) = try used(name, w)
            XCTAssertEqual(n, other, name + w)
            XCTAssertEqual(got, width, accuracy: 0.02, name + w)
        }
    }
    func testWhatCoreTextSaysOfAFont() throws {
        let f = CTFontCreateWithName("Georgia-BoldItalic" as CFString, 20, nil)
        XCTAssertEqual(CTFontCopyFamilyName(f) as String, "Georgia")
        XCTAssertEqual(CTFontCopyName(f, kCTFontStyleNameKey) as String?, "Bold Italic")
        XCTAssertEqual(CTFontGetSymbolicTraits(f).intersection([.traitBold, .traitItalic]), [.traitBold, .traitItalic])
        XCTAssertEqual(CTFontCreateCopyWithSymbolicTraits(f, 0, nil, [], .traitBold).map { CTFontCopyPostScriptName($0) as String }, "Georgia-Italic")
        XCTAssertEqual((CTFontDescriptorCreateMatchingFontDescriptors(UIFontDescriptor(fontAttributes: [.family: "Georgia"]), nil) as? [CTFontDescriptor])?.count, 4)
    }

    /// Blanks get room first, up to half the font's size; then letters; then blanks again.
    func testALineIsFilledAsCoreTextFillsIt() {
        let l = line("The quick", .systemFont(ofSize: 17)), w = CTLineGetTypographicBounds(l, nil, nil, nil)
        check(CTLineCreateJustifiedLine(l, 1, w + 2), [0, 10.343, 19.914, 29.194, 35.543, 45.471, 54.959, 58.728, 67.809])
        check(CTLineCreateJustifiedLine(l, 1, w + 40), [0, 15.189, 29.606, 38.886, 54.159, 68.933, 83.267, 91.881, 105.809])
        check(CTLineCreateJustifiedLine(l, 1, w + 120), [0, 15.257, 29.742, 39.022, 133.887, 148.729, 163.131, 171.813, 185.809])
        check(CTLineCreateJustifiedLine(l, 0.5, w + 40), [0, 12.112, 23.452, 32.732, 46.467, 58.163, 69.421, 74.958, 85.809])
        check(CTLineCreateJustifiedLine(l, 1, w - 20), [0, 8.882, 16.992, 26.272, 19.387, 27.854, 35.881, 38.188, 45.809])
        XCTAssertNil(CTLineCreateJustifiedLine(l, 0.5, w - 4))
        let one = line("one", .systemFont(ofSize: 17))
        check(CTLineCreateJustifiedLine(one, 1, CTLineGetTypographicBounds(one, nil, nil, nil) + 10), [0, 14.612, 29.1])
        // The blanks at the end lose their width, and what stands before a tab stays.
        let blank = line("ends in blanks   ", .systemFont(ofSize: 17)), filled = CTLineCreateJustifiedLine(blank, 1, 131.499)!
        XCTAssertEqual(CTLineGetTypographicBounds(filled, nil, nil, nil), 131.499, accuracy: 0.01)
        XCTAssertEqual(CTLineGetTrailingWhitespaceWidth(filled), 0)
        let tab = line("tab\there now", .systemFont(ofSize: 17))
        check(tab, [0, 5.744, 14.692, 24.703, 28, 37.571, 46.851, 52.645, 61.925, 66.275, 75.763, 85.043])
        XCTAssertEqual(places(CTLineCreateJustifiedLine(tab, 1, 137.776))[1], 5.744, accuracy: 0.01)
    }
    /// The white ones are parts of the em, of a digit, of a full stop and of the usual space, and what comes to every letter at a size comes to them.
    func testWideAndNarrowSpaces() {
        let all: [UInt32] = [0xA0, 0x2000, 0x2001, 0x2002, 0x2003, 0x2004, 0x2005, 0x2006, 0x2007, 0x2008, 0x2009, 0x200A, 0x202F, 0x205F, 0x3000]
        func same(_ f: UIFont, _ w: [CGFloat], line: UInt = #line) {
            for (c, w) in zip(all, w) { XCTAssertEqual(("n" + String(Character(Unicode.Scalar(c)!)) + "n" as NSString).size(withAttributes: [.font: f]).width - ("nn" as NSString).size(withAttributes: [.font: f]).width, w, accuracy: 0.002, String(c, radix: 16), line: line) }
        }
        same(.systemFont(ofSize: 12), [3.3750, 6, 12, 6, 12, 3.9961, 3, 1.9922, 7.5586, 3.5625, 1.6875, 0.8438, 1.6875, 2.6660, 11.9183])
        same(.preferredFont(forTextStyle: .body), [4.3496, 8.0684, 16.5684, 8.0684, 16.5684, 5.2295, 3.8184, 2.3906, 10.2764, 4.6152, 1.9590, 0.7637, 1.9590, 3.3452, 16.8512])
        same(.systemFont(ofSize: 34), [7.3545, 17.3818, 34.3818, 17.3818, 34.3818, 11.7041, 8.8818, 6.0264, 20.9346, 7.6865, 3.8682, 2.1250, 3.8682, 7.9355, 32.2105])
        same(.boldSystemFont(ofSize: 17), [4.0973, 8.0684, 16.5684, 8.0684, 16.5684, 5.2295, 3.8184, 2.3906, 10.7232, 5.1620, 1.8328, 0.7006, 1.8328, 3.3452, 16.8512])
        same(.monospacedSystemFont(ofSize: 17, weight: .regular), [10.5088] + [CGFloat](repeating: 10.2349, count: 13) + [16.8512])
        same(UIFont(name: "Helvetica", size: 17)!, [4.7231, 8.5, 17, 4.7231, 14.1611, 5.6611, 4.7231, 2.8306, 9.4546, 1.7847, 0.7471, 0.2490, 2.3657, 4.7231, 17])
    }
    func testALineThatIsCutKeepsItsLetters() {
        let f = UIFont.systemFont(ofSize: 17), l = line("The quick brown fox jumps over the lazy dog and sleeps in the shade of a tree", f), dots = line("\u{2026}", f)
        func told(_ l: CTLine?) -> [Int] { (l.map { CTLineGetGlyphRuns($0) as! [CTRun] } ?? []).flatMap { r in var all = [CFIndex](repeating: 0, count: CTRunGetGlyphCount(r)); CTRunGetStringIndices(r, CFRange(location: 0, length: 0), &all); return all } }
        let cut = CTLineCreateTruncatedLine(l, 80, .middle, dots)
        XCTAssertEqual(told(cut), [0, 1, 2, 3, 73, 74, 75, 76])
        check(cut, [0, 10.343, 19.914, 29.194, 42.442, 48.186, 53.980, 63.260])
        XCTAssertEqual(told(CTLineCreateTruncatedLine(l, 60, .start, dots)).first, 0)
        // Nothing stands for the rest if nobody says what.
        XCTAssertEqual(told(CTLineCreateTruncatedLine(l, 160, .end, nil)), Array(0..<19))
        XCTAssertNil(CTLineCreateTruncatedLine(l, 10, .end, dots))
    }
    func testAFramesLines() {
        func frame(_ s: NSAttributedString, _ size: CGSize, _ path: CGPath? = nil) -> [CGPoint] {
            let f = CTFramesetterCreateFrame(CTFramesetterCreateWithAttributedString(s), CFRange(location: 0, length: 0), path ?? CGPath(rect: CGRect(origin: .zero, size: size), transform: nil), nil)
            var all = [CGPoint](repeating: .zero, count: CFArrayGetCount(CTFrameGetLines(f)))
            CTFrameGetLineOrigins(f, CFRange(location: 0, length: 0), &all)
            return all
        }
        func size(_ s: NSAttributedString, _ width: CGFloat) -> CGSize { CTFramesetterSuggestFrameSizeWithConstraints(CTFramesetterCreateWithAttributedString(s), CFRange(location: 0, length: 0), nil, CGSize(width: width, height: 10_000), nil) }
        let long = "The quick brown fox jumps over the lazy dog and sleeps in the shade of a tree", room = CGSize(width: 150, height: 130), sf = UIFont.systemFont(ofSize: 17)
        XCTAssertEqual(frame(words(long, sf), room).map(\.y), [114, 94, 74, 54, 34])
        XCTAssertEqual(frame(words(long, UIFont(name: "Helvetica", size: 34)!), room).map(\.y), [97, 56, 15])
        XCTAssertEqual(size(words(long, sf), 150).height, 101)
        XCTAssertEqual(size(words(long, UIFont(name: "Helvetica", size: 34)!), 150).height, 369)
        func styled(_ make: (NSMutableParagraphStyle) -> Void) -> NSAttributedString { let p = NSMutableParagraphStyle(); make(p); return words("One paragraph that is long\nand another one\n\nand the last", sf, [.paragraphStyle: p]) }
        XCTAssertEqual(frame(styled { $0.minimumLineHeight = 30 }, room).map(\.y), [109, 79, 49, 19])
        XCTAssertEqual(frame(styled { $0.maximumLineHeight = 15 }, room).map(\.y), [117, 102, 87, 72, 57])
        XCTAssertEqual(frame(styled { $0.lineHeightMultiple = 1.3 }, room).map(\.y), [108, 82, 56, 30])
        XCTAssertEqual(frame(styled { ($0.paragraphSpacing, $0.paragraphSpacingBefore, $0.lineSpacing) = (8, 5, 2) }, room).map(\.y), [114, 92, 57, 22])
        // The letters' tails have to be in it.
        XCTAssertEqual(frame(words(long, sf), CGSize(width: 150, height: 40.2)).count, 2)
        XCTAssertEqual(frame(words(long, sf), CGSize(width: 150, height: 39)).count, 1)
        // In a shape a line has the room that is free over all of its height.
        let small = words(long + " " + long, .systemFont(ofSize: 11)), round = frame(small, room, CGPath(ellipseIn: CGRect(origin: .zero, size: room), transform: nil))
        XCTAssertEqual(round.map(\.y), [107, 94, 81, 68, 55, 42, 29])
        for (a, b) in zip(round.map(\.x), [30.411, 15.339, 6.332, 1.512, 1.512, 6.332, 15.339]) { XCTAssertEqual(a, b, accuracy: 0.002) }
    }
    /// A place in a line that an app fills itself.
    func testARunMayHaveRoomOfItsOwn() throws {
        var calls = CTRunDelegateCallbacks(version: kCTRunDelegateVersion1, dealloc: { _ in }, getAscent: { _ in 30 }, getDescent: { _ in 4 }, getWidth: { _ in 50 })
        let s = NSMutableAttributedString(attributedString: words("a\u{FFFC}b", .systemFont(ofSize: 17)))
        s.addAttribute(NSAttributedString.Key(kCTRunDelegateAttributeName as String), value: try XCTUnwrap(CTRunDelegateCreate(&calls, nil)), range: NSRange(location: 1, length: 1))
        var up: CGFloat = 0, down: CGFloat = 0
        let l = CTLineCreateWithAttributedString(s)
        _ = CTLineGetTypographicBounds(l, &up, &down, nil)
        XCTAssertEqual(up, 30)
        XCTAssertEqual(down, 4.101, accuracy: 0.001)
        check(l, [0, 8.948, 58.948])
    }
    func testCoreFoundationsTextsAndArrays() {
        let s = CFAttributedStringCreateMutable(kCFAllocatorDefault, 0)!
        CFAttributedStringReplaceString(s, CFRangeMake(0, 0), "Some words" as CFString)
        CFAttributedStringSetAttribute(s, CFRangeMake(0, 4), kCTFontAttributeName, CTFontCreateWithName("Georgia" as CFString, 20, nil))
        let runs = CTLineGetGlyphRuns(CTLineCreateWithAttributedString(s))
        XCTAssertEqual(CFArrayGetCount(runs), 2)
        let first = unsafeBitCast(CFArrayGetValueAtIndex(runs, 0), to: CTRun.self)
        XCTAssertEqual(CTRunGetGlyphCount(first), 4)
    }
    /// Words end at a tab from the right and have their middle at one in the middle; after the last tab they go on by the interval, or right there without one.
    func testTabsOfCoreTextEndAndCentreWords() {
        func style(_ tabs: [(CTTextAlignment, Double)], _ every: CGFloat) -> CTParagraphStyle {
            var all = tabs.map { CTTextTabCreate($0.0, $0.1, nil) } as CFArray, step = every
            return withUnsafePointer(to: &all) { a in withUnsafePointer(to: &step) { b in
                CTParagraphStyleCreate([CTParagraphStyleSetting(spec: .tabStops, valueSize: MemoryLayout<CFArray>.size, value: a), CTParagraphStyleSetting(spec: .defaultTabInterval, valueSize: MemoryLayout<CGFloat>.size, value: b)], 2) } }
        }
        for (tabs, every, places) in [([(.right, 60), (.right, 120)], 0, [0, 8.948, 39.979, 60, 92.757, 120, 120]), ([(.center, 60), (.center, 120)], 36, [0, 8.948, 49.989, 70.011, 106.378, 133.622, 156]), ([], 36, [0, 8.948, 36, 56.021, 72, 99.243, 108])] as [([(CTTextAlignment, Double)], CGFloat, [CGFloat])] {
            let line = CTLineCreateWithAttributedString(NSAttributedString(string: "a\tbb\tccc\t1", attributes: [.font: UIFont.systemFont(ofSize: 17), .init(kCTParagraphStyleAttributeName as String): style(tabs, every)]))
            for (i, x) in zip([0, 1, 2, 4, 5, 8, 9], places) { XCTAssertEqual(CTLineGetOffsetForStringIndex(line, i, nil), x, accuracy: 0.01, "\(every) \(i)") }
        }
    }
    /// Lines go on beside what is in the way, are as far from the edge as half of it is wide, and may go down one beside the other.
    func testFramesOfCoreTextHaveHolesAndEdges() {
        let words = "The quick brown fox jumps over the lazy dog and runs away from it because it can", set = CTFramesetterCreateWithAttributedString(NSAttributedString(string: words, attributes: [.font: UIFont.systemFont(ofSize: 17)]))
        func lines(_ path: CGPath, _ attributes: [CFString: Any] = [:]) -> [[Int]] {
            let f = CTFramesetterCreateFrame(set, CFRange(), path, attributes as CFDictionary), all = CTFrameGetLines(f) as! [CTLine]
            var at = [CGPoint](repeating: .zero, count: all.count)
            CTFrameGetLineOrigins(f, CFRange(), &at)
            return zip(all, at).map { [CTLineGetStringRange($0).length, Int($1.x.rounded()), Int($1.y.rounded())] }
        }
        let rect = CGPath(rect: CGRect(x: 0, y: 0, width: 220, height: 80), transform: nil), hole = CGPath(rect: CGRect(x: 90, y: 40, width: 40, height: 20), transform: nil), both = CGMutablePath()
        both.addPath(rect)
        both.addPath(hole)
        let around = [[26, 0, 64], [9, 0, 44], [9, 130, 44], [22, 0, 24], [14, 0, 4]]
        XCTAssertEqual(lines(both), around)
        XCTAssertEqual(lines(rect, [kCTFrameClippingPathsAttributeName: [[kCTFramePathClippingPathAttributeName: hole]]]), around)
        XCTAssertEqual(lines(rect, [kCTFramePathWidthAttributeName: 20]), [[20, 10, 54], [24, 10, 34]])
        XCTAssertEqual(lines(CGPath(rect: CGRect(x: 0, y: 0, width: 60, height: 200), transform: nil), [kCTFrameProgressionAttributeName: CTFrameProgression.rightToLeft.rawValue]), [[20, 44, 200], [24, 24, 200]])
    }

    /// A font of our own, whose letters are boxes.
    private static let boxes = Data(base64Encoded: """
        AAEAAAAKAIAAAwAgT1MvMmZiV/kAAACsAAAAYGNtYXABPQFeAAABDAAAAJxnbHlmBxgKPAAAAagAAABIaGVhZGHSQ6IAAAHwAAAANmhoZWEF3gIpAAACKAAAACRobXR4BEwAZAAAAkwA\
        AAAIbG9jYQAAAGwAAAJUAAAADG1heHAABAAFAAACYAAAACBuYW1lCEMf2AAAAoAAAACacG9zdP+fADIAAAMcAAAAIAAEAlgBkAAFAAACigJYAAAASwKKAlgAAAFeADIBLAAAAAAAAAAA\
        AAAAAAAAAAEAAAAAAAAAAAAAAABLT1ZBAEAAQQB6AyD/OAAAAyAAyAAAAAEAAAAAAfQCvAAAACAAAQAAAAEAAwABAAAADAAEAJAAAAAGAAQAAQACAFoAev//AAAAQQBh//8AAAAAAAEA\
        BgA4AAAAAQABAAEAAQABAAEAAQABAAEAAQABAAEAAQABAAEAAQABAAEAAQABAAEAAQABAAEAAQABAAEAAQABAAEAAQABAAEAAQABAAEAAQABAAEAAQABAAEAAQABAAEAAQABAAEAAQAB\
        AAEAAQABADIAAAFeAlgAAwAAAQEBAQAyAAABLAAAAAACWAAA/agAAAABADIAAAKKArwAAwAAAQEBAQAyAAACWAAAAAACvAAA/UQAAAABAAAAAQAA4GUCEV8PPPUAAwPoAAAAAAAAAAAA\
        AAAAAAAAAAAyAAACigK8AAAACAACAAEAAAAAAAEAAAMg/zgAAAK8ADIAMgKKAAEAAAAAAAAAAAAAAAAAAAACAZAAMgK8ADIAAAAAAAAAJAAAAEgAAQAAAAIABAABAAAAAAABAAAAAAAA\
        AAAAAAAAAAAAAAAAAAYATgADAAEECQABAAoAAAADAAEECQACAA4ACgADAAEECQADAA4AGAADAAEECQAEAAoAJgADAAEECQAFABIAMAADAAEECQAGAAoAQgBCAG8AeABlAHMAUgBlAGcA\
        dQBsAGEAcgBCAG8AeABlAHMAIAAxAEIAbwB4AGUAcwBWAGUAcgBzAGkAbwBuACAAMQBCAG8AeABlAHMAAAADAAAAAAAA/5wAMgAAAAAAAAAAAAAAAAAAAAAAAAAA
        """)!
    /// Fonts that an app registers are there when the handler was told that all is done, and gone after they were given back.
    func testFontsComeAndGo() throws {
        let u = FileManager.default.temporaryDirectory.appendingPathComponent("boxes-\(UUID().uuidString).ttf")
        try Self.boxes.write(to: u)
        defer { try? FileManager.default.removeItem(at: u) }
        func does(_ f: (@escaping (CFArray, Bool) -> Bool) -> Void) -> [Int] {
            let done = expectation(description: "done")
            nonisolated(unsafe) var codes: [Int] = []
            f { errors, over in codes += (errors as! [NSError]).map(\.code); if over { done.fulfill() }; return true }
            wait(for: [done], timeout: 5)
            return codes
        }
        func listed() -> [String] { (CTFontManagerCopyRegisteredFontDescriptors(.process, true) as! [CTFontDescriptor]).map { CTFontDescriptorCopyAttribute($0, kCTFontNameAttribute) as! String } }
        XCTAssertNil(UIFont(name: "Boxes", size: 12))
        XCTAssertEqual(does { CTFontManagerRegisterFontURLs([u] as CFArray, .process, true, $0) }, [])
        XCTAssertEqual(UIFont(name: "Boxes", size: 12)?.fontName, "Boxes")
        XCTAssertTrue(listed().contains("Boxes"))
        XCTAssertEqual(does { CTFontManagerRegisterFontURLs([u, URL(fileURLWithPath: "/nowhere.ttf")] as CFArray, .process, true, $0) }, [105, 101])
        XCTAssertEqual(does { CTFontManagerUnregisterFontURLs([u] as CFArray, .process, $0) }, [])
        XCTAssertNil(UIFont(name: "Boxes", size: 12))
        XCTAssertFalse(listed().contains("Boxes"))
        XCTAssertFalse(CTFontManagerUnregisterFontsForURL(u as CFURL, .process, nil))
        // One that is only read is for whoever has its descriptor.
        let d = try XCTUnwrap(CTFontManagerCreateFontDescriptorFromData(Self.boxes as CFData))
        XCTAssertEqual(CTFontCopyPostScriptName(CTFontCreateWithFontDescriptor(d, 12, nil)) as String, "Boxes")
        XCTAssertNil(UIFont(name: "Boxes", size: 12))
    }
    /// Those of the app's Info.plist are there from its first line on: at the root, in a folder, and two in one file. Whoever looks for one may say any of
    /// its names, but not that of its file.
    func testFontsOfAnApp() {
        func found(_ n: String) -> String? { UIFont(name: n, size: 12)?.fontName }
        XCTAssertEqual(["Crates-Plain", "Crates Café Plain", "Crates Café", "crates-plain"].map(found), Array(repeating: "Crates-Plain", count: 4))
        XCTAssertEqual(["Crates-Heavy", "Crates Café Heavy"].map(found), Array(repeating: "Crates-Heavy", count: 2))
        XCTAssertEqual(["Barrels-Regular", "Barrels-Bold", "Barrels"].map(found), ["Barrels-Regular", "Barrels-Bold", "Barrels-Regular"])
        XCTAssertEqual(["Crates", "Crates.ttf", "Crates Bold", "Nowhere"].map(found), [nil, nil, nil, nil])
        // The whole name only as it is written.
        XCTAssertEqual(["crates café", "crates café plain"].map(found), ["Crates-Plain", nil])
        XCTAssertEqual(UIFont.fontNames(forFamilyName: "crates café"), ["Crates-Plain", "Crates-Heavy"])
        XCTAssertEqual(CFArrayGetCount(CTFontManagerCopyRegisteredFontDescriptors(.process, true)), 0, "those of UIAppFonts weren't registered")
        XCTAssertTrue(Set(UIFont.familyNames).isSuperset(of: ["Crates Café", "Barrels"]))
        XCTAssertEqual(UIFont(name: "Crates-Plain", size: 12)?.familyName, "Crates Café")
        func of(_ family: String, _ w: UIFont.Weight) -> String { UIFont(descriptor: UIFontDescriptor(fontAttributes: [.family: family, .traits: [UIFontDescriptor.TraitKey.weight: w]]), size: 12).fontName }
        XCTAssertEqual([of("Crates Café", .regular), of("Crates Café", .bold), of("Barrels", .heavy)], ["Crates-Plain", "Crates-Heavy", "Barrels-Bold"])
        XCTAssertEqual(CTFontCopyName(UIFont(name: "Crates-Heavy", size: 12)!, kCTFontVersionNameKey) as String?, "Version 1")
        XCTAssertEqual(("HA" as NSString).size(withAttributes: [.font: UIFont(name: "Barrels-Bold", size: 10)!]).width, ("HA" as NSString).size(withAttributes: [.font: UIFont(name: "Crates-Plain", size: 10)!]).width)
    }
    func testCollections() {
        func family(_ n: String) -> CTFontDescriptor { CTFontDescriptorCreateWithAttributes([kCTFontFamilyNameAttribute: n] as CFDictionary) }
        func names(_ a: CFArray?) -> [String] { ((a as? [CTFontDescriptor]) ?? []).map { CTFontDescriptorCopyAttribute($0, kCTFontNameAttribute) as! String } }
        let two = CTFontCollectionCreateWithFontDescriptors([family("Courier"), family("Courier")] as CFArray, nil)
        XCTAssertEqual(names(CTFontCollectionCreateMatchingFontDescriptors(two)).count, 8)
        XCTAssertEqual(Set(names(CTFontCollectionCreateMatchingFontDescriptorsWithOptions(two, [kCTFontCollectionRemoveDuplicatesOption: true] as CFDictionary))), ["Courier", "Courier-Bold", "Courier-Oblique", "Courier-BoldOblique"])
        XCTAssertGreaterThan(names(CTFontCollectionCreateMatchingFontDescriptors(CTFontCollectionCreateFromAvailableFonts(nil))).count, 200)
        XCTAssertEqual(CFCopyTypeIDDescription(CFGetTypeID(two)) as String, "CTFontCollection")
    }
    /// A typesetter that is told which way all goes doesn't ask the words.
    func testLinesAreSetTheWayThatIsSaid() throws {
        let t = words("ab, ", .systemFont(ofSize: 20)), usual = CTTypesetterCreateLine(CTTypesetterCreateWithAttributedString(t), CFRange())
        let other = CTTypesetterCreateLine(try XCTUnwrap(CTTypesetterCreateWithAttributedStringAndOptions(t, [kCTTypesetterOptionForcedEmbeddingLevel: 1] as CFDictionary)), CFRange())
        XCTAssertEqual(CTLineGetOffsetForStringIndex(usual, 0, nil), 0, accuracy: 0.01)
        XCTAssertGreaterThan(CTLineGetOffsetForStringIndex(other, 0, nil), 5)
        let run = (CTLineGetGlyphRuns(usual) as! [CTRun])[0]
        XCTAssertEqual(CTRunGetImageBounds(run, nil, CFRange()), CTLineGetImageBounds(usual, nil))
        XCTAssertLessThan(CTRunGetImageBounds(run, nil, CFRange(location: 0, length: 1)).width, 12)
    }
    func testReadingsOverWords() {
        let r = CTRubyAnnotationCreateWithAttributes(.center, .none, .before, "かんじ" as CFString, [kCTRubyAnnotationSizeFactorAttributeName: 0.4] as CFDictionary)
        XCTAssertEqual(CTRubyAnnotationGetTextForPosition(r, .before) as String?, "かんじ")
        XCTAssertNil(CTRubyAnnotationGetTextForPosition(r, .after))
        XCTAssertEqual(CTRubyAnnotationGetSizeFactor(r), 0.4, accuracy: 0.001)
        XCTAssertEqual(CTRubyAnnotationGetAlignment(r), .center)
        XCTAssertEqual(CTRubyAnnotationGetOverhang(r), .none)
    }
    @MainActor func testReadingsTakeRoom() {
        let font = UIFont(name: "HiraginoSans-W3", size: 24)!, key = NSAttributedString.Key(kCTRubyAnnotationAttributeName as String)
        let small = CTRubyAnnotationCreateWithAttributes(.auto, .auto, .before, "こころざし" as CFString, [:] as CFDictionary)
        let m = NSMutableAttributedString(attributedString: words("その志がある", font)), bare = m.size().width
        m.addAttribute(key, value: small, range: NSRange(location: 2, length: 1))
        // Five half letters over one need 36 of more room, of which each neighbour lends a quarter of a letter.
        XCTAssertEqual(m.size().width, bare + 24, accuracy: 0.1)
        XCTAssertEqual(CTLineGetTypographicBounds(CTLineCreateWithAttributedString(m), nil, nil, nil), bare + 24, accuracy: 0.1)
        // Lines of Core Text are higher for them, and those of a label are not.
        var up: CGFloat = 0
        _ = CTLineGetTypographicBounds(CTLineCreateWithAttributedString(m), &up, nil, nil)
        XCTAssertEqual(up, font.ascender + 12, accuracy: 0.1)
        let l = UILabel()
        l.attributedText = m
        XCTAssertEqual(l.intrinsicContentSize.height, 24, accuracy: 0.4)
        // They are drawn over the letters, also where no line has room for them.
        let image = UIGraphicsImageRenderer(size: CGSize(width: 240, height: 60)).image { _ in m.draw(at: CGPoint(x: 0, y: 30)) }, p = Pixels(image)
        XCTAssertTrue((48..<108).contains { x in (20..<28).contains { y in p.at(CGFloat(x), CGFloat(y))[3] > 0 } })
        XCTAssertFalse((0..<40).contains { x in (20..<28).contains { y in p.at(CGFloat(x), CGFloat(y))[3] > 0 } })
    }
    /// What a font of SwiftUI is somewhere, as an iPhone tells it.
    @MainActor func testFontsAreResolved() {
        let c = EnvironmentValues().fontResolutionContext
        func size(_ f: Font) -> CGFloat { f.resolve(in: c).pointSize }
        XCTAssertEqual([Font.body.scaled(by: 0.33), .title.scaled(by: 0.33), .caption2.scaled(by: 0.33), .system(size: 20).scaled(by: 0.33)].map(size), [5.5, 9.25, 3.75, 6.5])
        XCTAssertEqual(size(.body.pointSize(10).scaled(by: 2)), 20)
        func line(_ f: Font) -> CGFloat { let t = f.resolve(in: c).ctFont; return CTFontGetAscent(t) + CTFontGetDescent(t) + CTFontGetLeading(t) }
        XCTAssertEqual(line(.body.bold().scaled(by: 1.5)), 33, accuracy: 0.001)
        XCTAssertEqual(line(.system(size: 20).leading(.loose)), line(.system(size: 20)))
        // Bold letters go, and a weight that isn't bold stays.
        XCTAssertFalse(Font.body.weight(.heavy).bold(false).resolve(in: c).isBold)
        XCTAssertTrue(Font.headline.bold(false).resolve(in: c).isBold)
        XCTAssertEqual(Font.system(size: 20, weight: .medium).bold(false).resolve(in: c).weight.hashValue, Font.system(size: 20, weight: .medium).resolve(in: c).weight.hashValue)
        // Only one kind of small capitals is taken back, and letters that lean have none.
        let lower = Font.body.smallCaps().lowercaseSmallCaps(false).resolve(in: c)
        XCTAssertEqual([lower.isSmallCaps, lower.isLowercaseSmallCaps, lower.isUppercaseSmallCaps], [false, false, true])
        XCTAssertFalse(Font.body.italic().smallCaps().resolve(in: c).isSmallCaps)
        XCTAssertTrue(Font.body.italic().monospaced().resolve(in: c).isItalic)
        XCTAssertEqual(CTFontCopyPostScriptName(Font.body.monospaced().resolve(in: c).ctFont) as String, ".SFUIMono-Regular")
        XCTAssertNotEqual(Font.default, .body)
    }
}
