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

    /// Lines of an editor are 22 points high, each of them: letters stand 66 px under those before.
    func testParagraphsOfAnEditorStandEvenly() throws {
        let w = UIWindow.ofThePhone()
        defer { w.isHidden = true }
        w.rootViewController = UIHostingController(rootView: TextEditor(text: .constant("H\nH\nH"))); w.isHidden = false; w.layoutIfNeeded()
        let p = Pixels(UIGraphicsImageRenderer(size: w.bounds.size, format: .init(for: UITraitCollection(displayScale: 3))).image { _ in _ = w.drawHierarchy(in: w.bounds, afterScreenUpdates: true) })
        let dark = (190..<420).filter { y in (15..<45).contains { p.at((CGFloat($0) + 0.5) / 3, (CGFloat(y) + 0.5) / 3)[0] < 100 } }, tops = dark.filter { !dark.contains($0 - 1) }
        XCTAssertEqual(zip(tops, tops.dropFirst()).map { $1 - $0 }, [66, 66])
    }
    /// A page's ground ends where the pages do, and doesn't go on under the clock as that of what scrolls.
    func testPagesEndAtTheSafeArea() throws {
        let w = UIWindow.ofThePhone()
        defer { w.isHidden = true }
        w.rootViewController = UIHostingController(rootView: TabView { Color.red; Color.blue }.tabViewStyle(.page)); w.isHidden = false; w.layoutIfNeeded()
        let i = UIGraphicsImageRenderer(size: w.bounds.size, format: .init(for: UITraitCollection(displayScale: 1))).image { _ in _ = w.drawHierarchy(in: w.bounds, afterScreenUpdates: true) }
        let p = Pixels(i)
        XCTAssertEqual(p.at(200, 30), [255, 255, 255, 255])
        XCTAssertEqual(p.at(200, 860), [255, 255, 255, 255])
        XCTAssertNotEqual(p.at(200, 200), [255, 255, 255, 255])
    }

    private func wide(_ s: String, _ f: UIFont = .systemFont(ofSize: 17)) -> CGFloat {
        CGFloat(CTLineGetTypographicBounds(CTLineCreateWithAttributedString(NSAttributedString(string: s, attributes: [.font: f])), nil, nil, nil))
    }
    /// As a simulator says, letter by letter.
    func testLettersOfOtherScriptsAreAsWideAsTheirFontsSay() {
        let large = UIFont.systemFont(ofSize: 34), bold = UIFont.boldSystemFont(ofSize: 17)
        for (letter, usual, two, heavy) in [("Ա", 12.103, 24.056, 12.344), ("ก", 10.299, 20.599, 10.326), ("क", 13.974, 26.928, 14.345), ("ა", 8.317, 16.353, 8.767), ("ខ", 10.202, 20.403, 10.202), ("ứ", 9.953, 18.976, 10.428), ("。", 16.851, 32.211, 16.851)] {
            XCTAssertEqual(wide(letter), usual, accuracy: 0.02, letter)
            XCTAssertEqual(wide(letter, large), two, accuracy: 0.02, letter)
            XCTAssertEqual(wide(letter, bold), heavy, accuracy: 0.02, letter)
        }
        XCTAssertEqual(wide("ế"), wide("e"), accuracy: 0.001)
        // Two Hebrew letters stand nearer than they are wide.
        XCTAssertEqual(wide("דב") - wide("ד") - wide("ב"), -1.328, accuracy: 0.01)
    }
    /// Consonants that a sign makes one, vowels that stand around their letter and words of Arabic are as wide as a simulator says, not as their letters are together.
    func testLettersThatAreJoinedAreAsWideAsWhatTheyBecome() {
        let large = UIFont.systemFont(ofSize: 34), bold = UIFont.boldSystemFont(ofSize: 17)
        for (word, usual, heavy, two) in [("स्त्र", 16.048, 16.382, 31.076), ("र्क", 13.974, 14.345, 26.928), ("ક્", 10.574, 10.558, 20.128), ("ന്ന", 18.020, 17.977, 36.040), ("ൻ്റ", 14.977, 15.063, 29.954), ("ශ්\u{200D}රී", 11.704, 11.854, 23.408),
                                          ("ស្ត្រ", 23.292, 23.292, 46.584), ("င်္ဂ", 11.356, 11.713, 22.712), ("ကျွန်", 33.167, 34.017, 66.334), ("لله", 16.353, 17.226, 31.887), ("في", 17.208, 18.403, 34.571), ("لا", 9.131, 9.598, 18.395)] {
            XCTAssertEqual(wide(word), usual, accuracy: 0.1, word)
            XCTAssertEqual(wide(word, bold), heavy, accuracy: 0.35, word)
            XCTAssertEqual(wide(word, large), two, accuracy: 0.2, word)
        }
    }
    /// What a text is typeset in says how high its lines are, and where its letters stand in them.
    func testLinesMakeRoomForTheLettersOfALanguage() {
        func high(_ s: String, _ l: String) -> CGFloat { UIHostingController(rootView: Text(s).font(.body).typesettingLanguage(.init(identifier: l)).fixedSize()).sizeThatFits(in: CGSize(width: 1000, height: 1000)).height }
        for (l, one, two) in [("en", 20.333, 42.333), ("ar", 22.333, 46.333), ("hi", 24.333, 50.333), ("ur", 27.333, 56.333), ("si", 22.667, 47)] {
            XCTAssertEqual(high("Agx", l), one, accuracy: 0.01, l)
            XCTAssertEqual(high("Agx\nAgx", l), two, accuracy: 0.01, l)
        }
    }
}
