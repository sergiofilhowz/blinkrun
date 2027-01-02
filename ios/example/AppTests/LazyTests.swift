import SwiftUI
import UIKit
import XCTest

/// What the rows of a lazy container say as it scrolls, and when, next to what is said of the scroll itself. It is as on Apple's.
@MainActor final class LazyTests: XCTestCase {
    private final class Heard { var all: [String] = [] }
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
    /// What is in an element that never showed is counted and found by its name: the rows of a section, what is over them, and a `ForEach` in another.
    func testWhatNeverShowedIsKnown() throws {
        final class Hand { var to: ((AnyHashable) -> Void)? }
        struct Sections: View {
            let hand: Hand, rows: (Int) -> Int
            var body: some View {
                ForEach(0..<50, id: \.self) { s in Section { ForEach(0..<rows(s), id: \.self) { Text("Row \(s) \($0)").frame(height: 40) } } header: { Text("Head \(s)").id("head \(s)") } }
            }
        }
        func show(_ v: some View, _ hand: Hand) -> UIScrollView {
            window.rootViewController = UIHostingController(rootView: ScrollViewReader { p in v.onAppear { hand.to = { p.scrollTo($0, anchor: .top) } } })
            window.layoutIfNeeded()
            RunLoop.main.run(until: Date() + 0.05)
            return scroll(in: window)!
        }
        func top(_ v: UIScrollView) -> CGFloat { window.layoutIfNeeded(); RunLoop.main.run(until: Date() + 0.05); return v.contentOffset.y + v.adjustedContentInset.top }
        // As Apple's simulator has it: rows of 70 points, taken for 52 until they show; what is over them has 62.33 and is taken for 50.
        let hand = Hand()
        var v = show(List { Sections(hand: hand) { _ in 20 } }.listStyle(.plain), hand)
        let seen = (v.contentSize.height - 50 * 1090 - 12.33) / 18
        XCTAssertEqual(seen, 6, accuracy: 0.1)
        hand.to?("head 30")
        XCTAssertEqual(top(v), 30 * 1090 + 12.33 + seen * 18 + 22, accuracy: 70)
        // Sections of other lengths are each as long as they say.
        v = show(List { Sections(hand: hand) { $0 == 49 ? 1000 : 1 } }.listStyle(.plain), hand)
        XCTAssertEqual(v.contentSize.height, 50 * 50 + 1049 * 52, accuracy: 300)
        v = show(ScrollView { LazyVStack(spacing: 0) { ForEach(0..<100, id: \.self) { a in ForEach(0..<a, id: \.self) { b in Color.red.frame(height: 40).id("row \(a) \(b)") } } } }, hand)
        XCTAssertEqual(v.contentSize.height, 99 * 100 / 2 * 40)
        hand.to?("row 70 3")
        XCTAssertEqual(top(v), (70 * 69 / 2 + 3) * 40)
        // Nothing moves only because others turn out to be wider than the first were.
        v = show(ScrollView(.horizontal) { LazyHStack { ForEach(0..<1000, id: \.self) { Color.red.frame(width: 40 + CGFloat($0), height: 40) } } }, hand)
        for _ in 0..<5 { v.contentOffset.x += 700; window.layoutIfNeeded() }
        XCTAssertEqual(v.contentOffset.x, 3500)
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
}
