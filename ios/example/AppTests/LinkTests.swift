@_spi(Fingers) @_spi(Modules) import UIKit
import XCTest
@testable import App

/// Links, pictures and marked words in a text, as an iPhone has them.
@MainActor final class LinkTests: XCTestCase {
    private class Hears: NSObject, UITextViewDelegate {
        var heard: [String] = []
        func told(_ i: UITextItem) -> String { switch i.content { case .link(let u): "\(u)"; case .tag(let t): t; case .textAttachment: "picture"; @unknown default: "?" } }
    }
    private final class Newer: Hears {
        var gives: ((UIAction) -> UIAction?) = { $0 }
        func textView(_ t: UITextView, primaryActionFor i: UITextItem, defaultAction a: UIAction) -> UIAction? { heard.append("\(told(i)) \(i.range)"); return gives(a) }
        func textView(_ t: UITextView, menuConfigurationFor i: UITextItem, defaultMenu m: UIMenu) -> UITextItem.MenuConfiguration? { heard.append("menu \(told(i)) \"\(m.title)\" \(m.identifier.rawValue) \(m.children.map(\.title))"); return shows ? .init(menu: m) : nil }
        func textView(_ t: UITextView, textItemMenuWillDisplayFor i: UITextItem, animator: any UIContextMenuInteractionAnimating) { heard.append("comes \(t.selectedRange) \(t.isFirstResponder)") }
        func textView(_ t: UITextView, textItemMenuWillEndFor i: UITextItem, animator: any UIContextMenuInteractionAnimating) { heard.append("goes \(t.selectedRange)") }
        var shows = true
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
        // An app that has nothing for it gets its menu instead, next to the words.
        d.gives = { _ in nil }
        d.heard = []
        tap(try middle(t, terms), w)
        XCTAssertEqual(UIApplication.shared.opened.count, before + 1)
        XCTAssertEqual(d.heard, ["https://terms.example/a {9, 12}", #"menu https://terms.example/a "https://terms.example/a" UITextItemDefaultMenuIdentifier ["Open", "Add to Reading List", "Copy", "Share…"]"#, "comes {9, 12} false"])
        Menus.close()
        XCTAssertEqual(d.heard.last, "goes {9, 12}")
        // Marked words have none.
        d.heard = []
        tap(try middle(t, mark), w)
        XCTAssertEqual(d.heard, ["mark {27, 12}"])
        d.heard = []
        var own = 0
        d.gives = { _ in UIAction { _ in own += 1 } }
        tap(try middle(t, mark), w)
        XCTAssertEqual(d.heard.last, "mark {27, 12}")
        XCTAssertEqual(own, 1)
        // Beside them there is nothing to tap. In a text that is written in they are tapped too, and the keys don't come for that.
        tap(try middle(t, NSRange(location: 0, length: 4)), w)
        XCTAssertEqual(d.heard.count, 1)
        t.resignFirstResponder()
        t.isEditable = true
        tap(try middle(t, terms), w)
        XCTAssertEqual(d.heard.count, 2)
        XCTAssertFalse(t.isFirstResponder)
        w.isHidden = true
    }
    private func finds(_ t: UITextView) -> [String] {
        var all: [String] = []
        t.textStorage.enumerateAttribute(.link, in: NSRange(location: 0, length: t.textStorage.length)) { v, r, _ in if let v { all.append("\((t.text as NSString).substring(with: r)) \(v)") } }
        return all
    }
    private func turn() { RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.06)) }
    /// What a text view finds by itself gets into its text as links, a moment after that is there, and goes again where one may write.
    func testAViewFindsLinksAndNumbers() throws {
        let d = Newer(), (t, w) = text(d), before = UIApplication.shared.opened.count, s = "See www.example.org/a or call 408-555-0123."
        t.text = s
        t.dataDetectorTypes = [.link, .phoneNumber]
        XCTAssertEqual(finds(t), [])
        turn()
        w.layoutIfNeeded()
        let link = (s as NSString).range(of: "www.example.org/a"), number = (s as NSString).range(of: "408-555-0123")
        d.gives = { _ in UIAction { _ in } }
        tap(try middle(t, link), w)
        tap(try middle(t, number), w)
        XCTAssertEqual(d.heard, ["https://www.example.org/a {4, 17}", "tel:408-555-0123 {30, 12}"])
        XCTAssertEqual(finds(t), ["www.example.org/a https://www.example.org/a", "408-555-0123 tel:408-555-0123"])
        // Only what was asked for, and nothing where one writes.
        t.dataDetectorTypes = .phoneNumber
        turn()
        tap(try middle(t, link), w)
        t.isEditable = true
        turn()
        XCTAssertEqual(finds(t), [])
        tap(try middle(t, number), w)
        XCTAssertEqual(d.heard.count, 2)
        XCTAssertEqual(UIApplication.shared.opened.count, before)
        w.isHidden = true
    }
    /// Days, places, flights, parcels, sums and measures are found too, and what the app has marked itself stays as it is.
    func testAViewFindsOtherThings() {
        let t = UITextView()
        t.isEditable = false
        t.dataDetectorTypes = .all
        func all(_ s: String) -> [String] { t.text = s; turn(); return finds(t).map { $0.replacingOccurrences(of: "x-apple-data-detectors://embedded-result/", with: "@") } }
        XCTAssertEqual(all("Come on June 3, 2030 at 5 pm."), ["June 3, 2030 at 5 pm @8"])
        XCTAssertEqual(all("I am on flight UA 101 to Newark."), ["UA 101 @15"])
        XCTAssertEqual(all("It is on its way as 1Z999AA10123456784 by UPS."), ["1Z999AA10123456784 @20"])
        XCTAssertEqual(all("It costs 30 euros and is 12 km away."), ["30 euros @9", "12 km @25"])
        let own = NSMutableAttributedString(string: "Own www.example.org or 408-555-0123")
        own.addAttribute(.link, value: URL(string: "own://a")!, range: NSRange(location: 0, length: 7))
        t.attributedText = own
        turn()
        XCTAssertEqual(finds(t), ["Own www own://a", "408-555-0123 tel:408-555-0123"])
        t.isSelectable = false
        turn()
        XCTAssertEqual(finds(t), ["Own www own://a"])
    }
    func testOlderAppsAreAskedWhetherToOpenIt() throws {
        let d = Older(), (t, w) = text(d), before = UIApplication.shared.opened.count
        tap(try middle(t, terms), w)
        XCTAssertEqual(d.heard, ["https://terms.example/a {9, 12} 0"])
        XCTAssertEqual(UIApplication.shared.opened.count, before)
        w.isHidden = true
    }
    /// A finger that stays lifts the words with a menu under them. They are chosen for that long, and then what was chosen before is again.
    func testAFingerThatStaysAsksForAMenu() throws {
        let d = Newer(), (t, w) = text(d), all = NSRange(location: t.textStorage.length, length: 0)
        tap(try middle(t, terms), w, holds: 0.7)
        XCTAssertEqual(d.heard.first, "https://terms.example/a {9, 12}")
        XCTAssertTrue(d.heard[1].hasPrefix(#"menu https://terms.example/a "" com.apple.menu.dynamic."#))
        XCTAssertTrue(d.heard[1].hasSuffix(#" ["Open Link", "Add to Reading List", "Copy Link", "Share…"]"#))
        XCTAssertEqual(d.heard.last, "comes {9, 12} false")
        Menus.close()
        // What was chosen is so again only where one writes or has chosen something.
        XCTAssertEqual(d.heard.last, "goes {9, 12}")
        t.becomeFirstResponder()
        t.selectedRange = all
        t.textStorage.addAttribute(.link, value: URL(string: "mailto:a@b.example")!, range: NSRange(location: 9, length: 12))
        d.heard = []
        tap(try middle(t, terms), w, holds: 0.7)
        XCTAssertEqual(d.heard, ["mailto:a@b.example {9, 12}", #"menu mailto:a@b.example "mailto:a@b.example" UITextItemDefaultMenuIdentifier ["Open", "Copy", "Share…"]"#, "comes {9, 12} true"])
        Menus.close()
        XCTAssertEqual(d.heard.last, "goes \(all)")
        XCTAssertEqual(t.selectedRange, all)
        d.heard = []
        d.shows = false
        tap(try middle(t, terms), w, holds: 0.7)
        XCTAssertEqual(d.heard.count, 2)
        XCTAssertEqual(t.selectedRange, all)
        w.isHidden = true
    }
    /// The keys go under the screen while something is lifted, and the text keeps its caret. A finger next to a menu types nothing.
    func testTheKeysMakeRoomForAMenu() throws {
        let d = Newer(), w = UIWindow.ofThePhone(), (t, old) = text(d)
        old.isHidden = true
        w.rootViewController = old.rootViewController
        w.makeKeyAndVisible()
        w.layoutIfNeeded()
        t.textStorage.addAttribute(.link, value: URL(string: "terms://a")!, range: NSRange(location: 9, length: 12))
        t.isEditable = true
        t.becomeFirstResponder()
        t.selectedRange = NSRange(location: 4, length: 0)
        wait(0.5)
        let keys = try XCTUnwrap(Keyboard.window), stand = try XCTUnwrap(keys.subviews.first), g = CGPoint(x: 200, y: 700)
        XCTAssertEqual(stand.frame.minY, 0)
        XCTAssertNotNil(keys.hitTest(g, with: nil))
        tap(try middle(t, terms), w, holds: 0.7)
        XCTAssertEqual(stand.frame.minY, 328, accuracy: 1)
        XCTAssertNil(keys.hitTest(g, with: nil))
        XCTAssertTrue(t.isFirstResponder)
        Menus.close()
        XCTAssertEqual(stand.frame.minY, 0)
        XCTAssertEqual(t.selectedRange, NSRange(location: 4, length: 0))
        t.resignFirstResponder()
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
        turn()
        XCTAssertGreaterThan(try ink(terms)[2], 200)
        w.isHidden = true
    }
}
