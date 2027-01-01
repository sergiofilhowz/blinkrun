import SwiftUI
import UIKit
import XCTest
@testable import App

/// The letters at the side of a list, bars of the app's own, and what an app says of things that go elsewhere.
@MainActor final class LetterTests: XCTestCase {
    private func shown<V: View>(_ v: V) -> UIHostingController<V> {
        let w = UIWindow(frame: CGRect(x: 0, y: 0, width: 393, height: 852)), c = UIHostingController(rootView: v)
        w.rootViewController = c
        w.makeKeyAndVisible()
        w.layoutIfNeeded()
        RunLoop.main.run(until: Date() + 0.3)
        return c
    }
    private func all<T: UIView>(_ v: UIView, _ t: T.Type) -> [T] { (v as? T).map { [$0] } ?? [] + v.subviews.flatMap { all($0, t) } }

    func testABarTakesRoomFromWhatScrolls() {
        var insets = EdgeInsets()
        func list(_ gap: CGFloat?) -> some View {
            ScrollView { Color.red.frame(height: 3000) }
                .safeAreaBar(edge: .top, spacing: gap) { Color.clear.frame(height: 40) }
                .safeAreaBar(edge: .bottom, spacing: 0) { Color.clear.frame(height: 30) }
                .scrollEdgeEffectStyle(.hard, for: .top).scrollEdgeEffectHidden(true, for: .bottom)
                .onScrollGeometryChange(for: EdgeInsets.self) { $0.contentInsets } action: { _, n in insets = n }
        }
        _ = shown(list(0))
        let bare = insets
        _ = shown(list(10))
        XCTAssertEqual(insets.top - bare.top, 10, accuracy: 0.01)
        XCTAssertEqual(insets.bottom, bare.bottom, accuracy: 0.01)
        XCTAssertGreaterThanOrEqual(bare.top, 40)
        XCTAssertGreaterThanOrEqual(bare.bottom, 30)
    }
    func testAListWithLettersIsAList() {
        let names = (0..<26).map { String(UnicodeScalar(UInt8(65 + $0))) }
        let c = shown(List { ForEach(names, id: \.self) { s in Section(s) { Text("\(s) 1"); Text("\(s) 2") }.sectionIndexLabel(s) } })
        XCTAssertGreaterThan(all(c.view, UIScrollView.self).first?.contentSize.height ?? 0, 2000)
        _ = shown(List { Section("A") { Text("1") }.sectionIndexLabel(Text("A")) }.listSectionIndexVisibility(.hidden))
    }
    func testWhatIsSharedHasATitle() {
        let url = URL(string: "https://example.com")!
        _ = shown(VStack {
            ShareLink(item: url)
            ShareLink("Send it", item: url, message: Text("Look"), preview: SharePreview("A page", image: Image(systemName: "star")))
            ShareLink(Text("All"), items: [url, url])
            ShareLink(items: ["a", "b"]) { SharePreview($0) }
            ShareLink(item: url, preview: SharePreview("A page")) { Image(systemName: "star") }
        })
    }
    func testThingsThatCanBeCarriedStandWhereTheyAre() {
        struct One: Identifiable { let id: Int }
        enum Area { case left, right }
        var moved: [Int] = []
        let v = HStack {
            VStack { ForEach([One(id: 1), One(id: 2)]) { Text("\($0.id)").frame(height: 20) }.reorderable(collectionID: Area.left) }
            VStack { ForEach([One(id: 3)]) { Text("\($0.id)").frame(height: 20) }.reorderable(collectionID: Area.right) }
        }.reorderContainer(for: One.self, in: Area.self, isEnabled: true) { d in
            moved = d.sources
            if case .before(let id) = d.destination.position, d.destination.collectionID == .left { moved.append(id) }
        }
        XCTAssertEqual(UIHostingController(rootView: v).sizeThatFits(in: CGSize(width: 300, height: 300)).height, 48, accuracy: 0.01)
        XCTAssertEqual(moved, [])
    }
    func testPagesHaveTheirDots() {
        _ = shown(TabView { Text("A"); Text("B") }.tabViewStyle(.page).indexViewStyle(.page(backgroundDisplayMode: .never)))
    }
}
