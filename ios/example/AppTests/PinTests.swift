import SwiftUI
@_spi(Fingers) @_spi(Modules) import UIKit
@_spi(Modules) import QuartzCore
import XCTest

/// Headers and footers that stay in sight while their section does, and sections in lazy grids.
@MainActor final class PinTests: XCTestCase {
    private final class Places { var all: [String: CGRect] = [:] }
    private var window: UIWindow!
    override func setUp() async throws { window = UIWindow(frame: CGRect(x: 0, y: 0, width: 300, height: 400)); window.isHidden = false }
    override func tearDown() async throws { window.isHidden = true }
    private func scroll(in v: UIView) -> UIScrollView? { v as? UIScrollView ?? v.subviews.lazy.compactMap { self.scroll(in: $0) }.first }
    private func show(_ v: some View) throws -> UIScrollView {
        window.rootViewController = UIHostingController(rootView: v.ignoresSafeArea())
        window.layoutIfNeeded()
        return try XCTUnwrap(scroll(in: window))
    }
    private struct Parts: View {
        let places: Places
        var rows = 10
        private func bar(_ name: String) -> some View { Color.yellow.frame(height: 30).onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { places.all[name] = $0 } }
        var body: some View {
            ForEach(0..<4) { i in
                Section { ForEach(0..<rows, id: \.self) { k in Color.gray.frame(height: 50).onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { places.all["row \(i).\(k)"] = $0 } } } header: { bar("head \(i)") } footer: { bar("foot \(i)") }
            }
        }
    }
    func testAHeaderStays() throws {
        let p = Places(), v = try show(ScrollView { LazyVStack(spacing: 0, pinnedViews: .sectionHeaders) { Parts(places: p) } })
        func heads(_ y: CGFloat) -> [CGFloat?] { v.contentOffset.y = y; window.layoutIfNeeded(); return ["head 0", "head 1"].map { p.all[$0].flatMap { $0.minY < 400 ? $0.minY : nil } } }
        // A section is 30 + 500 + 30 long.
        XCTAssertEqual(heads(0), [0, nil])
        XCTAssertEqual(heads(100), [0, nil])
        XCTAssertEqual(heads(300), [0, 260])
        // The last of its rows takes it along, and not the footer.
        XCTAssertEqual(heads(520), [-20, 40])
        XCTAssertEqual(heads(550), [-50, 10])
        XCTAssertEqual(heads(700).last, 0)
        XCTAssertEqual(heads(100).first, 0)
    }
    func testAFooterStays() throws {
        let p = Places(), v = try show(ScrollView { LazyVStack(spacing: 0, pinnedViews: [.sectionFooters]) { Parts(places: p) } })
        XCTAssertEqual(p.all["foot 0"]?.minY, 370)
        XCTAssertEqual(p.all["head 0"]?.minY, 0)
        v.contentOffset.y = 200
        window.layoutIfNeeded()
        XCTAssertEqual(p.all["foot 0"]?.minY, 330)
        // The next one comes in from below with the rows of its section.
        XCTAssertEqual(p.all["foot 1"]?.minY, 390)
    }
    func testNobodyStaysIfNotAsked() throws {
        let p = Places(), v = try show(ScrollView { LazyVStack(spacing: 0) { Parts(places: p) } })
        v.contentOffset.y = 100
        window.layoutIfNeeded()
        XCTAssertEqual(p.all["head 0"]?.minY, -100)
    }
    /// What is over and under the rows of a section has a row of its own, as wide as the grid, and the next rows begin after it.
    func testSectionsInAGrid() throws {
        let p = Places(), v = try show(ScrollView { LazyVGrid(columns: [GridItem(spacing: 0), GridItem(spacing: 0)], spacing: 0, pinnedViews: .sectionHeaders) { Parts(places: p, rows: 5) } })
        XCTAssertEqual(p.all["head 0"], CGRect(x: 0, y: 0, width: 300, height: 30))
        XCTAssertEqual(p.all["row 0.0"], CGRect(x: 0, y: 30, width: 150, height: 50))
        XCTAssertEqual(p.all["row 0.1"], CGRect(x: 150, y: 30, width: 150, height: 50))
        XCTAssertEqual(p.all["row 0.4"], CGRect(x: 0, y: 130, width: 150, height: 50))
        XCTAssertEqual(p.all["foot 0"], CGRect(x: 0, y: 180, width: 300, height: 30))
        XCTAssertEqual(p.all["head 1"], CGRect(x: 0, y: 210, width: 300, height: 30))
        XCTAssertEqual(p.all["row 1.0"], CGRect(x: 0, y: 240, width: 150, height: 50))
        v.contentOffset.y = 100
        window.layoutIfNeeded()
        XCTAssertEqual(p.all["head 0"]?.minY, 0)
        XCTAssertEqual(p.all["head 1"]?.minY, 110)
        // All of four sections, also of those that nobody has seen.
        v.contentOffset.y = 4 * 210 - 400
        window.layoutIfNeeded()
        XCTAssertEqual(v.contentSize.height, 4 * 210)
        XCTAssertEqual(p.all["foot 3"]?.maxY, 400)
        XCTAssertEqual(p.all["head 2"]?.minY, 0)
    }
    /// It is drawn over the rows, and a finger finds it there.
    func testItIsOverTheRows() throws {
        let v = try show(ScrollView { LazyVStack(spacing: 0, pinnedViews: .sectionHeaders) { Section { ForEach(0..<20) { _ in Color.black.frame(height: 50) } } header: { Color.red.frame(height: 30) } } })
        v.contentOffset.y = 210
        window.layoutIfNeeded()
        let image = UIGraphicsImageRenderer(bounds: window.bounds, format: { let f = UIGraphicsImageRendererFormat(); f.scale = 1; return f }()).image { _ in window.drawHierarchy(in: window.bounds, afterScreenUpdates: true) }
        func red(_ y: Int) throws -> UInt8 {
            let c = try XCTUnwrap(image.cgImage), d = try XCTUnwrap(c.dataProvider?.data as Data?)
            return max(d[y * c.bytesPerRow + 150 * 4], d[y * c.bytesPerRow + 150 * 4 + 2])
        }
        XCTAssertGreaterThan(try red(15), 200)
        XCTAssertEqual(try red(45), 0)
    }

    /// A finger makes a position its own, and then the same edge is somewhere to go again; what is in sight is named if the names are of its type.
    func testAPositionThatAFingerChanges() throws {
        final class Hand { var place = ScrollPosition(idType: Int.self, edge: .top), go: ((ScrollPosition) -> Void)? }
        struct Rows: View {
            let hand: Hand, count: Int
            @State private var place = ScrollPosition(idType: Int.self, edge: .top)
            var body: some View {
                let _ = hand.place = place
                ScrollView { VStack(spacing: 0) { ForEach(0..<count, id: \.self) { Color.gray.frame(height: 50).id($0) } }.scrollTargetLayout() }.scrollPosition($place).onAppear { hand.go = { place = $0 } }
            }
        }
        window = .ofThePhone()
        let hand = Hand()
        window.rootViewController = UIHostingController(rootView: Rows(hand: hand, count: 60))
        window.makeKeyAndVisible()
        window.layoutIfNeeded()
        let v = try XCTUnwrap(scroll(in: window)), top = v.contentOffset.y
        XCTAssertEqual(hand.place.edge, .top)
        XCTAssertFalse(hand.place.isPositionedByUser)
        func drag(_ by: CGFloat) {
            let f = Finger(CGPoint(x: 200, y: 500), in: window)
            f.down(at: 0)
            for i in 1...10 { f.move(to: CGPoint(x: 200, y: 500 - by * CGFloat(i) / 10), at: Double(i) / 10) }
            f.move(to: CGPoint(x: 200, y: 500 - by), at: 3)
            window.layoutIfNeeded()
            f.up(at: 3)
            window.layoutIfNeeded()
        }
        drag(300)
        XCTAssertGreaterThan(v.contentOffset.y, top + 200)
        XCTAssertNil(hand.place.edge)
        XCTAssertTrue(hand.place.isPositionedByUser)
        XCTAssertEqual(hand.place.viewID(type: Int.self), Int((v.contentOffset.y - top) / 50))
        XCTAssertNil(hand.place.viewID(type: String.self))
        var next = hand.place
        next.scrollTo(edge: .top)
        XCTAssertFalse(next.isPositionedByUser)
        hand.go?(next)
        window.layoutIfNeeded()
        XCTAssertEqual(v.contentOffset.y, top)
        next.scrollTo(id: 40, anchor: .center)
        hand.go?(next)
        window.layoutIfNeeded()
        XCTAssertEqual(v.contentOffset.y + (v.bounds.height + v.adjustedContentInset.top - v.adjustedContentInset.bottom) / 2, 40 * 50 + 25, accuracy: 0.5)
        XCTAssertEqual(hand.place.viewID as? Int, 40)
    }

    /// As far as the app says, and as it says: by where it is, or in a time of its own.
    func testWhatAViewDoesAtTheEnds() throws {
        final class Said: @unchecked Sendable { var all: [Int: Set<Double>] = [:] }
        let said = Said()
        /// What the ones at the two ends of what is in sight are told: of 100 points each, where the second one begins over the top.
        func phases(_ c: ScrollTransitionConfiguration, _ y: CGFloat) throws -> [[Double]] {
            let v = try show(ScrollView { VStack(spacing: 0) { ForEach(0..<20) { i in Color.black.frame(height: 100).scrollTransition(c) { v, p in said.all[i, default: []].insert(p.value); return v.opacity(p.isIdentity ? 1 : 0) } } } })
            v.contentOffset.y = y
            window.layoutIfNeeded()
            said.all = [:]
            _ = UIGraphicsImageRenderer(bounds: window.bounds).image { _ in window.drawHierarchy(in: window.bounds, afterScreenUpdates: true) }
            return [1, 3, 5].map { said.all[$0, default: []].sorted() }
        }
        XCTAssertEqual(try phases(.interactive, 150), [[-1, 0], [0], [0, 1]])
        XCTAssertEqual(try phases(.identity, 150), [[0], [0], [0]])
        XCTAssertEqual(try phases(.interactive.threshold(.visible(0.2)), 150), [[0], [0], [0]])
        XCTAssertEqual(try phases(.interactive.threshold(.visible(0.2)), 190), [[-1, 0], [0], [0]])
        XCTAssertEqual(try phases(.interactive.threshold(.centered), 150), [[-1, 0], [0], [0, 1]])
    }

    /// What an app says with the value of a gesture, and with what becomes of it at the end, is how it goes there.
    func testAGestureMovesAsTheAppSays() throws {
        final class Ways: @unchecked Sendable { var all: [CGFloat] = [] }
        struct Ear: GeometryEffect { var x: CGFloat; let ways: Ways; var animatableData: CGFloat { get { x } set { x = newValue } }; func effectValue(size: CGSize) -> ProjectionTransform { ways.all.append(x); return ProjectionTransform(CGAffineTransform(translationX: x, y: 0)) } }
        struct Hands: View {
            let ways: Ways
            @GestureState(resetTransaction: Transaction(animation: .linear(duration: 1))) private var x: CGFloat = 0
            var body: some View { Color.red.frame(width: 300, height: 400).modifier(Ear(x: x, ways: ways)).gesture(DragGesture(minimumDistance: 1, coordinateSpace: .global).updating($x) { v, x, t in x = v.translation.width; if v.translation.width > 60 { t.animation = .linear(duration: 1) } }) }
        }
        let ways = Ways()
        window.rootViewController = UIHostingController(rootView: Hands(ways: ways))
        window.layoutIfNeeded()
        defer { Frame.stands = nil }
        func at(_ t: Double) -> CGFloat? {
            Frame.stands = t
            window.layoutIfNeeded()
            ways.all = []
            _ = UIGraphicsImageRenderer(bounds: window.bounds).image { _ in window.drawHierarchy(in: window.bounds, afterScreenUpdates: true) }
            return ways.all.last.map { ($0 * 100).rounded() / 100 }
        }
        XCTAssertEqual(at(100), 0)
        let f = Finger(CGPoint(x: 100, y: 200), in: window)
        f.down()
        f.move(to: CGPoint(x: 140, y: 200))
        XCTAssertEqual(at(100), 40)
        f.move(to: CGPoint(x: 180, y: 200))
        XCTAssertEqual(at(100), 40)
        XCTAssertEqual(at(100.5), 60)
        XCTAssertEqual(at(101.5), 80)
        f.up()
        XCTAssertEqual(at(101.5), 80)
        XCTAssertEqual(at(102), 40)
        XCTAssertEqual(at(103), 0)
    }
    /// Whoever is to be at an edge goes there, and no way but that.
    func testAnEdgeOnTheOtherAxisMovesNothing() throws {
        let v = try show(ScrollView(.horizontal) { HStack(spacing: 0) { ForEach(0..<20) { _ in Color.gray.frame(width: 100, height: 50) } } }.scrollPosition(.constant(ScrollPosition(edge: .bottom))))
        XCTAssertEqual(v.contentOffset.x, 0)
        let w = try show(ScrollView(.horizontal) { HStack(spacing: 0) { ForEach(0..<20) { _ in Color.gray.frame(width: 100, height: 50) } } }.scrollPosition(.constant(ScrollPosition(edge: .trailing))))
        XCTAssertEqual(w.contentOffset.x, 1700)
    }
    /// A place that is said in one way only leaves the other as it is; and who hears of the phases is told first that nothing moves.
    func testAPlaceInOneWayOnly() {
        var p = ScrollPosition(y: 40)
        XCTAssertNil(p.x)
        XCTAssertEqual(p.y, 40)
        XCTAssertNil(p.point)
        p.scrollTo(point: CGPoint(x: 1, y: 2))
        XCTAssertEqual(p.point, CGPoint(x: 1, y: 2))
        p.scrollTo(x: 7)
        XCTAssertEqual(p.x, 7)
        XCTAssertNil(p.y)
        final class Said { var all: [String] = [] }
        let said = Said()
        window = .ofThePhone()
        window.rootViewController = UIHostingController(rootView: ScrollView { Color.red.frame(height: 2000) }.onScrollPhaseChange { said.all.append("\($0) \($1)") }.onAppear { said.all.append("appears") })
        window.makeKeyAndVisible()
        window.layoutIfNeeded()
        XCTAssertEqual(said.all, ["idle idle", "appears"])
    }
}
