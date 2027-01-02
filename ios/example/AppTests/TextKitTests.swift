import CoreText
import NaturalLanguage
import SwiftUI
@_spi(Fingers) import UIKit
import XCTest

/// Text that an app lays out itself, with either of UIKit's two ways, and where lines and words end.
@MainActor final class TextKitTests: XCTestCase {
    private let font = UIFont.systemFont(ofSize: 17)
    private let words = "The quick brown fox jumps over the lazy dog and runs away from it\nSecond paragraph of it\n\nLast"
    private func newer(_ s: String, _ width: CGFloat = 200, _ a: [NSAttributedString.Key: Any] = [:]) -> (NSTextContentStorage, NSTextLayoutManager, NSTextContainer) {
        let k = NSTextContentStorage(), l = NSTextLayoutManager(), c = NSTextContainer(size: CGSize(width: width, height: 1e5))
        c.lineFragmentPadding = 0
        k.addTextLayoutManager(l)
        l.textContainer = c
        k.attributedString = NSAttributedString(string: s, attributes: a.merging([.font: font]) { $1 })
        return (k, l, c)
    }
    private func lines(_ s: String, _ width: CGFloat, _ set: (NSMutableParagraphStyle) -> Void) -> [String] {
        let p = NSMutableParagraphStyle(); set(p)
        let store = NSTextStorage(string: s, attributes: [.font: font, .paragraphStyle: p]), m = NSLayoutManager(), c = NSTextContainer(size: CGSize(width: width, height: 1e5))
        c.lineFragmentPadding = 0
        store.addLayoutManager(m)
        m.addTextContainer(c)
        var all: [String] = []
        m.enumerateLineFragments(forGlyphRange: m.glyphRange(for: c)) { _, _, _, r, _ in all.append((s as NSString).substring(with: r)) }
        return all
    }

    /// What a delegate hears of what a program writes, and what goes back and is done again: what comes back is chosen, and letters one after the other are one step.
    func testWhatGoesBackIsChosen() async throws {
        final class Ears: NSObject, UITextViewDelegate {
            var told = ""
            func textViewDidChangeSelection(_ t: UITextView) { told += " \(t.selectedRange.location)+\(t.selectedRange.length)" }
            func textViewDidChange(_ t: UITextView) { told += " changed" }
            func textView(_ t: UITextView, shouldChangeTextIn r: NSRange, replacementText s: String) -> Bool { told += " may \(r.location)+\(r.length) '\(s)'"; return true }
            func all() -> String { defer { told = "" }; return String(told.dropFirst()) }
        }
        let text = UITextView(frame: CGRect(x: 0, y: 0, width: 300, height: 300)), ears = Ears()
        (text.text, text.delegate) = ("The quick brown fox", ears)
        func does(_ at: NSRange, _ f: @escaping () -> Void) async throws -> [String] {
            text.selectedRange = at; _ = ears.all()
            var out: [String] = []
            for g in [f, { text.undoManager?.undo() }, { text.undoManager?.redo() }, { text.undoManager?.undo() }] { g(); out.append(ears.all()); await Task.yield(); try await Task.sleep(for: .milliseconds(5)) }
            XCTAssertEqual(text.text, "The quick brown fox")
            return Array(out.prefix(3))
        }
        func range(_ l: Int, _ n: Int) -> UITextRange { let a = text.position(from: text.beginningOfDocument, offset: l)!; return text.textRange(from: a, to: text.position(from: a, offset: n)!)! }
        func at(_ l: Int, _ n: Int = 0) -> NSRange { NSRange(location: l, length: n) }
        var told = try await does(at(4)) { for c in "abc" { text.insertText(String(c)) } }
        XCTAssertEqual(told, ["5+0 changed 6+0 changed 7+0 changed", "may 4+3 '' 4+0 4+0 changed", "may 4+0 'abc' 7+0 7+0 changed"])
        told = try await does(at(9)) { for _ in 0..<3 { text.deleteBackward() } }
        XCTAssertEqual(told, ["8+0 changed 7+0 changed 6+0 changed", "may 6+0 'ick' 6+3 6+3 changed", "may 6+3 '' 6+0 6+0 changed"])
        told = try await does(at(4, 5)) { text.deleteBackward() }
        XCTAssertEqual(told, ["3+0 changed", "may 3+0 ' quick' 3+6 3+6 changed", "may 3+6 '' 3+0 3+0 changed"], "a word takes the blank before it along")
        told = try await does(at(4, 5)) { text.insertText("x") }
        XCTAssertEqual(told, ["5+0 changed", "may 4+1 'quick' 4+5 4+5 changed", "may 4+5 'x' 5+0 5+0 changed"])
        told = try await does(at(0)) { text.replace(range(10, 5), withText: "red") }
        XCTAssertEqual(told, ["13+0 changed", "may 10+3 'brown' 10+5 10+5 changed", "may 10+5 'red' 13+0 13+0 changed"])
        // Who writes with the keys is asked about.
        text.selectedRange = at(4); _ = ears.all()
        let window = UIWindow.ofThePhone(); window.addSubview(text); window.makeKeyAndVisible(); text.becomeFirstResponder(); _ = ears.all()
        window.type(.keyboardB, "b")
        XCTAssertEqual(ears.all(), "may 4+0 'b' 5+0 changed")
        // One that doesn't scroll shows what is past its edge.
        XCTAssertTrue(text.clipsToBounds); text.isScrollEnabled = false; XCTAssertFalse(text.clipsToBounds)
        window.isHidden = true
    }
    /// The lines of a justified paragraph are chosen all together, and a word more stands in one where the blanks can make the room. The older layout takes what fits.
    func testJustifiedLinesAreChosenTogether() {
        let fox = "The quick brown fox jumps over the lazy dog and runs away from it, and then it comes back to sleep with the dog until the sun is up."
        func ends(_ s: String, _ width: CGFloat, hyphens: Float = 0) -> [Int] {
            let p = NSMutableParagraphStyle(); (p.alignment, p.hyphenationFactor) = (.justified, hyphens)
            let all = newer(s, width, [.paragraphStyle: p]); var out: [Int] = []
            all.1.enumerateTextLayoutFragments(from: nil, options: .ensuresLayout) { f in
                for line in f.textLineFragments { out.append(NSMaxRange(line.characterRange)); XCTAssertLessThanOrEqual(line.typographicBounds.width, width + 0.01) }
                return true
            }
            return out
        }
        XCTAssertEqual(ends(fox, 100), [10, 16, 26, 40, 53, 67, 79, 90, 104, 118, 132])
        XCTAssertEqual(ends(fox, 116), [10, 16, 31, 44, 58, 71, 85, 99, 112, 129, 132])
        XCTAssertEqual(ends(fox, 150), [16, 35, 53, 71, 90, 108, 129, 132])
        // 151.59 wide with its blanks as they are
        XCTAssertEqual(ends("Nobody knows why.", 150), [17])
        XCTAssertEqual(ends("Nobody knows why.", 149), [13, 17])
        XCTAssertEqual(lines("Nobody knows why.", 150) { $0.alignment = .justified }.count, 2)
        let label = UILabel(), p = NSMutableParagraphStyle(); p.alignment = .justified
        (label.attributedText, label.numberOfLines) = (NSAttributedString(string: "Nobody knows why.", attributes: [.font: font, .paragraphStyle: p]), 0)
        XCTAssertEqual(label.sizeThatFits(CGSize(width: 150, height: 1e4)), CGSize(width: 150, height: 61.0 / 3))
        // Words that are cut cost nothing there, and no line is wider than its room with its hyphen.
        let long = "Internationalization notwithstanding, extraordinary circumstances necessitate unconventional countermeasures."
        for w in stride(from: CGFloat(60), through: 220, by: 2) { XCTAssertEqual(ends(long, w, hyphens: 1).last, long.utf16.count) }
        XCTAssertEqual(ends(long, 76, hyphens: 1), [7, 13, 21, 28, 38, 45, 52, 58, 66, 71, 78, 83, 90, 97, 103, 109])
    }
    func testAParagraphIsAFragmentWithLines() {
        let (k, l, c) = newer(words)
        XCTAssertNil(c.layoutManager)
        XCTAssertTrue(c.textLayoutManager === l)
        var all: [[NSRange]] = [], last = -1.0
        l.enumerateTextLayoutFragments(from: nil, options: .ensuresLayout) { f in
            all.append(f.textLineFragments.map(\.characterRange))
            XCTAssertGreaterThan(f.layoutFragmentFrame.minY, last)
            last = f.layoutFragmentFrame.minY
            XCTAssertEqual(f.layoutFragmentFrame.height, f.textLineFragments.last!.typographicBounds.maxY, accuracy: 0.01)
            return true
        }
        XCTAssertEqual(all.map(\.count), [3, 1, 1, 1])
        XCTAssertEqual(all[0].reduce(0) { $0 + $1.length }, 66)
        XCTAssertEqual(all[3], [NSRange(location: 0, length: 4)])
        // Places are counted from the start of the document.
        let at = k.location(k.documentRange.location, offsetBy: 70)!
        XCTAssertEqual(k.offset(from: k.documentRange.location, to: l.textLayoutFragment(for: at)!.rangeInElement.location), 66)
        XCTAssertNil(k.location(k.documentRange.location, offsetBy: 1000))
    }
    func testASelectionGoesByWordsAndLines() {
        let (k, l, _) = newer(words)
        func at(_ i: Int) -> any NSTextLocation { k.location(k.documentRange.location, offsetBy: i)! }
        func units(_ r: NSTextRange?) -> [Int] { r.map { [k.offset(from: k.documentRange.location, to: $0.location), k.offset(from: k.documentRange.location, to: $0.endLocation)] } ?? [] }
        let nav = l.textSelectionNavigation, here = NSTextSelection(at(5), affinity: .downstream)
        func go(_ d: NSTextSelectionNavigation.Direction, _ to: NSTextSelectionNavigation.Destination, extending: Bool = false) -> [Int] { units(nav.destinationSelection(for: here, direction: d, destination: to, extending: extending, confined: false)?.textRanges.first) }
        XCTAssertEqual(go(.forward, .character), [6, 6])
        XCTAssertEqual(go(.forward, .word, extending: true), [5, 9])
        XCTAssertEqual(go(.backward, .word), [4, 4])
        XCTAssertEqual(go(.forward, .document), [94, 94])
        XCTAssertEqual(units(nav.textSelection(for: .word, enclosing: here).textRanges.first), [4, 9])
        XCTAssertEqual(units(nav.textSelection(for: .paragraph, enclosing: here).textRanges.first), [0, 66])
        XCTAssertEqual(nav.deletionRanges(for: here, direction: .backward, destination: .word, allowsDecomposition: false).map(units), [[4, 5]])
        var pieces = 0
        l.enumerateTextSegments(in: NSTextRange(location: at(5), end: at(75))!, type: .standard) { _, r, _, _ in pieces += 1; XCTAssertGreaterThan(r.width, 0); return true }
        XCTAssertEqual(pieces, 4)
    }
    private final class Told: NSObject, NSTextContentStorageDelegate, NSTextLayoutManagerDelegate {
        final class Own: NSTextLayoutFragment { static var drawn = 0; override func draw(at p: CGPoint, in c: CGContext) { Self.drawn += 1; super.draw(at: p, in: c) } }
        func textContentStorage(_ s: NSTextContentStorage, textParagraphWith r: NSRange) -> NSTextParagraph? {
            guard r.location == 66 else { return nil }
            return NSTextParagraph(attributedString: NSAttributedString(string: (s.attributedString!.string as NSString).substring(with: r), attributes: [.font: UIFont.systemFont(ofSize: 34)]))
        }
        func textContentManager(_ m: NSTextContentManager, shouldEnumerate e: NSTextElement, options: NSTextContentManager.EnumerationOptions) -> Bool { (e as? NSTextParagraph)?.attributedString.string != "\n" }
        func textLayoutManager(_ m: NSTextLayoutManager, textLayoutFragmentFor l: any NSTextLocation, in e: NSTextElement) -> NSTextLayoutFragment { Own(textElement: e, range: e.elementRange) }
    }
    func testADelegateShowsParagraphsItsWayAndLeavesSomeOut() {
        let (k, l, _) = newer(words), told = Told()
        var was: [CGFloat] = [], now: [CGFloat] = []
        l.enumerateTextLayoutFragments(from: nil) { was.append($0.layoutFragmentFrame.height); return true }
        (k.delegate, l.delegate) = (told, told)
        l.enumerateTextLayoutFragments(from: nil, options: .ensuresLayout) { now.append($0.layoutFragmentFrame.height); XCTAssertTrue($0 is Told.Own); return true }
        XCTAssertEqual(was.count, 4)
        XCTAssertEqual(now.count, 3)
        XCTAssertGreaterThan(now[1], was[1] * 2)
        XCTAssertEqual(l.usageBoundsForTextContainer.height, now.reduce(0, +), accuracy: 0.01)
        // The text itself is as it was.
        XCTAssertEqual(k.attributedString?.attribute(.font, at: 70, effectiveRange: nil) as? UIFont, font)
    }
    func testATextViewHasTheNewerLayoutUntilTheOlderIsAskedFor() {
        let v = UITextView(frame: CGRect(x: 0, y: 0, width: 200, height: 200)), told = Told()
        v.text = "One\nTwo"
        XCTAssertNotNil(v.textLayoutManager)
        XCTAssertTrue(v.textContainer.textLayoutManager === v.textLayoutManager)
        v.textLayoutManager?.delegate = told
        Told.Own.drawn = 0
        _ = UIGraphicsImageRenderer(size: v.bounds.size).image { c in v.layer.render(in: c.cgContext) }
        XCTAssertEqual(Told.Own.drawn, 2)
        XCTAssertTrue(v.layoutManager.textStorage === v.textStorage)
        XCTAssertNil(v.textLayoutManager)
        XCTAssertNil(UITextView(usingTextLayoutManager: false).textLayoutManager)
    }
    private final class Switch: NSTextAttachmentViewProvider {
        override init(textAttachment: NSTextAttachment, parentView: UIView?, textLayoutManager: NSTextLayoutManager?, location: any NSTextLocation) { super.init(textAttachment: textAttachment, parentView: parentView, textLayoutManager: textLayoutManager, location: location); tracksTextAttachmentViewBounds = true }
        override func loadView() { let v = UILabel(frame: CGRect(x: 0, y: 0, width: 60, height: 40)); v.text = "view"; view = v }
    }
    func testAViewStandsInTheText() {
        NSTextAttachment.registerViewProviderClass(Switch.self, forFileType: "dev.blinkrun.switch")
        let v = UITextView(frame: CGRect(x: 0, y: 0, width: 300, height: 200)), a = NSTextAttachment(data: nil, ofType: "dev.blinkrun.switch"), s = NSMutableAttributedString(string: "before ", attributes: [.font: font])
        s.append(NSAttributedString(attachment: a))
        s.append(NSAttributedString(string: " after", attributes: [.font: font]))
        v.attributedText = s
        v.layoutIfNeeded()
        let one = v.subviews.first { $0 is UILabel }
        XCTAssertEqual(one?.frame.size, CGSize(width: 60, height: 40))
        XCTAssertEqual(one?.frame.minX ?? 0, 5 + ("before " as NSString).size(withAttributes: [.font: font]).width, accuracy: 1)
        v.text = "nothing"
        v.layoutIfNeeded()
        XCTAssertNil(one?.superview)
    }
    private final class Rounded: NSLayoutManager {
        var grounds = 0, rules = 0
        override func fillBackgroundRectArray(_ r: UnsafePointer<CGRect>, count n: Int, forCharacterRange c: NSRange, color: UIColor) { grounds += n }
        override func drawUnderline(forGlyphRange g: NSRange, underlineType t: NSUnderlineStyle, baselineOffset: CGFloat, lineFragmentRect r: CGRect, lineFragmentGlyphRange l: NSRange, containerOrigin p: CGPoint) { rules += 1 }
    }
    private final class Asked: NSObject, NSLayoutManagerDelegate {
        func layoutManager(_ m: NSLayoutManager, shouldBreakLineByWordBeforeCharacterAt i: Int) -> Bool { (m.textStorage!.string as NSString).character(at: i - 1) != 0x3A }
        func layoutManager(_ m: NSLayoutManager, lineSpacingAfterGlyphAt: Int, withProposedLineFragmentRect: CGRect) -> CGFloat { 10 }
    }
    func testAnOwnLayoutManagerDrawsItsGroundsAndRules() {
        let s = NSTextStorage(string: "one two three four five", attributes: [.font: font, .backgroundColor: UIColor.red, .underlineStyle: 1]), m = Rounded(), c = NSTextContainer(size: CGSize(width: 100, height: 1e5)), asked = Asked()
        s.addLayoutManager(m)
        m.addTextContainer(c)
        let was = m.usedRect(for: c).height
        _ = UIGraphicsImageRenderer(size: CGSize(width: 100, height: 100)).image { _ in m.drawBackground(forGlyphRange: m.glyphRange(for: c), at: .zero); m.drawGlyphs(forGlyphRange: m.glyphRange(for: c), at: .zero) }
        XCTAssertGreaterThan(was, 30)
        XCTAssertGreaterThan(m.grounds, 0)
        XCTAssertGreaterThan(m.rules, 1)
        m.delegate = asked
        m.invalidateLayout(forCharacterRange: NSRange(location: 0, length: s.length), actualCharacterRange: nil)
        XCTAssertGreaterThanOrEqual(m.usedRect(for: c).height, was + 10)
    }
    private final class Heard: NSLayoutManager, NSLayoutManagerDelegate {
        var said: [String] = [], space: [CGFloat] = [0, 0, 0]
        func layoutManager(_ m: NSLayoutManager, lineSpacingAfterGlyphAt i: Int, withProposedLineFragmentRect r: CGRect) -> CGFloat { said.append("line \(i)"); return space[0] }
        func layoutManager(_ m: NSLayoutManager, paragraphSpacingBeforeGlyphAt i: Int, withProposedLineFragmentRect r: CGRect) -> CGFloat { said.append("before \(i)"); return space[1] }
        func layoutManager(_ m: NSLayoutManager, paragraphSpacingAfterGlyphAt i: Int, withProposedLineFragmentRect r: CGRect) -> CGFloat { said.append("after \(i)"); return space[2] }
        override func drawUnderline(forGlyphRange r: NSRange, underlineType t: NSUnderlineStyle, baselineOffset b: CGFloat, lineFragmentRect l: CGRect, lineFragmentGlyphRange g: NSRange, containerOrigin p: CGPoint) { said.append("under \(r.location) \(r.length) \((b * 10).rounded())") }
    }
    func testALayoutManagerAsksForTheRoomAroundLinesAndParagraphs() {
        let s = NSTextStorage(string: "The quick brown fox jumps over the lazy dog\nand internationalization runs away", attributes: [.font: font]), m = Heard(), c = NSTextContainer(size: CGSize(width: 130, height: 1e5))
        s.addLayoutManager(m)
        m.addTextContainer(c)
        m.delegate = m
        m.ensureLayout(for: c)
        XCTAssertEqual(Set(m.said.filter { !$0.hasPrefix("line") }), Set(["before 0", "after 43", "before 44"]))
        XCTAssertTrue(Set(["line 9", "line 19", "line 34", "line 42", "line 47"]).isSubset(of: m.said))
        m.space = [10, 7, 0]
        m.invalidateLayout(forCharacterRange: NSRange(location: 0, length: s.length), actualCharacterRange: nil)
        XCTAssertEqual(m.lineFragmentRect(forGlyphAt: 0, effectiveRange: nil).height, 37.287, accuracy: 0.01)
        XCTAssertEqual(m.lineFragmentRect(forGlyphAt: 12, effectiveRange: nil).height, 30.287, accuracy: 0.01)
        // Each part with its own attributes has its line, and the blank at the end of a line has none.
        m.delegate = nil
        s.addAttribute(.underlineStyle, value: 1, range: NSRange(location: 4, length: 12))
        s.addAttribute(.underlineColor, value: UIColor.red, range: NSRange(location: 4, length: 8))
        m.said = []
        _ = UIGraphicsImageRenderer(size: CGSize(width: 130, height: 200)).image { _ in m.drawGlyphs(forGlyphRange: m.glyphRange(for: c), at: .zero) }
        XCTAssertEqual(m.said, ["under 4 5 41.0", "under 10 2 41.0", "under 12 4 41.0"])
    }
    func testATextComesBackOutOfAnArchiveWithAllItsLooks() throws {
        let style = NSMutableParagraphStyle(), shadow = NSShadow(), picture = NSTextAttachment(image: UIGraphicsImageRenderer(size: CGSize(width: 4, height: 3)).image { _ in UIRectFill(CGRect(x: 0, y: 0, width: 4, height: 3)) })
        (style.alignment, style.headIndent, style.textLists, style.tabStops) = (.center, 12, [NSTextList(markerFormat: .decimal, options: 0)], [NSTextTab(textAlignment: .right, location: 50)])
        (shadow.shadowBlurRadius, shadow.shadowColor) = (3, UIColor.red)
        picture.bounds = CGRect(x: 0, y: -2, width: 9, height: 9)
        let t = NSMutableAttributedString(string: "Plain ", attributes: [.font: UIFont.preferredFont(forTextStyle: .body)])
        t.append(NSAttributedString(string: "bold", attributes: [.font: UIFont.boldSystemFont(ofSize: 20), .foregroundColor: UIColor.red, .paragraphStyle: style, .shadow: shadow]))
        t.append(NSAttributedString(string: String(repeating: " long", count: 60), attributes: [.font: UIFont(name: "Georgia", size: 12)!, .link: URL(string: "https://example.com")!, .underlineStyle: 1]))
        let whole = NSRange(location: 0, length: t.length), words = NSAttributedString(attributedString: t)
        t.append(NSAttributedString(attachment: picture))
        let back = try XCTUnwrap(NSKeyedUnarchiver.unarchivedObject(ofClass: NSAttributedString.self, from: NSKeyedArchiver.archivedData(withRootObject: t, requiringSecureCoding: true)))
        XCTAssertEqual(back.attributedSubstring(from: whole), words)
        let one = back.attribute(.attachment, at: whole.length, effectiveRange: nil) as? NSTextAttachment
        XCTAssertEqual(one?.bounds, picture.bounds)
        XCTAssertEqual(one?.image?.size, CGSize(width: 4, height: 3))
    }
    /// As an iPhone ends them: none of these could have been found one line after the other.
    func testGermanParagraphsHaveTheirLinesChosenAllAtOnce() {
        func lines(_ whole: String, _ width: CGFloat, _ style: UIFont.TextStyle = .body, _ alignment: NSTextAlignment = .natural, language: String = "de") -> String {
            let p = NSMutableParagraphStyle(), storage = NSTextContentStorage(), layout = NSTextLayoutManager(), box = NSTextContainer(size: CGSize(width: width, height: 10_000))
            (p.alignment, box.lineFragmentPadding) = (alignment, 0)
            storage.addTextLayoutManager(layout)
            layout.textContainer = box
            storage.attributedString = NSAttributedString(string: whole.replacingOccurrences(of: "|", with: ""), attributes: [.font: UIFont.preferredFont(forTextStyle: style), .paragraphStyle: p, NSAttributedString.Key("NSLanguage"): language])
            var found: [String] = []
            layout.enumerateTextLayoutFragments(from: layout.documentRange.location, options: .ensuresLayout) { f in
                for l in f.textLineFragments { found.append((l.attributedString.string as NSString).substring(with: l.characterRange)) }
                return true
            }
            return found.joined(separator: "|")
        }
        let update = "Mit der neuen Aktualisierung |können Sie Benachrichtigun|gen einzeln einstellen, Daten|schutzeinstellungen prüfen |und Ihre Wiedergabelisten |auf allen Geräten gleichzeitig |bearbeiten."
        XCTAssertEqual(lines(update, 230), update)
        XCTAssertEqual(lines(update, 230, language: "de-CH"), update)
        XCTAssertEqual(lines(update, 230, language: "nl"), "Mit der neuen Aktualisierung |können Sie |Benachrichtigungen einzeln |einstellen, |Datenschutzeinstellungen |prüfen und Ihre |Wiedergabelisten auf allen |Geräten gleichzeitig |bearbeiten.")
        let morning = "Am nächsten Morgen ging er früh aus |dem Haus, lief die lange Straße bis |zum Bahnhof hinunter und kaufte sich |am Zeitungsstand eine Wochenzeitung |und ein Butterbrot."
        XCTAssertEqual(lines(morning, 300), morning)
        // Centred words are cut only where one is wider than all of a line, and heavy ones between the words that they are made of.
        let centred = "Mit der neuen |Aktualisierung |können Sie |Benachrichtigungen |einzeln einstellen, |Datenschutzeinstel|lungen prüfen und |Ihre Wiedergabelisten |auf allen Geräten |gleichzeitig |bearbeiten."
        XCTAssertEqual(lines(centred, 170, .body, .center), centred)
        let heavy = "Die Geschwindigkeits|begrenzung auf der |Autobahn gilt für |Kraftfahrzeugführer ohne |Krankenversicherungskarte |und Sondergenehmigung"
        XCTAssertEqual(lines(heavy, 230, .headline), heavy)
    }
    func testWhereLinesEndGoesByTheStrategyAndTheFactor() {
        // A last word isn't left alone under one line.
        let s = "The quick brown fox jumps over"
        let plain = lines(s, 190) { $0.lineBreakStrategy = [] }, pushed = lines(s, 190) { $0.lineBreakStrategy = .pushOut }
        XCTAssertEqual(plain.count, 2)
        XCTAssertEqual(pushed.count, 2)
        XCTAssertLessThanOrEqual(pushed[0].count, plain[0].count)
        XCTAssertEqual(pushed.joined(), s)
        // A factor cuts words where a line is emptier than it says.
        let long = "An extraordinarily internationalization", whole = lines(long, 160) { _ in }, cut = lines(long, 160) { $0.hyphenationFactor = 1 }
        XCTAssertEqual(whole.first, "An extraordinarily ")
        XCTAssertGreaterThan(cut[0].count, whole[0].count)
        // A paragraph of one line, and one that ends at any letter.
        XCTAssertEqual(lines(long + "\nnext", 100) { $0.lineBreakMode = .byTruncatingTail }.count, 2)
        XCTAssertEqual(lines("abcdefghijklmnopqrstuvwxyz", 100) { $0.lineBreakMode = .byCharWrapping }.joined(), "abcdefghijklmnopqrstuvwxyz")
    }
    func testCoreFoundationCutsWordsAndSentences() {
        func cuts(_ w: String, _ l: String) -> String {
            let n = w.utf16.count, loc = Locale(identifier: l) as CFLocale
            var k = n, all: [Int] = []
            while true { var c: UTF32Char = 0; k = CFStringGetHyphenationLocationBeforeIndex(w as CFString, k, CFRangeMake(0, n), 0, loc, &c); if k <= 0 { break }; all.append(k) }
            return w.utf16.enumerated().map { i, u in (all.contains(i) ? "-" : "") + String(utf16CodeUnits: [u], count: 1) }.joined()
        }
        // As an iPhone with iOS 27.2 cuts them.
        XCTAssertEqual([cuts("information", "en"), cuts("server", "en"), cuts("conteúdo", "pt_BR"), cuts("Bluetooth", "pt_BR"), cuts("región", "es")], ["in-for-ma-tion", "server", "con-teú-do", "Blue-tooth", "re-gión"])
        XCTAssertTrue(CFStringIsHyphenationAvailableForLocale(Locale(identifier: "de") as CFLocale))
        XCTAssertFalse(CFStringIsHyphenationAvailableForLocale(Locale(identifier: "ja") as CFLocale))
        func tokens(_ s: String, _ unit: CFOptionFlags) -> [String] {
            let t = CFStringTokenizerCreate(nil, s as CFString, CFRangeMake(0, s.utf16.count), unit, nil)
            var all: [String] = []
            while CFStringTokenizerAdvanceToNextToken(t) != [] { let r = CFStringTokenizerGetCurrentTokenRange(t); all.append((s as NSString).substring(with: NSRange(location: r.location, length: r.length))) }
            return all
        }
        XCTAssertEqual(tokens("Hello, big world.", kCFStringTokenizerUnitWord), ["Hello", "big", "world"])
        XCTAssertEqual(tokens("ภาษาไทยง่าย", kCFStringTokenizerUnitWord), ["ภาษาไทย", "ง่าย"])
    }
    /// Each as a simulator of iOS 27.2 cuts it.
    /// The ground of marked words reaches two points beyond them, and a view that draws it is still one of the newer layout.
    func testMarkedWordsHaveAGround() throws {
        final class Hears: UITextView { var drawn: [NSRange] = []; override func drawTextHighlightBackground(for r: NSTextRange, origin: CGPoint) {
            guard let m = textLayoutManager else { return }
            drawn.append(NSRange(location: m.offset(from: m.documentRange.location, to: r.location), length: m.offset(from: r.location, to: r.endLocation)))
            super.drawTextHighlightBackground(for: r, origin: origin)
        } }
        let t = Hears(frame: CGRect(x: 0, y: 0, width: 300, height: 100)), s = NSMutableAttributedString(string: "before marked words after", attributes: [.font: UIFont.systemFont(ofSize: 17), .foregroundColor: UIColor.black])
        s.addAttributes([.textHighlightStyle: NSAttributedString.TextHighlightStyle.default, .textHighlightColorScheme: NSAttributedString.TextHighlightColorScheme.pink], range: NSRange(location: 7, length: 12))
        (t.attributedText, t.backgroundColor) = (s, .white)
        let w = UIWindow(frame: CGRect(x: 0, y: 0, width: 300, height: 100))
        w.addSubview(t)
        w.isHidden = false
        let p = Pixels(UIGraphicsImageRenderer(size: w.bounds.size, format: .init(for: UITraitCollection(displayScale: 1))).image { _ in w.drawHierarchy(in: w.bounds, afterScreenUpdates: true) })
        XCTAssertEqual(t.drawn.first, NSRange(location: 0, length: 25))
        XCTAssertNotNil(t.textLayoutManager)
        let from = t.caretRect(for: try XCTUnwrap(t.position(from: t.beginningOfDocument, offset: 7))).midX, to = t.caretRect(for: try XCTUnwrap(t.position(from: t.beginningOfDocument, offset: 19))).midX
        func isGround(_ x: CGFloat) -> Bool { let c = p.at(x, 10).prefix(3).map(Int.init); return c[0] > 250 && c[1] < 230 && c[2] < 235 }
        XCTAssertFalse(isGround(from - 4))
        XCTAssertTrue(isGround(from + 3))
        XCTAssertTrue(isGround(to - 1))
        XCTAssertFalse(isGround(to + 4))
        w.isHidden = true
    }
    /// Where the surroundings say so, a paragraph begins at the side of the phone's language, and not at that of its own words.
    func testTheSideOfAParagraphMayBeThePhones() throws {
        let t = UITextView(frame: CGRect(x: 0, y: 0, width: 300, height: 60)), w = UIWindow(frame: t.frame)
        t.font = .systemFont(ofSize: 17)
        t.text = "מילים בעברית"
        w.addSubview(t)
        w.isHidden = false
        XCTAssertGreaterThan(t.caretRect(for: t.beginningOfDocument).minX, 280)
        t.traitOverrides.resolvesNaturalAlignmentWithBaseWritingDirection = false
        w.layoutIfNeeded()
        XCTAssertEqual(t.caretRect(for: t.beginningOfDocument).minX, 101, accuracy: 1)
        XCTAssertEqual(t.textLayoutManager?.resolvesNaturalAlignmentWithBaseWritingDirection, false)
        w.isHidden = true
    }
    func testWordsAreFoundWithoutBlanksAndTagged() {
        func words(_ s: String) -> String {
            let t = NLTokenizer(unit: .word)
            t.string = s
            return t.tokens(for: s.startIndex..<s.endIndex).map { s[$0] }.joined(separator: "|")
        }
        for s in ["新しい|メッセージ|が|届き|まし|た", "彼女|は|毎朝|コーヒー|を|飲み|ながら|新聞|を|読む", "今天|天气|很|好", "中华|人民|共和国|成立|于|1949|年", "กรุณา|ใส่|รหัสผ่าน", "วันนี้|อากาศ|ดีมาก", "안녕하세요|세계"] {
            XCTAssertEqual(words(s.replacingOccurrences(of: s.hasPrefix("안") ? "" : "|", with: "").replacingOccurrences(of: "|", with: " ")), s)
        }
        let s = "It's 3.50 (or 2 €). 😀 Mail a@b.co\nok"
        XCTAssertEqual(words(s), "It's|3.50|or|2|😀|Mail|a|b|co|ok")
        var kinds: [UInt] = []
        let t = NLTokenizer(unit: .word)
        t.string = s
        t.enumerateTokens(in: s.startIndex..<s.endIndex) { kinds.append($1.rawValue); return true }
        XCTAssertEqual(kinds, [0, 3, 0, 1, 4, 0, 0, 0, 0, 0])
        let g = NLTagger(tagSchemes: [.tokenType, .language, .script])
        g.string = "It's 2 €. 😀"
        func tags(_ k: NLTagScheme, _ u: NLTokenUnit = .word, _ o: NLTagger.Options = []) -> [String] { let s = g.string!; return g.tags(in: s.startIndex..<s.endIndex, unit: u, scheme: k, options: o).map { "\(s[$0.1])=\($0.0?.rawValue ?? "-")" } }
        XCTAssertEqual(tags(.tokenType), ["It=Word", "'s=Word", " =Whitespace", "2=Word", " =Whitespace", "€=Other", ".=Punctuation", " =Whitespace", "😀=Other"])
        XCTAssertEqual(tags(.language, .word, [.omitWhitespace, .omitPunctuation, .omitOther]), ["It=en", "'s=en", "2=-"])
        g.string = "私はiPhoneが好きです。"
        XCTAssertEqual(tags(.script), ["私=Jpan", "は=Jpan", "iPhone=Latn", "が=Jpan", "好き=Jpan", "です=Jpan", "。=-"])
        XCTAssertEqual(tags(.script, .sentence), ["私はiPhoneが好きです。=Jpan"])
        XCTAssertEqual(tags(.tokenType, .document), ["私はiPhoneが好きです。=-"])
    }
    func testATokenizerFindsWordsSentencesAndLines() {
        let v = UITextView(frame: CGRect(x: 0, y: 0, width: 150, height: 300)), all = "Hello, big world. Again here\nand there"
        v.font = font
        v.text = all
        v.layoutIfNeeded()
        func p(_ i: Int) -> UITextPosition { v.position(from: v.beginningOfDocument, offset: i)! }
        let t = v.tokenizer, forward = UITextDirection.storage(.forward), back = UITextDirection.storage(.backward)
        func around(_ i: Int, _ g: UITextGranularity, _ d: UITextDirection) -> String? { t.rangeEnclosingPosition(p(i), with: g, inDirection: d).flatMap { v.text(in: $0) } }
        XCTAssertEqual([around(8, .word, forward), around(5, .word, back), around(5, .word, forward)], ["big", "Hello", nil])
        XCTAssertEqual(around(20, .sentence, forward), "Again here")
        // Before the line break a place is still in what it ends, and the last of a text is in its last line.
        XCTAssertEqual([around(28, .sentence, forward), around(28, .paragraph, forward), around(all.utf16.count, .line, forward), around(all.utf16.count, .paragraph, forward)], ["Again here", "Hello, big world. Again here", "and there", nil])
        XCTAssertNil(around(3, .character, forward))
        XCTAssertEqual(around(3, .character, back), "l")
        XCTAssertEqual(around(33, .paragraph, forward), "and there")
        XCTAssertEqual(t.position(from: p(8), toBoundary: .word, inDirection: forward).map { v.offset(from: v.beginningOfDocument, to: $0) }, 10)
        XCTAssertTrue(t.isPosition(p(10), atBoundary: .word, inDirection: forward))
        XCTAssertFalse(t.isPosition(p(9), atBoundary: .word, inDirection: forward))
        XCTAssertEqual(around(30, .line, forward), "and there")
    }
    func testWordsAreMeasuredAsLargeAsTheyAreWhateverAContextAllows() {
        let c = NSStringDrawingContext(), s = "Words that are too long for it" as NSString
        c.minimumScaleFactor = 0.5
        let r = s.boundingRect(with: CGSize(width: 180, height: 22), options: .usesLineFragmentOrigin, attributes: [.font: font], context: c)
        XCTAssertEqual(c.actualScaleFactor, 1)
        XCTAssertEqual(c.totalBounds, r)
        XCTAssertEqual([r.width, r.height].map { ($0 * 100).rounded() }, [17824, 2029])
    }

    /// What a paragraph keeps free at its start is at the right where it is read from there, and the blank that a line was broken at goes out past its left end.
    func testParagraphsFromTheRightKeepTheirStartFreeThere() {
        func used(_ a: NSTextAlignment, _ way: NSWritingDirection, _ width: CGFloat = 120) -> ([[CGFloat]], [CGFloat]) {
            let p = NSMutableParagraphStyle()
            (p.alignment, p.baseWritingDirection, p.firstLineHeadIndent, p.headIndent) = (a, way, 20, 30)
            let words = NSAttributedString(string: "שלום עולם זה משפט ארוך שנשבר לכמה שורות", attributes: [.font: UIFont.systemFont(ofSize: 17), .paragraphStyle: p])
            let store = NSTextStorage(attributedString: words), m = NSLayoutManager(), c = NSTextContainer(size: CGSize(width: width, height: 1e4))
            c.lineFragmentPadding = 0; store.addLayoutManager(m); m.addTextContainer(c)
            var out: [[CGFloat]] = []
            m.enumerateLineFragments(forGlyphRange: m.glyphRange(for: c)) { _, r, _, _, _ in out.append([r.minX, r.width]) }
            let k = NSTextContentStorage(), l = NSTextLayoutManager(), d = NSTextContainer(size: CGSize(width: width, height: 1e4))
            d.lineFragmentPadding = 0; k.addTextLayoutManager(l); l.textContainer = d; k.attributedString = words
            var frame = CGRect.zero
            l.enumerateTextLayoutFragments(from: l.documentRange.location, options: .ensuresLayout) { frame = $0.layoutFragmentFrame; return true }
            return (out, [frame.minX, frame.width])
        }
        func equal(_ a: ([[CGFloat]], [CGFloat]), _ b: ([[CGFloat]], [CGFloat]), line: UInt = #line) {
            XCTAssertEqual(a.0.count, b.0.count, line: line)
            for (x, y) in zip(a.0.flatMap { $0 } + a.1, b.0.flatMap { $0 } + b.1) { XCTAssertEqual(x, y, accuracy: 0.02, line: line) }
        }
        equal(used(.right, .rightToLeft), ([[0.175, 99.825], [3.257, 86.743], [35.431, 54.569], [5.540, 84.460]], [0.175, 99.825]))
        equal(used(.left, .rightToLeft), ([[0, 95.476], [0, 82.394], [0, 50.220], [0, 84.460]], [0, 95.476]))
        equal(used(.center, .rightToLeft), ([[0, 97.738], [0, 86.197], [15.541, 54.569], [2.770, 84.460]], [0, 97.738]))
        // Where the style doesn't say which way it goes, the newer layout keeps the left side free, and puts the words at the right.
        equal(used(.natural, .natural, 500), ([[0, 325.598]], [174.402, 325.598]))
        equal(used(.natural, .rightToLeft, 500), ([[154.402, 325.598]], [154.402, 325.598]))
    }

    /// A container that is full ends the text, or hands it on to the next one. As a simulator says.
    func testFullContainersHandTheTextOn() {
        let words = "The quick brown fox jumps over the lazy dog and runs away from it.\nThen it comes back to sleep, and the dog with it, until the sun is up.\n\nNobody knows why.\n"
        let look: [NSAttributedString.Key: Any] = [.font: UIFont.systemFont(ofSize: 17)]
        let store = NSTextStorage(string: words, attributes: look), m = NSLayoutManager(), all = (0..<4).map { _ in NSTextContainer(size: CGSize(width: 150, height: 70)) }
        store.addLayoutManager(m); all.forEach(m.addTextContainer)
        XCTAssertEqual(all.map { m.glyphRange(for: $0) }, [NSRange(location: 0, length: 53), NSRange(location: 53, length: 47), NSRange(location: 100, length: 39), NSRange(location: 139, length: 18)])
        XCTAssertEqual(all.map { ($0.size.height > 0 ? m.usedRect(for: $0).width : 0) * 10 }.map { $0.rounded() }, [1500, 1500, 1479, 1274])
        XCTAssertTrue(m.textContainer(forGlyphAt: 120, effectiveRange: nil) === all[2])
        XCTAssertTrue(m.extraLineFragmentTextContainer === all[3])
        XCTAssertEqual(m.boundingRect(forGlyphRange: NSRange(location: 0, length: 157), in: all[0]).width, 140, accuracy: 0.01)
        // With a container less there is no room for the end.
        m.removeTextContainer(at: 1)
        var left = NSRange()
        XCTAssertNil(m.textContainer(forGlyphAt: 150, effectiveRange: &left))
        XCTAssertEqual(left, NSRange(location: 139, length: 18))
        XCTAssertEqual(m.glyphIndex(for: CGPoint(x: 60, y: 900), in: all[3]), 138)
        // One that is too low for a line has one all the same, and one that ends in dots has the rest of the paragraph.
        func lines(_ h: CGFloat, _ mode: NSLineBreakMode) -> [Int] {
            let s = NSTextStorage(string: words, attributes: look), m = NSLayoutManager(), c = NSTextContainer(size: CGSize(width: 150, height: h))
            c.lineBreakMode = mode; s.addLayoutManager(m); m.addTextContainer(c)
            var out: [Int] = []
            m.enumerateLineFragments(forGlyphRange: m.glyphRange(for: c)) { _, _, _, r, _ in out.append(r.length) }
            return withExtendedLifetime(s) { out }
        }
        XCTAssertEqual(lines(10, .byWordWrapping), [16])
        XCTAssertEqual(lines(70, .byWordWrapping), [16, 19, 18])
        XCTAssertEqual(lines(70, .byTruncatingTail), [16, 19, 32])
        // The newer layout has no fragments for what there is no room for, and cuts the last one.
        func fragments(_ h: CGFloat, _ most: Int = 0) -> [[Int]] {
            let (k, l, c) = newer(words, 150, look)
            (c.size.height, c.maximumNumberOfLines, c.lineFragmentPadding) = (h, most, 5)
            var out: [[Int]] = []
            l.enumerateTextLayoutFragments(from: l.documentRange.location, options: .ensuresLayout) { f in
                out.append([k.offset(from: k.documentRange.location, to: f.rangeInElement.endLocation), Int(f.layoutFragmentFrame.height.rounded())]); return true
            }
            return out
        }
        XCTAssertEqual(fragments(0), [[67, 81], [138, 81], [139, 20], [157, 41]])
        XCTAssertEqual(fragments(41), [[35, 41]])
        XCTAssertEqual(fragments(0, 2), [[35, 41]])
        XCTAssertEqual(fragments(15), [[16, 15]])
    }

    /// One that doesn't scroll has as much room for its words as it is high, and wants as much as they take without an end at the right.
    @MainActor func testATextViewThatDoesNotScrollHasNoMoreThanItShows() {
        for newer in [true, false] {
            let v = UITextView(usingTextLayoutManager: newer)
            v.frame = CGRect(x: 0, y: 0, width: 185, height: 60)
            v.font = .systemFont(ofSize: 15)
            v.text = "The quick brown fox jumps over the lazy dog, and then it sleeps in the shade of an old tree.\nTwo\nThree\nFour"
            v.isScrollEnabled = false
            v.layoutIfNeeded()
            func near(_ a: CGSize, _ b: CGSize, _ what: String) { XCTAssertEqual(a.width, b.width, accuracy: 0.01, what); XCTAssertEqual(a.height, b.height, accuracy: 0.01, what) }
            near(v.textContainer.size, CGSize(width: 185, height: 44), "container")
            XCTAssertTrue(v.textContainer.heightTracksTextView)
            near(v.contentSize, CGSize(width: 185, height: 60), "content")
            near(v.intrinsicContentSize, CGSize(width: 631.333, height: 87.667), "own size")
            near(v.sizeThatFits(CGSize(width: 185, height: 1000)), CGSize(width: 181.333, height: 141.333), "fits")
            // A place that isn't laid out has no line.
            let end = v.caretRect(for: v.endOfDocument)
            XCTAssertEqual([end.minX, end.minY, end.width], [0, -1, newer ? 0 : 2])
            XCTAssertEqual(end.height, 1.667, accuracy: 0.01)
            v.isScrollEnabled = true
            XCTAssertFalse(v.textContainer.heightTracksTextView)
            XCTAssertGreaterThan(v.textContainer.size.height, 1e6)
            v.layoutIfNeeded()
            near(v.contentSize, CGSize(width: 185, height: 142), "content that scrolls")
            XCTAssertEqual(v.intrinsicContentSize, CGSize(width: -1, height: -1))
        }
    }
    /// Constraints that give it a width give it the height that its words take there.
    @MainActor func testATextViewThatDoesNotScrollGrowsWithItsWords() {
        let over = UIView(frame: CGRect(x: 0, y: 0, width: 300, height: 500)), v = UITextView()
        v.isScrollEnabled = false
        v.font = .systemFont(ofSize: 15)
        v.text = "The quick brown fox jumps over the lazy dog, and then it sleeps in the shade of an old tree.\nTwo\nThree\nFour"
        v.translatesAutoresizingMaskIntoConstraints = false
        over.addSubview(v)
        NSLayoutConstraint.activate([v.topAnchor.constraint(equalTo: over.topAnchor), v.leadingAnchor.constraint(equalTo: over.leadingAnchor), v.widthAnchor.constraint(equalToConstant: 185)])
        over.layoutIfNeeded()
        XCTAssertEqual(v.frame.height, 141.333, accuracy: 0.01)
        v.text = "One"
        over.layoutIfNeeded()
        XCTAssertEqual(v.frame.height, 34, accuracy: 0.34)
    }
    /// A step up is half of how far the font goes up, on whole points, and the letters are as large as the others.
    @MainActor func testSuperscriptsMakeTheirLineHigher() {
        for (font, step, size) in [(UIFont.systemFont(ofSize: 17), 1, CGSize(width: 42, height: 29.333)), (.systemFont(ofSize: 17), -1, CGSize(width: 42, height: 28.333)), (.systemFont(ofSize: 17), 2, CGSize(width: 42, height: 37.333)), (UIFont(name: "Times New Roman", size: 12)!, 1, CGSize(width: 27, height: 19.333)), (UIFont(name: "Helvetica", size: 30)!, 2, CGSize(width: 72, height: 62.667))] {
            let t = NSMutableAttributedString(string: "x", attributes: [.font: font])
            t.append(NSAttributedString(string: "23", attributes: [.font: font, .init("NSSuperScript"): step]))
            t.append(NSAttributedString(string: " y", attributes: [.font: font]))
            let l = UILabel()
            l.attributedText = t
            l.sizeToFit()
            XCTAssertEqual(l.frame.width, size.width, accuracy: 0.01, "\(font.fontName) \(step)")
            XCTAssertEqual(l.frame.height, size.height, accuracy: 0.01, "\(font.fontName) \(step)")
        }
    }
    /// Only the newer layout of a text view knows lists, and the empty line after the last item isn't in it.
    @MainActor func testListsAreForTextViews() {
        let p = NSMutableParagraphStyle(), font = UIFont(name: "Times New Roman", size: 12)!
        p.textLists = [NSTextList(markerFormat: .decimal, options: 0)]
        let t = NSAttributedString(string: "One\nTwo\n", attributes: [.font: font, .paragraphStyle: p, .kern: 0]), l = UILabel(), v = UITextView(usingTextLayoutManager: true)
        l.numberOfLines = 0
        l.attributedText = t
        XCTAssertEqual(l.sizeThatFits(CGSize(width: 190, height: 1000)).width, 22, accuracy: 0.01)
        v.frame = CGRect(x: 0, y: 0, width: 190, height: 110)
        v.attributedText = t
        XCTAssertEqual(v.sizeThatFits(CGSize(width: 190, height: 1000)).width, 68, accuracy: 0.01)
        func x(_ i: Int) -> CGFloat { v.caretRect(for: v.position(from: v.beginningOfDocument, offset: i)!).minX }
        XCTAssertEqual(x(0), 40, accuracy: 0.01)
        // "Tw" is as wide as both letters are, where somebody says that nothing moves them.
        XCTAssertEqual(x(5), 47.333, accuracy: 0.01)
        XCTAssertEqual(x(8), 4, accuracy: 0.01)
        // Words that are drawn stand further in too, but are no wider for it: they break where less room is left.
        XCTAssertEqual(t.boundingRect(with: CGSize(width: 190, height: 1000), options: .usesLineFragmentOrigin, context: nil).width, 21.996, accuracy: 0.01)
        let long = NSAttributedString(string: "First of the items in this list", attributes: [.font: UIFont.systemFont(ofSize: 17), .paragraphStyle: p])
        XCTAssertEqual(long.boundingRect(with: CGSize(width: 200, height: 1000), options: .usesLineFragmentOrigin, context: nil).width, 149.5, accuracy: 0.01)
        XCTAssertEqual(long.size().width, 203.16, accuracy: 0.01)
    }
    @MainActor func testAFieldWithNothingInItHasRoomForALine() {
        let f = UITextField()
        for (size, empty, one) in [(8, 22, 11.333), (12, 22, 16), (40, 48, 49.667)] as [(CGFloat, CGFloat, CGFloat)] {
            f.font = .systemFont(ofSize: size)
            f.text = ""
            XCTAssertEqual(f.intrinsicContentSize.height, empty, accuracy: 0.01)
            f.text = " "
            XCTAssertEqual(f.intrinsicContentSize.height, one, accuracy: 0.01)
        }
    }
    /// Marks of direction and the like take no room, and nothing is drawn for them, whatever a font has there.
    func testMarksWithoutWidthAreNotSeen() {
        func look(_ s: String) -> Data? {
            let a = NSAttributedString(string: s, attributes: [.font: UIFont.systemFont(ofSize: 20)])
            return UIGraphicsImageRenderer(size: CGSize(width: 80, height: 30)).image { _ in a.draw(at: .zero) }.pngData()
        }
        let plain = look("ab"), none = look("")
        XCTAssertNotEqual(plain, none)
        for c in ["\u{200B}", "\u{200D}", "\u{200E}", "\u{2060}", "\u{2066}", "\u{2069}", "\u{FEFF}", "\u{E0041}"] {
            XCTAssertEqual(look("a" + c + "b"), plain, "\(c.unicodeScalars.first!.value)")
            XCTAssertEqual(look(c), none, "\(c.unicodeScalars.first!.value)")
        }
        XCTAssertEqual(look("\u{200F}"), none)
        XCTAssertEqual(look("\u{61C}"), none)
    }
    /// Dots stand for the first letter that is gone: beside Chinese they are as wide as one, and a view asks for the room that was kept for them.
    func testDotsAreAsWideAsTheLetterTheyStandFor() {
        func used(_ w: CGFloat, _ lines: Int, _ mode: NSLineBreakMode) -> (all: CGFloat, last: CGFloat) {
            let store = NSTextStorage(string: "漢字仮名交じり文の長い文章です", attributes: [.font: UIFont.systemFont(ofSize: 17)]), m = NSLayoutManager(), c = NSTextContainer(size: CGSize(width: w, height: 1e5))
            (c.lineFragmentPadding, c.maximumNumberOfLines, c.lineBreakMode) = (0, lines, mode); store.addLayoutManager(m); m.addTextContainer(c)
            let all = m.glyphRange(for: c)
            return withExtendedLifetime(store) { (m.usedRect(for: c).width, m.lineFragmentUsedRect(forGlyphAt: NSMaxRange(all) - 1, effectiveRange: nil).width) }
        }
        for (w, lines, mode, all, last) in [(100, 1, NSLineBreakMode.byTruncatingTail, 97.5, 97.5), (150, 1, .byTruncatingTail, 149.49, 133.36), (100, 2, .byTruncatingHead, 98.21, 95.33), (60, 2, .byTruncatingTail, 50.55, 46.95), (100, 1, .byTruncatingMiddle, 99.66, 99.66)] as [(CGFloat, Int, NSLineBreakMode, CGFloat, CGFloat)] {
            let u = used(w, lines, mode)
            XCTAssertEqual(u.all, all, accuracy: 0.03)
            XCTAssertEqual(u.last, last, accuracy: 0.03)
        }
        func wide(_ w: CGFloat, _ lines: Int) -> CGFloat { UIHostingController(rootView: Text("漢字仮名交じり文の長い文章です").font(.system(size: 17)).lineLimit(lines)).sizeThatFits(in: CGSize(width: w, height: 1000)).width }
        XCTAssertEqual(wide(100, 2), 99, accuracy: 0.01)
        XCTAssertEqual(wide(220, 1), 212.667, accuracy: 0.01)
    }
    /// Lines that a choice has all of take the whole width of the container, wherever their letters stand; in the older layout they are one piece, in the newer the space over a line is a part of it.
    func testWholeLinesOfAChoice() {
        let words = "The quick brown fox jumps over the lazy dog and runs away from it, and then it comes back to sleep with the dog until the sun is up.\nNobody knows why.\n\nThe end of it is this one."
        func rects(_ older: Bool, _ a: Int, _ b: Int, _ change: (UITextView, NSMutableParagraphStyle) -> Void = { _, _ in }) -> [[CGFloat]] {
            let v = UITextView(usingTextLayoutManager: !older), p = NSMutableParagraphStyle()
            v.frame = CGRect(x: 0, y: 0, width: 160, height: 400)
            change(v, p)
            v.attributedText = NSAttributedString(string: words, attributes: [.font: UIFont.systemFont(ofSize: 17), .paragraphStyle: p])
            let from = v.position(from: v.beginningOfDocument, offset: a)!, to = v.position(from: v.beginningOfDocument, offset: b)!
            return v.selectionRects(for: v.textRange(from: from, to: to)!).map { r in [r.rect.minX, r.rect.minY, r.rect.width, r.rect.height].map { ($0 * 3).rounded() / 3 } }
        }
        func same(_ a: [[CGFloat]], _ b: [[CGFloat]], line: UInt = #line) { XCTAssertEqual(a.count, b.count, "\(a)", line: line); for (x, y) in zip(a, b) { for (i, j) in zip(x, y) { XCTAssertEqual(i, j, accuracy: 0.34, "\(a)", line: line) } } }
        same(rects(true, 5, 90), [[48.33, 7, 106.67, 21.33], [5, 28.33, 150, 60.67], [5, 89, 148.67, 21], [47.67, 7, 0, 22], [5.33, 108.33, 0, 22]])
        same(rects(false, 5, 90) { $1.alignment = .center }, [[60.33, 7, 94.67, 21.33], [5, 28.33, 150, 20.33], [5, 48.67, 150, 20.33], [5, 69, 150, 20], [5, 89, 150, 21]])
        same(rects(false, 21, 90) { $1.lineSpacing = 4 }, [[36, 31.33, 119, 21.33], [5, 52.67, 150, 24.33], [5, 77, 150, 24], [5, 101, 148.67, 25]])
        same(rects(false, 21, 53) { v, _ in v.textContainer.exclusionPaths = [UIBezierPath(rect: CGRect(x: 90, y: 30, width: 70, height: 50))] }.prefix(2).map { $0 }, [[36, 27.33, 119, 21.33], [5, 48.67, 150, 20.33]])
        let v = UITextView(frame: CGRect(x: 0, y: 0, width: 160, height: 400))
        (v.font, v.text) = (.systemFont(ofSize: 17), words)
        func at(_ x: CGFloat, _ y: CGFloat) -> Int { v.offset(from: v.beginningOfDocument, to: v.closestPosition(to: CGPoint(x: x, y: y))!) }
        XCTAssertEqual([at(159, 0), at(159, 30), at(0, 260), at(0, 300)], [16, 35, 174, 178], "a line ends after its blank, and under the text is its end")
    }
    /// Lines that are read from the right are picked up to the edge, and the blanks they end in don't go past it.
    func testLinesFromTheRightArePickedUpToTheEdge() {
        func rects(_ v: UITextView, _ r: NSRange) -> [CGRect] {
            (v.font, v.textColor, v.isScrollEnabled) = (.systemFont(ofSize: 17), .black, false)
            v.frame = CGRect(x: 0, y: 0, width: 200, height: 100)
            v.layoutIfNeeded()
            let a = v.position(from: v.beginningOfDocument, offset: r.location)!, b = v.position(from: a, offset: r.length)!
            return v.selectionRects(for: v.textRange(from: a, to: b)!).map(\.rect).filter { $0.width > 0 }
        }
        let words = "שלום abc עולם ועוד words in מילים כמה שורות של טקסט", newer = UITextView(usingTextLayoutManager: true), older = UITextView(usingTextLayoutManager: false)
        (newer.text, older.text) = (words, words)
        let all = rects(newer, NSRange(location: 0, length: 51))
        XCTAssertEqual(all.count, 3)
        for r in all.dropLast() { XCTAssertEqual(r.minX, 5, accuracy: 0.01); XCTAssertEqual(r.width, 190, accuracy: 0.01) }
        XCTAssertEqual(rects(older, NSRange(location: 0, length: 51)).map(\.minX), [5, 5], "whole lines are one")
        // A part of letters that are joined picks all of them in the older layout.
        older.text = "नमस्ते"
        XCTAssertEqual(rects(older, NSRange(location: 0, length: 3)).first?.width ?? 0, 35.333, accuracy: 0.34)
        older.text = "🇧🇷🇺🇸"
        XCTAssertEqual(rects(older, NSRange(location: 2, length: 5)).first?.width ?? 0, 46, accuracy: 0.34)
    }
    /// An app that draws a text is given its letters by the way they go, from the left, also where the start of the line is gone.
    func testARendererSeesWhichWayLettersGo() {
        let s = "abc שלום def עולם ghi מילים"
        XCTAssertEqual(Seen.runs(Text(s).lineLimit(1).truncationMode(.head), 100), "1+1R+5+5R")
        XCTAssertEqual(Seen.runs(Text(s).lineLimit(1).truncationMode(.tail), 100), "4+4R+2+1")
        XCTAssertEqual(Seen.runs(Text(s).lineLimit(2), 150), "4+4R+5+4R+1|4+5R")
        XCTAssertEqual(Seen.runs(Text("abc def"), 300), "7")
    }
    /// What another font writes is a run of its own, be it only the blank between two words, and says that font's name.
    func testARunForEachFontThatWritesALine() {
        XCTAssertEqual(Seen.runs(Text("שלום עולם"), 300), "4R+1R+4R")
        XCTAssertEqual(Seen.runs(Text("漢字かな交じり文です"), 300), "2+2+1+2+1+2")
        XCTAssertEqual(Seen.runs(Text("שלום 👍🏽 עולם"), 300), "4R+1R+1R+1R+4R")
        XCTAssertEqual(Seen.runs(Text("ภาษาไทย"), 300), "7")
        func fonts(_ s: String) -> [String] {
            let l = CTLineCreateWithAttributedString(NSAttributedString(string: s, attributes: [.font: font]))
            return (CTLineGetGlyphRuns(l) as! [CTRun]).map { r in
                var all = [CFIndex](repeating: 0, count: CTRunGetGlyphCount(r))
                CTRunGetStringIndices(r, CFRange(location: 0, length: 0), &all)
                return "\(CTFontCopyPostScriptName((CTRunGetAttributes(r) as! [String: Any])[kCTFontAttributeName as String] as! CTFont)) \(all[0])"
            }
        }
        XCTAssertEqual(fonts("שלום abc"), [".SFUI-Regular 5", ".SFUI-Regular 4", ".SFHebrew-Regular 3"])
        XCTAssertEqual(fonts("漢字かな"), [".PingFangUITextSC-Regular 0", ".CJKSymbolsFallbackSC-Regular 2"])
        XCTAssertEqual(fonts("한국어 글자"), [".AppleSDGothicNeoI-Regular 0", ".SFUI-Regular 3", ".AppleSDGothicNeoI-Regular 4"])
        XCTAssertEqual(fonts("e\u{308} 👍🏽"), [".SFUI-Regular 0", ".AppleColorEmojiUI 3"])
    }
    /// The dots are of the font that wrote the first letter that is gone, and a cut line keeps what letters there are as they stood.
    func testDotsAreOfTheFontOfWhatIsGone() throws {
        func rect(_ s: String, _ w: CGFloat) -> CGFloat { (s as NSString).boundingRect(with: CGSize(width: w, height: 25), options: [.usesLineFragmentOrigin, .truncatesLastVisibleLine], attributes: [.font: font], context: nil).width }
        let chinese = "这是一段中文文字，用来测试省略号。", korean = "한국어로 쓰인 조금 긴 문장입니다"
        for (s, w, wide) in [(chinese, 40, 33.70), (chinese, 136, 134.81), (korean, 40, 29.41), (korean, 64, 57.36), (korean, 80, 73.53), (korean, 160, 158.64), ("हिन्दी में लिखा हुआ", 40, 26.87), ("هذا نص طويل باللغة العربية هنا", 40, 34.85)] as [(String, CGFloat, CGFloat)] {
            XCTAssertEqual(rect(s, w), wide, accuracy: 0.05, "\(s) \(w)")
        }
        func cut(_ s: String, _ w: Double, _ how: CTLineTruncationType) throws -> Double {
            let all = CTLineCreateWithAttributedString(NSAttributedString(string: s, attributes: [.font: font])), dots = CTLineCreateWithAttributedString(NSAttributedString(string: "\u{2026}", attributes: [.font: font]))
            return CTLineGetTypographicBounds(try XCTUnwrap(CTLineCreateTruncatedLine(all, w, how, dots)), nil, nil, nil)
        }
        let mixed = "abc שלום def עולם ghi מילים"
        XCTAssertEqual(try cut(mixed, 140, .end), 138.08, accuracy: 0.02)
        XCTAssertEqual(try cut(mixed, 40, .middle), 33.39, accuracy: 0.02)
        XCTAssertEqual(try cut(mixed, 100, .start), 94.94, accuracy: 0.02)
        XCTAssertEqual(try cut("हिन्दी में लिखा हुआ एक लंबा वाक्य", 48, .middle), 26.87, accuracy: 0.05)
    }
    /// Which way the dots go in a text that an app draws, and what is left beside them.
    func testDotsAmongWordsThatGoBothWays() {
        func runs(_ s: String, _ m: Text.TruncationMode, _ w: CGFloat) -> String { Seen.runs(Text(s).lineLimit(1).truncationMode(m), w) }
        let mixed = "abc שלום def עולם ghi מילים"
        XCTAssertEqual([72, 84, 102].map { runs(mixed, .middle, $0) }, ["3+4R+1R", "3+1+5R", "3+1+3+5R"])
        XCTAssertEqual([42, 84].map { runs(mixed, .tail, $0) }, ["3+1R", "4+4R+1"])
        XCTAssertEqual([42, 78].map { runs("one 12 שלום 34 two", .tail, $0) }, ["3+1", "6+1R"])
        XCTAssertEqual([42, 84].map { runs("שלום abcdef", .middle, $0) }, ["1+2+1R", "1+5+3R"])
        // Where no letter fits in front there are only the dots.
        XCTAssertEqual([runs("one 12 שלום 34 two", .middle, 30), runs("abcdef שלום", .middle, 30)], ["1", "1+1"])
    }
    /// A last line of Chinese or Japanese that is one word or less gets a letter more from the one above it.
    func testALabelsLastLineHasMoreThanAWord() {
        func wide(_ s: String, _ w: CGFloat) -> CGFloat { let l = UILabel(); (l.font, l.numberOfLines, l.text) = (font, 2, s); return l.sizeThatFits(CGSize(width: w, height: 1e4)).width }
        XCTAssertEqual([200, 216, 232].map { wide("これは日本語の文章で、長いです。", $0) }, [198.667, 198.667, 215], accuracy: 0.34)
        XCTAssertEqual([184, 200].map { wide("abc漢字def仮名ghi交じり文", $0) }, [177, 177], accuracy: 0.34)
    }
    /// The same in a label and in what an app draws, and none of them says that it is wider than its column; a text view of one line is as wide as its dots.
    func testLettersStopWhereTheColumnDoes() {
        let f = UIFont.systemFont(ofSize: 40), l = UILabel(frame: CGRect(x: 10, y: 0, width: 22, height: 48)), p = NSMutableParagraphStyle(), t = UITextView()
        (l.font, l.text, l.numberOfLines) = (f, "One", 2)
        XCTAssertEqual(l.sizeThatFits(CGSize(width: 22, height: 100)).width, 22)
        XCTAssertEqual(l.sizeThatFits(CGSize(width: 31, height: 100)).width, 89 / 3, accuracy: 0.01)
        (t.font, t.text, t.isScrollEnabled, t.textContainerInset) = (f, "One", false, .zero)
        (t.textContainer.lineFragmentPadding, t.textContainer.maximumNumberOfLines, t.textContainer.lineBreakMode) = (0, 1, .byTruncatingTail)
        XCTAssertEqual(t.sizeThatFits(CGSize(width: 40, height: 1000)).width, 73 / 3, accuracy: 0.01)
        for mode in [NSLineBreakMode.byTruncatingTail, .byWordWrapping, .byClipping] {
            p.lineBreakMode = mode
            let image = UIGraphicsImageRenderer(size: CGSize(width: 100, height: 60), format: .init(for: UITraitCollection(displayScale: 1))).image { c in
                UIColor.white.setFill(); c.fill(CGRect(x: 0, y: 0, width: 100, height: 60))
                NSAttributedString(string: "One", attributes: [.font: f, .paragraphStyle: p]).draw(with: CGRect(x: 10, y: 0, width: 22, height: 48), options: [.usesLineFragmentOrigin, .truncatesLastVisibleLine], context: nil)
            }
            let px = Pixels(image), dark = (0..<100).map { (x: Int) in (0..<48).filter { (y: Int) in px.at(CGFloat(x), CGFloat(y))[0] < 128 }.count }
            XCTAssertGreaterThan(dark[11..<16].max()!, 8, "\(mode.rawValue) \(dark)")
            XCTAssertEqual(dark[32...].max(), 0, "\(mode.rawValue) \(dark)")
        }
    }
    /// Where not even the dots fit, a word is broken by letters, and the last of them stop at the edge.
    func testAColumnThatIsNarrowerThanTheDots() {
        let w = UIWindow(frame: CGRect(x: 0, y: 0, width: 100, height: 100)), h = UIHostingController(rootView: Text("One").font(.system(size: 40)).frame(width: 22, height: 96).ignoresSafeArea())
        (w.rootViewController, w.isHidden) = (h, false)
        w.layoutIfNeeded()
        let p = Pixels(UIGraphicsImageRenderer(size: w.bounds.size, format: .init(for: UITraitCollection(displayScale: 1))).image { _ in w.drawHierarchy(in: w.bounds, afterScreenUpdates: true) })
        let dark = (0..<100).map { (x: Int) in (50..<98).filter { (y: Int) in p.at(CGFloat(x), CGFloat(y))[0] < 128 }.count }
        XCTAssertGreaterThan(dark[39..<61].max()!, 15, "\(dark)")
        XCTAssertEqual(dark[62...].max(), 0, "\(dark)")
        XCTAssertEqual(dark[..<39].max(), 0, "\(dark)")
    }
    /// Of two text views with one layout the first one knows all of the text, and the other none.
    func testViewsThatShareALayout() {
        let store = NSTextStorage(string: words, attributes: [.font: font]), m = NSLayoutManager(), all = [60, 400].map { NSTextContainer(size: CGSize(width: 200, height: $0)) }
        store.addLayoutManager(m)
        for c in all { m.addTextContainer(c) }
        let views = all.map { UITextView(frame: CGRect(x: 0, y: 0, width: 200, height: 60), textContainer: $0) }
        views[1].selectedRange = NSRange(location: 3, length: 4)
        XCTAssertEqual(views[1].selectedRange, NSRange(location: 0, length: 0))
        XCTAssertNil(views[1].closestPosition(to: CGPoint(x: 20, y: 20)))
        XCTAssertEqual(views[1].caretRect(for: views[1].endOfDocument), .zero)
        XCTAssertEqual(views[0].offset(from: views[0].beginningOfDocument, to: views[0].endOfDocument), (words as NSString).length)
    }
    /// Letters that come one after the other, as those do that an attribute of the app's own says.
    func testLettersComeOneAfterTheOther() {
        func ink(_ elapsed: Double) -> [Bool] {
            let come = Text("HHHH").customAttribute(Coming()).bold(), v = Text("HH \(come)").font(.system(size: 20, design: .monospaced)).foregroundStyle(.black).textRenderer(Comes(elapsed: elapsed)).fixedSize()
            let c = UIHostingController(rootView: v), w = UIWindow(frame: CGRect(x: 0, y: 0, width: 200, height: 160))
            w.rootViewController = c
            w.isHidden = false
            w.layoutIfNeeded()
            defer { w.isHidden = true }
            let p = Pixels(UIGraphicsImageRenderer(size: w.bounds.size, format: .init(for: UITraitCollection(displayScale: 1))).image { _ in w.drawHierarchy(in: w.bounds, afterScreenUpdates: true) }), one = 1266.0 * 20 / 2048, from = 100 - 3.5 * one
            return [0, 1, 3, 4, 5, 6].map { k in (0..<Int(one) - 1).contains { x in (0..<160).contains { y in p.at(from + Double(k) * one + Double(x) + 0.5, Double(y) + 0.5)[0] < 128 } } }
        }
        XCTAssertEqual(ink(0), [true, true, false, false, false, false])
        XCTAssertEqual(ink(0.5), [true, true, true, true, false, false])
        XCTAssertEqual(ink(1), [true, true, true, true, true, true])
    }
    /// What an app puts into a text is made whole: a paragraph has one style, and only a picture's own letter a picture.
    func testAttributesAreFixed() {
        func style(_ h: CGFloat) -> NSParagraphStyle { let p = NSMutableParagraphStyle(); p.headIndent = h; return p }
        func heads(_ t: NSAttributedString) -> [CGFloat] { (0..<t.length).map { (t.attribute(.paragraphStyle, at: $0, effectiveRange: nil) as? NSParagraphStyle)?.headIndent ?? 0 } }
        let t = NSMutableAttributedString(string: "ab\ncd\u{FFFC}\nef")
        t.addAttribute(.paragraphStyle, value: style(5), range: NSRange(location: 0, length: 1))
        t.addAttribute(.paragraphStyle, value: style(7), range: NSRange(location: 4, length: 4))
        t.addAttribute(.attachment, value: NSTextAttachment(), range: NSRange(location: 4, length: 3))
        XCTAssertFalse(t.containsAttachments(in: NSRange(location: 0, length: 5)))
        XCTAssertTrue(t.containsAttachments(in: NSRange(location: 4, length: 2)))
        t.fixAttributes(in: NSRange(location: 0, length: t.length))
        XCTAssertEqual(heads(t), [5, 5, 5, 0, 0, 0, 0, 7, 7])
        XCTAssertEqual((0..<t.length).filter { t.attribute(.attachment, at: $0, effectiveRange: nil) != nil }, [5])
    }
    /// The view's own looks are those that one writes with: of what the caret stands after, of what is chosen, or as somebody says.
    func testAViewLooksAsOneWritesInIt() {
        let v = UITextView(), red = NSMutableAttributedString(string: "red ", attributes: [.foregroundColor: UIColor.red, .font: font])
        red.append(NSAttributedString(string: "blue", attributes: [.foregroundColor: UIColor.blue]))
        XCTAssertEqual(v.textColor, .label)
        XCTAssertNil(v.font)
        v.attributedText = red
        XCTAssertEqual(v.textColor, .blue)
        XCTAssertNil(v.font)
        v.selectedRange = NSRange(location: 1, length: 2)
        XCTAssertEqual(v.textColor, .red)
        XCTAssertEqual(v.font, font)
        v.textStorage.addAttribute(.foregroundColor, value: UIColor.green, range: v.selectedRange)
        XCTAssertEqual(v.typingAttributes[.foregroundColor] as? UIColor, .green)
        v.typingAttributes = [.foregroundColor: UIColor.brown]
        v.textStorage.addAttribute(.foregroundColor, value: UIColor.cyan, range: v.selectedRange)
        XCTAssertEqual(v.textColor, .brown, "what somebody said holds until the caret goes")
        v.selectedRange = NSRange(location: 2, length: 0)
        XCTAssertEqual(v.textColor, .cyan)
        v.attributedText = red
        v.text = ""
        XCTAssertEqual(v.textColor, .red, "without words, as the first of them")
        v.text = "more"
        XCTAssertEqual(v.attributedText, NSAttributedString(string: "more", attributes: [.foregroundColor: UIColor.red, .font: font]))
        v.attributedText = NSAttributedString(string: "bare")
        XCTAssertEqual(v.textColor, .red, "the caret stands where it stood")
        v.attributedText = NSAttributedString(string: "bare!")
        XCTAssertNil(v.textColor)
        v.text = "words"
        XCTAssertEqual(v.textColor, .label)
    }
    func testAFieldLooksAsItsFirstLetter() {
        let f = UITextField(), red = NSMutableAttributedString(string: "red ", attributes: [.foregroundColor: UIColor.red, .font: font])
        red.append(NSAttributedString(string: "blue", attributes: [.foregroundColor: UIColor.blue]))
        XCTAssertEqual(f.defaultTextAttributes[.font] as? UIFont, .systemFont(ofSize: 17))
        XCTAssertEqual((f.defaultTextAttributes[.paragraphStyle] as? NSParagraphStyle)?.alignment, .natural)
        f.attributedText = red
        XCTAssertEqual(f.textColor, .red)
        XCTAssertEqual(f.font, font)
        XCTAssertEqual(f.typingAttributes?[.foregroundColor] as? UIColor, .blue)
        XCTAssertEqual(f.defaultTextAttributes[.foregroundColor] as? UIColor, .label)
        f.textColor = .brown
        XCTAssertEqual(f.typingAttributes?[.foregroundColor] as? UIColor, .brown)
        f.typingAttributes = [.foregroundColor: UIColor.green, .font: font]
        f.insertText("x")
        XCTAssertEqual(f.attributedText?.attribute(.foregroundColor, at: 8, effectiveRange: nil) as? UIColor, .green)
        XCTAssertEqual(f.textColor, .brown)
    }
    /// The older layout wants a font for all words, and a paragraph is of one style in both.
    func testAStorageMendsItsText() {
        let bare = NSTextStorage(string: "one two\nthree")
        XCTAssertEqual(bare.attribute(.font, at: 0, effectiveRange: nil) as? UIFont, UIFont(name: "Helvetica", size: 12))
        let side = NSMutableParagraphStyle()
        side.alignment = .center
        bare.addAttribute(.paragraphStyle, value: side, range: NSRange(location: 4, length: 5))
        XCTAssertNil(bare.attribute(.paragraphStyle, at: 5, effectiveRange: nil), "the paragraph began without one")
        XCTAssertEqual(bare.attribute(.paragraphStyle, at: 12, effectiveRange: nil) as? NSParagraphStyle, side)
        for older in [false, true] {
            let v = UITextView(usingTextLayoutManager: !older)
            v.attributedText = NSAttributedString(string: "bare")
            XCTAssertEqual(v.attributedText.attribute(.font, at: 0, effectiveRange: nil) as? UIFont, older ? UIFont(name: "Helvetica", size: 12) : nil)
        }
    }
    func testAColourOfSwiftUIIsTheSameOneEachTime() {
        XCTAssertEqual(UIColor(Color.yellow), UIColor(Color.yellow))
        XCTAssertEqual(UIColor(Color.primary), UIColor(Color.primary))
        XCTAssertNotEqual(UIColor(Color.yellow), UIColor(Color.red))
        XCTAssertEqual(UIColor(Color.yellow), .systemYellow)
        let own = UIColor { _ in .red }
        XCTAssertEqual(UIColor(Color(uiColor: own)), own)
        XCTAssertNotEqual(own, UIColor { _ in .red })
    }

    /// A view in the text asks how wide its column is: a container is told in every way to lay out text, and the view's own in a view.
    func testAnAttachmentIsToldItsContainer() {
        final class Wide: NSTextAttachment {
            var told: [(container: NSTextContainer?, at: Int)] = []
            override func attachmentBounds(for c: NSTextContainer?, proposedLineFragment: CGRect, glyphPosition: CGPoint, characterIndex i: Int) -> CGRect {
                told.append((c, i))
                return CGRect(x: 0, y: 0, width: (c?.size.width ?? 0) - 2 * (c?.lineFragmentPadding ?? 0), height: 12)
            }
        }
        for older in [false, true] {
            let v = UITextView(usingTextLayoutManager: !older), a = Wide(), s = NSMutableAttributedString(string: "over\n")
            s.append(NSAttributedString(attachment: a))
            s.append(NSAttributedString(string: "\nunder"))
            v.frame = CGRect(x: 0, y: 0, width: 210, height: 200)
            v.attributedText = s
            v.layoutIfNeeded()
            _ = v.caretRect(for: v.endOfDocument)
            XCTAssertTrue(a.told.contains { $0.container === v.textContainer && $0.at == 5 }, older ? "older" : "newer")
            XCTAssertFalse(a.told.contains { $0.container == nil })
            let from = v.position(from: v.beginningOfDocument, offset: 5)!
            XCTAssertEqual(v.firstRect(for: v.textRange(from: from, to: v.position(from: from, offset: 1)!)!).width, 200, accuracy: 0.5)
            a.told = []
            XCTAssertEqual(s.boundingRect(with: CGSize(width: 90, height: 1000), options: .usesLineFragmentOrigin, context: nil).width, 90, accuracy: 0.5)
            XCTAssertFalse(a.told.contains { $0.container == nil })
        }
    }

    func testATextViewSaysWhatItIs() {
        let v = UITextView()
        XCTAssertEqual(v.backgroundColor, .systemBackground)
        final class Ear: NSObject, UITextViewDelegate { var changes = 0; func textViewDidChange(_ v: UITextView) { changes += 1 } }
        let ear = Ear()
        v.delegate = ear
        v.delegate?.textViewDidChange?(v)
        XCTAssertEqual(ear.changes, 1)
        // Of what one can do with chosen words, a view that doesn't write any of it does none.
        let plain = UIView()
        XCTAssertFalse(plain.responds(to: #selector(UIResponder.selectAll(_:))))
        XCTAssertTrue(v.responds(to: #selector(UIResponder.selectAll(_:))))
        final class Own: UIView { override func copy(_ sender: Any?) {} }
        XCTAssertTrue(Own().responds(to: #selector(UIResponder.copy(_:))))
        XCTAssertFalse(Own().responds(to: #selector(UIResponder.cut(_:))))
    }

    /// A table that an app makes of blocks, and a block around paragraphs: their words stand in cells, and an archive has all of it.
    func testBlocksOfAnAppsOwn() throws {
        let t = NSTextTable(), text = NSMutableAttributedString(), font = UIFont.systemFont(ofSize: 17)
        t.numberOfColumns = 2
        func add(_ words: String, _ b: NSTextBlock) { let p = NSMutableParagraphStyle(); p.textBlocks = [b]; text.append(NSAttributedString(string: words + "\n", attributes: [.paragraphStyle: p, .font: font])) }
        for (i, w) in ["one", "two", "three", "four"].enumerated() {
            let c = NSTextTableBlock(table: t, startingRow: i / 2, rowSpan: 1, startingColumn: i % 2, columnSpan: 1)
            c.setWidth(1, type: .absolute, for: .border)
            c.setBorderColor(.red, rectEdge: .minYEdge)
            add(w, c)
        }
        let round = NSTextBlock()
        round.setWidth(10, type: .absolute, for: .padding)
        round.backgroundColor = .systemGray
        add("under", round)
        XCTAssertEqual(round.width(for: .padding, rectEdge: .maxXEdge), 10)
        XCTAssertEqual(round.width(for: .margin, rectEdge: .maxXEdge), 0)
        let v = UITextView(usingTextLayoutManager: false)
        v.frame = CGRect(x: 0, y: 0, width: 300, height: 300)
        v.attributedText = text
        func at(_ word: String) -> CGRect { v.caretRect(for: v.position(from: v.beginningOfDocument, offset: (v.text as NSString).range(of: word).location)!) }
        XCTAssertEqual(at("one").minY, at("two").minY)
        XCTAssertEqual(at("one").minX, at("three").minX)
        XCTAssertEqual(at("two").minX, at("four").minX)
        XCTAssertGreaterThan(at("two").minX, at("one").minX + 30)
        XCTAssertGreaterThan(at("three").minY, at("one").maxY - 2)
        XCTAssertEqual(at("under").minX - at("one").minX, 9, accuracy: 0.5)
        let data = try NSKeyedArchiver.archivedData(withRootObject: text, requiringSecureCoding: true), back = try XCTUnwrap(NSKeyedUnarchiver.unarchivedObject(ofClass: NSAttributedString.self, from: data))
        let cell = try XCTUnwrap((back.attribute(.paragraphStyle, at: 4, effectiveRange: nil) as? NSParagraphStyle)?.textBlocks.first as? NSTextTableBlock)
        XCTAssertEqual([cell.startingRow, cell.startingColumn, cell.table.numberOfColumns], [0, 1, 2])
        XCTAssertEqual(cell.borderColor(for: .minYEdge), .red)
    }

    /// A letter that a delegate takes for one that controls the text has the room that the delegate says, and isn't seen.
    func testAControlLetterHasARoomOfItsOwn() {
        final class Giver: NSObject, NSLayoutManagerDelegate {
            func layoutManager(_ m: NSLayoutManager, shouldGenerateGlyphs g: UnsafePointer<CGGlyph>, properties p: UnsafePointer<NSLayoutManager.GlyphProperty>, characterIndexes c: UnsafePointer<Int>, font: UIFont, forGlyphRange r: NSRange) -> Int {
                var all = Array(UnsafeBufferPointer(start: p, count: r.length))
                for i in 0..<r.length where (m.textStorage!.string as NSString).character(at: c[i]) == 0x23 { all[i] = .controlCharacter }
                m.setGlyphs(g, properties: all, characterIndexes: c, font: font, forGlyphRange: r)
                return r.length
            }
            func layoutManager(_ m: NSLayoutManager, shouldUse a: NSLayoutManager.ControlCharacterAction, forControlCharacterAt i: Int) -> NSLayoutManager.ControlCharacterAction { .whitespace }
            func layoutManager(_ m: NSLayoutManager, boundingBoxForControlGlyphAt g: Int, for c: NSTextContainer, proposedLineFragment: CGRect, glyphPosition: CGPoint, characterIndex: Int) -> CGRect { CGRect(x: 0, y: 0, width: 42, height: 10) }
        }
        let s = NSTextStorage(string: "ab#cd", attributes: [.font: UIFont.systemFont(ofSize: 17)]), m = NSLayoutManager(), c = NSTextContainer(size: CGSize(width: 200, height: 100)), giver = Giver()
        m.delegate = giver
        s.addLayoutManager(m)
        m.addTextContainer(c)
        XCTAssertEqual(m.location(forGlyphAt: 3).x - m.location(forGlyphAt: 2).x, 42, accuracy: 0.01)
    }

    /// A storage tells everybody of each edit, its delegate last.
    func testAStorageTellsEverybody() {
        final class Hearer: NSObject, NSTextStorageDelegate {
            var told: [String] = []
            func textStorage(_ s: NSTextStorage, willProcessEditing: NSTextStorage.EditActions, range: NSRange, changeInLength: Int) { told.append("will") }
            func textStorage(_ s: NSTextStorage, didProcessEditing: NSTextStorage.EditActions, range: NSRange, changeInLength: Int) { told.append("did") }
        }
        let s = NSTextStorage(string: "some"), hearer = Hearer()
        s.delegate = hearer
        let seen = [NSTextStorage.willProcessEditingNotification, NSTextStorage.didProcessEditingNotification].map { name in NotificationCenter.default.addObserver(forName: name, object: s, queue: nil) { _ in hearer.told.append(name == NSTextStorage.willProcessEditingNotification ? "before" : "after") } }
        s.replaceCharacters(in: NSRange(location: 0, length: 1), with: "S")
        XCTAssertEqual(hearer.told, ["before", "will", "after", "did"])
        seen.forEach(NotificationCenter.default.removeObserver)
    }

    /// Words that are read from the right stand there only where somebody says so.
    func testNaturalIsByTheWordsOrByThePhone() {
        func first(_ byWords: Bool) -> CGFloat {
            let s = NSTextContentStorage(), m = NSTextLayoutManager(), c = NSTextContainer(size: CGSize(width: 200, height: 100))
            s.addTextLayoutManager(m)
            m.textContainer = c
            m.resolvesNaturalAlignmentWithBaseWritingDirection = byWords
            s.textStorage = NSTextStorage(string: "שלום", attributes: [.font: UIFont.systemFont(ofSize: 17)])
            m.ensureLayout(for: m.documentRange)
            var x: CGFloat = -1
            m.enumerateTextSegments(in: m.documentRange, type: .standard, options: []) { _, r, _, _ in x = r.minX; return true }
            return x
        }
        XCTAssertEqual(first(false), 5)
        XCTAssertGreaterThan(first(true), 100)
    }
    func testWordsComeInWithTheirLooks() {
        let v = UITextView(frame: CGRect(x: 0, y: 0, width: 300, height: 200))
        (v.font, v.text, v.selectedRange) = (.systemFont(ofSize: 17), "one two three", NSRange(location: 4, length: 3))
        v.insertAttributedText(NSAttributedString(string: "red", attributes: [.foregroundColor: UIColor.red]))
        XCTAssertEqual(v.text, "one red three")
        XCTAssertEqual(v.textStorage.attribute(.foregroundColor, at: 5, effectiveRange: nil) as? UIColor, .red)
        XCTAssertEqual(v.selectedRange, NSRange(location: 7, length: 0))
        let all = v.textRange(from: v.beginningOfDocument, to: v.endOfDocument)!
        XCTAssertEqual((v as any UITextInput).attributedText?(in: all).string, "one red three")
        XCTAssertEqual(v.textStyling(at: v.selectedTextRange!.start, in: .backward)?[.foregroundColor] as? UIColor, .red)
        // Apple leaves out what goes by a letter's place in a range.
        XCTAssertNil((v as any UITextInput).characterOffset?(of: v.endOfDocument, within: all))
        // New looks for the chosen ones, which can be taken back.
        v.selectedRange = NSRange(location: 0, length: 3)
        v.updateTextAttributes { $0.merging([.underlineStyle: 1]) { $1 } }
        XCTAssertEqual(v.textStorage.attribute(.underlineStyle, at: 2, effectiveRange: nil) as? Int, 1)
        XCTAssertNil(v.textStorage.attribute(.underlineStyle, at: 3, effectiveRange: nil))
        v.undoManager?.undo()
        XCTAssertNil(v.textStorage.attribute(.underlineStyle, at: 2, effectiveRange: nil))
    }
    func testChosenWordsGetBoldAndUnderlined() {
        let v = UITextView(frame: CGRect(x: 0, y: 0, width: 300, height: 200))
        (v.font, v.text, v.selectedRange) = (.systemFont(ofSize: 17), "one two three", NSRange(location: 4, length: 3))
        func traits(_ i: Int) -> UIFontDescriptor.SymbolicTraits { (v.textStorage.attribute(.font, at: i, effectiveRange: nil) as! UIFont).fontDescriptor.symbolicTraits }
        let w = UIWindow(frame: CGRect(x: 0, y: 0, width: 300, height: 400)), bold = #selector(UIResponder.toggleBoldface(_:))
        w.addSubview(v); w.makeKeyAndVisible(); defer { w.isHidden = true }
        v.allowsEditingTextAttributes = true
        // Only where one writes, and if the words may look differently
        XCTAssertFalse(v.canPerformAction(bold, withSender: nil) || v.canPerformAction(#selector(UIResponder.copy(_:)), withSender: nil))
        v.becomeFirstResponder()
        XCTAssertTrue(v.canPerformAction(bold, withSender: nil) && v.canPerformAction(#selector(UIResponder.copy(_:)), withSender: nil))
        XCTAssertFalse(v.canPerformAction(#selector(UIResponder.selectAll(_:)), withSender: nil))
        v.allowsEditingTextAttributes = false
        XCTAssertFalse(v.canPerformAction(bold, withSender: nil))
        v.toggleBoldface(nil)
        v.toggleUnderline(nil)
        XCTAssertTrue(traits(4).contains(.traitBold) && !traits(3).contains(.traitBold) && !traits(7).contains(.traitBold))
        XCTAssertEqual(v.textStorage.attribute(.underlineStyle, at: 5, effectiveRange: nil) as? Int, 1)
        XCTAssertEqual(v.selectedRange, NSRange(location: 4, length: 3))
        XCTAssertEqual(v.undoManager?.undoActionName, "Underline")
        // The last one of them is bold, and so none is, and then all.
        v.selectedRange = NSRange(location: 0, length: 7)
        v.toggleBoldface(nil)
        XCTAssertFalse(traits(0).contains(.traitBold) || traits(5).contains(.traitBold))
        v.toggleBoldface(nil)
        XCTAssertTrue(traits(0).contains(.traitBold) && traits(5).contains(.traitBold))
        v.increaseSize(nil)
        XCTAssertEqual((v.textStorage.attribute(.font, at: 2, effectiveRange: nil) as! UIFont).pointSize, 19.72, accuracy: 0.001)
        v.alignCenter(nil)
        XCTAssertEqual((v.textStorage.attribute(.paragraphStyle, at: 12, effectiveRange: nil) as? NSParagraphStyle)?.alignment, .center)
        // What is done in one turn goes back at once.
        v.undoManager?.undo()
        XCTAssertFalse(traits(4).contains(.traitBold))
        XCTAssertNil(v.textStorage.attribute(.underlineStyle, at: 5, effectiveRange: nil))
    }
    /// In 2048ths of the size, as a simulator says
    private func wide(_ s: String, _ f: UIFont) -> CGFloat { CGFloat(CTLineGetTypographicBounds(CTLineCreateWithAttributedString(NSAttributedString(string: s, attributes: [.font: f])), nil, nil, nil)) / f.pointSize * 2048 }
    func testLettersThatAreWrittenAsOneHaveTheRoomOfOne() {
        let f = UIFont.systemFont(ofSize: 17)
        for (s, w) in [("कोमुनिदाद", 7821.3), ("সাংকেতিক", 8781.8), ("સ્વીકારો", 6354.9), ("ଦକ୍ଷିଣ", 4886.5), ("தெற்கு", 6037.5), ("ఐలాండ్స్", 7645.2), ("ಝಪೋಟೆಕ್", 10555.4), ("രാജ്യം", 5083.1), ("ሶፍትዌር", 7764), ("կղզիներ", 7986), ("အလိုအလျောက်", 14012.4)] {
            XCTAssertEqual(wide(s, f), w, accuracy: 1.1, s)
            let l = UILabel()
            (l.font, l.text) = (f, s)
            XCTAssertEqual(l.intrinsicContentSize.width, (w * 17 / 2048 * 3 - 0.02).rounded(.up) / 3, accuracy: 0.34, s)
        }
        // An Armenian accent stands over its vowel; what follows a lam with its alef, which are one letter, comes nearer to that.
        XCTAssertEqual(wide("ա՛", f), wide("ա", f), accuracy: 0.1)
        XCTAssertEqual(wide("բ՛", f), wide("բ", f) + 681, accuracy: 0.6)
        XCTAssertEqual(wide("لاد", f) - wide("لا", f) - wide("د", f), -32, accuracy: 0.6)
    }
    func testDigitsOfOneWidthAreAsWideAsAMinusInTheOtherForms() {
        for (design, leans, size, own, even, stop) in [(UIFontDescriptor.SystemDesign.rounded, false, 17, 1287, 1283, 565), (.serif, false, 17, 1266.8, 1168.8, 532), (.default, true, 17, 1238, 1276, 556), (.rounded, false, 60, 1250, 1246, 528)] as [(UIFontDescriptor.SystemDesign, Bool, CGFloat, CGFloat, CGFloat, CGFloat)] {
            var d = UIFont.systemFont(ofSize: size).fontDescriptor.withDesign(design)!
            if leans { d = d.withSymbolicTraits(.traitItalic)! }
            let f = UIFont(descriptor: d, size: size), columns = UIFont(descriptor: d.addingAttributes([.featureSettings: [[UIFontDescriptor.FeatureKey.type: kNumberSpacingType, .selector: kMonospacedNumbersSelector]]]), size: size)
            XCTAssertEqual(wide("0", f), own, accuracy: 1, design.rawValue)
            for s in ["0", "1", "€", "−"] { XCTAssertEqual(wide(s, columns), even, accuracy: 1, design.rawValue + s) }
            XCTAssertEqual(wide(".", columns), stop, accuracy: 1, design.rawValue)
        }
    }
    func testRowsOfATableStandByThemselves() {
        let t = NSTextTable(), m = NSMutableAttributedString()
        t.numberOfColumns = 2
        func cell(_ row: Int, _ column: Int, _ words: String, _ width: CGFloat? = nil) {
            let c = NSTextTableBlock(table: t, startingRow: row, rowSpan: 1, startingColumn: column, columnSpan: 1), p = NSMutableParagraphStyle()
            if let width { c.setContentWidth(width, type: .absolute) }
            p.textBlocks = [c]
            m.append(NSAttributedString(string: words + "\n", attributes: [.paragraphStyle: p, .font: UIFont.systemFont(ofSize: 17)]))
        }
        cell(0, 0, "one"); cell(0, 1, "b"); cell(1, 0, "c", 50); cell(1, 1, "d"); cell(2, 1, "alone")
        let v = UITextView(frame: CGRect(x: 0, y: 0, width: 300, height: 200))
        v.attributedText = m
        v.layoutIfNeeded()
        // Who says no width has as much as another of them, and who is alone in its row has it all.
        func x(_ i: Int) -> CGFloat { v.caretRect(for: v.position(from: v.beginningOfDocument, offset: i)!).minX }
        XCTAssertEqual([0, 4, 6, 8, 10].map(x), [4, 149, 4, 54, 4])
    }
    func testWhatATextIsCalledByOthers() throws {
        XCTAssertEqual(NSAttributedString.DocumentType("NSRTF"), .rtf)
        let t = NSMutableAttributedString(string: "ab\u{FFFC}")
        t.addAttribute(.attachment, value: NSTextAttachment(), range: NSRange(location: 2, length: 1))
        XCTAssertFalse(t.prefersRTFD(in: NSRange(location: 0, length: 2)))
        XCTAssertTrue(t.prefersRTFD(in: NSRange(location: 0, length: 3)))
        // Names of UIKit's in a text of Swift's, there and back.
        var s = AttributedString("words")
        s.uiKit.textItemTag = "tag"
        let old = NSAttributedString(s)
        XCTAssertEqual(old.attribute(.textItemTag, at: 0, effectiveRange: nil) as? String, "tag")
        XCTAssertEqual(try AttributedString(old, including: \.uiKit).uiKit.textItemTag, "tag")
        let p = UIPasteConfiguration(typeIdentifiersForAcceptingClass: NSString.self), n = p.acceptableTypeIdentifiers.count
        p.addTypeIdentifiers(forAccepting: NSURL.self)
        XCTAssertGreaterThan(p.acceptableTypeIdentifiers.count, n)
        XCTAssertEqual(UITraitCollection(resolvesNaturalAlignmentWithBaseWritingDirection: false).resolvesNaturalAlignmentWithBaseWritingDirection, false)
    }
    func testATaggerKnowsTheTermsOfAnApp() throws {
        let own = NLTagScheme("Goods"), g = try NLGazetteer(dictionary: ["fruit": ["apple", "passion fruit"], "city": ["New York"]], language: nil), t = NLTagger(tagSchemes: [own])
        XCTAssertEqual(g.label(for: "Apple"), "fruit")
        XCTAssertNil(g.label(for: "passion"))
        t.string = "An apple and a passion fruit in New York"
        t.setGazetteers([g], for: own)
        let s = t.string!
        XCTAssertEqual(t.tags(in: s.startIndex..<s.endIndex, unit: .word, scheme: own, options: .omitWhitespace).map { $0.0?.rawValue ?? "-" }, ["Other", "fruit", "Other", "Other", "fruit", "fruit", "Other", "city", "city"])
        XCTAssertEqual(t.tags(in: s.startIndex..<s.endIndex, unit: .word, scheme: own, options: [.omitWhitespace, .joinNames]).map { String(s[$0.1]) }, ["An", "apple", "and", "a", "passion fruit", "in", "New York"])
        // A table for one language is silent in another.
        t.string = "Une apple et une pomme dans la ville"
        t.setGazetteers([try NLGazetteer(dictionary: ["fruit": ["apple"]], language: .english)], for: own)
        XCTAssertEqual(t.tag(at: t.string!.range(of: "apple")!.lowerBound, unit: .word, scheme: own).0?.rawValue, "Other")
        XCTAssertEqual(try NLGazetteer(data: g.data).label(for: "new york"), "city")
        XCTAssertThrowsError(try NLGazetteer(data: Data([1, 2, 3]))) { XCTAssertEqual(($0 as NSError).domain, "com.apple.NLModelContainer") }
    }
    func testWordsAreAsFarApartAsTheirVectorsAre() throws {
        let u = FileManager.default.temporaryDirectory.appendingPathComponent("places")
        try NLEmbedding.write(["north": [0, 1], "far north": [0, 5], "east": [1, 0], "south": [0, -1]], language: .english, revision: 3, to: u)
        let e = try NLEmbedding(contentsOf: u)
        XCTAssertEqual([e.dimension, e.vocabularySize, e.revision], [2, 4, 3])
        XCTAssertEqual(e.distance(between: "north", and: "far north"), 0, accuracy: 1e-6)
        XCTAssertEqual(e.distance(between: "north", and: "east"), 2.squareRoot(), accuracy: 1e-6)
        XCTAssertEqual(e.distance(between: "north", and: "south"), 2, accuracy: 1e-6)
        XCTAssertEqual(e.neighbors(for: "north", maximumCount: 2).map(\.0), ["far north", "east"])
        XCTAssertNil(e.vector(for: "up"))
        XCTAssertNil(NLEmbedding.wordEmbedding(for: .thai))
        XCTAssertFalse(try XCTUnwrap(NLContextualEmbedding(language: .english)).hasAvailableAssets)
    }
    func testItemsOfAMenuComeFromWhoHasTheFocus() {
        final class Own: UITextView { override func provider(for e: UIDeferredMenuElement) -> UIDeferredMenuElement.Provider? { e.identifier.rawValue == "mine" ? .init { $0([UIAction(title: "Of the text") { _ in }]) } : nil } }
        let w = UIWindow(frame: CGRect(x: 0, y: 0, width: 300, height: 300)), v = Own(frame: w.bounds)
        w.addSubview(v)
        w.makeKeyAndVisible()
        v.becomeFirstResponder()
        let one = UIDeferredMenuElement.usingFocus(identifier: .init("mine"), shouldCacheItems: false), other = UIDeferredMenuElement.usingFocus(identifier: .init("other"), shouldCacheItems: false)
        XCTAssertEqual(v.provider(for: one) != nil, true)
        XCTAssertNil(v.provider(for: other))
        w.isHidden = true
    }
    func testATextKeepsRoomForWordsToCome() throws {
        let v = UITextView(frame: CGRect(x: 0, y: 0, width: 300, height: 200))
        (v.font, v.text, v.selectedRange) = (.systemFont(ofSize: 17), "one two", NSRange(location: 3, length: 0))
        let after = v.caretRect(for: v.endOfDocument).minX, room = v.insertTextPlaceholder(with: CGSize(width: 50, height: 0))
        v.layoutIfNeeded()
        XCTAssertEqual(try XCTUnwrap(room.rects.first).rect.width, 50, accuracy: 0.01)
        XCTAssertEqual(v.caretRect(for: v.endOfDocument).minX, after + 50, accuracy: 0.5)
        v.remove(room)
        XCTAssertEqual(v.text, "one two")
        XCTAssertEqual(room.rects.count, 0)
    }
    func testATextTellsWhoAskedForItsMessages() {
        let v = UITextView(), other = UITextView()
        var changed = 0
        let token = NotificationCenter.default.addObserver(of: v, for: .textDidChange) { m in if m.textView === v { changed += 1 } }
        v.insertText("four ")
        other.insertText("other")
        NotificationCenter.default.removeObserver(token)
        v.insertText("five ")
        XCTAssertEqual(changed, 1)
    }
    func testAFieldOfAnAppDrawsItsWords() {
        final class Own: UITextField {
            var drawn: [String] = []
            override func drawText(in r: CGRect) { drawn.append("text"); UIColor.red.setFill(); UIRectFill(r) }
            override func drawPlaceholder(in r: CGRect) { drawn.append("placeholder"); super.drawPlaceholder(in: r) }
        }
        let f = Own(frame: CGRect(x: 0, y: 0, width: 200, height: 40))
        (f.backgroundColor, f.placeholder) = (.white, "nothing")
        func seen() -> Pixels { Pixels(UIGraphicsImageRenderer(size: f.bounds.size).image { f.layer.render(in: $0.cgContext) }) }
        _ = seen()
        XCTAssertEqual(f.drawn, ["placeholder"])
        f.text = "words"
        let p = seen()
        XCTAssertEqual(f.drawn, ["placeholder", "text"])
        let red = p.at(100, 20)
        XCTAssertTrue(red[0] > 200 && red[1] < 90 && red[2] < 90, "\(red)")
    }
    func testWhatIsCarriedOfAText() {
        let (s, m, c) = (NSTextStorage(string: "one two three four five six", attributes: [.font: UIFont.systemFont(ofSize: 17)]), NSLayoutManager(), NSTextContainer(size: CGSize(width: 80, height: 500)))
        c.lineFragmentPadding = 0
        m.addTextContainer(c)
        s.addLayoutManager(m)
        let one = UITextDragPreviewRenderer(layoutManager: m, range: NSRange(location: 4, length: 18))
        XCTAssertGreaterThan(one.firstLineRect.minX, 0)
        XCTAssertEqual(one.firstLineRect.maxY, one.bodyRect.isEmpty ? one.lastLineRect.minY : one.bodyRect.minY, accuracy: 0.01)
        XCTAssertLessThan(one.lastLineRect.maxX, 80)
        XCTAssertGreaterThan(one.image.size.height, 40)
    }
}
private struct Coming: TextAttribute {}
private struct Comes: TextRenderer, Animatable {
    var elapsed: Double
    var animatableData: Double { get { elapsed } set { elapsed = newValue } }
    func draw(layout: Text.Layout, in ctx: inout GraphicsContext) {
        for run in layout.allRuns {
            guard run[Coming.self] != nil else { ctx.draw(run); continue }
            for (i, slice) in run.enumerated() where Double(i) < elapsed * Double(run.count) { var c = ctx; c.opacity = 1; c.draw(slice, options: .disablesSubpixelQuantization) }
        }
    }
}
extension Text.Layout { fileprivate var allRuns: some RandomAccessCollection<Text.Layout.Run> { flatMap { line in line } } }
/// Tells which runs a text has for who draws it.
private struct Seen: TextRenderer {
    final class Told: @unchecked Sendable { var runs = "" }
    let told: Told
    func draw(layout: Text.Layout, in ctx: inout GraphicsContext) {
        told.runs = layout.map { $0.map { "\($0.count)\($0.layoutDirection == .rightToLeft ? "R" : "")" }.joined(separator: "+") }.joined(separator: "|")
        for line in layout { ctx.draw(line) }
    }
    @MainActor static func runs(_ t: some View, _ width: CGFloat) -> String {
        let told = Told(), c = UIHostingController(rootView: t.font(.system(size: 17)).textRenderer(Seen(told: told)).frame(width: width, alignment: .leading)), size = CGSize(width: 400, height: 100)
        let window = UIWindow(frame: CGRect(origin: .zero, size: size))
        window.rootViewController = c
        window.isHidden = false
        window.layoutIfNeeded()
        _ = UIGraphicsImageRenderer(size: size).image { _ in window.drawHierarchy(in: window.bounds, afterScreenUpdates: true) }
        window.isHidden = true
        return told.runs
    }
}
private func XCTAssertEqual(_ a: [CGFloat], _ b: [CGFloat], accuracy: CGFloat, line: UInt = #line) { XCTAssertEqual(a.count, b.count, line: line); for (x, y) in zip(a, b) { XCTAssertEqual(x, y, accuracy: accuracy, "\(a)", line: line) }    /// An app's own attachment is asked for its room as soon as it is in a text, with the line that it stands in and its place there; if it wants another one there, that is what it gets.
    func testAnAttachmentHearsWhereItStands() {
        final class Rest: NSTextAttachment {
            var heard: [String] = []
            override func attachmentBounds(for c: NSTextContainer?, proposedLineFragment l: CGRect, glyphPosition p: CGPoint, characterIndex i: Int) -> CGRect {
                heard.append("\(i): \(Int(l.minY)) \(Int(l.width)) \(String(format: "%.1f", l.height)) at \(Int(p.x)) \(Int(p.y))")
                // What is left of the line
                return CGRect(x: 0, y: 0, width: l.width - p.x - 10, height: 20)
            }
        }
        func words(_ a: NSTextAttachment) -> NSAttributedString {
            let t = NSMutableAttributedString(string: "one\ntwo "); t.append(NSAttributedString(attachment: a)); t.append(NSAttributedString(string: " three"))
            t.addAttribute(.font, value: UIFont(name: "Helvetica", size: 16)!, range: NSRange(location: 0, length: t.length))
            return t
        }
        let a = Rest(), b = Rest(), newer = UITextView(usingTextLayoutManager: true), older = UITextView(usingTextLayoutManager: false)
        for (v, one) in [(newer, a), (older, b)] { v.frame = CGRect(x: 0, y: 0, width: 200, height: 200); v.attributedText = words(one) }
        XCTAssertEqual(a.heard.last, "8: 0 190 18.4 at 31 14")
        XCTAssertEqual(b.heard.last, "8: 18 200 18.4 at 31 18")
        XCTAssertEqual(older.layoutManager.attachmentSize(forGlyphAt: 8).width, 200 - 31.13 - 10, accuracy: 0.1)
        let count = a.heard.count
        newer.textStorage.append(NSAttributedString(string: "!"))
        XCTAssertEqual(a.heard.count, count)
    }
}

/// Names of TextKit and of the help with writing that few apps use.
@MainActor final class TextNameTests: XCTestCase {
    final class Told: UITextView {
        var said: [String] = []
        override func viewportBounds(for c: NSTextViewportLayoutController) -> CGRect { said.append("bounds"); return super.viewportBounds(for: c) }
        override func textViewportLayoutControllerWillLayout(_ c: NSTextViewportLayoutController) { said.append("will"); super.textViewportLayoutControllerWillLayout(c) }
        override func textViewportLayoutController(_ c: NSTextViewportLayoutController, configureRenderingSurfaceFor f: NSTextLayoutFragment) { said.append("\(f.rangeInElement.location)"); super.textViewportLayoutController(c, configureRenderingSurfaceFor: f) }
        override func textViewportLayoutControllerDidLayout(_ c: NSTextViewportLayoutController) { said.append("did"); super.textViewportLayoutControllerDidLayout(c) }
    }
    /// What lays out a text goes into an archive with its containers, and with the text where that is there too; a line is one by itself when it comes back.
    func testLayoutsComeBackOutOfAnArchive() throws {
        func again<T: NSObject & NSSecureCoding>(_ x: T) throws -> T { try XCTUnwrap(NSKeyedUnarchiver.unarchivedObject(ofClass: T.self, from: NSKeyedArchiver.archivedData(withRootObject: x, requiringSecureCoding: true))) }
        let m = NSLayoutManager(), c = NSTextContainer(size: CGSize(width: 120, height: 400))
        (c.lineFragmentPadding, c.maximumNumberOfLines, c.lineBreakMode, c.widthTracksTextView) = (3, 2, .byTruncatingTail, true)
        c.exclusionPaths = [UIBezierPath(rect: CGRect(x: 0, y: 0, width: 20, height: 20))]
        (m.usesFontLeading, m.allowsNonContiguousLayout) = (false, true)
        m.addTextContainer(c)
        let n = try again(m), d = try XCTUnwrap(n.textContainers.first)
        XCTAssertEqual([n.usesFontLeading, n.allowsNonContiguousLayout, d.widthTracksTextView, d.heightTracksTextView, d.layoutManager === n], [false, true, true, false, true])
        XCTAssertEqual(d.size, c.size)
        XCTAssertEqual([d.lineFragmentPadding, CGFloat(d.maximumNumberOfLines), CGFloat(d.lineBreakMode.rawValue), d.exclusionPaths[0].bounds.width], [3, 2, 4, 20])
        let s = NSTextContentStorage(), l = NSTextLayoutManager()
        s.attributedString = NSAttributedString(string: "words and words", attributes: [.font: UIFont(name: "Helvetica", size: 16)!])
        s.addTextLayoutManager(l)
        l.textContainer = NSTextContainer(size: CGSize(width: 60, height: 0))
        let t = try again(s), k = try XCTUnwrap(t.textLayoutManagers.first)
        k.ensureLayout(for: k.documentRange); l.ensureLayout(for: l.documentRange)
        XCTAssertEqual(t.attributedString?.string, "words and words")
        XCTAssertEqual(k.usageBoundsForTextContainer, l.usageBoundsForTextContainer)
        let line = try again(NSTextLineFragment(string: "a line of words", range: NSRange(location: 2, length: 4)))
        XCTAssertEqual(line.characterRange, NSRange(location: 2, length: 4))
        XCTAssertEqual(line.attributedString.string, "a line of words")
    }
    /// Things of Core Text are the same when they are made of the same; of a line and its runs there is only each by itself.
    func testThingsOfCoreTextCompare() {
        let f = CTFontCreateWithName("Helvetica" as CFString, 12, nil)
        func tab(_ at: Double) -> CTTextTab { CTTextTabCreate(.right, at, nil) }
        XCTAssertEqual(tab(4), tab(4))
        XCTAssertNotEqual(tab(4), tab(5))
        XCTAssertEqual(Set([tab(1), tab(1), tab(2)]).count, 2)
        XCTAssertEqual(CTGlyphInfoCreateWithGlyph(5, f, "a" as CFString), CTGlyphInfoCreateWithGlyph(5, f, "a" as CFString))
        let line = CTLineCreateWithAttributedString(NSAttributedString(string: "a", attributes: [.font: f]))
        XCTAssertEqual(line, line)
        XCTAssertNotEqual(line, CTLineCreateWithAttributedString(NSAttributedString(string: "a", attributes: [.font: f])))
        XCTAssertTrue(UIFont.Weight.light < .bold)
        let t = UTType.png as NSObject as? UTTypeReference
        XCTAssertEqual(t?.preferredFilenameExtension, "png")
        XCTAssertEqual(t.map { $0 as UTType }, .png)
    }
    /// An app's kind of text view hears of what is laid out of what is seen, and of no more.
    func testATextViewHearsOfItsViewport() throws {
        let v = Told(usingTextLayoutManager: true)
        v.frame = CGRect(x: 0, y: 0, width: 200, height: 60)
        v.font = .systemFont(ofSize: 17)
        v.text = (0..<40).map { "line \($0)" }.joined(separator: "\n")
        v.layoutIfNeeded()
        let c = try XCTUnwrap(v.textLayoutManager?.textViewportLayoutController)
        XCTAssertTrue(c.delegate === v)
        v.said = []
        v.setNeedsLayout()
        v.layoutIfNeeded()
        XCTAssertEqual(v.said, ["will", "bounds", "0", "7", "14", "did"])
        XCTAssertEqual(c.viewportBounds.minY, 0)
        v.said = []
        v.contentOffset.y = 400
        v.layoutIfNeeded()
        XCTAssertFalse(v.said.contains("0"))
        XCTAssertEqual(c.viewportBounds.minY, 400 - v.textContainerInset.top)
    }
    func testRangesAndListElementsByTheirOtherNames() throws {
        let s = NSTextContentStorage()
        s.attributedString = NSAttributedString(string: "abcdef")
        let a = s.documentRange.location, b = s.documentRange.endLocation
        XCTAssertEqual(NSTextRange(location: a, endLocation: b), s.documentRange)
        XCTAssertNil(NSTextRange(location: b, endLocation: a))
        XCTAssertEqual(NSTextRange(location: a, endLocation: nil)?.isEmpty, true)
        let list = NSTextList(markerFormat: .disc, options: 0), child = NSTextListElement(contents: NSAttributedString(string: "b"), textList: list, childElements: nil)
        let over = NSTextListElement(parentElement: nil, textList: list, contents: NSAttributedString(string: "a"), childElements: [child])
        XCTAssertTrue(over.childElements.first === child)
        XCTAssertTrue(child.parent === over)
    }
    func testWhatIsSaidToAKeyboardAboutAConversation() {
        let mail = UIMailConversationContext(), one = UIMailConversationContext.MailEntry()
        (one.kind, one.text, mail.responseSubject) = (.news, "Hello", "Re: Hello")
        mail.entries = [one]
        XCTAssertEqual((mail.entries.first as? UIMailConversationContext.MailEntry)?.kind, .news)
        let talk = UIMessageConversationContext(), said = UIMessageConversationContext.MessageEntry()
        (said.dataKind, said.wasSentBySelf, talk.isJunk) = (.attachment, true, false)
        talk.entries = [said]
        XCTAssertEqual((talk.entries[0] as? UIMessageConversationContext.MessageEntry)?.dataKind, .attachment)
    }
    /// Nobody helps with writing here.
    func testThereIsNoHelpWithWriting() {
        final class Own: UIWritingToolsCoordinator {}
        final class V: UITextView { override var subclassForWritingToolsCoordinator: AnyClass { Own.self } }
        let v = V()
        XCTAssertTrue(v.writingToolsCoordinator is Own)
        XCTAssertTrue(v.writingToolsCoordinator.view === v)
        XCTAssertFalse(v.isWritingToolsActive)
        let text = UIWritingToolsCoordinator.Context(attributedString: NSAttributedString(string: "a"), range: NSRange(location: 0, length: 1))
        XCTAssertNil(v.writingToolsCoordinator.startTextAnimation(.indicateGrammar, for: text.range, in: text, writingDirection: .natural))
        XCTAssertFalse(v.writingToolsCoordinator.showGrammarPresentation(for: text.range, in: text))
    }
    /// A letter that a delegate calls one without a sign takes no room, or as much as it says, or goes to the next tab; it is asked with the line it stands in.
    /// The room between lines of Core Text: no less and no more than somebody says, and something on top.
    func testRoomBetweenLinesOfCoreText() {
        func rows(_ all: [(CTParagraphStyleSpecifier, CGFloat)]) -> CGFloat {
            let room = UnsafeMutablePointer<CGFloat>.allocate(capacity: 4)
            defer { room.deallocate() }
            let set = all.enumerated().map { i, one in room[i] = one.1; return CTParagraphStyleSetting(spec: one.0, valueSize: 8, value: room + i) }
            let s = NSAttributedString(string: "One\nTwo", attributes: [.font: UIFont.systemFont(ofSize: 17), NSAttributedString.Key(kCTParagraphStyleAttributeName as String): CTParagraphStyleCreate(set, set.count)])
            var at = [CGPoint](repeating: .zero, count: 2)
            CTFrameGetLineOrigins(CTFramesetterCreateFrame(CTFramesetterCreateWithAttributedString(s), CFRange(location: 0, length: 0), CGPath(rect: CGRect(x: 0, y: 0, width: 100, height: 100), transform: nil), nil), CFRange(location: 0, length: 0), &at)
            return at[0].y - at[1].y
        }
        XCTAssertEqual([rows([]), rows([(.lineSpacingAdjustment, 5)]), rows([(.minimumLineSpacing, 6)]), rows([(.minimumLineSpacing, 6), (.maximumLineSpacing, 4)]), rows([(.maximumLineSpacing, 1), (.lineSpacingAdjustment, 2)])], [20, 25, 26, 24, 21])
    }
    /// What texts' objects say of themselves when they are printed.
    func testWhatTextsObjectsSay() {
        let p = NSMutableParagraphStyle()
        (p.lineSpacing, p.paragraphSpacingBefore, p.firstLineHeadIndent, p.maximumLineHeight, p.usesDefaultHyphenation) = (1.5, 3.333333333, 1e7, 24.5, true)
        p.tabStops = [NSTextTab(textAlignment: .left, location: 10), NSTextTab(textAlignment: .center, location: 20.5)]
        XCTAssertEqual("\(p)", "Alignment Natural, LineSpacing 1.5, ParagraphSpacing 0, ParagraphSpacingBefore 3.33333, HeadIndent 0, TailIndent 0, FirstLineHeadIndent 1e+07, LineHeight 0/24.5, LineHeightMultiple 0 LineBreakMode WordWrapping, Tabs (\n    10L,\n    \"20.5C\"\n), DefaultTabInterval 0, Blocks (\n), Lists (\n), BaseWritingDirection Natural, HyphenationFactor 0, TighteningForTruncation NO, HeaderLevel 0 LineBreakStrategy 0, UsesDefaultHyphenation YES PresentationIntents (\n) ListIntentOrdinal 0 CodeBlockIntentLanguageHint ''")
        let list = NSTextList(markerFormat: NSTextList.MarkerFormat("{decimal}."), startingItemNumber: 3)
        XCTAssertTrue("\(list)".hasPrefix("NSTextList 0x") && "\(list)".hasSuffix(" format <{decimal}.> start at 3"), "\(list)")
        XCTAssertEqual("\(NSShadow())", "NSShadow {0, 0}")
        XCTAssertEqual(NSCoder.string(for: CGRect(x: 0.1, y: 5, width: 200 / 3, height: 1)), "{{0.10000000000000001, 5}, {66.666666666666671, 1}}")
        XCTAssertTrue("\(NSTextParagraph(attributedString: NSAttributedString(string: "Words")))".hasSuffix(" \"Words\">"))
    }
    /// How large a field says that it is: its words, its border, what stands at its ends and what an app's own room of the words leaves free, in Apple's numbers.
    func testHowLargeAFieldIs() {
        final class Own: UITextField {
            var room: UIEdgeInsets?
            override func textRect(forBounds b: CGRect) -> CGRect { room.map { b.inset(by: $0) } ?? super.textRect(forBounds: b) }
        }
        func side(_ w: CGFloat, _ h: CGFloat) -> UIView { UIView(frame: CGRect(x: 0, y: 0, width: w, height: h)) }
        for (border, plain, four, view, both, clear) in [(.none, 105, 113, 129, 169, 132), (.line, 113, 117, 137, 175, 140), (.bezel, 133, 127, 157, 190, 160), (.roundedRect, 133, 127, 157, 190, 160)] as [(UITextField.BorderStyle, CGFloat, CGFloat, CGFloat, CGFloat, CGFloat)] {
            func wide(_ change: (Own) -> Void) -> CGFloat { let f = Own(); f.borderStyle = border; f.font = .systemFont(ofSize: 17); f.text = "in attachment"; change(f); return f.intrinsicContentSize.width }
            XCTAssertEqual(wide { _ in }, plain)
            XCTAssertEqual(wide { $0.room = UIEdgeInsets(top: 4, left: 4, bottom: 4, right: 4) }, four)
            XCTAssertEqual(wide { $0.leftView = side(24, 24); $0.leftViewMode = .always }, view)
            XCTAssertEqual(wide { $0.leftView = side(24, 60); $0.leftViewMode = .always; $0.rightView = side(40, 10); $0.rightViewMode = .always }, both)
            XCTAssertEqual(wide { $0.leftView = side(24, 24); $0.leftViewMode = .whileEditing }, plain)
            XCTAssertEqual(wide { $0.clearButtonMode = .always }, clear)
        }
        // A text view that was laid out between its edges says from then on how high it is at that width.
        let t = UITextView(), v = UIView(frame: CGRect(x: 0, y: 0, width: 400, height: 800))
        t.isScrollEnabled = false; t.font = .systemFont(ofSize: 17); t.text = "Sample with several lines of words that go on and on for a while and then some more of it"
        t.translatesAutoresizingMaskIntoConstraints = false; v.addSubview(t)
        NSLayoutConstraint.activate([t.topAnchor.constraint(equalTo: v.topAnchor), t.leadingAnchor.constraint(equalTo: v.leadingAnchor), t.widthAnchor.constraint(lessThanOrEqualToConstant: 280)])
        v.layoutIfNeeded()
        XCTAssertEqual(t.intrinsicContentSize.height, 77, accuracy: 0.01); XCTAssertEqual(t.intrinsicContentSize, t.bounds.size)
    }
    /// What turns a font bold or lets it lean says so in what the font is for, and back it is the one it was.
    func testAFontTurnedAndBack() throws {
        func use(_ f: UIFontDescriptor) -> String? { f.fontAttributes[UIFontDescriptor.AttributeName(rawValue: "NSCTFontUIUsageAttribute")] as? String }
        let body = UIFont.preferredFont(forTextStyle: .body).fontDescriptor, bold = try XCTUnwrap(body.withSymbolicTraits(.traitBold)), both = try XCTUnwrap(body.withSymbolicTraits([.traitBold, .traitItalic]))
        XCTAssertEqual(use(bold), "UICTFontTextStyleEmphasizedBody"); XCTAssertEqual(use(both), "UICTFontTextStyleEmphasizedItalicBody")
        XCTAssertEqual(bold.symbolicTraits, .traitBold); XCTAssertEqual(both.symbolicTraits, [.traitBold, .traitItalic])
        XCTAssertEqual(bold.withSymbolicTraits([]), body)
        XCTAssertEqual(use(try XCTUnwrap(UIFont.systemFont(ofSize: 17, weight: .light).fontDescriptor.withSymbolicTraits(.traitItalic))), "CTFontLightItalicUsage")
        let t = UITextView(); t.text = "Words"; t.font = .preferredFont(forTextStyle: .headline); t.allowsEditingTextAttributes = true
        t.selectAll(nil); t.toggleItalics(nil)
        XCTAssertEqual(use(try XCTUnwrap(t.textStorage.attribute(.font, at: 0, effectiveRange: nil) as? UIFont).fontDescriptor), "UICTFontTextStyleItalicHeadline")
        // The same words again are no change, of which nobody hears.
        final class Ears: NSObject, NSTextStorageDelegate { var n = 0; func textStorage(_ s: NSTextStorage, didProcessEditing m: NSTextStorage.EditActions, range r: NSRange, changeInLength d: Int) { n += 1 } }
        let ears = Ears(); t.textStorage.delegate = ears
        t.attributedText = t.attributedText; XCTAssertEqual(ears.n, 0)
        t.text = ""; XCTAssertEqual(ears.n, 1)
    }
    func testWhatAnEditorGoesBy() throws {
        func laid(_ s: NSAttributedString, _ wide: CGFloat = 200, by delegate: (any NSLayoutManagerDelegate)? = nil) -> (NSTextStorage, NSLayoutManager, NSTextContainer) {
            let t = NSTextStorage(attributedString: s), m = NSLayoutManager(), c = NSTextContainer(size: CGSize(width: wide, height: 1e5))
            c.lineFragmentPadding = 0; m.delegate = delegate; t.addLayoutManager(m); m.addTextContainer(c); return (t, m, c)
        }
        let font = UIFont.systemFont(ofSize: 17), picture = NSTextAttachment()
        picture.bounds = CGRect(x: 0, y: 0, width: 30, height: 40)
        func with(_ before: String, _ after: String) -> NSAttributedString {
            let all = NSMutableAttributedString(string: before); all.append(NSAttributedString(attachment: picture)); all.append(NSAttributedString(string: after))
            all.addAttribute(.font, value: font, range: NSRange(location: 0, length: all.length)); return all
        }
        // A line of the older layout that has only a picture is as high as that, and with letters beside it those hang under it.
        for (s, high) in [(with("", ""), 40), (with("", "\n"), 40), (with("a", ""), 40 - font.descender)] as [(NSAttributedString, CGFloat)] {
            let (t, m, _) = laid(s); withExtendedLifetime(t) { XCTAssertEqual(m.lineFragmentRect(forGlyphAt: 0, effectiveRange: nil).height, high, accuracy: 0.01) }
        }
        picture.bounds.origin.y = -4
        do { let (t, m, c) = laid(with("a", "b")); withExtendedLifetime(t) { XCTAssertEqual(m.boundingRect(forGlyphRange: NSRange(location: 1, length: 1), in: c).minY, 0, accuracy: 0.01) } }
        // One that takes no room has no size, and its line is as high as the letters.
        do {
            let one = NSTextAttachment(); one.bounds = .zero
            let (t, m, _) = laid(NSMutableAttributedString(attachment: one, attributes: [.font: font]))
            withExtendedLifetime(t) { XCTAssertEqual(m.attachmentSize(forGlyphAt: 0), CGSize(width: -1, height: -1)); XCTAssertEqual(m.lineFragmentRect(forGlyphAt: 0, effectiveRange: nil).height, font.lineHeight, accuracy: 0.01) }
        }
        // What ends with a line break goes from its first letter to the edge.
        do {
            let (t, m, c) = laid(NSAttributedString(string: "Line 1\nLine 2", attributes: [.font: font]))
            withExtendedLifetime(t) { let r = m.boundingRect(forGlyphRange: NSRange(location: 5, length: 2), in: c); XCTAssertEqual(r.maxX, 200, accuracy: 0.01); XCTAssertEqual(r.minX, m.location(forGlyphAt: 5).x, accuracy: 0.01) }
        }
        // Who makes the glyphs is asked for each stretch that is written alike, and may leave one out by its first letter.
        final class Hiding: NSObject, NSLayoutManagerDelegate {
            var asked: [NSRange] = []
            func layoutManager(_ m: NSLayoutManager, shouldGenerateGlyphs g: UnsafePointer<CGGlyph>, properties p: UnsafePointer<NSLayoutManager.GlyphProperty>, characterIndexes c: UnsafePointer<Int>, font: UIFont, forGlyphRange r: NSRange) -> Int {
                asked.append(r)
                guard m.textStorage?.attribute(NSAttributedString.Key("hidden"), at: c[0], effectiveRange: nil) != nil else { return 0 }
                let none = [NSLayoutManager.GlyphProperty](repeating: .null, count: r.length); m.setGlyphs(g, properties: none, characterIndexes: c, font: font, forGlyphRange: r); return r.length
            }
        }
        let hides = Hiding(), some = NSMutableAttributedString(string: "one two three", attributes: [.font: font]); some.addAttribute(NSAttributedString.Key("hidden"), value: "", range: NSRange(location: 4, length: 4))
        do {
            let (t, m, c) = laid(some, by: hides), plain = laid(NSAttributedString(string: "one three", attributes: [.font: font]))
            withExtendedLifetime((t, plain.0)) { XCTAssertEqual(m.usedRect(for: c).width, plain.1.usedRect(for: plain.2).width, accuracy: 0.01) }
            XCTAssertEqual(Array(hides.asked.prefix(3)), [NSRange(location: 0, length: 4), NSRange(location: 4, length: 4), NSRange(location: 8, length: 5)])
        }
        // A font that is made bold and plain again is the one it was.
        let body = UIFont.preferredFont(forTextStyle: .body), bold = UIFont(descriptor: try XCTUnwrap(body.fontDescriptor.withSymbolicTraits(.traitBold)), size: 0)
        XCTAssertNotEqual(bold, body); XCTAssertEqual(UIFont(descriptor: try XCTUnwrap(bold.fontDescriptor.withSymbolicTraits([])), size: 0), body)
        // A text view without words is as high as one line, with what the font wants under it.
        for s in ["", "x"] { let v = UITextView(); v.isScrollEnabled = false; v.font = body; v.text = s; XCTAssertEqual(v.sizeThatFits(CGSize(width: 200, height: 0)).height, 38, accuracy: 0.01) }
        // How large it says that it is goes by its text, whatever an app's own answers who asks what fits.
        final class Low: UITextView { override func sizeThatFits(_ s: CGSize) -> CGSize { CGSize(width: 10, height: 11) } }
        let low = Low(); low.isScrollEnabled = false; low.font = font; low.text = "A few words"
        XCTAssertEqual(low.intrinsicContentSize.height, 36.333, accuracy: 0.01); XCTAssertGreaterThan(low.intrinsicContentSize.width, 80); XCTAssertEqual(low.sizeThatFits(.zero).height, 11)
        // A field leaves free what an app's own takes from its words' room.
        final class Roomy: UITextField { override func textRect(forBounds b: CGRect) -> CGRect { b.insetBy(dx: 4, dy: 4) }; override func editingRect(forBounds b: CGRect) -> CGRect { b.insetBy(dx: 4, dy: 4) } }
        let roomy = Roomy(), usual = UITextField(); for f in [roomy, usual] { f.font = font; f.text = "Words" }
        XCTAssertEqual(roomy.sizeThatFits(.zero).width - usual.sizeThatFits(.zero).width, 8, accuracy: 0.01); XCTAssertEqual(roomy.sizeThatFits(.zero).height - usual.sizeThatFits(.zero).height, 8, accuracy: 0.01)
        // Nothing in the place of nothing is no change.
        final class Ears: NSObject, NSTextStorageDelegate { var count = 0; func textStorage(_ s: NSTextStorage, didProcessEditing: NSTextStorage.EditActions, range: NSRange, changeInLength: Int) { count += 1 } }
        let ears = Ears(), bare = UITextView(); bare.textStorage.delegate = ears; bare.text = ""; XCTAssertEqual(ears.count, 0); bare.text = "a"; XCTAssertEqual(ears.count, 1)
    }
    /// Who is laid out may ask for a layout of what is around it, and gets it in the same round; the order of those in a view asks for none.
    func testLayoutsGoOnUntilNobodyAsks() {
        final class Grows: UIView {
            var high: NSLayoutConstraint!, laid = 0
            override func layoutSubviews() { super.layoutSubviews(); laid += 1; if high.constant < 70 { high.constant += 10 } }
        }
        let over = UIView(frame: CGRect(x: 0, y: 0, width: 300, height: 300)), grows = Grows(), other = UIView()
        grows.translatesAutoresizingMaskIntoConstraints = false; over.addSubview(grows); over.addSubview(other)
        grows.high = grows.heightAnchor.constraint(equalToConstant: 40)
        NSLayoutConstraint.activate([grows.topAnchor.constraint(equalTo: over.topAnchor), grows.leadingAnchor.constraint(equalTo: over.leadingAnchor), grows.widthAnchor.constraint(equalToConstant: 100), grows.high])
        over.layoutIfNeeded()
        XCTAssertEqual(grows.frame.height, 70); XCTAssertEqual(grows.laid, 4); XCTAssertFalse(over.layer.needsLayout())
        over.bringSubviewToFront(grows); XCTAssertEqual(over.subviews, [other, grows]); XCTAssertEqual(over.layer.sublayers, [other.layer, grows.layer]); XCTAssertFalse(over.layer.needsLayout())
        over.addSubview(UIView()); XCTAssertTrue(over.layer.needsLayout())
        // A cell that says in each layout where its line begins is done after the second.
        final class Lined: UITableViewCell { var laid = 0; override func layoutSubviews() { super.layoutSubviews(); laid += 1; separatorInset = UIEdgeInsets(top: 0, left: 40, bottom: 0, right: 0) } }
        let c = Lined(style: .default, reuseIdentifier: nil)
        c.layoutIfNeeded()
        XCTAssertEqual(c.laid, 2)
    }
    /// A font of nothing takes no room and harms nobody.
    func testAFontOfNothing() {
        let l = UILabel(), t = UITextView(frame: CGRect(x: 0, y: 0, width: 100, height: 100))
        (l.font, l.text) = (UIFont(), "Words")
        (t.font, t.text) = (UIFont(), "Words of more\nlines")
        XCTAssertEqual(UIFont().pointSize, 0)
        XCTAssertEqual(l.intrinsicContentSize, .zero)
        XCTAssertEqual(t.sizeThatFits(CGSize(width: 100, height: 1000)).height, 16)
        let window = UIWindow.ofThePhone(); window.addSubview(l); window.addSubview(t); window.makeKeyAndVisible()
        l.frame = CGRect(x: 0, y: 200, width: 100, height: 50)
        _ = UIGraphicsImageRenderer(bounds: window.bounds).image { _ in window.drawHierarchy(in: window.bounds, afterScreenUpdates: true) }
    }
    /// Parts of a font's tables that share their room
    func testPartsOfAFontsTables() {
        var h = KernFormatSpecificHeader(simpleArray: KernSimpleArrayHeader(rowWidth: 3, leftOffsetTable: 4, rightOffsetTable: 5, theArray: 6, firstTable: 7))
        XCTAssertEqual(h.simpleArray.rightOffsetTable, 5)
        XCTAssertEqual(h.stateTable.header.filler, 3)
        h.orderedList.nPairs = 9
        XCTAssertEqual([h.simpleArray.rowWidth, h.simpleArray.leftOffsetTable], [9, 4])
        XCTAssertEqual(BslnFormat0Part().deltas.31, 0)
        XCTAssertEqual(MemoryLayout<KerxCoordinateAction>.size, 8)
    }
    /// Blanks have a sign, and so have letters that control something; the end of a page is the end of a line.
    func testLettersThatNobodySeesHaveSigns() {
        let t = UITextView(usingTextLayoutManager: false), f = UIFont.systemFont(ofSize: 20)
        t.frame = CGRect(x: 0, y: 0, width: 360, height: 140)
        (t.font, t.text) = (f, "two words\nhard\u{C}page\u{7}bell")
        func place(_ i: Int) -> CGPoint { t.layoutManager.location(forGlyphAt: i) }
        func wide(_ s: String) -> CGFloat { s.size(withAttributes: [.font: f]).width }
        var lines = 0
        t.layoutManager.enumerateLineFragments(forGlyphRange: NSRange(location: 0, length: t.textStorage.length)) { _, _, _, _, _ in lines += 1 }
        XCTAssertEqual(lines, 3)
        XCTAssertEqual(place(4).x - place(3).x, wide(" "), accuracy: 0.01)
        XCTAssertEqual(place(20).x, place(19).x)
        (t.layoutManager.showsInvisibleCharacters, t.layoutManager.showsControlCharacters) = (true, true)
        XCTAssertEqual(place(4).x - place(3).x, wide("\u{25CA}"), accuracy: 0.01)
        XCTAssertEqual(place(20).x - place(19).x, wide("^G"), accuracy: 0.3)
    }
    func testLettersThatADelegateTakesForSigns() {
        final class Hides: NSObject, NSLayoutManagerDelegate {
            var action = NSLayoutManager.ControlCharacterAction(), usual: [Int] = [], lines: [CGRect] = [], pens: [CGFloat] = []
            func layoutManager(_ m: NSLayoutManager, shouldGenerateGlyphs g: UnsafePointer<CGGlyph>, properties p: UnsafePointer<NSLayoutManager.GlyphProperty>, characterIndexes c: UnsafePointer<Int>, font f: UIFont, forGlyphRange r: NSRange) -> Int {
                m.setGlyphs(g, properties: (0..<r.length).map { c[$0] == 2 ? .controlCharacter : p[$0] }, characterIndexes: c, font: f, forGlyphRange: r)
                return r.length
            }
            func layoutManager(_ m: NSLayoutManager, shouldUse a: NSLayoutManager.ControlCharacterAction, forControlCharacterAt i: Int) -> NSLayoutManager.ControlCharacterAction { if i == 2 { usual.append(a.rawValue); return action }; return a }
            func layoutManager(_ m: NSLayoutManager, boundingBoxForControlGlyphAt g: Int, for c: NSTextContainer, proposedLineFragment r: CGRect, glyphPosition p: CGPoint, characterIndex i: Int) -> CGRect { lines.append(r); pens.append(p.x); return CGRect(x: 0, y: 0, width: 30, height: 10) }
        }
        func pen(_ a: NSLayoutManager.ControlCharacterAction) -> (CGFloat, Hides) {
            let s = NSTextStorage(string: "ab#cd", attributes: [.font: UIFont.systemFont(ofSize: 17)]), m = NSLayoutManager(), c = NSTextContainer(size: CGSize(width: 200, height: 1000)), h = Hides()
            h.action = a
            m.delegate = h
            s.addLayoutManager(m)
            m.addTextContainer(c)
            return (m.location(forGlyphAt: 3).x, h)
        }
        XCTAssertEqual(pen([]).0, 23.96, accuracy: 0.05)
        XCTAssertEqual(pen(.zeroAdvancement).0, 23.96, accuracy: 0.05)
        XCTAssertEqual(pen(.horizontalTab).0, 33, accuracy: 0.05)
        let (x, h) = pen([.whitespace, .zeroAdvancement])
        XCTAssertEqual(x, 53.96, accuracy: 0.05)
        XCTAssertEqual(h.usual, [NSLayoutManager.ControlCharacterAction.zeroAdvancement.rawValue])
        XCTAssertEqual(h.lines.first?.height ?? 0, 20.29, accuracy: 0.05)
        XCTAssertEqual(h.pens.first ?? 0, 18.96, accuracy: 0.05)
    }
    /// An app's own kind of text mends what has changed itself, and hears of a change before its delegate does.
    func testAnOwnStorageMendsItself() {
        final class Own: NSTextStorage {
            let inner = NSMutableAttributedString()
            var log: [String] = []
            override var string: String { inner.string }
            override func attributes(at i: Int, effectiveRange r: NSRangePointer?) -> [NSAttributedString.Key: Any] { inner.attributes(at: i, effectiveRange: r) }
            override func replaceCharacters(in r: NSRange, with s: String) { inner.replaceCharacters(in: r, with: s); edited(.editedCharacters, range: r, changeInLength: (s as NSString).length - r.length) }
            override func setAttributes(_ a: [NSAttributedString.Key: Any]?, range r: NSRange) { inner.setAttributes(a, range: r); edited(.editedAttributes, range: r, changeInLength: 0) }
            override func invalidateAttributes(in r: NSRange) { log.append("void \(r.location) \(r.length)"); super.invalidateAttributes(in: r) }
            override func fixAttributes(in r: NSRange) { log.append("fix \(r.location) \(r.length)"); super.fixAttributes(in: r) }
        }
        let s = Own()
        s.append(NSAttributedString(string: "words", attributes: [.font: UIFont.systemFont(ofSize: 17)]))
        XCTAssertEqual(s.log, ["void 0 5", "fix 0 5"])
        s.addAttribute(.foregroundColor, value: UIColor.red, range: NSRange(location: 0, length: 2))
        XCTAssertEqual(s.log.suffix(2), ["void 0 2", "fix 0 2"])
        XCTAssertFalse(s.fixesAttributesLazily)
    }
    /// Who shows a text hears once that it has to be laid out again; the letters around one that no pair moves go together.
    func testWhoShowsATextIsAsked() {
        final class Port: NSObject, NSTextViewportLayoutControllerDelegate {
            var asked = 0
            func viewportBounds(for c: NSTextViewportLayoutController) -> CGRect { CGRect(x: 0, y: 0, width: 200, height: 50) }
            func textViewportLayoutController(_ c: NSTextViewportLayoutController, configureRenderingSurfaceFor f: NSTextLayoutFragment) {}
            func textViewportLayoutControllerReceivedSetNeedsLayout(_ c: NSTextViewportLayoutController) { asked += 1 }
        }
        let s = NSTextContentStorage(), m = NSTextLayoutManager(), c = NSTextContainer(size: CGSize(width: 200, height: 0)), p = Port()
        s.addTextLayoutManager(m)
        m.textContainer = c
        s.textStorage = NSTextStorage(string: "one\ntwo", attributes: [.font: UIFont.systemFont(ofSize: 17)])
        m.textViewportLayoutController.delegate = p
        m.textViewportLayoutController.layoutViewport()
        XCTAssertEqual(p.asked, 0)
        for _ in 0..<2 { s.performEditingTransaction { s.textStorage!.replaceCharacters(in: NSRange(location: 0, length: 3), with: "another") } }
        XCTAssertEqual(p.asked, 1)
        let t = NSTextStorage(string: "AVATAR fine", attributes: [.font: UIFont.systemFont(ofSize: 17)]), old = NSLayoutManager(), box = NSTextContainer(size: CGSize(width: 300, height: 1000))
        t.addLayoutManager(old)
        old.addTextContainer(box)
        XCTAssertEqual(old.firstUnlaidCharacterIndex(), 0)
        XCTAssertEqual(old.range(ofNominallySpacedGlyphsContaining: 1), NSRange(location: 1, length: 1))
        XCTAssertEqual(old.range(ofNominallySpacedGlyphsContaining: 6), NSRange(location: 4, length: 7))
        XCTAssertEqual(old.firstUnlaidCharacterIndex(), 11)
        // Under the last line is the end of its last letter.
        var part: CGFloat = 0
        XCTAssertEqual(old.characterIndex(for: CGPoint(x: 2, y: 500), in: box, fractionOfDistanceBetweenInsertionPoints: &part), 10)
        XCTAssertEqual(part, 1)
    }
}
