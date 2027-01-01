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
