import SwiftUI
import XCTest

/// What is in what is in what: a level more costs what a level costs, not as much again as all of those in it.
@MainActor final class LevelsTests: XCTestCase {
    private struct Level: View {
        let left: Int
        var body: some View {
            VStack(alignment: .leading, spacing: 0) {
                if left == 0 { Text("the words at the bottom of it all") } else { VStack(alignment: .leading, spacing: 0) { Level(left: left - 1) } }
            }
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.leading, 2)
            .background(alignment: .leading) { Rectangle().frame(width: 2) }
        }
    }
    func testALevelMoreIsNotTwiceTheWork() {
        let host = UIHostingController(rootView: Level(left: 30)), t = Date()
        let size = host.sizeThatFits(in: CGSize(width: 300, height: 600))
        host.view.frame = CGRect(x: 0, y: 0, width: 300, height: 600)
        host.view.layoutIfNeeded()
        XCTAssertEqual(size.width, 300, accuracy: 0.5)
        XCTAssertLessThan(Date().timeIntervalSince(t), 3)
    }

    /// A stack with one view in it has that one's place before others, and hears when it changes.
    func testAPriorityThatChangesIsHeard() {
        struct Two: View {
            let first: Double, seen: (CGFloat) -> Void
            var body: some View {
                HStack(spacing: 0) {
                    Text("words that want all of the room there is").lineLimit(1).layoutPriority(first).onGeometryChange(for: CGFloat.self) { $0.size.width } action: { seen($0) }
                    Text("words that want all of the room there is").lineLimit(1).layoutPriority(1)
                }.frame(width: 300)
            }
        }
        var wide: CGFloat = 0
        let host = UIHostingController(rootView: Two(first: 0) { wide = $0 })
        let window = UIWindow(windowScene: UIApplication.shared.connectedScenes.first as! UIWindowScene)
        defer { window.isHidden = true }
        window.rootViewController = host
        window.makeKeyAndVisible()
        window.layoutIfNeeded()
        let small = wide
        host.rootView = Two(first: 2) { wide = $0 }
        window.layoutIfNeeded()
        XCTAssertLessThan(small, 60)
        XCTAssertGreaterThan(wide, 240)
    }
}

/// What is offered room without an end says so, whatever is around it: a stack asks that to know who gives way.
@MainActor final class EndlessTests: XCTestCase {
    private struct First: Layout {
        func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize { subviews.first?.sizeThatFits(proposal) ?? .zero }
        func placeSubviews(in b: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) { for s in subviews { s.place(at: b.origin, proposal: ProposedViewSize(b.size)) } }
    }
    private func left(_ v: some View) -> CGSize {
        var got = CGSize.zero
        let c = UIHostingController(rootView: VStack(spacing: 0) {
            v.background(GeometryReader { g in let _ = got = g.size; Color.clear })
            Text("x").frame(maxWidth: .infinity, minHeight: 12, maxHeight: 12)
        }.ignoresSafeArea())
        let w = UIWindow(frame: CGRect(x: 0, y: 0, width: 400, height: 800))
        w.rootViewController = c; w.makeKeyAndVisible(); w.layoutIfNeeded()
        return got
    }
    /// What scrolls lies on whole px, and what is in it has the room that was offered all the same.
    func testARoomBetweenPxIsOfferedAsItIs() {
        var got: [CGFloat] = []
        let c = UIHostingController(rootView: ScrollView { Color.red.frame(height: 20).background(GeometryReader { g in let _ = got.append(g.size.width); Color.clear }) }.frame(width: 601))
        let w = UIWindow(frame: CGRect(x: 0, y: 0, width: 400, height: 800))
        w.rootViewController = c; w.makeKeyAndVisible(); w.layoutIfNeeded()
        XCTAssertEqual(Set(got), [601])
    }
    /// A frame around nothing is there where it is all there is, and not among others.
    func testAFrameAroundNothingIsThereByItself() {
        func size(_ v: some View) -> String {
            let r = ImageRenderer(content: v)
            r.scale = 1
            return r.cgImage.map { "\($0.width)x\($0.height)" } ?? "none"
        }
        struct Maybe: View { let on: Bool; var body: some View { if on { Color.red } } }
        let framed = Maybe(on: false).frame(width: 40, height: 50)
        XCTAssertEqual(size(Maybe(on: false)), "none")
        XCTAssertEqual(size(framed), "40x50")
        XCTAssertEqual(size(framed.padding(10)), "60x70")
        XCTAssertEqual(size(AnyView(framed).opacity(0.5)), "40x50")
        XCTAssertEqual(size(framed.id(3)), "none")
        XCTAssertEqual(size(ScrollView { framed }.fixedSize()), "40x50")
        XCTAssertEqual(size(HStack(spacing: 0) { framed; Color.red.frame(width: 7, height: 7) }), "7x7")
        var seen: [CGSize] = []
        let over = Color.red.frame(width: 90, height: 90).overlay { framed.onGeometryChange(for: CGSize.self) { $0.size } action: { seen.append($0) } }
        XCTAssertEqual(size(over), "90x90")
        XCTAssertEqual(seen.last, CGSize(width: 40, height: 50))
    }
    func testAPileBesideALineHasAllThatIsLeft() {
        let all = CGSize(width: 400, height: 788)
        XCTAssertEqual(left(Color.red), all)
        XCTAssertEqual(left(ZStack { Color.red }), all)
        XCTAssertEqual(left(ZStack { First { Color.red } }), all)
        XCTAssertEqual(left(ZStack(alignment: .bottomTrailing) { First { Color.red }; Text("a") }), all)
        XCTAssertEqual(left(HStack { Color.red; Text("a") }).height, 788)
        XCTAssertEqual(left(ZStack { HStack { Color.red } }.clipped()), all)
    }
}
