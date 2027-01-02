@_spi(Fingers) @_spi(Modules) import UIKit
import SwiftUI
import XCTest
@testable import App

/// What stays in sight over the rows of a plain list and of a wide table. The numbers are an iPhone 17's.
@MainActor final class StuckTests: XCTestCase {
    private var window: UIWindow!
    override func setUp() async throws { window = .ofThePhone(); window.isHidden = false; window.makeKeyAndVisible() }
    override func tearDown() async throws { window.isHidden = true; window = nil; Asked.isOn = false }
    private func show(_ v: some View) { window.rootViewController = UIHostingController(rootView: v); window.layoutIfNeeded() }
    private func things() -> [(depth: Int, kind: Kind, label: String, frame: CGRect, name: String, value: String)] { Asked.isOn = true; defer { Asked.isOn = false }; return Asked.tree() }
    private func top(_ s: String, _ k: Kind = .staticText) -> CGFloat? { things().first { $0.kind == k && $0.label == s }.map { ($0.frame.minY * 100).rounded() / 100 } }
    private func scroll(_ y: CGFloat) throws {
        func look(_ v: UIView) -> UIScrollView? { (v as? UIScrollView) ?? v.subviews.lazy.compactMap(look).first }
        let s = try XCTUnwrap(look(window))
        s.contentOffset.y = y - s.adjustedContentInset.top
        window.layoutIfNeeded()
    }
    private func picture() -> Pixels { Pixels(UIGraphicsImageRenderer(bounds: window.bounds).image { _ in window.drawHierarchy(in: window.bounds, afterScreenUpdates: true) }) }
    private struct Rows: View {
        let large: Bool
        var body: some View {
            NavigationStack {
                List { ForEach(0..<8, id: \.self) { i in Section("Head \(i)") { ForEach(0..<(i == 1 ? 1 : 6), id: \.self) { Text("Row \(i).\($0)") } } } }
                    .listStyle(.plain).navigationTitle("Title").navigationBarTitleDisplayMode(large ? .large : .inline)
            }
        }
    }
    func testAHeaderStaysUnderTheBarUntilTheNextOneComes() throws {
        show(Rows(large: false))
        var all: [[CGFloat?]] = []
        for y in [0, 10, 32, 200, 340, 370] as [CGFloat] { try scroll(y); all.append([top("Head 0"), top("Head 1"), top("Row 1.0")]) }
        XCTAssertEqual(all, [[138, 512.33, 552.67], [128, 502.33, 542.67], [116, 480.33, 520.67], [116, 312.33, 352.67], [116, 172.33, 212.67], [102, 142.33, 182.67]])
    }
    /// What goes under it is as what goes under the bar, as far as a line under it.
    func testTheVeilOfTheBarGoesDownToIt() throws {
        show(Rows(large: false))
        try scroll(10)
        var p = picture()
        XCTAssertLessThan(p.at(390, 115.8)[0], 240)
        XCTAssertEqual(p.at(390, 156.2)[0], 255)
        try scroll(200)
        p = picture()
        XCTAssertGreaterThan(p.at(390, 115.8)[0], 245)
        XCTAssertLessThan(p.at(390, 156.2)[0], 240)
        // Its own words are as dark as over the page.
        XCTAssertLessThan(try XCTUnwrap((48..<240).map { p.at(CGFloat($0) / 3, 136)[0] }.min()), 150)
    }
    func testAHeaderStaysUnderALargeTitle() throws {
        show(Rows(large: true))
        for y in [0, 10, 32] as [CGFloat] { try scroll(y); XCTAssertEqual(top("Head 0"), 168); XCTAssertEqual(top("Row 0.0"), 208.33 - y) }
    }
    private struct Fruit: Identifiable { let id: Int; var name: String { "Fruit \(id)" }; var kind = "Kind"; var inner: [Fruit]? = nil }
    private func table(@TableRowBuilder<Fruit> _ rows: () -> some TableRowContent<Fruit>) -> some View {
        Table(of: Fruit.self) { TableColumn("Name") { Text($0.name) }; TableColumn("Sort") { Text($0.kind) } } rows: { rows() }.environment(\.horizontalSizeClass, .regular)
    }
    /// The names of the columns are over the first section in place of its own header. Rows are 11 points higher than their words at each side, and 52 at least.
    func testSectionsOfATable() {
        show(NavigationStack { table { Section("First") { ForEach((0..<4).map { Fruit(id: $0) }) { TableRow($0) } }; Section("Second") { ForEach((4..<9).map { Fruit(id: $0) }) { TableRow($0) } } }.navigationTitle("Title").navigationBarTitleDisplayMode(.inline) })
        XCTAssertNil(top("First"))
        XCTAssertEqual(things().filter { $0.kind == .cell }.map { ($0.frame.minY * 100).rounded() / 100 }.prefix(7), [116, 156, 208, 260, 312, 390, 432.33])
    }
    /// What is in a row is further in, in the first column alone; only its arrow opens it.
    func testRowsOfATableThatOpen() async throws {
        show(table { OutlineGroup([Fruit(id: 0, inner: [Fruit(id: 1), Fruit(id: 2)]), Fruit(id: 3)], children: \.inner) { TableRow($0) } })
        XCTAssertNil(top("Fruit 1"))
        let arrow = try XCTUnwrap(things().first { $0.kind == .button })
        XCTAssertEqual(arrow.frame.maxX, 378, accuracy: 0.01)
        let f = Finger(CGPoint(x: arrow.frame.midX, y: arrow.frame.midY), in: window)
        f.down(); f.up()
        await until { top("Fruit 2") != nil && top("Fruit 3") == 273.83 }
        let all = things().filter { $0.kind == .staticText && ["Fruit 0", "Fruit 1", "Fruit 3", "Kind"].contains($0.label) }.sorted { ($0.frame.minY, $0.frame.minX) < ($1.frame.minY, $1.frame.minX) }
        XCTAssertEqual(all.map(\.frame.minX), [24, 205, 44, 205, 205, 24, 205])
    }
    /// Rows that are chosen one under the other have one plate, with a fainter line between them.
    func testChosenRowsOfATableAreJoined() {
        show(Table((0..<6).map { Fruit(id: $0) }, selection: .constant(Set([2, 3]))) { TableColumn("Name") { Text($0.name) }; TableColumn("Sort") { Text($0.kind) } }.environment(\.horizontalSizeClass, .regular).environment(\.editMode, .constant(.active)))
        let p = picture(), y = things().first { $0.label == "Fruit 3" }!.frame.midY - 26
        XCTAssertEqual(p.at(20, y), [0, 136, 255, 255])
        XCTAssertEqual(CGFloat(p.at(200, y - 0.5)[1]), 160, accuracy: 1)
        XCTAssertEqual(p.at(20, y - 51), [255, 255, 255, 255])
        XCTAssertEqual(things().first { $0.label == "Fruit 3" }!.frame.minX, 60)
    }
    /// A message without a title that is longer than a line begins where one reads from, and is no name of the question.
    func testAQuestionWithoutATitle() async throws {
        for (words, x) in [("Words", 175.0 as CGFloat), ("These are words of a message that go on for more than one line of it.", 71)] {
            show(Color.white)
            let c = UIAlertController(title: nil, message: words, preferredStyle: .alert)
            c.addAction(UIAlertAction(title: "Good", style: .default))
            window.rootViewController?.present(c, animated: false)
            await until { things().contains { $0.label == words } }
            XCTAssertEqual(things().filter { $0.kind == .alert }.map(\.label), [""])
            let p = Pixels(UIGraphicsImageRenderer(bounds: c.view.window!.bounds).image { _ in c.view.window!.drawHierarchy(in: c.view.window!.bounds, afterScreenUpdates: true) }), y = try XCTUnwrap(things().first { $0.label == words }).frame.maxY - 11
            let first = (150..<1000).first { p.at(CGFloat($0) / 3, y)[0] < 120 }.map { CGFloat($0) / 3 }
            XCTAssertEqual(try XCTUnwrap(first), x, accuracy: 6)
            c.dismiss(animated: false)
        }
    }
}
