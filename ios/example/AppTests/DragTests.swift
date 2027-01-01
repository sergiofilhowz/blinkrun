@_spi(Fingers) @_spi(Modules) import UIKit
import SwiftUI
import UniformTypeIdentifiers
import XCTest
@testable import App

/// What a finger takes up by a long press, carries over other views and lets go: who is told what, and what arrives.
@MainActor final class DragTests: XCTestCase {
    private var window: UIWindow!
    private var said: [String] = []
    override func setUp() async throws { window = UIWindow(frame: UIScreen.main.bounds); said = [] }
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
        XCTAssertEqual(said.prefix(2), ["copies in", "copies gets 1"])
        said = []
        carry(CGPoint(x: 200, y: 50), CGPoint(x: 200, y: 250))
        XCTAssertEqual(said, ["copies in", "copies out", "forbids in", "forbids out"])
        said = []
        carry(CGPoint(x: 200, y: 50), CGPoint(x: 200, y: 350))
        XCTAssertEqual(said, ["copies in", "copies out", "forbids in", "forbids out"])
    }

    private final class Ends: NSObject, UIDragInteractionDelegate, UIDropInteractionDelegate {
        var said: [String] = [], words: [String] = []
        func dragInteraction(_ i: UIDragInteraction, itemsForBeginning s: any UIDragSession) -> [UIDragItem] { said.append("asked"); return [UIDragItem(itemProvider: NSItemProvider(object: "from UIKit" as NSString))] }
        func dragInteraction(_ i: UIDragInteraction, sessionWillBegin s: any UIDragSession) { said.append("begins") }
        func dragInteraction(_ i: UIDragInteraction, session s: any UIDragSession, didEndWith o: UIDropOperation) { said.append("ended \(o.rawValue)") }
        func dropInteraction(_ i: UIDropInteraction, canHandle s: any UIDropSession) -> Bool { s.canLoadObjects(ofClass: NSString.self) }
        func dropInteraction(_ i: UIDropInteraction, sessionDidEnter s: any UIDropSession) { said.append("enters") }
        func dropInteraction(_ i: UIDropInteraction, sessionDidUpdate s: any UIDropSession) -> UIDropProposal { UIDropProposal(operation: .copy) }
        func dropInteraction(_ i: UIDropInteraction, performDrop s: any UIDropSession) { said.append("drops at \(Int(s.location(in: i.view!).y))"); _ = s.loadObjects(ofClass: NSString.self) { all in self.words = all.map { $0 as String } } }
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
