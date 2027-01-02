@_spi(Modules) import QuartzCore
import SwiftUI
import UIKit
import XCTest
@testable import App

/// How what is scrolled by code goes there, as an iPhone 17 showed it picture by picture.
@MainActor final class RideTests: XCTestCase {
    @MainActor private final class Said: NSObject, UIScrollViewDelegate {
        var log: [String] = []
        func scrollViewDidEndScrollingAnimation(_ s: UIScrollView) { log.append("ends") }
    }
    private var window: UIWindow!
    override func setUp() async throws { window = .ofThePhone() }
    override func tearDown() async throws { window.isHidden = true }
    private func show(_ v: some View) { window.rootViewController = UIHostingController(rootView: v); window.makeKeyAndVisible(); window.layoutIfNeeded() }
    private func scroll() throws -> UIScrollView { func look(_ v: UIView) -> UIScrollView? { (v as? UIScrollView) ?? v.subviews.lazy.compactMap(look).first }; return try XCTUnwrap(look(window)) }
    private func wait(_ ms: Int) async { try? await Task.sleep(for: .milliseconds(ms)) }

    private final class Way { var go: (Int, Animation?) -> Void = { _, _ in }; var said: [String] = [] }
    private struct Rows: View {
        let way: Way, isList: Bool, isValue: Bool
        @State private var at = ScrollPosition()
        var body: some View {
            ScrollViewReader { p in
                Group {
                    if isList { List(0..<100, id: \.self) { Text("Row \($0)") } }
                    else {
                        let all = ScrollView { VStack(spacing: 0) { ForEach(0..<100, id: \.self) { Text("Row \($0)").frame(width: 90, height: 44) } } }.scrollPosition($at)
                        if isValue { all.animation(.linear(duration: 0.4), value: at) } else { all }
                    }
                }
                .onScrollPhaseChange { way.said.append("\($0) to \($1)") }
                .onAppear { way.go = { n, a in if isList { withAnimation(a) { p.scrollTo(n, anchor: .top) } } else { withAnimation(a) { at.scrollTo(y: CGFloat(n) * 44) } } } }
            }
        }
    }
    /// A list goes as a table does, however long the app's animation is, and says nothing of it.
    func testAListGoesItsOwnWay() async throws {
        let way = Way()
        show(Rows(way: way, isList: true, isValue: false))
        await arrives()
        let s = try scroll()
        way.go(30, .linear(duration: 3))
        await wait(500)
        XCTAssertFalse(s.isScrollAnimating)
        XCTAssertGreaterThan(s.contentOffset.y, 1000)
        XCTAssertEqual(way.said, ["idle to idle"])
    }
    func testAPositionGoesAlongTheAnimationOfItsValue() async throws {
        let way = Way()
        show(Rows(way: way, isList: false, isValue: true))
        await arrives()
        let s = try scroll()
        way.go(30, nil)
        await wait(150)
        XCTAssertTrue(s.isScrollAnimating)
        await wait(450)
        XCTAssertEqual(s.contentOffset.y, 30 * 44 - s.adjustedContentInset.top, accuracy: 0.5)
        XCTAssertEqual(way.said, ["idle to idle", "idle to animating", "animating to idle"])
    }
    /// A second animation on the way changes nothing; without one it is there at once.
    func testAScrollThatIsOnItsWay() async throws {
        let way = Way()
        show(Rows(way: way, isList: false, isValue: false))
        await arrives()
        let s = try scroll()
        way.go(40, .default)
        await wait(150)
        way.go(10, .default)
        await wait(400)
        XCTAssertEqual(s.contentOffset.y, 40 * 44 - s.adjustedContentInset.top, accuracy: 0.5)
        way.go(0, .default)
        await wait(150)
        way.go(10, nil)
        await wait(60)
        XCTAssertEqual(s.contentOffset.y, 10 * 44 - s.adjustedContentInset.top, accuracy: 0.5)
        XCTAssertFalse(s.isScrollAnimating)
    }
    /// Pages are another at once, unless there is an animation.
    func testPagesThatAreTurnedByCode() async throws {
        struct Pages: View {
            let way: Way
            @State private var page = 0
            var body: some View { TabView(selection: $page) { ForEach(0..<5, id: \.self) { Text("Page \($0)").tag($0) } }.tabViewStyle(.page).onAppear { way.go = { n, a in withAnimation(a) { page = n } } } }
        }
        let way = Way()
        show(Pages(way: way))
        await arrives()
        let s = try scroll()
        way.go(3, nil)
        await wait(50)
        XCTAssertEqual(s.contentOffset.x, 3 * 402)
        way.go(1, .default)
        await wait(100)
        XCTAssertTrue(s.isScrollAnimating)
        await wait(400)
        XCTAssertEqual(s.contentOffset.x, 402)
    }
    /// One that is on its way ends as another begins, and to where it is already there is no way.
    func testWhoHearsThatAnAnimationEnds() async throws {
        let s = UIScrollView(frame: window.bounds), said = Said()
        s.contentSize = CGSize(width: 402, height: 9000)
        s.delegate = said
        window.rootViewController = UIViewController()
        window.rootViewController?.view.addSubview(s)
        window.makeKeyAndVisible()
        s.setContentOffset(s.contentOffset, animated: true)
        await wait(100)
        XCTAssertEqual(said.log, [])
        s.setContentOffset(CGPoint(x: 0, y: 2000), animated: true)
        await wait(100)
        s.setContentOffset(CGPoint(x: 0, y: 100), animated: true)
        XCTAssertEqual(said.log, ["ends"])
        await wait(450)
        XCTAssertEqual(said.log, ["ends", "ends"])
        XCTAssertEqual(s.contentOffset.y, 100)
    }
}
