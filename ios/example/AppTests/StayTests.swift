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
        XCTAssertEqual(shows(from: [6000]) { $0.all = [] }.1, 0)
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
    /// What a position names is brought to its place as others come and go before it, where all of a lazy stack is there to be scrolled to.
    func testWhatIsNamedStays() {
        @Observable @MainActor final class Lanes { var all = Array(30..<38); var at: Int? = 30 }
        struct Row: View {
            @Bindable var lanes: Lanes
            let isTarget: Bool
            var body: some View {
                ScrollView(.horizontal) { LazyHStack(spacing: 0) { ForEach(lanes.all, id: \.self) { _ in Color.red.frame(width: 150, height: 200) } }.scrollTargetLayout(isEnabled: isTarget) }.scrollTargetBehavior(.viewAligned).scrollPosition(id: $lanes.at)
            }
        }
        func goes(at id: Int?, by x: CGFloat? = nil, isTarget: Bool = true, _ change: (inout [Int]) -> Void) -> [CGFloat] {
            let lanes = Lanes()
            lanes.at = id
            window.frame.size = CGSize(width: 402, height: 600)
            window.rootViewController = UIHostingController(rootView: Row(lanes: lanes, isTarget: isTarget))
            wait()
            let v = scroll(in: window)!
            if let x { v.contentOffset.x = x; wait() }
            let was = v.contentOffset.x
            change(&lanes.all)
            wait()
            XCTAssertEqual(lanes.at, id)
            return [was, v.contentOffset.x]
        }
        XCTAssertEqual(goes(at: 30) { $0.insert(40, at: 0) }, [0, 150])
        XCTAssertEqual(goes(at: 30) { $0.insert(contentsOf: [40, 41], at: 0) }, [0, 300])
        XCTAssertEqual(goes(at: 30) { $0.removeFirst() }, [0, 0])
        XCTAssertEqual(goes(at: 30) { $0.insert(40, at: 1) }, [0, 0])
        XCTAssertEqual(goes(at: 30) { $0.append($0.removeFirst()) }, [0, 798])
        XCTAssertEqual(goes(at: 32) { $0.insert(40, at: 0) }, [300, 450])
        XCTAssertEqual(goes(at: 32) { $0.removeFirst() }, [300, 150])
        XCTAssertEqual(goes(at: 32) { $0.removeLast() }, [300, 300])
        XCTAssertEqual(goes(at: 30, by: 40) { $0.insert(40, at: 0) }, [40, 150])
        XCTAssertEqual(goes(at: 30, by: 40) { $0.removeLast() }, [40, 0])
        XCTAssertEqual(goes(at: nil) { $0.insert(40, at: 0) }, [0, 0])
        XCTAssertEqual(goes(at: 30, isTarget: false) { $0.insert(40, at: 0) }, [0, 0])
    }
    /// Code puts it elsewhere, and then others come: what is named stays where it is seen, and is brought to its place from further away.
    func testWhatIsNamedAndElsewhere() {
        @Observable @MainActor final class Lanes { var all = Array(30..<46); var at: Int? = 30 }
        struct Row: View {
            @Bindable var lanes: Lanes
            let isAligned: Bool
            var body: some View {
                let s = ScrollView(.horizontal) { LazyHStack(spacing: 0) { ForEach(lanes.all, id: \.self) { _ in Color.red.frame(width: 300, height: 200) } }.scrollTargetLayout() }.scrollPosition(id: $lanes.at)
                if isAligned { s.scrollTargetBehavior(.viewAligned) } else { s }
            }
        }
        enum Step { case put(CGFloat), before, two, last, goes, name(Int) }
        func goes(_ isAligned: Bool, _ steps: Step...) -> [CGFloat] {
            let lanes = Lanes()
            window.frame.size = CGSize(width: 402, height: 600)
            window.rootViewController = UIHostingController(rootView: Row(lanes: lanes, isAligned: isAligned))
            wait()
            let v = scroll(in: window)!
            var next = 50
            return steps.map {
                switch $0 {
                case .put(let x): v.contentOffset.x = x
                case .before: lanes.all.insert(next, at: 0); next += 1
                case .two: lanes.all.insert(contentsOf: [next, next + 1], at: 0); next += 2
                case .last: lanes.all.append(next); next += 1
                case .goes: lanes.all.removeFirst()
                case .name(let n): lanes.at = n
                }
                wait()
                return v.contentOffset.x
            }
        }
        for isAligned in [false, true] {
            let one: CGFloat = isAligned ? 300 : 340
            XCTAssertEqual(goes(isAligned, .put(40), .before, .before), [40, one, one + 300])
            XCTAssertEqual(goes(isAligned, .put(300), .before, .before), [300, 600, 900])
            XCTAssertEqual(goes(isAligned, .put(1000), .before, .before), [1000, 300, 600])
            XCTAssertEqual(goes(isAligned, .before, .put(40), .before, .before), [300, 40, one, one + 300])
            XCTAssertEqual(goes(isAligned, .put(1000), .last, .before), [1000, 0, 300])
            XCTAssertEqual(goes(isAligned, .before, .put(1000), .name(33), .before, .before), [300, 1000, 1098, isAligned ? 1500 : 1398, isAligned ? 1800 : 1698])
            XCTAssertEqual(goes(isAligned, .before, .put(1000), .before, .put(0), .goes, .before), [300, 1000, 600, 0, 300, 600])
            XCTAssertEqual(goes(isAligned, .before, .put(1000), .two, .goes), [300, 1000, 900, 600])
        }
    }
    /// What one window changes while it is laid out is in its place in another one before anybody else has the thread.
    func testAnotherWindowGoesAlong() {
        @Observable @MainActor final class Both { var all: [Int] = []; var on = false }
        var log: [String] = []
        struct Shows: View { let both: Both, name: String, say: (String) -> Void; var body: some View { ZStack { ForEach(both.all, id: \.self) { _ in Color.red.onAppear { say(name) } } } } }
        struct Asks: View {
            let both: Both, say: (String) -> Void
            var body: some View {
                ZStack { Color.clear.onChange(of: both.on) { both.all.append(both.all.count); DispatchQueue.main.async { say("block") } }; Shows(both: both, name: "asker", say: say) }
            }
        }
        for isLower in [true, false] {
            let both = Both(), other = UIWindow(frame: window.frame)
            other.windowLevel = isLower ? .normal - 1 : .normal + 1
            other.rootViewController = UIHostingController(rootView: Shows(both: both, name: "other", say: { log.append($0) }))
            window.rootViewController = UIHostingController(rootView: Asks(both: both, say: { log.append($0) }))
            other.isHidden = false
            wait()
            log = []
            both.on.toggle()
            wait()
            XCTAssertEqual(log.last, "block")
            XCTAssertEqual(Set(log), ["asker", "other", "block"])
            other.isHidden = true
        }
    }
    /// The page that is named goes, and another takes its place: who is asked for then comes.
    func testAnotherPageComesAfterTheNamedOneWent() {
        @Observable @MainActor final class Lanes { var all = [2, 3, 4]; var at: Int? = 3 }
        struct Row: View {
            @Bindable var lanes: Lanes
            var body: some View {
                VStack(spacing: 0) {
                    Color.blue.frame(height: 40)
                    ScrollView(.horizontal) { LazyHStack(spacing: 0) { ForEach(lanes.all, id: \.self) { _ in Color.red.frame(maxWidth: .infinity, maxHeight: .infinity).containerRelativeFrame(.horizontal) } }.scrollTargetLayout() }
                        .scrollTargetBehavior(.paging).scrollPosition(id: $lanes.at)
                }
            }
        }
        let lanes = Lanes()
        window.frame.size = CGSize(width: 402, height: 600)
        window.rootViewController = UIHostingController(rootView: Row(lanes: lanes))
        wait()
        let v = scroll(in: window)!
        XCTAssertEqual(v.contentOffset.x, 402)
        // (A stack asks the row how low it may be, and then gives it its room.)
        lanes.all.remove(at: 1)
        wait()
        XCTAssertEqual(v.contentOffset.x, 402)
        lanes.at = 4
        wait()
        XCTAssertEqual(v.contentOffset.x, 402)
        withAnimation(.easeInOut(duration: 0.3)) { lanes.at = 2 }
        RunLoop.main.run(until: Date() + 0.6)
        XCTAssertEqual(v.contentOffset.x, 0)
    }
    /// Who stands at the end goes along with it as rows come before, and who stands past it no further than that. All goes by whole px.
    func testPastTheEnd() {
        @Observable @MainActor final class Rows { var all = Array(100..<200) }
        struct Page: View { let rows: Rows; var body: some View { ScrollView { LazyVStack(spacing: 0) { ForEach(rows.all, id: \.self) { _ in Color.red.frame(height: 48) } } } } }
        func goes(past: CGFloat, above: Int) -> [CGFloat] {
            let rows = Rows()
            window.frame.size = CGSize(width: 300, height: 800)
            window.rootViewController = UIHostingController(rootView: Page(rows: rows).ignoresSafeArea())
            wait()
            let v = scroll(in: window)!
            for _ in 0..<2 { v.contentOffset.y = v.contentSize.height - v.bounds.height; wait() }
            v.contentOffset.y += past
            wait()
            rows.all.insert(contentsOf: 0..<above, at: 0)
            wait()
            return [v.contentSize.height - 4800, v.contentOffset.y - 4000]
        }
        XCTAssertEqual(goes(past: 0, above: 1), [48, 48])
        XCTAssertEqual(goes(past: 0, above: 5), [240, 240])
        XCTAssertEqual(goes(past: 30, above: 1), [48, 48])
        XCTAssertEqual(goes(past: 60, above: 1), [48, 60])
        XCTAssertEqual(goes(past: 60, above: 5), [240, 240])
        XCTAssertEqual(goes(past: 200, above: 1), [48, 200])
        let v = UIScrollView(frame: CGRect(x: 0, y: 0, width: 300, height: 300))
        window.addSubview(v)
        XCTAssertEqual([10.1, 10.2, 10.5, 100.16].map { v.contentOffset.y = $0; return v.contentOffset.y }, [10, 31.0 / 3, 32.0 / 3, 100])
        v.bounds.origin.y = 10.1
        XCTAssertEqual(v.contentOffset.y, 10.1)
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

    /// New rows are made and have their places before anybody is told of the change, while the scroll view still stands where it did; a list makes them after that.
    func testWhatIsThereAsAChangeIsTold() async throws {
        @Observable @MainActor final class Rows {
            var all = ["x"]
            var news = 0
            @ObservationIgnored var log: [String] = []
            @ObservationIgnored var at: [String: GeometryProxy] = [:]
            @ObservationIgnored weak var scroll: UIScrollView?
            var places: String {
                let some = at.filter { all.contains($0.key) }.map { ($0.key, $0.value.frame(in: .global).minY) }.filter { $0.1 > -41 && $0.1 < 200 }.sorted { $0.1 < $1.1 }
                return "\(some.map { "\($0.0) \(Int($0.1))" }.joined(separator: " ")) at \(Int(scroll?.contentOffset.y ?? -1)) of \(Int(scroll?.contentSize.height ?? -1))"
            }
        }
        struct Row: View {
            let id: String, m: Rows
            var body: some View {
                let _ = m.log.append("body \(id)")
                Text(id).frame(maxWidth: .infinity).frame(height: 40)
                    .background(GeometryReader { p in let _ = m.at[id] = p; Color.clear })
                    .onGeometryChange(for: CGFloat.self, of: { $0.size.height }) { _ in m.log.append("size \(id)") }
                    .onAppear { m.log.append("came \(id)") }.onDisappear { m.log.append("went \(id)") }
            }
        }
        struct Whole: View {
            let m: Rows, isList: Bool
            private var rows: some View { ForEach(m.all, id: \.self) { Row(id: $0, m: m) } }
            var body: some View {
                Group { if isList { List { rows } } else { ScrollView { LazyVStack(spacing: 0) { rows } } } }
                    .overlay { ZStack {}.onChange(of: m.news) { m.log.append("news [\(m.places)]") } }
            }
        }
        func shows(_ m: Rows, isList: Bool = false) async throws -> UIWindow {
            let window = UIWindow(windowScene: UIApplication.shared.connectedScenes.first as! UIWindowScene)
            window.frame = CGRect(x: 0, y: 0, width: 300, height: 200)
            let c = UIHostingController(rootView: Whole(m: m, isList: isList))
            c.safeAreaRegions = []
            window.rootViewController = c
            window.makeKeyAndVisible()
            try await Task.sleep(for: .milliseconds(200))
            func look(_ v: UIView) -> UIScrollView? { (v as? UIScrollView) ?? v.subviews.lazy.compactMap(look).first }
            m.scroll = look(window)
            return window
        }
        func turn(_ m: Rows, _ f: () -> Void) async throws -> String {
            m.log = []
            f()
            m.news += 1
            try await Task.sleep(for: .milliseconds(200))
            return m.log.joined(separator: ", ")
        }
        var m = Rows(), w = try await shows(m), said = try await turn(m) { m.all = ["y"] }
        XCTAssertEqual(said, "body y, news [y 0 at 0 of 40], size y, came y, went x")
        said = try await turn(m) { m.all.append("b") }
        XCTAssertEqual(said, "body b, news [y 0 b 40 at 0 of 40], size b, came b")
        said = try await turn(m) { m.all.removeFirst() }
        XCTAssertEqual(said, "news [b 0 at 0 of 80], went y")
        w.isHidden = true
        m = Rows()
        m.all = (0..<60).map { "r\($0)" }
        w = try await shows(m)
        m.scroll!.contentOffset.y = 1000
        try await Task.sleep(for: .milliseconds(200))
        said = try await turn(m) { m.all.removeFirst(3) }
        XCTAssertTrue(said.contains("news [r27 -40 r28 0 r29 40 r30 80 r31 120 r32 160 at 1000 of 2400]"), said)
        w.isHidden = true
        m = Rows()
        w = try await shows(m, isList: true)
        said = try await turn(m) { m.all.append("b") }
        XCTAssertEqual(said.components(separatedBy: ", ").map { String($0.prefix(4)) }, ["news", "body", "size", "came"], said)
        w.isHidden = true
    }
}
