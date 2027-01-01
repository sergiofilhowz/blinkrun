@_spi(Fingers) @_spi(Modules) import UIKit
@_spi(Modules) import SwiftUI
import XCTest
@testable import App

/// Lists that are trees, sections that fold, the cells of a grid, and the views of a view one by one.
@MainActor final class ContainerTests: XCTestCase {
    private var window: UIWindow!
    override func setUp() async throws { window = .ofThePhone() }
    override func tearDown() async throws { window.isHidden = true }
    private func show(_ v: some View) { window.rootViewController = UIHostingController(rootView: v); window.makeKeyAndVisible(); window.layoutIfNeeded() }
    private func read() -> [String: CGRect] {
        var all: [String: CGRect] = [:]
        func look(_ o: NSObject) {
            if let l = o.accessibilityLabel, o.accessibilityFrame.width > 0, all[l] == nil { all[l] = o.accessibilityFrame }
            for one in (o.accessibilityElements ?? []) + ((o as? UIView)?.subviews ?? []) { if let one = one as? NSObject { look(one) } }
        }
        window.layoutIfNeeded()
        look(window)
        return all
    }
    private func words() -> [String] { read().sorted { ($0.value.minY, $0.value.minX) < ($1.value.minY, $1.value.minX) }.map(\.key) }
    private func tap(_ s: String, line: UInt = #line) async throws {
        let r = try XCTUnwrap(read()[s], "no \(s) in \(words())", line: line), f = Finger(CGPoint(x: r.midX, y: r.midY), in: window)
        f.down(); f.up()
        try await Task.sleep(for: .milliseconds(700))
    }

    struct Thing: Identifiable { let id: String; var inner: [Thing]? }
    private let things = [Thing(id: "Fruit", inner: [Thing(id: "Apple"), Thing(id: "Citrus", inner: [Thing(id: "Lemon")])]), Thing(id: "Bread")]
    func testATreeOpensWhereAFingerIs() async throws {
        show(List(things, children: \.inner) { Text($0.id) })
        XCTAssertEqual(words(), ["Fruit", "Bread"])
        try await tap("Fruit")
        XCTAssertEqual(words(), ["Fruit", "Apple", "Citrus", "Bread"])
        try await tap("Citrus")
        XCTAssertEqual(words(), ["Fruit", "Apple", "Citrus", "Lemon", "Bread"])
        let all = read()
        XCTAssertEqual(all["Lemon"]!.minX - all["Citrus"]!.minX, all["Citrus"]!.minX - all["Fruit"]!.minX)
        try await tap("Fruit")
        XCTAssertEqual(words(), ["Fruit", "Bread"])
    }
    func testAnOutlineInASection() async throws {
        show(List { Section("All") { OutlineGroup(things, children: \.inner) { Text($0.id) } }; OutlineGroup(Thing(id: "One", inner: []), children: \.inner) { Text($0.id) } })
        XCTAssertEqual(words(), ["All", "Fruit", "Bread", "One"])
        try await tap("Fruit")
        XCTAssertEqual(words(), ["All", "Fruit", "Apple", "Citrus", "Bread", "One"])
    }
    @Observable final class Folds { var first = true; var second = false }
    private struct Folding: View {
        @Bindable var folds: Folds
        var body: some View { List { Section("First", isExpanded: $folds.first) { Text("A") }; Section(isExpanded: $folds.second) { Text("B") } header: { Text("Second") } } }
    }
    func testASectionFolds() async throws {
        let folds = Folds()
        show(Folding(folds: folds))
        XCTAssertEqual(words(), ["First", "A", "Second"])
        folds.second = true; folds.first = false
        try await Task.sleep(for: .milliseconds(700))
        XCTAssertEqual(words(), ["First", "Second", "B"])
        // In a sidebar a finger on the header does it.
        show(Folding(folds: folds).listStyle(.sidebar))
        try await tap("First")
        XCTAssertTrue(folds.first)
        XCTAssertEqual(words(), ["First", "A", "Second", "B"])
    }
    func testTheRoomBetweenSections() {
        func gap(_ v: some View) -> CGFloat { show(v); let all = read(); return all["B"]!.minY - all["A"]!.minY }
        func list(_ a: some View) -> some View { List { Section { Text("A") }; a } }
        let b = Section { Text("B") }, usual = gap(list(b))
        XCTAssertEqual(gap(list(b).listSectionSpacing(0)), usual - 35, accuracy: 0.5)
        XCTAssertEqual(gap(list(b).listSectionSpacing(60)), usual + 25, accuracy: 0.5)
        XCTAssertEqual(gap(list(b.listSectionSpacing(5))), usual - 30, accuracy: 0.5)
        // One that says nothing takes what the other says; of two that differ each gives half of its own, as Apple's do.
        XCTAssertEqual(gap(list(b.listSectionSpacing(90))), usual + 55, accuracy: 0.5)
        XCTAssertEqual(gap(List { Section { Text("A") }.listSectionSpacing(.compact); b.listSectionSpacing(60) }), usual + 1, accuracy: 0.5)
    }
    /// What needs more room than a row has goes out at both of its sides, and the list stays as wide as it is.
    func testARowThatIsTooNarrowForWhatIsInIt() {
        show(List { HStack(spacing: 0) { box("left", 200); box("right", 250) }; Text("A") })
        let all = read()
        XCTAssertEqual(all["left"]!.minX, window.bounds.midX - 225, accuracy: 0.5)
        XCTAssertEqual(all["right"]!.maxX, window.bounds.midX + 225, accuracy: 0.5)
        XCTAssertEqual(all["A"]!.minX, 36, accuracy: 0.5)
    }
    func testWhatIsSaidOfASectionIsSaidOfItsRows() {
        show(List { Section { Text("A"); Text("B").listRowInsets(.leading, 50) }.listRowInsets(EdgeInsets(top: 0, leading: 30, bottom: 0, trailing: 0)); Text("C") })
        let all = read()
        XCTAssertEqual(all["A"]!.minX, 46)
        XCTAssertEqual(all["B"]!.minX, 66)
        XCTAssertEqual(all["C"]!.minX, 36)
    }

    private func box(_ s: String, _ w: CGFloat, _ h: CGFloat = 20) -> some View { Color.red.frame(width: w, height: h).accessibilityElement().accessibilityLabel(s) }
    func testCellsOfAGrid() {
        show(Grid(horizontalSpacing: 10, verticalSpacing: 10) {
            GridRow { box("a", 40); box("b", 60); box("c", 20) }
            GridRow { box("wide", 50).gridCellColumns(2); box("d", 20) }
            Color.blue.frame(height: 1).gridCellUnsizedAxes(.horizontal).accessibilityElement().accessibilityLabel("line")
            GridRow { box("e", 10); box("f", 10, 10).gridCellAnchor(.bottomTrailing); box("g", 10, 40).gridColumnAlignment(.trailing) }
        })
        let all = read(), x = all["a"]!.minX
        XCTAssertEqual(all["b"]!.minX, x + 50)
        XCTAssertEqual(all["wide"]!.midX, x + 55)
        XCTAssertEqual(all["d"]!.minX, x + 120)
        XCTAssertEqual(all["line"]!.width, 140)
        XCTAssertEqual(all["e"]!.midX, x + 20)
        XCTAssertEqual(all["g"]!.maxX, x + 140)
        XCTAssertEqual(all["f"]!.maxX, x + 110)
        XCTAssertEqual(all["f"]!.maxY, all["g"]!.maxY)
    }
    func testACellThatTakesSeveralColumnsMakesThemWider() {
        show(Grid(horizontalSpacing: 10) { GridRow { box("a", 40); box("b", 60) }; GridRow { box("wide", 200).gridCellColumns(2) } })
        XCTAssertEqual(read()["wide"]!.width, 200)
        XCTAssertGreaterThan(read()["b"]!.midX - read()["a"]!.midX, 90)
    }

    private struct Cards<C: View>: View {
        @ViewBuilder var content: C
        var body: some View { VStack { Group(subviews: content) { all in Text("\(all.count) cards"); ForEach(all) { one in HStack { Text("No."); one } } } } }
    }
    private struct Pair: View { var body: some View { Text("P1"); Text("P2") } }
    @Observable final class Count { var n = 2 }
    private struct Counted: View { let count: Count; var body: some View { ForEach(0..<count.n, id: \.self) { Text("E\($0)") } } }
    func testTheViewsOfAViewOneByOne() async throws {
        let count = Count()
        show(Cards { Text("A"); Pair(); Counted(count: count) })
        XCTAssertEqual(words().filter { $0 != "No." }, ["5 cards", "A", "P1", "P2", "E0", "E1"])
        count.n = 3
        try await Task.sleep(for: .milliseconds(100))
        XCTAssertEqual(words().filter { $0 != "No." }, ["6 cards", "A", "P1", "P2", "E0", "E1", "E2"])
        show(VStack { ForEach(subviews: Pair()) { one in one; Text("after " + (one.containerValues.tag(for: Int.self).map { "\($0)" } ?? "none")) } })
        XCTAssertEqual(read().keys.sorted(), ["P1", "P2", "after none"])
    }
    /// One of them has the font of the place where the app puts it, unless it says another itself; and keeps what it keeps as that changes.
    func testTheyHearWhatIsSaidWhereTheyAre() async throws {
        struct Asks: View { let n: String; @Environment(\.font) private var font; @Environment(\.isEnabled) private var on; var body: some View { Text(n + (font == .caption ? " small" : font == .title ? " large" : " usual") + (on ? "" : " off")) } }
        @Observable final class Now { var off = false }
        struct Own: View {
            let now: Now
            var body: some View { ForEach(sections: Group { Section { Asks(n: "A"); Asks(n: "B").font(.title) } header: { Asks(n: "H") } }) { s in s.header; s.content.font(.caption).disabled(now.off) } }
        }
        let now = Now()
        show(VStack { Own(now: now) })
        XCTAssertEqual(words(), ["H usual", "A small", "B large"])
        now.off = true
        try await Task.sleep(for: .milliseconds(100))
        XCTAssertEqual(words(), ["H usual", "A small off", "B large off"])
        now.off = false
        try await Task.sleep(for: .milliseconds(100))
        XCTAssertEqual(words(), ["H usual", "A small", "B large"])
    }
    func testACellOverSeveralColumnsIsWhereTheGridSays() throws {
        show(Grid { GridRow { Text("a"); Text("bbbbbbbb") }; GridRow { Text("wide").gridCellColumns(2) }; GridRow { Text("e").gridColumnAlignment(.leading); Text("f") } })
        let all = read(), wide = try XCTUnwrap(all["wide"]), b = try XCTUnwrap(all["bbbbbbbb"]), a = try XCTUnwrap(all["a"])
        XCTAssertEqual(wide.midX, (a.minX + b.maxX) / 2, accuracy: 0.5)
    }
    func testWhatAViewKeepsGoesWithIt() async throws {
        struct Counter: View { @State private var n = 0; var body: some View { Button("Count \(n)") { n += 1 } } }
        show(Cards { Counter() })
        try await tap("Count 0")
        XCTAssertNotNil(read()["Count 1"])
    }
    func testSectionsOneByOne() {
        struct Own: View {
            var body: some View {
                VStack { ForEach(sections: Group { Text("Loose"); Section("Head") { Text("A"); Text("B").tag(7) }; Section { Text("C") } footer: { Text("Foot") } }) { s in
                    Text("header \(s.header.count) rows \(s.content.count) footer \(s.footer.count)")
                    ForEach(s.content) { one in if one.containerValues.hasTag(7) { Text("seven") } else { one } }
                } }
            }
        }
        show(Own())
        XCTAssertEqual(words(), ["header 0 rows 1 footer 0", "Loose", "header 1 rows 2 footer 0", "A", "seven", "header 0 rows 1 footer 1", "C"])
    }

    // MARK: Who hears first that it came

    @MainActor private final class Heard { var all: [String] = []; func take() -> String { defer { all = [] }; return all.joined(separator: " ") } }
    private struct Says: ViewModifier {
        let s: String, heard: Heard
        func body(content: Content) -> some View { content.onAppear { heard.all.append("a" + s) }.onDisappear { heard.all.append("d" + s) } }
    }
    func testWhatIsAroundAChangingTreeHearsFirst() {
        let heard = Heard()
        func says(_ s: String) -> Says { Says(s: s, heard: heard) }
        func text(_ s: String) -> some View { Text(s).modifier(says(s)) }
        // Of what was made together the last is first. What the outermost of several holds is made after all around it, and further inside what is around others is the last.
        show(VStack { text("A"); text("B") }.modifier(says("P")))
        XCTAssertEqual(heard.take(), "aP aB aA")
        show(VStack { HStack { text("A"); text("B") }.modifier(says("Q")); HStack { text("C"); text("D") }.modifier(says("R")) }.modifier(says("P")))
        XCTAssertEqual(heard.take().replacing(/d. ?/, with: ""), "aP aD aC aR aB aA aQ")
        show(ScrollView { VStack { text("A"); text("B") }.modifier(says("Q")) }.modifier(says("P")))
        XCTAssertEqual(heard.take().replacing(/d. ?/, with: ""), "aQ aP aB aA")
        show(VStack { text("A") }.modifier(says("Q")).overlay { text("C") }.background { HStack { text("D"); text("E") } }.modifier(says("P")))
        XCTAssertEqual(heard.take().replacing(/d. ?/, with: ""), "aC aQ aP aE aD aA")
        // One of them may come and go: all in it are made after what is around it.
        let some = true, none = false
        show(VStack { text("A"); if some { text("B") }; if none { text("C") } }.modifier(says("P")))
        XCTAssertEqual(heard.take().replacing(/d. ?/, with: ""), "aP aB aA")
        show(NavigationStack { text("R") }.modifier(says("P")))
        XCTAssertEqual(heard.take().replacing(/d. ?/, with: ""), "aP aR")
    }
    private struct Sheeted: View {
        @Bindable var folds: Folds
        let heard: Heard
        var body: some View { Text("Under").sheet(isPresented: $folds.second, onDismiss: { heard.all.append("gone") }) { Text("Sheet").modifier(Says(s: "S", heard: heard)) } }
    }
    func testWhoShowedASheetHearsFirstThatItWent() async throws {
        let folds = Folds(), heard = Heard()
        show(Sheeted(folds: folds, heard: heard))
        folds.second = true
        try await Task.sleep(for: .milliseconds(900))
        XCTAssertEqual(heard.take(), "aS")
        folds.second = false
        try await Task.sleep(for: .milliseconds(1200))
        XCTAssertEqual(heard.take(), "gone dS")
    }
    /// What a lazy stack has isn't known yet as the first screen of a stack comes; a list and a stack that has all of it are.
    func testAScrollToAsTheFirstScreenComes() async throws {
        func rows() -> some View { ForEach(0..<40) { Text("Row \($0)").frame(height: 52).id($0) } }
        func first(_ v: some View) async throws -> Bool {
            show(NavigationStack { ScrollViewReader { p in v.onAppear { p.scrollTo(12, anchor: .top) }.navigationTitle("T") } })
            try await Task.sleep(for: .milliseconds(200))
            return (read()["Row 0"]?.minY ?? -1) >= 0
        }
        let lazy = try await first(ScrollView { LazyVStack(spacing: 0) { rows() } })
        XCTAssertTrue(lazy)
        let all = try await first(ScrollView { VStack(spacing: 0) { rows() } })
        XCTAssertFalse(all)
        let list = try await first(List { rows() })
        XCTAssertFalse(list)
    }
    /// A list asks for its rows as they come in sight, and a control in it for all that there is to pick.
    func testAPickerInARowHasAllItsSegments() async throws {
        struct Screen: View {
            @State var tip = 20
            var body: some View {
                NavigationStack {
                    Form { Section { Picker("Tip", selection: $tip) { ForEach([10, 15, 20, 25, 0], id: \.self) { Text("\($0) of 100") } }.pickerStyle(.segmented) } }.navigationTitle("Split")
                }
            }
        }
        show(Screen())
        XCTAssertEqual(words().filter { $0.hasSuffix(" of 100") }, ["10 of 100", "15 of 100", "20 of 100", "25 of 100", "0 of 100"])
        try await tap("25 of 100")
        XCTAssertEqual(words().filter { $0.hasSuffix(" of 100") }.count, 5)
    }
}
