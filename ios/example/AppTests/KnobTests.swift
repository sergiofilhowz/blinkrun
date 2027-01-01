@_spi(Fingers) @_spi(Modules) import UIKit
@_spi(Modules) import QuartzCore
import XCTest
@testable import App

private func said(_ v: CGFloat) -> String { let r = (v * 1000).rounded() / 1000; return r == r.rounded() ? "\(Int(r))" : "\(Double(r))" }
private func said(_ r: CGRect) -> String { [r.minX, r.minY, r.width, r.height].map { said($0) }.joined(separator: " ") }
private func said(_ s: CGSize) -> String { said(s.width) + " " + said(s.height) }

/// Buttons that are told how to look, and the small things that one turns and types in. The numbers are those of an iPhone 17.
@MainActor final class KnobTests: XCTestCase {
    private var window: UIWindow!, log: [String] = []
    override func setUp() async throws {
        window = UIWindow.ofThePhone()
        window.rootViewController = UIViewController()
        window.makeKeyAndVisible()
        log = []
    }
    override func tearDown() async throws { window.isHidden = true; Frame.stands = nil }
    private func add<V: UIView>(_ v: V, _ r: CGRect) -> V { v.frame = r; window.addSubview(v); window.layoutIfNeeded(); return v }
    private func touch(_ x: CGFloat, _ y: CGFloat) { let f = Finger(CGPoint(x: x, y: y), in: window); f.down(); f.up() }

    // MARK: Buttons
    private func button(_ set: (inout UIButton.Configuration) -> Void, width: CGFloat? = nil) -> UIButton {
        var g = UIButton.Configuration.filled()
        g.title = "Title"
        set(&g)
        let b = UIButton(configuration: g)
        b.frame.size = width.map { CGSize(width: $0, height: b.sizeThatFits(CGSize(width: $0, height: 0)).height) } ?? b.intrinsicContentSize
        window.addSubview(b)
        b.layoutIfNeeded()
        return b
    }
    func testAButtonIsAsLargeAsWhatItSays() {
        XCTAssertEqual(said(button { _ in }.frame.size), "57 34.333")
        XCTAssertEqual(said(button { $0.subtitle = "Under"; $0.buttonSize = .large }.frame.size), "77.333 67")
        XCTAssertEqual(said(button { $0.showsActivityIndicator = true; $0.buttonSize = .mini }.frame.size), "68 28")
        XCTAssertEqual(said(button { $0.indicator = .popup }.frame.size), "73.333 34.333")
        let star = button { $0.image = UIImage(systemName: "star") }
        XCTAssertEqual([star.frame.size, star.titleLabel!.frame.size].map { said($0) }, ["85 34.333", "33 20.333"])
        XCTAssertEqual(star.titleLabel!.frame.minX, 40, accuracy: 0.4)
        let insets = button { $0.contentInsets = NSDirectionalEdgeInsets(top: 1, leading: 2, bottom: 3, trailing: 4) }
        XCTAssertEqual(said(insets.titleLabel!.frame), "2 1 33 20.333")
    }
    func testAPictureStandsOnEachSideOfTheWords() {
        func place(_ e: NSDirectionalRectEdge) -> (CGRect, CGRect) { let b = button({ $0.image = UIImage(systemName: "star"); $0.imagePlacement = e; $0.imagePadding = 4 }); return (b.imageView!.frame, b.titleLabel!.frame) }
        let (lead, top, trail, low) = (place(.leading), place(.top), place(.trailing), place(.bottom))
        XCTAssertLessThanOrEqual(lead.0.maxX, lead.1.minX)
        XCTAssertLessThanOrEqual(top.0.maxY, top.1.minY + 1)
        XCTAssertGreaterThanOrEqual(trail.0.minX, trail.1.maxX)
        XCTAssertGreaterThanOrEqual(low.0.minY, low.1.maxY - 1)
    }
    func testAButtonAsksHowItIsToLookBeforeItIsLaidOut() {
        let b = UIButton(configuration: .plain())
        var calls = 0
        b.configurationUpdateHandler = { b in calls += 1; b.configuration?.title = b.isHighlighted ? "Down" : "Up" }
        window.addSubview(b)
        b.layoutIfNeeded()
        XCTAssertEqual(calls, 1)
        XCTAssertEqual(b.titleLabel?.text, "Up")
        b.isHighlighted = true
        XCTAssertEqual(calls, 1)
        b.layoutIfNeeded()
        XCTAssertEqual(calls, 2)
        XCTAssertEqual(b.titleLabel?.text, "Down")
        (b.isSelected, b.isEnabled) = (true, false)
        b.layoutIfNeeded()
        XCTAssertEqual(calls, 3)
    }
    func testAButtonThatIsOnOrOff() {
        var g = UIButton.Configuration.gray()
        g.title = "Toggle"
        let b = add(UIButton(configuration: g, primaryAction: UIAction(title: "Toggle") { [unowned self] a in log.append("\((a.sender as! UIButton).isSelected)") }), CGRect(x: 100, y: 100, width: 120, height: 44))
        b.changesSelectionAsPrimaryAction = true
        touch(160, 120)
        touch(160, 120)
        XCTAssertEqual(log, ["true", "false"])
        b.isEnabled = false
        touch(160, 120)
        XCTAssertEqual(log.count, 2)
    }

    // MARK: Segments, steps, how far something is
    func testSegmentsShareTheirRoom() {
        func own(_ all: [String]) -> String { said(UISegmentedControl(items: all).intrinsicContentSize) }
        XCTAssertEqual(own(["One", "Two"]), "88 31")
        XCTAssertEqual(own(["A", "Longer words", "Mid"]), "309 31")
        let c = UISegmentedControl(items: ["A", "B", "C"])
        c.selectedSegmentIndex = 1
        c.insertSegment(withTitle: "N", at: 0, animated: false)
        XCTAssertEqual(c.selectedSegmentIndex, 2)
        c.insertSegment(withTitle: "Z", at: 99, animated: false)
        XCTAssertEqual(c.titleForSegment(at: 4), "Z")
    }
    func testAFingerChoosesASegment() {
        let c = add(UISegmentedControl(items: ["One", "Two", "Three"]), CGRect(x: 20, y: 100, width: 300, height: 32))
        c.addAction(UIAction { [unowned self, unowned c] _ in log.append("\(c.selectedSegmentIndex)") }, for: .valueChanged)
        touch(170, 116)
        touch(170, 116)
        XCTAssertEqual(log, ["1"])
        c.setEnabled(false, forSegmentAt: 2)
        touch(270, 116)
        XCTAssertEqual(c.selectedSegmentIndex, 1)
        // The plate goes with a finger that came down on it.
        let f = Finger(CGPoint(x: 170, y: 116), in: window)
        f.down(); f.move(to: CGPoint(x: 120, y: 116)); f.move(to: CGPoint(x: 60, y: 116)); f.up()
        XCTAssertEqual(log, ["1", "0"])
        c.isMomentary = true
        touch(170, 116)
        XCTAssertEqual(c.selectedSegmentIndex, -1)
        XCTAssertEqual(log.count, 3)
    }
    func testAStepperStaysWithinItsEnds() {
        let s = add(UIStepper(), CGRect(x: 20, y: 100, width: 200, height: 80))
        XCTAssertEqual(said(s.frame.size), "94 32")
        s.addAction(UIAction { [unowned self, unowned s] _ in log.append(said(s.value)) }, for: .valueChanged)
        s.maximumValue = 2
        for _ in 0..<3 { touch(95, 116) }
        touch(40, 116)
        XCTAssertEqual(log, ["1", "2", "1"])
        s.wraps = true
        s.value = 2
        touch(95, 116)
        XCTAssertEqual(s.value, 0)
        s.minimumValue = 7
        XCTAssertEqual([s.value, s.maximumValue], [7, 7])
    }
    func testHowFarSomethingIs() {
        let p = add(UIProgressView(progressViewStyle: .default), CGRect(x: 0, y: 100, width: 200, height: 20))
        XCTAssertEqual(said(p.frame.size), "200 4")
        p.progress = 2
        XCTAssertEqual(p.progress, 1)
        p.progress = -1
        XCTAssertEqual(p.progress, 0)
    }
    func testDotsOfPages() {
        let p = add(UIPageControl(), .zero)
        p.numberOfPages = 4
        p.currentPage = 9
        XCTAssertEqual(p.currentPage, 3)
        p.numberOfPages = 2
        XCTAssertEqual(p.currentPage, 1)
        p.numberOfPages = 4
        p.frame = CGRect(origin: CGPoint(x: 100, y: 100), size: p.intrinsicContentSize)
        p.addAction(UIAction { [unowned self, unowned p] _ in log.append("\(p.currentPage)") }, for: .valueChanged)
        touch(p.frame.maxX - 4, p.frame.midY)
        touch(p.frame.minX + 4, p.frame.midY)
        XCTAssertEqual(log, ["2", "1"])
    }

    // MARK: Searching
    private final class Heard: NSObject, UISearchBarDelegate {
        var log: [String] = [], lets = true
        func searchBarShouldBeginEditing(_ b: UISearchBar) -> Bool { log.append("may"); return lets }
        func searchBarTextDidBeginEditing(_ b: UISearchBar) { log.append("begins") }
        func searchBarTextDidEndEditing(_ b: UISearchBar) { log.append("ends") }
        func searchBar(_ b: UISearchBar, textDidChange t: String) { log.append("'\(t)'") }
        func searchBarSearchButtonClicked(_ b: UISearchBar) { log.append("search") }
        func searchBarCancelButtonClicked(_ b: UISearchBar) { log.append("cancel") }
        func searchBar(_ b: UISearchBar, selectedScopeButtonIndexDidChange i: Int) { log.append("scope \(i)") }
    }
    func testASearchBarByItself() {
        let b = add(UISearchBar(), CGRect(x: 0, y: 100, width: 402, height: 64)), t = b.searchTextField
        XCTAssertEqual([said(b.intrinsicContentSize), said(t.frame), said(t.leftViewRect(forBounds: t.bounds)), said(t.textRect(forBounds: t.bounds))], ["-1 64", "8 10 386 44", "12 12 20.667 19.333", "39.667 2 339.333 40"])
        b.text = "Words"
        XCTAssertEqual(said(t.textRect(forBounds: t.bounds)), "39.667 2 302.333 40")
        b.showsCancelButton = true
        b.layoutIfNeeded()
        XCTAssertEqual(said(t.frame), "8 10 331 44")
        (b.scopeButtonTitles, b.showsScopeBar) = (["All", "Some"], true)
        XCTAssertEqual(said(b.intrinsicContentSize), "-1 111")
    }
    func testWhatASearchBarTells() {
        let b = add(UISearchBar(), CGRect(x: 0, y: 100, width: 402, height: 111)), d = Heard()
        (b.delegate, b.showsCancelButton, b.scopeButtonTitles, b.showsScopeBar) = (d, true, ["All", "Some"], true)
        window.layoutIfNeeded()
        d.lets = false
        XCTAssertFalse(b.becomeFirstResponder())
        d.lets = true
        touch(100, 132)
        XCTAssertTrue(b.isFirstResponder)
        for k in ["a", "b", "\n"] { b.searchTextField.insertText(k) }
        touch(372, 132)
        touch(300, 187)
        b.resignFirstResponder()
        XCTAssertEqual(d.log, ["may", "may", "begins", "'a'", "'ab'", "search", "cancel", "scope 1", "ends"])
    }
}
