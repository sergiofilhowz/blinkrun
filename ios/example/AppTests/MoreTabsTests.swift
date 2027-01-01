import SwiftUI
@_spi(Modules) import UIKit
import XCTest

/// More tabs than the five that have room: the last one leads to a list of the others. What is heard, and in which order, is as on Apple's.
@MainActor final class MoreTabsTests: XCTestCase {
    private final class Heard { var all: [String] = [] }
    private struct Page: View {
        let i: Int, heard: Heard
        var body: some View { Text("Page \(i)").onAppear { heard.all.append("+\(i)") }.onDisappear { heard.all.append("-\(i)") } }
    }
    private struct Tabs: View {
        let heard: Heard
        @State var at: Int
        var body: some View {
            TabView(selection: $at) { ForEach(0..<7) { i in Page(i: i, heard: heard).tabItem { Label("T\(i)", systemImage: "star") }.tag(i) } }
                .onChange(of: at) { heard.all.append("at \(at)") }
        }
    }
    private var window: UIWindow!
    override func setUp() async throws { window = UIWindow(frame: UIScreen.main.bounds); window.isHidden = false }
    override func tearDown() async throws { window.isHidden = true }
    private func said(_ h: Heard) -> [String] { window.layoutIfNeeded(); RunLoop.main.run(until: Date() + 0.6); defer { h.all = [] }; return h.all }
    private func press(_ name: String, line: UInt = #line) {
        func find(_ o: NSObject) -> NSObject? {
            if o.accessibilityLabel == name, o.accessibilityFrame.width > 0 { return o }
            for one in ((o as? UIView)?.subviews ?? []) + (o.accessibilityElements ?? []) { if let one = one as? NSObject, let f = find(one) { return f } }
            return nil
        }
        window.layoutIfNeeded()
        guard let r = find(window)?.accessibilityFrame else { return XCTFail("no \(name)", line: line) }
        let f = Finger(CGPoint(x: r.midX, y: r.midY), in: window)
        f.down(); f.up()
    }
    private func table() -> UITableView? { func look(_ v: UIView) -> UITableView? { v as? UITableView ?? v.subviews.lazy.compactMap(look).first }; return look(window) }

    func testTheListAndWhatIsChosenInIt() throws {
        let h = Heard()
        window.rootViewController = UIHostingController(rootView: Tabs(heard: h, at: 0))
        XCTAssertEqual(said(h), ["+0"])
        press("More")
        XCTAssertEqual(said(h), ["-0"])
        XCTAssertEqual(table()?.numberOfRows(inSection: 0), 3)
        press("T5")
        XCTAssertEqual(said(h), ["+5"])
        // The app's choice is as it was, and the row of tabs goes back to it.
        press("T0")
        XCTAssertEqual(said(h), ["+0", "-5"])
        press("More")
        XCTAssertEqual(said(h), ["+5", "-0"])
        press("More")
        XCTAssertEqual(said(h), ["-5"])
        press("T1")
        XCTAssertEqual(said(h), ["at 1", "+1"])
    }
    func testWhatTheAppChooses() {
        let h = Heard()
        window.rootViewController = UIHostingController(rootView: Tabs(heard: h, at: 5))
        XCTAssertEqual(said(h), ["+5"])
        press("T0")
        XCTAssertEqual(said(h), ["at 0", "+0", "-5"])
    }
    /// The list of UIKit is under the bar and under the row of tabs, and begins where they end.
    func testTheListKeepsClearOfTheBars() throws {
        window.rootViewController = UIHostingController(rootView: Tabs(heard: Heard(), at: 0))
        _ = said(Heard())
        press("More")
        _ = said(Heard())
        let t = try XCTUnwrap(table()), first = try XCTUnwrap(t.cellForRow(at: [0, 0]))
        XCTAssertEqual(t.convert(t.bounds, to: nil), window.bounds)
        XCTAssertEqual(t.safeAreaInsets, UIEdgeInsets(top: root.top + 54, left: 0, bottom: 83, right: 0))
        XCTAssertEqual(first.convert(first.bounds, to: nil).minY, root.top + 54, accuracy: 0.01)
    }
    private var root: UIEdgeInsets { window.rootViewController!.view.safeAreaInsets }
    private struct Words: UIViewRepresentable {
        func makeUIView(context: Context) -> UITextView { let v = UITextView(); v.text = "Some words"; return v }
        func updateUIView(_ v: UITextView, context: Context) {}
    }
    /// The same for any view of an app that goes on under a bar; one that doesn't has nothing to keep clear of.
    func testAViewOfUIKitUnderABar() throws {
        func find(_ v: UIView) -> UITextView? { v as? UITextView ?? v.subviews.lazy.compactMap(find).first }
        window.rootViewController = UIHostingController(rootView: NavigationStack { Words().ignoresSafeArea().navigationTitle("T").navigationBarTitleDisplayMode(.inline) })
        window.layoutIfNeeded()
        XCTAssertEqual(try XCTUnwrap(find(window)).safeAreaInsets, UIEdgeInsets(top: root.top + 54, left: 0, bottom: root.bottom, right: 0))
        window.rootViewController = UIHostingController(rootView: NavigationStack { Words().navigationTitle("T").navigationBarTitleDisplayMode(.inline) })
        window.layoutIfNeeded()
        XCTAssertEqual(try XCTUnwrap(find(window)).safeAreaInsets, .zero)
    }
}
