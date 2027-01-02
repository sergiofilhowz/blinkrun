import SwiftUI
@_spi(Fingers) @_spi(Modules) import UIKit
import XCTest

/// What a page looks like where it has gone under a bar or the hour. The colours are an iPhone 17's at the same places.
@MainActor final class VeilTests: XCTestCase {
    private var window: UIWindow!
    override func tearDown() async throws { UIScreen.main.style = .light; window?.isHidden = true }
    private func show(_ c: UIViewController, dark: Bool = false) -> Pixels {
        UIScreen.main.style = dark ? .dark : .light
        window = .ofThePhone()
        window.rootViewController = c
        window.makeKeyAndVisible()
        window.layoutIfNeeded()
        return Pixels(window.screen.picture())
    }

    /// Bands that go down the whole page
    private final class Bands: UIView {
        override func draw(_ r: CGRect) {
            let dark = traitCollection.userInterfaceStyle == .dark
            let all: [(CGFloat, CGFloat, UIColor)] = [(0, 402, dark ? .black : .white), (30, 60, dark ? .white : .black), (130, 30, UIColor(red: 1, green: 0, blue: 0, alpha: 1)), (190, 30, UIColor(red: 0, green: 0, blue: 1, alpha: 1)), (250, 30, UIColor(red: 0, green: 1, blue: 0, alpha: 1)), (310, 2, dark ? .white : .black), (350, 20, UIColor(white: 0.5, alpha: 1))]
            for (x, w, c) in all { c.setFill(); UIRectFill(CGRect(x: x, y: 0, width: w, height: bounds.height)) }
        }
    }
    private func page(_ style: UIScrollEdgeEffect.Style?, bar: Bool) -> UIViewController {
        let c = UIViewController(), s = UIScrollView(frame: UIScreen.main.bounds), b = Bands(frame: CGRect(x: 0, y: 0, width: 402, height: 2000))
        s.addSubview(b)
        s.contentSize = b.bounds.size
        if let style { s.topEdgeEffect.style = style }
        c.view.addSubview(s)
        let n = UINavigationController(rootViewController: c)
        n.setNavigationBarHidden(!bar, animated: false)
        n.view.layoutIfNeeded()
        s.contentOffset.y = 500
        return n
    }
    private func check(_ p: Pixels, _ y: CGFloat, _ all: [[Int]], _ what: String, line: UInt = #line) {
        for (x, c) in zip([60, 145, 350] as [CGFloat], all) {
            let now = p.at(x, y).prefix(3).map(Int.init)
            XCTAssertTrue(zip(now, c).allSatisfy { abs($0 - $1) <= 8 }, "\(what) is \(now) and not \(c) at \(x) \(y)", line: line)
        }
    }

    func testAHardEdge() {
        for bar in [true, false] {
            let p = show(page(.hard, bar: bar))
            check(p, 20, [[164, 163, 162], [255, 179, 185], [239, 241, 239]], "under the hour")
            check(p, 90, [[0, 0, 0], [255, 0, 0], [128, 128, 128]], "below")
            XCTAssertEqual(Int(p.at(5, 61.8)[0]), 216, accuracy: 3, "its line")
        }
        check(show(page(.hard, bar: true), dark: true), 20, [[92, 91, 90], [86, 6, 9], [28, 28, 26]], "in the dark")
    }
    /// The milk of an edge has the colour of the page: of the nearest view that has one.
    func testAVeilHasTheColourOfThePage() {
        for (style, edge) in [(UIScrollEdgeEffect.Style.hard, [239, 205, 69]), (.soft, [221, 195, 93])] {
            for behind in [false, true] {
                let n = page(style, bar: true) as! UINavigationController, all = n.topViewController!.view!, s = all.subviews[0], yellow = UIColor(red: 1, green: 0.8, blue: 0, alpha: 1)
                (behind ? all : s).backgroundColor = yellow
                // The bands end at 60 then.
                s.subviews[0].frame.origin.x = -342
                let p = show(n), a = p.at(10, 20).prefix(3).map(Int.init), b = p.at(390, 20).prefix(3).map(Int.init)
                XCTAssertTrue(zip(a, edge).allSatisfy { abs($0 - $1) <= 8 }, "a white band is \(a) and not \(edge)")
                XCTAssertTrue(zip(b, [255, 204, 0]).allSatisfy { abs($0 - $1) <= 8 }, "where nothing is it is \(b)")
            }
        }
    }
    /// So has one over a page that is seen through: what lies behind that gives the colour, place by place, also where the bar doesn't follow the page.
    func testAVeilHasTheColourOfWhatLiesBehind() {
        func check(_ p: Pixels, _ x: CGFloat, _ c: [Int], line: UInt = #line) { let now = p.at(x, 20).prefix(3).map(Int.init); XCTAssertTrue(zip(now, c).allSatisfy { abs($0 - $1) <= 6 }, "\(now) and not \(c)", line: line) }
        let yellow = Color(red: 1, green: 0.8, blue: 0)
        check(show(UIHostingController(rootView: NavigationStack { ScrollView { Color.clear.frame(height: 2000) }.scrollEdgeEffectStyle(.hard, for: .all).background(yellow).navigationTitle("T").navigationBarTitleDisplayMode(.inline) })), 340, [255, 213, 0])
        let n = page(.hard, bar: true) as! UINavigationController, all = n.topViewController!.view!, s = all.subviews[0], v = UIView(frame: all.bounds)
        v.backgroundColor = UIColor(red: 1, green: 0.8, blue: 0, alpha: 1)
        all.insertSubview(v, at: 0)
        s.subviews[0].frame.origin.x = -342
        check(show(n), 385, [255, 213, 0])
    }
    /// What the app wants hard is there as a whole as soon as something is under it. By itself an edge comes little by little.
    func testAHardEdgeIsWholeAtOnce() {
        func under(_ style: UIScrollEdgeEffect.Style?, _ gone: CGFloat) -> Int {
            let n = page(style, bar: true) as! UINavigationController, s = n.topViewController!.view.subviews[0] as! UIScrollView
            s.subviews[0].frame.origin.y = -400
            _ = show(n)
            s.contentOffset.y = gone - s.adjustedContentInset.top
            return Int(Pixels(window.screen.picture()).at(60, 20)[0])
        }
        let whole = under(.hard, 300), first = under(.hard, 3)
        XCTAssertGreaterThan(whole, 100)
        XCTAssertEqual(first, whole, accuracy: 12)
        XCTAssertLessThan(under(nil, 3), 60)
    }
    func testASoftEdgeComesLittleByLittle() {
        let p = show(page(.soft, bar: false))
        check(p, 5, [[152, 150, 150], [247, 171, 177], [229, 232, 229]], "at the top")
        check(p, 50, [[133, 130, 129], [247, 154, 160], [224, 226, 225]], "where the hour ends")
        check(p, 90, [[13, 14, 13], [254, 15, 17], [170, 170, 170]], "under that")
        // No row is much unlike the one above it.
        for (a, b) in (0..<150).map({ (Int(p.at(40, CGFloat($0) * 2 / 3)[0]), Int(p.at(40, CGFloat($0 + 1) * 2 / 3)[0])) }) { XCTAssertTrue(b <= a + 1 && b > a - 6, "\(a) and then \(b)") }
        check(show(page(.soft, bar: true), dark: true), 90, [[241, 241, 240], [238, 0, 1], [86, 85, 86]], "in the dark")
    }
    /// Without a bar what is under the hour gets blurred, and no paler.
    func testUnderTheHour() {
        let p = show(page(nil, bar: false))
        check(p, 5, [[55, 52, 52], [241, 93, 104], [207, 210, 207]], "at the top")
        check(p, 40, [[25, 23, 23], [249, 42, 47], [195, 194, 195]], "lower")
        check(p, 75, [[0, 0, 0], [255, 0, 0], [128, 128, 128]], "below")
    }

    private final class Hourless: UIViewController { override var prefersStatusBarHidden: Bool { true } }
    /// What the app keeps there is so also at rest, in a view that begins lower, too, but not where there is no hour. Of two in one another one does it.
    func testWhatIsUnderTheHourAtRest() {
        func look(_ c: UIViewController = UIViewController(), y: CGFloat = 0, nested: Bool = false) -> Pixels {
            let s = UIScrollView(frame: CGRect(x: 0, y: y, width: 402, height: 874 - y)), b = Bands(frame: CGRect(x: 0, y: 0, width: 402, height: 874 - y))
            s.contentInsetAdjustmentBehavior = .never
            s.contentSize = b.bounds.size
            s.addSubview(b)
            if nested { let o = UIScrollView(frame: UIScreen.main.bounds); o.contentInsetAdjustmentBehavior = .never; o.contentSize = CGSize(width: 804, height: 874); o.addSubview(s); c.view.addSubview(o) } else { c.view.addSubview(s) }
            c.view.backgroundColor = .white
            return show(c)
        }
        for p in [look(), look(nested: true)] { check(p, 5, [[55, 52, 52], [241, 93, 104], [207, 210, 207]], "at the top") }
        let low = look(y: 20)
        XCTAssertEqual(low.at(60, 10)[0], 255)
        XCTAssertGreaterThan(low.at(60, 24)[0], 12)
        XCTAssertEqual(look(y: 70).at(60, 72)[0], 0)
        XCTAssertEqual(look(Hourless()).at(60, 5)[0], 0)
    }

    private struct Steps: View {
        let high: CGFloat?, style: ScrollEdgeEffectStyle, dark: Bool, words: String
        var body: some View {
            ScrollViewReader { p in
                ScrollView(showsIndicators: false) { HStack(spacing: 0) { Color(white: 0); Color(white: 1); Color(white: 0) }.frame(width: 402, height: 2000).id(1) }.onAppear { p.scrollTo(1, anchor: .center) }.scrollEdgeEffectStyle(style, for: .all)
                    .safeAreaBar(edge: .top) { if let high { ZStack { Color.clear; Text(words) }.frame(height: high) } }
            }
        }
    }
    /// A bar of the app's in which nothing is seen is none, and a soft edge goes by what is seen in one.
    func testABarOfTheApps() {
        func look(_ high: CGFloat?, _ s: ScrollEdgeEffectStyle = .automatic, _ words: String = "", dark: Bool = false) -> Pixels { show(UIHostingController(rootView: Steps(high: high, style: s, dark: dark, words: words)), dark: dark) }
        for s in [ScrollEdgeEffectStyle.automatic, .soft, .hard] { let bare = look(nil, s), with = look(44, s); XCTAssertTrue(bare.bytes == with.bytes) }
        // White that is blurred under the hour is darker there in the dark.
        XCTAssertEqual(Int(look(nil).at(200, 7)[0]), 248, accuracy: 4)
        XCTAssertEqual(Int(look(nil, dark: true).at(200, 7)[0]), 136, accuracy: 4)
        // Nor does one with nothing but glass do anything to the page.
        let glass = show(UIHostingController(rootView: ScrollViewReader { p in ScrollView { Color.black.frame(width: 402, height: 2000).id(1) }.onAppear { p.scrollTo(1, anchor: .center) }.safeAreaBar(edge: .top) { Color.clear.frame(width: 40, height: 44).glassEffect() } }))
        XCTAssertEqual(glass.at(20, 90)[0], 0)
        // 44 points and 100 that have the same words at the same place
        func begins(_ p: Pixels) -> Int { (60..<300).first { p.at(5, CGFloat($0))[0] == 0 }! }
        let low = begins(look(44, .soft, "Bar")), high = begins(look(100, .soft, "Bar"))
        XCTAssertEqual(high - low, 28, accuracy: 1)
    }
}
