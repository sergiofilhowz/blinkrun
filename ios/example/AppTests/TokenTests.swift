@_spi(Fingers) @_spi(Modules) import UIKit
import XCTest
@testable import App

/// What a search field holds besides letters, and what is suggested to who searches.
@MainActor final class TokenTests: XCTestCase {
    private final class Ears: NSObject, UISearchTextFieldDelegate, UISearchResultsUpdating {
        var log: [String] = []
        var field: UISearchTextField { controller.searchBar.searchTextField }
        unowned var controller: UISearchController!
        func textField(_ f: UITextField, shouldChangeCharactersIn r: NSRange, replacementString s: String) -> Bool { log.append("may \(r.location) \(r.length) '\(s)'"); return true }
        func searchTextField(_ f: UISearchTextField, didSelect s: any UISearchSuggestion) { log.append("picked \(s.localizedSuggestion ?? "")") }
        func searchTextField(_ f: UISearchTextField, itemProviderForCopying t: UISearchToken) -> NSItemProvider { NSItemProvider(object: "[\(t.representedObject ?? "")]" as NSString) }
        func updateSearchResults(for c: UISearchController) { log.append("update '\(c.searchBar.text ?? "")' \(field.tokens.count)") }
        func updateSearchResults(for c: UISearchController, selecting s: any UISearchSuggestion) { log.append("takes \(s.localizedSuggestion ?? "")") }
    }
    private final class List: UITableViewController {
        override func tableView(_ t: UITableView, numberOfRowsInSection s: Int) -> Int { 30 }
        override func tableView(_ t: UITableView, cellForRowAt i: IndexPath) -> UITableViewCell { let c = UITableViewCell(); c.textLabel?.text = "Row \(i.row)"; return c }
    }
    private func token(_ s: String, _ icon: String? = nil) -> UISearchToken { let t = UISearchToken(icon: icon.map { UIImage(systemName: $0)! }, text: s); t.representedObject = s; return t }
    private func name(_ t: UISearchToken) -> String { t.representedObject as! String }

    func testTokensComeBeforeAllLetters() throws {
        let f = UISearchTextField(frame: CGRect(x: 0, y: 0, width: 360, height: 36))
        f.text = "abc"
        f.tokens = [token("One"), token("Two", "leaf")]
        XCTAssertEqual(f.text, "abc")
        XCTAssertEqual(f.attributedText?.string, "abc")
        let begins = f.beginningOfDocument
        XCTAssertEqual([f.offset(from: begins, to: f.textualRange.start), f.offset(from: begins, to: f.textualRange.end), f.offset(from: begins, to: f.positionOfToken(at: 1))], [2, 5, 1])
        XCTAssertEqual(f.tokens(in: f.textRange(from: f.positionOfToken(at: 1), to: f.endOfDocument)!).map(name), ["Two"])
        // Each has its plate: 4 points at both sides of its words, and a little around it. The very first caret goes no further out than the field's room.
        let wide = ("One" as NSString).size(withAttributes: [.font: UIFont.systemFont(ofSize: 17)]).width, first = f.caretRect(for: begins).minX
        XCTAssertEqual(f.caretRect(for: f.positionOfToken(at: 1)).minX - first, wide + 9, accuracy: 0.5)
        f.removeToken(at: 0)
        XCTAssertEqual(f.tokens.map(name), ["Two"])
        f.replaceTextualPortion(of: f.textRange(from: f.textualRange.start, to: f.position(from: f.textualRange.start, offset: 2)!)!, with: token("ab"), at: 1)
        XCTAssertEqual(f.tokens.map(name) + [f.text!], ["Two", "ab", "c"])
    }
    func testTheLastOneIsChosenAndThenGoes() throws {
        let w = UIWindow.ofThePhone(), c = UISearchController(searchResultsController: nil), ears = Ears(), list = List()
        defer { w.isHidden = true }
        (ears.controller, c.searchResultsUpdater) = (c, ears)
        list.navigationItem.searchController = c
        w.rootViewController = UINavigationController(rootViewController: list)
        w.makeKeyAndVisible(); w.layoutIfNeeded()
        let f = c.searchBar.searchTextField
        f.delegate = ears
        f.tokens = [token("One"), token("Two")]
        f.becomeFirstResponder()
        ears.log = []
        f.insertText("a")
        XCTAssertEqual(ears.log, ["may 0 0 'a'", "update 'a' 2"])
        f.deleteBackward()
        ears.log = []
        f.deleteBackward()
        XCTAssertEqual(f.tokens.count, 2)
        XCTAssertEqual(f.selectedTextRange.map { [f.offset(from: f.beginningOfDocument, to: $0.start), f.offset(from: f.beginningOfDocument, to: $0.end)] }, [1, 2])
        f.copy(nil)
        XCTAssertEqual(UIPasteboard.general.string, "[Two]")
        f.deleteBackward()
        XCTAssertEqual(f.tokens.map(name), ["One"])
        XCTAssertEqual(ears.log, ["may 0 0 ''", "update '' 1"])
        f.allowsDeletingTokens = false
        f.deleteBackward(); f.deleteBackward()
        XCTAssertEqual(f.tokens.count, 1)
        c.isActive = false
        XCTAssertEqual(f.tokens.count, 0)
    }
    func testWhatIsSuggestedIsThereUntilOneIsTaken() throws {
        let w = UIWindow.ofThePhone(), c = UISearchController(searchResultsController: nil), ears = Ears(), list = List()
        defer { w.isHidden = true }
        (ears.controller, c.searchResultsUpdater) = (c, ears)
        list.navigationItem.searchController = c
        w.rootViewController = UINavigationController(rootViewController: list)
        w.makeKeyAndVisible(); w.layoutIfNeeded()
        c.searchBar.searchTextField.delegate = ears
        c.searchSuggestions = [UISearchSuggestionItem(localizedSuggestion: "apples"), UISearchSuggestionItem(localizedSuggestion: "pears", localizedDescription: "A fruit", iconImage: UIImage(systemName: "leaf"))]
        XCTAssertNil(c.view.superview)
        c.isActive = true
        w.layoutIfNeeded()
        func hints() -> UITableView? { c.view.subviews.lazy.compactMap { $0 as? UITableView }.first }
        let table = try XCTUnwrap(hints())
        table.layoutIfNeeded()
        XCTAssertFalse(c.view.isHidden)
        let row = try XCTUnwrap(table.cellForRow(at: IndexPath(row: 1, section: 0))), p = row.convert(CGPoint(x: 100, y: row.bounds.midY), to: w)
        ears.log = []
        let f = Finger(p, in: w); f.down(); f.up()
        XCTAssertEqual(ears.log, ["picked pears", "takes pears"])
        XCTAssertNil(hints())
        c.searchBar.text = "x"
        XCTAssertNotNil(hints())
        c.searchSuggestions = nil
        XCTAssertNil(hints())
        XCTAssertTrue(c.view.isHidden)
    }
}
