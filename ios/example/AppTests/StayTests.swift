import SwiftUI
import UIKit
import XCTest

/// What is in sight of a lazy container stays where it is as other elements come, go and grow above it, and the scroll view goes along: as on Apple's.
@MainActor final class StayTests: XCTestCase {
    fileprivate struct Item: Identifiable { let id: Int; var high: CGFloat = 40 }
    @Observable @MainActor final class Model {
        fileprivate var items = (0..<400).map { Item(id: $0) }
        @ObservationIgnored var spots: [Int: CGFloat] = [:]
    }
    private enum Kind { case stack, grid }
    private struct Rows: View {
        let model: Model, kind: Kind
        func row(_ item: Item) -> some View {
            Color(white: Double(item.id % 10) / 10).frame(height: item.high)
                .onGeometryChange(for: CGFloat.self) { $0.frame(in: .global).minY } action: { model.spots[item.id] = $0 }
                .onDisappear { model.spots[item.id] = nil }
        }
        var rows: some View { ForEach(model.items) { row($0) } }
        var body: some View {
            ScrollView {
                switch kind {
                case .stack: LazyVStack { rows }
                case .grid: LazyVGrid(columns: [GridItem(), GridItem(), GridItem()]) { rows }
                }
            }.ignoresSafeArea()
        }
    }
    private var window: UIWindow!
    override func setUp() async throws { window = UIWindow(frame: CGRect(x: 0, y: 0, width: 300, height: 400)); window.isHidden = false }
    override func tearDown() async throws { window.isHidden = true }
    private func scroll(in v: UIView) -> UIScrollView? { v as? UIScrollView ?? v.subviews.lazy.compactMap { self.scroll(in: $0) }.first }
    private func wait() { RunLoop.main.run(until: Date() + 0.05) }
    /// How far the scroll view and a row in sight have gone by what is done to the elements.
    private func goes(_ row: Int, _ kind: Kind = .stack, uneven: Bool = false, _ change: (Model) -> Void) -> [CGFloat] {
        let model = Model()
        if uneven { for i in model.items.indices { model.items[i].high = [30, 50, 90, 30, 140, 40][i % 6] } }
        window.rootViewController = UIHostingController(rootView: Rows(model: model, kind: kind))
        wait()
        let v = scroll(in: window)!
        for k in 1...6 { v.contentOffset.y = CGFloat(k) * 250; wait() }
        let was = model.spots[row] ?? .nan
        change(model)
        wait()
        return [v.contentOffset.y - 1500, (model.spots[row] ?? .nan) - was]
    }
    func testRowsAboveComeAndGo() {
        XCTAssertEqual(goes(34) { $0.items.insert(Item(id: 1000, high: 60), at: 0) }, [48, 0])
        XCTAssertEqual(goes(34) { $0.items.insert(contentsOf: (0..<5).map { Item(id: 1000 + $0, high: 60) }, at: 2) }, [240, 0])
        XCTAssertEqual(goes(34) { $0.items.removeFirst(10) }, [-480, 0])
        XCTAssertEqual(goes(34) { m in m.items.removeAll { [1, 3, 5].contains($0.id) } }, [-144, 0])
        XCTAssertEqual(goes(34) { $0.items.append($0.items.remove(at: 2)) }, [-48, 0])
        XCTAssertEqual(goes(22, uneven: true) { $0.items.insert(Item(id: 1000, high: 60), at: 2) }[1], 0, accuracy: 0.34)
        // Below it nothing has to go along.
        XCTAssertEqual(goes(33) { $0.items.insert(Item(id: 1000, high: 60), at: 36) }, [0, 0])
        XCTAssertEqual(goes(33) { $0.items.remove(at: 36) }, [0, 0])
        XCTAssertEqual(goes(34) { $0.items.reverse() }[0], 0)
        XCTAssertEqual(goes(31) { $0.items.remove(at: 32) }, [0, 0])
        // Where every other one goes nobody stays.
        XCTAssertEqual(goes(34) { $0.items.removeAll { $0.id % 2 == 1 } }[0], 0)
        // In a grid it is the row that stays: three more are one of those.
        XCTAssertEqual(goes(96, .grid) { $0.items.insert(contentsOf: (0..<3).map { Item(id: 1000 + $0) }, at: 0) }, [48, 0])
    }
    /// As far down as on the screen of an iPhone, with room for a bar over it: how far the scroll view and a row in sight go by what is done, as iOS 27.2 said.
    private func says(from at: CGFloat, _ row: Int, rows: Int = 400, _ change: (Model) -> Void) -> [CGFloat] {
        window.frame.size = CGSize(width: 402, height: 874)
        let model = Model()
        model.items.removeLast(400 - rows)
        window.rootViewController = UIHostingController(rootView: Rows(model: model, kind: .stack).contentMargins(.top, 62, for: .scrollContent))
        wait()
        let v = scroll(in: window)!
        for k in 1...10 { v.contentOffset.y = at * CGFloat(k) / 10 - 62; wait() }
        let was = model.spots[row] ?? .nan
        change(model)
        wait()
        return [v.contentOffset.y + 62 - at, (model.spots[row] ?? .nan) - was].map { $0.rounded() }
    }
    func testWhoStays() {
        let new = Item(id: 1000, high: 60)
        // Where all begins is in sight nobody stays.
        for at in [1, 20, 60] as [CGFloat] {
            XCTAssertEqual(says(from: at, 3) { $0.items.insert(new, at: 0) }, [0, 68])
            XCTAssertEqual(says(from: at, 3) { $0.items.removeFirst() }, [0, -48])
        }
        XCTAssertEqual(says(from: 110, 3) { $0.items.insert(new, at: 0) }[1], 0)
        XCTAssertEqual(says(from: 110, 3) { $0.items.removeFirst() }, [-48, 0])
        // It is the first of a page before those in sight: what comes or goes behind that one moves them.
        XCTAssertEqual(says(from: 1500, 34) { $0.items.remove(at: 24) }, [0, -48])
        XCTAssertEqual(says(from: 1500, 34) { $0.items.insert(new, at: 24) }[0], 0)
        XCTAssertEqual(says(from: 1500, 34) { $0.items.removeFirst(10) }, [-480, 0])
        XCTAssertEqual(says(from: 1500, 34) { $0.items.insert($0.items.remove(at: 31), at: 0) }, [48, -48])
        // Of every other one it is the one that now stands where the first did.
        XCTAssertEqual(says(from: 1500, 36) { m in m.items.removeAll { $0.id < 31 && $0.id % 2 == 1 } }, [-624, -96])
        XCTAssertEqual(says(from: 1500, 34) { $0.items.insert(contentsOf: (0..<40).map { Item(id: 1000 + $0, high: 60) }, at: 0) }[1], 0)
        XCTAssertEqual(says(from: 1500, 34) { $0.items.insert(contentsOf: (0..<100).map { Item(id: 1000 + $0, high: 60) }, at: 0) }[0], 0)
        // At the end, which comes nearer with it, no row moves either.
        XCTAssertEqual(says(from: 60 * 48 - 8 - 812, 50, rows: 60) { $0.items.removeFirst() }, [-48, 0])
    }
    @MainActor private final class Hand { var to: ((Int) -> Void)? }
    private struct Jumps: View {
        let hand: Hand
        var body: some View { ScrollViewReader { p in ScrollView { LazyVStack { ForEach(0..<1000, id: \.self) { _ in Color.red.frame(height: 40) } } }.ignoresSafeArea().onAppear { hand.to = { p.scrollTo($0, anchor: .top) } } } }
    }
    /// From where all begins a jump beyond what has no view counts one gap more, whether the row itself was seen before or not; from elsewhere it doesn't.
    func testAGapMoreFromTheBeginning() {
        let hand = Hand()
        window.rootViewController = UIHostingController(rootView: Jumps(hand: hand))
        wait()
        let v = scroll(in: window)!
        func goes(_ n: Int) -> CGFloat { hand.to?(n); wait(); wait(); return v.contentOffset.y }
        XCTAssertEqual(goes(500), 24_008)
        v.contentOffset.y = 0
        wait()
        XCTAssertEqual(goes(500), 24_008)
        XCTAssertEqual(goes(200), 9600)
        XCTAssertEqual(goes(700), 33_600)
        XCTAssertEqual(goes(0), 0)
    }
    /// With an animation too nothing in sight moves, not even on the way.
    func testNothingMovesOnTheWay() {
        func picture() -> Data { UIGraphicsImageRenderer(bounds: window.bounds).pngData { _ in window.drawHierarchy(in: window.bounds, afterScreenUpdates: false) } }
        let model = Model()
        window.rootViewController = UIHostingController(rootView: Rows(model: model, kind: .stack))
        wait()
        let v = scroll(in: window)!
        v.showsVerticalScrollIndicator = false
        v.contentOffset.y = 1500
        wait()
        let was = picture()
        withAnimation(.linear(duration: 0.4)) { model.items.insert(Item(id: 1000), at: 2) }
        for _ in 0..<12 { wait(); XCTAssertEqual(picture(), was) }
        XCTAssertEqual(v.contentOffset.y, 1548)
    }
    func testOneAboveThatGrowsIsNotAsked() {
        XCTAssertEqual(goes(34) { $0.items[2].high = 100 }, [0, 0])
        // Nor is it once others came before it.
        let more = goes(34) { m in m.items.insert(Item(id: 1000, high: 60), at: 2); self.wait(); m.items[3].high = 100 }
        XCTAssertEqual(more, [48, 0])
    }
}
