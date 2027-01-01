@_spi(Fingers) @_spi(Modules) import UIKit
@_spi(Modules) import QuartzCore
import SwiftUI
import XCTest
@testable import App

/// The field that `searchable` gives a screen: where it is, what the app hears of it, and how a finger finds it.
@MainActor final class SearchTests: XCTestCase {
    private final class Said { var words = "", log: [String] = [], isOn = false, dismiss: (() -> Void)? }
    private struct Rows: View {
        let said: Said, place: SearchFieldPlacement
        @State var words = ""
        private struct Inner: View {
            let said: Said, words: String
            @Environment(\.isSearching) private var on
            @Environment(\.dismissSearch) private var dismiss
            var body: some View {
                List((0..<30).map { "Row \($0)" }.filter { words.isEmpty || $0.contains(words) }, id: \.self) { Text($0) }
                    .onChange(of: on, initial: true) { _, now in said.isOn = now; said.dismiss = { dismiss() } }
            }
        }
        var body: some View {
            NavigationStack {
                Inner(said: said, words: words)
                    .navigationTitle("Rows")
                    .searchable(text: $words, placement: place, prompt: "Find a row")
                    .onSubmit(of: .search) { said.log.append("search \(words)") }
                    .onSubmit { said.log.append("text") }
                    .onChange(of: words, initial: true) { _, now in said.words = now }
            }
        }
    }
    private var window: UIWindow!
    override func setUp() async throws { window = .ofThePhone() }
    override func tearDown() async throws { window.isHidden = true; Frame.stands = nil }
    private func show(_ place: SearchFieldPlacement = .automatic) -> Said {
        let said = Said()
        window.rootViewController = UIHostingController(rootView: Rows(said: said, place: place))
        window.makeKeyAndVisible()
        window.layoutIfNeeded()
        return said
    }
    /// Where something is that is read like that, and nil if nothing is.
    private func room(_ label: String) -> CGRect? {
        func look(_ o: NSObject) -> CGRect? {
            if o.accessibilityLabel == label || (o as? UITextField)?.placeholder == label, o.accessibilityFrame.width > 0 { return o.accessibilityFrame }
            for one in o.accessibilityElements ?? (o as? UIView)?.subviews ?? [] { if let one = one as? NSObject, let r = look(one) { return r } }
            return nil
        }
        window.layoutIfNeeded()
        return [window, Keyboard.window].lazy.compactMap { $0.flatMap(look) }.first { _ in true }
    }
    private func tap(_ label: String) throws {
        let r = try XCTUnwrap(room(label), label), f = Finger(CGPoint(x: r.midX, y: r.midY), in: ["close", "Close", "Clear text", "Find a row"].contains(label) ? window : Keyboard.window!)
        f.down(); f.up()
        window.layoutIfNeeded()
    }
    private func pull(_ from: CGFloat, _ by: CGFloat) async throws {
        let f = Finger(CGPoint(x: 200, y: from), in: window)
        f.down()
        for i in 1...20 { f.move(to: CGPoint(x: 200, y: from + by * CGFloat(i) / 20)); try await Task.sleep(for: .milliseconds(5)) }
        // It leaves from where it rests: one that says nothing more is as fast as it was last.
        for _ in 1...5 { try await Task.sleep(for: .milliseconds(20)); f.move(to: CGPoint(x: 200, y: from + by)) }
        f.up()
        try await Task.sleep(for: .milliseconds(700))
    }

    /// In the bar at the bottom a space that doesn't grow only parts two buttons, and the other takes all there is.
    func testSpacesAtTheBottom() throws {
        window.rootViewController = UIHostingController(rootView: NavigationStack { Text("Here").toolbar {
            ToolbarItem(placement: .bottomBar) { Button("One", systemImage: "star") {} }
            ToolbarSpacer(.flexible, placement: .bottomBar)
            ToolbarItem(placement: .bottomBar) { Button("Two", systemImage: "heart") {} }
            ToolbarSpacer(.fixed, placement: .bottomBar)
            ToolbarItem(placement: .bottomBar) { Button("Three", systemImage: "bell") {} }
        } })
        window.makeKeyAndVisible()
        for (s, x) in [("One", 52.0), ("Two", 290), ("Three", 350)] { XCTAssertEqual(try XCTUnwrap(room(s), s).midX, x, accuracy: 0.7, s) }
    }
    /// In a tab, over what doesn't scroll, the field stays under a bar that is empty, and the rest begins under both.
    func testTheFieldOfATabThatDoesNotScroll() throws {
        window.rootViewController = UIHostingController(rootView: TabView { NavigationStack { Text("Here").searchable(text: .constant(""), prompt: "Find a row") }.tabItem { Text("One") }; Text("B").tabItem { Text("Two") } })
        window.makeKeyAndVisible()
        XCTAssertEqual(try XCTUnwrap(room("Find a row")).midY, 138, accuracy: 0.5)
        XCTAssertEqual(try XCTUnwrap(room("Here")).midY, 480.5, accuracy: 0.5)
    }
    func testTheFieldIsAtTheBottomAndGoesOverTheKeys() throws {
        let said = show(), low = try XCTUnwrap(room("Find a row")), first = try XCTUnwrap(room("Row 0"))
        XCTAssertEqual(low.midY, 822, accuracy: 1)
        XCTAssertNotNil(room("Rows"))
        XCTAssertNil(room("close"))
        try tap("Find a row")
        XCTAssertTrue(said.isOn)
        XCTAssertEqual(try XCTUnwrap(room("Find a row")).midY, 514, accuracy: 1)
        XCTAssertNil(room("Rows"), "nothing but the field and the list")
        XCTAssertLessThan(try XCTUnwrap(room("Row 0")).midY, first.midY)
        try tap("close")
        XCTAssertFalse(said.isOn)
        XCTAssertEqual(room("Find a row"), low)
        XCTAssertEqual(room("Row 0"), first)
    }
    func testWhatIsTypedIsSearchedFor() throws {
        let said = show()
        try tap("Find a row")
        for k in ["R", "o", "w", "space", "numbers", "2"] { try tap(k) }
        XCTAssertEqual(said.words, "Row 2")
        XCTAssertNil(room("Row 1"))
        XCTAssertNotNil(room("Row 20"))
        try tap("Search")
        XCTAssertEqual(said.log, ["search Row 2"], "not as a field of the screen's")
        XCTAssertTrue(said.isOn, "one still searches, without keys")
        XCTAssertNotNil(room("close"))
        try tap("Clear text")
        XCTAssertEqual(said.words, "")
        XCTAssertTrue(said.isOn)
    }
    func testTheAppEndsIt() throws {
        let said = show()
        try tap("Find a row")
        try tap("R")
        XCTAssertEqual(said.words, "R")
        said.dismiss?()
        window.layoutIfNeeded()
        XCTAssertNotNil(room("Rows"))
        XCTAssertFalse(said.isOn)
        XCTAssertEqual(said.words, "")
    }
    func testADrawerComesOutWhenItIsPulled() async throws {
        let said = show(.navigationBarDrawer), first = try XCTUnwrap(room("Row 0"))
        XCTAssertNil(room("Find a row"))
        try await pull(300, 30)
        XCTAssertNil(room("Find a row"), "not by so little")
        XCTAssertEqual(room("Row 0"), first)
        try await pull(300, 120)
        XCTAssertEqual(try XCTUnwrap(room("Find a row")).midY, 190, accuracy: 1)
        XCTAssertEqual(try XCTUnwrap(room("Row 0")).midY, first.midY + 54, accuracy: 0.5)
        try tap("Find a row")
        XCTAssertTrue(said.isOn)
        XCTAssertEqual(try XCTUnwrap(room("Find a row")).midY, 84, accuracy: 1)
        try tap("Close")
        try await pull(500, -40)
        XCTAssertNil(room("Find a row"), "and goes in again")
    }
    func testALargeTitleIsOpenOrClosed() async throws {
        _ = show()
        let first = try XCTUnwrap(room("Row 1"))
        try await pull(500, -30)
        XCTAssertEqual(room("Row 1"), first)
        try await pull(500, -45)
        XCTAssertEqual(try XCTUnwrap(room("Row 1")).midY, first.midY - 52, accuracy: 0.5)
    }
}
