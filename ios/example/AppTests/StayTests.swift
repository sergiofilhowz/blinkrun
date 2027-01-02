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
