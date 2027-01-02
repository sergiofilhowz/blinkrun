import Charts
import SwiftUI
import UIKit
import XCTest

/// What an app says of its labels, menus and rows in detail, and the older names of the environment.
@MainActor final class FinerTests: XCTestCase {
    private func size<V: View>(_ v: V) -> CGSize { UIHostingController(rootView: v.fixedSize()).sizeThatFits(in: CGSize(width: 402, height: 874)) }
    private final class Said { var all: [String] = [] }
    private struct Asks: View {
        let said: Said
        @Environment(\.sizeCategory) private var size
        @Environment(\.dynamicTypeSize) private var newer
        @Environment(\.labelIconToTitleSpacing) private var spacing
        @Environment(\.labelReservedIconWidth) private var room
        @Environment(\.labelsVisibility) private var labels
        @Environment(\.backgroundProminence) private var ground
        @Environment(\.menuOrder) private var order
        @Environment(\.isSceneCaptured) private var filmed
        @Environment(\.isLuminanceReduced) private var dim
        var body: some View { Color.clear.onAppear { said.all = ["\(size == .accessibilityMedium)", "\(newer)", "\(spacing ?? -1)", "\(room ?? -1)", "\(labels)", "\(ground)", "\(order == .fixed)", "\(filmed)", "\(dim)"] } }
    }
    private var window: UIWindow!
    private func show<V: View>(_ v: V) { window = UIWindow(frame: CGRect(x: 0, y: 0, width: 402, height: 874)); window.rootViewController = UIHostingController(rootView: v); window.isHidden = false; window.layoutIfNeeded(); RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.1)) }

    func testLabels() {
        let l = Label { Text("Words") } icon: { Color.red.frame(width: 20, height: 20) }
        XCTAssertEqual(size(l.labelIconToTitleSpacing(40)).width - size(l.labelIconToTitleSpacing(10)).width, 30, accuracy: 0.1)
        XCTAssertEqual(size(l.labelReservedIconWidth(60)).width - size(l.labelReservedIconWidth(20)).width, 40, accuracy: 0.1)
        XCTAssertEqual(size(l.labelStyle(.titleAndIcon).labelReservedIconWidth(60)).width - size(l.labelStyle(.titleAndIcon).labelReservedIconWidth(20)).width, 40, accuracy: 0.1)
        let t = Toggle("Words", isOn: .constant(true))
        XCTAssertEqual(size(t.labelsVisibility(.hidden)).width, size(t.labelsHidden()).width, accuracy: 0.1)
        XCTAssertGreaterThan(size(t.labelsVisibility(.visible)).width, size(t.labelsHidden()).width + 20)
    }
    func testTheEnvironment() {
        let said = Said()
        show(Asks(said: said).environment(\.sizeCategory, .accessibilityMedium).labelIconToTitleSpacing(7).labelReservedIconWidth(31).menuOrder(.fixed).environment(\.backgroundProminence, .increased))
        XCTAssertEqual(said.all, ["true", "accessibility1", "7.0", "31.0", "automatic", "increased", "true", "false", "false"])
        XCTAssertEqual(ContentSizeCategory(UIContentSizeCategory.extraLarge), .extraLarge)
        XCTAssertEqual(UIContentSizeCategory(ContentSizeCategory.accessibilityLarge), .accessibilityLarge)
        XCTAssertTrue(ContentSizeCategory.accessibilityMedium.isAccessibilityCategory)
        XCTAssertFalse(ContentSizeCategory.extraExtraExtraLarge.isAccessibilityCategory)
        XCTAssertLessThan(1, ContentSizeCategory.allCases.count)
        XCTAssertTrue(ContentSizeCategory.small < .large)
    }
    private struct Grows: AnimatableModifier {
        var by: CGFloat
        var animatableData: CGFloat { get { by } set { by = newValue } }
        func body(content: Content) -> some View { content.padding(by) }
    }
    func testTheOlderModifier() { XCTAssertEqual(size(Color.red.frame(width: 10, height: 10).modifier(Grows(by: 5))), CGSize(width: 20, height: 20)) }
    /// A shape's name for the room's own corners, and marks that are the same for each value
    func testShortNames() {
        XCTAssertEqual(size(Color.red.frame(width: 50, height: 40).contentShape(.containerRelative).containerShape(.rect(cornerRadius: 20))), CGSize(width: 50, height: 40))
        show(Chart { LineMark(x: .value("x", 1), y: .value("y", 2)); LineMark(x: .value("x", 2), y: .value("y", 3)) }.chartYAxis { AxisMarks(values: .automatic(desiredCount: 3)) { AxisGridLine().foregroundStyle(Color.red); AxisValueLabel().font(.caption) } }.frame(width: 200, height: 200))
    }
    private struct Box3: Shape {
        var a = 1.0, b: CGFloat = 2, c: CGFloat = 3
        var animatableData: AnimatableValues<Double, CGFloat, CGFloat> { get { AnimatableValues(a, b, c) } set { (a, b, c) = newValue.value } }
        func path(in r: CGRect) -> Path { Path(r) }
    }
    func testManyValuesMoveAsOne() {
        var s = Box3(), v = s.animatableData
        v.scale(by: 2)
        v += AnimatableValues(1, 1, 1)
        s.animatableData = v
        XCTAssertEqual([s.a, s.b, s.c], [3, 5, 7])
        XCTAssertEqual(v.magnitudeSquared, 83)
        XCTAssertEqual(AnimatableValues(1.0, CGFloat(2)) - AnimatableValues(1.0, CGFloat(2)), .zero)
        XCTAssertNotEqual(AnimatableValues(1.0, CGFloat(2)), .zero)
    }
    private struct Row: Identifiable { let id: Int, name: String }
    /// What only other devices show, or who hears the screen, leaves a view as it is.
    func testWhatIsSaidToOthers() {
        @Namespace var space
        let rows = [Row(id: 1, name: "One"), Row(id: 2, name: "Two")], plain = Text("Words")
        XCTAssertEqual(size(plain.accessibilityRotor("Rows", entries: rows, entryLabel: \.name).accessibilityRotor(.headings) { ForEach(rows) { AccessibilityRotorEntry($0.name, id: $0.id) }; AccessibilityRotorEntry("Last", id: 9) }), size(plain))
        XCTAssertEqual(size(plain.accessibilityRotor("Parts", textRanges: []).accessibilityRotorEntry(id: 1, in: space).accessibilityScrollStatus("Page 1").speechAdjustedPitch(0.5)), size(plain))
        XCTAssertEqual(size(plain.dialogIcon(Image(systemName: "star")).dialogSuppressionToggle("Never again", isSuppressed: .constant(false)).textSelectionAffinity(.upstream)), size(plain))
        XCTAssertEqual(size(plain.findNavigator(isPresented: .constant(false)).findDisabled().replaceDisabled().writingToolsAffordanceVisibility(.hidden).glassEffectTransition(.identity)), size(plain))
    }
}
