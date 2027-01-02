import SwiftUI
@_spi(Fingers) @_spi(Modules) import UIKit
import XCTest
@testable import App
/// What somebody finds who uses a small app for a while: what a screen shows follows what the app keeps, wherever that is read.
@MainActor final class FlowTests: XCTestCase {
    struct Good: Identifiable { let id: Int, name: String; var count: Int }
    struct Cart: View {
        @State var goods = [Good(id: 0, name: "A", count: 2), Good(id: 1, name: "B", count: 1), Good(id: 2, name: "C", count: 1)]
        var body: some View {
            List { ForEach($goods) { $g in HStack { Text(g.name); Stepper("\(g.count)", value: $g.count, in: 1...9).fixedSize(); Button("Out \(g.name)") { withAnimation { goods.removeAll { $0.id == g.id } } }.buttonStyle(.plain) } } }
        }
    }
    struct Shelf: View {
        @State private var liked: Set<Int> = []
        @State private var path: [Int] = []
        var body: some View {
            NavigationStack(path: $path) {
                List(0..<3, id: \.self) { NavigationLink("Row \($0)", value: $0) }.navigationTitle("Shelf")
                    .navigationDestination(for: Int.self) { i in VStack { Text(liked.contains(i) ? "Yes" : "No"); Button("Like") { liked.insert(i) } }.navigationTitle(liked.contains(i) ? "Liked" : "Plain") }
            }
        }
    }
    struct Inner: View {
        @State private var liked: Set<Int> = []
        var body: some View {
            Text("In \(liked.count)").navigationDestination(for: Int.self) { i in VStack { Text(liked.contains(i) ? "Yes" : "No"); Button("Like") { liked.insert(i) } } }
        }
    }
    struct Outer: View { var body: some View { NavigationStack { VStack { NavigationLink("Row 1", value: 1); Inner() } } } }
    struct Shown: View {
        @State private var isOn = false
        @State private var count = 0
        var body: some View { NavigationStack { Button("Go") { isOn = true }.navigationDestination(isPresented: $isOn) { VStack { Text("Count \(count)"); Button("Like") { count += 1 } } } } }
    }
    private var w: UIWindow!
    override func setUp() async throws { w = .ofThePhone() }
    override func tearDown() async throws { w.isHidden = true }
    private func show(_ v: some View) { w.rootViewController = UIHostingController(rootView: v); w.makeKeyAndVisible(); w.layoutIfNeeded() }
    private func look(_ l: String) -> NSObject? {
        func look(_ o: NSObject) -> NSObject? {
            if o.accessibilityLabel == l, o.accessibilityFrame.width > 0 { return o }
            for one in o.accessibilityElements ?? (o as? UIView)?.subviews ?? [] { if let one = one as? NSObject, let r = look(one) { return r } }
            return nil
        }
        w.layoutIfNeeded()
        return look(w)
    }
    private func tap(_ l: String, line: UInt = #line) async throws {
        let r = try XCTUnwrap(look(l), l, line: line).accessibilityFrame, f = Finger(CGPoint(x: r.midX, y: r.midY), in: w); f.down(); f.up()
        try await Task.sleep(for: .milliseconds(900)); w.layoutIfNeeded()
    }
    /// A row goes, and nobody asks for what was in it any more.
    func testCart() async throws {
        show(Cart())
        try await tap("Out C"); try await tap("Out A")
        XCTAssertNotNil(look("B")); XCTAssertNil(look("A")); XCTAssertNil(look("C"))
    }
    /// A screen that was pushed is made anew when what it reads changes, whoever says what there is for a value.
    func testShelf() async throws { show(Shelf()); try await tap("Row 1"); XCTAssertNotNil(look("No")); try await tap("Like"); XCTAssertNotNil(look("Yes")); XCTAssertNotNil(look("Liked")) }
    func testInner() async throws { show(Outer()); try await tap("Row 1"); XCTAssertNotNil(look("No")); try await tap("Like"); XCTAssertNotNil(look("Yes")) }
    func testShown() async throws { show(Shown()); try await tap("Go"); XCTAssertNotNil(look("Count 0")); try await tap("Like"); XCTAssertNotNil(look("Count 1")) }
    struct Linked: View {
        @State private var count = 0
        var body: some View { NavigationStack { NavigationLink("Go") { VStack { Text("Count \(count)"); Button("Like") { count += 1 } } } } }
    }
    func testLinked() async throws { show(Linked()); try await tap("Go"); XCTAssertNotNil(look("Count 0")); try await tap("Like"); XCTAssertNotNil(look("Count 1")) }
    /// What somebody else keeps, and the closure is made with
    @MainActor final class Model: ObservableObject { @Published var count = 0 }
    struct Teller: View { let count: Int; var body: some View { Text("Root").navigationDestination(for: Int.self) { i in Text("Count \(count)") } } }
    struct Keeper: View { @ObservedObject var m: Model; var body: some View { Teller(count: m.count) } }
    struct Kept: View { let m: Model; var body: some View { NavigationStack { VStack { NavigationLink("Row 1", value: 1); Keeper(m: m) } } } }
    func testTeller() async throws {
        let m = Model()
        show(Kept(m: m)); try await tap("Row 1"); XCTAssertNotNil(look("Count 0")); m.count = 1
        try await Task.sleep(for: .milliseconds(200)); XCTAssertNotNil(look("Count 1"))
    }
}
