@_spi(Fingers) @_spi(Modules) import UIKit
import SwiftUI
import UniformTypeIdentifiers
import XCTest
@testable import App

/// What a finger takes up by a long press, carries over other views and lets go: who is told what, and what arrives.
@MainActor final class DragTests: XCTestCase {
    private var window: UIWindow!
    private var said: [String] = []
    override func setUp() async throws { window = .ofThePhone(); said = [] }
    override func tearDown() async throws { window.isHidden = true }
    private func wait(_ t: TimeInterval) { RunLoop.main.run(until: Date(timeIntervalSinceNow: t)) }
    private func show(_ v: some View) {
        window.rootViewController = UIHostingController(rootView: v.ignoresSafeArea())
        window.makeKeyAndVisible()
        window.layoutIfNeeded()
    }
    /// A finger that stays for long enough, goes through these places and lets go at the last.
    private func carry(_ from: CGPoint, _ to: CGPoint...) {
        let f = Finger(from, in: window)
        f.down()
        wait(0.7)
        var at = from
        for p in to {
            for i in 1...8 { f.move(to: CGPoint(x: at.x + (p.x - at.x) * CGFloat(i) / 8, y: at.y + (p.y - at.y) * CGFloat(i) / 8)); wait(0.01) }
            at = p
        }
        f.up()
        wait(0.1)
    }
    /// One over the other, each 100 points high from the top of the window.
    private func column(@ViewBuilder _ v: () -> some View) -> some View { VStack(spacing: 0) { v(); Spacer(minLength: 0) }.frame(width: 402, height: 874) }
    private func row(_ c: Color) -> some View { c.frame(width: 402, height: 100) }

    func testAStringIsLetGoOverWhatTakesStrings() {
        show(column {
            row(.red).draggable("a word")
            row(.green).dropDestination(for: URL.self) { _, _ in self.said.append("links"); return true } isTargeted: { self.said.append("links \($0)") }
            row(.blue).dropDestination(for: String.self) { all, at in self.said.append("\(all) at \(Int(at.x)),\(Int(at.y))"); return true } isTargeted: { self.said.append("near \($0)") }
        })
        carry(CGPoint(x: 200, y: 50), CGPoint(x: 120, y: 230))
        XCTAssertEqual(said, ["near true", "near false", "[\"a word\"] at 120,30"])
    }
    func testWhatIsLetGoOverNobodyArrivesNowhere() {
        show(column {
            row(.red).onDrag { self.said.append("taken"); return NSItemProvider(object: "x" as NSString) }
            row(.blue).onDrop(of: [.text], isTargeted: Binding(get: { false }, set: { self.said.append("near \($0)") })) { all in self.said.append("gets"); return true }
        })
        carry(CGPoint(x: 200, y: 50), CGPoint(x: 200, y: 150), CGPoint(x: 200, y: 600))
        XCTAssertEqual(said, ["taken", "near true", "near false"])
        // Without a long press nothing is taken.
        said = []
        let f = Finger(CGPoint(x: 200, y: 50), in: window)
        f.down(); f.move(to: CGPoint(x: 200, y: 150)); wait(0.7); f.up()
        XCTAssertEqual(said, [])
    }
    private struct Judge: DropDelegate {
        let name: String, says: DropProposal?, takes: Bool, say: (String) -> Void
        func validateDrop(info: DropInfo) -> Bool { takes }
        func dropEntered(info: DropInfo) { say("\(name) in") }
        func dropUpdated(info: DropInfo) -> DropProposal? { says }
        func dropExited(info: DropInfo) { say("\(name) out") }
        func performDrop(info: DropInfo) -> Bool { say("\(name) gets \(info.itemProviders(for: [.text]).count)"); return true }
    }
    func testADelegateSaysWhetherItTakesIt() {
        func judge(_ n: String, _ p: DropOperation?, takes: Bool = true) -> Judge { Judge(name: n, says: p.map { DropProposal(operation: $0) }, takes: takes) { self.said.append($0) } }
        show(column {
            row(.red).draggable("x")
            row(.blue).onDrop(of: [.text], delegate: judge("copies", .copy))
            row(.green).onDrop(of: [.text], delegate: judge("forbids", .forbidden))
            row(.yellow).onDrop(of: [.text], delegate: judge("refuses", nil, takes: false))
        })
        carry(CGPoint(x: 200, y: 50), CGPoint(x: 200, y: 150))
        XCTAssertEqual(said, ["copies in", "copies gets 1"])
        said = []
        // Who wouldn't have it isn't told that it left.
        carry(CGPoint(x: 200, y: 50), CGPoint(x: 200, y: 250))
        XCTAssertEqual(said, ["copies in", "copies out", "forbids in"])
        said = []
        carry(CGPoint(x: 200, y: 50), CGPoint(x: 200, y: 350))
        XCTAssertEqual(said, ["copies in", "copies out", "forbids in", "forbids out"])
    }

    /// It is asked what it would do with every picture, and whether it would at all for as long as it says no.
    func testWhatIsUnderAFingerAtRestIsAskedAgain() {
        @MainActor final class Asked { var takes = false, asked = 0, over = 0, gets = 0 }
        struct Slow: DropDelegate {
            let a: Asked
            func validateDrop(info: DropInfo) -> Bool { a.asked += 1; return a.takes }
            func dropUpdated(info: DropInfo) -> DropProposal? { a.over += 1; return DropProposal(operation: .move) }
            func performDrop(info: DropInfo) -> Bool { a.gets += 1; return true }
        }
        let a = Asked()
        show(column { row(.red).draggable("x"); row(.blue).onDrop(of: [.text], delegate: Slow(a: a)) })
        let f = Finger(CGPoint(x: 200, y: 50), in: window)
        f.down(); wait(0.7); f.move(to: CGPoint(x: 200, y: 150)); wait(0.3)
        XCTAssertGreaterThan(a.asked, 5)
        XCTAssertEqual(a.over, 0)
        let asked = a.asked
        a.takes = true
        wait(0.3)
        XCTAssertLessThan(a.asked, asked + 3)
        XCTAssertGreaterThan(a.over, 5)
        f.up()
        XCTAssertEqual(a.gets, 1)
    }
    /// A row of a list can be taken up, and takes nothing.
    func testAWholeRowTakesNothing() {
        show(List {
            Text("gives").frame(height: 60).draggable("x")
            Text("takes").frame(height: 60).dropDestination(for: String.self) { _, _ in self.said.append("row"); return true } isTargeted: { self.said.append("near \($0)") }
            HStack { Text("part").frame(width: 300, height: 60).dropDestination(for: String.self) { all, _ in self.said += all; return true } }
        }.listStyle(.plain))
        carry(CGPoint(x: 40, y: 50), CGPoint(x: 40, y: 140))
        XCTAssertEqual(said, [])
    }
    /// A menu opens if the finger stays; if it moves before that, what is under it goes along.
    func testAMenuOpensOrItIsTaken() {
        show(column {
            row(.red).contextMenu { Button("Copy") {} }.draggable("x")
            row(.blue).dropDestination(for: String.self) { all, _ in self.said += all; return true }
        })
        func words(_ v: UIView) -> [String] { ((v as? UILabel)?.text.map { [$0] } ?? []) + v.subviews.flatMap(words) }
        let f = Finger(CGPoint(x: 200, y: 50), in: window)
        f.down(); wait(0.7); f.move(to: CGPoint(x: 200, y: 150)); wait(0.6); f.up(); wait(0.1)
        XCTAssertEqual(said, ["x"])
        XCTAssertNil(Dragging.now)
        said = []
        let g = Finger(CGPoint(x: 200, y: 50), in: window)
        g.down(); wait(1.4)
        XCTAssertNil(Dragging.now)
        g.move(to: CGPoint(x: 200, y: 150)); wait(0.1); g.up(); wait(0.1)
        XCTAssertEqual(said, [])
    }
    /// Words go into a field where they are let go, apart from those beside them.
    func testWordsGoIntoAField() {
        @MainActor @Observable final class Words { var line = "some words"; var more = "some more words" }
        struct Fields: View {
            @State var w: Words
            var body: some View { VStack(spacing: 0) { Color.red.frame(height: 100).draggable("one"); TextField("", text: $w.line).frame(height: 100); TextEditor(text: $w.more).frame(height: 100); Spacer() } }
        }
        let w = Words()
        show(Fields(w: w))
        carry(CGPoint(x: 200, y: 50), CGPoint(x: 380, y: 150))
        wait(0.2)
        XCTAssertEqual(w.line, "some words one")
        carry(CGPoint(x: 200, y: 50), CGPoint(x: 1, y: 215))
        wait(0.2)
        XCTAssertEqual(w.more, "one some more words")
        // Dropped within one word it parts it in two.
        w.line = "some words"
        wait(0.1)
        carry(CGPoint(x: 200, y: 50), CGPoint(x: 36, y: 150))
        wait(0.2)
        XCTAssertEqual(w.line, "som one e words")
        func has(_ v: UIView) -> Bool { v.isFirstResponder || v.subviews.contains(where: has) }
        XCTAssertFalse(has(window))
    }
    private final class Words: NSObject, UITextDragDelegate, UITextDropDelegate {
        var said: [String] = [], gives = true
        func textDraggableView(_ v: UIView & UITextDraggable, itemsForDrag r: any UITextDragRequest) -> [UIDragItem] { said.append("gives \(r.isSelected)"); return gives ? r.suggestedItems : [] }
        func textDraggableView(_ v: UIView & UITextDraggable, dragSessionWillBegin: any UIDragSession) { said.append("begins") }
        func textDraggableView(_ v: UIView & UITextDraggable, dragSessionDidEnd: any UIDragSession, with o: UIDropOperation) { said.append("ends \(o.rawValue)") }
        func textDroppableView(_ v: UIView & UITextDroppable, willPerformDrop r: any UITextDropRequest) { said.append("gets \(r.isSameView)") }
    }
    /// Chosen words that a finger holds in their middle are carried, and their text has the keyboard no more. Near an end the finger has that.
    func testChosenWordsAreCarried() {
        let c = UIViewController(), from = UITextView(frame: CGRect(x: 16, y: 80, width: 370, height: 60)), to = UITextField(frame: CGRect(x: 16, y: 300, width: 370, height: 34)), ear = Words()
        (from.text, from.font, from.textDragDelegate, from.textDropDelegate) = ("some more words", .systemFont(ofSize: 17), ear, ear)
        (to.text, to.font, to.textDropDelegate) = ("here", .systemFont(ofSize: 17), ear)
        [from, to].forEach(c.view.addSubview)
        window.rootViewController = c
        window.makeKeyAndVisible()
        window.layoutIfNeeded()
        func choose(_ r: NSRange) { from.becomeFirstResponder(); from.selectedRange = r }
        choose(NSRange(location: 0, length: 15))
        carry(CGPoint(x: 90, y: 98), CGPoint(x: 300, y: 317))
        wait(0.6)
        XCTAssertEqual(to.text, "here some more words")
        XCTAssertEqual(from.text, "some more words")
        XCTAssertFalse(from.isFirstResponder || to.isFirstResponder)
        XCTAssertEqual(ear.said, ["gives true", "begins", "gets false", "ends 2"])
        // Nobody has it.
        ear.said = []
        choose(NSRange(location: 0, length: 15))
        carry(CGPoint(x: 90, y: 98), CGPoint(x: 200, y: 600))
        wait(0.6)
        XCTAssertEqual(ear.said, ["gives true", "begins", "ends 0"])
        // Held at rest, the words stay chosen.
        choose(NSRange(location: 0, length: 15))
        carry(CGPoint(x: 90, y: 98))
        XCTAssertTrue(from.isFirstResponder)
        XCTAssertEqual(from.selectedRange, NSRange(location: 0, length: 15))
        // The app gives nothing: the finger has the caret, as where nothing is chosen.
        (ear.said, ear.gives) = ([], false)
        carry(CGPoint(x: 90, y: 98), CGPoint(x: 300, y: 98))
        XCTAssertEqual(ear.said, ["gives true"])
        XCTAssertEqual(from.selectedRange, NSRange(location: 15, length: 0))
        ear.said = []
        choose(NSRange(location: 0, length: 15))
        // Next to the end that is at 157.
        carry(CGPoint(x: 150, y: 98), CGPoint(x: 100, y: 98))
        XCTAssertEqual(from.selectedRange.location, 0)
        XCTAssertEqual(from.selectedRange.length, 9)
        XCTAssertEqual(ear.said, [])
    }
    private final class Heard: NSObject, UITextViewDelegate, UITextDragDelegate, UITextDropDelegate {
        let name: String, log: (String) -> Void
        init(_ n: String, _ l: @escaping (String) -> Void) { (name, log) = (n, l) }
        func textViewDidChange(_ v: UITextView) { log("\(name) changed") }
        func textViewDidChangeSelection(_ v: UITextView) { log("\(name) has \(v.selectedRange.location)+\(v.selectedRange.length)") }
        func textViewDidBeginEditing(_ v: UITextView) { log("\(name) begins") }
        func textViewDidEndEditing(_ v: UITextView) { log("\(name) ends") }
        func textDraggableView(_ v: UIView & UITextDraggable, dragSessionWillBegin: any UIDragSession) { log("\(name) drag begins") }
        func textDraggableView(_ v: UIView & UITextDraggable, dragSessionDidEnd: any UIDragSession, with o: UIDropOperation) { log("\(name) drag ends \(o.rawValue)") }
        func textDroppableView(_ v: UIView & UITextDroppable, willPerformDrop r: any UITextDropRequest) { log("\(name) gets") }
        func textDroppableView(_ v: UIView & UITextDroppable, dropSessionDidEnter: any UIDropSession) { log("\(name) entered") }
        func textDroppableView(_ v: UIView & UITextDroppable, dropSessionDidExit: any UIDropSession) { log("\(name) left") }
        func textDroppableView(_ v: UIView & UITextDroppable, dropSessionDidEnd: any UIDropSession) { log("\(name) drop ends") }
    }
    /// As seen on Apple's simulator (iOS 27.2), but for a text that is entered twice there as the words are taken up in it.
    func testATextHearsOfTheWordsThatAreCarried() {
        let c = UIViewController(), text = UITextView(frame: CGRect(x: 16, y: 80, width: 370, height: 110)), fixed = UITextView(frame: CGRect(x: 16, y: 300, width: 370, height: 40))
        var said: [String] = [], keys = 0
        let (one, other) = (Heard("text") { said.append($0) }, Heard("fixed") { said.append($0) })
        (text.text, text.font, text.delegate, text.textDragDelegate, text.textDropDelegate) = ("The quick brown fox jumps over the lazy dog and sleeps in the shade", .systemFont(ofSize: 17), one, one, one)
        (fixed.text, fixed.font, fixed.isEditable, fixed.delegate, fixed.textDragDelegate) = ("Only to be read", .systemFont(ofSize: 17), false, other, other)
        [text, fixed].forEach(c.view.addSubview)
        window.rootViewController = c
        window.makeKeyAndVisible()
        window.layoutIfNeeded()
        func x(_ v: UITextView, _ i: Int) -> CGFloat { v.convert(v.caretRect(for: v.position(from: v.beginningOfDocument, offset: i)!), to: nil).midX }
        // To another text, which writes them with a space on both sides and has no keyboard for that.
        fixed.becomeFirstResponder()
        fixed.selectedRange = NSRange(location: 0, length: 15)
        let seen = NotificationCenter.default.addObserver(forName: UIResponder.keyboardWillShowNotification, object: nil, queue: nil) { _ in keys += 1 }
        said = []
        carry(CGPoint(x: x(fixed, 8), y: 318), CGPoint(x: x(text, 23), y: 118))
        wait(0.6)
        XCTAssertEqual(text.text, "The quick brown fox jum Only to be read ps over the lazy dog and sleeps in the shade")
        XCTAssertEqual(said, ["fixed drag begins", "text entered", "text gets", "fixed drag ends 2", "fixed has 0+0", "text begins", "text has 23+0", "text has 40+0", "text changed", "text has 39+0", "text ends", "text drop ends"])
        XCTAssertEqual(keys, 0)
        NotificationCenter.default.removeObserver(seen)
        // To another place of its own: as they are.
        text.text = "The quick brown fox jumps over the lazy dog and sleeps in the shade"
        func choose() { text.becomeFirstResponder(); text.selectedRange = NSRange(location: 10, length: 15); said = [] }
        choose()
        carry(CGPoint(x: x(text, 17), y: 98), CGPoint(x: x(text, 3), y: 118))
        XCTAssertEqual(text.text, "Thebrown fox jumps quick  over the lazy dog and sleeps in the shade")
        XCTAssertEqual(said, ["text ends", "text drag begins", "text entered", "text gets", "text begins", "text ends", "text drag ends 3"])
        wait(0.6)
        XCTAssertEqual(said.suffix(2).first, "text changed")
        XCTAssertEqual(said.last, "text drop ends")
        XCTAssertEqual(text.selectedRange, NSRange(location: 18, length: 0))
        text.undoManager?.undo()
        XCTAssertEqual(text.text, "The quick brown fox jumps over the lazy dog and sleeps in the shade")
        // Over themselves, and where nobody has them.
        choose()
        carry(CGPoint(x: x(text, 17), y: 98), CGPoint(x: x(text, 20), y: 118))
        wait(0.6)
        XCTAssertEqual(said, ["text ends", "text drag begins", "text entered", "text gets", "text begins", "text ends", "text drag ends 3", "text has 25+0", "text drop ends"])
        choose()
        carry(CGPoint(x: x(text, 17), y: 98), CGPoint(x: 200, y: 600))
        XCTAssertEqual(said, ["text ends", "text drag begins", "text entered", "text left", "text has 0+0", "text drop ends"])
        wait(0.6)
        XCTAssertEqual(said.suffix(2), ["text has 10+15", "text drag ends 0"])
        XCTAssertFalse(text.isFirstResponder)
    }
    /// A handle that goes along with the finger tells the app once, as it is let go.
    func testAHandleTellsWhenItIsLetGo() {
        let c = UIViewController(), text = UITextView(frame: CGRect(x: 16, y: 80, width: 370, height: 110))
        var said: [String] = []
        let ear = Heard("text") { said.append($0) }
        (text.text, text.font, text.delegate) = ("The quick brown fox jumps over the lazy dog", .systemFont(ofSize: 17), ear)
        c.view.addSubview(text)
        window.rootViewController = c
        window.makeKeyAndVisible()
        window.layoutIfNeeded()
        text.becomeFirstResponder()
        text.selectedRange = NSRange(location: 10, length: 5)
        func end(_ i: Int) -> CGPoint { let r = text.caretRect(for: text.position(from: text.beginningOfDocument, offset: i)!); return text.convert(CGPoint(x: r.midX, y: r.maxY + 4), to: nil) }
        said = []
        let f = Finger(end(15), in: window)
        f.down()
        for i in 16...25 { f.move(to: end(i)) }
        XCTAssertEqual(text.selectedRange, NSRange(location: 10, length: 15))
        XCTAssertEqual(said, [])
        f.up()
        XCTAssertEqual(said, ["text has 10+15"])
    }
    /// What goes with the finger: as it was, larger, with a sign of what would become of it.
    private func px(_ x: CGFloat, _ y: CGFloat) -> [Int] {
        let i = UIScreen.main.picture().cgImage!, c = CGContext(data: nil, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        c.draw(i.cropping(to: CGRect(x: (x * 3).rounded(.down), y: (y * 3).rounded(.down), width: 1, height: 1))!, in: CGRect(x: 0, y: 0, width: 1, height: 1))
        return (0..<3).map { Int(c.data!.load(fromByteOffset: $0, as: UInt8.self)) }
    }
    func testThePictureGoesWithTheFinger() {
        show(column { row(.clear); Color(red: 1, green: 0, blue: 0).frame(width: 100, height: 50).draggable("x"); Color.white.frame(width: 402, height: 250); row(.white).dropDestination(for: String.self) { _, _ in true } }.background(.white))
        let f = Finger(CGPoint(x: 201, y: 125), in: window)
        f.down(); wait(1.2)
        XCTAssertEqual(px(201 + 53, 125), [255, 0, 0])
        XCTAssertNotEqual(px(201 + 57, 125), [255, 0, 0])
        f.move(to: CGPoint(x: 201, y: 250)); wait(0.6)
        // Four fifths of it over white, and what it was taken from stays.
        XCTAssertEqual(Double(px(201, 250)[1]), 51, accuracy: 1)
        XCTAssertEqual(px(201, 125), [255, 0, 0])
        XCTAssertNotEqual(px(201 + 55 + 6, 250 - 27.5), [52, 199, 89])
        f.move(to: CGPoint(x: 201, y: 430)); wait(0.8)
        XCTAssertEqual(px(201 + 55 + 6, 430 - 27.5 + 6), [52, 199, 89])
        f.up(); wait(1)
        XCTAssertEqual(px(201, 430), [255, 255, 255])
    }

    private final class Ends: NSObject, UIDragInteractionDelegate, UIDropInteractionDelegate {
        var said: [String] = [], words: [String] = [], seen: UITargetedDragPreview?
        func dragInteraction(_ i: UIDragInteraction, previewForLifting: UIDragItem, session: any UIDragSession) -> UITargetedDragPreview? { seen }
        func dragInteraction(_ i: UIDragInteraction, itemsForBeginning s: any UIDragSession) -> [UIDragItem] { said.append("asked"); return [UIDragItem(itemProvider: NSItemProvider(object: "from UIKit" as NSString))] }
        func dragInteraction(_ i: UIDragInteraction, sessionWillBegin s: any UIDragSession) { said.append("begins") }
        func dragInteraction(_ i: UIDragInteraction, session s: any UIDragSession, didEndWith o: UIDropOperation) { said.append("ended \(o.rawValue)") }
        func dropInteraction(_ i: UIDropInteraction, canHandle s: any UIDropSession) -> Bool { s.canLoadObjects(ofClass: NSString.self) }
        func dropInteraction(_ i: UIDropInteraction, sessionDidEnter s: any UIDropSession) { said.append("enters") }
        func dropInteraction(_ i: UIDropInteraction, sessionDidUpdate s: any UIDropSession) -> UIDropProposal { UIDropProposal(operation: .copy) }
        func dropInteraction(_ i: UIDropInteraction, performDrop s: any UIDropSession) { said.append("drops at \(Int(s.location(in: i.view!).y))"); _ = s.loadObjects(ofClass: NSString.self) { all in self.words = all.map { $0 as! String } } }
    }
    func testAViewOfUIKitGivesAndTakes() {
        let ends = Ends(), from = UIView(frame: CGRect(x: 0, y: 0, width: 402, height: 100)), to = UIView(frame: CGRect(x: 0, y: 200, width: 402, height: 100)), c = UIViewController()
        from.addInteraction(UIDragInteraction(delegate: ends))
        to.addInteraction(UIDropInteraction(delegate: ends))
        c.view.addSubview(from); c.view.addSubview(to)
        window.rootViewController = c
        window.makeKeyAndVisible()
        window.layoutIfNeeded()
        carry(CGPoint(x: 200, y: 50), CGPoint(x: 200, y: 240))
        wait(0.1)
        XCTAssertEqual(ends.said.filter { !$0.hasPrefix("ended") }, ["asked", "begins", "enters", "drops at 40"])
        XCTAssertEqual(ends.words, ["from UIKit"])
    }
    /// What is lifted may be a view that is nowhere, at a place that the app says, and turned.
    func testWhatIsLiftedLiesWhereTheAppSays() {
        let ends = Ends(), from = UIView(frame: CGRect(x: 0, y: 100, width: 402, height: 100)), c = UIViewController(), own = UIView(frame: CGRect(x: 0, y: 0, width: 80, height: 20))
        from.addInteraction(UIDragInteraction(delegate: ends))
        own.backgroundColor = UIColor(red: 1, green: 0, blue: 0, alpha: 1)
        c.view.backgroundColor = .white
        c.view.addSubview(from)
        window.rootViewController = c
        window.makeKeyAndVisible()
        window.layoutIfNeeded()
        ends.seen = UITargetedDragPreview(view: own, parameters: UIDragPreviewParameters(), target: UIDragPreviewTarget(container: from, center: CGPoint(x: 100, y: 50), transform: CGAffineTransform(rotationAngle: .pi / 2)))
        let f = Finger(CGPoint(x: 100, y: 150), in: window)
        f.down(); wait(1.2)
        XCTAssertEqual(px(100, 115), [255, 0, 0])
        XCTAssertGreaterThan(px(135, 150)[1], 200)
        f.up(); wait(0.5)
    }
    func testWhatIsCarriedSaysItsTypes() async throws {
        func types(_ t: some Transferable) -> [String] { let p = NSItemProvider(); p.register(t); return p.registeredTypeIdentifiers }
        XCTAssertEqual(types("x"), ["public.utf8-plain-text"])
        XCTAssertEqual(types(URL(string: "https://example.com")!), ["public.url"])
        XCTAssertEqual(types(URL(fileURLWithPath: "/a.txt")), ["public.url", "public.file-url"])
        XCTAssertEqual(types(Data([1])), ["public.data"])
        let p = NSItemProvider(object: "hello" as NSString)
        let word = try await withCheckedThrowingContinuation { c in _ = p.loadTransferable(type: String.self) { c.resume(with: $0) } }
        XCTAssertEqual(word, "hello")
    }
    /// A paste button gives what there is of its types, in their order, and of nothing else.
    func testAPasteButtonGivesWhatIsThere() {
        let board = UIPasteboard.general
        board.items = [[UTType.utf8PlainText.identifier: "one"], [UTType.png.identifier: Data([1, 2, 3])], [UTType.utf8PlainText.identifier: "two"]]
        defer { board.items = [] }
        show(VStack {
            PasteButton(payloadType: String.self) { self.said += $0 }
            PasteButton(supportedContentTypes: [.image]) { self.said.append("\($0.count) of \($0.first?.registeredTypeIdentifiers ?? [])") }
        })
        func all(_ o: NSObject) -> [NSObject] { [o] + (o.accessibilityElements ?? []).compactMap { $0 as? NSObject }.flatMap(all) + ((o as? UIView)?.subviews ?? []).flatMap(all) }
        let buttons = all(window).filter { $0.accessibilityTraits.contains(.button) && $0.accessibilityLabel == "Paste" }
        XCTAssertEqual(buttons.count, 2)
        for b in buttons { _ = b.accessibilityActivate(); wait(0.2) }
        XCTAssertEqual(said, ["one", "two", "1 of [\"public.png\"]"])
    }
}
