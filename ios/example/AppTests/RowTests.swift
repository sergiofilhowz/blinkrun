@_spi(Fingers) @_spi(Modules) import UIKit
@_spi(Modules) import QuartzCore
import SwiftUI
import XCTest
@testable import App

/// What a finger does to the rows of a list: it carries them, and has what is beside and behind them.
@MainActor final class RowTests: XCTestCase {
    private final class Said { var rows = Array(0..<6), log: [String] = [] }
    private struct Rows: View {
        let said: Said
        @State var rows = Array(0..<6)
        @State var mode: EditMode
        var body: some View {
            List {
                Section { Text("Above"); Text("Beside").swipeActions { Button("Send") { said.log.append("send") } } }
                Section {
                    ForEach(rows, id: \.self) { i in Text("Row \(i)").swipeActions(edge: .leading) { Button("Pin") { said.log.append("pin \(i)") }.tint(.orange) } }
                        .onDelete { rows.remove(atOffsets: $0); said.log.append("delete") }
                        .onMove { rows.move(fromOffsets: $0, toOffset: $1); said.log.append("move \($0.first!) \($1)") }
                }
            }
            .environment(\.editMode, $mode)
            .onChange(of: rows, initial: true) { said.rows = rows }
        }
    }
    private var window: UIWindow!
    override func setUp() async throws { window = UIWindow(frame: UIScreen.main.bounds) }
    override func tearDown() async throws { window.isHidden = true; Frame.stands = nil }
    private func show(_ mode: EditMode) -> Said {
        let said = Said()
        window.rootViewController = UIHostingController(rootView: Rows(said: said, mode: mode))
        window.makeKeyAndVisible()
        window.layoutIfNeeded()
        return said
    }
    /// The middle of what is read like that.
    private func place(_ label: String) throws -> CGPoint {
        func look(_ o: NSObject) -> CGRect? {
            if o.accessibilityLabel == label, o.accessibilityFrame.width > 0 { return o.accessibilityFrame }
            for one in (o.accessibilityElements ?? []) + ((o as? UIView)?.subviews ?? []) { if let one = one as? NSObject, let r = look(one) { return r } }
            return nil
        }
        let r = try XCTUnwrap(look(window), label)
        return CGPoint(x: r.midX, y: r.midY)
    }

    func testARowIsCarriedByItsHandle() throws {
        let said = show(.active), from = try place("Row 1"), to = try place("Row 4"), f = Finger(CGPoint(x: 402 - 43, y: from.y), in: window)
        f.down()
        for i in 1...10 { f.move(to: CGPoint(x: 402 - 43, y: from.y + (to.y - from.y) * CGFloat(i) / 10)) }
        XCTAssertEqual(said.rows, [0, 1, 2, 3, 4, 5], "nothing is told before it is let go")
        f.up()
        XCTAssertEqual(said.log, ["move 1 5"])
        XCTAssertEqual(said.rows, [0, 2, 3, 4, 1, 5])
        XCTAssertEqual(try place("Row 1").y, to.y, accuracy: 0.5)
    }
    /// Near the end of what is seen the list goes by under the row, and more rows come.
    func testAListScrollsUnderARowThatIsCarried() async throws {
        final class Many { var rows = Array(0..<60) }
        struct Long: View {
            let many: Many
            @State var rows = Array(0..<60)
            var body: some View { List { ForEach(rows, id: \.self) { Text("Row \($0)") }.onMove { rows.move(fromOffsets: $0, toOffset: $1); many.rows = rows } }.environment(\.editMode, .constant(.active)) }
        }
        let many = Many()
        window.rootViewController = UIHostingController(rootView: Long(many: many))
        window.makeKeyAndVisible()
        window.layoutIfNeeded()
        let from = try place("Row 1"), f = Finger(CGPoint(x: 402 - 43, y: from.y), in: window)
        f.down()
        for i in 1...10 { f.move(to: CGPoint(x: 402 - 43, y: from.y + (825 - from.y) * CGFloat(i) / 10)) }
        try await Task.sleep(nanoseconds: 800_000_000)
        f.move(to: CGPoint(x: 402 - 43, y: 500))
        window.layoutIfNeeded()
        let still = try place("Row 20").y
        try await Task.sleep(nanoseconds: 100_000_000)
        XCTAssertEqual(try place("Row 20").y, still, "away from the end it stands")
        f.up()
        let at = try XCTUnwrap(many.rows.firstIndex(of: 1))
        XCTAssertGreaterThan(at, 14)
        XCTAssertEqual(try place("Row 1").y, 500, accuracy: 27)
        XCTAssertEqual(many.rows.filter { $0 != 1 }, Array(0..<60).filter { $0 != 1 })
    }
    func testARowIsCarriedUpAfterALongPress() async throws {
        let said = show(.inactive), from = try place("Row 3"), to = try place("Row 0"), f = Finger(from, in: window)
        f.down()
        try await Task.sleep(for: .milliseconds(560))
        f.move(to: CGPoint(x: from.x, y: to.y + 20))
        f.move(to: CGPoint(x: from.x, y: to.y - 300))
        f.up()
        XCTAssertEqual(said.log, ["move 3 0"], "no farther than its section")
        XCTAssertEqual(said.rows, [3, 0, 1, 2, 4, 5])
    }
    func testARowThatComesBackIsntMoved() throws {
        let said = show(.active), from = try place("Row 1"), f = Finger(CGPoint(x: 402 - 43, y: from.y), in: window)
        f.down()
        f.move(to: CGPoint(x: 402 - 43, y: from.y + 90))
        f.move(to: CGPoint(x: 402 - 43, y: from.y + 10))
        f.up()
        XCTAssertEqual(said.log, [])
        // One that is taken away from the finger isn't either.
        let g = Finger(CGPoint(x: 402 - 43, y: from.y), in: window)
        g.down()
        g.move(to: CGPoint(x: 402 - 43, y: from.y + 90))
        g.cancel()
        XCTAssertEqual(said.log, [])
    }
    func testTheOthersMakeRoomForARowAndItsPictureFollows() throws {
        _ = show(.active)
        let from = try place("Row 1"), f = Finger(CGPoint(x: 402 - 43, y: from.y), in: window), t = CACurrentMediaTime()
        Frame.stands = t
        f.down()
        f.move(to: CGPoint(x: 402 - 43, y: from.y + 80))
        Frame.stands = t + 2
        let p = Pixels(window.screen.picture())
        // The second row stands where the first stood, and there is nothing under the picture between the third and the fourth.
        XCTAssertEqual(p.at(8, from.y)[0], 242, accuracy: 1)
        XCTAssertLessThan(p.at(200, from.y + 80 + 26 + 2)[0], 240, "its shadow")
        XCTAssertGreaterThan(p.at(12, from.y + 80)[0], 250, "a little wider than the others")
        f.up()
    }
    private func swipe(_ from: CGFloat, _ by: CGFloat, _ y: CGFloat) { let f = Finger(CGPoint(x: from, y: y), in: window); f.down(); for i in 1...20 { f.move(to: CGPoint(x: from + by * CGFloat(i) / 20, y: y)) }; f.up() }
    func testASwipeShowsTheButtonsOfARow() throws {
        let said = show(.inactive), at = try place("Row 2")
        swipe(60, 90, at.y)
        Frame.stands = CACurrentMediaTime() + 2
        let f = Finger(CGPoint(x: 50, y: at.y), in: window)
        f.down(); f.up()
        XCTAssertEqual(said.log, ["pin 2"])
        // It closes by itself, and can be swiped the other way then.
        Frame.stands = Frame.time + 2
        swipe(380, -360, at.y)
        XCTAssertEqual(said.log, ["pin 2", "delete"])
    }
    /// Each view that is said by itself is a row of its own.
    func testRowsOfOneSectionArentOpenedTogether() throws {
        let said = show(.inactive), above = try place("Above"), beside = try place("Beside")
        swipe(380, -90, above.y)
        Frame.stands = CACurrentMediaTime() + 2
        let p = Pixels(window.screen.picture())
        XCTAssertEqual(p.at(300, above.y - 20), p.at(300, beside.y - 20), "nothing to uncover, and nobody else's")
        swipe(380, -90, beside.y)
        Frame.stands = Frame.time + 2
        let f = Finger(CGPoint(x: 350, y: beside.y), in: window)
        f.down(); f.up()
        XCTAssertEqual(said.log, ["send"])
    }
    func testALongSwipeDeletesARow() throws {
        let said = show(.inactive)
        swipe(380, -360, try place("Row 2").y)
        XCTAssertEqual(said.log, ["delete"])
        XCTAssertEqual(said.rows, [0, 1, 3, 4, 5])
    }
}
