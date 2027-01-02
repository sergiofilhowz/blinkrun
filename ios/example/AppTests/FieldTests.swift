import UIKit
import XCTest

/// The room of a field's words: where it says that its caret and its letters are, how large it is, and how letters get smaller in it. The numbers are those
/// that Apple's fields have.
@MainActor final class FieldTests: XCTestCase {
    private func field(_ words: String, _ wide: CGFloat = 200, _ style: UITextField.BorderStyle = .roundedRect, _ how: (UITextField) -> Void = { _ in }) -> UITextField {
        let f = UITextField(frame: CGRect(x: 0, y: 0, width: wide, height: 40))
        (f.borderStyle, f.text, f.font) = (style, words, .systemFont(ofSize: 17))
        how(f)
        f.layoutIfNeeded()
        return f
    }
    private func assert(_ a: CGRect, _ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, line: UInt = #line) {
        for (p, q) in [(a.minX, x), (a.minY, y), (a.width, w), (a.height, h)] { XCTAssertEqual(p, q, accuracy: 0.01, "\(a)", line: line) }
    }
    private func all(_ f: UITextField) -> UITextRange { f.textRange(from: f.beginningOfDocument, to: f.endOfDocument)! }

    /// It tells of them in the space of the view that they lie in.
    func testWordsLieInAViewOfTheirOwn() {
        let f = field("Some words")
        XCTAssertFalse(f.textInputView === f)
        XCTAssertTrue(f.textInputView.superview === f)
        assert(f.textInputView.frame, 7, 2, 186, 36)
        assert(f.caretRect(for: f.beginningOfDocument), 0, 7, 2, 22)
        assert(f.caretRect(for: f.endOfDocument), 93.333, 7, 2, 22)
        assert(f.firstRect(for: all(f)), 0, 7, 94.333, 22)
        XCTAssertEqual([CGPoint(x: 30, y: 20), CGPoint(x: 60, y: 20), CGPoint(x: -20, y: 20)].map { f.offset(from: f.beginningOfDocument, to: f.closestPosition(to: $0)!) }, [3, 6, 0])
        func letter(_ x: CGFloat, _ y: CGFloat) -> Int? { f.characterRange(at: CGPoint(x: x, y: y)).map { f.offset(from: f.beginningOfDocument, to: $0.start) } }
        XCTAssertEqual([letter(30, 20), letter(60, 20), letter(60, 300), letter(-20, 20)], [2, 5, 9, nil])
        assert(field("Some words", 200, .line).textInputView.frame, 2, 2, 196, 36)
        assert(field("Some words", 200, .bezel).textInputView.frame, 7, 4, 186, 35)
        assert(field("Some words", 200, .none).textInputView.frame, 0, 0, 200, 40)
        // With a view before them.
        assert(field("Some words") { $0.leftView = UIView(frame: CGRect(x: 0, y: 0, width: 30, height: 20)); $0.leftViewMode = .always }.textInputView.frame, 37, 2, 156, 36)
    }
    /// Words without room end in dots where nobody writes, and so does where their caret can be.
    func testTheEndOfShortenedWords() {
        let f = field("The quick brown fox jumps over the lazy dog")
        assert(f.caretRect(for: f.endOfDocument), 183.333, 7, 2, 22)
        assert(f.firstRect(for: all(f)), 0, 7, 184.333, 22)
        f.textAlignment = .right
        XCTAssertEqual(f.caretRect(for: f.endOfDocument).minX, 185, accuracy: 0.01)
    }
    /// Nothing in it: the prompt has its line in the middle, and what is chosen is as high as letters would be.
    func testAnEmptyField() {
        let f = field("") { $0.placeholder = "Nothing in it" }
        assert(f.placeholderRect(forBounds: f.bounds), 7, 10, 186, 20.333)
        assert(f.firstRect(for: all(f)), 0, 8, 0, 20.333)
        XCTAssertEqual(field("").placeholderRect(forBounds: CGRect(x: 0, y: 0, width: 200, height: 40)).height, 0)
        // There is room for the prompt also when there are words.
        XCTAssertEqual(f.intrinsicContentSize, CGSize(width: 120, height: 34))
        f.text = "x"
        XCTAssertEqual(f.intrinsicContentSize, CGSize(width: 120, height: 34))
    }
    /// What clears it is as large as its picture, on whole points, and the words keep clear of it.
    func testTheButtonThatClears() {
        let f = field("Words", 170) { $0.clearButtonMode = .always }
        assert(f.clearButtonRect(forBounds: f.bounds), 145, 10, 19.667, 19.667)
        assert(f.textRect(forBounds: f.bounds), 7, 2, 128.333, 36)
        XCTAssertEqual(f.intrinsicContentSize.width, 105.667, accuracy: 0.01)
        let large = field("Words", 170) { $0.clearButtonMode = .always; $0.font = .systemFont(ofSize: 30); $0.frame.size.height = 44 }
        assert(large.clearButtonRect(forBounds: large.bounds), 130, 4, 35.333, 35.333)
        // Before there is one, and where there is none.
        assert(field("", 170) { $0.clearButtonMode = .always }.clearButtonRect(forBounds: f.bounds), 146, 11, 19, 19)
    }
    /// An app's own room for the words makes the field as much larger.
    func testAnAppsOwnRoom() {
        final class Wide: UITextField { override func textRect(forBounds b: CGRect) -> CGRect { super.textRect(forBounds: b).inset(by: UIEdgeInsets(top: 3, left: 20, bottom: 3, right: 10)) } }
        let usual = UITextField(), own = Wide()
        for f in [usual, own] { (f.text, f.font) = ("Words", .systemFont(ofSize: 17)) }
        XCTAssertEqual(own.intrinsicContentSize.width, usual.intrinsicContentSize.width + 30, accuracy: 0.01)
        XCTAssertEqual(own.intrinsicContentSize.height, usual.intrinsicContentSize.height + 6, accuracy: 0.01)
    }
    /// Letters get smaller by whole points until something is left beside them, and the field tells of the smaller font.
    func testLettersGetSmaller() {
        func size(_ wide: CGFloat, _ least: CGFloat) -> CGFloat { field("Smaller where there is no room for it", wide) { $0.adjustsFontSizeToFitWidth = true; $0.minimumFontSize = least }.font!.pointSize }
        XCTAssertEqual([320, 300, 260, 200, 180, 100].map { size($0, 0) }, [17, 16, 13, 9, 8, 3])
        XCTAssertEqual([200, 180, 60].map { size($0, 9) }, [9, 9, 9])
        XCTAssertEqual([300, 240].map { size($0, 14) }, [16, 14])
        // A least size that is larger than its own changes nothing.
        XCTAssertEqual(size(100, 20), 17)
        let f = field("Smaller where there is no room for it", 200) { $0.adjustsFontSizeToFitWidth = true }
        XCTAssertEqual(f.intrinsicContentSize.width, 303, accuracy: 0.01)
        f.text = "Short"
        XCTAssertEqual(f.font!.pointSize, 17)
    }
    /// Letters in several sizes begin where the first ones would alone: the larger ones push the line down.
    func testLettersInSeveralSizes() {
        let words = NSMutableAttributedString(string: "Aqua ", attributes: [.font: UIFont.systemFont(ofSize: 17)])
        words.append(NSAttributedString(string: "jump", attributes: [.font: UIFont.systemFont(ofSize: 30)]))
        let f = field("", 300) { $0.frame.size.height = 44; $0.attributedText = words }
        XCTAssertEqual(f.caretRect(for: f.beginningOfDocument).minY, 9, accuracy: 0.01)
        XCTAssertEqual(f.caretRect(for: f.beginningOfDocument).height, 37.667, accuracy: 0.01)
        XCTAssertEqual(f.intrinsicContentSize.height, 45.667, accuracy: 0.01)
    }
    /// A letter that a text view has at a place is the one before the caret that is closest to it.
    func testTheLetterAtAPlaceOfATextView() {
        let v = UITextView(frame: CGRect(x: 0, y: 0, width: 200, height: 60))
        (v.text, v.font) = ("Some words", .systemFont(ofSize: 17))
        XCTAssertEqual([CGPoint(x: 30, y: 20), CGPoint(x: 60, y: 20), CGPoint(x: 60, y: 300), CGPoint(x: -20, y: 20)].map { v.characterRange(at: $0).map { v.offset(from: v.beginningOfDocument, to: $0.start) } }, [1, 5, 9, nil])
    }
}
