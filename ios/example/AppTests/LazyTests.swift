import SwiftUI
import UIKit
import XCTest

/// What the rows of a lazy container say as it scrolls, and when, next to what is said of the scroll itself. It is as on Apple's.
@MainActor final class LazyTests: XCTestCase {
    private final class Heard { var all: [String] = [], to: ((Int) -> Void)?, toY: ((CGFloat) -> Void)? }
    private struct Row: View {
        let i: Int, heard: Heard
        var body: some View {
            let _ = heard.all.append("made")
            Color.gray.frame(height: 100).onAppear { heard.all.append("comes") }.onDisappear { heard.all.append("goes") }
        }
    }
    private var window: UIWindow!
    override func setUp() async throws { window = UIWindow(frame: CGRect(x: 0, y: 0, width: 300, height: 400)); window.isHidden = false }
    override func tearDown() async throws { window.isHidden = true }
    private func scroll(in v: UIView) -> UIScrollView? { v as? UIScrollView ?? v.subviews.lazy.compactMap { self.scroll(in: $0) }.first }
    /// What was heard since the last time, each word once as long as nothing else comes between.
    private func said(_ h: Heard) -> [String] {
        window.layoutIfNeeded()
        defer { h.all = [] }
        return h.all.reduce(into: []) { if $0.last != $1 { $0.append($1) } }
    }

    func testAStackThatScrolls() {
        let h = Heard()
        window.rootViewController = UIHostingController(rootView: ScrollView { LazyVStack(spacing: 0) { ForEach(0..<60) { Row(i: $0, heard: h) } } }
            .onScrollGeometryChange(for: CGFloat.self) { $0.contentOffset.y } action: { _, _ in h.all.append("scrolled") }.ignoresSafeArea())
        _ = said(h)
        let v = scroll(in: window)!
        v.contentOffset.y = 2000
        XCTAssertEqual(said(h), ["made", "scrolled", "goes", "comes"])
        v.contentOffset.y = 0
        XCTAssertEqual(said(h), ["scrolled", "comes", "goes"])
    }
    private struct Lengths<V: View>: View {
        let heard: Heard
        @State private var at = ScrollPosition()
        @ViewBuilder let rows: V
        var body: some View {
            ScrollViewReader { p in
                rows.scrollPosition($at).onScrollGeometryChange(for: CGFloat.self) { $0.contentSize.height } action: { _, now in heard.all.append("\(Int(now))") }
                    .onAppear { heard.to = { p.scrollTo($0, anchor: .top) }; heard.toY = { at.scrollTo(y: $0) } }
            }
        }
    }
    /// What is said last of how long all is, at the beginning and after each step
    private func lengths(_ steps: [CGFloat], byName: Bool = true, @ViewBuilder _ rows: () -> some View) -> [Int] {
        window.frame = CGRect(x: 0, y: 0, width: 402, height: 874)
        let h = Heard()
        let c = UIHostingController(rootView: Lengths(heard: h, rows: rows))
        // As much room as a whole iPhone 17 has over and under it
        let empty = UIViewController()
        window.rootViewController = empty
        window.layoutIfNeeded()
        let has = empty.view.safeAreaInsets
        (c.additionalSafeAreaInsets.top, c.additionalSafeAreaInsets.bottom) = (62 - has.top, 34 - has.bottom)
        window.rootViewController = c
        func said() -> Int { for _ in 0..<4 { window.layoutIfNeeded() }; return h.all.last.flatMap { Int($0) } ?? 0 }
        return [said()] + steps.map { s in
            if byName { h.to?(Int(s)) } else { h.toY?(s) }
            return said()
        }
    }
    func testAListThatScrolls() {
        let h = Heard()
        window.rootViewController = UIHostingController(rootView: List(0..<60) { Row(i: $0, heard: h) })
        _ = said(h)
        let v = scroll(in: window)!
        v.contentOffset.y = 2000
        XCTAssertEqual(said(h), ["made", "goes", "comes"])
        v.contentOffset.y = 0
        XCTAssertEqual(said(h), ["goes", "comes"])
    }
    /// Those that nobody has seen are as long as all were that stood in their place so far, each time that they did. The numbers are Apple's.
    func testHowLongAStackSaysThatItIs() {
        func row(_ i: Int, _ high: CGFloat) -> some View { Color.gray.frame(height: high).id(i) }
        XCTAssertEqual(lengths([3, 12, 20, 35, 30, 60, 0]) { ScrollView { LazyVStack(spacing: 0) { ForEach(0..<100) { row($0, CGFloat(30 + $0 % 7 * 20)) } } } }, [7711, 7711, 7711, 8492, 8492, 8492, 8492, 8492])
        // Where a value says where to, it is told each time.
        XCTAssertEqual(lengths((1...12).map { CGFloat($0) * 130 }, byName: false) { ScrollView { LazyVStack(spacing: 0) { ForEach(0..<100) { row($0, CGFloat(30 + $0 * 37 % 11 * 10)) } } } },
                       [7848, 7884, 7791, 7871, 7868, 7896, 7889, 7976, 8014, 7947, 7928, 7959, 7940])
    }
    func testHowLongAListSaysThatItIs() {
        XCTAssertEqual(lengths([3, 12, 20, 35, 30, 60, 0, 99, 50]) { List(0..<100, id: \.self) { i in Color.gray.frame(height: CGFloat(30 + i % 7 * 20)).id(i) } }.dropFirst(), [5815, 6447, 7031, 7743, 7983, 8575, 8575, 9563, 10175])
    }
    /// What a name leads to may be in a section that isn't there yet, and what comes first counts.
    func testANameInASectionFurtherDown() throws {
        let all = lengths([3, 60, 12]) { ScrollView { LazyVStack(spacing: 0) { ForEach(0..<10, id: \.self) { s in Section { ForEach(s * 10..<s * 10 + 10, id: \.self) { Color.gray.frame(height: CGFloat(30 + $0 % 7 * 20)).id($0) } } header: { Color.gray.frame(height: 33) } } } } }
        // The first header doesn't count, the first row does; then the header and ten rows that are in sight, three times.
        XCTAssertEqual(all[0], Int((813 + 99 * (30 + 3 * 813) / 34 as CGFloat).rounded(.up)))
        // Row 12: two headers and twelve rows are before it.
        XCTAssertEqual(try XCTUnwrap(scroll(in: window)).contentOffset.y, 2 * 33 + 980 - 62, accuracy: 0.34)
    }
    func testAGridGoesByItsRows() throws {
        XCTAssertEqual(lengths([3, 12]) { ScrollView { LazyVGrid(columns: [GridItem(), GridItem()], spacing: 0) { ForEach(0..<100) { Color.gray.frame(height: CGFloat(40 + $0 % 5 * 20)).id($0) } } } }.map { $0 / 1000 }, [4, 4, 4])
        // A cell that is lower than its row stands in the middle of it, and it is the row that goes to the top.
        XCTAssertEqual(try XCTUnwrap(scroll(in: window)).contentOffset.y, 478, accuracy: 0.34)
    }
    /// Three columns and two gaps add up to 401.99999999999994, which is the same room as 402: all is in its place at once, and canvases are drawn.
    func testAGridWhoseColumnsDontAddUp() {
        final class Count { var drawn = 0, placed = 0 }
        struct Counting: Layout {
            let n: Count
            func sizeThatFits(proposal p: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize { subviews[0].sizeThatFits(p) }
            func placeSubviews(in r: CGRect, proposal p: ProposedViewSize, subviews: Subviews, cache: inout ()) { n.placed += 1; subviews[0].place(at: r.origin, proposal: p) }
        }
        let n = Count(), w = UIWindow(frame: CGRect(x: 0, y: 0, width: 402, height: 874))
        w.rootViewController = UIHostingController(rootView: ScrollView {
            VStack {
                Counting(n: n) { Canvas { _, _ in n.drawn += 1 }.frame(height: 140) }
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 2), count: 3), spacing: 2) { ForEach(0..<12) { _ in Color.gray.aspectRatio(1, contentMode: .fit) } }
            }
        }.ignoresSafeArea(edges: .top))
        w.isHidden = false
        w.layoutIfNeeded()
        XCTAssertEqual(n.drawn, 1)
        XCTAssertLessThan(n.placed, 10)
        w.isHidden = true
    }
}
