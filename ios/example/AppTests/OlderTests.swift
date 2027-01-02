import ObjectiveC
import SwiftUI
import XCTest

/// What apps write that have been there for a while: the forms of SwiftUI's first years, and the older parts of Foundation.
@MainActor final class OlderTests: XCTestCase {
    private var window: UIWindow?
    override func tearDown() { window?.isHidden = true; window = nil; super.tearDown() }
    @discardableResult private func show(_ view: some View) -> UIView {
        let w = UIWindow.ofThePhone(), c = UIHostingController(rootView: view)
        w.rootViewController = c
        w.makeKeyAndVisible()
        window = w
        c.view.layoutIfNeeded()
        return c.view
    }
    private func settle(_ t: TimeInterval = 0.05) { window?.rootViewController?.view.layoutIfNeeded(); RunLoop.main.run(until: Date(timeIntervalSinceNow: t)) }
    private func all<V: UIView>(_ kind: V.Type) -> [V] {
        func find(_ v: UIView) -> [V] { ((v as? V).map { [$0] } ?? []) + v.subviews.flatMap(find) }
        return window.map(find) ?? []
    }

    private final class Hand { var did: [String] = [], number = 5, half: Double? = 0.5 }

    func testAnAlertOfAValue() throws {
        struct Wrong: Identifiable { let id: Int }
        struct Screen: View {
            let hand: Hand
            @State private var wrong: Wrong? = Wrong(id: 7)
            var body: some View {
                Text("Under").alert(item: $wrong) { w in
                    Alert(title: Text("Wrong \(w.id)"), message: Text("Again?"), primaryButton: .destructive(Text("Delete")) { hand.did.append("delete") }, secondaryButton: .cancel())
                }
            }
        }
        show(Screen(hand: Hand())); settle()
        let alert = try XCTUnwrap(window?.rootViewController?.presentedViewController as? UIAlertController)
        XCTAssertEqual(alert.title, "Wrong 7")
        XCTAssertEqual(alert.message, "Again?")
        XCTAssertEqual(alert.preferredStyle, .alert)
        XCTAssertEqual(Set(alert.actions.map(\.title)), ["Delete", "Cancel"])
        XCTAssertEqual(alert.actions.first { $0.title == "Delete" }?.style, .destructive)
        XCTAssertEqual(alert.actions.first { $0.title == "Cancel" }?.style, .cancel)
    }
    func testWhatIsAskedAboutMustBeThere() throws {
        struct Place { var name: String }
        struct Lost: LocalizedError { var errorDescription: String? { "Lost" } }
        struct Screen: View {
            let place: Place?, lost: Lost?
            @State private var on = true
            var body: some View {
                VStack {
                    Text("Under").alert(place?.name ?? "Nowhere", isPresented: $on, presenting: place) { Button("Go to \($0.name)") {} } message: { Text("All about \($0.name)") }
                    Text("Beside").alert(isPresented: $on, error: lost) { Button("Too bad") {} }
                }
            }
        }
        show(Screen(place: nil, lost: nil)); settle()
        XCTAssertNil(window?.rootViewController?.presentedViewController)
        show(Screen(place: Place(name: "Rome"), lost: nil)); settle()
        var alert = try XCTUnwrap(window?.rootViewController?.presentedViewController as? UIAlertController)
        XCTAssertEqual([alert.title, alert.message, alert.actions.first?.title], ["Rome", "All about Rome", "Go to Rome"])
        show(Screen(place: nil, lost: Lost())); settle()
        alert = try XCTUnwrap(window?.rootViewController?.presentedViewController as? UIAlertController)
        XCTAssertEqual([alert.title, alert.message, alert.actions.first?.title], ["Lost", nil, "Too bad"])
    }
    func testAnActionSheet() throws {
        struct Screen: View {
            @State private var on = true
            var body: some View { Text("Under").actionSheet(isPresented: $on) { ActionSheet(title: Text("What now"), buttons: [.default(Text("Save")), .destructive(Text("Delete")), .cancel()]) } }
        }
        show(Screen()); settle()
        let sheet = try XCTUnwrap(window?.rootViewController?.presentedViewController as? UIAlertController)
        XCTAssertEqual(sheet.title, "What now")
        XCTAssertEqual(sheet.preferredStyle, .actionSheet)
        XCTAssertEqual(Set(sheet.actions.map(\.title)), ["Save", "Delete", "Cancel"])
    }
    func testABarSaidTheOldWay() throws {
        show(NavigationStack { Text("In").navigationBarTitle("Old", displayMode: .inline).navigationBarItems(leading: Button("One") {}, trailing: Button("Two") {}) }); settle()
        func words(_ o: NSObject, _ deep: Int = 0) -> [String] {
            guard deep < 40 else { return [] }
            let below = (o.accessibilityElements as? [NSObject]) ?? (o as? UIView)?.subviews ?? []
            return (o.accessibilityLabel.map { [$0] } ?? []) + below.flatMap { words($0, deep + 1) }
        }
        let heard = Set(words(try XCTUnwrap(window)))
        XCTAssertTrue(heard.isSuperset(of: ["Old", "One", "Two", "In"]), "\(heard)")
    }
    func testAFieldTellsWhatIsDoneToIt() throws {
        struct Screen: View {
            let hand: Hand
            @State private var text = "a"
            var body: some View { TextField("Name", text: $text, onEditingChanged: { hand.did.append($0 ? "begin" : "end") }, onCommit: { hand.did.append("commit \(text)") }) }
        }
        let hand = Hand()
        show(Screen(hand: hand)); settle()
        let field = try XCTUnwrap(all(UITextField.self).first)
        XCTAssertTrue(field.becomeFirstResponder()); settle()
        field.insertText("b"); settle()
        field.insertText("\n"); settle()
        XCTAssertEqual(Set(hand.did), ["begin", "commit ab", "end"])
        XCTAssertEqual(hand.did.first, "begin")
    }
    func testAFieldOfANumber() throws {
        struct Screen: View {
            let hand: Hand
            @State private var number = 1234
            var body: some View { TextField("Number", value: $number, format: .number).onChange(of: number) { hand.number = number } }
        }
        let hand = Hand()
        show(Screen(hand: hand)); settle()
        let field = try XCTUnwrap(all(UITextField.self).first)
        XCTAssertEqual(field.text, "1,234")
        XCTAssertEqual(field.placeholder, "Number")
        XCTAssertTrue(field.becomeFirstResponder()); settle()
        field.insertText("5"); settle()
        field.resignFirstResponder(); settle()
        XCTAssertEqual(hand.number, 12345)
        XCTAssertEqual(field.text, "12,345")
        XCTAssertTrue(field.becomeFirstResponder()); settle()
        field.insertText("x"); settle()
        field.resignFirstResponder(); settle()
        XCTAssertEqual(hand.number, 12345)
        XCTAssertEqual(field.text, "12,345")
    }
    func testRowsOfABinding() throws {
        struct Row: Identifiable { let id: Int; var name: String }
        struct Screen: View {
            let hand: Hand
            @State private var rows = [Row(id: 1, name: "one"), Row(id: 2, name: "two")]
            var body: some View {
                VStack { ForEach($rows) { $row in TextField("Row \(row.id)", text: $row.name) } }.onChange(of: rows.map(\.name)) { hand.did = rows.map(\.name) }
            }
        }
        let hand = Hand()
        show(Screen(hand: hand)); settle()
        let fields = all(UITextField.self)
        XCTAssertEqual(fields.map(\.placeholder), ["Row 1", "Row 2"])
        XCTAssertEqual(fields.map(\.text), ["one", "two"])
        XCTAssertTrue(try XCTUnwrap(fields.last).becomeFirstResponder()); settle()
        fields.last?.insertText("!"); settle()
        XCTAssertEqual(hand.did, ["one", "two!"])
    }
    func testAPictureByItsAddress() async throws {
        let file = FileManager.default.temporaryDirectory.appendingPathComponent("older.png")
        try XCTUnwrap(UIGraphicsImageRenderer(size: CGSize(width: 20, height: 10), format: { let f = UIGraphicsImageRendererFormat(); f.scale = 1; return f }()).pngData { c in UIColor.red.setFill(); c.fill(CGRect(x: 0, y: 0, width: 20, height: 10)) }).write(to: file)
        struct Screen: View {
            let hand: Hand, url: URL?
            var body: some View {
                AsyncImage(url: url) { phase in
                    let _ = hand.did.append(phase.image != nil ? "picture" : phase.error != nil ? "error" : "empty")
                    if let image = phase.image { image } else { Text("none") }
                }
            }
        }
        for (url, last) in [(file, "picture"), (file.appendingPathExtension("not"), "error"), (nil, "empty")] as [(URL?, String)] {
            let hand = Hand()
            show(Screen(hand: hand, url: url))
            for _ in 0..<100 where hand.did.last != last || last == "empty" && hand.did.count < 1 { try await Task.sleep(for: .milliseconds(20)) }
            XCTAssertEqual(hand.did.first, "empty")
            XCTAssertEqual(hand.did.last, last)
        }
    }

    // MARK: Foundation

    func testAnObjectHoldsWhatItIsGiven() {
        final class Held { let gone: () -> Void; init(_ g: @escaping () -> Void) { gone = g }; deinit { gone() } }
        var keys = (0 as UInt8, 0 as UInt8), gone = 0
        do {
            let o = NSObject()
            objc_setAssociatedObject(o, &keys.0, "kept", .OBJC_ASSOCIATION_COPY_NONATOMIC)
            objc_setAssociatedObject(o, &keys.1, Held { gone += 1 }, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
            XCTAssertEqual(objc_getAssociatedObject(o, &keys.0) as? String, "kept")
            XCTAssertNotNil(objc_getAssociatedObject(o, &keys.1) as? Held)
            XCTAssertNil(objc_getAssociatedObject(NSObject(), &keys.0))
            objc_setAssociatedObject(o, &keys.0, nil, .OBJC_ASSOCIATION_COPY_NONATOMIC)
            XCTAssertNil(objc_getAssociatedObject(o, &keys.0))
            XCTAssertEqual(gone, 0)
        }
        XCTAssertEqual(gone, 1)
    }
    func testNumbersOutOfAnNSNumber() {
        XCTAssertEqual(Int(truncating: 3.9), 3)
        XCTAssertEqual(Int(exactly: NSNumber(value: 3.5)), nil)
        XCTAssertEqual(Int8(truncating: 300), 44)
        XCTAssertEqual(Double(truncating: NSNumber(value: 7)), 7)
        XCTAssertEqual(Bool(truncating: 2), true)
        XCTAssertTrue(NSNumber(value: 1) == 1)
    }
    func testAScannerThatPutsWhatItFindsSomewhere() {
        let s = Scanner(string: "ff 12 -3.5 name: rest")
        var hex: UInt64 = 0, whole = 0, real = 0.0, word: NSString?
        XCTAssertTrue(s.scanHexInt64(&hex)); XCTAssertEqual(hex, 255)
        XCTAssertTrue(s.scanInt(&whole)); XCTAssertEqual(whole, 12)
        XCTAssertTrue(s.scanDouble(&real)); XCTAssertEqual(real, -3.5)
        XCTAssertFalse(s.scanInt(&whole)); XCTAssertEqual(whole, 12)
        XCTAssertTrue(s.scanUpTo(":", into: &word)); XCTAssertEqual(word, "name")
        XCTAssertTrue(s.scanString(":", into: nil)); XCTAssertFalse(s.isAtEnd)
    }
    func testPlacesAndMeasuresByTheirOldNames() {
        let i = NSIndexPath(row: 3, section: 2)
        XCTAssertEqual(i.row, 3); XCTAssertEqual(i.section, 2); XCTAssertEqual(i as IndexPath, IndexPath(item: 3, section: 2))
        XCTAssertEqual(CGRectMake(1, 2, 3, 4), CGRect(x: 1, y: 2, width: 3, height: 4))
        XCTAssertTrue(CGPointMake(1, 2).equalTo(CGPoint(x: 1, y: 2))); XCTAssertEqual(CGSizeMake(5, 6).height, 6)
    }
    /// A value by its name becomes what the variable is.
    func testANumberByItsNameIsCut() {
        final class Kinds: NSObject { @objc var real: CGFloat = 0, whole = 0, small: Int16 = 0, on = false, any: NSNumber? }
        let k = Kinds()
        k.setValue(7, forKey: "real"); XCTAssertEqual(k.real, 7)
        k.setValue(2.5, forKey: "real"); XCTAssertEqual(k.value(forKey: "real") as? Double, 2.5)
        k.setValue(3.9, forKey: "whole"); XCTAssertEqual(k.whole, 3)
        k.setValue(9, forKey: "small"); XCTAssertEqual(k.small, 9)
        k.setValue(1, forKey: "on"); XCTAssertTrue(k.on)
        k.setValue(2.5, forKey: "any"); XCTAssertEqual(k.any, 2.5)
    }
}
