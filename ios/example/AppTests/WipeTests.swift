@_spi(Fingers) @_spi(Modules) import UIKit
import XCTest

/// Fields that lose their words as somebody begins to write, and the scopes of a search whose field is at the bottom. What is told, and where things are, is as Apple's has it.
@MainActor final class WipeTests: XCTestCase, UITextFieldDelegate, UITextViewDelegate, UISearchResultsUpdating {
    private var said: [String] = []
    func textFieldShouldClear(_ t: UITextField) -> Bool { said.append("should clear"); return true }
    func textFieldDidBeginEditing(_ t: UITextField) { said.append("began '\(t.text!)'") }
    func textViewDidBeginEditing(_ t: UITextView) { said.append("began \(t.selectedRange.length)") }
    func updateSearchResults(for c: UISearchController) { said.append("'\(c.searchBar.text ?? "")' \(c.isActive) \(c.searchBar.showsScopeBar)") }
    private func shown(_ c: UIViewController) -> UIWindow { let w = UIWindow.ofThePhone(); w.rootViewController = c; w.makeKeyAndVisible(); w.layoutIfNeeded(); return w }

    func testAFieldThatIsEmptyOnceOneWrites() {
        let c = UIViewController(), f = UITextField(frame: CGRect(x: 20, y: 100, width: 300, height: 40)), w = shown(c)
        (f.text, f.clearsOnBeginEditing, f.delegate) = ("Some words", true, self)
        c.view.addSubview(f)
        XCTAssertTrue(f.becomeFirstResponder())
        XCTAssertEqual(said, ["should clear", "began ''"])
        f.insertText("a")
        f.insertText("b")
        XCTAssertEqual(f.text, "ab")
        // This one only means something while somebody writes in it.
        f.resignFirstResponder()
        (f.clearsOnBeginEditing, f.clearsOnInsertion) = (false, true)
        f.becomeFirstResponder()
        f.insertText("c")
        XCTAssertEqual(f.text, "abc")
        w.isHidden = true
    }
    func testATextWhoseWordsAreReplaced() {
        let c = UIViewController(), t = UITextView(frame: CGRect(x: 20, y: 100, width: 300, height: 80))
        (t.text, t.delegate, t.clearsOnInsertion) = ("More words", self, true)
        XCTAssertFalse(t.isFirstResponder)
        c.loadViewIfNeeded()
        c.view.addSubview(t)
        let w = shown(c)
        XCTAssertTrue(t.isFirstResponder)
        XCTAssertEqual(said, ["began 10"])
        t.insertText("c")
        t.insertText("d")
        XCTAssertEqual(t.text, "cd")
        XCTAssertTrue(t.clearsOnInsertion)
        w.isHidden = true
    }
    func testScopesOfASearchAtTheBottom() async {
        let c = UIViewController(), s = UISearchController(searchResultsController: nil)
        (s.searchBar.scopeButtonTitles, s.searchResultsUpdater) = (["All", "Some"], self)
        c.title = "Home"
        c.navigationItem.searchController = s
        let n = UINavigationController(rootViewController: c), w = shown(n)
        XCTAssertEqual(c.view.safeAreaInsets, UIEdgeInsets(top: 116, left: 0, bottom: 86, right: 0))
        s.isActive = true
        await arrives()
        XCTAssertEqual(n.navigationBar.frame, CGRect(x: 0, y: 62, width: 402, height: 0))
        s.searchBar.searchTextField.insertText("a")
        await until { n.navigationBar.frame.height == 36 }
        w.layoutIfNeeded()
        XCTAssertEqual(c.view.safeAreaInsets.top, 98)
        let strip = Asked.tree().first { $0.kind == .segmentedControl }
        XCTAssertEqual(strip?.frame, CGRect(x: 16, y: 62, width: 370, height: 36))
        XCTAssertEqual(said, ["'' true false", "'a' true true"])
        s.isActive = false
        await until { n.navigationBar.frame.height == 54 }
        XCTAssertEqual(c.view.safeAreaInsets.top, 116)
        XCTAssertEqual(said.dropFirst(2), ["'' false true", "'' false true", "'' false true", "'' false true"])
        w.isHidden = true
    }
    /// The screen only says how it looks with something under it: until then its bar's own word for that holds.
    func testWhoDressesABarAtTheEdge() {
        func solid(_ c: UIColor) -> UINavigationBarAppearance { let a = UINavigationBarAppearance(); a.configureWithOpaqueBackground(); a.backgroundColor = c; return a }
        let c = UIViewController(), n = UINavigationController(rootViewController: c)
        c.view.backgroundColor = .white
        c.navigationItem.standardAppearance = solid(.red)
        func colour() -> [UInt8] { Pixels(UIGraphicsImageRenderer(bounds: w.bounds).image { _ in w.drawHierarchy(in: w.bounds, afterScreenUpdates: true) }).at(60, 80) }
        let w = shown(n)
        XCTAssertEqual(colour(), [255, 255, 255, 255])
        n.navigationBar.scrollEdgeAppearance = solid(.blue)
        w.layoutIfNeeded()
        XCTAssertEqual(colour(), [0, 0, 255, 255])
        // A toolbar is only its buttons: it has no ground.
        n.isToolbarHidden = false
        n.toolbar.backgroundColor = .red
        XCTAssertEqual(n.toolbar.backgroundColor, .red)
        w.layoutIfNeeded()
        let p = Pixels(UIGraphicsImageRenderer(bounds: w.bounds).image { _ in w.drawHierarchy(in: w.bounds, afterScreenUpdates: true) })
        XCTAssertEqual(p.at(200, 820), [255, 255, 255, 255])
        w.isHidden = true
    }
}
