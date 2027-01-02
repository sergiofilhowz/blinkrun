import SwiftUI
@_spi(Fingers) @_spi(Modules) import UIKit
@_spi(Modules) import QuartzCore
import XCTest

/// A bar that goes as one scrolls, and comes back. The numbers are Apple's.
@MainActor final class SlidingTests: XCTestCase {
    private final class Heard { var top: CGFloat = 0, y: CGFloat = 0 }
    private struct Screen: View {
        let heard: Heard, how: ToolbarMinimizationBehavior
        var stays = false, keeps = false
        var body: some View {
            NavigationStack {
                List(0..<80, id: \.self) { Text("Row \($0)") }
                    .onScrollGeometryChange(for: CGPoint.self) { CGPoint(x: $0.contentInsets.top, y: $0.contentOffset.y) } action: { _, now in (heard.top, heard.y) = (now.x, now.y) }
                    .navigationTitle("Title").navigationBarTitleDisplayMode(.inline)
                    .toolbarMinimizationBehavior(how, for: .navigationBar)
                    .toolbarMinimizationRestoration(stays ? .atScrollEdge : .automatic, for: .navigationBar)
                    .toolbarMinimizationSafeAreaAdjustment(keeps ? .disabled : .automatic, for: .navigationBar)
            }
        }
    }
    private struct Searched: View {
        let heard: Heard
        @State private var words = ""
        var body: some View {
            NavigationStack {
                List(0..<80, id: \.self) { Text("Row \($0)") }
                    .onScrollGeometryChange(for: CGPoint.self) { CGPoint(x: $0.contentInsets.top, y: $0.contentOffset.y) } action: { _, now in (heard.top, heard.y) = (now.x, now.y) }
                    .navigationTitle("Title").searchable(text: $words, placement: .toolbarPrincipal)
            }
        }
    }
    private var window: UIWindow!
    override func setUp() async throws { window = UIWindow(frame: UIScreen.main.bounds); window.isHidden = false }
    override func tearDown() async throws { window.isHidden = true }
    private func show(_ v: some View) { window.rootViewController = UIHostingController(rootView: v); settle() }
    private func settle(_ s: Double = 0.1) { window.layoutIfNeeded(); RunLoop.main.run(until: Date() + s); window.layoutIfNeeded() }
    private func find(_ name: String) -> CGRect? {
        func look(_ o: NSObject) -> CGRect? {
            if o.accessibilityLabel == name, o.accessibilityFrame.width > 0 { return o.accessibilityFrame }
            return (((o as? UIView)?.subviews ?? []) + (o.accessibilityElements ?? [])).lazy.compactMap { ($0 as? NSObject).flatMap(look) }.first
        }
        window.layoutIfNeeded()
        return look(window)
    }
    /// A finger that goes up or down so far, and is looked at before it lets go. Its first ten points only tell that it drags.
    private func drag(_ by: CGFloat, _ held: () -> Void = {}) {
        let f = Finger(CGPoint(x: 200, y: 500), in: window), n = Int(abs(by) / 2)
        f.down()
        for i in 1...n { f.move(to: CGPoint(x: 200, y: 500 + by * CGFloat(i) / CGFloat(n))); window.layoutIfNeeded() }
        // It rests, and nothing goes on by itself.
        for _ in 0..<4 { RunLoop.main.run(until: Date() + 0.05); f.move(to: CGPoint(x: 200, y: 500 + by)); window.layoutIfNeeded() }
        held()
        f.up()
        settle(0.5)
    }

    func testItGoesAndComesBack() throws {
        let h = Heard()
        show(Screen(heard: h, how: .onScrollDown))
        // The list begins right under such a bar.
        let all = h.top, first = try XCTUnwrap(find("Row 0")).minY
        XCTAssertLessThan(first, all + 20)
        XCTAssertNotNil(find("Title"))
        // With the finger, point by point; and back if what is under it would leave its room.
        drag(-30) { XCTAssertLessThan(h.top, all - 10); XCTAssertGreaterThan(h.top, all - 30) }
        XCTAssertEqual(h.top, all)
        XCTAssertNotNil(find("Title"))
        drag(-200)
        XCTAssertEqual(h.top, all - 54)
        XCTAssertNil(find("Title"))
        // What is in it stays where it is as that changes. Less than a quarter isn't enough, and more is.
        let y = h.y
        drag(18)
        XCTAssertEqual(h.top, all - 54)
        XCTAssertLessThan(h.y, y)
        drag(32)
        XCTAssertEqual(h.top, all)
        XCTAssertNotNil(find("Title"))
    }
    func testItComesBackOnlyAtTheStart() {
        let h = Heard()
        show(Screen(heard: h, how: .onScrollDown, stays: true))
        let all = h.top
        drag(-300)
        drag(120)
        XCTAssertEqual(h.top, all - 54)
        XCTAssertNil(find("Title"))
        drag(300)
        XCTAssertEqual(h.top, all)
        XCTAssertNotNil(find("Title"))
    }
    func testItGoesAsOneScrollsUp() {
        let h = Heard()
        show(Screen(heard: h, how: .onScrollUp))
        let all = h.top
        drag(-300)
        XCTAssertEqual(h.top, all)
        drag(120)
        XCTAssertEqual(h.top, all - 54)
        drag(-120)
        XCTAssertEqual(h.top, all)
    }
    /// What it had isn't free for what is under it, if the app says so.
    func testItsRoomStays() {
        let h = Heard()
        show(Screen(heard: h, how: .onScrollDown, keeps: true))
        let all = h.top
        drag(-200)
        XCTAssertEqual(h.top, all)
        XCTAssertNil(find("Title"))
    }
    func testItStaysIfNobodySaysAnything() throws {
        let h = Heard()
        show(Screen(heard: h, how: .automatic))
        let all = h.top
        XCTAssertEqual(try XCTUnwrap(find("Row 0")).minY, all + 35 + 15.8, accuracy: 1)
        drag(-200)
        XCTAssertEqual(h.top, all)
        XCTAssertNotNil(find("Title"))
    }
    /// The field is in the title's place once that is gone, and the title is back only where all begins.
    func testAFieldInThePlaceOfTheTitle() throws {
        let h = Heard()
        show(Searched(heard: h))
        let all = h.top, field = try XCTUnwrap(find("Search")).minY
        drag(-400)
        XCTAssertEqual(h.top, all - 106)
        XCTAssertEqual(try XCTUnwrap(find("Search")).minY, field - 106, accuracy: 0.5)
        XCTAssertNil(find("Title"))
        drag(120)
        XCTAssertEqual(h.top, all - 106)
        drag(500)
        XCTAssertEqual(h.top, all)
        XCTAssertNotNil(find("Title"))
    }
    private final class Hand { var at: ((ScrollPosition) -> Void)?, ys: [CGFloat] = [], row: Int? = nil }
    private struct Reached: View {
        let heard: Heard, hand: Hand, listed: Bool
        @State private var at = ScrollPosition(idType: Int.self)
        private var page: some View {
            Group {
                if listed { List(0..<80, id: \.self) { Text("Row \($0)") } }
                else { ScrollView { VStack(alignment: .leading, spacing: 0) { ForEach(0..<80, id: \.self) { Text("Row \($0)").frame(height: 44) } } } }
            }
        }
        var body: some View {
            NavigationStack {
                page.scrollPosition($at)
                    .onScrollGeometryChange(for: CGPoint.self) { CGPoint(x: $0.contentInsets.top, y: $0.contentOffset.y) } action: { _, now in (heard.top, heard.y) = (now.x, now.y); hand.ys.append(now.y) }
                    .onAppear { hand.at = { p in withAnimation { at = p } } }
                    .navigationTitle("Title").navigationBarTitleDisplayMode(.inline)
                    .toolbarMinimizationBehavior(.onScrollDown, for: .navigationBar)
            }
        }
    }
    /// It is there in three tenths of a second however far it is, slow at both ends, and the bar goes along as under a finger.
    func testWhatAnAppScrollsToTakesTheBarAlong() {
        let h = Heard(), hand = Hand()
        show(Reached(heard: h, hand: hand, listed: false))
        let all = h.top, start = Frame.time
        XCTAssertEqual(h.y, -all)
        Frame.stands = start
        defer { Frame.stands = nil }
        hand.ys = []
        hand.at?(ScrollPosition(y: 500))
        settle(0.02)
        // It counts from its first picture.
        let began = Frame.time
        for i in 1...20 { Frame.stands = began + Double(i) / 60; settle(0.02) }
        XCTAssertEqual(h.top, all - 54)
        // Where it goes to is where that is once the bar has gone.
        XCTAssertEqual(h.y, 500 - all + 54)
        XCTAssertGreaterThan(hand.ys.count, 15)
        XCTAssertEqual(hand.ys, hand.ys.sorted())
        let goal = 500 - all, half = hand.ys.min { abs($0 - (goal - all) / 2) < abs($1 - (goal - all) / 2) }!
        XCTAssertEqual(half, (goal - all) / 2, accuracy: 20)
        let steps = zip(hand.ys.dropFirst(), hand.ys).map { $0 - $1 }.dropLast()
        XCTAssertLessThan(steps.first!, 12)
        XCTAssertEqual(steps.max()!, goal + all > 0 ? (goal + all) * 0.0872 : 0, accuracy: 4)
        // And up again, as a tap on the hour does it.
        Frame.stands = nil
        XCTAssertTrue(window.clockTapped(70))
        settle(2.5)
        XCTAssertEqual(h.y, -all)
        XCTAssertEqual(h.top, all)
        XCTAssertNotNil(find("Title"))
    }
    /// A list stays where it is.
    func testAListDoesNotGoWhereAPositionSays() {
        let h = Heard(), hand = Hand()
        show(Reached(heard: h, hand: hand, listed: true))
        let y = h.y
        for p in [ScrollPosition(y: 500), ScrollPosition(id: 40), ScrollPosition(edge: .bottom)] { hand.at?(p); settle(0.5); XCTAssertEqual(h.y, y) }
    }
    /// Nothing comes to rest within the row that goes for the field.
    func testAFieldOnItsWay() throws {
        let h = Heard()
        show(Searched(heard: h))
        let all = h.top
        drag(-95) { XCTAssertEqual(h.top, all - 52 - 31, accuracy: 6) }
        settle(1)
        XCTAssertEqual(h.y, -all + 106, accuracy: 0.5)
        XCTAssertEqual(h.top, all - 106)
        XCTAssertNil(find("Title"))
    }
    /// An animation that is said elsewhere than on the main thread is there as well.
    func testWithAnimationElsewhere() async {
        final class Seen: @unchecked Sendable { var xs: [CGFloat] = []; var go: (@Sendable () -> Void)? }
        struct Slides: View {
            let seen: Seen
            @State private var x: CGFloat = 0
            var body: some View {
                Color.red.frame(width: 20, height: 20).offset(x: x)
                    .onGeometryChange(for: CGFloat.self) { $0.frame(in: .global).minX } action: { _ in }
                    .modifier(Watch(x: x, seen: seen))
                    .onAppear { let b = $x; seen.go = { withAnimation(.linear(duration: 0.4)) { b.wrappedValue = 100 } } }
            }
        }
        struct Watch: ViewModifier, Animatable {
            var x: CGFloat
            let seen: Seen
            nonisolated var animatableData: CGFloat { get { x } set { x = newValue; seen.xs.append(newValue) } }
            func body(content: Content) -> some View { content }
        }
        let seen = Seen()
        show(Slides(seen: seen))
        let go = seen.go!
        await Task.detached { go() }.value
        try? await Task.sleep(for: .seconds(0.6))
        XCTAssertGreaterThan(seen.xs.filter { $0 > 1 && $0 < 99 }.count, 5)
        XCTAssertEqual(seen.xs.last, 100)
    }
}
