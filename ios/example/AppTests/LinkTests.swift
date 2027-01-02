@_spi(Fingers) @_spi(Modules) import UIKit
import XCTest
@testable import App

/// Links, pictures and marked words in a text that is only read.
@MainActor final class LinkTests: XCTestCase {
    private class Hears: NSObject, UITextViewDelegate {
        var heard: [String] = []
        func told(_ i: UITextItem) -> String { switch i.content { case .link(let u): "\(u)"; case .tag(let t): t; case .textAttachment: "picture"; @unknown default: "?" } }
    }
    private final class Newer: Hears {
        var gives: ((UIAction) -> UIAction?) = { $0 }
        func textView(_ t: UITextView, primaryActionFor i: UITextItem, defaultAction a: UIAction) -> UIAction? { heard.append("\(told(i)) \(i.range)"); return gives(a) }
        func textView(_ t: UITextView, menuConfigurationFor i: UITextItem, defaultMenu m: UIMenu) -> UITextItem.MenuConfiguration? { heard.append("menu \(told(i))"); return nil }
    }
    private final class Older: Hears {
        func textView(_ t: UITextView, shouldInteractWith u: URL, in r: NSRange, interaction: UITextItemInteraction) -> Bool { heard.append("\(u) \(r) \(interaction.rawValue)"); return false }
    }
    private func text(_ d: Hears) -> (UITextView, UIWindow) {
        let t = UITextView(frame: CGRect(x: 0, y: 100, width: 402, height: 100)), c = UIViewController(), w = UIWindow(frame: UIScreen.main.bounds)
        let s = NSMutableAttributedString(string: "Read the terms of use, and marked words.", attributes: [.font: UIFont.systemFont(ofSize: 17), .foregroundColor: UIColor.black])
        s.addAttribute(.link, value: URL(string: "https://terms.example/a")!, range: NSRange(location: 9, length: 12))
        s.addAttribute(.textItemTag, value: "mark", range: NSRange(location: 27, length: 12))
        (t.attributedText, t.isEditable, t.delegate) = (s, false, d)
        c.view.addSubview(t)
        (w.rootViewController, t.backgroundColor) = (c, .white)
        w.makeKeyAndVisible()
        w.layoutIfNeeded()
        return (t, w)
    }
    /// The middle of some of its words on the screen
    private func middle(_ t: UITextView, _ r: NSRange) throws -> CGPoint {
        let from = try XCTUnwrap(t.position(from: t.beginningOfDocument, offset: r.location)), to = try XCTUnwrap(t.position(from: from, offset: r.length)), b = t.firstRect(for: try XCTUnwrap(t.textRange(from: from, to: to)))
        return t.convert(CGPoint(x: b.midX, y: b.midY), to: nil)
    }
    private func wait(_ t: TimeInterval) { RunLoop.main.run(until: Date(timeIntervalSinceNow: t)) }
    private func tap(_ p: CGPoint, _ w: UIWindow, holds: TimeInterval = 0) { let f = Finger(p, in: w); f.down(); wait(holds); f.up(); wait(0.05) }
    private let terms = NSRange(location: 9, length: 12), mark = NSRange(location: 27, length: 12)

    func testATapAsksTheAppAndElseOpensTheLink() throws {
        let d = Newer(), (t, w) = text(d), before = UIApplication.shared.opened.count
        tap(try middle(t, terms), w)
        XCTAssertEqual(d.heard, ["https://terms.example/a {9, 12}"])
        XCTAssertEqual(UIApplication.shared.opened.dropFirst(before).map(\.absoluteString), ["https://terms.example/a"])
        d.gives = { _ in nil }
        tap(try middle(t, terms), w)
        XCTAssertEqual(UIApplication.shared.opened.count, before + 1)
        var own = 0
        d.gives = { _ in UIAction { _ in own += 1 } }
        tap(try middle(t, mark), w)
        XCTAssertEqual(d.heard.last, "mark {27, 12}")
        XCTAssertEqual(own, 1)
        // Beside them there is nothing to tap, and nowhere in a text that is written in.
        tap(try middle(t, NSRange(location: 0, length: 4)), w)
        t.isEditable = true
        tap(try middle(t, terms), w)
        XCTAssertEqual(d.heard.count, 3)
        w.isHidden = true
    }
    /// What a text view finds by itself is no part of its text.
    func testAViewFindsLinksAndNumbers() throws {
        let d = Newer(), (t, w) = text(d), before = UIApplication.shared.opened.count, s = "See www.example.org/a or call 408-555-0123."
        t.text = s
        t.dataDetectorTypes = [.link, .phoneNumber]
        w.layoutIfNeeded()
        let link = (s as NSString).range(of: "www.example.org/a"), number = (s as NSString).range(of: "408-555-0123")
        d.gives = { _ in nil }
        tap(try middle(t, link), w)
        tap(try middle(t, number), w)
        XCTAssertEqual(d.heard, ["https://www.example.org/a {4, 17}", "tel:4085550123 {30, 12}"])
        t.textStorage.enumerateAttribute(.link, in: NSRange(location: 0, length: t.textStorage.length)) { v, _, _ in XCTAssertNil(v) }
        // Only what was asked for, and nothing where one writes.
        t.dataDetectorTypes = .phoneNumber
        tap(try middle(t, link), w)
        t.isEditable = true
        tap(try middle(t, number), w)
        XCTAssertEqual(d.heard.count, 2)
        XCTAssertEqual(UIApplication.shared.opened.count, before)
        w.isHidden = true
    }
    func testOlderAppsAreAskedWhetherToOpenIt() throws {
        let d = Older(), (t, w) = text(d), before = UIApplication.shared.opened.count
        tap(try middle(t, terms), w)
        XCTAssertEqual(d.heard, ["https://terms.example/a {9, 12} 0"])
        XCTAssertEqual(UIApplication.shared.opened.count, before)
        w.isHidden = true
    }
    func testAFingerThatStaysAsksForAMenu() throws {
        let d = Newer(), (t, w) = text(d)
        tap(try middle(t, terms), w, holds: 0.7)
        XCTAssertEqual(d.heard, ["menu https://terms.example/a"])
        XCTAssertEqual(t.selectedRange.length, 0)
        w.isHidden = true
    }
    /// A link has the colour of what can be tapped, whatever its words are said to have, until the app says how links look.
    func testHowLinksLook() throws {
        let (t, w) = text(Hears())
        func ink(_ r: NSRange) throws -> [Int] {
            let p = Pixels(UIGraphicsImageRenderer(size: w.bounds.size, format: .init(for: UITraitCollection(displayScale: 2))).image { _ in w.drawHierarchy(in: w.bounds, afterScreenUpdates: true) }), m = try middle(t, r)
            var most = [255, 255, 255]
            for x in stride(from: m.x - 20, to: m.x + 20, by: 0.5) { let c = p.at(x, m.y + 1).prefix(3).map(Int.init); if c.reduce(0, +) < most.reduce(0, +) { most = c } }
            return most
        }
        XCTAssertLessThan(try ink(mark).reduce(0, +), 90)
        t.tintColor = UIColor(red: 1, green: 0, blue: 0, alpha: 1)
        let red = try ink(terms)
        XCTAssertGreaterThan(red[0], 200, "\(red)")
        XCTAssertLessThan(red[1] + red[2], 150)
        t.linkTextAttributes = [.foregroundColor: UIColor(red: 0, green: 0, blue: 1, alpha: 1)]
        let blue = try ink(terms)
        XCTAssertGreaterThan(blue[2], 200, "\(blue)")
        XCTAssertLessThan(blue[0] + blue[1], 150)
        t.linkTextAttributes = [:]
        XCTAssertLessThan(try ink(terms).reduce(0, +), 90)
        t.linkTextAttributes = [.foregroundColor: UIColor(red: 0, green: 0, blue: 1, alpha: 1)]
        t.attributedText = NSAttributedString(string: "Call me: 408-555-0123", attributes: [.font: UIFont.systemFont(ofSize: 17), .foregroundColor: UIColor.black])
        XCTAssertLessThan(try ink(terms).reduce(0, +), 90)
        t.dataDetectorTypes = .phoneNumber
        XCTAssertGreaterThan(try ink(terms)[2], 200)
        w.isHidden = true
    }
}
