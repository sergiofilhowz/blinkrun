@_spi(Fingers) @_spi(Modules) import UIKit
import SwiftUI
import XCTest
@testable import App

/// What is let go between the rows of a list: which place is told, and how the rows make room. The numbers are an iPhone 17's.
@MainActor final class InsertingTests: XCTestCase {
    private var window: UIWindow!
    override func setUp() async throws { window = .ofThePhone(); window.isHidden = false; window.makeKeyAndVisible() }
    override func tearDown() async throws { window.isHidden = true; window = nil; Asked.isOn = false }
    private func show(_ v: some View) { window.rootViewController = UIHostingController(rootView: v); window.layoutIfNeeded() }
    private func things() -> [(depth: Int, kind: Kind, label: String, frame: CGRect, name: String, value: String)] { Asked.isOn = true; defer { Asked.isOn = false }; return Asked.tree() }
    private func middle(_ s: String) throws -> CGPoint { let r = try XCTUnwrap(things().first { $0.label == s }).frame; return CGPoint(x: r.midX, y: r.midY) }

    private final class Log { var all: [String] = [] }
    private struct Two: View {
        let what: String, log: Log
        @State private var rows = ["One", "Two", "Three", "Four"]
        @State private var more = ["Five", "Six"]
        var body: some View {
            VStack(spacing: 0) {
                Text("Take").frame(width: 100, height: 80).draggable("Taken")
                List {
                    switch what {
                    case "onto": ForEach(rows, id: \.self) { s in Text(s).frame(maxWidth: .infinity).dropDestination(for: String.self) { all, _ in log.all.append("on \(s)"); return true } isTargeted: { _ in } }.dropDestination(for: String.self) { all, i in log.all.append("at \(i)") }
                    case "raw": ForEach(rows, id: \.self) { Text($0) }.onInsert(of: [.plainText]) { i, all in log.all.append("\(all.count) at \(i)") }
                    case "other": ForEach(rows, id: \.self) { Text($0) }.dropDestination(for: URL.self) { _, i in log.all.append("at \(i)") }
                    case "pairs": Text("Before"); ForEach(rows, id: \.self) { s in Text(s); Text("Under \(s)") }.dropDestination(for: String.self) { all, i in log.all.append("\(all) at \(i)") }
                    default:
                        ForEach(rows, id: \.self) { Text($0) }
                        Section("B") { ForEach(more, id: \.self) { Text($0) }.dropDestination(for: String.self) { all, i in log.all.append("\(all) at \(i)"); more.insert(contentsOf: all, at: i) } }
                    }
                }
                .listStyle(.plain).dropDestination(for: String.self) { _, _ in log.all.append("around"); return true }
            }
        }
    }
    /// From "Take" to a place as far from the middle of a row, where the finger rests until the rows have made room.
    private func drag(to s: String, _ by: CGFloat = 0) async throws {
        let a = try middle("Take"), b = try middle(s)
        let f = Finger(a, in: window)
        f.down()
        await until { Dragging.now != nil }
        for i in 1...10 { f.move(to: CGPoint(x: a.x + (b.x - a.x) * CGFloat(i) / 10, y: a.y + (b.y + by - a.y) * CGFloat(i) / 10)) }
        try await Task.sleep(for: .milliseconds(900))
        f.up()
        try await Task.sleep(for: .milliseconds(200))
    }
    func testThePlaceThatIsTold() async throws {
        for (what, to, by, said) in [("raw", "Three", -10 as CGFloat, ["1 at 2"]), ("raw", "One", -20, ["1 at 0"]), ("raw", "Four", 200, ["1 at 3"]), ("pairs", "Two", 0, ["[\"Taken\"] at 1"]), ("pairs", "Under Two", 0, ["[\"Taken\"] at 1"]), ("other", "Two", 0, []), ("sections", "Six", 0, ["[\"Taken\"] at 1"]), ("sections", "Two", 0, []), ("onto", "Two", 0, ["on Two"])] {
            let log = Log()
            show(Two(what: what, log: log))
            try await drag(to: to, by)
            XCTAssertEqual(log.all, said, "\(what) \(to)")
        }
    }
    /// They go 52 points down from the one under the finger on, and up again around what has come.
    func testTheRowsMakeRoom() async throws {
        let log = Log()
        show(Two(what: "sections", log: log))
        let a = try middle("Take"), b = try middle("Six")
        func ink(_ y: CGFloat) -> Bool { let p = Pixels(UIGraphicsImageRenderer(bounds: window.bounds).image { _ in window.drawHierarchy(in: window.bounds, afterScreenUpdates: true) }); return (48..<180).contains { x in (-8...8).contains { p.at(CGFloat(x) / 3, y + CGFloat($0))[0] < 90 } } }
        XCTAssertTrue(ink(b.y))
        XCTAssertFalse(ink(b.y + 52))
        let f = Finger(a, in: window)
        f.down()
        await until { Dragging.now != nil }
        f.move(to: CGPoint(x: a.x, y: a.y + 20))
        f.move(to: CGPoint(x: 350, y: b.y))
        try await Task.sleep(for: .milliseconds(1000))
        XCTAssertFalse(ink(b.y))
        XCTAssertTrue(ink(b.y + 52))
        XCTAssertTrue(ink(b.y - 52))
        f.up()
        await until { things().contains { $0.label == "Taken" } }
        try await Task.sleep(for: .milliseconds(700))
        XCTAssertEqual(try middle("Taken").y, b.y, accuracy: 0.01)
        XCTAssertEqual(try middle("Six").y, b.y + 52, accuracy: 0.01)
        XCTAssertTrue(ink(b.y))
        XCTAssertTrue(ink(b.y + 52))
        XCTAssertFalse(ink(b.y + 104))
    }
}
