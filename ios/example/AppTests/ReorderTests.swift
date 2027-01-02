@_spi(Fingers) import UIKit
import SwiftUI
import UniformTypeIdentifiers
import XCTest

/// What may be carried to another place in a container, where the others go meanwhile, and what the app hears of it.
@MainActor final class ReorderTests: XCTestCase {
    private struct Thing: Codable, Identifiable, Transferable, Sendable {
        var id: String
        static var transferRepresentation: some TransferRepresentation { CodableRepresentation(contentType: .json) }
    }
    private final class Seen { var said: [String] = [], at: [String: CGRect] = [:] }
    private var window: UIWindow!, seen = Seen()
    override func setUp() async throws { window = .ofThePhone(); seen = Seen() }
    override func tearDown() async throws { window.isHidden = true }
    private func wait(_ t: TimeInterval) { RunLoop.main.run(until: Date(timeIntervalSinceNow: t)) }
    private func show(_ v: some View) {
        window.rootViewController = UIHostingController(rootView: v.frame(width: 402, height: 874, alignment: .top).ignoresSafeArea())
        window.makeKeyAndVisible()
        window.layoutIfNeeded()
    }
    /// Takes up what is at the first place, goes on to the others, and lets go at the last.
    @discardableResult private func carry(_ all: CGPoint..., while there: () -> Void = {}) -> Finger {
        let f = Finger(all[0], in: window)
        f.down()
        wait(0.7)
        for (a, b) in zip(all, all.dropFirst()) { for i in 1...8 { f.move(to: CGPoint(x: a.x + (b.x - a.x) * CGFloat(i) / 8, y: a.y + (b.y - a.y) * CGFloat(i) / 8)); wait(0.01) } }
        there()
        f.up()
        wait(0.8)
        return f
    }
    private struct Row: View {
        let id: String, high: CGFloat, seen: Seen
        init(_ id: String, _ seen: Seen, high: CGFloat = 50) { (self.id, self.seen, self.high) = (id, seen, high) }
        var body: some View { Color.yellow.frame(width: 100, height: high).onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { seen.at[id] = $0 } }
    }
    private func order(_ of: String...) -> [String] { seen.at.filter { of.isEmpty || of.contains($0.key) }.sorted { ($0.value.minY, $0.value.minX) < ($1.value.minY, $1.value.minX) }.map(\.key) }
    private struct Column: View {
        let seen: Seen, isOn: Bool
        @State private var all = ["a", "b", "c", "d"].map(Thing.init)
        init(_ s: Seen, isOn: Bool = true) { (seen, self.isOn) = (s, isOn) }
        var body: some View {
            VStack(spacing: 0) { Color.clear.frame(height: 100); ForEach(all) { Row($0.id, seen) }.reorderable() }.reorderContainer(for: Thing.self, isEnabled: isOn) { d in
                seen.said.append("\(d.sources) \(d.destination.position)")
                let taken = all.filter { d.sources.contains($0.id) }
                all.removeAll { d.sources.contains($0.id) }
                if case .before(let id) = d.destination.position { all.insert(contentsOf: taken, at: all.firstIndex { $0.id == id }!) } else { all += taken }
            }
        }
    }

    func testTheOthersMakeRoomAndTheAppHearsOfItOnce() {
        show(Column(seen))
        XCTAssertEqual(order(), ["a", "b", "c", "d"])
        carry(CGPoint(x: 200, y: 125), CGPoint(x: 200, y: 225)) {
            XCTAssertEqual(order(), ["b", "c", "a", "d"])
            XCTAssertEqual(seen.said, [])
        }
        XCTAssertEqual(seen.said, ["[\"a\"] before(\"d\")"])
        XCTAssertEqual(order(), ["b", "c", "a", "d"])
        carry(CGPoint(x: 200, y: 125), CGPoint(x: 200, y: 275))
        carry(CGPoint(x: 200, y: 175), CGPoint(x: 200, y: 125))
        XCTAssertEqual(seen.said.dropFirst(), ["[\"b\"] end", "[\"a\"] before(\"c\")"])
        XCTAssertEqual(order(), ["a", "c", "d", "b"])
    }
    func testWhatIsLetGoWhereItWasOrElsewhereHasNotMoved() {
        show(Column(seen))
        carry(CGPoint(x: 200, y: 125), CGPoint(x: 200, y: 175), CGPoint(x: 200, y: 125))
        carry(CGPoint(x: 200, y: 125), CGPoint(x: 200, y: 225), CGPoint(x: 200, y: 600)) { XCTAssertEqual(order(), ["a", "b", "c", "d"]) }
        XCTAssertEqual(seen.said, [])
        // Anywhere in the container it is at the nearest of them.
        carry(CGPoint(x: 200, y: 175), CGPoint(x: 200, y: 225), CGPoint(x: 200, y: 50)) { XCTAssertEqual(order(), ["b", "a", "c", "d"]) }
        XCTAssertEqual(seen.said, ["[\"b\"] before(\"a\")"])
        seen.said = []
        show(Column(seen, isOn: false))
        carry(CGPoint(x: 200, y: 125), CGPoint(x: 200, y: 225)) { XCTAssertEqual(order(), ["a", "b", "c", "d"]) }
        XCTAssertEqual(seen.said, [])
    }
    func testFromOneCollectionToAnother() {
        let s = seen
        show(HStack(alignment: .top, spacing: 0) {
            VStack(spacing: 0) { ForEach(["a", "b"], id: \.self) { Row($0, s) }.reorderable(collectionID: 1) }
            VStack(spacing: 0) { ForEach(["x", "y"], id: \.self) { Row($0, s) }.reorderable(collectionID: 2) }
        }.padding(.top, 100).reorderContainer(for: String.self, itemID: \.self, in: Int.self) { d in s.said.append("\(d.sources) \(d.destination.position) of \(d.destination.collectionID)") })
        carry(CGPoint(x: 151, y: 125), CGPoint(x: 251, y: 175)) { XCTAssertEqual(order("a", "x", "y"), ["x", "a", "y"]); XCTAssertEqual(seen.at["b"]?.minY, 100) }
        XCTAssertEqual(seen.said, ["[\"a\"] before(\"y\") of 2"])
        // Who doesn't keep it there finds it where it was.
        XCTAssertEqual(seen.at["b"]?.minY, 150)
        XCTAssertEqual(seen.at["y"]?.minY, 150)
    }
    func testWhatIsChosenGoesAlong() {
        let s = seen
        show(VStack(spacing: 0) { Color.clear.frame(height: 100); ForEach(["a", "b", "c", "d"], id: \.self) { Row($0, s) }.reorderable() }
            .reorderContainer(for: String.self, itemID: \.self) { d in s.said.append("\(d.sources) \(d.destination.position)") }
            .dragContainer(for: Thing.self) { ids in s.said.append("asked \(ids)"); return ids.map(Thing.init) }
            .dragContainerSelection(["c", "a"]))
        carry(CGPoint(x: 200, y: 125), CGPoint(x: 200, y: 290)) { XCTAssertEqual(order(), ["b", "d", "c", "a"]) }
        XCTAssertEqual(seen.said, ["asked [\"c\", \"a\"]", "[\"c\", \"a\"] end"])
    }
    func testWhatComesFromElsewhereIsSaidWhereAmongThemItWas() {
        let s = seen
        show(VStack(spacing: 0) {
            Color.red.frame(width: 100, height: 60).padding(.top, 40).draggable(Thing(id: "new"))
            VStack(spacing: 0) { ForEach(["a", "b"].map(Thing.init)) { Row($0.id, s) }.reorderable() }.padding(.bottom, 100).contentShape(.rect)
                .reorderContainer(for: Thing.self) { _ in s.said.append("moved") }
                .dropDestination(for: Thing.self) { all, d in s.said.append("\(all.map(\.id)) \(d.reorderDestination(for: Thing.self).map { "\($0.position)" } ?? "nowhere")") }
        })
        // Above `a` at first, and behind it once the finger is on it there. The room is as large as what it is for.
        carry(CGPoint(x: 200, y: 80), CGPoint(x: 200, y: 110)) { XCTAssertEqual([seen.at["a"]!.minY, seen.at["b"]!.minY], [200, 250]) }
        carry(CGPoint(x: 200, y: 80), CGPoint(x: 200, y: 110), CGPoint(x: 200, y: 210)) { XCTAssertEqual([seen.at["a"]!.minY, seen.at["b"]!.minY], [100, 250]) }
        XCTAssertEqual(seen.said, ["[\"new\"] before(\"a\")", "[\"new\"] before(\"b\")"])
        XCTAssertEqual([seen.at["a"]!.minY, seen.at["b"]!.minY], [100, 150])
        carry(CGPoint(x: 200, y: 80), CGPoint(x: 200, y: 110), CGPoint(x: 200, y: 600)) { XCTAssertEqual([seen.at["a"]!.minY, seen.at["b"]!.minY], [100, 150]) }
        XCTAssertEqual(seen.said.count, 2)
    }
    /// A row is taken up wherever the finger is on it, and those that the list has chosen go along.
    func testRowsOfAList() {
        let s = seen
        struct Rows: View {
            let seen: Seen
            @State private var all = ["a", "b", "c", "d"]
            @State private var chosen: Set<String> = []
            init(_ s: Seen, _ c: Set<String>) { seen = s; _chosen = State(initialValue: c) }
            var body: some View {
                List(selection: $chosen) { ForEach(all, id: \.self) { Row($0, seen, high: 30) }.reorderable() }.environment(\.editMode, .constant(chosen.isEmpty ? .inactive : .active))
                    .reorderContainer(for: String.self, itemID: \.self) { d in seen.said.append("\(d.sources) \(d.destination.position)"); all = ["b", "c", "a", "d"] }
            }
        }
        for chosen in [[], ["a", "c"]] as [Set<String>] {
            seen.said = []
            show(Rows(s, chosen))
            let a = seen.at["a"]!.midY, c = seen.at["c"]!.midY
            carry(CGPoint(x: 330, y: a), CGPoint(x: 330, y: c + 5)) { if chosen.isEmpty { XCTAssertEqual(order(), ["b", "c", "a", "d"]) } }
            XCTAssertEqual(seen.said, chosen.isEmpty ? ["[\"a\"] before(\"d\")"] : ["[\"a\", \"c\"] before(\"d\")"])
            XCTAssertEqual(order(), ["b", "c", "a", "d"])
        }
    }
}
