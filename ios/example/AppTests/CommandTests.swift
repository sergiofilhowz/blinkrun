@_spi(Fingers) import UIKit
import XCTest

/// Who is asked about a command, which ones a menu offers, and what a field tells as somebody writes in it: in the order and with the names that an iPhone has.
@MainActor final class CommandTests: XCTestCase {
    private var window: UIWindow!
    override func setUp() async throws { window = .ofThePhone(); window.rootViewController = UIViewController(); window.makeKeyAndVisible() }
    override func tearDown() async throws { window.endEditing(true); window.isHidden = true }
    private var page: UIView { window.rootViewController!.view }
    private func find(_ label: String, in v: UIView) -> UIView? { v.accessibilityLabel == label && !v.isHidden ? v : v.subviews.reversed().lazy.compactMap { self.find(label, in: $0) }.first }
    private func touch(_ p: CGPoint, taps: Int = 1) { let f = Finger(p, in: window, taps: taps); f.down(); f.up() }

    // MARK: Menus

    private final class Words: UITextView {
        var names: [String] = [], refuses = false, without: UIMenu.Identifier?
        override func buildMenu(with b: any UIMenuBuilder) {
            super.buildMenu(with: b)
            guard b.system == .context else { return }
            names = [.standardEdit, .replace, .open, .format, .textStyle, .writingDirection, .lookup, .learn, .speech, .share].compactMap { b.menu(for: $0)?.identifier.rawValue }
            if let without { b.remove(menu: without) }
        }
        override func canPerformAction(_ a: Selector, withSender s: Any?) -> Bool { !refuses && super.canPerformAction(a, withSender: s) }
    }
    private func words() -> Words {
        let t = Words(frame: CGRect(x: 16, y: 80, width: 370, height: 130))
        (t.text, t.font) = ("The quick brown fox", .systemFont(ofSize: 17))
        page.addSubview(t)
        window.layoutIfNeeded()
        return t
    }
    private func choose() { touch(CGPoint(x: 75, y: 98)); touch(CGPoint(x: 75, y: 98), taps: 2) }
    /// An app finds the system's menus by their names, also those that nothing is shown of, and may take each of them out.
    func testTheMenusOfWordsHaveTheirNames() {
        let t = words()
        choose()
        XCTAssertEqual(t.names, ["menu.standard-edit", "menu.replace", "menu.open", "menu.format", "menu.text-style", "menu.writing-direction", "menu.lookup", "menu.learn", "command.speech", "menu.share"].map { "com.apple.\($0)" })
        XCTAssertNotNil(find("Cut", in: window))
        t.resignFirstResponder()
        t.without = .standardEdit
        choose()
        XCTAssertNil(find("Cut", in: window))
    }
    func testWhatNobodyDoesIsntOffered() {
        let t = words()
        t.refuses = true
        choose()
        XCTAssertTrue(t.isFirstResponder)
        XCTAssertNil(find("Cut", in: window))
        XCTAssertNil(find("Copy", in: window))
    }
    private final class Page: UIViewController {
        var did: [String] = []
        @objc func known(_ s: Any?) { did.append((s as? UICommand)?.propertyList as? String ?? "") }
    }
    private final class Lone: NSObject { @objc func nobodys(_ s: Any?) {} }
    /// The commands in the menu of a button go to who does them, from who has the focus on and then from the button; the others aren't there.
    func testTheCommandsOfAButton() throws {
        let c = Page(), b = UIButton(type: .system)
        window.rootViewController = c
        b.frame = CGRect(x: 100, y: 300, width: 100, height: 44)
        b.setTitle("Menu", for: .normal)
        b.menu = UIMenu(children: [UICommand(title: "Known", action: #selector(Page.known), propertyList: "one"), UICommand(title: "Nobody's", action: #selector(Lone.nobodys)), UIAction(title: "Own") { _ in }])
        b.showsMenuAsPrimaryAction = true
        c.view.addSubview(b)
        window.layoutIfNeeded()
        touch(CGPoint(x: 150, y: 322))
        window.layoutIfNeeded()
        XCTAssertNil(find("Nobody's", in: window))
        XCTAssertNotNil(find("Own", in: window))
        let k = try XCTUnwrap(find("Known", in: window)), r = k.convert(k.bounds, to: window)
        touch(CGPoint(x: r.midX, y: r.midY))
        XCTAssertEqual(c.did, ["one"])
    }

    // MARK: Who comes next

    /// From a view to its controller, who presents it, the window, the scene, the app, and who the app tells.
    func testWhoComesNext() async {
        let v = UIView(), a = window.rootViewController!, b = UIViewController()
        b.view.addSubview(v)
        b.modalPresentationStyle = .fullScreen
        await withCheckedContinuation { done in a.present(b, animated: false) { done.resume() } }
        let all = sequence(first: v as UIResponder) { $0.next }.prefix(12).map { $0 }
        XCTAssertTrue(all[1] === b.view && all[2] === b && all[3] === a && all[4] === window)
        XCTAssertTrue(all.contains { $0 === window.windowScene } && all.contains { $0 === UIApplication.shared })
        XCTAssertEqual(UIApplication.shared.delegate is UIResponder, all.last === UIApplication.shared.delegate)
    }

    // MARK: A field

    private final class Ears: NSObject, UITextFieldDelegate {
        var heard: [String] = []
        func textFieldShouldBeginEditing(_ f: UITextField) -> Bool { heard.append("may begin"); return true }
        func textFieldDidBeginEditing(_ f: UITextField) { heard.append("began") }
        func textFieldShouldEndEditing(_ f: UITextField) -> Bool { heard.append("may end"); return true }
        func textFieldDidEndEditing(_ f: UITextField) { heard.append("ended") }
        func textField(_ f: UITextField, shouldChangeCharactersIn r: NSRange, replacementString s: String) -> Bool { heard.append("may be \(s)"); return true }
        func textFieldShouldReturn(_ f: UITextField) -> Bool { heard.append("returns"); return true }
    }
    /// The delegate is asked, who listens to the control hears of it, then the delegate, and last who listens to its notifications.
    func testWhatAFieldTells() {
        let f = UITextField(frame: CGRect(x: 20, y: 100, width: 200, height: 34)), e = Ears()
        f.delegate = e
        for (v, n) in [(.editingDidBegin, "control begins"), (.editingDidEnd, "control ends"), (.editingChanged, "control changes")] as [(UIControl.Event, String)] { f.addAction(UIAction { _ in e.heard.append(n) }, for: v) }
        let all = [(UITextField.textDidBeginEditingNotification, "note begins"), (UITextField.textDidEndEditingNotification, "note ends")].map { n, w in NotificationCenter.default.addObserver(forName: n, object: f, queue: nil) { _ in MainActor.assumeIsolated { e.heard.append(w) } } }
        defer { all.forEach(NotificationCenter.default.removeObserver) }
        page.addSubview(f)
        f.becomeFirstResponder()
        XCTAssertEqual(e.heard, ["may begin", "control begins", "began", "note begins"])
        e.heard = []
        // The app's own hand isn't asked about.
        f.insertText("a")
        XCTAssertEqual(e.heard, ["control changes"])
        e.heard = []
        f.resignFirstResponder()
        XCTAssertEqual(e.heard, ["may end", "control ends", "ended", "note ends"])
    }

    // MARK: Keys that a finger pulls down

    /// From the edge of the keys on, a list takes them along with the finger; gone, they are told of before the finger's end, and the focus goes a moment later.
    func testAListTakesTheKeysDown() async {
        let f = UITextField(frame: CGRect(x: 20, y: 70, width: 300, height: 40)), list = UIScrollView(frame: CGRect(x: 0, y: 120, width: 402, height: 754)), over = UIView()
        list.contentSize = CGSize(width: 402, height: 3000)
        list.contentInsetAdjustmentBehavior = .never
        list.contentOffset.y = 1000
        list.keyboardDismissMode = .interactive
        over.translatesAutoresizingMaskIntoConstraints = false
        for v in [list, f, over] { page.addSubview(v) }
        NSLayoutConstraint.activate([over.bottomAnchor.constraint(equalTo: page.keyboardLayoutGuide.topAnchor), over.leadingAnchor.constraint(equalTo: page.leadingAnchor), over.widthAnchor.constraint(equalToConstant: 40), over.heightAnchor.constraint(equalToConstant: 20)])
        var heard: [String] = []
        let names = [(UIResponder.keyboardWillHideNotification, "will"), (UIResponder.keyboardDidHideNotification, "did")]
        let all = names.map { n, w in NotificationCenter.default.addObserver(forName: n, object: nil, queue: nil) { _ in MainActor.assumeIsolated { heard.append(w + (f.isFirstResponder ? " " : " gone")) } } }
        defer { all.forEach(NotificationCenter.default.removeObserver) }
        func edge() -> CGFloat { window.layoutIfNeeded(); return over.frame.maxY }
        f.becomeFirstResponder()
        let top = edge(), t = ProcessInfo.processInfo.systemUptime
        XCTAssertLessThan(top, 600)
        let g = Finger(CGPoint(x: 200, y: 400), in: window)
        g.down(at: t); g.move(to: CGPoint(x: 200, y: 420), at: t + 0.05); g.move(to: CGPoint(x: 200, y: top - 10), at: t + 0.1)
        XCTAssertEqual(edge(), top)
        g.move(to: CGPoint(x: 200, y: top + 100), at: t + 0.15)
        XCTAssertEqual(edge(), top + 100)
        g.move(to: CGPoint(x: 200, y: top + 60), at: t + 0.2)
        XCTAssertEqual(edge(), top + 60)
        XCTAssertEqual(heard, [])
        g.move(to: CGPoint(x: 200, y: top + 120), at: t + 0.25)
        g.up(at: t + 0.3)
        XCTAssertEqual(edge(), 840)
        XCTAssertEqual(heard, ["will "])
        XCTAssertTrue(f.isFirstResponder)
        await until { !f.isFirstResponder }
        XCTAssertEqual(heard, ["will ", "will ", "did ", "did gone"])
    }

    // MARK: Scenes

    func testASecondSceneIsRefusedAtOnce() {
        var told: [String] = []
        UIApplication.shared.requestSceneSessionActivation(nil, userActivity: nil, options: nil) { told.append($0.localizedDescription) }
        XCTAssertEqual(told, ["The current device does not support multiple scenes."])
        XCTAssertEqual(window.windowScene?.destructionConditions, [])
    }
    /// What is smaller than its room lies where the app says.
    func testWhatIsAlignedIsSoAtOnce() {
        let s = UIScrollView(frame: CGRect(x: 0, y: 0, width: 200, height: 300))
        s.contentInsetAdjustmentBehavior = .never
        s.contentSize = CGSize(width: 200, height: 100)
        page.addSubview(s)
        s.contentAlignmentPoint = CGPoint(x: 0, y: 1)
        XCTAssertEqual(s.contentOffset.y, -200)
        s.contentSize.height = 140
        XCTAssertEqual(s.contentOffset.y, -160)
    }
}
