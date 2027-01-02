import SwiftUI
@_spi(Modules) import UIKit
import XCTest
@testable import App

/// Three places in a text, after a caret that is past them all.
private final class Searched: NSObject, UITextSearching {
    final class Spot: UITextPosition { let i: Int; init(_ i: Int) { self.i = i } }
    final class Part: UITextRange { let i: Int; init(_ i: Int) { self.i = i }; override var start: UITextPosition { Spot(i) }; override var end: UITextPosition { Spot(i) } }
    var at = 100
    var selectedTextRange: UITextRange? { Part(at) }
    var supportsTextReplacement: Bool { false }
    func compare(_ a: UITextRange, toRange b: UITextRange, document: Int?) -> ComparisonResult { let (x, y) = ((a as! Part).i, (b as! Part).i); return x < y ? .orderedAscending : x > y ? .orderedDescending : .orderedSame }
    func performTextSearch(queryString: String, options: UITextSearchOptions, resultAggregator a: UITextSearchAggregator<Int>) { for i in [1, 5, 9] { a.foundRange(Part(i), searchString: queryString, document: nil) }; a.finishedSearching() }
    func decorate(foundTextRange: UITextRange, document: Int?, usingStyle: UITextSearchFoundTextStyle) {}
    func clearAllDecoratedFoundText() {}
}
/// Finding words in a text, and a field that stands in the bar over the keys.
@MainActor final class FindTests: XCTestCase {
    private let words = "The quick brown fox jumps over the lazy dog.\nThen the other dog, a café-dog, goes THERE with them; cafe or not."
    private func window(_ c: UIViewController) -> UIWindow { let w = UIWindow(frame: UIScreen.main.bounds); w.rootViewController = c; w.makeKeyAndVisible(); w.layoutIfNeeded(); return w }
    private func text() -> (UITextView, UIWindow) {
        let t = UITextView(frame: CGRect(x: 0, y: 60, width: 402, height: 300)), c = UIViewController()
        (t.text, t.isFindInteractionEnabled) = (words, true)
        c.view.addSubview(t)
        return (t, window(c))
    }
    private func under(_ v: UIView) -> [UIView] { [v] + v.subviews.flatMap(under) }

    func testASessionGoesFromOneToTheNext() throws {
        let (t, w) = text(), i = try XCTUnwrap(t.findInteraction)
        XCTAssertNil(i.activeFindSession)
        i.presentFindNavigator(showingReplace: false)
        XCTAssertTrue(i.isFindNavigatorVisible)
        let s = try XCTUnwrap(i.activeFindSession as? UITextSearchingFindSession)
        XCTAssertTrue(s.searchableObject === t)
        func found(_ q: String) -> [Int] { s.performSearch(query: q, options: nil); let n = s.highlightedResultIndex; s.highlightNextResult(in: .forward); return [s.resultCount, n, s.highlightedResultIndex] }
        XCTAssertEqual(found("zebra"), [0, NSNotFound, NSNotFound])
        XCTAssertEqual(found(""), [0, NSNotFound, NSNotFound])
        t.selectedRange = NSRange(location: 50, length: 0)
        s.invalidateFoundResults()
        s.performSearch(query: "the", options: nil)
        XCTAssertEqual(s.highlightedResultIndex, 3, "asked for before there was any, from where the caret is")
        t.selectedRange = NSRange(location: 0, length: 0)
        XCTAssertEqual(found("the"), [7, NSNotFound, 0])
        t.selectedRange = NSRange(location: 109, length: 0)
        XCTAssertEqual(found("the"), [7, NSNotFound, 0], "the first one again where none comes after the caret")
        XCTAssertEqual(t.selectedRange, NSRange(location: 0, length: 3), "what is found is chosen")
        i.findPrevious()
        XCTAssertEqual(s.highlightedResultIndex, 6)
        i.findNext()
        XCTAssertEqual(s.highlightedResultIndex, 0)
        // Who isn't a text view goes to its last one there, and to the first from the caret on whichever way it is asked to go.
        let other = Searched(), alone = UITextSearchingFindSession(searchableObject: other)
        alone.performSearch(query: "any", options: nil)
        alone.highlightNextResult(in: .backward)
        XCTAssertEqual(alone.highlightedResultIndex, 2)
        other.at = 3
        alone.performSearch(query: "any", options: nil)
        alone.highlightNextResult(in: .backward)
        XCTAssertEqual(alone.highlightedResultIndex, 1)
        i.dismissFindNavigator()
        XCTAssertFalse(i.isFindNavigatorVisible)
        XCTAssertNil(i.activeFindSession)
        w.isHidden = true
    }
    func testItIsFoundByTheActionsOfAMenu() throws {
        let (t, w) = text(), i = try XCTUnwrap(t.findInteraction)
        XCTAssertTrue(t.canPerformAction(#selector(UIResponder.find(_:)), withSender: nil))
        XCTAssertFalse(t.canPerformAction(#selector(UIResponder.useSelectionForFind(_:)), withSender: nil))
        t.selectedRange = NSRange(location: 40, length: 3)
        t.useSelectionForFind(nil)
        XCTAssertEqual(i.searchText, "dog")
        t.find(nil)
        XCTAssertTrue(i.isFindNavigatorVisible)
        i.dismissFindNavigator()
        t.isFindInteractionEnabled = false
        XCTAssertFalse(t.canPerformAction(#selector(UIResponder.find(_:)), withSender: nil))
        w.isHidden = true
    }
    func testWhatIsFoundIsReplaced() throws {
        let (t, w) = text(), i = try XCTUnwrap(t.findInteraction)
        i.presentFindNavigator(showingReplace: true)
        let s = try XCTUnwrap(i.activeFindSession)
        XCTAssertTrue(s.supportsReplacement)
        t.selectedRange = NSRange(location: 0, length: 0)
        s.performSearch(query: "dog", options: nil)
        XCTAssertFalse(s.allowsReplacementForCurrentlyHighlightedResult)
        s.performSingleReplacement(query: "dog", replacementString: "cat", options: nil)
        XCTAssertEqual(t.selectedRange, NSRange(location: 43, length: 0), "the first one was gone to")
        XCTAssertEqual([s.resultCount, s.highlightedResultIndex], [2, NSNotFound])
        XCTAssertEqual(t.text, words.replacingOccurrences(of: "lazy dog", with: "lazy cat"))
        s.replaceAll(searchQuery: "dog", replacementString: "cow", options: nil)
        XCTAssertEqual(t.text, words.replacingOccurrences(of: "lazy dog", with: "lazy cat").replacingOccurrences(of: "dog", with: "cow"))
        XCTAssertEqual(s.resultCount, 2, "what stands there now is what is searched")
        t.undoManager?.undo()
        XCTAssertEqual(t.text, words, "all of one turn goes back together")
        XCTAssertEqual(t.selectedRange, NSRange(location: 40, length: 35), "and is chosen, from the first to the last")
        t.textStorage.replaceCharacters(in: NSRange(location: 0, length: 60), with: "")
        XCTAssertLessThanOrEqual(NSMaxRange(t.selectedRange), t.textStorage.length)
        i.dismissFindNavigator()
        t.isEditable = false
        i.presentFindNavigator(showingReplace: true)
        XCTAssertEqual(i.activeFindSession?.supportsReplacement, false)
        i.dismissFindNavigator()
        t.isFindInteractionEnabled = false
        XCTAssertNil(t.findInteraction)
        let own = UITextSearchingFindSession(searchableObject: t)
        own.performSearch(query: "dog", options: nil)
        XCTAssertEqual(own.resultCount, 0, "nobody asked that it can be searched")
        w.isHidden = true
    }
    /// Somebody writes in the bar.
    func testTheBarAsksAndCounts() throws {
        let (t, w) = text(), i = try XCTUnwrap(t.findInteraction)
        i.presentFindNavigator(showingReplace: false)
        let bar = try XCTUnwrap(Keyboard.window.flatMap { under($0).lazy.compactMap { $0 as? UISearchTextField }.first })
        XCTAssertTrue(bar.isFirstResponder)
        bar.insertText("dog")
        XCTAssertEqual(i.searchText, "dog")
        XCTAssertEqual(i.activeFindSession?.resultCount, 3)
        i.dismissFindNavigator()
        XCTAssertFalse(bar.isFirstResponder)
        w.isHidden = true
    }
    /// An app's own text, which says itself where words are.
    private final class Page: UIView, UITextSearching, UIFindInteractionDelegate {
        final class At: UITextPosition { let i: Int; init(_ i: Int) { self.i = i } }
        final class Part: UITextRange { let a: Int, b: Int; init(_ a: Int, _ b: Int) { (self.a, self.b) = (a, b) }; override var start: UITextPosition { At(a) }; override var end: UITextPosition { At(b) }; override var isEmpty: Bool { a == b } }
        var did: [String] = []
        var selectedTextRange: UITextRange? { nil }
        func findInteraction(_ interaction: UIFindInteraction, sessionFor view: UIView) -> UIFindSession? { UITextSearchingFindSession(searchableObject: self) }
        func findInteraction(_ interaction: UIFindInteraction, didBegin session: UIFindSession) { did.append("begins") }
        func findInteraction(_ interaction: UIFindInteraction, didEnd session: UIFindSession) { did.append("ends") }
        func compare(_ foundRange: UITextRange, toRange: UITextRange, document: AnyHashable??) -> ComparisonResult { let a = (foundRange as! Part).a, b = (toRange as! Part).a; return a < b ? .orderedAscending : a > b ? .orderedDescending : .orderedSame }
        func performTextSearch(queryString: String, options: UITextSearchOptions, resultAggregator: UITextSearchAggregator<AnyHashable?>) {
            did.append("search \(queryString)")
            for i in 0..<queryString.count { resultAggregator.foundRange(Part(i * 10, i * 10 + 2), searchString: queryString, document: nil) }
            resultAggregator.finishedSearching()
        }
        func decorate(foundTextRange: UITextRange, document: AnyHashable??, usingStyle style: UITextSearchFoundTextStyle) { did.append("\((foundTextRange as! Part).a) is \(style.rawValue)") }
        func clearAllDecoratedFoundText() { did.append("clear") }
        func willHighlight(foundTextRange: UITextRange, document: AnyHashable??) { did.append("to \((foundTextRange as! Part).a)") }
    }
    func testAnAppSearchesItsOwn() {
        let p = Page(), i = UIFindInteraction(sessionDelegate: p), c = UIViewController()
        p.addInteraction(i)
        c.view.addSubview(p)
        let w = window(c)
        i.presentFindNavigator(showingReplace: false)
        i.activeFindSession?.performSearch(query: "ab", options: nil)
        XCTAssertEqual(i.activeFindSession?.supportsReplacement, false)
        i.findNext()
        i.findNext()
        XCTAssertEqual(i.activeFindSession?.highlightedResultIndex, 1)
        i.dismissFindNavigator()
        XCTAssertEqual(p.did.first, "begins")
        XCTAssertTrue(p.did.contains("search ab") && p.did.contains("0 is 2") && p.did.contains("10 is 1") && p.did.contains("to 10"), "\(p.did)")
        XCTAssertEqual(p.did.last, "ends")
        w.isHidden = true
    }
    func testAnEditorsBarComesAndGoesAsTheAppSays() {
        final class Say: ObservableObject { @Published var shown = false }
        struct Edits: View { @ObservedObject var say: Say; @State var t = "one two one"; var body: some View { TextEditor(text: $t).findNavigator(isPresented: $say.shown) } }
        let say = Say(), w = window(UIHostingController(rootView: Edits(say: say)))
        func turn() { for _ in 0..<5 { RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.01)) } }
        turn()
        let t = under(w).lazy.compactMap { $0 as? UITextView }.first
        XCTAssertEqual(t?.findInteraction?.isFindNavigatorVisible, false)
        say.shown = true
        turn()
        XCTAssertEqual(t?.findInteraction?.isFindNavigatorVisible, true)
        t?.findInteraction?.dismissFindNavigator()
        turn()
        XCTAssertFalse(say.shown)
        w.isHidden = true
    }

    // MARK: A field in the bar over the keys

    private final class Chat: UIViewController {
        final class Bar: UIView { override var intrinsicContentSize: CGSize { .zero } }
        let bar = Bar(frame: CGRect(x: 0, y: 0, width: 100, height: 10)), field = UITextView()
        override func viewDidLoad() {
            super.viewDidLoad()
            (bar.autoresizingMask, field.isScrollEnabled, field.font, field.translatesAutoresizingMaskIntoConstraints) = (.flexibleHeight, false, .systemFont(ofSize: 17), false)
            bar.addSubview(field)
            NSLayoutConstraint.activate([field.leadingAnchor.constraint(equalTo: bar.leadingAnchor), field.trailingAnchor.constraint(equalTo: bar.trailingAnchor), field.topAnchor.constraint(equalTo: bar.topAnchor, constant: 10), field.bottomAnchor.constraint(equalTo: bar.bottomAnchor, constant: -10)])
        }
        override var canBecomeFirstResponder: Bool { true }
        override var inputAccessoryView: UIView? { bar }
    }
    /// It gets the focus, the bar goes up with the keys and is as high as what is in it, and it stays when the keys go.
    func testAFieldInTheBarOverTheKeys() {
        let c = Chat(), w = window(c)
        func top() -> CGFloat { c.bar.window.map { c.bar.convert(c.bar.bounds, to: $0).minY } ?? -1 }
        XCTAssertTrue(c.becomeFirstResponder())
        c.bar.layoutIfNeeded()
        let low = top(), high = c.bar.frame.height
        XCTAssertGreaterThan(low, 700)
        XCTAssertEqual(high, c.field.frame.height + 20, accuracy: 0.5)
        XCTAssertTrue(c.field.becomeFirstResponder())
        c.field.insertText("Hi")
        XCTAssertEqual(c.field.text, "Hi")
        XCTAssertLessThan(top(), low - 200)
        c.field.insertText("\nyou")
        c.field.reloadInputViews()
        XCTAssertEqual(c.bar.frame.height - high, 20.3, accuracy: 1)
        XCTAssertTrue(c.field.resignFirstResponder())
        XCTAssertGreaterThan(top(), 700)
        w.isHidden = true
    }
}
