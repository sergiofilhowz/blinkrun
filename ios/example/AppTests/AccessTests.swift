import Accessibility
import AppIntents
import SwiftUI
import UIKit
import XCTest

/// What an app says of its views for who can't see them, beside their names, and what it is told of the phone
final class AccessTests: XCTestCase {
    private var windows: [UIWindow] = []
    @MainActor override func tearDown() async throws { windows.forEach { $0.isHidden = true }; windows = [] }
    private struct Tell: AppIntent {
        static let title: LocalizedStringResource = "Tell"
        @MainActor static var told = 0
        @MainActor func perform() async throws -> some IntentResult { Self.told += 1; return .result() }
    }
    /// The elements of a view of SwiftUI's, as who reads the screen finds them
    @MainActor fileprivate func elements(_ v: some View) -> [NSObject] {
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 400, height: 800))
        window.rootViewController = UIHostingController(rootView: v)
        window.isHidden = false
        window.layoutIfNeeded()
        windows.append(window)
        func all(_ o: NSObject) -> [NSObject] { o.isAccessibilityElement ? [o] : ((o.accessibilityElements as? [NSObject]) ?? (o as? UIView)?.subviews ?? []).flatMap(all) }
        return all(window)
    }
    @MainActor func testWhatIsSaidOnlySometimes() {
        let all = elements(VStack {
            Text("One").accessibilityLabel("No", isEnabled: false).accessibilityIdentifier("no", isEnabled: false)
            Text("Two").accessibilityLabel("Yes", isEnabled: true).accessibilityValue("worth", isEnabled: true).accessibilityHint(LocalizedStringResource("hint"), isEnabled: true)
            Text("Three").accessibilityLabel("Inner").accessibilityLabel(Text("Outer"), isEnabled: false).accessibilityInputLabels(["a", "b"], isEnabled: true)
        })
        XCTAssertEqual(all.map(\.accessibilityLabel), ["One", "Yes", "Inner"])
        XCTAssertNotEqual((all[0] as? UIAccessibilityIdentification)?.accessibilityIdentifier, "no")
        XCTAssertEqual(all[1].accessibilityValue, "worth")
        XCTAssertEqual(all[1].accessibilityHint, "hint")
        XCTAssertEqual(all[2].accessibilityUserInputLabels, ["a", "b"])
    }
    /// What there is to say more, each piece by its key
    @MainActor func testMoreContent() throws {
        let size = AccessibilityCustomContentKey("Size", id: "size")
        let all = elements(VStack {
            Text("Shirt").accessibilityCustomContent(size, "Small").accessibilityCustomContent("Colour", "Red", importance: .high).accessibilityCustomContent(size, Text("Large"))
            Text("Bare").accessibilityCustomContent(size, "Small").accessibilityCustomContent(size, nil)
        })
        let said = try all.map { try XCTUnwrap($0 as? AXCustomContentProvider).accessibilityCustomContent ?? [] }
        XCTAssertEqual(said[0].map { "\($0.label) \($0.value) \($0.importance == .high)" }, ["Colour Red true", "Size Large false"])
        XCTAssertEqual(said[1].count, 0)
    }
    @MainActor func testWhereAndWhatIsDone() async throws {
        var done: [String] = []
        let all = elements(VStack {
            Color.red.frame(width: 100, height: 40).accessibilityElement().accessibilityActivationPoint(UnitPoint.topLeading)
            Text("Acts").accessibilityAction(intent: Tell()).accessibilityActions(category: .edit) { Button("Cut") { done.append("cut") } }
        })
        XCTAssertEqual(all[0].accessibilityActivationPoint, all[0].accessibilityFrame.origin)
        let cut = try XCTUnwrap(all[1].accessibilityCustomActions?.first)
        XCTAssertEqual(cut.name, "Cut")
        XCTAssertNotNil(cut.category)
        _ = cut.actionHandler?(cut)
        XCTAssertEqual(done, ["cut"])
        let before = Tell.told
        XCTAssertTrue(all[1].accessibilityActivate())
        for _ in 0..<50 where Tell.told == before { try await Task.sleep(for: .milliseconds(10)) }
        XCTAssertEqual(Tell.told, before + 1)
    }
    /// A modifier of the system's has a type of its own, which an app may extend.
    @MainActor func testTheTypeOfWhatIsSaid() {
        let v: ModifiedContent<Text, AccessibilityAttachmentModifier> = Text("One").accessibilityHint("Two")
        XCTAssertEqual(elements(v).first?.accessibilityHint, "Two")
        XCTAssertEqual(elements(Text("In \(accessibilityName: .red)")).first?.accessibilityLabel, "In dark red")
    }
    func testWhatNobodyTurnedOn() {
        XCTAssertFalse(AccessibilitySettings.isAssistiveAccessEnabled || AccessibilitySettings.showBordersEnabled || AccessibilitySettings.prefersNonBlinkingTextInsertionIndicator)
        XCTAssertNil(AccessibilityRequest.current)
        XCTAssertEqual(AXMFiHearingDevice.streamingEar(), [])
        // Apple's simulator lets every app begin one, and only one at a time.
        let all = AXFeatureOverrideSessionManager.sharedInstance, one = try? all.beginOverrideSession(disabling: .zoom)
        XCTAssertNotNil(one)
        XCTAssertThrowsError(try all.beginOverrideSession(disabling: .zoom)) { XCTAssertEqual(($0 as? AXFeatureOverrideSessionError)?.code, .overrideIsAlreadyActive) }
        if let one { XCTAssertNoThrow(try all.endOverrideSession(one)) }
        XCTAssertEqual(ColorSchemeContrast(.high), .increased)
        XCTAssertNil(ColorSchemeContrast(.unspecified))
        XCTAssertEqual(AXNameFromColor(UIColor.red.cgColor), UIColor.red.accessibilityName)
        XCTAssertTrue(AccessibilityTechnologies([.voiceOver, .switchControl]).contains(.voiceOver))
    }
    func testWhatIsKept() throws {
        let c = AXCustomContent(label: "Size", value: "Large")
        XCTAssertEqual(c.importance, .default)
        c.importance = .high
        let copy = try XCTUnwrap(NSKeyedUnarchiver.unarchivedObject(ofClass: AXCustomContent.self, from: NSKeyedArchiver.archivedData(withRootObject: c, requiringSecureCoding: true)))
        XCTAssertEqual([copy.label, copy.value], ["Size", "Large"])
        XCTAssertEqual(copy.importance, .high)
        let x = AXMathExpressionIdentifier(content: "x"), half = AXMathExpressionFraction(numeratorExpression: AXMathExpressionNumber(content: "1"), denimonatorExpression: AXMathExpressionNumber(content: "2"))
        let all = AXMathExpressionFenced(expressions: [x, half], open: "(", close: ")")
        XCTAssertEqual(all.expressions.count, 2)
        XCTAssertEqual((half.numeratorExpression as? AXMathExpressionNumber)?.content, "1")
    }
}

/// What every object of UIKit's says by itself or by a closure
final class AskedEachTimeTests: XCTestCase {
    private final class Own: UIView {
        override var accessibilityNavigationStyle: UIAccessibilityNavigationStyle { get { .combined } set {} }
        override var accessibilityAttributedHint: NSAttributedString? { get { NSAttributedString(string: "own") } set {} }
    }
    @MainActor func testClosuresAreAskedEachTime() {
        let v = UIView()
        var n = 0
        v.isAccessibilityElementBlock = { true }
        v.accessibilityLabelBlock = { n += 1; return "asked \(n)" }
        v.accessibilityTraitsBlock = { .button }
        v.accessibilityUserInputLabelsBlock = { ["a"] }
        v.accessibilityFrameBlock = { CGRect(x: 1, y: 2, width: 3, height: 4) }
        v.accessibilityActivateBlock = { n = 10; return true }
        XCTAssertTrue(v.isAccessibilityElement)
        XCTAssertEqual([v.accessibilityLabel, v.accessibilityLabel], ["asked 1", "asked 2"])
        XCTAssertEqual(v.accessibilityTraits, .button)
        XCTAssertEqual(v.accessibilityUserInputLabels, ["a"])
        XCTAssertEqual(v.accessibilityActivationPoint, CGPoint(x: 2.5, y: 4))
        XCTAssertTrue(v.accessibilityActivate())
        XCTAssertEqual(n, 10)
        v.accessibilityLabelBlock = nil
        XCTAssertNil(v.accessibilityLabel)
        XCTAssertFalse(UIView().accessibilityActivate())
    }
    @MainActor func testWhatAnObjectIsToldAndWhatAClassSays() {
        let item = NSObject(), v = Own()
        item.accessibilityAttributedHint = NSAttributedString(string: "hint")
        item.accessibilityLanguage = "pt-BR"
        item.accessibilityExpandedStatus = .expanded
        XCTAssertEqual(item.accessibilityHint, "hint")
        XCTAssertEqual(item.accessibilityLanguage, "pt-BR")
        XCTAssertEqual(item.accessibilityExpandedStatus, .expanded)
        XCTAssertEqual((v as NSObject).accessibilityNavigationStyle, .combined)
        XCTAssertEqual((v as NSObject).accessibilityAttributedHint?.string, "own")
        XCTAssertEqual(UIView().accessibilityNavigationStyle, .automatic)
        XCTAssertTrue(UIView().accessibilityRespondsToUserInteraction)
        XCTAssertNil(UIView().automationElements)
    }

    // MARK: What a class of an app says itself

    private class Said: NSObject {
        var place = CGRect(x: 1, y: 2, width: 3, height: 4)
        override var accessibilityFrame: CGRect { get { place } set { place = newValue.insetBy(dx: 1, dy: 1) } }
        override var accessibilityLabel: String? { get { (super.accessibilityLabel ?? "no") + " label" } set { super.accessibilityLabel = newValue } }
        override func accessibilityActivate() -> Bool { true }
    }
    /// Who asks an object of it hears that, also where nothing is known of its class.
    @MainActor func testAnObjectOfAnAppSaysWhereItIs() {
        let o: NSObject = Said()
        XCTAssertEqual(o.accessibilityFrame, CGRect(x: 1, y: 2, width: 3, height: 4))
        o.accessibilityFrame = CGRect(x: 0, y: 0, width: 10, height: 10)
        XCTAssertEqual(o.accessibilityFrame, CGRect(x: 1, y: 1, width: 8, height: 8))
        XCTAssertEqual(o.accessibilityLabel, "no label")
        o.accessibilityLabel = "own"
        XCTAssertEqual(o.accessibilityLabel, "own label")
        XCTAssertTrue(o.accessibilityActivate())
        let plain = NSObject()
        plain.accessibilityFrame = CGRect(x: 5, y: 5, width: 5, height: 5)
        XCTAssertEqual(plain.accessibilityFrame.minX, 5)
        XCTAssertFalse(plain.accessibilityActivate())
    }

    // MARK: A view with much said of it

    private struct Grounds: View {
        @State var on = true
        var body: some View {
            Text("all")
                .background { if on { Color.red } }.background { Color.blue }.background { Text("a") }
                .background { if on { Color.red } }.background { Color.blue }.background { Text("b") }
                .background { if on { Color.red } }.background { Color.blue }.background { Text("c") }
                .background { if on { Color.red } }.background { Color.blue }.background { Text("d") }
                .onChange(of: on) { _, now in if now { on = false } }
        }
    }
    @MainActor func testManyGroundsUnderAView() { XCTAssertEqual(Set(AccessTests().elements(Grounds()).compactMap(\.accessibilityLabel)), ["all", "a", "b", "c", "d"]) }
}
