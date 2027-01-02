@_spi(Fingers) import UIKit
import SwiftUI
import UniformTypeIdentifiers
import XCTest

/// What both ends of a drag hear on its way, what goes along, and how it may end.
@MainActor final class SessionTests: XCTestCase {
    private struct Thing: Codable, Identifiable, Transferable, Sendable {
        var id: String
        static var transferRepresentation: some TransferRepresentation { CodableRepresentation(contentType: .json) }
    }
    private var window: UIWindow!
    private var said: [String] = []
    override func setUp() async throws { window = .ofThePhone(); said = [] }
    override func tearDown() async throws { window.isHidden = true }
    private func wait(_ t: TimeInterval) { RunLoop.main.run(until: Date(timeIntervalSinceNow: t)) }
    /// Each phase once, however often it comes
    private func say(_ s: String) { if said.last != s { said.append(s) } }
    private func show(_ v: some View) {
        window.rootViewController = UIHostingController(rootView: v.frame(width: 402, height: 874, alignment: .top).ignoresSafeArea())
        window.makeKeyAndVisible()
        window.layoutIfNeeded()
    }
    private func carry(_ from: CGPoint, _ to: CGPoint) {
        let f = Finger(from, in: window)
        f.down()
        wait(0.7)
        for i in 1...8 { f.move(to: CGPoint(x: from.x + (to.x - from.x) * CGFloat(i) / 8, y: from.y + (to.y - from.y) * CGFloat(i) / 8)); wait(0.01) }
        f.up()
        wait(0.8)
    }
    private func said(of who: String) -> [String] { said.filter { $0.hasPrefix(who) }.reduce(into: []) { if $0.last != $1 { $0.append($1) } } }
    private func row(_ c: Color) -> some View { c.frame(width: 402, height: 100) }
    private func drag(_ s: DragSession) { say("drag \(s.phase) \(s.draggedItemIDs(for: String.self))\(s.draggedItemIDs(for: Int.self))") }
    private func drop(_ s: DropSession) { say("drop \(s.phase) \(s.itemsCount) \(s.suggestedOperations == [.copy, .move] ? "both" : s.suggestedOperations == .copy ? "copy" : "?") \(s.localSession?.draggedItemIDs(for: String.self) ?? [])") }

    func testBothEndsAreToldOfTheWayAndWhoGoesAlong() {
        show(VStack(spacing: 0) {
            row(.red).draggable(Thing(id: "a")).onDragSessionUpdated { self.drag($0) }
            row(.green).dropDestination(for: Thing.self) { all, s in self.say("gets \(all.map(\.id)) at \(Int(s.location.x)),\(Int(s.location.y))") }.onDropSessionUpdated { self.drop($0) }
        })
        carry(CGPoint(x: 200, y: 70), CGPoint(x: 120, y: 130))
        XCTAssertEqual(said(of: "drag"), ["drag initial [\"a\"][]", "drag active [\"a\"][]", "drag ending(SwiftUI.DropOperation.copy) [\"a\"][]", "drag ended(SwiftUI.DropOperation.copy) [\"a\"][]", "drag dataTransferCompleted [\"a\"][]"])
        XCTAssertEqual(said(of: "drop"), ["drop entering 1 copy [\"a\"]", "drop active 1 copy [\"a\"]", "drop ended(SwiftUI.DropOperation.copy) 1 copy [\"a\"]", "drop dataTransferCompleted 1 copy [\"a\"]"])
        XCTAssertTrue(said.contains("gets [\"a\"] at 120,30"))
    }
    func testWhoTakesItSaysHowItEnds() {
        var ends: DropOperation = .move, on = true
        func once() -> [String] {
            said = []
            show(VStack(spacing: 0) {
                row(.red).draggable(Thing(id: "a")).dragConfiguration(DragConfiguration(allowMove: true)).onDragSessionUpdated { if case .ended(let o) = $0.phase { self.say("\(o)") } }
                row(.green).dropDestination(for: Thing.self, isEnabled: on) { _, _ in self.say("gets") }.dropConfiguration { s in DropConfiguration(operation: s.suggestedOperations.contains(ends == .move ? .move : .copy) ? ends : .copy) }
            })
            carry(CGPoint(x: 200, y: 70), CGPoint(x: 120, y: 130))
            return said
        }
        XCTAssertEqual(Set(once()), ["move", "gets"])
        ends = .forbidden
        XCTAssertEqual(once(), ["cancel"])
        (ends, on) = (.copy, false)
        XCTAssertEqual(once(), ["cancel"])
        XCTAssertNil(DropProposal(operation: .copy).operationOutsideApplication)
        XCTAssertEqual(DropProposal(withinApplication: .move, outsideApplication: .copy).operation, .move)
    }
    func testOfAContainerThoseGoAlongThatAreChosen() {
        func once(_ chosen: [String], _ x: CGFloat) -> [String] {
            said = []
            show(VStack(spacing: 0) {
                HStack(spacing: 0) { ForEach(["a", "b", "c"], id: \.self) { n in Color.red.frame(width: 100, height: 100).draggable(containerItemID: n) } }
                    .dragContainer(for: Thing.self) { ids in self.say("asked \(ids)"); return ids.filter { $0 != "c" }.map { Thing(id: $0) } }
                    .dragContainerSelection(chosen)
                    .dragContainerSelection([1, 2])
                row(.green).dropDestination(for: Thing.self) { all, s in self.say("gets \(all.map(\.id)) of \(s.itemsCount)") }
            })
            carry(CGPoint(x: x, y: 80), CGPoint(x: x, y: 150))
            return said
        }
        XCTAssertEqual(once([], 101), ["asked [\"a\"]", "gets [\"a\"] of 1"])
        XCTAssertEqual(once(["b", "a"], 101), ["asked [\"b\", \"a\"]", "gets [\"b\", \"a\"] of 2"])
        XCTAssertEqual(once(["b"], 101), ["asked [\"a\"]", "gets [\"a\"] of 1"])
        // Who has nothing to give isn't taken up.
        XCTAssertEqual(once([], 301), ["asked [\"c\"]"])
    }
    func testWhatIsGivenMayBeNothingAndMayBeNamedByAnother() {
        show(VStack(spacing: 0) {
            row(.red).draggable(Thing.self) { nil }.onDragSessionUpdated { self.drag($0) }
            row(.blue).draggable(String.self, id: \.count, item: "four").onDragSessionUpdated { s in if s.phase == .initial { self.drag(s) } }
            row(.green).dropDestination(for: String.self) { all, _ in self.say("gets \(all)") }
        })
        carry(CGPoint(x: 200, y: 80), CGPoint(x: 200, y: 250))
        XCTAssertEqual(said, [])
        carry(CGPoint(x: 200, y: 150), CGPoint(x: 200, y: 250))
        XCTAssertEqual(said, ["drag initial [][4]", "gets [\"four\"]"])
    }
}
