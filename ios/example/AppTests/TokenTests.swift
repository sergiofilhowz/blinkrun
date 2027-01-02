@_spi(Fingers) @_spi(Modules) import UIKit
import XCTest

/// The tokens of a search field and what is suggested, as an iPhone 17 has them.
@MainActor final class TokenTests: XCTestCase, UISearchResultsUpdating {
    private var window: UIWindow!, seek: UISearchController!, said: [String] = []
    private var field: UISearchTextField { seek.searchBar.searchTextField }
    func updateSearchResults(for c: UISearchController) { said.append("\(c.searchBar.text ?? "nil") \(c.searchBar.searchTextField.tokens.count)") }
    func updateSearchResults(for c: UISearchController, selecting s: any UISearchSuggestion) { said.append("takes \(s.localizedSuggestion ?? "")") }
    override func setUp() async throws {
        (window, seek, said) = (UIWindow.ofThePhone(), UISearchController(searchResultsController: nil), [])
        let c = UIViewController()
        (c.navigationItem.searchController, c.navigationItem.preferredSearchBarPlacement, c.navigationItem.hidesSearchBarWhenScrolling) = (seek, .stacked, false)
        seek.searchResultsUpdater = self
        window.rootViewController = UINavigationController(rootViewController: c)
        window.makeKeyAndVisible()
        window.layoutIfNeeded()
    }
    override func tearDown() async throws { window.isHidden = true }
    private func token(_ s: String) -> UISearchToken { let t = UISearchToken(icon: nil, text: s); t.representedObject = s; return t }
    private var rows: [(label: String, frame: CGRect)] { Asked.tree().filter { $0.kind == .cell }.map { ($0.label, $0.frame) } }

    func testWhereTheyStand() {
        field.tokens = [token("One"), token("Two words")]
        window.layoutIfNeeded()
        let some = Asked.tree().filter { $0.kind == .other && ["One", "Two words"].contains($0.label) }.map(\.frame)
        XCTAssertEqual(some[0].minX, 55.667, accuracy: 0.01); XCTAssertEqual(some[0].width, 43.333, accuracy: 0.34); XCTAssertEqual(some[1].width, 95.333, accuracy: 0.34)
        XCTAssertEqual(Asked.tree().first { $0.kind == .searchField }?.value, "One, Two words, \u{FFFC}\u{FFFC}")
        // They count for nothing in how wide it wants to be, but the button that clears it does.
        let bare = field.sizeThatFits(.zero).width; field.tokens = []; XCTAssertEqual(bare - field.sizeThatFits(.zero).width, 37, accuracy: 0.01)
    }
    func testALongOneIsCut() {
        field.tokens = [token("A token with quite a lot of words"), token("One")]
        window.layoutIfNeeded()
        XCTAssertEqual(Asked.tree().first { $0.label.hasPrefix("A token") }!.frame.width, 160, accuracy: 0.01)
    }
    func testLettersStandAfterThem() {
        field.tokens = [token("One"), token("Two words")]
        XCTAssertEqual(said.last, " 2")
        field.becomeFirstResponder()
        // A finger on one of them leaves the caret before all.
        field.selectedTextRange = field.textRange(from: field.beginningOfDocument, to: field.beginningOfDocument)
        field.insertText("a"); field.insertText("b")
        XCTAssertEqual(field.text, "ab"); XCTAssertEqual(field.tokens.map { $0.representedObject as? String }, ["One", "Two words"]); XCTAssertEqual(said.last, "ab 2")
        // One that is chosen goes when something is written.
        field.selectedTextRange = field.textRange(from: field.beginningOfDocument, to: field.positionOfToken(at: 1))
        field.insertText("c")
        XCTAssertEqual(field.tokens.count, 1); XCTAssertEqual(field.text, "cab")
        field.text = "words"; XCTAssertEqual(said.last, "words 1")
    }
    func testWhatIsSuggested() async {
        seek.searchSuggestions = [UISearchSuggestionItem(localizedSuggestion: "apples"), UISearchSuggestionItem(localizedSuggestion: "pears", localizedDescription: "A fruit", iconImage: UIImage(systemName: "star"))]
        UIView.performWithoutAnimation { seek.isActive = true }
        await arrives()
        window.layoutIfNeeded()
        XCTAssertEqual(rows.map(\.label), ["apples", "pears"])
        XCTAssertEqual(rows.map(\.frame), [CGRect(x: 0, y: 151, width: 402, height: 52), CGRect(x: 0, y: 203, width: 402, height: 52)])
        said = []
        let f = Finger(CGPoint(x: 100, y: 230), in: window); f.down(); f.up()
        await until { !self.said.isEmpty }
        XCTAssertEqual(said, ["takes pears"])
        window.layoutIfNeeded()
        XCTAssertTrue(rows.isEmpty, "they go until something else is written")
    }
}
