import SwiftUI
import XCTest

/// Modifiers that depend on what is around the view, and what the macro `@Animatable` writes
@MainActor final class GivenTests: XCTestCase {
    private struct Room: ViewModifier { let by: CGFloat; func body(content: Content) -> some View { content.padding(.horizontal, by) } }
    private struct ByDirection: EnvironmentalModifier {
        let times: CGFloat
        func resolve(in e: EnvironmentValues) -> some ViewModifier { Room(by: times * (e.layoutDirection == .rightToLeft ? 30 : 10)) }
    }
    private func wide(_ v: some View) -> CGFloat { UIHostingController(rootView: v).sizeThatFits(in: CGSize(width: 1000, height: 1000)).width }
    func testAModifierIsMadeOfWhatIsAround() {
        let box = Color.red.frame(width: 40, height: 40)
        XCTAssertEqual(wide(box.modifier(ByDirection(times: 1))), 60)
        XCTAssertEqual(wide(box.modifier(ByDirection(times: 2)).environment(\.layoutDirection, .rightToLeft)), 160)
        XCTAssertEqual(wide(box.modifier(ByDirection(times: 1).concat(Room(by: 5)))), 70)
    }

    @Animatable struct Blob: Shape {
        var turn: Double, at: CGPoint
        @AnimatableIgnored var name = "blob"
        var size: CGFloat = 2
        let corners = 3
        func path(in r: CGRect) -> Path { Path(ellipseIn: CGRect(origin: at, size: CGSize(width: size, height: size))) }
    }
    @Animatable struct Counted: View { var n: Double; var body: some View { Text("\(n)") } }
    func testAllThatCanChangeMoves() {
        var a = Blob(turn: 1, at: CGPoint(x: 2, y: 3))
        let b = Blob(turn: 3, at: CGPoint(x: 4, y: 9), name: "other", size: 6)
        var way = b.animatableData - a.animatableData
        way.scale(by: 0.5)
        a.animatableData += way
        XCTAssertEqual([a.turn, a.at.x, a.at.y, a.size], [2, 3, 6, 4])
        XCTAssertEqual(a.name, "blob")
        var c = Counted(n: 2)
        c.animatableData.scale(by: 3)
        XCTAssertEqual(c.n, 6)
        XCTAssertTrue((c as Any) is any Animatable)
    }

    func testTheOlderNamesOfTheSizes() {
        XCTAssertEqual(ContentSizeCategory(.extraSmall), .extraSmall)
        XCTAssertEqual(ContentSizeCategory(.accessibilityExtraLarge), .accessibilityExtraLarge)
        XCTAssertNil(ContentSizeCategory(.unspecified))
        XCTAssertTrue(ContentSizeCategory.large < .extraLarge && ContentSizeCategory.accessibilityMedium.isAccessibilityCategory)
        XCTAssertEqual(UIContentSizeCategory(ContentSizeCategory.small), .small)
        var e = EnvironmentValues()
        e.sizeCategory = .accessibilityMedium
        XCTAssertEqual(e.dynamicTypeSize, .accessibility1)
    }
}
