@_spi(Fingers) @_spi(Modules) import UIKit
@_spi(Modules) import QuartzCore
@_spi(Modules) import SwiftUI
import XCTest
@testable import App

/// Rows that are chosen, and the columns of a NavigationSplitView, which are screens of one stack on a phone.
@MainActor final class ColumnTests: XCTestCase {
    private var window: UIWindow!
    override func setUp() async throws { window = .ofThePhone() }
    override func tearDown() async throws { window.isHidden = true }
    private func show(_ v: some View) { window.rootViewController = UIHostingController(rootView: v); window.makeKeyAndVisible(); window.layoutIfNeeded() }
    /// All that can be read on the screen: of a screen that another one covers nothing.
    private func read() -> [String: CGRect] {
        var all: [String: CGRect] = [:]
        func look(_ o: NSObject) {
            if let l = o.accessibilityLabel, o.accessibilityFrame.width > 0, all[l] == nil { all[l] = o.accessibilityFrame }
            for one in (o.accessibilityElements ?? []) + ((o as? UIView)?.subviews ?? []) { if let one = one as? NSObject { look(one) } }
        }
        window.layoutIfNeeded()
        look(window)
        return all
    }
    private func tap(_ s: String, line: UInt = #line) async throws {
        let r = try XCTUnwrap(read()[s], "no \(s) in \(read().keys.sorted())", line: line), f = Finger(CGPoint(x: r.midX, y: r.midY), in: window)
        f.down(); f.up()
        try await Task.sleep(for: .milliseconds(700))
    }

    @Observable final class Kept { var one: Int?; var other: String?; var some: Set<Int> = []; var path: [Int] = []; var column = NavigationSplitViewColumn.sidebar }
    private struct Two: View {
        @Bindable var kept: Kept
        var body: some View {
            NavigationSplitView { List(1..<6, id: \.self, selection: $kept.one) { Text("Thing \($0)") }.navigationTitle("Things") }
                detail: { if let n = kept.one { Text("About \(n)").navigationTitle("Title \(n)") } else { Text("Nothing") } }
        }
    }
    func testWhatIsChosenShowsTheNextColumnAndGoingBackChoosesNothing() async throws {
        let kept = Kept()
        show(Two(kept: kept))
        XCTAssertNotNil(read()["Thing 2"])
        XCTAssertNil(read()["Nothing"])
        try await tap("Thing 2")
        XCTAssertEqual(kept.one, 2)
        XCTAssertNotNil(read()["About 2"])
        XCTAssertNil(read()["Thing 2"])
        try await tap("Things")
        XCTAssertNil(kept.one)
        XCTAssertNotNil(read()["Thing 2"])
        kept.one = 4
        try await Task.sleep(for: .milliseconds(700))
        XCTAssertNotNil(read()["About 4"])
        kept.one = nil
        try await Task.sleep(for: .milliseconds(700))
        XCTAssertNotNil(read()["Thing 4"])
    }
    func testAStackInAColumnIsPartOfTheWholeOne() async throws {
        struct Whole: View {
            @Bindable var kept: Kept
            var body: some View {
                NavigationSplitView { List(1..<6, id: \.self, selection: $kept.one) { Text("Thing \($0)") }.navigationTitle("Things") } detail: {
                    NavigationStack(path: $kept.path) {
                        NavigationLink("Further", value: 7).navigationTitle("Detail").navigationDestination(for: Int.self) { Text("Page \($0)").navigationTitle("On \($0)") }
                    }
                }
            }
        }
        let kept = Kept()
        show(Whole(kept: kept))
        try await tap("Thing 3")
        try await tap("Further")
        XCTAssertEqual(kept.path, [7])
        XCTAssertNotNil(read()["Page 7"])
        kept.path.append(8)
        try await Task.sleep(for: .milliseconds(700))
        XCTAssertNotNil(read()["Page 8"])
        try await tap("On 7")
        XCTAssertEqual(kept.path, [7])
        try await tap("Detail")
        XCTAssertEqual(kept.path, [])
        XCTAssertEqual(kept.one, 3)
        XCTAssertNotNil(read()["Further"])
        try await tap("Things")
        XCTAssertNil(kept.one)
        XCTAssertNotNil(read()["Thing 3"])
    }
    func testThreeColumnsLeadOneToTheOther() async throws {
        struct Whole: View {
            @Bindable var kept: Kept
            var body: some View {
                NavigationSplitView { List(1..<4, id: \.self, selection: $kept.one) { Text("Thing \($0)") }.navigationTitle("Things") }
                    content: { List(["a", "b"], id: \.self, selection: $kept.other) { Text("Part \($0)") }.navigationTitle("Parts") }
                    detail: { Text("End \(kept.one ?? 0)\(kept.other ?? "")") }
            }
        }
        let kept = Kept()
        show(Whole(kept: kept))
        try await tap("Thing 1")
        try await tap("Part b")
        XCTAssertNotNil(read()["End 1b"])
        try await tap("Parts")
        XCTAssertNil(kept.other)
        XCTAssertEqual(kept.one, 1)
        XCTAssertNotNil(read()["Part b"])
    }
    func testTheAppSaysWhichColumnShows() async throws {
        struct Whole: View {
            @Bindable var kept: Kept
            var body: some View { NavigationSplitView(preferredCompactColumn: $kept.column) { Button("Go") { kept.column = .detail }.navigationTitle("Side") } detail: { Button("Home") { kept.column = .sidebar } } }
        }
        let kept = Kept()
        kept.column = .detail
        show(Whole(kept: kept))
        try await tap("Home")
        XCTAssertNotNil(read()["Go"])
        try await tap("Go")
        try await tap("Side")
        XCTAssertEqual(kept.column, .sidebar)
        XCTAssertNotNil(read()["Go"])
    }

    func testRowsAreChosenByTheirTagsOrNames() async throws {
        struct Whole: View {
            @Bindable var kept: Kept
            var body: some View { List(selection: $kept.other) { Text("A").tag("a"); Text("None"); Text("Off").tag("off").selectionDisabled(); ForEach(["x", "y"], id: \.self) { Text($0) } } }
        }
        let kept = Kept()
        show(Whole(kept: kept))
        try await tap("A")
        XCTAssertEqual(kept.other, "a")
        try await tap("y")
        XCTAssertEqual(kept.other, "y")
        try await tap("None")
        try await tap("Off")
        XCTAssertEqual(kept.other, "y")
    }
    func testSeveralRowsAreChosenWhileTheListIsEdited() async throws {
        struct Whole: View {
            @Bindable var kept: Kept
            @State var mode = EditMode.inactive
            var body: some View { VStack { Button("Edit") { mode = mode == .active ? .inactive : .active }; List(1..<6, id: \.self, selection: $kept.some) { Text("Thing \($0)") }.environment(\.editMode, $mode) } }
        }
        let kept = Kept()
        show(Whole(kept: kept))
        // Without that it is one of them, and that is forgotten as the list begins to be edited, or ends.
        try await tap("Thing 1")
        XCTAssertEqual(kept.some, [1])
        try await tap("Thing 2")
        XCTAssertEqual(kept.some, [2])
        try await tap("Edit")
        XCTAssertEqual(kept.some, [])
        for s in ["Thing 1", "Thing 3", "Thing 4", "Thing 3"] { try await tap(s) }
        XCTAssertEqual(kept.some, [1, 4])
        try await tap("Edit")
        XCTAssertEqual(kept.some, [])
    }
    /// A button in a row is pressed, and its row isn't chosen.
    func testAButtonInARowThatCanBeChosen() async throws {
        final class Pressed { var all: [Int] = [] }
        struct Whole: View {
            @Bindable var kept: Kept
            let pressed: Pressed
            var body: some View { List(1..<4, id: \.self, selection: $kept.one) { i in Button("Thing \(i)") { pressed.all.append(i) } } }
        }
        let kept = Kept(), pressed = Pressed()
        show(Whole(kept: kept, pressed: pressed))
        try await tap("Thing 2")
        XCTAssertEqual(pressed.all, [2])
        XCTAssertNil(kept.one)
    }
    /// A tag that may be nothing isn't of the kind that is chosen of.
    /// A tag that isn't one for what may be nothing: all are there, and none is chosen, whatever the `ForEach` calls them.
    func testATagThatLeavesOutWhatMayBeNothing() async throws {
        struct Two: View {
            @State private var now: Int? = 1
            var body: some View {
                Picker("Exact", selection: $now) { ForEach(0..<3) { Text("E \($0)").tag($0, includeOptional: false) } }.pickerStyle(.segmented)
                Picker("Both", selection: $now) { ForEach(0..<3) { Text("B \($0)").tag($0) } }.pickerStyle(.segmented)
            }
        }
        show(VStack { Two() })
        await until { Asked.tree().contains { $0.label == "E 1" } }
        let all = Asked.tree().filter { $0.kind == .button }
        XCTAssertEqual(all.map(\.label).filter { $0.count == 3 }, ["E 0", "E 1", "E 2", "B 0", "B 1", "B 2"])
        // All of a control are as wide as each other, to less than a point.
        XCTAssertEqual(Set(all.filter { $0.label.hasPrefix("E") }.map { ($0.frame.width * 100).rounded() }).count, 1)
    }
    func testATagOfAnotherKind() async throws {
        struct Whole: View {
            @Bindable var kept: Kept
            var body: some View { List(selection: $kept.other) { Text("A").tag("a"); Text("B").tag("b" as String?); Text("C").tag(3) } }
        }
        let kept = Kept()
        show(Whole(kept: kept))
        for s in ["A", "B", "C"] { try await tap(s) }
        XCTAssertEqual(kept.other, "a")
    }

    private final class Heard { var all: [String] = []; func take() -> [String] { defer { all = [] }; return all } }
    private struct Shown: View { let what: String, heard: Heard; var body: some View { Text(what).onAppear { heard.all.append("+" + what) }.onDisappear { heard.all.append("-" + what) } } }
    /// The last column is there from the beginning, and counts as if it showed until one has been there and is back.
    func testTheLastColumnIsThereBeforeItShows() async throws {
        struct Whole: View {
            @Bindable var kept: Kept
            let heard: Heard
            var body: some View {
                NavigationSplitView { List(1..<6, id: \.self, selection: $kept.one) { Text("Thing \($0)") }.navigationTitle("Things") } detail: { if let n = kept.one { Shown(what: "\(n)", heard: heard) } else { Shown(what: "none", heard: heard) } }
                    .onChange(of: kept.one) { heard.all.append("chosen") }
            }
        }
        let kept = Kept(), heard = Heard()
        show(Whole(kept: kept, heard: heard))
        try await Task.sleep(for: .milliseconds(200))
        XCTAssertEqual(heard.take(), ["+none"])
        try await tap("Thing 2")
        XCTAssertEqual(heard.take(), ["chosen", "+2", "-none"])
        try await tap("Things")
        XCTAssertEqual(heard.take(), ["chosen", "+none", "-2", "-none"])
        try await tap("Thing 3")
        XCTAssertEqual(heard.take(), ["chosen", "+3"])
    }
    /// What is between the first and the last has its rows from edge to edge.
    func testTheRowsOfTheMiddle() async throws {
        struct Whole: View {
            @Bindable var kept: Kept
            var body: some View { NavigationSplitView { List(1..<4, id: \.self, selection: $kept.one) { Text("Thing \($0)") } } content: { List(["a"], id: \.self, selection: $kept.other) { Text($0) } } detail: { Text("End") } }
        }
        let kept = Kept()
        show(Whole(kept: kept))
        XCTAssertEqual(read()["Thing 1"]?.minX ?? 0, 36, accuracy: 0.5)
        try await tap("Thing 1")
        XCTAssertEqual(read()["a"]?.minX ?? 0, 16, accuracy: 0.5)
    }
    func testAPhoneHasRoomForOneColumn() async throws {
        struct Whole: View {
            @State var seen = NavigationSplitViewVisibility.detailOnly
            var body: some View { NavigationSplitView(columnVisibility: $seen) { Text(seen == .all ? "all" : "other") } detail: { Text("End") } }
        }
        show(Whole())
        try await Task.sleep(for: .milliseconds(200))
        XCTAssertNotNil(read()["all"])
    }
}
