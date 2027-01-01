import UIKit
import UserNotifications
import XCTest

// Small things that apps use, each of them alone.
@MainActor final class OddTests: XCTestCase {
    func testASpinnersOldStyles() {
        let sizes = [UIActivityIndicatorView.Style.medium, .large].map { UIActivityIndicatorView(style: $0).intrinsicContentSize.width }
        XCTAssertEqual(sizes, [20, 37])
        let v = UIActivityIndicatorView(frame: CGRect(x: 0, y: 0, width: 80, height: 60))
        XCTAssertEqual(v.style, .medium)
        XCTAssertEqual(v.frame.width, 80)
        XCTAssertFalse(v.isAnimating)
    }

    func testAnItemSaysHowItsBarLooks() {
        let item = UINavigationItem(title: "x")
        XCTAssertNil(item.standardAppearance)
        XCTAssertNil(item.scrollEdgeAppearance)
        item.setHidesBackButton(true, animated: false)
        XCTAssertTrue(item.hidesBackButton)
        let c = UIViewController(), n = UINavigationController(rootViewController: c)
        n.view.frame = CGRect(x: 0, y: 0, width: 300, height: 600)
        XCTAssertFalse(n.hidesBarsOnTap)
        n.hidesBarsOnTap = true
        XCTAssertTrue(n.barHideOnTapGestureRecognizer.isEnabled)
        XCTAssertTrue(n.barHideOnTapGestureRecognizer.view === n.view)
    }

    func testATextIsDrawnWithOptions() {
        let p = NSMutableParagraphStyle()
        p.alignment = .center
        let words = "one two three four", font = UIFont.systemFont(ofSize: 20)
        func ink(_ options: NSStringDrawingOptions) -> [Bool] {
            let f = UIGraphicsImageRendererFormat()
            f.scale = 1
            let image = UIGraphicsImageRenderer(size: CGSize(width: 100, height: 60), format: f).image { _ in
                words.draw(with: CGRect(x: 0, y: 0, width: 100, height: 60), options: options, attributes: [.font: font, .paragraphStyle: p], context: nil)
            }.cgImage!
            let c = CGContext(data: nil, width: 100, height: 60, bitsPerComponent: 8, bytesPerRow: 400, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
            c.draw(image, in: CGRect(x: 0, y: 0, width: 100, height: 60))
            let all = UnsafeBufferPointer(start: c.data!.assumingMemoryBound(to: UInt8.self), count: 24000)
            // The first line's place, and the second's
            return [0 ..< 24, 24 ..< 48].map { rows in rows.contains { y in (0 ..< 100).contains { all[y * 400 + $0 * 4 + 3] > 100 } } }
        }
        XCTAssertEqual(ink(.usesLineFragmentOrigin), [true, true])
        XCTAssertEqual(ink([])[1], false)
    }

    func testWhenATriggerComes() throws {
        var d = DateComponents()
        d.hour = 9
        d.minute = 30
        let next = try XCTUnwrap(UNCalendarNotificationTrigger(dateMatching: d, repeats: true).nextTriggerDate())
        XCTAssertGreaterThan(next, Date())
        XCTAssertLessThan(next.timeIntervalSinceNow, 90_001)
        XCTAssertEqual(Calendar.current.component(.minute, from: next), 30)
        d.year = 2001
        XCTAssertNil(UNCalendarNotificationTrigger(dateMatching: d, repeats: false).nextTriggerDate())
        let soon = try XCTUnwrap(UNTimeIntervalNotificationTrigger(timeInterval: 60, repeats: false).nextTriggerDate())
        XCTAssertEqual(soon.timeIntervalSinceNow, 60, accuracy: 2)
    }

    func testATimerOfNothing() { XCTAssertFalse(Timer().isValid) }

    func testASelectorElsewhere() async {
        final class Doer: NSObject, @unchecked Sendable {
            let done = XCTestExpectation(description: "done")
            @objc func work(_ x: NSNumber) { if !Thread.isMainThread, x == 3 { done.fulfill() } }
        }
        let doer = Doer()
        doer.performSelector(inBackground: #selector(Doer.work(_:)), with: 3)
        await fulfillment(of: [doer.done], timeout: 5)
    }
}
