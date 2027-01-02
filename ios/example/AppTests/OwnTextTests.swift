@_spi(Fingers) import UIKit
import XCTest

/// Letters of an app's own, each ten points wide and its lines twenty high.
private final class Paper: UIView, UITextInput {
    final class Spot: UITextPosition { let at: Int; init(_ i: Int) { at = i; super.init() } }
    final class Stretch: UITextRange {
        let r: NSRange
        init(_ a: Int, _ b: Int) { r = NSRange(location: min(a, b), length: abs(b - a)); super.init() }
        override var start: UITextPosition { Spot(r.location) }
        override var end: UITextPosition { Spot(NSMaxRange(r)) }
        override var isEmpty: Bool { r.length == 0 }
    }
    final class Piece: UITextSelectionRect {
        let own: CGRect, ends: (Bool, Bool)
        init(_ r: CGRect, _ e: (Bool, Bool)) { (own, ends) = (r, e); super.init() }
        override var rect: CGRect { own }
        override var containsStart: Bool { ends.0 }
        override var containsEnd: Bool { ends.1 }
    }
    var lines = ["one two three", "four five six", "seven"], told: [NSRange] = []
    private var words: NSString { lines.joined(separator: "\n") as NSString }
    override var canBecomeFirstResponder: Bool { true }
    private func at(_ p: UITextPosition) -> Int { (p as! Spot).at }
    private func place(_ i: Int) -> (line: Int, column: Int) { var i = i, n = 0; while n < lines.count - 1, i > lines[n].count { i -= lines[n].count + 1; n += 1 }; return (n, i) }
    private func index(_ n: Int, _ c: Int) -> Int { lines[..<n].reduce(0) { $0 + $1.count + 1 } + min(max(0, c), lines[n].count) }
    var hasText: Bool { true }
    func insertText(_ s: String) {}
    func deleteBackward() {}
    func text(in r: UITextRange) -> String? { words.substring(with: (r as! Stretch).r) }
    func replace(_ r: UITextRange, withText s: String) {}
    var picked = NSRange(location: 0, length: 0)
    var selectedTextRange: UITextRange? {
        get { Stretch(picked.location, NSMaxRange(picked)) }
        set { inputDelegate?.selectionWillChange(self); picked = (newValue as? Stretch)?.r ?? NSRange(location: 0, length: 0); told.append(picked); inputDelegate?.selectionDidChange(self) }
    }
    var markedTextRange: UITextRange? { nil }
    var markedTextStyle: [NSAttributedString.Key: Any]?
    func setMarkedText(_ s: String?, selectedRange: NSRange) {}
    func unmarkText() {}
    var beginningOfDocument: UITextPosition { Spot(0) }
    var endOfDocument: UITextPosition { Spot(words.length) }
    func textRange(from a: UITextPosition, to b: UITextPosition) -> UITextRange? { Stretch(at(a), at(b)) }
    func position(from p: UITextPosition, offset o: Int) -> UITextPosition? { let i = at(p) + o; return i < 0 || i > words.length ? nil : Spot(i) }
    func position(from p: UITextPosition, in d: UITextLayoutDirection, offset o: Int) -> UITextPosition? { position(from: p, offset: d == .left ? -o : o) }
    func compare(_ a: UITextPosition, to b: UITextPosition) -> ComparisonResult { at(a) < at(b) ? .orderedAscending : at(a) > at(b) ? .orderedDescending : .orderedSame }
    func offset(from a: UITextPosition, to b: UITextPosition) -> Int { at(b) - at(a) }
    weak var inputDelegate: UITextInputDelegate?
    lazy var tokenizer: UITextInputTokenizer = UITextInputStringTokenizer(textInput: self)
    func position(within r: UITextRange, farthestIn d: UITextLayoutDirection) -> UITextPosition? { d == .left ? r.start : r.end }
    func characterRange(byExtending p: UITextPosition, in d: UITextLayoutDirection) -> UITextRange? { nil }
    func baseWritingDirection(for p: UITextPosition, in d: UITextStorageDirection) -> NSWritingDirection { .leftToRight }
    func setBaseWritingDirection(_ d: NSWritingDirection, for r: UITextRange) {}
    func firstRect(for r: UITextRange) -> CGRect { selectionRects(for: r).first?.rect ?? .zero }
    func caretRect(for p: UITextPosition) -> CGRect { let s = place(at(p)); return CGRect(x: 10 * s.column, y: 20 * s.line, width: 2, height: 20) }
    func selectionRects(for r: UITextRange) -> [UITextSelectionRect] {
        let a = place(at(r.start)), b = place(at(r.end))
        return (a.line...b.line).map { n in let from = n == a.line ? a.column : 0, to = n == b.line ? b.column : lines[n].count; return Piece(CGRect(x: 10 * from, y: 20 * n, width: 10 * (to - from), height: 20), (n == a.line, n == b.line)) }
    }
    func closestPosition(to p: CGPoint) -> UITextPosition? { let n = max(0, min(lines.count - 1, Int(p.y / 20))); return Spot(index(n, Int((p.x / 10).rounded()))) }
    func closestPosition(to p: CGPoint, within r: UITextRange) -> UITextPosition? { closestPosition(to: p) }
    func characterRange(at p: CGPoint) -> UITextRange? { nil }
}

/// What the system does for a view that only says where its letters are.
@MainActor final class OwnTextTests: XCTestCase {
    private final class Hears: NSObject, UITextInteractionDelegate {
        var all: [String] = [], refuses = false
        func interactionShouldBegin(_ i: UITextInteraction, at p: CGPoint) -> Bool { all.append("may"); return !refuses }
        func interactionWillBegin(_ i: UITextInteraction) { all.append("begins") }
        func interactionDidEnd(_ i: UITextInteraction) { all.append("ended") }
    }
    private func shown(_ mode: UITextInteractionMode, _ hears: Hears) -> (UIWindow, Paper) {
        let w = UIWindow(frame: CGRect(x: 0, y: 0, width: 300, height: 400)), p = Paper(frame: CGRect(x: 50, y: 100, width: 200, height: 100)), i = UITextInteraction(for: mode)
        (w.rootViewController, w.isHidden) = (UIViewController(), false)
        w.rootViewController!.view.addSubview(p)
        (i.textInput, i.delegate) = (p, hears)
        p.addInteraction(i)
        return (w, p)
    }
    private func tap(_ x: CGFloat, _ y: CGFloat, _ times: Int = 1, in w: UIWindow) { for n in 1...times { let f = Finger(CGPoint(x: x, y: y), in: w, taps: n); f.down(); f.up() } }

    func testFingersChooseInAViewOfAnApp() throws {
        let hears = Hears(), (w, p) = shown(.editable, hears)
        func seen<T: UIView>(_ k: T.Type) -> [T] { p.subviews.compactMap { $0 as? T }.filter { !$0.isHidden } }
        XCTAssertTrue(seen(UIStandardTextCursorView.self).isEmpty)
        // Near the end of "two"
        tap(108, 110, in: w)
        XCTAssertTrue(p.isFirstResponder)
        XCTAssertEqual(p.picked, NSRange(location: 7, length: 0))
        XCTAssertEqual(hears.all, ["may", "begins", "ended"])
        XCTAssertEqual(seen(UIStandardTextCursorView.self).map(\.frame), [CGRect(x: 70, y: 0, width: 2, height: 20)])
        tap(115, 130, 2, in: w)
        XCTAssertEqual(p.picked, NSRange(location: 19, length: 4))
        XCTAssertTrue(seen(UIStandardTextCursorView.self).isEmpty)
        XCTAssertEqual(seen(UIStandardTextSelectionHandleView.self).map(\.frame), [CGRect(x: 50, y: 20, width: 16.5, height: 20), CGRect(x: 89, y: 20, width: 16.5, height: 20)])
        XCTAssertTrue(p.interactions.contains { ($0 as? UITextSelectionDisplayInteraction)?.isActivated == true })
        XCTAssertEqual(seen(UIStandardTextSelectionHighlightView.self).first?.selectionRects.map(\.rect), [CGRect(x: 50, y: 20, width: 40, height: 20)])
        // The app chooses by itself.
        p.selectedTextRange = p.textRange(from: Paper.Spot(4), to: Paper.Spot(30))
        XCTAssertEqual(seen(UIStandardTextSelectionHighlightView.self).first?.selectionRects.count, 3)
        p.resignFirstResponder()
        XCTAssertTrue(seen(UIStandardTextSelectionHandleView.self).isEmpty)
    }
    func testAnAppMayRefuseAFinger() {
        let hears = Hears(), (w, p) = shown(.editable, hears)
        hears.refuses = true
        tap(120, 110, in: w)
        XCTAssertEqual(hears.all, ["may"])
        XCTAssertFalse(p.isFirstResponder)
        XCTAssertTrue(p.told.isEmpty)
    }
    /// Words that are only read have no caret, but are chosen.
    func testWordsThatAreOnlyRead() {
        let hears = Hears(), (w, p) = shown(.nonEditable, hears)
        // One tap only takes the focus, and the one who has a say in it is asked and hears nothing else.
        tap(115, 130, in: w)
        XCTAssertTrue(p.isFirstResponder)
        XCTAssertTrue(p.told.isEmpty)
        XCTAssertEqual(hears.all, ["may"])
        tap(115, 130, 2, in: w)
        XCTAssertEqual(p.picked, NSRange(location: 19, length: 4))
        XCTAssertFalse(hears.all.contains("begins"))
        XCTAssertTrue(p.subviews.filter { $0 is UIStandardTextCursorView }.allSatisfy(\.isHidden))
        // Beside it nothing is chosen any more.
        tap(245, 105, in: w)
        XCTAssertEqual(p.picked.length, 0)
    }
    /// An app that looks after fingers itself has the caret and the handles, and may bring its own.
    func testOnlyWhatIsSeenOfAChoice() {
        final class Bar: UIView, UITextCursorView { var isBlinking = true; func resetBlinkAnimation() {} }
        let hears = Hears(), (_, p) = shown(.editable, hears), d = UITextSelectionDisplayInteraction(textInput: p, delegate: nil), bar = Bar()
        p.interactions.forEach(p.removeInteraction)
        XCTAssertTrue(p.subviews.isEmpty)
        d.cursorView = bar
        p.addInteraction(d)
        p.picked = NSRange(location: 3, length: 0)
        d.isActivated = false
        XCTAssertTrue(bar.isHidden)
        d.isActivated = true
        XCTAssertEqual(bar.frame, CGRect(x: 30, y: 0, width: 2, height: 20))
        XCTAssertFalse(bar.isHidden)
        p.picked.length = 2
        d.setNeedsSelectionUpdate()
        XCTAssertTrue(bar.isHidden)
    }
}
