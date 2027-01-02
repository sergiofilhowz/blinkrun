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

    func testLevelsWithNothingAroundThem() throws {
        func ink(_ s: some ShapeStyle, _ dark: Bool) throws -> [UInt8] {
            try Pixels(XCTUnwrap(ImageRenderer(content: Rectangle().fill(s).frame(width: 4, height: 4).environment(\.colorScheme, dark ? .dark : .light)).uiImage)).at(2, 2)
        }
        for dark in [false, true] {
            func same(_ a: some ShapeStyle, _ b: UIColor, _ what: String) throws { XCTAssertEqual(try ink(a, dark), try ink(Color(uiColor: b), dark), what) }
            try same(.placeholder, .secondaryLabel, "a hint is no paler than a second line")
            try same(PlaceholderTextShapeStyle().secondary, .secondaryLabel, "so this is the same")
            try same(HierarchicalShapeStyle.secondary.tertiary, .tertiaryLabel, "the level that was said last")
            try same(Color.red.secondary.secondary, .systemRed.withAlphaComponent(0.5), "not half of the half")
            try same(.windowBackground.secondary, .systemBackground.withAlphaComponent(0.5), "a window has one ground")
            XCTAssertEqual(try ink(.separator, dark)[3], dark ? 153 : 74, "a line, stronger than UIKit's")
            XCTAssertEqual(try ink(.quinary, dark)[3], dark ? 20 : 22, accuracy: 1, "the fifth")
        }
    }

    /// A name for a level counts from the ink that was said, and not from the level that is said around it.
    func testLevelsWithinLevels() throws {
        func ink(_ s: some ShapeStyle, in change: (AnyView) -> AnyView) throws -> [UInt8] { try Pixels(XCTUnwrap(ImageRenderer(content: change(AnyView(Rectangle().fill(s).frame(width: 4, height: 4)))).uiImage)).at(2, 2) }
        func pale(_ v: AnyView) -> AnyView { AnyView(v.foregroundStyle(.secondary)) }
        func same(_ s: some ShapeStyle, _ b: UIColor, _ what: String, in change: (AnyView) -> AnyView = pale) throws { XCTAssertEqual(try ink(s, in: change), try ink(Color(uiColor: b)) { $0 }, what) }
        try same(.foreground, .secondaryLabel, "what was said")
        try same(.primary, .label, "the first is the whole ink again")
        try same(.secondary, .secondaryLabel, "and the second isn't paler than it")
        try same(.secondary, .secondaryLabel, "said twice around it") { pale(pale($0)) }
        try same(.secondary, .systemRed.withAlphaComponent(0.5), "of a colour") { AnyView($0.foregroundStyle(.red)) }
        try same(HierarchicalShapeStyle.tertiary.secondary, .secondaryLabel, "one level of another is the last one") { $0 }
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

    /// Who forgets `await` for what is the main actor's is only warned in Swift 5, where nothing says whose it is, and goes there all the same.
    func testWithoutAwaitToo() async {
        let all = await Keeper().asks()
        XCTAssertEqual(all, [false, true, false])
    }
}
private func isMain() -> Bool { Thread.isMainThread }
private actor Keeper { func asks() async -> [Bool] { let a = pthread_main_np() != 0, b = isMain(), c = pthread_main_np() != 0; return [a, b, c] } }
