@_spi(Fingers) import UIKit
import SwiftUI
import XCTest

/// What the view that has the focus copies, cuts and has pasted.
@MainActor final class ClipTests: XCTestCase {
    private var window: UIWindow!
    override func setUp() async throws { window = .ofThePhone(); UIPasteboard.general.strings = [] }
    override func tearDown() async throws { window.isHidden = true }
    private func wait(_ t: TimeInterval = 0.05) { RunLoop.main.run(until: Date(timeIntervalSinceNow: t)) }
    private final class Birds { var said: [String] = [] }
    private struct Nest: View {
        let log: Birds, field: Bool
        @State private var all = ["owl", "jay"]
        @State private var text = "words"
        @FocusState var on: Bool
        var body: some View {
            VStack {
                if field { TextField("Name", text: $text).focused($on) } else { Color.red.frame(width: 100, height: 100).focusable().focused($on) }
            }
            .copyable(all).cuttable(for: String.self) { defer { all = [] }; return all }
            .pasteDestination(for: String.self) { all += $0; log.said.append("has \(all)") } validator: { log.said.append("asked \($0)"); return $0.filter { $0 != "no" } }
            .onAppear { on = true }
        }
    }
    private func show(_ field: Bool) -> Birds {
        let log = Birds()
        window.rootViewController = UIHostingController(rootView: Nest(log: log, field: field))
        window.makeKeyAndVisible()
        window.layoutIfNeeded()
        wait()
        return log
    }
    private func first(_ v: UIView) -> UIView? { v.isFirstResponder ? v : v.subviews.lazy.compactMap { self.first($0) }.first }
    private func can(_ s: Selector) -> Bool { first(window)?.target(forAction: s, withSender: nil) != nil }

    func testTheViewWithTheFocus() {
        let log = show(false)
        XCTAssertFalse(can(#selector(UIResponder.paste(_:))))
        XCTAssertTrue(can(#selector(UIResponder.copy(_:))))
        window.type(.keyboardC, "c", holding: .command)
        XCTAssertEqual(UIPasteboard.general.strings, ["owl", "jay"])
        XCTAssertTrue(can(#selector(UIResponder.paste(_:))))
        window.type(.keyboardX, "x", holding: .command)
        XCTAssertEqual(UIPasteboard.general.strings, ["owl", "jay"])
        wait()
        // There is nothing left of them, and so all stays that was there.
        window.type(.keyboardC, "c", holding: .command)
        XCTAssertEqual(UIPasteboard.general.strings, ["owl", "jay"])
        UIPasteboard.general.strings = ["kite", "no"]
        window.type(.keyboardV, "v", holding: .command)
        wait()
        UIPasteboard.general.strings = ["no"]
        window.type(.keyboardV, "v", holding: .command)
        wait()
        XCTAssertEqual(log.said, ["asked [\"kite\", \"no\"]", "has [\"kite\"]", "asked [\"no\"]"])
    }
    /// A field does all that it can by itself.
    func testAFieldComesFirst() {
        let log = show(true), f = first(window) as! UITextField
        window.type(.keyboardC, "c", holding: .command)
        XCTAssertEqual(UIPasteboard.general.strings, ["owl", "jay"])
        f.selectAll(nil)
        window.type(.keyboardC, "c", holding: .command)
        XCTAssertEqual(UIPasteboard.general.strings, ["words"])
        f.selectedTextRange = f.textRange(from: f.endOfDocument, to: f.endOfDocument)
        window.type(.keyboardV, "v", holding: .command)
        wait()
        XCTAssertEqual(f.text, "words words")
        XCTAssertEqual(log.said, [])
    }
}
