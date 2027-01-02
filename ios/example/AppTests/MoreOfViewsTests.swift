import UIKit
import XCTest

/// Small things that views and screens are asked for.
@MainActor final class MoreOfViewsTests: XCTestCase {
    private final class Says: UIView {
        @Invalidating(.layout) var inset: CGFloat = 1
        @Invalidating(.properties, .intrinsicContentSize, .layout) var words = ""
        var laid = 0, brought = 0
        override var intrinsicContentSize: CGSize { CGSize(width: words.count * 10, height: 20) }
        override func layoutSubviews() { super.layoutSubviews(); laid += 1 }
        override func updateProperties() { super.updateProperties(); brought += 1 }
    }
    /// A property says itself what has to be done again, and only when it is another.
    func testPropertiesThatSayWhatTheyChange() {
        let w = UIWindow.ofThePhone(), v = Says(frame: CGRect(x: 0, y: 0, width: 50, height: 50))
        w.addSubview(v)
        w.isHidden = false
        defer { w.isHidden = true }
        w.layoutIfNeeded()
        let (laid, brought) = (v.laid, v.brought)
        v.inset = 1
        w.layoutIfNeeded()
        XCTAssertEqual(v.laid, laid)
        v.inset = 2
        w.layoutIfNeeded()
        XCTAssertEqual(v.laid, laid + 1)
        XCTAssertEqual(v.brought, brought)
        v.words = "four"
        w.layoutIfNeeded()
        XCTAssertEqual(v.brought, brought + 1)
        XCTAssertEqual(v.words, "four")
    }

    private final class Ears: NSObject, UIPageControlTimerProgressDelegate {
        var asked: [Int] = []
        func pageControlProgress(_ p: UIPageControlProgress, initialProgressForPage i: Int) -> Float { i == 2 ? 0.5 : 0 }
        func pageControlTimerProgress(_ p: UIPageControlTimerProgress, shouldAdvanceToPage i: Int) -> Bool { asked.append(i); return i < 2 }
    }
    /// The clock turns the pages, and stops where the app says no.
    func testAClockTurnsPages() async throws {
        let w = UIWindow.ofThePhone(), c = UIPageControl(frame: CGRect(x: 0, y: 100, width: 300, height: 30)), t = UIPageControlTimerProgress(preferredDuration: 0.1), e = Ears()
        defer { w.isHidden = true }
        c.numberOfPages = 4
        let usual = c.intrinsicContentSize.width
        var turns = 0
        c.addAction(UIAction { _ in turns += 1 }, for: .valueChanged)
        w.addSubview(c)
        w.isHidden = false
        t.delegate = e
        t.setDuration(0.05, forPage: 1)
        XCTAssertEqual([t.duration(forPage: 0), t.duration(forPage: 1)], [0.1, 0.05])
        c.progress = t
        XCTAssertGreaterThan(c.intrinsicContentSize.width, usual)
        XCTAssertFalse(t.isRunning)
        t.resumeTimer()
        for _ in 0..<200 where t.isRunning { try await Task.sleep(for: .milliseconds(10)) }
        XCTAssertEqual(c.currentPage, 1)
        XCTAssertEqual(turns, 1)
        XCTAssertEqual(e.asked, [1, 2])
        XCTAssertEqual(t.currentProgress, 1)
        c.currentPage = 2
        XCTAssertEqual(t.currentProgress, 0.5)
    }

    /// What is said of an edge holds for what goes under the bar there.
    func testWhatIsSaidOfAnEdge() async {
        let s = UIScrollView(), c = UIViewController(), n = UINavigationController(rootViewController: c), w = UIWindow.ofThePhone()
        defer { w.isHidden = true }
        c.title = "Title"
        s.frame = CGRect(x: 0, y: 0, width: 402, height: 874)
        let words = UIView(frame: CGRect(x: 0, y: 0, width: 402, height: 3000))
        words.backgroundColor = .red
        s.addSubview(words)
        s.contentSize = words.frame.size
        c.view.addSubview(s)
        w.rootViewController = n
        w.isHidden = false
        await arrives()
        s.contentOffset.y = 300
        func red(_ x: CGFloat, _ y: CGFloat) -> Bool {
            w.layoutIfNeeded()
            var px = [UInt8](repeating: 0, count: 4)
            let g = CGContext(data: &px, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
            g.translateBy(x: -x, y: y + 1)
            g.scaleBy(x: 1, y: -1)
            w.layer.render(in: g)
            return px[1] < 30
        }
        XCTAssertFalse(s.topEdgeEffect.isHidden)
        XCTAssertTrue(s.topEdgeEffect.style === UIScrollEdgeEffect.Style.automatic)
        XCTAssertTrue(red(30, 400))
        XCTAssertFalse(red(30, 80))
        s.topEdgeEffect.isHidden = true
        XCTAssertTrue(red(30, 80))
    }

    /// Each thing that somebody shares is asked for as the sheet comes.
    func testWhatAScreenHasToShare() async throws {
        let c = UIActivityItemsConfiguration(objects: ["Words" as NSString, NSURL(string: "https://example.com")!])
        c.metadataProvider = { $0 == .title ? "Two things" : nil }
        XCTAssertTrue(c.activityItemsConfigurationSupports(interaction: .share))
        XCTAssertEqual(c.activityItemsConfigurationMetadata(key: .title) as? String, "Two things")
        let v = UIViewController()
        v.activityItemsConfiguration = c
        XCTAssertTrue(v.activityItemsConfiguration === c)
        let s = UIActivityViewController(activityItemsConfiguration: c)
        for _ in 0..<100 where s.activityItems.count < 2 { try await Task.sleep(for: .milliseconds(10)) }
        XCTAssertEqual(s.activityItems.first as? String, "Words")
        XCTAssertEqual(s.activityItems.last as? URL, URL(string: "https://example.com"))
    }

    /// What a scene, or one that presents, says of the traits holds for the screens in it.
    func testTraitsOfAPresentation() async {
        let w = UIWindow.ofThePhone(), c = UIViewController(), up = UIViewController()
        defer { w.isHidden = true }
        w.rootViewController = c
        w.isHidden = false
        up.modalPresentationStyle = .pageSheet
        up.sheetPresentationController?.traitOverrides.preferredContentSizeCategory = .accessibilityLarge
        c.present(up, animated: false)
        await arrives()
        XCTAssertEqual(up.view.traitCollection.preferredContentSizeCategory, .accessibilityLarge)
        XCTAssertNotEqual(c.view.traitCollection.preferredContentSizeCategory, .accessibilityLarge)
    }

    func testAFieldIsPutBackAsItWas() {
        let w = UIWindow.ofThePhone(), a = UITextView(frame: CGRect(x: 0, y: 0, width: 200, height: 100))
        defer { w.isHidden = true }
        w.addSubview(a)
        w.isHidden = false
        a.text = "one two"
        a.selectedRange = NSRange(location: 4, length: 3)
        let was = a.interactionState
        a.selectedRange = NSRange(location: 0, length: 0)
        a.interactionState = was
        XCTAssertEqual(a.selectedRange, NSRange(location: 4, length: 3))
    }
}
