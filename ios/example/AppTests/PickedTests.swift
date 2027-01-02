import SwiftUI
import UIKit
import XCTest

/// What is chosen in an attributed text stays there while the text changes, and an editor writes both.
@MainActor final class PickedTests: XCTestCase {
    private func at(_ t: AttributedString, _ n: Int) -> AttributedString.Index { t.index(t.startIndex, offsetByCharacters: n) }
    private func place(_ s: AttributedTextSelection, _ t: AttributedString) -> [Int] {
        func n(_ i: AttributedString.Index) -> Int { t.characters.distance(from: t.startIndex, to: i) }
        switch s.indices(in: t) { case .insertionPoint(let i): return [n(i)]; case .ranges(let r): return r.ranges.flatMap { [n($0.lowerBound), n($0.upperBound)] } }
    }
    func testLettersInPlaceOfWhatIsChosen() {
        var t = AttributedString("print name)"), s = AttributedTextSelection(insertionPoint: at(t, 5))
        t.replaceSelection(&s, withCharacters: ["("])
        XCTAssertEqual(String(t.characters), "print( name)")
        XCTAssertEqual(place(s, t), [6])
        s = AttributedTextSelection(range: at(t, 7)..<at(t, 11))
        t.replaceSelection(&s, with: AttributedString("it"))
        XCTAssertEqual(String(t.characters), "print( it)")
        XCTAssertEqual(place(s, t), [9])
    }
    func testItStaysAtItsWords() {
        var t = AttributedString("one two three"), s = AttributedTextSelection(range: at(t, 4)..<at(t, 7))
        t.transform(updating: &s) { t in
            t.insert(AttributedString("zero 👋🏽 "), at: t.startIndex)
            t[t.range(of: "three")!].foregroundColor = .red
        }
        XCTAssertEqual(String(t[s].characters), "two")
        XCTAssertEqual(place(s, t), [11, 14])
        t.transformAttributes(in: &s) { $0.foregroundColor = .blue }
        XCTAssertEqual(t[t.range(of: "two")!].foregroundColor, .blue)
        XCTAssertNil(t[t.range(of: "one")!].foregroundColor)
        XCTAssertEqual(t[t.range(of: "three")!].foregroundColor, .red)
        var r = t.range(of: "three")!
        t.transform(updating: &r) { $0.characters.removeFirst(7) }
        XCTAssertEqual(String(t[r].characters), "three")
    }
    func testSeveralParts() {
        var t = AttributedString("a b a b")
        t[RangeSet(t.characters.ranges(of: "a"))].foregroundColor = .green
        XCTAssertEqual(t.runs.map { String(t[$0.range].characters) }, ["a", " b ", "a", " b"])
        XCTAssertEqual(String(t[RangeSet(t.characters.ranges(of: "b"))].characters), "bb")
    }
    private final class Kept: ObservableObject { @Published var text = AttributedString("Hello world"); @Published var at = AttributedTextSelection() }
    private struct Writes: View { @ObservedObject var kept: Kept; var body: some View { TextEditor(text: $kept.text, selection: $kept.at) } }
    private func find(_ v: UIView) -> UITextView? { v as? UITextView ?? v.subviews.lazy.compactMap { self.find($0) }.first }
    func testAnEditorKeepsTheLooks() throws {
        let k = Kept(), host = UIHostingController(rootView: Writes(kept: k)), window = UIWindow(frame: CGRect(x: 0, y: 0, width: 402, height: 874))
        func turn() { RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.05)); window.layoutIfNeeded() }
        k.text[k.text.range(of: "world")!].foregroundColor = .red
        k.at = AttributedTextSelection(insertionPoint: k.text.endIndex)
        window.rootViewController = host; window.isHidden = false; window.layoutIfNeeded()
        let v = try XCTUnwrap(find(host.view))
        XCTAssertEqual(v.selectedRange, NSRange(location: 11, length: 0))
        v.becomeFirstResponder(); v.insertText("s"); turn()
        XCTAssertEqual(String(k.text.characters), "Hello worlds")
        XCTAssertEqual(k.text[k.text.range(of: "worlds")!].foregroundColor, .red)
        XCTAssertEqual(place(k.at, k.text), [12])
        v.selectedRange = NSRange(location: 0, length: 5); turn()
        XCTAssertEqual(place(k.at, k.text), [0, 5])
        k.text.transformAttributes(in: &k.at) { $0.foregroundColor = .blue }; turn()
        XCTAssertEqual(v.selectedRange, NSRange(location: 0, length: 5))
        v.insertText("Bye"); turn()
        XCTAssertEqual(String(k.text.characters), "Bye worlds")
        XCTAssertEqual(k.text[k.text.range(of: "Bye")!].foregroundColor, .blue)
        XCTAssertNil(k.text[k.text.range(of: " ")!].foregroundColor)
    }
    /// Paragraphs may say where they stand and how high their lines are; the same numbers as an iPhone has for them.
    private func paragraphs() -> AttributedString {
        func one(_ s: String, _ f: (inout AttributedString) -> Void = { _ in }) -> AttributedString { var a = AttributedString(s + " words that go on in a second line, as they are more than one holds"); f(&a); return a }
        return [one("right") { $0.swiftUI.alignment = .right }, one("centred") { $0.swiftUI.alignment = .center }, one("loose") { $0.swiftUI.lineHeight = .loose }, one("exact") { $0.swiftUI.lineHeight = .exact(points: 40) },
            one("tight") { $0.swiftUI.lineHeight = .tight }, one("more") { $0.swiftUI.lineHeight = .leading(increase: 12) }, one("usual")].reduce(AttributedString()) { $0 + ($0.characters.isEmpty ? AttributedString() : AttributedString("\n")) + $1 }
    }
    func testParagraphsOfATextHaveASideAndAHeight() {
        let all = paragraphs(), ends = all.characters.indices.filter { all.characters[$0] == "\n" } + [all.endIndex]
        var from = all.startIndex, heights: [CGFloat] = []
        for end in ends {
            let c = UIHostingController(rootView: Text(AttributedString(all[from..<end])).font(.system(size: 17)).frame(width: 300))
            heights.append(c.sizeThatFits(in: CGSize(width: 320, height: 2000)).height)
            if end < all.endIndex { from = all.characters.index(after: end) }
        }
        for (a, b) in zip(heights, [40.667, 40.667, 51, 80, 34, 58, 40.667]) { XCTAssertEqual(a, b, accuracy: 0.01, "\(heights)") }
        let w = UIWindow(frame: CGRect(x: 0, y: 0, width: 300, height: 90)), c = UIHostingController(rootView: Text({ var s = AttributedString("left\nright"); s[s.range(of: "right")!].swiftUI.alignment = .right; return s }()).frame(width: 300, height: 90).background(.white).ignoresSafeArea())
        w.rootViewController = c
        w.isHidden = false
        w.layoutIfNeeded()
        let p = Pixels(UIGraphicsImageRenderer(size: w.bounds.size, format: .init(for: UITraitCollection(displayScale: 1))).image { _ in w.drawHierarchy(in: w.bounds, afterScreenUpdates: true) })
        func ink(_ rows: Range<Int>) -> [Int] { (0..<300).filter { x in rows.contains { y in p.at(CGFloat(x), CGFloat(y))[0] < 128 } } }
        let over = ink(0..<45), under = ink(45..<90)
        XCTAssertEqual(under.last.map { 299 - $0 } ?? -1, 0, accuracy: 2)
        XCTAssertEqual(over.first ?? -1, 1, accuracy: 1)
        w.isHidden = true
    }
    func testParagraphsOfAnEditorHaveAStyle() throws {
        let k = Kept(), host = UIHostingController(rootView: Writes(kept: k).font(.system(size: 17))), window = UIWindow(frame: CGRect(x: 0, y: 0, width: 402, height: 874))
        func turn() { RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.05)); window.layoutIfNeeded() }
        k.text = paragraphs()
        window.rootViewController = host; window.isHidden = false; window.layoutIfNeeded()
        let v = try XCTUnwrap(find(host.view))
        var said: [String] = []
        v.attributedText.enumerateAttribute(.paragraphStyle, in: NSRange(location: 0, length: v.attributedText.length)) { p, _, _ in let p = p as! NSParagraphStyle; said.append("\(p.alignment.rawValue) \(p.lineHeightMultiple) \(p.minimumLineHeight) \(p.lineSpacing)") }
        XCTAssertEqual(said, ["2 0.0 0.0 0.0", "1 0.0 0.0 0.0", "4 1.5 0.0 0.0", "4 0.0 40.0 0.0", "4 1.0 0.0 0.0", "4 0.0 0.0 12.0", "4 0.0 0.0 0.0"])
        // Two that become one are as the first of them was.
        let n = (v.text as NSString).range(of: "\n").location
        v.becomeFirstResponder()
        v.selectedRange = NSRange(location: n + 1, length: 0); turn()
        v.deleteBackward(); turn()
        XCTAssertEqual(k.text.runs[AttributeScopes.CoreTextAttributes.TextAlignmentAttribute.self].map { $0.0 }, [.right, nil, nil, nil, nil, nil], "each paragraph by itself")
        XCTAssertEqual((v.attributedText.attribute(.paragraphStyle, at: n + 5, effectiveRange: nil) as? NSParagraphStyle)?.alignment, .right)
        window.isHidden = true
    }
    private struct Green: AttributedTextValueConstraint {
        typealias Scope = AttributeScopes.SwiftUIAttributes
        typealias AttributeKey = AttributeScopes.SwiftUIAttributes.ForegroundColorAttribute
        func constrain(_ c: inout Attributes) { c.foregroundColor = c.underlineStyle == nil ? nil : .green }
    }
    private struct Rules: AttributedTextFormattingDefinition { typealias Scope = AttributeScopes.SwiftUIAttributes; var body: some AttributedTextFormattingDefinition<AttributeScopes.SwiftUIAttributes> { Green() } }
    private struct Ruled: View { @ObservedObject var kept: Kept; var body: some View { Writes(kept: kept).attributedTextFormattingDefinition(Rules()) } }
    /// Bold letters that somebody makes in an editor get into the app's text, and what the editor doesn't allow goes with the first change.
    func testAnEditorMakesLettersBold() throws {
        let k = Kept(), host = UIHostingController(rootView: Ruled(kept: k)), window = UIWindow(frame: CGRect(x: 0, y: 0, width: 402, height: 874))
        func turn() { RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.05)); window.layoutIfNeeded() }
        k.text[k.text.range(of: "ello")!].foregroundColor = .red
        window.rootViewController = host
        window.makeKeyAndVisible()
        defer { window.rootViewController = nil; window.isHidden = true }
        turn()
        let v = try XCTUnwrap(find(host.view))
        XCTAssertTrue(v.becomeFirstResponder())
        XCTAssertEqual(k.text[k.text.range(of: "ello")!].foregroundColor, .red)
        v.selectedRange = NSRange(location: 6, length: 5)
        XCTAssertTrue(v.canPerformAction(#selector(UIResponder.toggleBoldface(_:)), withSender: nil))
        v.toggleBoldface(nil)
        v.toggleUnderline(nil)
        turn()
        let world = k.text.range(of: "world")!
        XCTAssertEqual(k.text[world].font, Font.default.bold())
        XCTAssertNotNil(k.text[world].underlineStyle)
        XCTAssertEqual(k.text[world].foregroundColor, .green)
        XCTAssertNil(k.text[k.text.range(of: "ello")!].foregroundColor)
        // What is written next is bold by itself.
        v.selectedRange = NSRange(location: 0, length: 0)
        v.toggleBoldface(nil)
        v.insertText("X")
        turn()
        XCTAssertEqual(k.text[k.text.range(of: "X")!].font, Font.default.bold())
        XCTAssertNil(k.text[k.text.range(of: "H")!].font)
    }
    /// Lines from the right that stand at the left have their blanks outside, and those of both sides are as wide as the widest.
    func testLinesOfBothDirections() {
        func wide(_ s: String, _ width: CGFloat, _ way: Text.AlignmentStrategy) -> CGFloat { UIHostingController(rootView: Text(s).multilineTextAlignment(strategy: way)).sizeThatFits(in: CGSize(width: width, height: 1000)).width }
        let s = "\u{5E9}\u{5DC}\u{5D5}\u{5DD} \u{5DC}\u{5DB}\u{5D5}\u{5DC}\u{5DD} \u{5D5}\u{5DC}\u{5DB}\u{5DC} \u{5D4}\u{5E2}\u{5D5}\u{5DC}\u{5DD}"
        XCTAssertEqual(wide(s, 150, .writingDirectionBased) - wide(s, 150, .layoutBased), 4.333, accuracy: 0.4)
        XCTAssertLessThan(wide("Hello there, you all!\n\u{5E9}\u{5DC}\u{5D5}\u{5DD}!", 300, .writingDirectionBased), 160)
    }
}
