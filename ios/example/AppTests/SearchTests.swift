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
    /// On the glass at the bottom it says what is looked for, also once it was drawn.
    func testTheFieldSaysWhatItIsFor() {
        func field(_ v: UIView) -> UITextField? { v as? UITextField ?? v.subviews.lazy.compactMap(field).first { _ in true } }
        _ = show()
        _ = UIGraphicsImageRenderer(bounds: window.bounds).image { _ in window.drawHierarchy(in: window.bounds, afterScreenUpdates: true) }
        XCTAssertEqual(field(window)?.placeholder, "Find a row")
    }
    /// What an app puts where the title is goes with it: while one searches, and where the bar is hidden.
    func testWhatIsInPlaceOfTheTitleGoesToo() throws {
        struct Named: View {
            var bar = Visibility.visible
            @State var words = ""
            var body: some View {
                NavigationStack {
                    List(0..<30) { Text("Row \($0)") }.searchable(text: $words, prompt: "Find a row").navigationBarTitleDisplayMode(.inline)
                        .toolbar { ToolbarItem(placement: .principal) { Text("Mine") } }.toolbar(bar, for: .navigationBar)
                }
            }
        }
        window.rootViewController = UIHostingController(rootView: Named())
        window.makeKeyAndVisible()
        XCTAssertNotNil(room("Mine"))
        try tap("Find a row")
        XCTAssertNil(room("Mine"))
        window.rootViewController = UIHostingController(rootView: Named(bar: .hidden))
        XCTAssertNotNil(room("Row 0"))
        XCTAssertNil(room("Mine"))
    }
    /// What an app wants in its sidebar is at the bottom of a phone, where the list shows.
    func testAFieldForASidebar() throws {
        func field(_ v: some View) -> CGRect? { window.rootViewController = UIHostingController(rootView: v); window.makeKeyAndVisible(); return room("Search") }
        let rows = List(0..<30) { Text("Row \($0)") }.navigationTitle("Rows").searchable(text: .constant(""), placement: .sidebar)
        let low = try XCTUnwrap(field(NavigationStack { rows }))
        XCTAssertGreaterThan(low.minY, 780)
        XCTAssertEqual(field(NavigationSplitView { rows } detail: { Text("Detail") }), low)
        XCTAssertNil(field(NavigationSplitView(preferredCompactColumn: .constant(.detail)) { List(0..<30) { Text("Row \($0)") } } detail: { Text("Detail") }.searchable(text: .constant(""), placement: .sidebar)))
    }
    /// Said around the whole stack, it is the field of its first screen, and ends like one that is said inside.
    func testTheFieldAroundAStackEnds() throws {
        final class Box { var on = false }
        struct Around: View { let box: Box; @State var on = false; @State var words = ""
            var body: some View { NavigationStack { List(0..<30) { Text("Row \($0)") }.navigationTitle("Rows") }.searchable(text: $words, isPresented: $on, prompt: "Find a row").onChange(of: on) { _, now in box.on = now } } }
        let box = Box()
        window.rootViewController = UIHostingController(rootView: Around(box: box))
        window.makeKeyAndVisible()
        let low = try XCTUnwrap(room("Find a row"))
        try tap("Find a row")
        XCTAssertTrue(box.on)
        try tap("close")
        XCTAssertFalse(box.on)
        XCTAssertEqual(room("Find a row"), low)
    }
    /// A tab to search in that is tied to the search: it stands apart, begins the search, and who ends that is back where they came from.
    func testATabThatBeginsTheSearch() throws {
        struct Shown: View { let what: String, said: Said; @Environment(\.isSearching) private var on
            var body: some View { List(0..<30) { Text("\(what) \($0)") }.onAppear { said.log.append("+ " + what) }.onDisappear { said.log.append("- " + what) }.onChange(of: on, initial: true) { said.log.append("\(what) \(on)") } } }
        struct Three: View { let said: Said, whole: Bool; @State var tab = 1; @State var words = ""
            @ViewBuilder private var found: some View { if whole { Shown(what: "Found", said: said) } else { Shown(what: "Found", said: said).searchable(text: $words, prompt: "Find a row") } }
            private var tabs: some View {
                TabView(selection: $tab) {
                    Tab("One", systemImage: "house", value: 0) { NavigationStack { Shown(what: "One", said: said) } }
                    Tab("Two", systemImage: "star", value: 1) { NavigationStack { Shown(what: "Two", said: said) } }
                    Tab(value: 9, role: .search) { NavigationStack { found } }
                }.tabViewSearchActivation(.searchTabSelection).onChange(of: tab) { said.log.append("tab \(tab)") }
            }
            var body: some View { if whole { tabs.searchable(text: $words, prompt: "Find a row") } else { tabs } }
        }
        for whole in [false, true] {
            let said = Said()
            window.rootViewController = UIHostingController(rootView: Three(said: said, whole: whole))
            window.makeKeyAndVisible()
            XCTAssertEqual(room("One"), CGRect(x: 25, y: 795, width: 94, height: 54))
            XCTAssertEqual(room("Search"), CGRect(x: 319, y: 791, width: 62, height: 62))
            for turn in 1...2 {
                said.log = []
                let r = try XCTUnwrap(room("Search")), f = Finger(CGPoint(x: r.midX, y: r.midY), in: window)
                f.down(); f.up()
                XCTAssertEqual(room("Two"), CGRect(x: 28, y: 798, width: 48, height: 48), "small, with the tab that it came from")
                XCTAssertEqual(try XCTUnwrap(room("Close")).midX, 370, accuracy: 0.1)
                XCTAssertEqual(try XCTUnwrap(room("Close")).midY, 514, accuracy: 0.1)
                XCTAssertEqual(said.log, ["tab 9", "+ Found", "Found false", "- Two", "Found true"] + (whole ? ["Two true"] : []), "\(turn)")
                said.log = []
                try tap("Close")
                XCTAssertNil(room("Close"))
                XCTAssertEqual(room("Two"), CGRect(x: 111, y: 795, width: 94, height: 54))
                XCTAssertEqual(said.log, ["tab 1", "Found false"] + (whole ? ["Two false"] : []) + ["+ Two", "Two false", "- Found"], "\(turn)")
            }
        }
    }
    /// How wide the others are beside it; and with the small one somebody goes back without an end to the search.
    func testTheTabsBesideTheOneToSearchIn() throws {
        struct Some: View { let said: Said, names: [String]; @State var tab = 0; @State var words = ""
            var body: some View {
                TabView(selection: $tab) {
                    ForEach(names.indices, id: \.self) { i in Tab(names[i], systemImage: "star", value: i) { List(0..<30) { Text("\(names[i]) \($0)") } } }
                    Tab(value: 9, role: .search) { NavigationStack { List(0..<30) { Text("Found \($0)") }.searchable(text: $words, prompt: "Find a row") } }
                }.tabViewSearchActivation(.searchTabSelection).onChange(of: tab) { said.log.append("tab \(tab)") }.onChange(of: words) { said.log.append("words \(words)") }
            }
        }
        for (names, wide, step) in [(["One", "Two"], 94, 86), (["One", "Two", "Three"], 100.667, 90.667), (["One", "Two", "Three", "Four"], 76, 68.667), (["Recommended", "Subscriptions"], 113.667, 105.667)] as [([String], CGFloat, CGFloat)] {
            let said = Said()
            window.rootViewController = UIHostingController(rootView: Some(said: said, names: names))
            window.makeKeyAndVisible()
            for (i, n) in names.enumerated() {
                let r = try XCTUnwrap(room(n))
                XCTAssertEqual(r.minX, 25 + CGFloat(i) * step, accuracy: 0.01, n)
                XCTAssertEqual(r.width, wide, accuracy: 0.01, n)
            }
            guard names.count == 4 else { continue }
            func press(_ n: String) throws { let r = try XCTUnwrap(room(n), n), f = Finger(CGPoint(x: r.midX, y: r.midY), in: window); f.down(); f.up(); window.layoutIfNeeded() }
            try press("Search")
            try tap("R")
            try tap("Search")
            XCTAssertEqual(room("One"), CGRect(x: 28, y: 798, width: 48, height: 48))
            XCTAssertEqual(try XCTUnwrap(room("Close")).midX, 350, accuracy: 0.1)
            try press("One")
            try press("Search")
            XCTAssertEqual(said.log, ["tab 9", "words R", "tab 0", "tab 9"])
            XCTAssertNotNil(room("Close"), "the search went on")
        }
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
