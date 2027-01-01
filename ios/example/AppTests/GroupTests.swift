@_spi(Fingers) @_spi(Modules) import UIKit
@_spi(Modules) import SwiftUI
import XCTest
@testable import App

/// Boxes with a name, controls that belong together, forms without a list, and what is kept for the next launch. The places are those of Apple's.
@MainActor final class GroupTests: XCTestCase {
    private var window: UIWindow!
    override func setUp() async throws { window = .ofThePhone() }
    override func tearDown() async throws { window.isHidden = true }
    @MainActor private final class Places { var all: [String: CGRect] = [:] }
    private let places = Places()
    private func at(_ name: String, _ v: some View) -> some View { let p = places; return v.background(GeometryReader { g in Color.clear.onAppear { p.all[name] = g.frame(in: .global) } }) }
    private func show(_ v: some View) { window.rootViewController = UIHostingController(rootView: v); window.makeKeyAndVisible(); window.layoutIfNeeded() }
    private func check(_ name: String, _ x: CGFloat, _ width: CGFloat, _ height: CGFloat, line: UInt = #line) {
        guard let r = places.all[name] else { return XCTFail("no \(name)", line: line) }
        for (a, b) in [(r.minX, x), (r.width, width), (r.height, height)] { XCTAssertEqual(a, b, accuracy: 0.34, "\(name) \(r)", line: line) }
    }
    private func tap(_ name: String) async throws { let r = try XCTUnwrap(places.all[name]), f = Finger(CGPoint(x: r.midX, y: r.midY), in: window); f.down(); f.up(); try await Task.sleep(for: .milliseconds(200)) }

    func testABoxIsAsWideAsThereIsRoomOnceItHasAName() {
        show(VStack(alignment: .leading, spacing: 12) {
            at("named", GroupBox("Name") { at("inside", Color.red.frame(width: 40, height: 20)) })
            at("nameless", GroupBox { Color.red.frame(width: 40, height: 20) })
            at("fixed", GroupBox("Name") { Color.red.frame(width: 100, height: 20) }.fixedSize())
        }.padding())
        check("named", 16, 370, 82.98)
        check("inside", 181, 40, 20)
        check("nameless", 16, 72, 52)
        check("fixed", 16, 132, 82.98)
    }
    func testAGaugeIsAsLargeAsItsStyleAndSaysHowFullItIs() {
        func all(_ v: UIView) -> [NSObject] { ((v.accessibilityElements as? [NSObject]) ?? v.subviews).flatMap { o in o.isAccessibilityElement ? [o] : (o as? UIView).map(all) ?? [] } }
        show(VStack(alignment: .leading, spacing: 14) {
            at("linear", Gauge(value: 30, in: 0...120) { Text("Speed") } currentValueLabel: { Text("30") })
            at("line", Gauge(value: 0.25) { Text("Line") }.gaugeStyle(.accessoryLinear))
            at("thin", Gauge(value: 2.0) { Text("Thin") } currentValueLabel: { Text("all") }.gaugeStyle(.accessoryLinearCapacity))
            at("ring", Gauge(value: 0.4) { Text("km") } currentValueLabel: { Text("40") }.gaugeStyle(.accessoryCircular))
            at("full", Gauge(value: 0.4) { Text("km") } currentValueLabel: { Text("40") }.gaugeStyle(.accessoryCircularCapacity).frame(width: 120, height: 120))
        }.padding(20))
        check("linear", 20, 362, 73.74)
        check("line", 20, 362, 8)
        check("thin", 20, 362, 46.67)
        check("ring", 20, 58, 58)
        check("full", 20, 120, 120)
        XCTAssertEqual(all(window.rootViewController!.view).map { "\($0.accessibilityLabel ?? "-"): \($0.accessibilityValue ?? "-")" }, ["Speed, 30: 25%", "Line: 25%", "Thin, all: 100%", "km, 40: 40%", "40: 40%"])
    }
    func testControlsThatBelongTogetherAreTheEvenPartsOfOne() async throws {
        @MainActor final class Said { var all: [String] = [] }
        let said = Said()
        show(VStack(alignment: .leading, spacing: 12) {
            at("group", ControlGroup { Button { said.all.append("one") } label: { at("one", Text("One")) }; Button { said.all.append("two") } label: { at("two", Text("Two")) } })
            at("palette", ControlGroup { Button("A") {} }.controlGroupStyle(.palette))
        }.padding())
        check("group", 16, 370, 31)
        check("palette", 16, 0, 0)
        XCTAssertEqual(places.all["one"]!.midX, 108.5, accuracy: 0.5)
        XCTAssertEqual(places.all["two"]!.midX, 293.5, accuracy: 0.5)
        try await tap("two")
        try await tap("one")
        XCTAssertEqual(said.all, ["two", "one"])
    }
    func testInColumnsNamesEndWhereControlsBegin() {
        show(Form { at("field", TextField("Name", text: .constant("Ada"))); at("key", LabeledContent("Key", value: "Value")); at("switch", Toggle("On", isOn: .constant(true))); at("words", Text("Words")); at("long", LabeledContent("A longer name") { Color.red.frame(width: 30, height: 10) }) }.formStyle(.columns))
        let long = places.all["long"]!, edge = long.maxX - 30
        check("long", 0, long.width, long.height)
        XCTAssertEqual(places.all["field"]!.minX, edge, accuracy: 0.34)
        XCTAssertEqual(places.all["field"]!.maxX, 402, accuracy: 0.34)
        XCTAssertEqual(places.all["words"]!.minX, edge, accuracy: 0.34)
        XCTAssertEqual(places.all["switch"]!.maxX, edge + 61, accuracy: 0.34)
        XCTAssertLessThan(places.all["key"]!.minX, edge)
    }
    func testWhatIsKeptAsSomethingElseIsReadAsUserDefaultsReadsIt() throws {
        let d = try XCTUnwrap(UserDefaults(suiteName: "groups"))
        for (k, v) in ["yes": "YES", "five": "5", "half": "2.5", "three": 3, "one": 1, "long": 2.5] as [String: Any] { d.set(v, forKey: k) }
        XCTAssertEqual(AppStorage(wrappedValue: false, "yes", store: d).wrappedValue, true)
        XCTAssertEqual(AppStorage(wrappedValue: false, "one", store: d).wrappedValue, true)
        XCTAssertEqual(AppStorage(wrappedValue: 7, "five", store: d).wrappedValue, 5)
        XCTAssertEqual(AppStorage(wrappedValue: 7, "long", store: d).wrappedValue, 2)
        XCTAssertEqual(AppStorage(wrappedValue: 7.5, "half", store: d).wrappedValue, 2.5)
        XCTAssertEqual(AppStorage(wrappedValue: "usual", "three", store: d).wrappedValue, "3")
        XCTAssertEqual(AppStorage<Bool?>("yes", store: d).wrappedValue, true)
        XCTAssertNil(AppStorage<Int?>("none", store: d).wrappedValue)
        XCTAssertEqual(AppStorage(wrappedValue: 7, "none", store: d).wrappedValue, 7)
    }
}
