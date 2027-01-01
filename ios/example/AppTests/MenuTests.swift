@_spi(Fingers) @_spi(Modules) import UIKit
import SwiftUI
import XCTest

/// Menus: where they open, what a test finds of them, and what each part is called. The places are Apple's.
@MainActor final class MenuTests: XCTestCase {
    private var window: UIWindow!, button: UIButton!
    override func setUp() async throws {
        window = .ofThePhone()
        window.rootViewController = UIViewController()
        window.makeKeyAndVisible()
        button = UIButton(configuration: .filled())
        button.setTitle("Menu", for: .normal)
        button.showsMenuAsPrimaryAction = true
        window.rootViewController!.view.addSubview(button)
    }
    override func tearDown() async throws { tap(CGPoint(x: 5, y: 870)); window.isHidden = true }
    private func tap(_ p: CGPoint) { let f = Finger(p, in: window); f.down(); f.up(); window.layoutIfNeeded() }
    private func open(_ m: UIMenu, at r: CGRect) async {
        (button.menu, button.frame) = (m, r)
        window.layoutIfNeeded()
        tap(CGPoint(x: r.midX, y: r.midY))
        try? await Task.sleep(for: .milliseconds(600))
    }
    private func find(_ k: Kind, _ label: String) -> CGRect? { Asked.tree().last { $0.kind == k && $0.label == label }.map { CGRect(x: ($0.frame.minX * 100).rounded() / 100, y: ($0.frame.minY * 100).rounded() / 100, width: ($0.frame.width * 100).rounded() / 100, height: ($0.frame.height * 100).rounded() / 100) } }
    private func act(_ t: String, _ s: String? = nil, _ state: UIMenuElement.State = .off, _ f: @escaping () -> Void = {}) -> UIAction { UIAction(title: t, image: s.flatMap { UIImage(systemName: $0) }, state: state) { _ in f() } }

    func testItsPartsAndTheirPlaces() async throws {
        let inner = UIMenu(title: "Inner", image: UIImage(systemName: "folder"), children: [act("Deep", "doc.on.doc")])
        await open(UIMenu(title: "Title", children: [act("Star", "star"), act("Gear", "gear", .on), inner]), at: CGRect(x: 100, y: 300, width: 120, height: 44))
        XCTAssertEqual(find(.staticText, "Title"), CGRect(x: 143, y: 320, width: 167, height: 15.67))
        XCTAssertEqual(find(.button, "Star"), CGRect(x: 100, y: 350.33, width: 250, height: 42))
        XCTAssertEqual(find(.image, "favorite"), CGRect(x: 144, y: 360.33, width: 22, height: 20.67))
        XCTAssertEqual(find(.image, "selected"), CGRect(x: 121, y: 407.33, width: 13.33, height: 12.33))
        // What it came from, and what is behind it, is still there for who looks for it.
        XCTAssertEqual(find(.button, "Menu"), CGRect(x: 100, y: 300, width: 120, height: 44))
        tap(CGPoint(x: 200, y: 455))
        try await Task.sleep(for: .milliseconds(600))
        XCTAssertEqual(find(.button, "Inner")?.minY ?? 0, 428.3, accuracy: 0.05)
        XCTAssertEqual(find(.button, "Deep")?.minY ?? 0, 490.3, accuracy: 0.05)
        XCTAssertNil(find(.button, "Star"))
    }
    func testAnAppNamesItsParts() async throws {
        let a = act("One"), b = act("Two"), under = UIAction(title: "Three", subtitle: "lines") { _ in }, item = UIBarButtonItem(title: "Words", menu: nil), says = UIAlertAction(title: "OK", style: .default)
        (a.accessibilityIdentifier, b.accessibilityLabel, b.accessibilityValue) = ("first", "Second", "2")
        (item.accessibilityIdentifier, item.accessibilityLabel, item.accessibilityHint, says.accessibilityIdentifier) = ("item", "Said", "Does it", "ok")
        XCTAssertEqual([a.accessibilityIdentifier, item.accessibilityIdentifier, item.accessibilityLabel, item.accessibilityHint, says.accessibilityIdentifier], ["first", "item", "Said", "Does it", "ok"])
        XCTAssertNil(b.accessibilityIdentifier)
        await open(UIMenu(children: [a, b, under]), at: CGRect(x: 100, y: 300, width: 120, height: 44))
        XCTAssertNotNil(find(.button, "Second"))
        XCTAssertNil(find(.button, "Two"))
        XCTAssertNotNil(find(.button, "Three, lines"))
    }
    func testWhereThereIsNoRoom() async {
        // Down where it fits, up where it fits there, with its first row at the button; and where neither does, on the side with more room
        let few = UIMenu(children: (1...4).map { act("Row \($0)") })
        await open(few, at: CGRect(x: 100, y: 700, width: 120, height: 44))
        XCTAssertEqual(find(.button, "Row 1"), CGRect(x: 100, y: 692, width: 250, height: 42))
        XCTAssertEqual(find(.button, "Row 4"), CGRect(x: 100, y: 566, width: 250, height: 42))
        tap(CGPoint(x: 5, y: 870))
        try? await Task.sleep(for: .milliseconds(600))
        let many = UIMenu(children: (1...14).map { act("Row \($0)") })
        await open(many, at: CGRect(x: 100, y: 400, width: 120, height: 30))
        XCTAssertEqual(find(.collectionView, "")?.minY, 320)
        XCTAssertEqual(find(.button, "Row 1")?.minY, 330)
    }
    func testWhatIsChosenHappensOnce() async {
        var said: [String] = []
        await open(UIMenu(children: [act("One") { said.append("one") }, act("Two") { said.append("two") }]), at: CGRect(x: 100, y: 300, width: 120, height: 44))
        tap(CGPoint(x: 200, y: 372))
        XCTAssertEqual(said, ["two"])
        try? await Task.sleep(for: .milliseconds(600))
        XCTAssertNil(find(.button, "Two"))
    }
    func testSwiftUINamesThemByTheirPictures() async throws {
        struct Words: View {
            @State var pick = 1
            var body: some View {
                Menu("Open") {
                    Button {} label: { Label("Star", systemImage: "star") }
                    Button("Plain") {}.accessibilityIdentifier("plain")
                    Picker("Pick", selection: $pick) { Text("First").tag(0); Label("Second", systemImage: "heart").tag(1) }
                }.position(x: 200, y: 200)
            }
        }
        window.rootViewController = UIHostingController(rootView: Words())
        window.layoutIfNeeded()
        tap(CGPoint(x: 200, y: 262))
        try await Task.sleep(for: .milliseconds(600))
        XCTAssertNotNil(find(.button, "Star"))
        XCTAssertNotNil(find(.button, "Second"))
    }
}
