@_spi(Fingers) @_spi(Modules) import UIKit
@_spi(Modules) import QuartzCore
import SwiftUI
import XCTest

/// Pickers that lead somewhere, palettes, and one picker for several values, as Apple's shows them.
@MainActor final class PickTests: XCTestCase {
    private var window: UIWindow!
    override func setUp() async throws { window = .ofThePhone(); window.isHidden = false; window.makeKeyAndVisible() }
    override func tearDown() async throws { Menus.close(); window.isHidden = true; window = nil; Asked.isOn = false }
    private func show(_ v: some View) { window.rootViewController = UIHostingController(rootView: v); window.layoutIfNeeded() }
    private func things() -> [(depth: Int, kind: Kind, label: String, frame: CGRect, name: String, value: String)] { Asked.isOn = true; defer { Asked.isOn = false }; return Asked.tree() }
    private func tap(_ label: String, _ kind: Kind = .button) throws {
        let all = things(), one = try XCTUnwrap(all.first { $0.kind == kind && $0.label.hasPrefix(label) }, "\(all.map(\.label))"), p = CGPoint(x: one.frame.midX, y: one.frame.midY)
        let f = Finger(p, in: window); f.down(); f.up()
    }
    private func open(_ label: String) async throws { try tap(label); await until { Menus.isOpen }; window.layoutIfNeeded() }

    // MARK: Palettes

    private struct Weather: View {
        let effect: PaletteSelectionEffect, told: (Int) -> Void
        @State private var now = 1
        private let signs = ["sun.max", "moon", "cloud", "bolt"]
        var body: some View {
            Menu("Open") {
                Picker("Weather", selection: $now) { ForEach(0..<4) { Label("Sign \($0)", systemImage: signs[$0]).tag($0) } }.pickerStyle(.palette).paletteSelectionEffect(effect)
                Button("Under") {}
            }
            .onChange(of: now) { told(now) }
        }
    }
    /// It stands under its name, what is picked has a ground, and the menu stays when another is picked.
    func testAPaletteOfAPicker() async throws {
        var now = 1
        show(Weather(effect: .automatic) { now = $0 })
        try await open("Open")
        var all = things()
        XCTAssertTrue(all.contains { $0.kind == .staticText && $0.label == "Weather" })
        let signs = all.filter { $0.kind == .button && $0.label.hasPrefix("Sign") }
        XCTAssertEqual(signs.map(\.label), ["Sign 0", "Sign 1", "Sign 2", "Sign 3"])
        XCTAssertEqual(Set(signs.map(\.frame.minY)).count, 1)
        XCTAssertEqual(signs.map(\.name), ["", "", "", ""])
        XCTAssertEqual(all.filter { $0.kind == .other && $0.frame.size == CGSize(width: 38, height: 38) }.count, 1)
        try tap("Sign 2")
        await until { now == 2 }
        XCTAssertEqual(now, 2)
        XCTAssertTrue(Menus.isOpen)
        all = things()
        let ground = try XCTUnwrap(all.first { $0.kind == .other && $0.frame.size == CGSize(width: 38, height: 38) }), third = try XCTUnwrap(all.first { $0.label == "Sign 2" })
        XCTAssertEqual(ground.frame.midX, third.frame.midX, accuracy: 0.5)
    }
    /// Another variant of its symbol says what is picked, or nothing that the system does.
    func testWhatIsPickedOfAPaletteOtherwise() async throws {
        show(Weather(effect: .symbolVariant(.fill)) { _ in })
        try await open("Open")
        XCTAssertEqual(things().filter { $0.kind == .image }.map(\.name), ["sun.max", "moon.fill", "cloud", "bolt"])
        XCTAssertFalse(things().contains { $0.frame.size == CGSize(width: 38, height: 38) })
        Menus.close()
        await until { !things().contains { $0.kind == .image } }
        show(Weather(effect: .custom) { _ in })
        try await open("Open")
        XCTAssertEqual(things().filter { $0.kind == .image }.map(\.name), ["sun.max", "moon", "cloud", "bolt"])
        XCTAssertFalse(things().contains { $0.frame.size == CGSize(width: 38, height: 38) })
    }
    func testAPaletteOutsideOfAMenu() {
        show(Picker("Weather", selection: .constant(1)) { Label("One", systemImage: "star").tag(1); Label("Two", systemImage: "heart").tag(2) }.pickerStyle(.palette))
        let all = things()
        XCTAssertEqual(all.filter { $0.kind == .segmentedControl }.count, 1)
        XCTAssertEqual(all.filter { $0.kind == .button }.map(\.label), ["One", "Two"])
        XCTAssertFalse(all.contains { $0.kind == .image })
    }
    private struct Groups: View {
        @State private var on = [true, false, false]
        private func buttons(_ n: Int) -> some View { ForEach(0..<n, id: \.self) { Button("Do \($0)", systemImage: "star") {} } }
        var body: some View {
            Menu("Open") {
                ControlGroup { ForEach(0..<3, id: \.self) { i in Toggle(isOn: $on[i]) { Label("Flag \(i)", systemImage: "flag") } } }.controlGroupStyle(.palette)
                ControlGroup { buttons(3) }
                ControlGroup("Named") { buttons(2) }.controlGroupStyle(.compactMenu)
                ControlGroup("Further") { buttons(1) }.controlGroupStyle(.menu)
            }
        }
    }
    func testGroupsOfControlsInAMenu() async throws {
        show(Groups())
        try await open("Open")
        let all = things()
        XCTAssertEqual(all.filter { $0.kind == .scrollView }.count, 1)
        XCTAssertEqual(all.filter { $0.label.hasPrefix("Flag") }.map(\.frame.height), [54, 54, 54])
        XCTAssertEqual(all.filter { $0.label.hasPrefix("Do") }.map { ($0.frame.height * 3).rounded() / 3 }.sorted(), [155 / 3, 155 / 3, 77, 77, 77, 77])
        // One in the style of a menu is no menu in a menu: its name stands over it, as that of any other.
        XCTAssertEqual(all.filter { $0.kind == .staticText && ["Named", "Further"].contains($0.label) }.count, 2)
    }
    private struct Bare: View {
        let told: (String) -> Void
        @State private var chosen = "a"
        var body: some View { Picker("Pick", selection: $chosen) { Text("One").tag("a"); Text("Two"); Text("Three").tag("c") }.pickerStyle(.segmented).onChange(of: chosen) { told(chosen) } }
    }
    /// An option without a tag is seen, and is never chosen.
    func testAnOptionWithoutATag() async throws {
        var told: [String] = []
        show(Bare { told.append($0) })
        XCTAssertEqual(things().filter { $0.kind == .button }.map(\.label), ["One", "Two", "Three"])
        try tap("Two")
        try tap("Three")
        await until { !told.isEmpty }
        XCTAssertEqual(told, ["c"])
    }

    // MARK: Several values

    private struct Thing: Identifiable { let id: Int; var taste: String }
    private struct Several: View {
        let style: Int, told: ([String]) -> Void
        @State private var things = [Thing(id: 0, taste: "Mint"), Thing(id: 1, taste: "Mint"), Thing(id: 2, taste: "Vanilla")]
        var body: some View {
            let all = Picker("Taste", sources: $things, selection: \.taste) { ForEach(["Vanilla", "Chocolate", "Mint"], id: \.self) { Text($0) } }
            Form { if style == 0 { all } else if style == 1 { all.pickerStyle(.segmented) } else { all.pickerStyle(.inline) } }.onChange(of: things.map(\.taste)) { told(things.map(\.taste)) }
        }
    }
    /// The first one's value is shown; in the menu there is a sign at each value that one of them has, and a line for all but the first.
    func testSourcesThatDiffer() async throws {
        var now: [String] = []
        show(Several(style: 0) { now = $0 })
        XCTAssertTrue(things().contains { $0.kind == .button && $0.label == "Taste, Mint" })
        try await open("Taste")
        XCTAssertEqual(things().filter { $0.kind == .image }.map(\.name), ["checkmark", "minus"])
        try tap("Chocolate")
        await until { !now.isEmpty }
        XCTAssertEqual(now, ["Chocolate", "Chocolate", "Chocolate"])
        await until { !things().contains { $0.kind == .image } }
        show(Several(style: 2) { _ in })
        XCTAssertFalse(things().contains { $0.kind == .image })
    }
    /// A binding of a list is a list of bindings.
    func testABindingOfAList() {
        var own = [1, 2, 3]
        let all = Binding(get: { own }, set: { own = $0 })
        XCTAssertEqual(all.count, 3)
        XCTAssertEqual(all.map(\.wrappedValue), [1, 2, 3])
        for one in all { one.wrappedValue *= 2 }
        all.last?.wrappedValue = 0
        XCTAssertEqual(own, [2, 4, 0])
        XCTAssertEqual(all.reversed().map(\.wrappedValue), [0, 4, 2])
        XCTAssertEqual(all.dropFirst().first?.wrappedValue, 4)
    }

    // MARK: A screen of its own

    private struct Linked: View {
        let plain: Bool
        @State private var now = 2
        var body: some View {
            NavigationStack {
                if plain { List { picker }.listStyle(.plain).navigationTitle("Order") } else { List { picker }.navigationTitle("Order") }
            }
        }
        private var picker: some View {
            Picker("Flavor", selection: $now) { Section("First") { Text("Vanilla").tag(1); Text("Chocolate").tag(2) }; Section { Text("Mint").tag(3) } footer: { Text("A note") } }.pickerStyle(.navigationLink).tint(.red)
        }
    }
    func testAPickerThatLeadsToAScreen() async throws {
        for plain in [false, true] {
            show(Linked(plain: plain))
            let link = try XCTUnwrap(things().first { $0.kind == .button && $0.label == "Flavor" })
            XCTAssertEqual(link.value, "Chocolate")
            XCTAssertFalse(things().contains { $0.kind == .staticText && $0.label == "Chocolate" })
            try tap("Flavor")
            await until { things().contains { $0.label == "A note" } && !things().contains { $0.label == "Order" && $0.kind == .staticText } }
            let all = things()
            XCTAssertTrue(all.contains { $0.kind == .navigationBar && $0.name == "Flavor" }, "\(all.filter { $0.kind == .navigationBar })")
            XCTAssertTrue(all.contains { $0.label == "First" })
            XCTAssertEqual(all.first { $0.kind == .button && $0.label == "Vanilla" }?.frame.width, plain ? 402 : 370)
            try tap("Mint")
            await until { things().contains { $0.kind == .button && $0.label == "Flavor" } }
            XCTAssertEqual(things().first { $0.kind == .button && $0.label == "Flavor" }?.value, "Mint")
        }
    }

    // MARK: A sheet

    private struct Grounded: View {
        var body: some View { Color.yellow.sheet(isPresented: .constant(true)) { Text("In it").presentationBackground(alignment: .topLeading) { Color.green; Text("Ground") } } }
    }
    /// What an app wants behind a sheet fills it, lies over the system's ground, and is heard before what is in it.
    func testAGroundOfTheAppsOwn() async throws {
        show(Grounded())
        await until { window.rootViewController?.presentedViewController != nil && window.rootViewController?.presentedViewController?.transitionCoordinator == nil }
        let all = things().filter { $0.kind == .staticText && $0.label != "0 to buy" }
        XCTAssertEqual(all.map(\.label), ["Ground", "In it"])
        XCTAssertEqual(all.first?.frame.origin, CGPoint(x: 0, y: 62))
        let p = Pixels(UIGraphicsImageRenderer(bounds: window.bounds).image { _ in window.drawHierarchy(in: window.bounds, afterScreenUpdates: true) })
        XCTAssertEqual(p.at(200, 840), p.at(200, 300))
        XCTAssertGreaterThan(p.at(200, 840)[1], 150)
        XCTAssertLessThan(p.at(200, 840)[0], 100)
    }
}

/// A table where there is room for its columns
@MainActor final class WideTableTests: XCTestCase {
    private var window: UIWindow!
    override func setUp() async throws { window = .ofThePhone(); window.isHidden = false; window.makeKeyAndVisible() }
    override func tearDown() async throws { window.isHidden = true; window = nil; Asked.isOn = false }
    private func show(_ v: some View) { window.rootViewController = UIHostingController(rootView: v); window.layoutIfNeeded() }
    private func things() -> [(depth: Int, kind: Kind, label: String, frame: CGRect, name: String, value: String)] { Asked.isOn = true; defer { Asked.isOn = false }; return Asked.tree() }
    private func tap(_ label: String) throws {
        let all = things(), one = try XCTUnwrap(all.first { ($0.kind == .button || $0.kind == .staticText) && $0.label == label }, "\(all.map(\.label))"), f = Finger(CGPoint(x: one.frame.midX, y: one.frame.midY), in: window)
        f.down()
        f.up()
        window.layoutIfNeeded()
    }
    private struct Fruit: Identifiable { let id: Int, name: String, kind: String, weight: Int }
    private struct Fruits: View {
        let heads: Visibility, told: ([String], Int?) -> Void
        @State private var order = [KeyPathComparator(\Fruit.name)]
        @State private var picked: Int?
        @State private var custom = TableColumnCustomization<Fruit>()
        private let fruits = (0..<30).map { Fruit(id: $0, name: "Fruit \($0)", kind: ["Apple", "Pear", "Plum"][$0 % 3], weight: 100 + $0 * 7 % 50) }
        var body: some View {
            Table(fruits, selection: $picked, sortOrder: $order, columnCustomization: $custom) {
                TableColumn("Name", value: \.name)
                TableColumn("Kind", value: \.kind).width(90)
                TableColumn("Weight", value: \.weight) { Text("\($0.weight)") }.width(min: 40, ideal: 60)
                TableColumn("Secret", value: \.name) { _ in Text("None") }.defaultVisibility(.hidden).customizationID("secret")
            }
            .tableColumnHeaders(heads).environment(\.horizontalSizeClass, .regular)
            .onChange(of: order) { told(order.map { "\($0.keyPath == \Fruit.name ? "name" : "kind") \($0.order == .forward ? "up" : "down")" }, picked) }
            .onChange(of: picked) { told([], picked) }
        }
    }
    /// Columns share the room that those of a width of their own leave over; their names stand over the rows.
    func testItsColumns() throws {
        show(Fruits(heads: .automatic) { _, _ in })
        let all = things()
        func frame(_ s: String) -> CGRect? { all.first { $0.kind == .staticText && $0.label == s }?.frame }
        XCTAssertEqual(all.filter { $0.kind == .button }.map(\.label), ["Name", "Kind", "Weight"])
        XCTAssertEqual(all.filter { $0.kind == .button }.map { [$0.frame.minX, $0.frame.width] }, [[24, 124], [156, 90], [254, 124]])
        XCTAssertEqual(all.filter { $0.kind == .image }.map(\.name), ["chevron.up"])
        XCTAssertEqual([frame("Fruit 0")?.minX, frame("Apple")?.minX, frame("100")?.minX], [24, 156, 254])
        XCTAssertEqual(all.filter { $0.kind == .cell }.prefix(2).map(\.frame), [CGRect(x: 0, y: 62, width: 402, height: 40), CGRect(x: 16, y: 102, width: 370, height: 52)])
        XCTAssertFalse(all.contains { $0.label == "Secret" || $0.label == "None" })
        show(Fruits(heads: .hidden) { _, _ in })
        XCTAssertFalse(things().contains { $0.kind == .button })
        XCTAssertEqual(things().first { $0.kind == .cell }?.frame.minY, 62)
    }
    /// A finger on a name puts the rows in its order first, and one more turns that; one on a row chooses it.
    func testItsOrderAndWhatIsChosen() async throws {
        var order: [String] = [], picked: Int?
        show(Fruits(heads: .automatic) { order = $0; picked = $1 })
        try tap("Kind")
        await until { !order.isEmpty }
        XCTAssertEqual(order, ["kind up", "name up"])
        try tap("Kind")
        await until { order.first == "kind down" }
        XCTAssertEqual(order, ["kind down", "name up"])
        XCTAssertEqual(things().filter { $0.kind == .image }.map(\.name), ["chevron.down"])
        try tap("Fruit 3")
        await until { picked != nil }
        XCTAssertEqual(picked, 3)
        window.layoutIfNeeded()
        let p = Pixels(UIGraphicsImageRenderer(bounds: window.bounds).image { _ in window.drawHierarchy(in: window.bounds, afterScreenUpdates: true) }), y = try XCTUnwrap(things().first { $0.label == "Fruit 3" }).frame.midY
        XCTAssertEqual(p.at(230, y), [0, 136, 255, 255])
        XCTAssertEqual(p.at(8, y), [255, 255, 255, 255])
    }
    /// Where there is no room it is a list of its first column.
    func testWithoutRoom() {
        show(Fruits(heads: .automatic) { _, _ in }.environment(\.horizontalSizeClass, .compact))
        XCTAssertTrue(things().contains { $0.kind == .button && $0.label == "Kind" })
        show(Table([Fruit(id: 0, name: "One", kind: "Two", weight: 3)]) { TableColumn("Name") { Text($0.name) }; TableColumn("Kind") { Text($0.kind) } })
        XCTAssertTrue(things().contains { $0.label == "One" })
        XCTAssertFalse(things().contains { $0.label == "Two" || $0.label == "Name" })
    }
}

/// Names that an app may say and that change nothing, or little, on a phone
@MainActor final class SaidTests: XCTestCase {
    private var window: UIWindow!
    override func setUp() async throws { window = .ofThePhone(); window.isHidden = false; window.makeKeyAndVisible() }
    override func tearDown() async throws { window.isHidden = true; window = nil; Asked.isOn = false }
    private func show(_ v: some View) { window.rootViewController = UIHostingController(rootView: v); window.layoutIfNeeded() }
    private func labels(_ k: Kind) -> [String] { Asked.isOn = true; defer { Asked.isOn = false }; return Asked.tree().filter { $0.kind == k }.map(\.label) }
    private struct Items: ToolbarContent {
        let off: Bool
        var body: some ToolbarContent {
            ToolbarItem(id: "one") { Button("One") {} }.hidden(off)
            ToolbarItem(id: "two") { Button("Two") {} }.hidden(false).axisBehavior(.horizontalOnly)
        }
    }
    private struct Own: CustomizableToolbarContent { var body: some CustomizableToolbarContent { ToolbarItem(id: "a") { Button("Three") {} }.contentMarginsRemoved().sharedBackgroundVisibility(.hidden).defaultCustomization().customizationBehavior(.disabled) } }
    func testItemsOfABar() {
        for off in [true, false] {
            show(NavigationStack { Color.white.toolbar { Items(off: off); Own() }.toolbarVerticalBehavior(.disabled).toolbarVerticalCompressionBehavior(.prefersTabBar).contentToolbar(for: .tabViewSidebar) { Button("Side") {} } })
            XCTAssertEqual(labels(.button), off ? ["Two", "Three"] : ["One", "Two", "Three"])
        }
        show(NavigationStack { Color.white.toolbarOverflowMenu { Button("Later") {} } })
        XCTAssertEqual(labels(.button), ["More"])
    }
    func testCornersOfAProxy() {
        var all: [RectangleCornerRadii?] = []
        show(GeometryReader { g in let _ = all = [g.concentricCornerRadii, g.concentricCornerRadii(in: CGRect(x: 0, y: 10, width: 50, height: 50))]; Color.red }.padding(8).frame(width: 200, height: 200).containerShape(.rect(cornerRadius: 30)))
        XCTAssertEqual(all.first??.topLeading, 22)
        XCTAssertEqual(all.last??.topLeading, 12)
        XCTAssertEqual(all.last??.bottomTrailing, 0)
        show(GeometryReader { g in let _ = all = [g.concentricCornerRadii]; Color.red }.containerShape(Ellipse()))
        XCTAssertEqual(all, [nil])
    }
    func testInsetsAtSomeEdges() {
        let c = RectangleCornerInsets(topLeading: CGSize(width: 1, height: 2), topTrailing: CGSize(width: 3, height: 4), bottomLeading: CGSize(width: 5, height: 6), bottomTrailing: CGSize(width: 7, height: 8))
        XCTAssertEqual(EdgeInsets().inset(by: c), EdgeInsets(top: 4, leading: 5, bottom: 8, trailing: 7))
        XCTAssertEqual(EdgeInsets(top: 1, leading: 1, bottom: 1, trailing: 1).inset(by: c, edges: [.top, .trailing]), EdgeInsets(top: 5, leading: 1, bottom: 1, trailing: 8))
    }
    private struct File: Identifiable { let id: String; var files: [File]? }
    func testRowsOfATableThatNobodyMakes() {
        let all = [File(id: "A", files: [File(id: "B")]), File(id: "C")]
        show(Table(of: File.self) { TableColumn("Name") { Text($0.id) } } rows: { Section("All") { ForEach(all) }; OutlineGroup(all, children: \.files) })
        XCTAssertEqual(labels(.staticText).filter { $0 != "0 to buy" }, ["All", "A", "C", "A", "C"])
    }
    private final class Few: UITableViewController {
        let all: [(UITableViewCell) -> Void] = [
            { $0.contentConfiguration = UIHostingConfiguration { Color.red.frame(width: 10, height: 5) } },
            { $0.contentConfiguration = UIHostingConfiguration { Text("Words") } },
            { $0.contentConfiguration = UIHostingConfiguration { Text("Words") }.minSize(height: 0) },
            { $0.contentConfiguration = UIHostingConfiguration { Color.red.frame(width: 10, height: 5) }.margins(.all, 0).minSize(height: 20) }]
        override func tableView(_ t: UITableView, numberOfRowsInSection s: Int) -> Int { all.count }
        override func tableView(_ t: UITableView, cellForRowAt i: IndexPath) -> UITableViewCell { let c = UITableViewCell(); all[i.row](c); return c }
    }
    /// The numbers are those of an iPhone: a row is 52 high and a line at least, unless it is said how high, and its line begins where its words do.
    func testWhatACellHostsKeepsItsMargins() {
        let few = Few()
        window.rootViewController = few
        window.layoutIfNeeded()
        XCTAssertEqual(few.tableView.visibleCells.map { ($0.frame.height * 100).rounded() / 100 }, [53, 53, 51.33, 21])
        XCTAssertEqual(UIHostingConfiguration { Color.red.frame(width: 10, height: 5) }.makeContentView().sizeThatFits(CGSize(width: 200, height: 200)), CGSize(width: 26, height: 21))
    }
    func testAPinnedTabStaysInTheRow() {
        show(TabView { ForEach(1..<7) { i in Tab("Tab \(i)", systemImage: "star") { Text("Page \(i)") }.tabPlacement(i == 1 ? .pinned : .automatic) } })
        XCTAssertEqual(labels(.button), ["Tab 2", "Tab 3", "Tab 4", "Tab 1", "More"])
        show(TabView { ForEach(1..<7) { i in Tab("Tab \(i)", systemImage: "star") { Text("Page \(i)") }.tabPlacement(i > 4 ? .pinned : .sidebarOnly) } })
        XCTAssertEqual(labels(.button), ["Tab 1", "Tab 2", "Tab 5", "Tab 6", "More"])
    }
    func testWhatAPhoneDoesntFeel() {
        XCTAssertEqual(SensoryFeedback.selection(.default), .selection)
        XCTAssertNotEqual(SensoryFeedback.selection(.on), .selection)
        XCTAssertNotEqual(SensoryFeedback.press(.slider), .release(.slider))
        XCTAssertEqual(TupleContent(("a", 1)).content.1, 1)
    }
}
