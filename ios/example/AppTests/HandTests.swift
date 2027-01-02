@_spi(Fingers) @_spi(Modules) import UIKit
@_spi(Modules) import QuartzCore
import XCTest
@testable import App

/// What a finger does to what the system draws by itself: text and its menu, and the screens of a navigation controller.
@MainActor final class HandTests: XCTestCase {
    private var window: UIWindow!
    override func setUp() async throws {
        window = .ofThePhone()
        window.rootViewController = UIViewController()
        window.makeKeyAndVisible()
    }
    override func tearDown() async throws { UIPasteboard.general.string = nil; window.endEditing(true); window.isHidden = true; Frame.stands = nil }
    private func touch(_ x: CGFloat, _ y: CGFloat, taps: Int = 1) { let f = Finger(CGPoint(x: x, y: y), in: window, taps: taps); f.down(); f.up() }
    private func find(_ label: String, in v: UIView) -> UIView? {
        if v.accessibilityLabel == label, !v.isHidden { return v }
        for one in v.subviews.reversed() { if let r = find(label, in: one) { return r } }
        return nil
    }
    private func press(_ label: String) throws { let v = try XCTUnwrap(find(label, in: window), label), r = v.convert(v.bounds, to: window); touch(r.midX, r.midY) }

    /// Lines of a text at (16, 80), five points in and eight down.
    private func area(editable: Bool = true) -> UITextView {
        let t = UITextView(frame: CGRect(x: 16, y: 80, width: 370, height: 130))
        (t.text, t.font, t.isEditable) = ("The quick brown fox jumps over the lazy dog, and then it sleeps in the shade of an old tree.\nA second paragraph.", .systemFont(ofSize: 17), editable)
        window.rootViewController!.view.addSubview(t)
        window.layoutIfNeeded()
        return t
    }
    private func chosen(_ t: UITextView) -> String { (t.text as NSString).substring(with: t.selectedRange) }

    /// A window may be smaller than the screen and lie anywhere on it: a finger is told where it is in the window, and the screen where its views are.
    func testAWindowThatIsNotAsLargeAsTheScreen() {
        let small = UIWindow(windowScene: window.windowScene!), b = UIButton(frame: CGRect(x: 10, y: 5, width: 100, height: 40)), root = UIViewController()
        var hits = 0, at = CGPoint.zero
        small.frame = CGRect(x: 50, y: 700, width: 200, height: 50)
        (small.windowLevel, small.rootViewController, small.isHidden) = (.alert, root, false)
        root.view.addSubview(b)
        b.addAction(UIAction { _ in hits += 1 }, for: .touchUpInside)
        small.layoutIfNeeded()
        XCTAssertTrue(UIWindow.under(CGPoint(x: 70, y: 720)) === small)
        XCTAssertTrue(UIWindow.under(CGPoint(x: 300, y: 720)) === window)
        let f = Finger(CGPoint(x: 70, y: 720), in: small); f.down(); at = f.location(in: b); f.up()
        XCTAssertEqual(hits, 1)
        XCTAssertEqual(at, CGPoint(x: 10, y: 15))
        XCTAssertEqual(b.convert(b.bounds, to: nil), CGRect(x: 10, y: 5, width: 100, height: 40))
        XCTAssertEqual(b.convert(b.bounds, to: UIScreen.main.coordinateSpace), CGRect(x: 60, y: 705, width: 100, height: 40))
        XCTAssertEqual(b.accessibilityFrame, CGRect(x: 60, y: 705, width: 100, height: 40))
        small.isHidden = true
    }
    func testATapPutsTheCaretAtTheEndOfAWord() {
        let t = area()
        touch(75, 98)
        XCTAssertTrue(t.isFirstResponder)
        XCTAssertEqual(t.selectedRange, NSRange(location: 9, length: 0))
        touch(60, 98)
        XCTAssertEqual(t.selectedRange, NSRange(location: 4, length: 0))
    }
    func testTwoTapsChooseAWordAndThreeAParagraph() {
        let t = area()
        touch(75, 98); touch(75, 98, taps: 2)
        XCTAssertEqual(chosen(t), "quick")
        touch(75, 98, taps: 3)
        XCTAssertEqual(chosen(t), "The quick brown fox jumps over the lazy dog, and then it sleeps in the shade of an old tree.\n")
    }
    func testTheMenuOfAWord() throws {
        let t = area()
        touch(75, 98); touch(75, 98, taps: 2)
        try press("Copy")
        XCTAssertEqual(UIPasteboard.general.string, "quick")
        XCTAssertNil(find("Copy", in: window))
        touch(75, 98); touch(75, 98, taps: 2)
        try press("Forward")
        try press("Cut")
        // The blank before the word goes with it.
        XCTAssertEqual(String(t.text.prefix(10)), "The brown ")
    }
    func testAnAppHearsOfTheMenuOfItsWords() throws {
        final class Ears: NSObject, UITextViewDelegate {
            var heard: [String] = []
            func textView(_ v: UITextView, willPresentEditMenuWith a: any UIEditMenuInteractionAnimating) { heard.append("comes"); a.addCompletion { self.heard.append("is there") } }
            func textView(_ v: UITextView, willDismissEditMenuWith a: any UIEditMenuInteractionAnimating) { heard.append("goes") }
        }
        let t = area(), ears = Ears()
        t.delegate = ears
        touch(75, 98); touch(75, 98, taps: 2)
        XCTAssertEqual(ears.heard, ["comes", "is there"])
        try press("Copy")
        XCTAssertEqual(ears.heard, ["comes", "is there", "goes"])
    }
    func testAllIsChosenFromTheMenuOfTheCaret() throws {
        let t = area()
        t.becomeFirstResponder()
        t.selectedRange = NSRange(location: 4, length: 0)
        Thread.sleep(forTimeInterval: 0.06)
        touch(60, 98)
        try press("Select All")
        XCTAssertEqual(chosen(t), t.text)
        XCTAssertNotNil(find("Copy", in: window), "the menu comes back")
    }
    /// It goes half a second after it came somewhere, in steps, and comes back once a second; in a picture it is always there.
    func testTheCaretComesAndGoes() {
        let t = area()
        Frame.stands = 990
        t.becomeFirstResponder()
        defer { (Blink.isOn, Frame.stands) = (false, nil) }
        func seen(_ at: Double) -> DisplayList { Frame.stands = 1000 + at; return UIScreen.main.list(scale: 3) }
        // The keyboard comes first.
        for i in 0..<8 { _ = seen(Double(i) - 8); RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.01)) }
        let whole = seen(0)
        XCTAssertTrue(seen(0.7).isSame(as: whole), "nobody looks")
        Blink.isOn = true
        XCTAssertTrue(seen(1).isSame(as: whole))
        XCTAssertTrue(seen(1.53).isSame(as: whole))
        let less = seen(1.55), gone = seen(1.7)
        XCTAssertFalse(less.isSame(as: whole)); XCTAssertFalse(gone.isSame(as: whole)); XCTAssertFalse(gone.isSame(as: less))
        XCTAssertTrue(seen(2).isSame(as: whole))
        XCTAssertTrue(seen(2.7).isSame(as: gone))
        t.insertText("x")
        XCTAssertFalse(seen(2.71).isSame(as: gone))
        XCTAssertTrue(seen(3.2).isSame(as: seen(2.72)), "half a second from the letter on")
    }
    func testAHandleIsDragged() {
        let t = area()
        touch(75, 98); touch(75, 98, taps: 2)
        let end = t.convert(t.caretRect(for: t.selectedTextRange!.end), to: window), f = Finger(CGPoint(x: end.minX, y: end.maxY + 5), in: window)
        f.down()
        f.move(to: CGPoint(x: end.minX + 20, y: end.maxY + 5))
        f.move(to: CGPoint(x: end.minX + 98, y: end.maxY + 5))
        f.up()
        XCTAssertTrue(chosen(t).hasPrefix("quick brown f"), chosen(t))
    }
    /// A finger that holds on to a short word has the end that is nearer along the line, and not the nearer dot.
    func testWhichHandleAFingerTakes() {
        let t = area()
        touch(75, 98); touch(75, 98, taps: 2)
        XCTAssertEqual(chosen(t), "quick")
        let a = t.convert(t.caretRect(for: t.selectedTextRange!.start), to: window), b = t.convert(t.caretRect(for: t.selectedTextRange!.end), to: window)
        func holds(_ x: CGFloat, by: CGFloat) -> String {
            t.selectedRange = NSRange(location: 4, length: 5)
            let f = Finger(CGPoint(x: x, y: a.midY + 1), in: window)
            f.down()
            RunLoop.main.run(until: Date() + 0.6)
            for i in 1...4 { f.move(to: CGPoint(x: x + by * CGFloat(i) / 4, y: a.midY + 1)) }
            f.up()
            return chosen(t)
        }
        XCTAssertEqual(holds((a.midX + b.midX) / 2 + 2, by: 48), "quick brown")
        XCTAssertEqual(holds((a.midX + b.midX) / 2 - 2, by: -36), "The quick")
    }
    func testTextThatIsOnlyReadAsksForNoKeys() {
        let t = area(editable: false)
        touch(75, 98)
        XCTAssertFalse(t.isFirstResponder)
        touch(75, 98, taps: 2)
        XCTAssertEqual(chosen(t), "quick")
        XCTAssertEqual(window.screen.bounds.maxY, Keyboard.top(in: window))
    }
    func testAFieldTakesAWordToo() {
        let f = UITextField(frame: CGRect(x: 16, y: 340, width: 370, height: 34))
        (f.borderStyle, f.text) = (.roundedRect, "Some words in a field")
        window.rootViewController!.view.addSubview(f)
        touch(95, 357); touch(95, 357, taps: 2)
        XCTAssertEqual(f.text(in: f.selectedTextRange!), "words")
        f.isSecureTextEntry = true
        XCTAssertFalse(f.canPerformAction(Selector("copy:"), withSender: nil))
    }

    private final class Page: UIViewController {
        var log: [String] = []
        override func viewWillAppear(_ animated: Bool) { super.viewWillAppear(animated); log.append("will \(animated)") }
        override func viewDidAppear(_ animated: Bool) { super.viewDidAppear(animated); log.append("did \(animated)") }
        override func viewWillDisappear(_ animated: Bool) { super.viewWillDisappear(animated); log.append("goes \(animated)") }
        override func viewDidDisappear(_ animated: Bool) { super.viewDidDisappear(animated); log.append("gone \(animated)") }
    }
    func testAPageSlidesOverTheOther() async throws {
        let a = Page(), b = Page(), n = UINavigationController(rootViewController: a)
        (a.title, b.title) = ("First", "Second")
        (a.view.backgroundColor, b.view.backgroundColor) = (UIColor(red: 1, green: 0, blue: 0, alpha: 1), UIColor(red: 0, green: 0, blue: 1, alpha: 1))
        window.rootViewController = n
        await arrives()
        XCTAssertEqual(a.log, ["will false", "did false"])
        let from = CACurrentMediaTime()
        Frame.stands = from
        n.pushViewController(b, animated: true)
        // Whoever pushes it can still tell it something before it is asked for its view.
        XCTAssertEqual(b.log, [])
        XCTAssertTrue(n.topViewController === b && b.isMovingToParent)
        window.layoutIfNeeded()
        XCTAssertEqual(b.log, ["will true"])
        XCTAssertEqual(a.log.last, "goes true")
        Frame.stands = from + 0.08
        let half = Pixels(window.screen.picture())
        XCTAssertGreaterThan(half.at(10, 500)[0], 200, "the first is still there on the left")
        XCTAssertEqual(half.at(390, 500), [0, 0, 255, 255])
        Frame.stands = nil
        try await Task.sleep(for: .milliseconds(600))
        XCTAssertEqual(b.log, ["will true", "did true"])
        XCTAssertEqual(a.log.last, "gone true")
        XCTAssertEqual(Pixels(window.screen.picture()).at(10, 500), [0, 0, 255, 255])
        XCTAssertIdentical(n.popViewController(animated: false), b)
        XCTAssertTrue(b.isMovingFromParent)
        window.layoutIfNeeded()
        XCTAssertEqual(a.log.last, "did false")
        XCTAssertTrue(b.parent == nil && !b.isMovingFromParent)
    }

    // MARK: Wheels

    private final class Numbers: NSObject, UIPickerViewDataSource, UIPickerViewDelegate {
        var picked: [Int] = []
        func numberOfComponents(in v: UIPickerView) -> Int { 1 }
        func pickerView(_ v: UIPickerView, numberOfRowsInComponent c: Int) -> Int { 40 }
        func pickerView(_ v: UIPickerView, titleForRow r: Int, forComponent c: Int) -> String? { "\(r)" }
        func pickerView(_ v: UIPickerView, didSelectRow r: Int, inComponent c: Int) { picked.append(r) }
    }
    /// One that is lower than wheels always were has lower rows.
    func testALowWheelHasLowRows() {
        for (h, row) in [(80, 24), (120, 24), (162, 24), (216, 32)] as [(CGFloat, CGFloat)] {
            let v = UIPickerView(frame: CGRect(x: 40, y: 100, width: 300, height: h)), all = Numbers()
            (v.dataSource, v.delegate) = (all, all)
            window.addSubview(v); v.layoutIfNeeded()
            XCTAssertEqual(v.rowSize(forComponent: 0), CGSize(width: 282, height: row), "\(h)")
            v.removeFromSuperview()
        }
    }
    /// A finger anywhere on it turns it, and it stands at a row in the end. A tap brings a row to the middle.
    func testAWheelComesToRestAtARow() async throws {
        let v = UIPickerView(frame: CGRect(x: 0, y: 100, width: 402, height: 216)), all = Numbers()
        (v.dataSource, v.delegate) = (all, all)
        window.rootViewController!.view.addSubview(v)
        window.layoutIfNeeded()
        let f = Finger(CGPoint(x: 200, y: 280), in: window)
        f.down()
        for i in 1...6 { try await Task.sleep(nanoseconds: 16_000_000); f.move(to: CGPoint(x: 200, y: 280 - CGFloat(i) * 12)) }
        f.up()
        XCTAssertEqual(all.picked, [], "it still turns")
        for _ in 0..<60 where all.picked.isEmpty { try await Task.sleep(nanoseconds: 100_000_000) }
        let at = try XCTUnwrap(all.picked.first)
        XCTAssertGreaterThan(at, 4)
        XCTAssertEqual(v.selectedRow(inComponent: 0), at)
        touch(200, 208 + 58)
        for _ in 0..<20 where all.picked.count < 2 { try await Task.sleep(nanoseconds: 50_000_000) }
        XCTAssertEqual(all.picked, [at, at + 2])
        touch(200, 208)
        XCTAssertEqual(v.selectedRow(inComponent: 0), at + 2, "it is there already")
    }

    /// What a test of the interface finds of the keys: a window for what the app has over them, one for them, and the words over them as buttons.
    /// A screen puts its keys away at a tap anywhere, and its buttons go on doing what they do.
    func testAButtonKeepsItsTapFromWhoIsBehind() {
        final class Ear: NSObject { var taps = 0; @objc func tapped() { taps += 1 } }
        let ear = Ear(), back = window.rootViewController!.view!, button = UIButton(type: .system), turn = UISwitch(frame: CGRect(x: 100, y: 300, width: 61, height: 28)), words = UILabel(frame: CGRect(x: 100, y: 400, width: 100, height: 40))
        var pressed = 0
        back.addGestureRecognizer(UITapGestureRecognizer(target: ear, action: #selector(Ear.tapped)))
        button.frame = CGRect(x: 100, y: 200, width: 100, height: 44)
        button.setTitle("Press", for: .normal)
        button.addAction(UIAction { _ in pressed += 1 }, for: .touchUpInside)
        words.text = "Words"
        for v in [button, turn, words] { back.addSubview(v) }
        window.layoutIfNeeded()
        touch(150, 222)
        XCTAssertEqual([pressed, ear.taps], [1, 0])
        touch(130, 314)
        XCTAssertTrue(turn.isOn)
        XCTAssertEqual(ear.taps, 0)
        touch(150, 420)
        XCTAssertEqual([pressed, ear.taps], [1, 1])
        // Segments and a field keep theirs too, and neither tells of a finger that lifts; a slider's knob loses it, and tells its value then.
        let parts = UISegmentedControl(items: ["left", "right"]), field = UITextField(), knob = UISlider()
        var heard: [String] = []
        for (i, (c, n)) in ([(parts, "parts"), (field, "field"), (knob, "knob")] as [(UIControl, String)]).enumerated() {
            c.frame = CGRect(x: 100, y: 460 + CGFloat(i) * 50, width: 200, height: 40)
            c.addAction(UIAction { _ in heard.append(n) }, for: [.valueChanged, .touchUpInside, .editingDidBegin])
            back.addSubview(c)
        }
        window.layoutIfNeeded()
        touch(130, 480); touch(130, 530); touch(115, 580)
        XCTAssertEqual(heard, ["parts", "field", "knob"])
        XCTAssertEqual(ear.taps, 2)
        field.resignFirstResponder()
    }
    func testTheKeysAsATestFindsThem() {
        let f = UITextField(frame: CGRect(x: 20, y: 100, width: 200, height: 40))
        window.rootViewController!.view.addSubview(f)
        func tree() -> [(depth: Int, kind: Kind, label: String, frame: CGRect, name: String, value: String)] { f.resignFirstResponder(); f.becomeFirstResponder(); window.layoutIfNeeded(); return Asked.tree() }
        defer { f.resignFirstResponder() }
        var all = tree()
        XCTAssertEqual(all.filter { $0.kind == .window || $0.kind == .keyboard }.map(\.kind).suffix(3), [.window, .window, .keyboard])
        XCTAssertEqual(all.filter { $0.kind == .key && $0.label == "Padding-Left" }.count, 3)
        XCTAssertEqual(all.filter { $0.label == "Dictate" }.count, 2)
        XCTAssertTrue(all.contains { $0.kind == .other && $0.label == "Typing Predictions" })
        XCTAssertTrue(all.contains { $0.kind == .button && $0.label == "The" })
        // Nothing is guessed or padded over the keys of a number.
        f.keyboardType = .numberPad
        all = tree()
        XCTAssertFalse(all.contains { $0.label == "Typing Predictions" || $0.label == "Padding-Left" })
        XCTAssertEqual(all.filter { $0.label == "Dictate" }.count, 1)
        XCTAssertEqual(all.filter { $0.kind == .key }.count, 12)
        // A window that is hidden isn't found, and neither is the one before it.
        Keyboard.window?.isHidden = true
        defer { Keyboard.window?.isHidden = false }
        XCTAssertEqual(Asked.tree().filter { $0.kind == .window }.count, all.filter { $0.kind == .window }.count - 2)
    }
    private final class Bar: UIView {
        let field = UITextField()
        override init(frame: CGRect) {
            super.init(frame: frame)
            (field.borderStyle, autoresizingMask) = (.roundedRect, .flexibleHeight)
            addSubview(field)
            field.translatesAutoresizingMaskIntoConstraints = false
            NSLayoutConstraint.activate([field.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 10), field.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -10), field.topAnchor.constraint(equalTo: topAnchor, constant: 10), field.bottomAnchor.constraint(equalTo: safeAreaLayoutGuide.bottomAnchor, constant: -10)])
        }
        required init?(coder: NSCoder) { nil }
        var high: CGFloat = 60 { didSet { invalidateIntrinsicContentSize() } }
        override var intrinsicContentSize: CGSize { CGSize(width: UIView.noIntrinsicMetric, height: high) }
    }
    private final class Chat: UIViewController {
        let bar = Bar(frame: .zero), field = UITextField(frame: CGRect(x: 10, y: 120, width: 180, height: 40))
        override var canBecomeFirstResponder: Bool { true }
        override var inputAccessoryView: UIView? { bar }
        override func viewDidLoad() { super.viewDidLoad(); view.addSubview(field) }
    }
    /// The bar that one writes a message in goes down to the edge when it is alone, and who brought it gets the focus back.
    func testABarThatStaysWhenTheKeysGo() async throws {
        let c = Chat()
        window.rootViewController = c
        window.layoutIfNeeded()
        var said: [String] = []
        let all = [("shows", UIResponder.keyboardWillShowNotification), ("hides", UIResponder.keyboardWillHideNotification)].map { n, name in
            NotificationCenter.default.addObserver(forName: name, object: nil, queue: nil) { note in
                let r = (note.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? NSValue)?.cgRectValue ?? .null
                MainActor.assumeIsolated { said.append("\(n) \(Int(r.minY)) \(Int(r.height))") }
            }
        }
        defer { all.forEach(NotificationCenter.default.removeObserver) }
        func turn() async { try? await Task.sleep(for: .milliseconds(20)) }
        func place() -> CGRect { c.bar.convert(c.bar.bounds, to: nil) }
        XCTAssertTrue(c.becomeFirstResponder())
        await turn()
        XCTAssertEqual(place(), CGRect(x: 0, y: 786, width: 402, height: 88))
        XCTAssertEqual(c.bar.safeAreaInsets.bottom, 34)
        XCTAssertEqual(said, [], "a bar alone isn't the keyboard")
        XCTAssertTrue(c.bar.field.becomeFirstResponder())
        XCTAssertFalse(c.isFirstResponder)
        await turn()
        XCTAssertEqual(place(), CGRect(x: 0, y: 486, width: 402, height: 60))
        XCTAssertEqual(said, ["shows 486 388"])
        c.bar.high = 100
        await turn()
        XCTAssertEqual(place(), CGRect(x: 0, y: 446, width: 402, height: 100))
        XCTAssertEqual(said.last, "shows 446 428", "the keyboard is as much as it and the keys")
        c.bar.high = 60
        await turn()
        said = []
        c.view.endEditing(true)
        XCTAssertTrue(c.bar.field.isFirstResponder, "it isn't in the view")
        window.endEditing(true)
        XCTAssertTrue(c.isFirstResponder)
        await turn()
        XCTAssertEqual(said, ["hides 786 88"])
        XCTAssertTrue(c.field.becomeFirstResponder())
        await turn()
        c.field.resignFirstResponder()
        XCTAssertTrue(c.isFirstResponder, "whichever field had it")
        c.resignFirstResponder()
        XCTAssertEqual(said.last, "hides 874 0")
        // In a stack nobody has to ask for it.
        let other = Chat()
        window.rootViewController = UINavigationController(rootViewController: other)
        window.layoutIfNeeded()
        await turn()
        XCTAssertTrue(other.isFirstResponder)
    }

    /// A field that gets the focus is brought into sight whole, and of a text that doesn't scroll by itself the line of the caret; what an app keeps clear at the end counts, and the keys alone don't.
    func testWhatIsWrittenInComesIntoSight() {
        let s = UIScrollView(frame: window.bounds), f = UITextField(frame: CGRect(x: 20, y: 1200, width: 300, height: 40)), t = UITextView(frame: CGRect(x: 20, y: 600, width: 340, height: 400))
        (s.contentSize, s.contentInsetAdjustmentBehavior) = (CGSize(width: 380, height: 1600), .never)
        (t.isScrollEnabled, t.font, t.text) = (false, .systemFont(ofSize: 17), "1\n2\n3\n4")
        window.rootViewController!.view.addSubview(s)
        s.addSubview(f); s.addSubview(t)
        func turn(_ n: Double = 0.45) { RunLoop.main.run(until: Date(timeIntervalSinceNow: n)) }
        XCTAssertTrue(f.becomeFirstResponder())
        turn()
        XCTAssertEqual(s.contentOffset.y, 1240 - window.bounds.height, accuracy: 0.34)
        s.contentInset.bottom = 328
        s.contentOffset.y = 0
        XCTAssertTrue(t.becomeFirstResponder())
        turn()
        let low = window.bounds.height - 328
        XCTAssertEqual(s.contentOffset.y, 600 + 8 + 4 * 20.287 + 4 - low, accuracy: 0.34)
        t.insertText("\n")
        XCTAssertEqual(s.contentOffset.y, 600 + 8 + 5 * 20.287 + 12 - low, accuracy: 0.34)
    }
}
