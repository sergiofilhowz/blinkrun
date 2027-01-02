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
        XCTAssertEqual(goes(34) { $0.items.removeFirst(5) }, [-240, 0])
        // Of more than are in sight none of these stands any more where one of them did, and nobody stays.
        XCTAssertEqual(goes(34) { $0.items.removeFirst(10) }[0], 0)
        XCTAssertEqual(goes(34) { m in m.items.removeAll { [1, 3, 5].contains($0.id) } }, [-144, 0])
        // Where all is as long as it was nobody stays.
        XCTAssertEqual(goes(34) { $0.items.append($0.items.remove(at: 2)) }, [0, -48])
        XCTAssertEqual(goes(34) { $0.items.removeFirst(); $0.items.append(Item(id: 1000)) }, [0, -48])
        XCTAssertEqual(goes(34) { $0.items.removeFirst(2); $0.items.append(Item(id: 1000)) }, [-96, 0])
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
    /// Rows that are out of sight since others went say so, and so do those that are gone, wherever they were.
    func testWhoIsOutOfSightSaysSo() {
        @Observable @MainActor final class Rows { var all = Array(0..<400); @ObservationIgnored var shown: Set<Int> = [] }
        struct Page: View {
            let rows: Rows
            var body: some View { ScrollView { LazyVStack(spacing: 0) { ForEach(rows.all, id: \.self) { i in Color.red.frame(height: 40).onAppear { rows.shown.insert(i) }.onDisappear { rows.shown.remove(i) } } } } }
        }
        func shows(from at: [CGFloat], _ change: (Rows) -> Void) -> (ClosedRange<Int>?, CGFloat) {
            let rows = Rows()
            window.frame.size = CGSize(width: 300, height: 600)
            window.rootViewController = UIHostingController(rootView: Page(rows: rows).ignoresSafeArea())
            wait()
            let v = scroll(in: window)!
            for y in at { v.contentOffset.y = y; wait() }
            change(rows)
            wait()
            return (rows.shown.min().map { $0...rows.shown.max()! }, v.contentOffset.y)
        }
        func near(_ r: (ClosedRange<Int>?, CGFloat), _ rows: ClosedRange<Int>, at y: CGFloat, line: UInt = #line) {
            XCTAssertEqual(r.1, y, line: line)
            guard let some = r.0 else { return XCTFail("none shows", line: line) }
            // No further than a page from what is in sight.
            XCTAssertTrue(some.lowerBound >= rows.lowerBound - 15 && some.lowerBound <= rows.lowerBound && some.upperBound >= rows.upperBound && some.upperBound <= rows.upperBound + 15, "\(some)", line: line)
        }
        near(shows(from: [9800]) { _ in }, 245...259, at: 9800)
        near(shows(from: [9800]) { $0.all.removeFirst(100) }, 345...359, at: 9800)
        near(shows(from: [9800]) { $0.all = Array(250..<700) }, 495...509, at: 9800)
        // By steps, as a finger goes.
        let steps = Array(stride(from: CGFloat(15400), through: 6000, by: -200))
        near(shows(from: steps) { _ in }, 150...164, at: 6000)
        near(shows(from: steps) { $0.all = Array(1000..<1200) }, 1150...1164, at: 6000)
        // What is shorter than that leaves the scroll view where it is, and nothing shows.
        for some in [1000..<1030, 1000..<1003, 0..<0] { XCTAssertNil(shows(from: [15400, 15000, 14600, 14200, 13800, 6000]) { $0.all = Array(some) }.0) }
    }
    /// Each row says where it is and which it is, as others come before it where all begins.
    func testRowsSayWhereTheyAreAsOthersCome() {
        struct Stand: Equatable { let top: CGFloat, index: Int }
        @Observable @MainActor final class Rows { var all = Array(100..<200); @ObservationIgnored var stands: [Int: Stand] = [:]; @ObservationIgnored var told = 0 }
        struct Page: View {
            let rows: Rows
            var body: some View {
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(Array(rows.all.enumerated()), id: \.element) { i, one in
                            Color.red.frame(height: 48).onGeometryChange(for: Stand.self) { Stand(top: $0.frame(in: .named("rows")).minY, index: i) } action: { rows.stands[one] = $0; rows.told += 1 }
                        }
                    }
                    .coordinateSpace(.named("rows"))
                }
            }
        }
        let rows = Rows()
        window.frame.size = CGSize(width: 300, height: 600)
        window.rootViewController = UIHostingController(rootView: Page(rows: rows).ignoresSafeArea())
        wait()
        XCTAssertEqual(rows.stands[103], Stand(top: 144, index: 3))
        rows.all.insert(99, at: 0)
        wait()
        XCTAssertEqual(rows.stands[103], Stand(top: 192, index: 4))
        rows.all.insert(98, at: 0)
        wait()
        XCTAssertEqual(rows.stands[103], Stand(top: 240, index: 5))
    }
    /// A row that went out of sight says nothing any more of where it is.
    func testWhoWentSaysNotWhereItIs() {
        @MainActor final class Spots { var all: [Int: CGFloat] = [:] }
        let spots = Spots()
        window.frame.size = CGSize(width: 300, height: 600)
        window.rootViewController = UIHostingController(rootView: ScrollView { LazyVStack(spacing: 0) { ForEach(0..<400, id: \.self) { i in
            Color.red.frame(height: 40).onGeometryChange(for: CGFloat.self) { $0.frame(in: .global).minY } action: { spots.all[i] = $0 }.onDisappear { spots.all[i] = nil }
        } } }.ignoresSafeArea())
        wait()
        for y in stride(from: CGFloat(250), through: 5000, by: 250) { scroll(in: window)!.contentOffset.y = y; RunLoop.main.run(until: Date() + 0.02) }
        wait()
        XCTAssertGreaterThanOrEqual(spots.all.keys.min()!, 110)
        XCTAssertEqual(spots.all[125], 0)
        XCTAssertLessThanOrEqual(spots.all.keys.max()!, 155)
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
        XCTAssertEqual(says(from: 1500, 34) { $0.items.insert(new, at: 24) }, [48, 0])
        XCTAssertEqual(says(from: 1500, 34) { $0.items.remove(at: 29) }, [-48, 0])
        // Behind the first in sight what comes and goes moves the others.
        XCTAssertEqual(says(from: 1500, 34) { $0.items.insert(new, at: 31) }, [0, 68])
        XCTAssertEqual(says(from: 1500, 34) { $0.items.remove(at: 31) }, [0, -48])
        // The one that stays is the first that now stands where one of those in sight did.
        XCTAssertEqual(says(from: 1500, 48) { $0.items.removeFirst(18) }, [-864, 0])
        XCTAssertEqual(says(from: 1500, 48) { $0.items.removeFirst(20) }[0], 0)
        XCTAssertEqual(says(from: 1500, 34) { $0.items.insert(contentsOf: (0..<18).map { Item(id: 1000 + $0, high: 60) }, at: 0) }, [864, 0])
        XCTAssertEqual(says(from: 1500, 34) { $0.items.insert(contentsOf: (0..<25).map { Item(id: 1000 + $0, high: 60) }, at: 0) }[0], 0)
        // At the end, which comes nearer with it, no row moves either.
        XCTAssertEqual(says(from: 60 * 48 - 8 - 812, 50, rows: 60) { $0.items.removeFirst() }, [-48, 0])
    }
    private struct Part: Identifiable { let id: Int; var items: [Item] }
    @Observable @MainActor private final class Parts {
        var all = (0..<40).map { p in Part(id: p, items: (0..<10).map { Item(id: p * 10 + $0) }) }
        @ObservationIgnored var spots: [Int: CGFloat] = [:]
    }
    private struct Sections: View {
        let model: Parts, heads: Bool
        private func rows(_ p: Part) -> some View {
            ForEach(p.items) { i in
                Color.gray.frame(height: i.high).onGeometryChange(for: CGFloat.self) { $0.frame(in: .global).minY } action: { model.spots[i.id] = $0 }.onDisappear { model.spots[i.id] = nil }
            }
        }
        var body: some View {
            ScrollView { LazyVStack { ForEach(model.all) { p in if heads { Section { rows(p) } header: { Color.yellow.frame(height: 20) } } else { Section { rows(p) } } } } }.ignoresSafeArea()
        }
    }
    /// Rows of a section, and whole sections, come and go above as those of a single ForEach do.
    func testSectionsAboveComeAndGo() {
        func goes(_ heads: Bool, _ change: (Parts) -> Void) -> [CGFloat] {
            window.frame.size = CGSize(width: 402, height: 874)
            let model = Parts()
            window.rootViewController = UIHostingController(rootView: Sections(model: model, heads: heads))
            wait()
            let v = scroll(in: window)!
            for k in 1...8 { v.contentOffset.y = CGFloat(k) * 100; wait() }
            let row = 22, was = model.spots[row] ?? .nan
            change(model)
            wait()
            return [v.contentOffset.y - 800, (model.spots[row] ?? .nan) - was].map { $0.rounded() }
        }
        for heads in [true, false] {
            let long: CGFloat = heads ? 508 : 480
            XCTAssertEqual(goes(heads) { $0.all[0].items.remove(at: 2) }, [-48, 0])
            XCTAssertEqual(goes(heads) { $0.all[1].items.removeFirst() }, [-48, 0])
            XCTAssertEqual(goes(heads) { $0.all.removeFirst() }, [-long, 0])
            XCTAssertEqual(goes(heads) { $0.all.insert(Part(id: 100, items: (0..<10).map { Item(id: 1000 + $0) }), at: 0) }[1], 0)
        }
        XCTAssertEqual(goes(false) { $0.all.insert(Part(id: 100, items: (0..<10).map { Item(id: 1000 + $0) }), at: 0) }, [480, 0])
        XCTAssertEqual(goes(false) { $0.all[0].items.insert(Item(id: 1000, high: 60), at: 2) }, [48, 0])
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
    /// How long the whole is goes by the first two things first, and by all that were there only once that makes another tenth. What is over the first
    /// row counts as long as it is, and headers that nobody has seen yet as rows.
    func testHowLongSectionsAre() {
        func long(head: CGFloat, first: CGFloat = 40) -> [CGFloat] {
            struct Shown: View {
                let head: CGFloat, first: CGFloat
                var body: some View {
                    ScrollView {
                        LazyVStack(spacing: 0) {
                            ForEach(0..<50, id: \.self) { k in
                                Section { ForEach(0..<20, id: \.self) { Color.gray.frame(height: k == 0 && $0 == 0 ? first : 40) } } header: { Color.yellow.frame(height: head) } footer: { Color.blue.frame(height: 40) }
                            }
                        }
                    }.id(head + first)
                }
            }
            window.frame.size = CGSize(width: 402, height: 812)
            let c = UIHostingController(rootView: Shown(head: 40, first: 40))
            window.rootViewController = c
            wait()
            c.rootView = Shown(head: head, first: first)
            wait()
            let v = scroll(in: window)!, was = v.contentSize.height
            for k in 1...6 { v.contentOffset.y = CGFloat(k) * 400; wait() }
            return [was, v.contentSize.height]
        }
        XCTAssertEqual(long(head: 50), [44_010, 44_010])
        XCTAssertEqual(long(head: 20), [43_980, 43_980])
        XCTAssertEqual(long(head: 100), [44_060, 44_060])
        // By the first row alone it would be 54,990.
        XCTAssertEqual(long(head: 40, first: 50)[0], 44_763, accuracy: 100)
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
