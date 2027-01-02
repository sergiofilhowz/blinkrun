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
        XCTAssertTrue(i.activeFindSession === s, "the session is kept")
        XCTAssertEqual(s.resultCount, 0)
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
        XCTAssertEqual(t.selectedRange, NSRange(location: 60, length: 3), "the first one is another, and it goes on to the next")
        XCTAssertEqual([s.resultCount, s.highlightedResultIndex], [2, 0])
        XCTAssertEqual([i.searchText, i.replacementText], ["dog", "cat"])
        XCTAssertEqual(t.text, words.replacingOccurrences(of: "lazy dog", with: "lazy cat"))
        s.replaceAll(searchQuery: "dog", replacementString: "cow", options: nil)
        XCTAssertEqual(t.text, words.replacingOccurrences(of: "lazy dog", with: "lazy cat").replacingOccurrences(of: "dog", with: "cow"))
        XCTAssertEqual(s.resultCount, 2, "what stands there now is what is searched")
        t.undoManager?.undo()
        XCTAssertEqual(t.text, words, "all of one turn goes back together")
        XCTAssertEqual(t.selectedRange, NSRange(location: 40, length: 35), "and is chosen, from the first to the last")
        XCTAssertEqual(s.resultCount, 3, "they are looked for in the text as it is now")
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
    /// Somebody writes in the bar: what he writes quickly is looked for once. When the keys go it stays, lower, and whoever closes it then goes on in the text.
    func testTheBarAsksAndCounts() async throws {
        let (t, w) = text(), i = try XCTUnwrap(t.findInteraction)
        w.isHidden = true
        let w2 = UIWindow.ofThePhone()
        w2.rootViewController = w.rootViewController
        w2.makeKeyAndVisible()
        t.delegate = heard
        i.presentFindNavigator(showingReplace: false)
        func named(_ n: String) throws -> UIView { try XCTUnwrap(Keyboard.window.flatMap { under($0).first { $0.accessibilityIdentifier == n && !$0.isHidden } }, n) }
        func place(_ n: String) throws -> CGRect { let v = try named(n), r = v.convert(v.bounds, to: nil); return CGRect(x: r.minX, y: (r.minY * 3).rounded() / 3, width: r.width, height: r.height) }
        let bar = try XCTUnwrap(named("find.searchField") as? UISearchTextField)
        XCTAssertTrue(bar.isFirstResponder)
        for c in "dog" { bar.insertText(String(c)) }
        XCTAssertEqual(i.searchText, "dog")
        try await Task.sleep(for: .milliseconds(250))
        XCTAssertEqual(i.activeFindSession?.resultCount, 3)
        XCTAssertEqual(heard.chosen, [NSRange(location: 40, length: 3)])
        XCTAssertEqual((try named("find.resultLabel") as? UILabel)?.text, "1 of 3")
        XCTAssertEqual(try ["find.doneButton", "find.searchField", "find.previousButton", "find.nextButton"].map(place), [CGRect(x: 17, y: 1540 / 3.0, width: 48, height: 48), CGRect(x: 74, y: 1540 / 3.0, width: 222, height: 48), CGRect(x: 305, y: 1540 / 3.0, width: 40, height: 48), CGRect(x: 345, y: 1540 / 3.0, width: 40, height: 48)])
        XCTAssertFalse(bar.delegate?.textFieldShouldReturn?(bar) ?? true)
        XCTAssertFalse(bar.isFirstResponder)
        XCTAssertEqual(i.activeFindSession?.highlightedResultIndex, 0)
        XCTAssertEqual(try place("find.doneButton"), CGRect(x: 17, y: 813, width: 48, height: 48))
        i.presentFindNavigator(showingReplace: true)
        Keyboard.window?.layoutIfNeeded()
        XCTAssertEqual(try ["find.doneButton", "find.searchField", "find.replaceField", "find.replaceButton"].map(place), [CGRect(x: 17, y: 512, width: 48, height: 48), CGRect(x: 83, y: 478, width: 203, height: 32), CGRect(x: 83, y: 519, width: 203, height: 32), CGRect(x: 295, y: 519, width: 80, height: 32)])
        XCTAssertEqual((try named("find.resultLabel") as? UILabel)?.text, "2/3")
        i.dismissFindNavigator()
        XCTAssertFalse(bar.isFirstResponder || t.isFirstResponder)
        // Again from what is chosen now, to the next one
        i.presentFindNavigator(showingReplace: false)
        XCTAssertEqual(i.activeFindSession?.highlightedResultIndex, 2)
        let again = try XCTUnwrap(named("find.searchField") as? UISearchTextField)
        _ = again.delegate?.textFieldShouldReturn?(again)
        (try named("find.doneButton") as? UIButton)?.sendActions(for: .primaryActionTriggered)
        XCTAssertTrue(t.isFirstResponder && !i.isFindNavigatorVisible)
        t.resignFirstResponder()
        w2.isHidden = true
    }
    /// The menu in the bar: letters as they are, whole words, another line for other words; each goes on to the next one. Before an app's own session ends the bar is still there.
    func testHowWordsAreLookedFor() async throws {
        final class Own: NSObject, UIFindInteractionDelegate {
            let text: UITextView
            var told: [String] = []
            init(_ t: UITextView) { text = t }
            func findInteraction(_ i: UIFindInteraction, sessionFor v: UIView) -> UIFindSession? { UITextSearchingFindSession(searchableObject: text) }
            func findInteraction(_ i: UIFindInteraction, didBegin s: UIFindSession) { told.append("begins at \(s.highlightedResultIndex == NSNotFound ? -1 : s.highlightedResultIndex)") }
            func findInteraction(_ i: UIFindInteraction, didEnd s: UIFindSession) { told.append("ends \(i.isFindNavigatorVisible)") }
        }
        let (t, w) = text(), i = try XCTUnwrap(t.findInteraction)
        t.text = "The other dog, the theme, then the end."
        t.selectedRange = NSRange(location: 0, length: 0)
        i.searchText = "the"
        i.presentFindNavigator(showingReplace: false)
        let s = try XCTUnwrap(i.activeFindSession)
        XCTAssertEqual([s.resultCount, s.highlightedResultIndex], [6, 0])
        func presses(_ name: String) throws {
            Keyboard.window?.layoutIfNeeded()
            let how = try XCTUnwrap(Keyboard.window.flatMap { under($0).first { $0.accessibilityIdentifier == "find.settingsButton" } } as? UIButton)
            how.sendActions(for: .primaryActionTriggered)
            XCTAssertTrue(Menus.isOpen)
            let all = i.menu.children.flatMap { ($0 as? UIMenu)?.children ?? [$0] }
            XCTAssertEqual(all.map(\.title), ["Find", "Find & Replace", "Match Case", "Whole Words"])
            Menus.close()
            try XCTUnwrap(all.first { $0.title == name } as? UIAction).performWithSender(nil, target: nil)
        }
        try presses("Match Case")
        XCTAssertEqual([s.resultCount, s.highlightedResultIndex], [5, 0])
        try presses("Whole Words")
        XCTAssertEqual([s.resultCount, s.highlightedResultIndex], [2, 0])
        try presses("Match Case")
        XCTAssertEqual([s.resultCount, s.highlightedResultIndex], [3, 2])
        // Asked for again while it is there, it goes on too.
        i.presentFindNavigator(showingReplace: true)
        XCTAssertEqual(s.highlightedResultIndex, 0)
        try presses("Find")
        XCTAssertNil(Keyboard.window.flatMap { under($0).first { $0.accessibilityIdentifier == "find.replaceField" && !$0.isHidden } })
        i.dismissFindNavigator()
        // A session of an app's own, which has nothing after what is chosen, is at the last one.
        let own = Own(t), mine = UIFindInteraction(sessionDelegate: own)
        t.addInteraction(mine)
        t.selectedRange = NSRange(location: t.text.count, length: 0)
        mine.searchText = "the"
        mine.optionsMenuProvider = { UIMenu(title: "Mine", children: $0.reversed()) }
        mine.presentFindNavigator(showingReplace: false)
        XCTAssertEqual(mine.activeFindSession?.highlightedResultIndex, 5)
        mine.dismissFindNavigator()
        XCTAssertEqual(own.told, ["begins at 5", "ends true"])
        w.isHidden = true
    }
    private final class Heard: NSObject, UITextViewDelegate { var chosen: [NSRange] = []; func textViewDidChangeSelection(_ t: UITextView) { chosen.append(t.selectedRange) } }
    private let heard = Heard()
    /// What is found stands on white, and all else is darker; the one that it is at lies over that in yellow.
    func testAllElseIsDarker() throws {
        let (t, w) = text(), i = try XCTUnwrap(t.findInteraction)
        t.selectedRange = NSRange(location: 0, length: 0)
        i.searchText = "the"
        i.presentFindNavigator(showingReplace: false)
        let p = Pixels(UIGraphicsImageRenderer(bounds: t.bounds).image { _ in t.drawHierarchy(in: t.bounds, afterScreenUpdates: true) })
        func box(_ r: NSRange) throws -> CGRect { let a = try XCTUnwrap(t.position(from: t.beginningOfDocument, offset: r.location)), b = try XCTUnwrap(t.position(from: a, offset: r.length)); return t.firstRect(for: try XCTUnwrap(t.textRange(from: a, to: b))) }
        let now = try box(NSRange(location: 0, length: 3)), next = try box(NSRange(location: 31, length: 3))
        XCTAssertEqual(p.at(300, 250).prefix(3), [204, 204, 204])
        XCTAssertEqual(p.at(next.minX + 8, next.minY + 1).prefix(3), [255, 255, 255])
        let yellow = p.at(now.minX + 8, now.minY - 2)
        XCTAssertTrue(yellow[0] > 250 && yellow[1] > 210 && yellow[2] < 40, "\(yellow)")
        i.dismissFindNavigator()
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
