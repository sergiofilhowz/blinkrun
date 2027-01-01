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
}
