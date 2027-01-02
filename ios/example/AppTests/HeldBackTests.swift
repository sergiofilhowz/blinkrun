import SwiftUI
@_spi(Fingers) import UIKit
import XCTest

/// What scrolls keeps a finger to itself for a moment, as it may be one that scrolls.
@MainActor final class HeldBackTests: XCTestCase {
    private static var said: [String] = []
    private func said() -> [String] { defer { Self.said = [] }; return Self.said }
    private final class Box: UIView {
        override func touchesBegan(_ t: Set<UITouch>, with e: UIEvent?) { HeldBackTests.said.append("began \(t.first!.tapCount)") }
        override func touchesEnded(_ t: Set<UITouch>, with e: UIEvent?) { HeldBackTests.said.append("ended \(t.first!.tapCount)") }
        override func touchesCancelled(_ t: Set<UITouch>, with e: UIEvent?) { HeldBackTests.said.append("cancelled") }
    }
    private final class Scrolls: UIScrollView {
        override func touchesShouldBegin(_ t: Set<UITouch>, with e: UIEvent?, in v: UIView) -> Bool { HeldBackTests.said.append("\(tag) asks"); return super.touchesShouldBegin(t, with: e, in: v) }
        override func touchesShouldCancel(in v: UIView) -> Bool { HeldBackTests.said.append("\(tag) wants"); return super.touchesShouldCancel(in: v) }
    }
    private func window() -> UIWindow { let w = UIWindow.ofThePhone(); w.rootViewController = UIViewController(); w.isHidden = false; w.layoutIfNeeded(); return w }
    private func boxed(_ s: [Scrolls], _ w: UIWindow) -> Box {
        let b = Box(frame: CGRect(x: 0, y: 0, width: 300, height: 200)); var inner: UIView = b
        for (i, one) in s.enumerated().reversed() { one.tag = i + 1; one.frame = CGRect(x: i == 0 ? 50 : 0, y: i == 0 ? 100 : 0, width: 300, height: 300); one.addSubview(inner); inner = one }
        w.rootViewController!.view.addSubview(inner); w.layoutIfNeeded()
        return b
    }
    func testAFingerIsKeptForAMoment() async {
        let w = window(), one = Scrolls(), b = boxed([one], w), at = CGPoint(x: 200, y: 200)
        defer { w.isHidden = true }
        // Also where nothing can scroll
        let f = Finger(at, in: w); f.down(); await wait(0.05)
        XCTAssertEqual(said(), []); await wait(0.2)
        XCTAssertEqual(said(), ["1 asks", "began 1"]); f.up(); XCTAssertEqual(said(), ["ended 1"])
        // One that is gone before that
        let g = Finger(at, in: w); g.down(); g.up(); XCTAssertEqual(said(), ["1 asks", "began 1", "ended 1"])
        // A recognizer has it then, and who scrolls is asked all the same.
        b.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(tap)))
        let h = Finger(at, in: w); h.down(); h.up(); XCTAssertEqual(said(), ["1 asks", "tap"])
        // The second of two taps waits for nobody.
        let k = Finger(at, in: w, taps: 2); k.down(); XCTAssertEqual(said(), ["began 2"]); k.up(); XCTAssertEqual(said(), ["tap", "cancelled"])
        b.gestureRecognizers = []
        // One that went away is no tap any more.
        one.isScrollEnabled = false
        let m = Finger(at, in: w); m.down(); XCTAssertEqual(said(), ["began 1"], "it asks nothing, and keeps nothing"); m.move(to: CGPoint(x: 200, y: 280)); m.up(); XCTAssertEqual(said(), ["ended 0"])
    }
    @objc private func tap() { Self.said.append("tap") }
    func testAllAroundItAreAsked() async {
        let w = window(), b = [Scrolls(), Scrolls()], box = boxed(b, w); _ = box
        defer { w.isHidden = true }
        b[1].contentSize = CGSize(width: 300, height: 900)
        let f = Finger(CGPoint(x: 200, y: 250), in: w); f.down(); await wait(0.2)
        XCTAssertEqual(said(), ["1 asks", "2 asks", "began 1"])
        for y in stride(from: 245.0, through: 200, by: -5) { f.move(to: CGPoint(x: 200, y: y)); await wait(0.01) }
        XCTAssertEqual(said(), ["1 wants", "2 wants", "cancelled"]); f.up()
    }
    private final class Rows: NSObject, UITableViewDataSource, UITableViewDelegate {
        func tableView(_ t: UITableView, numberOfRowsInSection s: Int) -> Int { 3 }
        func tableView(_ t: UITableView, cellForRowAt i: IndexPath) -> UITableViewCell { let c = UITableViewCell(); c.textLabel?.text = "Row"; return c }
        func tableView(_ t: UITableView, didHighlightRowAt i: IndexPath) { HeldBackTests.said.append("lit") }
        func tableView(_ t: UITableView, didUnhighlightRowAt i: IndexPath) { HeldBackTests.said.append("dark") }
        func tableView(_ t: UITableView, didSelectRowAt i: IndexPath) { HeldBackTests.said.append("chosen") }
    }
    func testARowIsLitAsSoonAsItHasTheFinger() async {
        let w = window(), t = UITableView(frame: CGRect(x: 0, y: 100, width: 402, height: 400)), r = Rows(); (t.dataSource, t.delegate) = (r, r)
        w.rootViewController!.view.addSubview(t); w.layoutIfNeeded()
        defer { w.isHidden = true }
        let at = CGPoint(x: 40, y: 120)
        XCTAssertEqual(w.hitTest(at, with: nil).map { "\(type(of: $0))" }, "UITableViewCellContentView", "words let it through")
        let f = Finger(at, in: w); f.down(); await wait(0.1); XCTAssertEqual(said(), []); await wait(0.1); XCTAssertEqual(said(), ["lit"])
        f.up(); XCTAssertEqual(said(), ["dark", "chosen"])
    }
    func testALabelHearsNothingUntilItMay() {
        let w = window(), l = UILabel(frame: CGRect(x: 50, y: 100, width: 200, height: 50)); w.rootViewController!.view.addSubview(l)
        defer { w.isHidden = true }
        l.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(tap)))
        func taps() { let f = Finger(CGPoint(x: 100, y: 120), in: w); f.down(); f.up() }
        taps(); XCTAssertEqual(said(), []); l.isUserInteractionEnabled = true; taps(); XCTAssertEqual(said(), ["tap"])
    }
    private struct Told: ButtonStyle { func makeBody(configuration c: Configuration) -> some View { c.label.frame(width: 300, height: 100).background(c.isPressed ? Color.red : .teal).onChange(of: c.isPressed) { _, on in HeldBackTests.said.append("pressed \(on)") } } }
    func testAButtonInWhatScrollsIsPressedLate() async {
        let w = UIWindow.ofThePhone(); defer { w.isHidden = true }
        w.rootViewController = UIHostingController(rootView: ScrollView { VStack(spacing: 0) {
            Button("Press") { HeldBackTests.said.append("does") }.buttonStyle(Told())
            Color.teal.frame(width: 300, height: 100).onLongPressGesture(minimumDuration: 0.4) { HeldBackTests.said.append("long") } onPressingChanged: { HeldBackTests.said.append("pressing \($0)") }
            Color.gray.frame(height: 1200)
        } })
        w.isHidden = false; w.layoutIfNeeded(); await wait(0.1); _ = said()
        let at = CGPoint(x: 200, y: 110), low = CGPoint(x: 200, y: 210)
        let f = Finger(at, in: w); f.down(); f.up(); await wait(0.1); XCTAssertEqual(said(), ["does", "pressed true", "pressed false"])
        let g = Finger(at, in: w); g.down(); await wait(0.08); XCTAssertEqual(said(), []); await wait(0.15); XCTAssertEqual(said(), ["pressed true"]); g.up(); await wait(0.1); XCTAssertEqual(said(), ["does", "pressed false"])
        let h = Finger(low, in: w); h.down(); h.up(); XCTAssertEqual(said(), ["pressing true", "pressing false"])
        let k = Finger(low, in: w); k.down(); await wait(0.2); XCTAssertEqual(said(), ["pressing true"]); await wait(0.3); XCTAssertEqual(said(), ["long"], "counted from when it landed"); k.up(); XCTAssertEqual(said(), ["pressing false"])
    }
    private func wait(_ s: Double) async { try? await Task.sleep(for: .seconds(s)) }
}
