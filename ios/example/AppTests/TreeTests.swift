@_spi(Fingers) @_spi(Modules) import UIKit
import SwiftUI
import XCTest
@testable import App

/// Lists that are trees, and the room between the sections of a list. The places are Apple's.
@MainActor final class TreeTests: XCTestCase {
    private final class Said { var log: [String] = [] }
    private struct Thing: Identifiable { let name: String; var inner: [Thing]?; var id: String { name } }
    private static let things = [Thing(name: "Fruit", inner: [Thing(name: "Apple"), Thing(name: "Citrus", inner: [Thing(name: "Lemon"), Thing(name: "Lime")])]), Thing(name: "Bread"), Thing(name: "Cheese", inner: [Thing(name: "Brie")])]
    private var window: UIWindow!
    override func setUp() async throws { window = .ofThePhone() }
    override func tearDown() async throws { window.isHidden = true }
    private func show(_ v: some View) {
        window.rootViewController = UIHostingController(rootView: v)
        window.makeKeyAndVisible()
        window.layoutIfNeeded()
    }
    private func find(_ label: String) -> CGRect? {
        func look(_ o: NSObject) -> CGRect? {
            if o.accessibilityLabel == label, o.accessibilityFrame.width > 0 { return o.accessibilityFrame }
            for one in o.accessibilityElements ?? (o as? UIView)?.subviews ?? [] { if let one = one as? NSObject, let r = look(one) { return r } }
            return nil
        }
        window.layoutIfNeeded()
        return look(window)
    }
    private func tap(_ label: String, atX x: CGFloat? = nil) throws {
        let r = try XCTUnwrap(find(label), label), f = Finger(CGPoint(x: x ?? r.midX, y: r.midY), in: window)
        f.down(); f.up()
        window.layoutIfNeeded()
    }
    /// How far the middles of these are under the middle of the first.
    private func steps(_ labels: [String]) throws -> [CGFloat] {
        let all = try labels.map { try XCTUnwrap(find($0), $0).midY }
        return all.dropFirst().map { ($0 - all[0]).rounded() }
    }

    private struct Plain: View {
        var body: some View {
            List {
                Section("First") { Text("A"); Text("B") }
                Section { Text("C") }
                Section { Text("D") } footer: { Text("A footer of the third") }
                Section { Text("E") } header: { Text("Fourth") } footer: { Text("Footer") }
            }
        }
    }
    /// Each section gives half of the room, and with a header or a footer there nothing, if no number was said.
    func testRoomBetweenSections() throws {
        let all = ["A", "B", "C", "D", "E"]
        show(Plain())
        XCTAssertEqual(try steps(all), [52, 139, 226, 348])
        show(Plain().listSectionSpacing(.compact))
        XCTAssertEqual(try steps(all), [52, 116, 180, 302])
        show(Plain().listSectionSpacing(50))
        XCTAssertEqual(try steps(all), [52, 154, 256, 428])
        show(Plain().listSectionSpacing(0))
        XCTAssertEqual(try steps(all), [52, 104, 156, 278])
    }
    /// A section that says nothing takes what the one beside it says.
    func testRoomThatOneSectionSays() throws {
        show(List {
            Section("First") { Text("A") }.listSectionSpacing(.compact)
            Section { Text("B") }.listSectionSpacing(60)
            Section { Text("C") }
            Section("Fourth") { Text("D") }
        })
        XCTAssertEqual(try steps(["A", "B", "C", "D"]), [88, 200, 310])
    }
    /// What a section in a section has over its rows is a row like the others.
    func testSectionInASection() throws {
        show(List { Section("Outer") { Section("Inner") { Text("A") }; Text("B") } })
        XCTAssertEqual(try steps(["Inner", "A", "B"]), [52, 104])
    }

    /// What was open in something that is shut is open when that is seen again.
    func testWhatWasOpenStaysOpen() throws {
        show(List(Self.things, children: \.inner) { Text($0.name) })
        XCTAssertNil(find("Apple"))
        try tap("Fruit")
        try tap("Citrus")
        XCTAssertEqual(try steps(["Fruit", "Apple", "Citrus", "Lemon", "Lime", "Bread"]), [52, 104, 156, 208, 260])
        try tap("Fruit")
        XCTAssertNil(find("Citrus"))
        XCTAssertNil(find("Lemon"))
        XCTAssertEqual(try steps(["Fruit", "Bread"]), [52])
        try tap("Fruit")
        XCTAssertEqual(try steps(["Fruit", "Apple", "Citrus", "Lemon", "Lime", "Bread"]), [52, 104, 156, 208, 260])
    }

    private struct Chosen: View {
        let said: Said
        @State private var one: String?
        var body: some View { List(TreeTests.things, children: \.inner, selection: $one) { Text($0.name) }.onChange(of: one) { said.log.append($1 ?? "none") } }
    }
    /// Where rows can be chosen a finger on one chooses it, and only the arrow opens it.
    func testOnlyTheArrowOpensARowThatCanBeChosen() throws {
        let said = Said()
        show(Chosen(said: said))
        try tap("Cheese")
        XCTAssertEqual(said.log, ["Cheese"])
        XCTAssertNil(find("Brie"))
        try tap("Cheese", atX: 363)
        XCTAssertEqual(said.log, ["Cheese"])
        XCTAssertNotNil(find("Brie"))
        try tap("Brie")
        XCTAssertEqual(said.log, ["Cheese", "Brie"])
        try tap("Cheese", atX: 363)
        XCTAssertNil(find("Brie"))
    }
}
