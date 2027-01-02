@_spi(Fingers) import UIKit
import SwiftUI
import XCTest

/// Words of a Text that a finger chooses where the app lets it, as Apple's simulator showed them.
@MainActor final class ChosenTests: XCTestCase {
    private var window: UIWindow!
    private func show(_ v: some View) {
        window = .ofThePhone()
        window.rootViewController = UIHostingController(rootView: v)
        window.makeKeyAndVisible()
        window.layoutIfNeeded()
    }
    override func tearDown() async throws { UIPasteboard.general.string = nil; window.endEditing(true); window.isHidden = true }
    private func wait(_ s: TimeInterval) { RunLoop.main.run(until: Date(timeIntervalSinceNow: s)) }
    private func press(_ x: CGFloat, _ y: CGFloat, to p: CGPoint? = nil) {
        let f = Finger(CGPoint(x: x, y: y), in: window)
        f.down()
        wait(0.6)
        if let p { f.move(to: p) }
        f.up()
        wait(0.1)
    }
    private func tap(_ x: CGFloat, _ y: CGFloat, times: Int = 1) { for i in 1...times { let f = Finger(CGPoint(x: x, y: y), in: window, taps: i); f.down(); f.up() }; wait(0.05) }
    private func all(_ v: UIView? = nil) -> [UIView] { (v ?? window).subviews.flatMap { [$0] + all($0) } }
    private var words: UIView? { all().first { $0.accessibilityIdentifier == "_UITextSelectionRangeAdjustmentContainerView" } }
    private func copied() -> String { UIPasteboard.general.string = ""; words?.copy(nil); return UIPasteboard.general.string ?? "" }

    func testAFingerThatStaysChoosesTheWordUnderIt() {
        show(Text("Words to choose").textSelection(.enabled))
        tap(201, 451)
        XCTAssertNil(words)
        press(201, 451)
        XCTAssertEqual(words.map { $0.convert($0.bounds, to: nil) }?.integral, CGRect(x: 136, y: 441, width: 130, height: 21))
        XCTAssertEqual(copied(), "to")
    }
    func testAFingerThatGoesOnTakesMoreWords() {
        show(Text("Words to choose").textSelection(.enabled))
        press(201, 451, to: CGPoint(x: 240, y: 451))
        XCTAssertEqual(copied(), "to choose")
        // Copying leaves them chosen, from the menu too, and so does a tap far off. One beside them on the text doesn't.
        UIPasteboard.general.string = ""
        let item = all().first { String(describing: type(of: $0)) == "MenuCell" && !$0.isHidden }.map { $0.convert($0.bounds, to: nil) } ?? .zero
        tap(item.midX, item.midY)
        XCTAssertEqual(UIPasteboard.general.string, "to choose")
        XCTAssertNotNil(words)
        tap(201, 700)
        XCTAssertEqual(copied(), "to choose")
        tap(140, 451)
        wait(0.4)
        XCTAssertNil(words)
    }
    func testWhatIsSaidOfAStackIsSaidOfItsTexts() {
        var taps = 0
        show(VStack(spacing: 30) { Text("Words to choose"); Text("Under it"); Text("Not these").textSelection(.disabled); Button("A button") { taps += 1 } }.textSelection(.enabled))
        // Four lines of 61/3 points and three times 30 between them
        let top: CGFloat = 451 - (4 * 61 / 3 + 90) / 2, step: CGFloat = 61 / 3 + 30
        press(201, top + 10)
        XCTAssertEqual(copied(), "to")
        // The menu lies over the next one.
        tap(201, 750)
        press(190, top + step + 10)
        XCTAssertEqual(copied(), "Under")
        XCTAssertEqual(all().filter { $0.accessibilityIdentifier == words?.accessibilityIdentifier }.count, 1)
        tap(201, 750)
        press(201, top + 2 * step + 10)
        XCTAssertEqual(copied(), "Under")
        press(190, top + step + 10)
        // A button is pressed, and the words stay as they are.
        press(201, top + 3 * step + 10)
        XCTAssertEqual(taps, 1)
        XCTAssertEqual(copied(), "Under")
    }
    func testWordsOfLinksAndRowsAreChosenToo() {
        var opened: [String] = []
        show(Text("Words to choose and a [link](https://example.com/a)").textSelection(.enabled).environment(\.openURL, OpenURLAction { opened.append($0.absoluteString); return .handled }))
        press(290, 451)
        XCTAssertEqual(copied(), "link")
        XCTAssertEqual(opened, [])
        show(List { Text("Words to choose").textSelection(.enabled); Label("Words with a star", systemImage: "star").textSelection(.enabled) })
        func place(_ s: String) -> CGRect { all().flatMap { $0.accessibilityElements ?? [] }.compactMap { $0 as? NSObject }.first { $0.accessibilityLabel == s }?.accessibilityFrame ?? .zero }
        let one = place("Words to choose"), other = place("Words with a star")
        press(one.maxX + 40, one.midY)
        XCTAssertNil(words)
        press(one.minX + 30, one.midY)
        XCTAssertEqual(copied(), "Words")
        tap(201, 800)
        press(other.minX + 115, other.midY)
        XCTAssertEqual(copied(), "star", "\(one) \(other)")
    }
    /// The app's own menu comes for a finger that stays, and not the words.
    func testAMenuOfTheAppGoesFirst() {
        show(Text("Words to choose").textSelection(.enabled).contextMenu { Button("Of the app") {} })
        press(201, 451)
        XCTAssertNil(words)
    }
    /// Another text has the letters chosen that are at the same places.
    func testTwoTapsChooseAWordAndOtherWordsKeepThePlaces() {
        struct Page: View {
            @State private var said = "Words to choose"
            var body: some View { VStack(spacing: 30) { Button("Other") { said = "Others to choose" }; Text(said).textSelection(.enabled) } }
        }
        show(Page())
        let top: CGFloat = 451 - (2 * 61 / 3 + 30) / 2, low = top + 61 / 3 + 40
        tap(201, low, times: 2)
        XCTAssertEqual(copied(), "to")
        // One more on the same word, and two on another
        tap(201, low)
        XCTAssertEqual(copied(), "to")
        tap(150, low, times: 2)
        XCTAssertEqual(copied(), "Words")
        press(230, low)
        tap(201, 800)
        tap(201, top + 10)
        window.layoutIfNeeded()
        wait(0.1)
        XCTAssertEqual(copied(), " choos")
    }
    /// The handles go with the words, also when those are in something that scrolls.
    func testHandlesGoWithWordsThatScroll() {
        show(ScrollView { Text("Words to choose").textSelection(.enabled).padding(.top, 300); Color.clear.frame(height: 2000) })
        let scroll = all().first { $0 is UIScrollView } as! UIScrollView
        press(201, 62 + 310)
        XCTAssertEqual(copied(), "to")
        func blue() -> CGRect {
            let p = Pixels(UIGraphicsImageRenderer(bounds: window.bounds).image { _ in window.drawHierarchy(in: window.bounds, afterScreenUpdates: true) })
            var r = CGRect.null
            for y in 0..<p.height { for x in 0..<p.width { let i = (y * p.width + x) * 4; if p.bytes[i] < 60, p.bytes[i + 2] > 200 { r = r.union(CGRect(x: x, y: y, width: 1, height: 1)) } } }
            return CGRect(x: r.minX / p.scale, y: r.minY / p.scale, width: r.width / p.scale, height: r.height / p.scale)
        }
        let was = blue()
        XCTAssertEqual(was.height, 49, accuracy: 1)
        scroll.contentOffset.y += 100
        XCTAssertEqual(blue().minY, was.minY - 100, accuracy: 0.5)
    }
}
