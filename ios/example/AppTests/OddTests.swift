import SwiftUI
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

/// A style that an app writes itself: it has a state and an environment of its own, and what it makes stands where the control was.
@MainActor final class StyleTests: XCTestCase {
    private struct Tick: ToggleStyle { @Environment(\.isEnabled) private var on; func makeBody(configuration c: Configuration) -> some View { Button { c.isOn.toggle() } label: { HStack { c.label; Text(c.isOn ? "yes" : "no"); Text(on ? "may" : "may not"); Text(c.isMixed ? "mixed" : "sure") } } } }
    private struct Around: ToggleStyle { func makeBody(configuration c: Configuration) -> some View { VStack { Text("around"); Toggle(c) } } }
    private struct Bar: ProgressViewStyle { func makeBody(configuration c: Configuration) -> some View { HStack { c.label; c.currentValueLabel; Text(verbatim: c.fractionCompleted.map { "\($0)" } ?? "none") } } }
    private struct Fold: DisclosureGroupStyle { func makeBody(configuration c: Configuration) -> some View { VStack { c.label; Text(c.isExpanded ? "less" : "more"); if c.isExpanded { c.content } } } }
    private struct Pair: LabeledContentStyle { func makeBody(configuration c: Configuration) -> some View { VStack { c.content; c.label } } }
    private struct Day: DatePickerStyle { func makeBody(configuration c: Configuration) -> some View { HStack { c.label; Text(verbatim: "\(c.minimumDate == nil) \(c.displayedComponents == .date)") } } }

    private func words(_ v: some View) -> [String] {
        let w = UIWindow(frame: CGRect(x: 0, y: 0, width: 402, height: 874))
        w.rootViewController = UIHostingController(rootView: v)
        w.isHidden = false
        w.layoutIfNeeded()
        var out: [String] = []
        func look(_ e: Any) {
            guard let e = e as? NSObject else { return }
            if e.isAccessibilityElement, let l = e.accessibilityLabel { out.append(l); return }
            for k in e.accessibilityElements ?? [] { look(k) }
            (e as? UIView)?.subviews.forEach(look)
        }
        look(w)
        return out
    }
    func testASwitch() {
        XCTAssertEqual(words(Toggle("Wifi", isOn: .constant(true)).toggleStyle(Tick())), ["Wifi, yes, may, sure"])
        XCTAssertEqual(words(Toggle("Wifi", isOn: .constant(false)).toggleStyle(Tick()).disabled(true)), ["Wifi, no, may not, sure"])
        // The next one outside draws what it gives on.
        XCTAssertEqual(words(Toggle("Wifi", isOn: .constant(true)).toggleStyle(Around()).toggleStyle(Tick())).joined(separator: ", "), "around, Wifi, yes, may, sure")
        XCTAssertEqual(words(Toggle("All", sources: [Binding.constant(true), .constant(false)], isOn: \.self).toggleStyle(Tick())), ["All, no, may, mixed"])
    }
    func testOthers() {
        XCTAssertEqual(words(ProgressView("Words", value: 30, total: 120).progressViewStyle(Bar())), ["Words", "0.25"])
        XCTAssertEqual(words(ProgressView().progressViewStyle(Bar())), ["none"])
        XCTAssertEqual(words(DisclosureGroup("Group", isExpanded: .constant(true)) { Text("inside") }.disclosureGroupStyle(Fold())), ["Group", "less", "inside"])
        XCTAssertEqual(words(DisclosureGroup("Group") { Text("inside") }.disclosureGroupStyle(Fold())), ["Group", "more"])
        XCTAssertEqual(words(LabeledContent("Name", value: "Ann").labeledContentStyle(Pair())), ["Ann", "Name"])
        XCTAssertEqual(words(DatePicker("Day", selection: .constant(Date()), displayedComponents: .date).datePickerStyle(Day())), ["Day", "true true"])
    }
}
