import SwiftUI
import XCTest

/// How far the rows of a lazy grid are apart where nobody says so, where a section begins in it, and how wide it is in a stack: all numbers are an iPhone's.
@MainActor final class GridRowTests: XCTestCase {
    private final class Places { var all: [String: CGRect] = [:] }
    private var window: UIWindow!, places = Places()
    override func setUp() async throws { window = UIWindow(frame: CGRect(x: 0, y: 0, width: 402, height: 874)); window.isHidden = false; places = Places() }
    override func tearDown() async throws { window.isHidden = true }
    private func show(_ v: some View) {
        window.rootViewController = UIHostingController(rootView: v.ignoresSafeArea())
        window.layoutIfNeeded()
    }
    private func told(_ n: String, _ v: some View) -> some View { let p = places; return v.onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { p.all[n] = $0 } }
    private func word(_ n: String) -> some View { told(n, Text(n)) }
    private func box(_ n: String) -> some View { told(n, Color.mint.frame(height: 20)) }
    /// How far down each is from the first
    private func down(_ names: String...) -> [CGFloat] { let from = places.all[names[0]]?.minY ?? 0; return names.map { ((places.all[$0]?.minY ?? -1) - from).rounded(.down) } }
    private let three = [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())]

    func testRowsAreAsFarApartAsWhatIsInThem() {
        show(LazyVGrid(columns: three) {
            word("a0"); word("a1"); word("a2")
            box("b0"); word("b1"); word("b2")
            word("c0"); word("c1"); word("c2")
            word("d0"); word("d1"); box("d2")
            box("e0"); word("e1"); word("e2")
            word("f0").font(.largeTitle); word("f1"); word("f2")
            word("g0"); word("g1"); word("g2")
            word("h0")
        })
        for (n, y) in [("b1", 30.98), ("c0", 57.67), ("d0", 88.67), ("e1", 119.67), ("f1", 162.67), ("g0", 195.23), ("h0", 217.56)] as [(String, CGFloat)] { XCTAssertEqual((places.all[n]?.minY ?? 0) - (places.all["a0"]?.minY ?? 0), y, accuracy: 0.35, n) }
        show(LazyVGrid(columns: three) { ForEach(0..<9) { self.box("g\($0)") } })
        XCTAssertEqual(down("g0", "g3", "g6"), [0, 28, 56])
        show(LazyVGrid(columns: three, spacing: 5) { word("a0"); word("a1"); word("a2"); box("b0") })
        XCTAssertEqual(down("a0", "b0"), [0, 25])
    }
    func testASectionBeginsARow() {
        show(ScrollView { LazyVGrid(columns: three) {
            Section { ForEach(0..<4) { self.word("a\($0)") } } header: { word("head a") } footer: { word("foot a") }
            Section { ForEach(0..<4) { self.box("b\($0)") } } header: { word("head b") }
            Section { ForEach(0..<3) { self.word("c\($0)") } }
            ForEach(0..<3) { self.word("d\($0)") }
        } })
        XCTAssertEqual(down("head a", "a0", "a3", "foot a", "head b"), [0, 22, 44, 67, 89])
        XCTAssertEqual(down("b0", "b3", "c0", "d0"), [0, 28, 54, 76])
        XCTAssertEqual(places.all["head a"]?.midX ?? 0, 201, accuracy: 0.2)
        // The fourth of a section stands alone, and the next section doesn't go on beside it.
        XCTAssertEqual(places.all["c0"]?.midX ?? 0, places.all["b3"]?.midX ?? 1, accuracy: 0.2)
    }
    /// What nobody has seen yet counts as far apart as what is there, so that nothing jumps on the way down and back.
    func testRowsThatComeLater() throws {
        show(ScrollView { LazyVGrid(columns: three) { ForEach(0..<300) { self.word("w\($0)") } } })
        func scroll(_ v: UIView) -> UIScrollView? { v as? UIScrollView ?? v.subviews.lazy.compactMap(scroll).first }
        let v = try XCTUnwrap(scroll(window)), row = try XCTUnwrap(places.all["w3"]).minY - XCTUnwrap(places.all["w0"]).minY
        XCTAssertEqual(row, 22.33, accuracy: 0.01)
        XCTAssertEqual(v.contentSize.height, 100 * row - 2, accuracy: 1)
        for y in [600, 1300, 200, 0] as [CGFloat] {
            v.contentOffset.y = y
            window.layoutIfNeeded()
            let k = Int(y / row) + 5
            XCTAssertEqual(try XCTUnwrap(places.all["w\(k * 3)"]).minY, CGFloat(k) * row - y, accuracy: 0.7)
        }
    }
    func testAStackAsksAGridFirst() {
        show(HStack { LazyVGrid(columns: three) { ForEach(0..<6) { self.word("g\($0)") } }; VStack { word("s0"); word("s1") } })
        // Each has half of what the gap between them leaves, and the grid takes all of it: three columns of 60 1/3.
        XCTAssertEqual((places.all["g1"]?.midX ?? 0) - (places.all["g0"]?.midX ?? 0), (197 - 16) / 3 + 8, accuracy: 0.2)
    }
}
