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
        // Of two that differ the smaller counts.
        XCTAssertEqual(gap(list(b.listSectionSpacing(90))), usual, accuracy: 0.5)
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
}
