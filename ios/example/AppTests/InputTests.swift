@_spi(Fingers) import UIKit
import SwiftUI
import XCTest

/// Gestures that only some touches make, each finger by itself, and what an app hears of what isn't a finger.
@MainActor final class InputTests: XCTestCase {
    private var window: UIWindow!
    private var said: [String] = []
    override func setUp() async throws { window = .ofThePhone(); said = [] }
    override func tearDown() async throws { window.isHidden = true }
    private func show(_ v: some View) {
        window.rootViewController = UIHostingController(rootView: v.padding(.top, 100).ignoresSafeArea())
        window.makeKeyAndVisible()
        window.layoutIfNeeded()
    }
    private func tap(_ x: CGFloat, _ y: CGFloat, _ kind: UITouch.TouchType = .direct) { let f = Finger(CGPoint(x: x, y: y), in: window, kind: kind); f.down(); f.up() }
    private func box(_ c: Color) -> some View { c.frame(width: 402, height: 100) }
    private func say(_ s: String) -> () -> Void { { self.said.append(s) } }

    func testAGestureHearsOnlyOfTheKindsOfTouchesThatItIsFor() {
        show(VStack(spacing: 0) {
            box(.red).onTapGesture(inputKinds: .directTouch) { self.said.append("finger \(Int($0.x))") }
            box(.green).gesture(TapGesture(inputKinds: .pencil).onEnded(say("pencil"))).onTapGesture(perform: say("around"))
            box(.blue).onTapGesture(inputKinds: [.pencil, .pointer]) { _ in self.said.append("inner") }.onTapGesture(perform: say("outer"))
            box(.gray).gesture(DragGesture(minimumDistance: 0, inputKinds: .pencil).onChanged { _ in self.said.append("drawn") })
            box(.pink).onLongPressGesture(minimumDuration: 0, inputKinds: .pointer, perform: say("long")) { _ in self.said.append("held") }
        }.frame(height: 774, alignment: .top))
        for y in stride(from: 150.0, to: 600, by: 100) { tap(40, y) }
        XCTAssertEqual(said, ["finger 40", "around", "outer", "held", "held"])
        said = []
        for y in stride(from: 150.0, to: 600, by: 100) { tap(40, y, .pencil) }
        XCTAssertEqual(said, ["pencil", "inner", "drawn", "held", "held"])
        XCTAssertTrue(GestureInputKinds.all.isSuperset(of: [.directTouch, .indirectTouch, .pencil, .pointer]))
    }
    func testANamedGestureIsOneAsAnyOther() {
        show(VStack(spacing: 0) {
            box(.red).gesture(TapGesture().onEnded(say("one")), name: "one").simultaneousGesture(TapGesture().onEnded(say("beside")), name: "two")
            box(.green).gesture(TapGesture().onEnded(say("usual")), name: "one").highPriorityGesture(TapGesture().onEnded(say("first")), name: "two", isEnabled: false)
        }.frame(height: 774, alignment: .top))
        tap(40, 150); tap(40, 250)
        XCTAssertEqual(said, ["beside", "one", "usual"])
    }
    private struct Lit: View {
        @GestureState private var far = 0
        let say: (String) -> Void
        var body: some View { Color.red.gesture(GestureStateGesture(base: DragGesture(), state: $far) { v, now, _ in now = Int(v.translation.width) }).onChange(of: far) { say("\(far)") } }
    }
    func testAGestureWithAStateIsMadeByItsNameToo() {
        show(Lit { self.said.append($0) })
        let f = Finger(CGPoint(x: 100, y: 300), in: window)
        f.down(); f.move(to: CGPoint(x: 130, y: 300))
        RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.05))
        f.up()
        RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.05))
        XCTAssertEqual(said, ["30", "0"])
    }
    func testEachFingerIsToldByItselfForAsLongAsItIsThere() {
        var ids: [SpatialEventCollection.Event.ID] = []
        func tell(_ what: String, _ all: SpatialEventCollection) {
            said.append(what + all.map { e in
                if !ids.contains(e.id) { ids.append(e.id) }
                XCTAssertEqual(all[e.id], e)
                XCTAssertEqual(e.inputDevicePose?.altitude, .degrees(90))
                return " \(ids.firstIndex(of: e.id)!) \(e.kind) \(e.phase) \(Int(e.location.x)),\(Int(e.location.y))"
            }.joined())
        }
        show(VStack(spacing: 0) { box(.red); box(.green).gesture(SpatialEventGesture().onChanged { tell("now", $0) }.onEnded { tell("over", $0) }) }.frame(height: 774, alignment: .top))
        let a = Finger(CGPoint(x: 100, y: 250), in: window), b = Finger(CGPoint(x: 200, y: 260), in: window)
        a.down()
        a.move(to: CGPoint(x: 110, y: 250))
        b.down()
        b.up()
        a.up()
        XCTAssertEqual(said.first, "now 0 touch active 100,50")
        XCTAssertEqual(said[1], "now 0 touch active 110,50")
        XCTAssertTrue(said.contains("now 0 touch active 110,50 1 touch ended 200,60"), "\(said)")
        XCTAssertEqual(said.last, "over 0 touch ended 110,50")
        // Another gesture counts from the first again.
        tap(50, 250)
        XCTAssertEqual(said.last, "over 0 touch ended 50,50")
    }
    /// Nobody holds a pencil over a phone, or a pointer: what waits for one waits.
    private struct Tools: View {
        @Environment(\.preferredPencilDoubleTapAction) private var double
        @Environment(\.preferredPencilSqueezeAction) private var squeeze
        @Environment(\.isHoverEffectEnabled) private var hovers
        let say: (String) -> Void
        var body: some View {
            Color.red.onPencilDoubleTap { _ in say("double") }.onPencilSqueeze { if case .active(let v) = $0 { say("\(v.hoverPose as Any)") } }
                .hoverEffect(.init(Glow())).handGestureShortcut(.primaryAction)
                .onAppear { say("\(double == .switchEraser) \(squeeze == .showContextualPalette) \(hovers)") }
        }
    }
    private struct Glow: CustomHoverEffect { func body(content: Content) -> some CustomHoverEffect { .lift.hoverEffectDisabled(false) } }
    func testWhatIsForAPencilOrAPointerIsThereAndHearsNothing() {
        show(VStack { Tools { self.said.append($0) }; Tools { self.said.append($0) }.hoverEffectDisabled() }.defaultHoverEffect(.highlight))
        tap(200, 300)
        XCTAssertEqual(said.sorted(), ["true true false", "true true true"])
    }
    private final class Heard { var from: CGFloat?, speed: CGFloat? }
    private struct Early: ScrollTargetBehavior {
        var on = true, heard = Heard()
        func updateTarget(_ t: inout ScrollTarget, context: TargetContext) { (heard.from, heard.speed) = (context.originalTarget.rect.minY, context.velocity.dy); t.rect.origin.y = 30 }
        func properties(context: PropertiesContext) -> Properties { var p = Properties(); p.limitsScrolls = on; return p }
    }
    private func scrolls(_ b: some ScrollTargetBehavior) -> UIScrollView {
        show(ScrollView { Color.red.frame(height: 3000) }.scrollTargetBehavior(b))
        func find(_ v: UIView) -> UIScrollView? { v as? UIScrollView ?? v.subviews.lazy.compactMap(find).first }
        return find(window)!
    }
    func testABehaviorOfTargetsMayBeAnyOfThemAndSaysHowFarASwipeGoes() {
        XCTAssertTrue(scrolls(AnyScrollTargetBehavior(.paging)).isPagingEnabled)
        XCTAssertEqual(scrolls(AnyScrollTargetBehavior(.viewAligned)).decelerationRate, .fast)
        XCTAssertEqual(scrolls(AnyScrollTargetBehavior(Early(on: false))).decelerationRate, .normal)
        let heard = Heard(), v = scrolls(Early(heard: heard))
        XCTAssertEqual(v.decelerationRate, .fast)
        let f = Finger(CGPoint(x: 200, y: 600), in: window)
        f.down(); f.move(to: CGPoint(x: 200, y: 560)); f.move(to: CGPoint(x: 200, y: 520)); f.up()
        let end = Date(timeIntervalSinceNow: 5)
        while v.contentOffset.y != 30, Date() < end { RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.01)) }
        XCTAssertEqual(v.contentOffset.y, 30)
        // From where the finger came, and as UIKit says it: in points for a thousandth of a second.
        XCTAssertEqual(heard.from, 0)
        XCTAssertTrue((0...20).contains(heard.speed!), "\(heard.speed!)")
    }
}
