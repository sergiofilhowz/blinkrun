import Combine
import CoreText
import SwiftUI
@_spi(Fingers) import UIKit
import XCTest

/// Where the lines, the letters and the caret of a text are.
@MainActor final class TextTests: XCTestCase {
    /// A book in a row is asked how narrow it can be, which makes a line of each word: once it stands in its place none of them is held on to.
    func testABookBesideSomethingIsLight() async throws {
        func memory() -> Double {
            var info = task_vm_info_data_t(), count = mach_msg_type_number_t(MemoryLayout<task_vm_info_data_t>.size / MemoryLayout<integer_t>.size)
            _ = withUnsafeMutablePointer(to: &info) { p in p.withMemoryRebound(to: integer_t.self, capacity: Int(count)) { task_info(mach_task_self_, task_flavor_t(TASK_VM_INFO), $0, &count) } }
            return Double(info.phys_footprint) / 1e6
        }
        let window = UIWindow(windowScene: UIApplication.shared.connectedScenes.first as! UIWindowScene), words = String(repeating: "word and ", count: 40_000)
        defer { window.isHidden = true }
        func takes(_ s: String) async throws -> Double {
            let was = memory()
            window.rootViewController = UIHostingController(rootView: ScrollView { HStack { Color.red.frame(width: 20, height: 20); Text(s).multilineTextAlignment(.center) } })
            window.makeKeyAndVisible()
            window.layoutIfNeeded()
            try await Task.sleep(for: .milliseconds(50))
            return memory() - was
        }
        _ = try await takes("word and")
        let more = try await takes(words)
        XCTAssertLessThan(more, 25)
    }

    private func stack(_ s: String, width: CGFloat, font: UIFont = .systemFont(ofSize: 17)) -> (NSTextStorage, NSLayoutManager, NSTextContainer) {
        let storage = NSTextStorage(attributedString: NSAttributedString(string: s, attributes: [.font: font])), layout = NSLayoutManager(), box = NSTextContainer(size: CGSize(width: width, height: .greatestFiniteMagnitude))
        layout.addTextContainer(box)
        storage.addLayoutManager(layout)
        return (storage, layout, box)
    }
    /// Apple's, at each size of text: how high a field with words is and one without, in a border and bare. SwiftUI's with words is a third of a point higher at some.
    func testHowHighFieldsAre() {
        let all: [(UIContentSizeCategory, DynamicTypeSize, CGFloat, CGFloat, CGFloat, CGFloat, CGFloat)] = [
            (.extraSmall, .xSmall, 18.667, 22, 34, 34, 4), (.small, .small, 19.667, 22, 34, 34, 4), (.medium, .medium, 21, 22, 34, 34, 5), (.large, .large, 22, 22, 34, 34, 5),
            (.extraLarge, .xLarge, 24.667, 23, 34, 34, 5), (.extraExtraLarge, .xxLarge, 27, 26, 35, 34, 5), (.extraExtraExtraLarge, .xxxLarge, 29.333, 28, 37.333, 36, 6),
            (.accessibilityMedium, .accessibility1, 35.333, 34, 43.333, 42, 7), (.accessibilityLarge, .accessibility2, 41.333, 40, 49.333, 48, 8), (.accessibilityExtraLarge, .accessibility3, 49.667, 48, 57.667, 56, 9),
            (.accessibilityExtraExtraLarge, .accessibility4, 58, 57, 66, 65, 10), (.accessibilityExtraExtraExtraLarge, .accessibility5, 65, 64, 73, 72, 12)]
        for (c, d, words, none, round, hollow, wide) in all {
            func high(_ style: UITextField.BorderStyle, _ s: String) -> CGSize { let f = UITextField(); (f.borderStyle, f.font, f.text) = (style, .preferredFont(forTextStyle: .body, compatibleWith: UITraitCollection(preferredContentSizeCategory: c)), s); return f.intrinsicContentSize }
            for (has, wanted) in [(high(.none, "Words").height, words), (high(.none, "").height, none), (high(.roundedRect, "Words").height, round), (high(.roundedRect, "").height, hollow), (high(.none, "").width, wide), (high(.roundedRect, "").width, wide + 28)] { XCTAssertEqual(has, wanted, accuracy: 0.01, "\(d)") }
            func size(_ v: some View) -> CGSize { UIHostingController(rootView: v.fixedSize().dynamicTypeSize(d)).sizeThatFits(in: CGSize(width: 1000, height: 1000)) }
            XCTAssertEqual(size(TextField("", text: .constant("Words"))).height, words, accuracy: 0.34, "\(d)")
            XCTAssertEqual(size(TextField("", text: .constant("Words")).textFieldStyle(.roundedBorder)).height, round, accuracy: 0.34, "\(d)")
            XCTAssertEqual(size(TextField("", text: .constant(""))), CGSize(width: wide, height: none), "\(d)")
            XCTAssertEqual(size(SecureField("", text: .constant("")).textFieldStyle(.roundedBorder)), CGSize(width: wide + 28, height: hollow), "\(d)")
        }
    }
    /// SwiftUI's own, to the pixel: with words, with a prompt alone, secret and along many lines, bare and in a border.
    func testHowHighLargeFieldsAre() {
        for (d, words, round, prompt, secret, hidden, along) in [(.xxxLarge, 29.333, 37.667, 28, 28, 35.667, 29), (.accessibility1, 35.667, 43.667, 34, 33.667, 41.667, 34), (.accessibility5, 65, 73, 64, 63.667, 71.333, 64)] as [(DynamicTypeSize, CGFloat, CGFloat, CGFloat, CGFloat, CGFloat, CGFloat)] {
            func high(_ v: some View) -> CGFloat { UIHostingController(rootView: v.dynamicTypeSize(d)).sizeThatFits(in: CGSize(width: 300, height: 2000)).height }
            let all: [(CGFloat, CGFloat)] = [
                (high(TextField("Prompt", text: .constant("Words"))), words), (high(TextField("Prompt", text: .constant("Words")).textFieldStyle(.roundedBorder)), round),
                (high(TextField("Prompt", text: .constant(""))), prompt), (high(TextField("Prompt", text: .constant("")).textFieldStyle(.roundedBorder)), prompt + 8),
                (high(SecureField("", text: .constant("Words"))), secret), (high(SecureField("", text: .constant("Words")).textFieldStyle(.roundedBorder)), hidden),
                (high(TextField("Prompt", text: .constant("Words"), axis: .vertical)), along)]
            for (i, (has, wanted)) in all.enumerated() { XCTAssertEqual(has, wanted, accuracy: 0.01, "\(d) \(i)") }
        }
    }
    func testLinesOfALayout() {
        let (storage, layout, box) = stack("One\nTwo words\n", width: 200), h = UIFont.systemFont(ofSize: 17).lineHeight
        XCTAssertEqual(layout.numberOfGlyphs, 14)
        XCTAssertEqual(layout.usedRect(for: box).height, 3 * h, accuracy: 0.5)
        var all: [NSRange] = []
        layout.enumerateLineFragments(forGlyphRange: layout.glyphRange(for: box)) { _, _, _, r, _ in all.append(r) }
        XCTAssertEqual(all, [NSRange(location: 0, length: 4), NSRange(location: 4, length: 10)])
        XCTAssertEqual(layout.extraLineFragmentRect.minY, 2 * h, accuracy: 0.5)
        XCTAssertEqual(layout.location(forGlyphAt: 4).x, 5)
        let word = layout.boundingRect(forGlyphRange: NSRange(location: 8, length: 5), in: box)
        XCTAssertEqual(word.minY, h, accuracy: 0.5)
        XCTAssertEqual(layout.glyphIndex(for: CGPoint(x: word.minX + 1, y: word.midY), in: box), 8)
        storage.replaceCharacters(in: NSRange(location: 0, length: 4), with: "")
        XCTAssertEqual(layout.usedRect(for: box).height, 2 * h, accuracy: 0.5)
    }
    /// It scrolls no farther than it takes, when somebody writes and when there is less room.
    func testTheCaretStaysInSight() {
        let w = UIWindow(frame: CGRect(x: 0, y: 0, width: 393, height: 852)), c = UIViewController()
        (w.rootViewController, w.isHidden) = (c, false)
        w.makeKeyAndVisible()
        func view(_ lines: Int, _ r: CGRect) -> UITextView {
            let v = UITextView(frame: r)
            (v.font, v.text) = (.systemFont(ofSize: 17), (1...lines).map { "Line \($0)" }.joined(separator: "\n"))
            return v
        }
        func low(_ v: UITextView, in s: UIScrollView) -> CGFloat { v.convert(v.caretRect(for: v.selectedTextRange!.end), to: s).maxY - s.contentOffset.y }
        let v = view(20, CGRect(x: 0, y: 100, width: 300, height: 200))
        c.view.addSubview(v)
        w.layoutIfNeeded()
        v.becomeFirstResponder()
        v.selectedRange = NSRange(location: 20, length: 0)
        XCTAssertEqual(v.contentOffset.y, 0)
        for _ in 0..<4 { v.insertText("\n"); w.layoutIfNeeded() }
        XCTAssertEqual(v.contentOffset.y, 0)
        for _ in 0..<5 { v.insertText("\n"); w.layoutIfNeeded() }
        XCTAssertEqual(low(v, in: v), 200, accuracy: 0.4)
        v.frame.size.height = 120
        w.layoutIfNeeded()
        XCTAssertEqual(low(v, in: v), 120, accuracy: 0.4)
        v.contentOffset = .zero
        v.insertText("x")
        XCTAssertEqual(low(v, in: v), 120, accuracy: 0.4)
        v.resignFirstResponder()
        v.removeFromSuperview()
        // One that doesn't scroll goes with what it is in.
        let s = UIScrollView(frame: CGRect(x: 0, y: 100, width: 300, height: 200)), still = view(3, CGRect(x: 0, y: 150, width: 300, height: 400))
        (s.contentSize, still.isScrollEnabled) = (CGSize(width: 300, height: 900), false)
        s.addSubview(still)
        c.view.addSubview(s)
        w.layoutIfNeeded()
        still.becomeFirstResponder()
        for _ in 0..<5 { still.insertText("\n") }
        // An empty last line has the room under the text in sight, too; other lines four points.
        XCTAssertEqual(low(still, in: s), 188.67, accuracy: 0.4)
        s.contentOffset.y = 0
        still.insertText("x")
        XCTAssertEqual(low(still, in: s), 196.67, accuracy: 0.4)
        still.resignFirstResponder()
    }
    /// An editor is as high as its words where nobody says how high, and a view of UIKit that grows gets the room that it wants.
    func testWhatIsWrittenInGrowsInATree() {
        struct Own: UIViewRepresentable {
            let view: UITextView
            func makeUIView(context: Context) -> UITextView { view.isScrollEnabled = false; view.font = .systemFont(ofSize: 17); view.text = "one"; return view }
            func updateUIView(_ v: UITextView, context: Context) {}
        }
        XCTAssertEqual(UIHostingController(rootView: TextEditor(text: .constant("a\nb\nc")).fixedSize(horizontal: false, vertical: true)).sizeThatFits(in: CGSize(width: 300, height: 800)).height, 82)
        let w = UIWindow(frame: CGRect(x: 0, y: 0, width: 393, height: 852)), v = UITextView()
        w.rootViewController = UIHostingController(rootView: VStack { Own(view: v).frame(height: 50); Spacer() })
        w.makeKeyAndVisible()
        w.layoutIfNeeded()
        XCTAssertEqual(v.bounds.height, 50)
        v.becomeFirstResponder()
        for _ in 0..<5 { v.insertText("\n") }
        w.layoutIfNeeded()
        XCTAssertEqual(v.bounds.height, v.intrinsicContentSize.height, accuracy: 0.4)
        XCTAssertGreaterThan(v.bounds.height, 130)
        v.resignFirstResponder()
    }
    /// Somebody who looks elsewhere in the text is left there until the next letter.
    func testALookElsewhereStays() {
        struct Area: UIViewRepresentable {
            let view: UITextView
            func makeUIView(context: Context) -> UITextView { view.text = (1...60).map { "Line \($0)" }.joined(separator: "\n"); view.font = .systemFont(ofSize: 17); return view }
            func updateUIView(_ v: UITextView, context: Context) {}
        }
        let w = UIWindow(frame: CGRect(x: 0, y: 0, width: 402, height: 874)), v = UITextView()
        w.rootViewController = UIHostingController(rootView: Area(view: v))
        w.makeKeyAndVisible()
        w.layoutIfNeeded()
        v.becomeFirstResponder()
        v.insertText("\n")
        func wait(_ s: Double) { RunLoop.main.run(until: Date(timeIntervalSinceNow: s)) }
        wait(0.5)
        let low = v.contentOffset.y, f = Finger(CGPoint(x: 201, y: 250), in: w)
        f.down()
        for i in 1...20 { f.move(to: CGPoint(x: 201, y: 250 + 10 * i)); wait(0.01) }
        f.up()
        wait(0.5)
        XCTAssertLessThan(v.contentOffset.y, low - 150)
        v.insertText("a")
        XCTAssertEqual(v.contentOffset.y, low, accuracy: 0.5)
        v.resignFirstResponder()
    }
    /// A row that somebody writes in isn't lent to another one when it is scrolled away.
    func testARowWithTheFocusStays() {
        final class Rows: NSObject, UITableViewDataSource {
            func tableView(_ t: UITableView, numberOfRowsInSection s: Int) -> Int { 50 }
            func tableView(_ t: UITableView, cellForRowAt i: IndexPath) -> UITableViewCell {
                let c = t.dequeueReusableCell(withIdentifier: "row", for: i)
                if c.contentView.subviews.isEmpty { c.contentView.addSubview(UITextField(frame: CGRect(x: 20, y: 5, width: 200, height: 30))) }
                (c.contentView.subviews[0] as! UITextField).text = "\(i.row)"
                return c
            }
        }
        let w = UIWindow(frame: CGRect(x: 0, y: 0, width: 393, height: 852)), c = UIViewController(), t = UITableView(frame: CGRect(x: 0, y: 0, width: 393, height: 400)), rows = Rows()
        (w.rootViewController, w.isHidden) = (c, false)
        w.makeKeyAndVisible()
        t.register(UITableViewCell.self, forCellReuseIdentifier: "row")
        t.dataSource = rows
        c.view.addSubview(t)
        w.layoutIfNeeded()
        let field = t.cellForRow(at: IndexPath(row: 2, section: 0))!.contentView.subviews[0] as! UITextField
        field.becomeFirstResponder()
        for y in stride(from: 100.0, through: 1000, by: 100) { t.contentOffset.y = y; w.layoutIfNeeded() }
        XCTAssertTrue(field.isFirstResponder)
        field.insertText("x")
        XCTAssertEqual(field.text, "2x")
        XCTAssertFalse(t.indexPathsForVisibleRows!.contains(IndexPath(row: 2, section: 0)))
        field.resignFirstResponder()
        t.contentOffset.y = 1100
        w.layoutIfNeeded()
        XCTAssertNil(field.window)
    }
    func testATextViewKnowsItsCaretAndItsHeight() {
        let v = UITextView(frame: CGRect(x: 0, y: 0, width: 200, height: 100)), h = UIFont.systemFont(ofSize: 17).lineHeight
        v.font = .systemFont(ofSize: 17)
        v.text = (0..<20).map { "Line \($0)" }.joined(separator: "\n")
        v.layoutIfNeeded()
        XCTAssertEqual(v.contentSize.height, 20 * h + 16, accuracy: 1)
        XCTAssertEqual(v.sizeThatFits(CGSize(width: 200, height: 0)).height, 20 * h + 16, accuracy: 1)
        let start = v.caretRect(for: v.beginningOfDocument)
        XCTAssertEqual(start, CGRect(x: 4, y: 7, width: 2, height: 22))
        let two = v.position(from: v.beginningOfDocument, offset: 7)!
        XCTAssertEqual(v.caretRect(for: two).minY, 8 + h, accuracy: 1)
        XCTAssertEqual(v.offset(from: v.beginningOfDocument, to: v.closestPosition(to: CGPoint(x: 0, y: 8 + 1.5 * h))!), 7)
        v.scrollRangeToVisible(NSRange(location: v.text.utf16.count, length: 0))
        XCTAssertEqual(v.contentOffset.y + v.bounds.height, v.contentSize.height, accuracy: 9)
    }
    /// Words that are read from the right stand there where somebody writes, and so does the caret. As measured on Apple's.
    func testWordsThatAreReadFromTheRight() {
        let word = "\u{5E9}\u{5DC}\u{5D5}\u{5DD}"
        func view(_ s: String) -> UITextView {
            let v = UITextView(frame: CGRect(x: 0, y: 0, width: 200, height: 100))
            (v.font, v.text) = (.systemFont(ofSize: 17), s)
            v.layoutIfNeeded()
            return v
        }
        func place(_ v: UITextInput, _ i: Int) -> UITextPosition { v.position(from: v.beginningOfDocument, offset: i)! }
        func carets(_ v: UITextInput, _ n: Int) -> [CGFloat] { (0...n).map { v.caretRect(for: place(v, $0)).minX } }
        func same(_ a: [CGFloat], _ b: [CGFloat], _ line: UInt = #line) { XCTAssertEqual(a.count, b.count, line: line); for (x, y) in zip(a, b) { XCTAssertEqual(x, y, accuracy: 0.4, line: line) } }
        let one = view(word), both = view("One \(word) two")
        same(carets(one, 4), [194, 181, 172.3, 168.3, 157.3])
        same(carets(both, 12), [4, 16.7, 26.3, 35.3, 39.7, 63.7, 55, 51, 76.7, 81, 86.7, 99.3, 108.7])
        XCTAssertEqual(both.caretRect(for: both.beginningOfDocument), CGRect(x: 4, y: 7, width: 2, height: 22))
        let parts = both.selectionRects(for: both.textRange(from: place(both, 2), to: place(both, 6))!).map(\.rect)
        same(parts.map(\.minX), [27.3, 56])
        same(parts.map(\.width), [13.3, 21.7])
        XCTAssertEqual([5, 20, 40, 60, 80, 120].map { both.offset(from: both.beginningOfDocument, to: both.closestPosition(to: CGPoint(x: $0, y: 16))!) }, [0, 1, 4, 6, 9, 12])
        XCTAssertEqual([5, 120, 180, 196].map { one.offset(from: one.beginningOfDocument, to: one.closestPosition(to: CGPoint(x: $0, y: 16))!) }, [4, 4, 1, 0])
        let f = UITextField(frame: CGRect(x: 0, y: 0, width: 200, height: 30))
        (f.font, f.text) = (.systemFont(ofSize: 17), word)
        f.layoutIfNeeded()
        same(carets(f, 4), [199, 186, 177.3, 173.3, 162.3])
        // What is only shown stands at the left all the same.
        let (_, layout, box) = stack(word, width: 200)
        XCTAssertEqual(layout.usedRect(for: box).minX, 0)
    }
    /// Words that are longer than their field are pushed along, so that the caret is seen; where nobody writes they end in dots.
    func testALongFieldFollowsItsCaret() {
        let w = UIWindow(frame: CGRect(x: 0, y: 0, width: 402, height: 874)), c = UIViewController(), f = UITextField(frame: CGRect(x: 40, y: 100, width: 200, height: 40))
        w.rootViewController = c
        w.makeKeyAndVisible()
        defer { w.isHidden = true }
        (f.borderStyle, f.text) = (.roundedRect, "The quick brown fox jumps over the lazy dog and runs away")
        c.view.addSubview(f)
        w.layoutIfNeeded()
        let n = f.text!.utf16.count, room = f.editingRect(forBounds: f.bounds)
        func caret(_ p: UITextPosition) -> CGRect { f.textInputView.convert(f.caretRect(for: p), to: f) }
        func to(_ i: Int) -> CGRect { let p = f.position(from: f.beginningOfDocument, offset: i)!; f.selectedTextRange = f.textRange(from: p, to: p); return caret(p) }
        f.becomeFirstResponder()
        XCTAssertEqual(to(n).maxX, room.maxX, accuracy: 2)
        XCTAssertEqual(f.offset(from: f.beginningOfDocument, to: f.closestPosition(to: f.convert(CGPoint(x: 192, y: 20), to: f.textInputView))!), n)
        // It goes on only when the caret would be out of sight.
        let before = to(n - 4).minX, one = to(n - 5).minX
        XCTAssertLessThan(one, before)
        XCTAssertEqual(to(n).maxX, room.maxX, accuracy: 2)
        XCTAssertEqual(to(0).minX, room.minX, accuracy: 1)
        XCTAssertEqual(to(2).minX, room.minX + NSAttributedString(string: "Th", attributes: [.font: f.font!]).size().width, accuracy: 1.5)
        _ = to(n)
        f.insertText(" again")
        XCTAssertEqual(caret(f.endOfDocument).maxX, room.maxX, accuracy: 2)
        f.text = "Short"
        XCTAssertEqual(caret(f.beginningOfDocument).minX, room.minX, accuracy: 1)
        f.resignFirstResponder()
    }
    /// A finger that lands on words longer than their field begins to write where it is: they don't go to their end first.
    func testAFingerOnALongField() {
        final class Told: NSObject, UITextFieldDelegate {
            var all: [String] = []
            func textFieldDidBeginEditing(_ f: UITextField) { all.append("begins") }
            func textFieldDidChangeSelection(_ f: UITextField) { all.append("\(f.offset(from: f.beginningOfDocument, to: f.selectedTextRange!.start))") }
        }
        let w = UIWindow(frame: CGRect(x: 0, y: 0, width: 402, height: 874)), c = UIViewController(), f = UITextField(frame: CGRect(x: 40, y: 100, width: 200, height: 40)), told = Told()
        w.rootViewController = c
        w.makeKeyAndVisible()
        defer { w.isHidden = true }
        (f.borderStyle, f.text, f.delegate) = (.roundedRect, "The quick brown fox jumps over the lazy dog and runs away", told)
        c.view.addSubview(f)
        w.layoutIfNeeded()
        let one = Finger(CGPoint(x: 150, y: 120), in: w)
        one.down(); one.up()
        w.layoutIfNeeded()
        XCTAssertEqual(told.all, ["57", "begins", "15"])
        XCTAssertEqual(f.textInputView.frame.minX, f.editingRect(forBounds: f.bounds).minX)
        f.resignFirstResponder()
        let p = NSMutableParagraphStyle()
        p.alignment = .center
        f.attributedText = NSAttributedString(string: "Some words", attributes: [.paragraphStyle: p, .font: UIFont.systemFont(ofSize: 17)])
        XCTAssertEqual(f.textAlignment, .center)
        XCTAssertGreaterThan(f.caretRect(for: f.beginningOfDocument).minX, 40)
        f.textAlignment = .left
        XCTAssertLessThan(f.caretRect(for: f.beginningOfDocument).minX, 10)
    }
    func testWordsOfAFieldKeepTheirLooks() {
        let f = UITextField(frame: CGRect(x: 0, y: 0, width: 200, height: 40)), t = NSMutableAttributedString(string: "Red words", attributes: [.font: UIFont.systemFont(ofSize: 17)])
        t.addAttribute(.foregroundColor, value: UIColor.red, range: NSRange(location: 0, length: 3))
        f.attributedText = t
        func look(_ k: NSAttributedString.Key, _ i: Int) -> Any? { f.attributedText!.attribute(k, at: i, effectiveRange: nil) }
        XCTAssertEqual(look(.foregroundColor, 1) as? UIColor, .red)
        XCTAssertNotEqual(look(.foregroundColor, 5) as? UIColor, .red)
        // What is written looks as what it comes after.
        f.selectedTextRange = f.textRange(from: f.beginningOfDocument, to: f.position(from: f.beginningOfDocument, offset: 1)!)
        f.insertText("Inf")
        XCTAssertEqual(f.text, "Infed words")
        XCTAssertEqual(look(.foregroundColor, 2) as? UIColor, .red)
        f.textColor = .blue
        XCTAssertEqual(look(.foregroundColor, 2) as? UIColor, .blue)
        f.defaultTextAttributes = [.font: UIFont.boldSystemFont(ofSize: 20), .kern: 3]
        XCTAssertEqual(f.font, .boldSystemFont(ofSize: 20))
        let wide = f.intrinsicContentSize.width
        f.text = "Plain words"
        XCTAssertEqual(look(.kern, 2) as? Int, 3)
        f.defaultTextAttributes = [.font: UIFont.boldSystemFont(ofSize: 20)]
        XCTAssertLessThan(f.intrinsicContentSize.width, wide)
    }
    /// A picture stands in for a field's border, unless that is the round one.
    func testAPictureUnderAField() {
        func full(_ c: UIColor) -> UIImage { UIGraphicsImageRenderer(size: CGSize(width: 4, height: 4)).image { c.setFill(); $0.fill(CGRect(x: 0, y: 0, width: 4, height: 4)) } }
        let f = UITextField(frame: CGRect(x: 0, y: 0, width: 100, height: 40))
        func seen() -> [UInt8] { Pixels(UIGraphicsImageRenderer(bounds: f.bounds).image { f.layer.render(in: $0.cgContext) }).at(50, 20) }
        f.disabledBackground = full(.blue)
        f.isEnabled = false
        XCTAssertEqual(seen()[3], 0)
        f.background = full(.red)
        XCTAssertEqual(seen(), [0, 0, 255, 255])
        f.isEnabled = true
        XCTAssertEqual(seen(), [255, 0, 0, 255])
        f.borderStyle = .roundedRect
        XCTAssertNotEqual(seen(), [255, 0, 0, 255])
    }
    func testALabelIsAsBigAsItsWords() {
        let l = UILabel(), h = UIFont.systemFont(ofSize: 17).lineHeight
        l.text = "Several words that take more than one line"
        XCTAssertEqual(l.intrinsicContentSize.height, h, accuracy: 0.5)
        l.numberOfLines = 0
        let two = l.sizeThatFits(CGSize(width: 200, height: 0))
        XCTAssertLessThanOrEqual(two.width, 200)
        XCTAssertEqual(two.height, 2 * h, accuracy: 1)
    }

    /// A letter that is wider than its room doesn't make a text wider than that, wherever its lines stand.
    func testATextInNoRoomIsNotWider() {
        func wide(_ a: TextAlignment, _ w: CGFloat) -> CGFloat { UIHostingController(rootView: Text("Two").multilineTextAlignment(a)).sizeThatFits(in: CGSize(width: w, height: 200)).width }
        for a in [TextAlignment.leading, .center, .trailing] { XCTAssertEqual(wide(a, 0), 0); XCTAssertEqual(wide(a, 5), 5); XCTAssertEqual(wide(a, 13), 12.667, accuracy: 0.01) }
        XCTAssertEqual(UIHostingController(rootView: Button("Two") {}.buttonStyle(.bordered)).sizeThatFits(in: CGSize(width: 0, height: 200)).width, 24, accuracy: 0.01)
    }
    /// Dots in the middle leave the end what the beginning didn't take. Measured: "…fox ju…next day comes around."
    func testDotsInTheMiddle() {
        let t = Text("The quick brown fox jumps over the lazy dog, and then it goes home to sleep until the next day comes around.").lineLimit(1).truncationMode(.middle)
        XCTAssertEqual(UIHostingController(rootView: t).sizeThatFits(in: CGSize(width: 370, height: 200)).width, 366, accuracy: 1.5)
    }
    func testLettersStandApartAsATextAsks() {
        func wide(_ looks: [NSAttributedString.Key: Any]) -> CGFloat { NSAttributedString(string: "apart", attributes: looks.merging([.font: UIFont.systemFont(ofSize: 17)]) { $1 }).size().width }
        XCTAssertEqual(wide([.kern: 2]) - wide([:]), 10, accuracy: 0.01)
        XCTAssertEqual(wide([.tracking: 3]) - wide([:]), 15, accuracy: 0.01)
        XCTAssertEqual(wide([.kern: 2, .tracking: 3]), wide([.tracking: 3]), accuracy: 0.01)
    }

    /// A limit of lines is all that is measured, however long the text is.
    func testALongTextIsMeasuredOnlyWhereItShows() {
        func size(_ t: String, _ lines: Int?) -> CGSize { UIHostingController(rootView: Text(t).font(.system(size: 16)).lineLimit(lines)).sizeThatFits(in: CGSize(width: 300, height: 1e9)) }
        let some = String(repeating: "one word after another ", count: 200), many = String(repeating: "one word after another ", count: 200_000)
        let began = ProcessInfo.processInfo.systemUptime
        for lines in [1, 3, 20] { XCTAssertEqual(size(many, lines), size(some, lines), "\(lines) lines") }
        XCTAssertLessThan(ProcessInfo.processInfo.systemUptime - began, 2)
        XCTAssertEqual(size(some, .max), size(some, nil))
        XCTAssertGreaterThan(size(some, nil).height, size(some, 20).height)
        // The first letters take no room: more has to be looked at before the lines are full.
        let hollow = String(repeating: "\u{200B}", count: 20_000)
        XCTAssertEqual(size(hollow + some, 2), size(some, 2))
    }

    /// As Apple's simulator does it: nobody has to tell a text again how it looks.
    func testWhatIsWrittenLooksAsWhatItComesAfter() {
        let t = UITextView()
        func inks() -> [String] {
            var out: [String] = []
            t.textStorage.enumerateAttributes(in: NSRange(location: 0, length: t.textStorage.length)) { a, r, _ in
                out.append("\(r.length) \((a[.font] as? UIFont)?.pointSize ?? 0) " + (a[.foregroundColor] as? UIColor == .label ? "label" : a[.foregroundColor] as? UIColor == .blue ? "blue" : "-"))
            }
            return out
        }
        t.insertText("ab")
        XCTAssertEqual(inks(), ["2 0.0 label"])
        t.font = .systemFont(ofSize: 17)
        t.text = "one two"
        t.selectedRange = NSRange(location: 3, length: 0)
        t.insertText(" x")
        XCTAssertEqual(inks(), ["9 17.0 label"])
        let a = NSMutableAttributedString(string: "one two", attributes: [.font: UIFont.systemFont(ofSize: 20)])
        a.addAttribute(.foregroundColor, value: UIColor.blue, range: NSRange(location: 4, length: 3))
        t.attributedText = a
        t.insertText("!")
        t.selectedRange = NSRange(location: 2, length: 0)
        t.insertText("z")
        XCTAssertEqual(inks(), ["5 20.0 -", "4 20.0 blue"])
        t.typingAttributes = [.font: UIFont.systemFont(ofSize: 30)]
        t.insertText("q")
        XCTAssertEqual(inks(), ["3 20.0 -", "1 30.0 -", "2 20.0 -", "4 20.0 blue"])
    }

    /// Each paragraph lies as its own style says, and letters after a tab stand, end or have their middle where the tab is.
    func testEachParagraphHasItsOwnStyle() {
        let font = UIFont.systemFont(ofSize: 17), all = NSMutableAttributedString()
        func add(_ s: String, _ set: (NSMutableParagraphStyle) -> Void) { let p = NSMutableParagraphStyle(); set(p); all.append(NSAttributedString(string: s, attributes: [.font: font, .paragraphStyle: p])) }
        add("left\n") { _ in }
        add("mid\n") { $0.alignment = .center; $0.paragraphSpacing = 10 }
        add("right\n") { $0.alignment = .right; $0.tailIndent = -20 }
        add("words that fill a line and go on\n") { $0.alignment = .justified; $0.firstLineHeadIndent = 20 }
        let first = all.length - 33
        add("1\t2\t3.25") { $0.tabStops = [NSTextTab(textAlignment: .center, location: 60), NSTextTab(textAlignment: .right, location: 150, options: [.columnTerminators: CharacterSet(charactersIn: ".")])] }
        let (storage, layout, box) = stack("", width: 200)
        box.lineFragmentPadding = 0
        storage.setAttributedString(all)
        func at(_ i: Int) -> CGPoint { let r = layout.lineFragmentRect(forGlyphAt: i, effectiveRange: nil), p = layout.location(forGlyphAt: i); return CGPoint(x: p.x, y: r.minY) }
        func wide(_ s: String) -> CGFloat { (s as NSString).size(withAttributes: [.font: font]).width }
        XCTAssertEqual(at(0).x, 0)
        XCTAssertEqual(at(5).x, (200 - wide("mid")) / 2, accuracy: 0.1)
        XCTAssertEqual(at(9).x, 180 - wide("right"), accuracy: 0.1)
        XCTAssertEqual(at(9).y - at(5).y, font.lineHeight + 10, accuracy: 0.1)
        XCTAssertEqual(at(first).x, 20, accuracy: 0.1)
        var line = NSRange()
        _ = layout.lineFragmentRect(forGlyphAt: first, effectiveRange: &line)
        XCTAssertEqual(at(NSMaxRange(line) - 1).x, 200, accuracy: 0.1, "the blank at the end is past the edge")
        let tabs = all.length - 8
        XCTAssertEqual(at(tabs + 2).x, 60 - wide("2") / 2, accuracy: 0.1)
        XCTAssertEqual(at(tabs + 5).x, 150, accuracy: 0.1, "the point")
        XCTAssertEqual(layout.usedRect(for: box).width, 200, accuracy: 20)
    }

    /// As Apple's simulator lays them out: a space at the end of a row takes a letter at least, a row with none goes on under the shape.
    func testTextGoesAroundShapes() {
        func rows(_ shape: UIBezierPath) -> [String] {
            let t = UITextView(frame: CGRect(x: 0, y: 0, width: 370, height: 200))
            (t.text, t.font) = ("The quick brown fox jumps over the lazy dog, and then it goes home", .systemFont(ofSize: 17))
            t.textContainer.exclusionPaths = [shape]
            let m = t.layoutManager
            var out: [String] = []
            m.enumerateLineFragments(forGlyphRange: NSRange(location: 0, length: m.numberOfGlyphs)) { r, _, _, g, _ in
                out.append("\(Int(r.minX)),\(Int(r.minY)) " + (t.text as NSString).substring(with: g))
            }
            return out
        }
        XCTAssertEqual(rows(UIBezierPath(rect: CGRect(x: 140, y: 30, width: 90, height: 20))), ["0,0 The quick brown fox jumps over the lazy dog, ", "0,20 and then it goes ", "230,20 home"])
        XCTAssertEqual(rows(UIBezierPath(ovalIn: CGRect(x: 240, y: 20, width: 120, height: 120))), ["0,0 The quick brown fox jumps over the ", "302,0 lazy ", "0,20 dog, and then it goes home"])
        XCTAssertEqual(rows(UIBezierPath(rect: CGRect(x: 0, y: 0, width: 360, height: 33))), ["0,33 The quick brown fox jumps over the lazy dog, ", "0,53 and then it goes home"])
        XCTAssertEqual(rows(UIBezierPath(rect: CGRect(x: 200, y: 0, width: 166, height: 20))).prefix(3), ["0,0 The quick brown fox ", "366,0 j", "0,20 umps over the lazy dog, and then it goes home"])
    }
    func testWordsAreWrittenAsTheyShouldBe() {
        let c = UITextChecker(), text = "A silkworm eats mulbery leaves in Paris, recieve it"
        func wrong(from: Int, wrap: Bool = false) -> String {
            let r = c.rangeOfMisspelledWord(in: text, range: NSRange(location: 0, length: text.utf16.count), startingAt: from, wrap: wrap, language: "en")
            return r.location == NSNotFound ? "none" : (text as NSString).substring(with: r)
        }
        XCTAssertEqual([wrong(from: 0), wrong(from: 20), wrong(from: 49), wrong(from: 49, wrap: true)], ["mulbery", "recieve", "none", "mulbery"])
        XCTAssertEqual(c.guesses(forWordRange: NSRange(location: 0, length: 7), in: "recieve", language: "en")?.contains("receive"), true)
        c.ignoreWord("mulbery")
        XCTAssertEqual(wrong(from: 0), "recieve")
        XCTAssertTrue(UITextChecker.availableLanguages.contains("en_US"))
    }
    /// A field that grows takes what it is offered between the lines that it has to have and those that it may have; the last of counted lines has no room under it.
    func testHowHighAFieldGrows() {
        struct Offers: Layout {
            let heights: [CGFloat?], tell: ([CGFloat]) -> Void
            func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize { tell(heights.map { subviews[0].sizeThatFits(ProposedViewSize(width: 200, height: $0)).height }); return CGSize(width: 200, height: 20) }
            func placeSubviews(in b: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) { subviews[0].place(at: b.origin, proposal: ProposedViewSize(width: 200, height: 20)) }
        }
        func heights(_ text: String, _ change: (TextField<Text>) -> some View) -> [CGFloat] {
            var out: [CGFloat] = []
            let field = change(TextField("Grows", text: .constant(text), axis: .vertical))
            _ = UIHostingController(rootView: Offers(heights: [nil, 0, 42.5, 200]) { out = $0 }.callAsFunction { field }).sizeThatFits(in: CGSize(width: 200, height: 200))
            return out.map { ($0 * 100).rounded() / 100 }
        }
        XCTAssertEqual(heights("One\nTwo\nThree") { $0 }, [66, 0, 42.5, 66])
        XCTAssertEqual(heights("One\nTwo\nThree") { $0.lineLimit(2...3) }, [64.29, 42.29, 42.5, 64.29])
        XCTAssertEqual(heights("1\n2\n3\n4\n5") { $0.lineLimit(2).font(.system(size: 20)) }, [47.73, 0, 42.5, 47.73])
        XCTAssertEqual(heights("1\n2\n3\n4\n5") { $0.lineLimit(3...) }, [110, 64.29, 64.29, 110])
        XCTAssertEqual(heights("") { $0.lineLimit(3, reservesSpace: true) }, [64.29, 64.29, 64.29, 64.29])
        XCTAssertEqual(heights("One\nTwo") { $0.textFieldStyle(.roundedBorder) }, [52, 8, 42.5, 52])
    }
    /// An empty one shows what it asks for, in the looks that this has of its own, and its border is around all of it.
    func testWhatAnEmptyFieldThatGrowsShows() throws {
        func seen(_ words: String, _ prompt: Text, _ axis: Axis = .vertical) throws -> Pixels {
            let r = ImageRenderer(content: TextField("Title", text: .constant(words), prompt: prompt, axis: axis).textFieldStyle(.roundedBorder).frame(width: 120, height: 50).background(.white))
            r.scale = 2
            return Pixels(try XCTUnwrap(r.uiImage))
        }
        func reds(_ p: Pixels) -> Int { var n = 0; for y in 0..<100 { for x in 0..<240 { let c = p.at(CGFloat(x) / 2, CGFloat(y) / 2); if c[0] > 200, c[1] < 120 { n += 1 } } }; return n }
        for axis in [Axis.vertical, .horizontal] {
            XCTAssertGreaterThan(reds(try seen("", Text("Prompt").foregroundColor(.red), axis)), 50)
            XCTAssertEqual(reds(try seen("Words", Text("Prompt").foregroundColor(.red), axis)), 0)
            XCTAssertEqual(reds(try seen("", Text("Prompt"), axis)), 0)
        }
        let empty = try seen("", Text(""))
        XCTAssertGreaterThan(empty.ink(in: CGRect(x: 50, y: 0, width: 1, height: 25)), 0, "the line above")
    }
    /// The ways of older programs: each says whether there was something, and puts it where it's told.
    func testAScannerThatPutsWhatItReads() {
        let s = Scanner(string: "  width: 12.5 px; 0xFF 7 end")
        var name: NSString?, number = 0.0, hex: UInt32 = 0, whole = 0
        XCTAssertTrue(s.scanUpTo(":", into: &name))
        XCTAssertEqual(name, "width")
        XCTAssertFalse(s.scanDouble(&number))
        XCTAssertTrue(s.scanString(":", into: nil))
        XCTAssertTrue(s.scanDouble(&number))
        XCTAssertEqual(number, 12.5)
        XCTAssertTrue(s.scanUpToCharacters(from: .decimalDigits, into: &name))
        XCTAssertEqual(name, "px; ")
        XCTAssertTrue(s.scanHexInt32(&hex) && s.scanInt(&whole))
        XCTAssertEqual([Int(hex), whole], [255, 7])
        XCTAssertFalse(s.scanInt(&whole))
        XCTAssertTrue(s.scanCharacters(from: .letters, into: &name) && s.isAtEnd)
        XCTAssertEqual(name, "end")
    }
    /// Places go by units, and one may be in the middle of a letter or of a line's end.
    func testPlacesInTheMiddleOfALetter() {
        let s = "a👍b\r\nc" as NSString
        XCTAssertEqual((0..<s.length).map { s.substring(with: NSRange(location: $0, length: 1)).utf16.count }, Array(repeating: 1, count: 7))
        XCTAssertEqual([s.substring(to: 2), s.substring(from: 2), s.substring(with: NSRange(location: 1, length: 2))], ["a\u{FFFD}", "\u{FFFD}b\r\nc", "👍"])
        XCTAssertEqual(NSAttributedString(string: s as String).attributedSubstring(from: NSRange(location: 2, length: 1)).length, 1)
        let m = NSMutableString(string: s)
        m.deleteCharacters(in: NSRange(location: 1, length: 1))
        XCTAssertEqual(m, "a\u{FFFD}b\r\nc")
        XCTAssertEqual([s.range(of: "\n").location, s.range(of: "b\r").length, s.range(of: "\r\n").length], [5, 2, 2])
    }
    /// A line that was cut out of a text says where its letters are in all of it.
    func testRunsOfALineInTheMiddle() {
        let text = NSMutableAttributedString(string: "😀 mispelled", attributes: [.font: UIFont.systemFont(ofSize: 20)]), t = CTTypesetterCreateWithAttributedString(text)
        func ranges(_ a: Int, _ n: Int) -> [[Int]] { (CTLineGetGlyphRuns(CTTypesetterCreateLine(t, CFRange(location: a, length: n))) as! [CTRun]).map { let r = CTRunGetStringRange($0); return [r.location, r.length] } }
        XCTAssertEqual(ranges(0, 7), [[0, 2], [2, 5]])
        XCTAssertEqual(ranges(7, 5), [[7, 5]])
    }
    /// Letters that are still being put together are marked, and all of that is undone at once.
    func testMarkedTextIsOneStep() {
        let v = UITextView(frame: CGRect(x: 0, y: 0, width: 200, height: 100))
        (v.text, v.textColor) = ("a ", .red)
        v.selectedRange = NSRange(location: 2, length: 0)
        v.setMarkedText("に", selectedRange: NSRange(location: 1, length: 0))
        v.setAttributedMarkedText(NSAttributedString(string: "日本", attributes: [.foregroundColor: UIColor.gray]), selectedRange: NSRange(location: 1, length: 0))
        XCTAssertEqual(v.text, "a 日本")
        XCTAssertEqual(v.selectedRange, NSRange(location: 3, length: 0))
        XCTAssertEqual(v.offset(from: v.markedTextRange!.start, to: v.markedTextRange!.end), 2)
        XCTAssertEqual(v.textStorage.attribute(.foregroundColor, at: 2, effectiveRange: nil) as? UIColor, .gray)
        XCTAssertFalse(v.undoManager!.canUndo)
        v.insertText("日本語")
        XCTAssertNil(v.markedTextRange)
        XCTAssertEqual(v.textStorage.attribute(.foregroundColor, at: 3, effectiveRange: nil) as? UIColor, .red)
        v.undoManager!.undo()
        XCTAssertEqual(v.text, "a ")
        v.undoManager!.redo()
        XCTAssertEqual(v.text, "a 日本語")
    }
    func testPublishedInAClassThatIsNoModel() {
        final class Plain { @Published private(set) var n = 1; func up() { n += 1 } }
        let p = Plain()
        var seen: [Int] = []
        let c = p.$n.sink { seen.append($0) }
        p.up()
        XCTAssertEqual(seen, [1, 2])
        withExtendedLifetime(c) {}
    }
}
