import SwiftUI
import XCTest
@testable import App

/// Tabs that are described by their values, which the selection gives a type.
@MainActor final class TabContentTests: XCTestCase {
    private enum Place: Hashable { case home, list, more(Int) }
    /// Tabs of an app's own, with a state.
    private struct More: TabContent {
        @State private var n = 1
        var body: some TabContent<Place> {
            Tab("More \(n)", systemImage: "star", value: .more(1)) { Text("more \(n)").onAppear { n = 2 } }
        }
    }
    private struct All: View {
        @State var at: Place
        let on: Bool, all: [Int]
        var body: some View {
            TabView(selection: $at) {
                Tab("Home", systemImage: "house", value: .home) { Text("at home") }.badge(3)
                Tab("List", systemImage: "list.bullet", value: .list) { Text("a list") }.customizationID("list").badge("New").accessibilityIdentifier("second")
                if on { More() }
                ForEach(all, id: \.self) { n in Tab("T\(n)", systemImage: "star", value: Place.more(n)) { Text("number \(n)") } }
            }
        }
    }
    private func words(_ v: some View) async -> [String] {
        let w = UIWindow(frame: CGRect(x: 0, y: 0, width: 402, height: 874))
        w.rootViewController = UIHostingController(rootView: v)
        w.isHidden = false
        w.layoutIfNeeded()
        try? await Task.sleep(nanoseconds: 50_000_000)
        w.layoutIfNeeded()
        var out: [String] = []
        func look(_ e: Any) {
            guard let e = e as? NSObject else { return }
            if e.isAccessibilityElement { out.append(e.accessibilityLabel ?? ""); return }
            for k in e.accessibilityElements ?? [] { look(k) }
            (e as? UIView)?.subviews.forEach(look)
        }
        look(w)
        return out
    }
    func testTheSelectionSaysWhatAValueIs() async {
        do { let w = await words(All(at: .list, on: false, all: [7])); XCTAssertEqual(w, ["a list", "Home", "List", "T7"]) }
        do { let w = await words(All(at: .more(1), on: true, all: [])); XCTAssertEqual(w, ["more 2", "Home", "List", "More 2"]) }
        do { let w = await words(All(at: .more(8), on: true, all: [7, 8])); XCTAssertEqual(w, ["number 8", "Home", "List", "More 1", "T7", "T8"]) }
        do { let w = await words(TabView { Tab("One", systemImage: "star") { Text("first") }; Tab("Two", systemImage: "star") { Text("second") } }); XCTAssertEqual(w, ["first", "One", "Two"]) }
    }
}
