import SwiftUI
import XCTest

/// What containers offer those in them, and in which order: what an iPhone's told views that say what they are asked.
@MainActor final class OfferTests: XCTestCase {
    private final class Heard { var all: [String] = [] }
    private struct Asked: Layout {
        let name: String, size: CGSize, heard: Heard
        func sizeThatFits(proposal p: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
            func f(_ v: CGFloat?) -> String { v.map { $0 == .infinity ? "inf" : "\(Int($0.rounded()))" } ?? "nil" }
            heard.all.append("\(name) \(f(p.width))x\(f(p.height))")
            return CGSize(width: min(size.width, p.width ?? size.width), height: size.height)
        }
        func placeSubviews(in r: CGRect, proposal p: ProposedViewSize, subviews: Subviews, cache: inout ()) { heard.all.append("\(name) puts") }
    }
    private var heard = Heard()
    private func a(_ n: String, _ w: CGFloat, _ h: CGFloat = 10) -> some View { Asked(name: n, size: CGSize(width: w, height: h), heard: heard) { } }
    /// All that they are asked in a window where there is that much room
    private func asked(_ width: CGFloat, _ v: some View) -> String {
        heard.all = []
        let w = UIWindow(frame: CGRect(x: 0, y: 0, width: 400, height: 800))
        w.rootViewController = UIHostingController(rootView: v.frame(width: width, height: 700, alignment: .top))
        w.isHidden = false
        w.layoutIfNeeded()
        defer { w.isHidden = true }
        return heard.all.joined(separator: "; ")
    }
    private func grid<V: View>(@ViewBuilder _ v: () -> V) -> some View { Grid(horizontalSpacing: 10, verticalSpacing: 10) { v() } }

    /// First how far each gives way, then from the one that does least on: what is left by the columns and rows that are settled, for the others alike.
    func testCellsOfAGrid() {
        XCTAssertEqual(asked(200, grid { GridRow { a("a", 160); a("b", 40); a("c", 80) } }), "a 0x0; a infxinf; b 0x0; b infxinf; c 0x0; c infxinf; b 60x700; c 70x700; a 70x700")
        let two = asked(300, grid { GridRow { a("a", 160); a("b", 40); a("c", 80) }; GridRow { a("d", 30); a("e", 90); a("f", 20) } })
        XCTAssertTrue(two.hasSuffix("; f 93x345; d 93x345; b 93x345; c 93x345; e 100x345; a 110x680; b 90x10; d 110x10; f 80x10"), two)
        XCTAssertEqual(asked(200, grid { GridRow { a("a", 160); a("b", 40) } }.fixedSize()), "a nilxnil; b nilxnil")
    }
    /// Columns that a view goes over are settled together, and share what it wants more.
    func testACellOverTwoColumns() {
        let small = asked(300, grid { GridRow { a("a", 160); a("b", 40); a("c", 80) }; GridRow { a("d", 60).gridCellColumns(2); a("f", 20) } })
        XCTAssertTrue(small.hasSuffix("; f 93x345; b 93x345; d 197x345; c 93x680; a 100x680; d 150x10; f 80x10"), small)
        let wide = asked(300, grid { GridRow { a("a", 160); a("b", 40); a("c", 80) }; GridRow { a("d", 500).gridCellColumns(2); a("f", 20) } })
        XCTAssertTrue(wide.hasSuffix("; f 93x345; b 93x345; c 93x345; a 100x345; d 210x680; a 130x10; b 70x10; f 80x10"), wide)
    }
    /// One that wants no room for itself is offered what there is so far, and a view that is a row by itself all of it.
    func testCellsWithoutRoomAndRowsOfOne() {
        XCTAssertTrue(asked(200, grid { GridRow { a("a", 160); a("b", 40).gridCellUnsizedAxes(.horizontal); a("c", 80) } }).hasSuffix("; b 0x700; c 90x700; a 100x700"))
        let rows = asked(200, grid { GridRow { a("a", 30); a("b", 40) }; a("d", 120); a("e", 600).gridCellUnsizedAxes(.horizontal) })
        XCTAssertTrue(rows.hasSuffix("; a 95x227; b 160x227; d 200x335; e 120x660; a 50x10; b 60x10"), rows)
    }
    /// Several views over another are one over the other, and each is offered what all of them take together.
    func testSeveralViewsOverAnother() {
        XCTAssertEqual(asked(300, a("a", 100, 40).overlay { a("b", 50, 90); a("c", 500, 20) }), "a 300x700; b 100x40; c 100x40; b 100x90; c 100x90")
        XCTAssertEqual(asked(300, a("a", 100, 40).background { a("b", 50, 90) }), "a 300x700; b 100x40")
    }
    /// How far what is shown by `ViewThatFits` is from others goes by the first that there is to choose from, and so does a row with a name and a value by its being a control.
    func testHowFarTheyAreApart() {
        func high(_ v: some View) -> CGFloat { let h = UIHostingController(rootView: v); return h.sizeThatFits(in: CGSize(width: 300, height: 700)).height }
        func t() -> some View { Text("Words") }
        let line = high(t())
        XCTAssertEqual(high(VStack { t(); ViewThatFits { Text("words that are longer than there is room for here").fixedSize(); Color.red.frame(width: 50, height: 20) } }), 2 * line + 2 - (line - 20), accuracy: 0.4)
        XCTAssertEqual(high(VStack { t(); ViewThatFits { Color.red.frame(width: 500, height: 20); t() } }), 2 * line + 10.65, accuracy: 0.4)
        XCTAssertEqual(high(VStack { LabeledContent("Name", value: "1"); LabeledContent("Name", value: "2") }), 2 * line + 8, accuracy: 0.4)
    }
}
