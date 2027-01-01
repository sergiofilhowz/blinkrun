import SwiftUI
import XCTest

/// Where the rows of an inline picker stand, as on Apple's simulator (iOS 27, measured in December 2026).
@MainActor final class InlineTests: XCTestCase {
    private final class Spots { var all: [String: CGFloat] = [:] }
    private struct Word: View {
        let s: String, spots: Spots
        init(_ s: String, _ spots: Spots) { (self.s, self.spots) = (s, spots) }
        var body: some View { Text(s).background { GeometryReader { g in Color.clear.onAppear { spots.all[s] = g.frame(in: .global).midY.rounded() } } } }
    }
    private var window: UIWindow!
    override func setUp() async throws { window = .ofThePhone() }
    override func tearDown() async throws { window.isHidden = true }
    private func spots<V: View>(_ make: (Spots) -> V) async throws -> [String: CGFloat] {
        let s = Spots()
        window.rootViewController = UIHostingController(rootView: make(s))
        window.makeKeyAndVisible()
        window.layoutIfNeeded()
        try await Task.sleep(for: .milliseconds(100))
        return s.all
    }
    private func pick(_ s: Spots, _ label: String = "label") -> some View {
        Picker(selection: .constant(4)) { ForEach(3..<6, id: \.self) { Word("in \($0)", s) } } label: { Word(label, s) }.pickerStyle(.inline)
    }
    func testInAListItIsASectionWithItsLabelAsTheTitle() async throws {
        let all = try await spots { s in Form { Word("before", s); pick(s); Word("after", s) } }
        XCTAssertEqual(all, ["before": 123, "label": 187, "in 3": 233, "in 4": 285, "in 5": 337, "after": 424])
    }
    func testWithoutItsLabelItHasNoTitle() async throws {
        let all = try await spots { s in Form { Word("before", s); pick(s).labelsHidden() } }
        XCTAssertEqual(all, ["before": 123, "in 3": 210, "in 4": 262, "in 5": 314])
    }
    func testInASectionTheLabelIsARow() async throws {
        let all = try await spots { s in Form { Section { pick(s); Word("last", s) } } }
        XCTAssertEqual(all, ["label": 123, "in 3": 175, "in 4": 227, "in 5": 279, "last": 331])
    }
    func testARowOfSpacersKeepsItsDistance() {
        func high<V: View>(_ v: V) -> CGFloat { UIHostingController(rootView: v).sizeThatFits(in: CGSize(width: 200, height: 1000)).height }
        XCTAssertEqual(high(VStack { HStack { Spacer() }; Color.red.frame(height: 10) }), 18)
        XCTAssertEqual(high(VStack { Color.red.frame(height: 10); HStack { Spacer(); Spacer() }; Color.red.frame(height: 10) }), 36)
    }
}
