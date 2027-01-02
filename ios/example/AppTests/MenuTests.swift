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
    override func tearDown() async throws { tap(CGPoint(x: 5, y: 780)); window.isHidden = true }
    private func tap(_ p: CGPoint) { let f = Finger(p, in: window); f.down(); f.up(); window.layoutIfNeeded() }
    private func open(_ m: UIMenu, at r: CGRect) async {
        (button.menu, button.frame) = (m, r)
        window.layoutIfNeeded()
        tap(CGPoint(x: r.midX, y: r.midY))
        try? await Task.sleep(for: .milliseconds(600))
    }
    private func find(_ k: Kind, _ label: String) -> CGRect? { Asked.tree().last { $0.kind == k && $0.label == label }.map { CGRect(x: ($0.frame.minX * 100).rounded() / 100, y: ($0.frame.minY * 100).rounded() / 100, width: ($0.frame.width * 100).rounded() / 100, height: ($0.frame.height * 100).rounded() / 100) } }
    /// A control may be made with what it does, and a button is called by that.
    func testControlsAreMadeWithWhatTheyDo() {
        var n = 0
        let b = UIButton(frame: CGRect(x: 1, y: 2, width: 30, height: 40), primaryAction: act("Go", "star") { n += 1 }), s = UISlider(frame: .zero, primaryAction: act("Slide") { n += 10 })
        XCTAssertEqual([b.title(for: .normal), "\(b.image(for: .normal) != nil)", "\(b.frame)"], ["Go", "true", "(1.0, 2.0, 30.0, 40.0)"])
        b.sendActions(for: .primaryActionTriggered); s.sendActions(for: .primaryActionTriggered)
        XCTAssertEqual(n, 11)
    }
    private func act(_ t: String, _ s: String? = nil, _ state: UIMenuElement.State = .off, _ f: @escaping () -> Void = {}) -> UIAction { UIAction(title: t, image: s.flatMap { UIImage(systemName: $0) }, state: state) { _ in f() } }

    /// Where more than half of the rows between two lines have a picture, the words of the others stand under those of these.
    func testWordsStandUnderWords() async throws {
        /// Where the first ink of each of these rows is.
        func starts(_ all: [UIMenuElement]) async -> [CGFloat] {
            await open(UIMenu(children: all), at: CGRect(x: 100, y: 300, width: 120, height: 44))
            let p = Pixels(UIGraphicsImageRenderer(bounds: window.bounds).image { _ in window.drawHierarchy(in: window.bounds, afterScreenUpdates: true) })
            let found = ["Hone", "Htwo", "Hthree"].compactMap { find(.button, $0) }.map { r in stride(from: r.minX + 20, to: r.maxX, by: 1 / 3).first { p.at($0, r.midY)[0] < 90 }.map { ($0 - r.minX).rounded() } ?? 0 }
            tap(CGPoint(x: 5, y: 780))
            try? await Task.sleep(for: .milliseconds(500))
            return found
        }
        let few = await starts([act("Hone", "minus"), act("Htwo"), act("Hthree")]), most = await starts([act("Hone", "minus"), act("Htwo"), act("Hthree", "minus")])
        XCTAssertEqual(few[1], few[2])
        XCTAssertEqual(most[1], few[1] + 36)
        // Each part of a menu is for itself.
        let parts = await starts([UIMenu(options: .displayInline, children: [act("Hone", "minus")]), UIMenu(options: .displayInline, children: [act("Htwo"), act("Hthree", "minus")])])
        XCTAssertEqual(parts[1], few[1])
    }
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
    /// An item that shows a picture is called by its title, if it has one.
    func testAnItemWithAPictureIsCalledByItsTitle() {
        let bar = UINavigationBar(frame: CGRect(x: 0, y: 100, width: 402, height: 54)), one = UINavigationItem(title: "Bar"), dots = UIImage(systemName: "ellipsis")
        one.rightBarButtonItems = [UIBarButtonItem(title: "Words", image: dots), UIBarButtonItem(image: dots, style: .plain, target: nil, action: nil)]
        bar.items = [one]
        window.rootViewController!.view.addSubview(bar)
        defer { bar.removeFromSuperview() }
        window.layoutIfNeeded()
        XCTAssertNotNil(find(.button, "Words"))
        XCTAssertNotNil(find(.button, "More"))
    }
    func testAnAppNamesItsParts() async throws {
        let a = act("One"), b = act("Two"), under = UIAction(title: "Three", subtitle: "lines") { _ in }, item = UIBarButtonItem(title: "Words", menu: nil), says = UIAlertAction(title: "OK", style: .default)
        (a.accessibilityIdentifier, b.accessibilityLabel, b.accessibilityValue) = ("first", "Second", "2")
        (item.accessibilityIdentifier, item.accessibilityLabel, item.accessibilityHint, says.accessibilityIdentifier) = ("item", "Said", "Does it", "ok")
        XCTAssertEqual([a.accessibilityIdentifier, item.accessibilityIdentifier, item.accessibilityLabel, item.accessibilityHint, says.accessibilityIdentifier], ["first", "item", "Said", "Does it", "ok"])
        XCTAssertNil(b.accessibilityIdentifier)
        // An item says what it is called even if nobody told it, a tab too, and an action doesn't.
        let star = UIBarButtonItem(image: UIImage(systemName: "star"), primaryAction: act("")), tab = UITabBarItem(title: "Home", image: nil, tag: 0)
        XCTAssertEqual([star.accessibilityLabel, UIBarButtonItem(title: "Go").accessibilityLabel, tab.accessibilityLabel, a.accessibilityLabel], ["favorite", "Go", "Home", nil])
        XCTAssertTrue(star.isAccessibilityElement && star.accessibilityTraits == .button && !tab.isAccessibilityElement)
        await open(UIMenu(children: [a, b, under]), at: CGRect(x: 100, y: 300, width: 120, height: 44))
        XCTAssertNotNil(find(.button, "Second"))
        XCTAssertNil(find(.button, "Two"))
        XCTAssertNotNil(find(.button, "Three, lines"))
    }
    /// Down from the upper half of the screen and up from the lower one, with its first row at the button; in its middle, or along the side that is farther from the middle of the screen
    func testWhereItOpens() async {
        let few = UIMenu(children: (1...3).map { act("Row \($0)") })
        for (from, first) in [(CGPoint(x: 0, y: 100), CGPoint(x: 8, y: 110)), (CGPoint(x: 140, y: 400), CGPoint(x: 140, y: 410)), (CGPoint(x: 160, y: 460), CGPoint(x: 65, y: 448)), (CGPoint(x: 200, y: 640), CGPoint(x: 10, y: 628)), (CGPoint(x: 342, y: 100), CGPoint(x: 144, y: 110))] {
            await open(few, at: CGRect(origin: from, size: CGSize(width: 60, height: 40)))
            XCTAssertEqual(find(.button, "Row 1")?.origin, first, "from \(from)")
            tap(CGPoint(x: 5, y: 780))
            try? await Task.sleep(for: .milliseconds(500))
        }
        // One that has no room on either side goes as far as the edge, and never gets longer than this.
        await open(UIMenu(children: (1...14).map { act("Row \($0)") }), at: CGRect(x: 100, y: 400, width: 120, height: 30))
        XCTAssertEqual(find(.button, "Row 1")?.minY, 330)
    }
    /// From the lower half its first row is at the button, and it begins at that end. Its title stays at the top, that of a part is over the rows of it.
    func testTallOnesFromBelow() async {
        func rows(_ r: ClosedRange<Int>) -> [UIMenuElement] { r.map { act("Row \($0)") } }
        let from = CGRect(x: 160, y: 610, width: 80, height: 30)
        await open(UIMenu(children: rows(1...14)), at: from)
        XCTAssertEqual(find(.button, "Row 1")?.minY, 588)
        XCTAssertEqual(find(.button, "Row 13")?.minY, 84)
        XCTAssertNil(find(.button, "Row 14"))
        tap(CGPoint(x: 5, y: 780))
        try? await Task.sleep(for: .milliseconds(500))
        await open(UIMenu(title: "Head", children: rows(1...4) + [UIMenu(title: "Part", options: .displayInline, children: rows(5...12))]), at: from)
        XCTAssertEqual(find(.button, "Row 1")?.minY, 588)
        XCTAssertEqual(find(.button, "Row 5")?.minY, 399)
        XCTAssertEqual(find(.staticText, "Head")?.minY, 140)
        XCTAssertNil(find(.staticText, "Part"))
        tap(CGPoint(x: 5, y: 780))
        try? await Task.sleep(for: .milliseconds(500))
    }
    /// A palette, small tiles and words, each right under the one before; what is chosen in them has something behind it.
    func testTilesAndPalettes() async {
        let p = UIMenu(options: [.displayInline, .displayAsPalette], children: [act("a", "star", .on), act("b", "heart"), act("c", "bolt")]), s = UIMenu(options: .displayInline, children: [act("s", "star", .on), act("t", "heart"), act("u", "bolt"), act("v", "trash")])
        s.preferredElementSize = .small
        await open(UIMenu(title: "All", children: [p, s, act("Row", nil, .mixed)]), at: CGRect(x: 171, y: 120, width: 60, height: 40))
        XCTAssertEqual(["a", "b", "c", "s", "v", "Row"].map { find(.button, $0) }, [CGRect(x: 107, y: 160.33, width: 62.67, height: 54), CGRect(x: 169.67, y: 160.33, width: 62.67, height: 54), CGRect(x: 232.33, y: 160.33, width: 62.67, height: 54), CGRect(x: 84, y: 214.33, width: 58.33, height: 51.67), CGRect(x: 259, y: 214.33, width: 59, height: 51.67), CGRect(x: 76, y: 277, width: 250, height: 42)])
        XCTAssertEqual(Asked.tree().filter { $0.kind == .scrollView }.count, 1)
        XCTAssertEqual(find(.image, "remove")?.width, 12.67)
    }
    /// One that goes up is turned over, unless the app says that its order stays.
    func testAnOrderThatStays() async {
        let m = UIMenu(children: (1...12).map { act("Row \($0)") })
        for (fixed, y) in [(false, 530.0), (true, 72.0)] {
            button.preferredMenuElementOrder = fixed ? .fixed : .automatic
            await open(m, at: CGRect(x: 160, y: 430, width: 80, height: 30))
            XCTAssertEqual(find(.button, "Row 1")?.minY, y, "\(fixed)")
            tap(CGPoint(x: 5, y: 780))
            try? await Task.sleep(for: .milliseconds(500))
        }
    }
    /// Few pictures have much room, six are all that is seen at once, and a finger brings the others.
    func testHowWidePalettesAre() async {
        func palette(_ n: Int) -> UIMenu { UIMenu(options: [.displayInline, .displayAsPalette], children: (0..<n).map { act("p\($0)", "star") }) }
        for (n, x, w) in [(1, 138.67, 125), (2, 117.67, 83.33), (3, 107, 62.67), (4, 87.67, 56.67), (5, 94.33, 42.67), (6, 87, 38), (9, 87, 38)] as [(Int, Double, Double)] {
            await open(UIMenu(children: [act("Before"), palette(n), act("Row")]), at: CGRect(x: 171, y: 120, width: 60, height: 40))
            XCTAssertEqual([find(.button, "p0")?.minX, find(.button, "p0")?.width].map { Double($0 ?? 0) }, [x, w], "\(n)")
            XCTAssertEqual(find(.button, "p0").map { $0.minY - (find(.button, "Before")?.maxY ?? 0) }, 10, "\(n)")
            XCTAssertEqual(find(.button, "p8") == nil, true)
            if n == 9 {
                let f = Finger(CGPoint(x: 290, y: 205), in: window)
                f.down(); for i in 1...10 { f.move(to: CGPoint(x: 290 - 20 * i, y: 205)) }; f.up()
                await until { self.find(.button, "p8") != nil }
                XCTAssertNotNil(find(.button, "p8"))
            }
            tap(CGPoint(x: 5, y: 780))
            try? await Task.sleep(for: .milliseconds(500))
        }
    }
    /// Three of the middle size stand in a row, and the others are rows under them.
    func testTilesThatThereIsNoRoomFor() async {
        let m = UIMenu(options: .displayInline, children: (0..<5).map { act("m\($0)", "star", $0 == 0 ? .on : .off) })
        m.preferredElementSize = .medium
        await open(UIMenu(children: [m, act("Row")]), at: CGRect(x: 171, y: 120, width: 60, height: 40))
        XCTAssertEqual(["m0", "m2", "m3", "m4", "Row"].map { find(.button, $0) }, [CGRect(x: 84, y: 120, width: 78, height: 77), CGRect(x: 240, y: 120, width: 78, height: 77), CGRect(x: 76, y: 197, width: 250, height: 42), CGRect(x: 76, y: 239, width: 250, height: 42), CGRect(x: 76, y: 302, width: 250, height: 42)])
    }
    func testAClassOfItemsSaysItItself() {
        final class Named: UIBarButtonItem { override var accessibilityLabel: String? { get { "By itself" } set {} } }
        let bar = UINavigationBar(frame: CGRect(x: 0, y: 60, width: 402, height: 44)), item = UINavigationItem(title: "Here")
        item.rightBarButtonItem = Named(title: "Words", style: .plain, target: nil, action: nil)
        bar.items = [item]
        window.rootViewController!.view.addSubview(bar)
        window.layoutIfNeeded()
        XCTAssertNotNil(find(.button, "By itself"))
        XCTAssertNil(find(.button, "Words"))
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
    /// What opens in the middle of a screen has more room above. The order turns around, but each title stays over what it is the title of.
    private func middle(_ v: some View, _ named: String = "Open", hold: Bool = false) async throws {
        window.rootViewController = UIHostingController(rootView: v)
        window.layoutIfNeeded()
        let r = try XCTUnwrap(find(.button, named)), f = Finger(CGPoint(x: r.midX, y: r.midY), in: window)
        f.down()
        if hold { try await Task.sleep(for: .milliseconds(900)) }
        f.up()
        window.layoutIfNeeded()
        try await Task.sleep(for: .milliseconds(600))
    }
    private func tops(_ k: Kind, _ all: [String]) -> [CGFloat?] { all.map { find(k, $0)?.minY } }
    func testOneThatGoesUp() async throws {
        struct Parts: View {
            @State var pick = 1
            var body: some View {
                Menu("Open") {
                    Section("Header") { Button("One") {}; Button("Two") {} }
                    Picker("Inside", selection: $pick) { Text("Three").tag(3); Text("Four").tag(4) }.pickerStyle(.menu)
                    Button("Last") {}
                }
            }
        }
        try await middle(Parts())
        let y = tops(.button, ["Last", "Inside", "Two", "One"]).compactMap { $0 }, title = try XCTUnwrap(find(.staticText, "Header")?.minY)
        XCTAssertEqual(y.count, 4)
        XCTAssertEqual(y, y.sorted())
        XCTAssertLessThan(title, y[2]); XCTAssertGreaterThan(title, y[1])
        // A picker that looks like a menu is one inside this one, which goes up too.
        tap(CGPoint(x: 200, y: y[1] + 21))
        try await Task.sleep(for: .milliseconds(600))
        XCTAssertNil(find(.button, "Last"))
        let inside = tops(.button, ["Inside", "Four", "Three"]).compactMap { $0 }
        XCTAssertEqual(inside.count, 3)
        XCTAssertEqual(inside, inside.sorted())
    }
    /// What says that the menu is to stay does so, and the menu shows what came of it.
    func testWhatStays() async throws {
        final class Seen { var said: [String] = [] }
        struct Parts: View {
            let seen: Seen
            @State var on = true
            @State var n = 0
            var body: some View {
                Menu("Open") {
                    Button("First") { seen.said.append("first") }.menuActionDismissBehavior(.disabled)
                    Toggle("Third", isOn: $on).menuActionDismissBehavior(.disabled)
                    Stepper("Steps \(n)", value: $n)
                    Button("Second") { seen.said.append("second \(on) \(n)") }
                }
            }
        }
        let seen = Seen()
        try await middle(Parts(seen: seen))
        func press(_ n: String) async throws { let r = try XCTUnwrap(find(.button, n), n); tap(CGPoint(x: r.midX, y: r.midY)); try await Task.sleep(for: .milliseconds(300)) }
        XCTAssertNotNil(find(.image, "selected"))
        try await press("First"); try await press("Third")
        XCTAssertNil(find(.image, "selected"))
        try await press("Increment"); try await press("Increment")
        XCTAssertNotNil(find(.staticText, "Steps 2"))
        try await press("Second")
        try await Task.sleep(for: .milliseconds(500))
        XCTAssertEqual(seen.said, ["first", "second false 2"])
        XCTAssertNil(find(.button, "First"))
    }
    /// What changes while it is open is seen in it, also in the menu that was opened out of it, which stays.
    func testOneThatChangesWhileItIsOpen() async throws {
        @Observable final class Model { var n = 1; var more = false }
        struct Parts: View {
            let model: Model
            var body: some View {
                Menu("Open") {
                    Button("Count \(model.n)") {}
                    Menu("Inside") { Button("Deep \(model.n)") {}; if model.more { Button("Another") {} } }
                }
            }
        }
        let model = Model()
        try await middle(Parts(model: model))
        XCTAssertNotNil(find(.button, "Count 1"))
        model.n = 2
        try await Task.sleep(for: .milliseconds(300))
        XCTAssertNotNil(find(.button, "Count 2"))
        XCTAssertNil(find(.button, "Count 1"))
        let r = try XCTUnwrap(find(.button, "Inside"))
        tap(CGPoint(x: r.midX, y: r.midY))
        try await Task.sleep(for: .milliseconds(600))
        XCTAssertNotNil(find(.button, "Deep 2"))
        (model.n, model.more) = (3, true)
        try await Task.sleep(for: .milliseconds(300))
        XCTAssertNotNil(find(.button, "Deep 3"))
        XCTAssertNotNil(find(.button, "Another"))
    }
    /// A tap does the one thing, a hold opens the menu.
    func testOneWithAnActionOfItsOwn() async throws {
        final class Seen { var said: [String] = [] }
        struct Parts: View { let seen: Seen; var body: some View { Menu("Open") { Button("One") {} } primaryAction: { seen.said.append("primary") } } }
        let seen = Seen()
        try await middle(Parts(seen: seen))
        XCTAssertEqual(seen.said, ["primary"])
        XCTAssertNil(find(.button, "One"))
        try await middle(Parts(seen: seen), hold: true)
        XCTAssertEqual(seen.said, ["primary"])
        XCTAssertNotNil(find(.button, "One"))
    }
    /// A copy does the same, and can be called something else.
    func testAnItemIsCopied() {
        var n = 0
        let one = UIAction(title: "One", attributes: .destructive, state: .on) { _ in n += 1 }, two = one.copy() as! UIAction
        two.title = "Two"
        two.handler(two)
        XCTAssertEqual([one.title, two.title], ["One", "Two"])
        XCTAssertEqual([two.attributes == .destructive, two.state == .on, two.identifier == one.identifier, n == 1], [true, true, true, true])
        let menu = UIMenu(title: "All", options: .displayInline, children: [one]).copy() as! UIMenu
        XCTAssertTrue(menu.title == "All" && menu.options == .displayInline && menu.children.first === one)
        let key = UIKeyCommand(title: "Save", action: #selector(UIResponderStandardEditActions.copy(_:)), input: "s", modifierFlags: .command).copy() as! UIKeyCommand
        XCTAssertEqual([key.title, key.input], ["Save", "s"])
    }
    /// A command always says what it does; one with keys may not, for Swift.
    func testWhatACommandDoes() {
        let does = #selector(UIResponderStandardEditActions.copy(_:)), one = UICommand(title: "One", action: does), keys = UIKeyCommand(title: "Two", action: does, input: "c", modifierFlags: .command)
        func kind<T>(_: T) -> String { "\(T.self)" }
        XCTAssertEqual([kind(one.action), kind(keys.action), kind((keys as UICommand).action)], ["Selector", "Optional<Selector>", "Selector"])
        XCTAssertEqual([one.action, keys.action, (keys as UICommand).action], [does, does, does])
    }
}
