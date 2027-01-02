@_spi(Modules) import QuartzCore
import SwiftUI
@_spi(Modules) import UIKit
import XCTest
@testable import App

/// How things move. The numbers are those of Apple's simulator (iOS 27.2), and the clock stands where a test puts it.
@MainActor final class MotionTests: XCTestCase {
    override func tearDown() async throws { Frame.stands = nil }

    // MARK: Curves and springs

    /// A view that is made anew between two changes of one turn, while it is told that it came, hears of all that it would have heard of otherwise, and once.
    func testWhatIsMadeAnewInBetweenIsToldAll() async throws {
        @MainActor final class Log { var all: [String] = []; var tasks: [Task<Void, Never>] = []; func count(_ s: String) -> Int { all.filter { $0 == s }.count } }
        struct Part: View {
            let name: String, log: Log
            var body: some View { Color.red.frame(height: 20).onGeometryChange(for: CGFloat.self, of: { $0.size.height }) { _ in log.all.append("\(name) is somewhere") }.onAppear { log.all.append("\(name) came") }.onDisappear { log.all.append("\(name) went") } }
        }
        struct Whole: View {
            let log: Log
            @State private var isOther = false
            @State private var on = false
            @State private var x = 0.0
            @State private var n = 0
            var body: some View {
                VStack {
                    if isOther { Part(name: "other", log: log) } else { Part(name: "one", log: log) }
                    Color.blue.opacity(x)
                        .onChange(of: on) { a, b in log.all.append("\(a) to \(b)") }
                        .onChange(of: n, initial: true) { _, n in log.all.append("n is \(n)"); if n == 0 { on = true; withAnimation(.linear(duration: 0.1)) { x = 0.5 } } }
                        .task(id: n) {
                            let own = n
                            isOther = true
                            withAnimation(.linear(duration: 0.2)) { x = 1 }
                            do { try await Task.sleep(for: .seconds(60)); log.all.append("\(own) slept") } catch { log.all.append("\(own) was cancelled") }
                        }
                        .onTapGesture { n += 1 }
                        .onAppear { log.all.append("here"); Task { try? await Task.sleep(for: .milliseconds(300)); n = 1 } }
                }
            }
        }
        let log = Log(), window = UIWindow(windowScene: UIApplication.shared.connectedScenes.first as! UIWindowScene)
        window.rootViewController = UIHostingController(rootView: Whole(log: log))
        window.makeKeyAndVisible()
        window.layoutIfNeeded()
        try await Task.sleep(for: .milliseconds(800))
        for one in ["here", "false to true", "n is 0", "n is 1", "0 was cancelled", "other came"] { XCTAssertEqual(log.count(one), 1, "\(one): \(log.all)") }
        XCTAssertEqual(log.count("one came"), log.count("one went"), "\(log.all)")
        window.rootViewController = nil
        window.isHidden = true
        try await Task.sleep(for: .milliseconds(100))
        XCTAssertEqual(log.count("1 was cancelled"), 1, "\(log.all)")
        XCTAssertEqual(log.count("other went"), 1, "\(log.all)")
    }

    /// Each of two things that change in one turn changes in its own way, also when one view reads both, and when somebody who is told of a change makes them.
    func testEachChangeHasItsOwnAnimation() async throws {
        @Observable @MainActor final class Seen { var x = 0.0; var y = 0.0; var pokes = 0 }
        @MainActor final class Says { var set: (Double?, Double?) -> Void = { _, _ in }; var go: () -> Void = {}; var log: [String: [Double]] = [:] }
        struct Logs: ViewModifier, Animatable {
            let name: String, says: Says
            var animatableData: Double
            func body(content: Content) -> some View { let _ = says.log[name, default: []].append(animatableData); content.opacity(0.5 + animatableData / 200) }
        }
        struct Both: View {
            let x: Double, y: Double, says: Says
            var body: some View { HStack { Color.red.modifier(Logs(name: "x", says: says, animatableData: x)); Color.blue.modifier(Logs(name: "y", says: says, animatableData: y)) } }
        }
        struct Observed: View { let m: Seen, says: Says; var body: some View { Both(x: m.x, y: m.y, says: says).onChange(of: m.pokes) { says.go() } } }
        struct States: View {
            let m: Seen, says: Says
            @State private var x = 0.0
            @State private var y = 0.0
            var body: some View { Both(x: x, y: y, says: says).onChange(of: m.pokes) { says.go() }.onAppear { says.set = { a, b in if let a { x = a }; if let b { y = b } } } }
        }
        let window = UIWindow(windowScene: UIApplication.shared.connectedScenes.first as! UIWindowScene)
        defer { window.isHidden = true }
        for isObserved in [true, false] {
            let m = Seen(), says = Says()
            window.rootViewController = isObserved ? UIHostingController(rootView: AnyView(Observed(m: m, says: says))) : UIHostingController(rootView: AnyView(States(m: m, says: says)))
            if isObserved { says.set = { a, b in if let a { m.x = a }; if let b { m.y = b } } }
            window.makeKeyAndVisible()
            window.layoutIfNeeded()
            try await Task.sleep(for: .milliseconds(50))
            for inside in [false, true] {
                func goes(_ way: @escaping () -> Void) async throws -> [String] {
                    says.set(0, 0)
                    try await Task.sleep(for: .milliseconds(50))
                    says.log = [:]
                    if inside { says.go = way; m.pokes += 1 } else { way() }
                    try await Task.sleep(for: .milliseconds(700))
                    return ["x", "y"].map { n in
                        let between = (says.log[n] ?? []).filter { $0 != 0 && $0 != 100 }
                        return between.isEmpty ? "jumps" : between.count > 24 ? "long" : between[0] < 50 ? "moves" : "moves on"
                    }
                }
                let name = "\(isObserved ? "observed" : "states")\(inside ? ", in a change" : "")", quick = Animation.linear(duration: 0.2), slow = Animation.linear(duration: 0.6)
                var all = try await goes { says.set(nil, 100); withAnimation(quick) { says.set(100, nil) } }
                XCTAssertEqual(all, ["moves", "jumps"], name)
                all = try await goes { withAnimation(quick) { says.set(100, nil) }; says.set(nil, 100) }
                XCTAssertEqual(all, ["moves", "jumps"], name)
                all = try await goes { withAnimation(quick) { says.set(100, nil) }; withAnimation(slow) { says.set(nil, 100) } }
                XCTAssertEqual(all, ["moves", "long"], name)
                all = try await goes { says.set(50, nil); withAnimation(quick) { says.set(100, nil) } }
                XCTAssertEqual(all, ["moves on", "jumps"], name)
            }
        }
    }

    /// Asks another animation where it would be, as one that an app makes can.
    private struct Asks: CustomAnimation {
        nonisolated(unsafe) static var all: [Double] = []
        let base: Animation
        func animate<V: VectorArithmetic>(value: V, time: TimeInterval, context: inout AnimationContext<V>) -> V? {
            if Self.all.isEmpty { Self.all = (0...18).map { i in (base.animate(value: value, time: Double(i) * 0.025, context: &context)?.magnitudeSquared.squareRoot() ?? -1) / value.magnitudeSquared.squareRoot() } }
            return nil
        }
    }
    private func along(_ a: Animation) -> [Double] {
        let say = Say(), w = window(Slides(say: say))
        Asks.all = []
        // Whoever wants to know of its end asks it how long it goes on.
        withAnimation(Animation(Asks(base: a))) { say.x = 1000 } completion: {}
        turn()
        w.isHidden = true
        return Asks.all.isEmpty ? [] : [2, 4, 8, 12, 18].map { Asks.all[$0] }
    }
    private func alike(_ a: [Double], _ b: [Double], _ line: UInt = #line) { XCTAssertEqual(a.count, b.count, line: line); for (x, y) in zip(a, b) { XCTAssertEqual(x, y, accuracy: 1e-5, line: line) } }
    private struct Up: KeyframeTrackContent { let to: CGFloat; var body: some KeyframeTrackContent<CGFloat> { LinearKeyframe(to, duration: 1); MoveKeyframe(0) } }
    private struct UpAndOn: Keyframes { typealias Value = CGFloat; var body: some Keyframes<CGFloat> { KeyframeTrack { Up(to: 10); LinearKeyframe(4, duration: 1) } } }
    private final class Goes: ObservableObject { @Published var on = false; @Published var row: Int? }
    private struct Went: View {
        let grouped: Bool
        @ObservedObject var say: Goes
        @ViewBuilder private var inner: some View {
            let v = HStack(spacing: 0) {
                Color(.sRGB, red: 1, green: 0, blue: 0).frame(width: 30, height: 30)
                if say.on { Color(.sRGB, red: 0, green: 1, blue: 0).frame(width: 30, height: 30).transition(.identity) }
            }.padding(10).background(Color(.sRGB, red: 1, green: 1, blue: 0))
            if grouped { v.geometryGroup() } else { v }
        }
        var body: some View {
            VStack {
                if say.on { Color.clear.frame(height: 300) }
                HStack { if say.on { Color.clear.frame(width: 200, height: 1) }; inner; Spacer(minLength: 0) }
                Spacer(minLength: 0)
            }
        }
    }
    /// By Apple's answer (ios-stage-1-groups): what is new is where it will be, in a group where that is now; and a ground that goes on under the top comes away from it on its way.
    func testWhatIsNewInAGroupComesWhereTheGroupIs() throws {
        func half(_ grouped: Bool) -> Pixels {
            Frame.stands = CACurrentMediaTime()
            let say = Goes(), w = UIWindow.ofThePhone()
            w.rootViewController = UIHostingController(rootView: Went(grouped: grouped, say: say))
            w.makeKeyAndVisible()
            w.layoutIfNeeded()
            withAnimation(.linear(duration: 4)) { say.on = true }
            w.layoutIfNeeded()
            Frame.stands! += 2
            let f = UIGraphicsImageRendererFormat()
            f.scale = 1
            defer { w.isHidden = true; Frame.stands = nil }
            return Pixels(UIGraphicsImageRenderer(bounds: w.bounds, format: f).image { _ in w.drawHierarchy(in: w.bounds, afterScreenUpdates: false) })
        }
        /// The first and the last point across of a colour, and its top
        func room(_ p: Pixels, _ c: [UInt8]) -> [Int] {
            var (x0, x1, y0) = (p.width, -1, p.height)
            for y in 0..<p.height { for x in 0..<p.width where p.at(CGFloat(x), CGFloat(y)) == c { (x0, x1, y0) = (min(x0, x), max(x1, x), min(y0, y)) } }
            return [x0, x1, y0]
        }
        let red: [UInt8] = [255, 0, 0, 255], green: [UInt8] = [0, 255, 0, 255], yellow: [UInt8] = [255, 255, 0, 255]
        let plain = half(false), group = half(true)
        let at = room(plain, red)
        for (a, b) in zip(room(group, red), at) { XCTAssertEqual(a, b, accuracy: 1) }
        XCTAssertEqual(room(plain, green)[0], 248, accuracy: 1)
        // On its way an edge lies between two points.
        XCTAssertEqual(room(group, green)[0], at[1] + 1, accuracy: 2)
        XCTAssertEqual(room(group, green)[2], at[2], accuracy: 1)
        XCTAssertEqual(room(group, yellow)[2], at[2] - 10, accuracy: 1)
        XCTAssertEqual(room(plain, yellow)[2], 185, accuracy: 2)
    }
    private struct Aims: View {
        @ObservedObject var say: Goes
        var body: some View { ScrollView { LazyVStack(spacing: 0) { ForEach(0..<100, id: \.self) { Text("Row \($0)").frame(height: 50) } }.scrollTargetLayout() }.scrollPosition(id: $say.row, anchor: .top) }
    }
    func testATransactionSaysWhereWhatIsScrolledToStands() async throws {
        func scroll(_ v: UIView) -> UIScrollView? { v as? UIScrollView ?? v.subviews.lazy.compactMap(scroll).first }
        let say = Goes(), w = window(Aims(say: say)), v = try XCTUnwrap(scroll(w))
        defer { w.isHidden = true }
        withTransaction(\.scrollTargetAnchor, .center) { say.row = 50 }
        await until { v.contentOffset.y > 0 }
        let room = v.bounds.height - v.adjustedContentInset.top - v.adjustedContentInset.bottom
        XCTAssertEqual(v.contentOffset.y + v.adjustedContentInset.top, 2525 - room / 2, accuracy: 0.5)
        say.row = 20
        await until { v.contentOffset.y < 1500 }
        XCTAssertEqual(v.contentOffset.y + v.adjustedContentInset.top, 1000, accuracy: 0.5)
    }
    func testKeyframesThatAnAppMakesATypeOf() {
        let t = KeyframeTimeline(initialValue: CGFloat(0)) { UpAndOn() }
        XCTAssertEqual(t.duration, 2)
        XCTAssertEqual([0.5, 0.9, 1.5, 2].map { t.value(time: $0) }, [5, 9, 2, 4])
    }
    func testALayerGetsACopyOfAnAnimation() throws {
        let one = CAKeyframeAnimation(keyPath: "opacity"), l = CALayer()
        (one.values, one.keyTimes, one.duration) = ([0, 1, 0], [0, 0.25, 1], 2)
        let two = try XCTUnwrap(one.copy() as? CAKeyframeAnimation)
        l.add(one, forKey: "fade")
        (one.duration, one.values) = (5, [1])
        for a in [two, try XCTUnwrap(l.animation(forKey: "fade") as? CAKeyframeAnimation)] {
            XCTAssertEqual(a.duration, 2)
            XCTAssertEqual(a.keyTimes, [0, 0.25, 1])
            XCTAssertEqual(a.values?.count, 3)
        }
    }
    func testSpringsGoInTheStepsOfApples() {
        alike(along(.default), [0.12770, 0.37076, 0.72128, 0.89004, 0.97423])
        alike(along(.bouncy), [0.14048, 0.43869, 0.88047, 1.03138, 1.02431])
        alike(along(.spring(response: 0.4, dampingFraction: 1.5)), [0.15263, 0.37136, 0.65145, 0.80719, 0.91910])
        alike(along(.interpolatingSpring(mass: 1, stiffness: 100, damping: 10, initialVelocity: 5)), [0.29308, 0.60705, 1.05907, 1.19098, 1.07672])
        alike(along(.linear(duration: 0.4).repeatCount(3)), [0.125, 0.25, 0.5, 0.75, 0.9375])
    }
    func testASpringSaysItsNumbers() {
        XCTAssertEqual(Spring(duration: 0.5, bounce: 0.3).settlingDuration, 1.0447130905, accuracy: 1e-6)
        XCTAssertEqual(Spring(duration: 0.5, bounce: 0).settlingDuration, 0.8, accuracy: 1e-6)
        XCTAssertEqual(Spring(duration: 0.5, bounce: -0.3).stiffness, 486.6319231, accuracy: 1e-4)
        XCTAssertEqual(Spring(duration: 0.5, bounce: -0.3).value(target: 1.0, initialVelocity: 2, time: 0.2), 0.5981788925, accuracy: 1e-8)
        XCTAssertEqual(UnitCurve.circularEaseInOut.value(at: 0.2), 0.0417424305, accuracy: 1e-8)
        XCTAssertEqual(UnitCurve.circularEaseInOut.inverse.value(at: UnitCurve.circularEaseInOut.value(at: 0.7)), 0.7, accuracy: 1e-8)
        let a = CASpringAnimation()
        XCTAssertEqual(a.settlingDuration, 1.4727003347, accuracy: 1e-6)
        a.damping = 60
        XCTAssertEqual(a.settlingDuration, 1, accuracy: 1e-6)
    }

    // MARK: Views on their way

    /// Glasses flow without names too, and each by itself when several come as one view; one that comes as another goes takes its place and its size. What fades them in their container does nothing.
    private struct Pours: View {
        @ObservedObject var say: Say
        let kind: Int
        func glass(_ w: CGFloat, _ h: CGFloat = 60) -> some View { Color.clear.frame(width: w, height: h).glassEffect() }
        var body: some View {
            ZStack {
                Color(white: 0.25)
                GlassEffectContainer(spacing: 30) {
                    switch kind {
                    case 0: HStack(spacing: 10) { glass(60); if !say.on { HStack(spacing: 10) { glass(60); glass(60) } } }
                    case 1: ZStack { if say.on { glass(60) } else { glass(200) } }
                    default: glass(60).opacity(say.on ? 1 : 0)
                    }
                }
            }
        }
    }
    func testGlassesFlowByThemselves() {
        func edges(_ w: UIWindow) -> (CGFloat, CGFloat) {
            let p = Pixels(UIGraphicsImageRenderer(size: w.bounds.size, format: .init(for: UITraitCollection(displayScale: 1))).image { _ in w.drawHierarchy(in: w.bounds, afterScreenUpdates: true) })
            let all = (0..<300).filter { p.at(CGFloat($0), 50)[0] > 114 }
            return (CGFloat(all.first ?? 0) - 150, CGFloat(all.last ?? 0) + 1 - 150)
        }
        for (kind, left, right) in [(0, -65.0, 35 + 18.0), (1, -65, 65), (2, -30, 30)] {
            let say = Say(), w = UIWindow(frame: CGRect(x: 0, y: 0, width: 300, height: 100)), c = UIHostingController(rootView: Pours(say: say, kind: kind))
            c.safeAreaRegions = []
            w.rootViewController = c
            w.isHidden = false
            Frame.stands = 1000
            w.layoutIfNeeded()
            XCTAssertEqual(edges(w).1, 30, accuracy: 1)
            withAnimation(.linear(duration: 1)) { say.on = false }
            turn()
            Frame.stands = 1000.5
            // Half way the last of three has three fifths of its size; one in the place of another is half way between both.
            XCTAssertEqual(edges(w).0, left, accuracy: 1, "\(kind)")
            XCTAssertEqual(edges(w).1, right, accuracy: 1, "\(kind)")
            Frame.stands = nil
        }
    }
    /// A glass with a name comes out of the nearest one, and into it goes one that was near. One that is far away is pale and a little larger.
    private struct Drops: View {
        @ObservedObject var say: Say
        let gap: CGFloat
        @Namespace var space
        var body: some View {
            ZStack {
                Color(white: 0.25)
                GlassEffectContainer(spacing: 30) { HStack(spacing: gap) {
                    Color.clear.frame(width: 70, height: 70).glassEffect().glassEffectID("a", in: space)
                    if !say.on { Color.clear.frame(width: 70, height: 70).glassEffect().glassEffectID("b", in: space) }
                } }
            }
        }
    }
    func testGlassComesOutOfGlass() {
        // Where the left and the right edge are, in pt from the middle of 300, by a row of px
        func edges(_ w: UIWindow) -> (CGFloat, CGFloat) {
            let p = Pixels(UIGraphicsImageRenderer(size: w.bounds.size, format: .init(for: UITraitCollection(displayScale: 1))).image { _ in w.drawHierarchy(in: w.bounds, afterScreenUpdates: true) })
            let all = (0..<300).filter { p.at(CGFloat($0), 50)[0] > 114 }
            return (CGFloat(all.first ?? 0) - 150, CGFloat(all.last ?? 0) + 1 - 150)
        }
        for gap in [10, 50] as [CGFloat] {
            let say = Say(), w = UIWindow.ofThePhone(CGRect(x: 0, y: 0, width: 300, height: 100)), c = UIHostingController(rootView: Drops(say: say, gap: gap))
            c.safeAreaRegions = []
            w.rootViewController = c
            w.isHidden = false
            Frame.stands = 1000
            w.layoutIfNeeded()
            let far = 35 + gap / 2
            XCTAssertEqual(edges(w).0, -35, accuracy: 1)
            withAnimation(.linear(duration: 1)) { say.on = false }
            turn()
            Frame.stands = 1000.75
            // At three quarters it has four fifths of its size, and is as far on its way from the middle of the other.
            XCTAssertEqual(edges(w).0, -35 - far * 0.75, accuracy: 1)
            XCTAssertEqual(edges(w).1, far * 0.75 + 35 * 0.8, accuracy: 1)
            Frame.stands = 1002
            XCTAssertEqual(edges(w).1, far + 35, accuracy: 1)
            withAnimation(.linear(duration: 1)) { say.on = true }
            turn()
            Frame.stands = 1002.25
            XCTAssertEqual(edges(w).1, gap == 10 ? far * 0.75 + 35 * 0.8 : -far * 0.75 + 35, accuracy: 1, "far from the other it is too pale to count")
            Frame.stands = 1004
            XCTAssertEqual(edges(w).1, 35, accuracy: 1)
            w.isHidden = true
        }
    }
    private final class Say: ObservableObject { @Published var x = 0.0; @Published var on = true }
    private struct Slides: View {
        @ObservedObject var say: Say
        var body: some View { Color.black.frame(width: 10, height: 10).offset(x: say.x).frame(width: 300, height: 20, alignment: .topLeading) }
    }
    private func window<V: View>(_ v: V) -> UIWindow {
        let w = UIWindow.ofThePhone(CGRect(x: 0, y: 0, width: 300, height: 20)), c = UIHostingController(rootView: v)
        c.view.backgroundColor = .white
        c.safeAreaRegions = []
        w.rootViewController = c
        w.isHidden = false
        w.layoutIfNeeded()
        return w
    }
    /// In the screen's own px: made smaller, an edge lies between two of them.
    private func seen(_ w: UIWindow) -> Pixels { Pixels(UIGraphicsImageRenderer(size: w.bounds.size, format: .init(for: UITraitCollection(displayScale: 3))).image { _ in w.drawHierarchy(in: w.bounds, afterScreenUpdates: true) }) }
    /// Where something dark begins on the line at the top.
    private func left(_ w: UIWindow) -> Int? { let p = seen(w); return (0..<300).first { p.at(Double($0) + 0.5, 5)[0] < 128 } }
    private func turn() { RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.01)) }

    func testAChangeGoesThereByAndByAndOneWithoutAnAnimationAtOnce() {
        let say = Say(), w = window(Slides(say: say))
        Frame.stands = 1000
        withAnimation(.linear(duration: 1)) { say.x = 100 }
        turn()
        Frame.stands = 1000.5
        XCTAssertEqual(left(w), 50)
        // What was still to go goes on, from where it is to be now.
        say.x = 200
        turn()
        XCTAssertEqual(left(w), 150)
        Frame.stands = 1000.75
        XCTAssertEqual(left(w), 175)
        Frame.stands = 1001.1
        XCTAssertEqual(left(w), 200)
        w.isHidden = true
    }
    /// An animation that has a closure is for what that makes of the view alone: the view itself changes as all around it does.
    func testAnAnimationWithABodyIsForWhatItsBodySays() {
        struct Parts: View {
            @ObservedObject var say: Say
            let own: Bool
            var body: some View {
                let bar = Color.black.frame(width: 20, height: 20).opacity(own ? say.x / 100 : 1), part = own ? 1 : say.x / 100
                Group {
                    if say.on { bar.animation(.linear(duration: 1)) { $0.opacity(part) } } else { bar.transaction { t in t.animation = .linear(duration: 2) } body: { view in view.animation(nil) { $0 }.opacity(part) } }
                }.frame(width: 300, height: 20, alignment: .topLeading)
            }
        }
        for (on, half) in [(true, 128), (false, 191)] {
            for own in [false, true] {
                let say = Say()
                say.on = on
                let w = window(Parts(say: say, own: own))
                Frame.stands = 1000
                XCTAssertEqual(seen(w).at(10, 5)[0], 255)
                say.x = 100
                turn()
                Frame.stands = 1000.5
                XCTAssertEqual(Int(seen(w).at(10, 5)[0]), own ? 0 : half, accuracy: 2, "\(on) \(own)")
                Frame.stands = 1003
                XCTAssertEqual(seen(w).at(10, 5)[0], 0)
                w.isHidden = true
            }
        }
    }
    /// Where a view is goes by what is said for the view itself, also where an offset around its animation moves it, and where a closure of that animation does.
    /// What `visualEffect` makes of it goes by what is said around that. All as Apple's simulator has it.
    func testAPlaceGoesAsIsSaidForWhatIsThere() {
        enum Kind: CaseIterable { case under, still, closure, group, grouped, effect }
        struct Row: View {
            @ObservedObject var say: Say
            let kind: Kind
            var body: some View {
                let bar = Color.black.frame(width: 20, height: 20), own = Animation.linear(duration: 1), x = say.x
                Group {
                    switch kind {
                    case .under: bar.animation(own, value: x).offset(x: x)
                    case .still: bar.animation(nil, value: x).offset(x: x)
                    case .closure: bar.animation(own) { $0.offset(x: x) }
                    case .group: bar.geometryGroup().animation(own, value: x).offset(x: x)
                    case .grouped: bar.animation(own, value: x).geometryGroup().offset(x: x)
                    case .effect: bar.animation(own, value: x).visualEffect { c, _ in c.offset(x: x) }
                    }
                }.frame(width: 300, height: 20, alignment: .topLeading)
            }
        }
        // After half a second, alone and in an animation of two seconds.
        for (kind, alone, around) in [(Kind.under, 50, 50), (.still, 100, 100), (.closure, 100, 25), (.group, 50, 50), (.grouped, 100, 25), (.effect, 100, 25)] {
            for inside in [false, true] {
                let say = Say(), w = window(Row(say: say, kind: kind))
                Frame.stands = 1000
                _ = seen(w)
                if inside { withAnimation(.linear(duration: 2)) { say.x = 100 } } else { say.x = 100 }
                turn()
                Frame.stands = 1000.5
                XCTAssertEqual(left(w), inside ? around : alone, "\(kind) \(inside)")
                Frame.stands = 1003
                XCTAssertEqual(left(w), 100)
                w.isHidden = true
            }
        }
    }
    func testWhatAClosureMakesOfAViewHasItsSize() {
        let size = UIHostingController(rootView: Color.black.frame(width: 10, height: 10).transaction { _ in } body: { $0.padding(20).animation(.default) { $0.padding(5) } }).sizeThatFits(in: CGSize(width: 300, height: 300))
        XCTAssertEqual(size, CGSize(width: 60, height: 60))
    }
    /// Digits that stay go as everything else does; new ones are where they are to be at once.
    func testDigitsThatRoll() throws {
        struct Count: View {
            @ObservedObject var say: Say
            var body: some View { Text(say.on ? "1" : "1234").font(.system(size: 16, weight: .black)).monospacedDigit().contentTransition(.numericText()).frame(width: 300, height: 20, alignment: .trailing) }
        }
        func columns(_ w: UIWindow) -> [Int] { let p = seen(w); return (200..<300).filter { x in (0..<20).contains { p.at(Double(x) + 0.5, Double($0) + 0.5)[0] < 128 } } }
        let say = Say(), w = window(Count(say: say))
        Frame.stands = 1000
        let old = try XCTUnwrap(columns(w).first)
        withAnimation(.linear(duration: 10)) { say.on = false }
        turn()
        Frame.stands = 1009
        let late = try XCTUnwrap(columns(w).first)
        Frame.stands = 1005
        let half = try XCTUnwrap(columns(w).first)
        Frame.stands = 1011
        let end = columns(w), first = try XCTUnwrap(end.first), second = try XCTUnwrap(end.first { $0 > first && !end.contains($0 - 1) })
        XCTAssertGreaterThan(old - first, 24)
        XCTAssertEqual(Double(late), Double(old) + 0.9 * Double(first - old), accuracy: 1)
        XCTAssertEqual(Double(half), Double(second), accuracy: 1, "the 2 stands left of the 1 for now")
        w.isHidden = true
    }
    func testANewCurveTakesOverLittleByLittle() {
        let say = Say(), w = window(Slides(say: say))
        Frame.stands = 1000
        withAnimation(.linear(duration: 1)) { say.x = 100 }
        turn()
        Frame.stands = 1000.5
        withAnimation(.linear(duration: 1)) { say.x = 0 }
        turn()
        XCTAssertEqual(left(w), 50)
        // The old one is at 75 by then, and a quarter of the way back from there is done.
        Frame.stands = 1000.75
        XCTAssertEqual(left(w), 56)
        w.isHidden = true
    }

    private struct Leaves: View {
        @ObservedObject var say: Say
        let gone: () -> Void
        var body: some View { ZStack(alignment: .topLeading) { if say.on { Color.black.frame(width: 100, height: 20).transition(.move(edge: .leading)).onDisappear(perform: gone) } }.frame(width: 300, height: 20, alignment: .topLeading) }
    }
    func testAViewThatIsGoneIsSeenUntilItIsAway() {
        var gone = false
        let say = Say(), w = window(Leaves(say: say) { gone = true })
        Frame.stands = 1000
        withAnimation(.linear(duration: 0.2)) { say.on = false }
        turn()
        Frame.stands = 1000.1
        let p = seen(w)
        XCTAssertEqual(p.at(45, 5)[0], 0)
        XCTAssertEqual(p.at(55, 5)[0], 255)
        XCTAssertFalse(gone)
        Frame.stands = nil
        RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.3))
        XCTAssertTrue(gone)
        XCTAssertNil(left(w))
        w.isHidden = true
    }

    private struct Leaves17<T: Transition>: View {
        @ObservedObject var say: Say
        let how: T
        var body: some View { ZStack(alignment: .topLeading) { if say.on { Color.black.frame(width: 100, height: 20).transition(how) } }.frame(width: 300, height: 20, alignment: .topLeading) }
    }
    /// Halfway out: how far the black goes from the left
    private func halfway(_ t: some Transition) -> [Int] {
        let say = Say(), w = window(Leaves17(say: say, how: t))
        Frame.stands = 1000
        withAnimation(.linear(duration: 0.2)) { say.on = false }
        turn()
        Frame.stands = 1000.1
        let p = seen(w)
        Frame.stands = nil
        w.isHidden = true
        return (0..<30).filter { p.at(CGFloat($0 * 10 + 5), 10)[0] < 100 }
    }
    func testTheTransitionsThatAreKindsOfTheirOwn() {
        XCTAssertEqual(halfway(.move(edge: .leading)), Array(0..<5))
        XCTAssertEqual(halfway(.slide), Array(5..<15))
        XCTAssertEqual(halfway(.offset(x: 40)), Array(2..<12))
        XCTAssertEqual(halfway(.scale(0.2)), Array(2..<8))
        XCTAssertEqual(halfway(.scale(0, anchor: .leading)), Array(0..<5))
        XCTAssertEqual(halfway(.scale(0, anchor: .leading).combined(with: .offset(x: 40))), Array(2..<7))
        XCTAssertEqual(halfway(.asymmetric(insertion: .slide, removal: .move(edge: .leading))), Array(0..<5))
    }

    // MARK: UIKit

    func testAnAnimatedViewCarriesItsAnimations() throws {
        let w = UIWindow.ofThePhone(CGRect(x: 0, y: 0, width: 300, height: 20)), v = UIView(frame: CGRect(x: 0, y: 0, width: 10, height: 10))
        w.backgroundColor = .white
        v.backgroundColor = .black
        w.addSubview(v)
        w.isHidden = false
        Frame.stands = 1000
        UIView.animate(withDuration: 1, delay: 0, options: .curveLinear) { v.center.x += 100; v.alpha = 0.9 }
        XCTAssertEqual(v.layer.animationKeys(), ["position", "opacity"])
        XCTAssertEqual(v.frame.minX, 100, "it is there already for whoever asks")
        Frame.stands = 1000.5
        XCTAssertEqual(left(w), 50)
        // Another one doesn't end the first: what both are short of adds up.
        UIView.animate(withDuration: 1, delay: 0, options: .curveLinear) { v.center.x += 100 }
        XCTAssertEqual(v.layer.animationKeys(), ["position", "opacity", "position-2"])
        XCTAssertEqual(left(w), 50)
        Frame.stands = 1000.75
        XCTAssertEqual(left(w), 100)
        w.isHidden = true
    }
    func testASpringOfUIKitIsAtRestWhenItsTimeIsOver() throws {
        let w = UIWindow.ofThePhone(CGRect(x: 0, y: 0, width: 300, height: 20)), v = UIView(frame: CGRect(x: 0, y: 0, width: 10, height: 10))
        w.addSubview(v)
        w.isHidden = false
        UIView.animate(withDuration: 1, delay: 0, usingSpringWithDamping: 0.7, initialSpringVelocity: 5) { v.center.x = 100 }
        let a = try XCTUnwrap(v.layer.animation(forKey: "position") as? CASpringAnimation)
        XCTAssertEqual(a.stiffness, 42.379578, accuracy: 1e-4)
        XCTAssertEqual(a.damping, 9.113944, accuracy: 1e-4)
        XCTAssertEqual(a.settlingDuration, 1.535840, accuracy: 1e-4)
        w.isHidden = true
    }
    func testAViewDissolvesIntoWhatItIsNow() {
        let w = UIWindow.ofThePhone(CGRect(x: 0, y: 0, width: 300, height: 20)), v = UIView(frame: CGRect(x: 0, y: 0, width: 100, height: 20))
        w.backgroundColor = .white
        v.backgroundColor = .black
        w.addSubview(v)
        w.isHidden = false
        Frame.stands = 1000
        UIView.transition(with: v, duration: 1, options: [.transitionCrossDissolve, .curveLinear]) { v.backgroundColor = .white }
        XCTAssertEqual(seen(w).at(50, 5)[0], 0)
        Frame.stands = 1000.5
        XCTAssertEqual(Double(seen(w).at(50, 5)[0]), 127, accuracy: 2)
        w.isHidden = true
    }
    /// A red view that turns blue, a quarter of the way on: what is seen near its left and its right edge, and beside it.
    private func quarter(_ go: (UIView) -> Void) -> [[Int]] {
        let w = UIWindow.ofThePhone(CGRect(x: 0, y: 0, width: 300, height: 100)), v = UIView(frame: CGRect(x: 100, y: 20, width: 100, height: 60))
        w.backgroundColor = .white
        v.backgroundColor = .red
        w.addSubview(v)
        w.isHidden = false
        Frame.stands = 1000
        go(v)
        v.backgroundColor = .blue
        Frame.stands = 1000.25
        defer { w.isHidden = true }
        let p = seen(w)
        return [110, 190, 210].map { p.at($0, 50).prefix(3).map(Int.init) }
    }
    func testALayerPushesAndRevealsAndMovesIn() {
        func pass(_ type: CATransitionType, _ from: CATransitionSubtype) -> [String] {
            quarter { let t = CATransition(); (t.type, t.subtype, t.duration, t.timingFunction) = (type, from, 1, CAMediaTimingFunction(name: .linear)); $0.layer.add(t, forKey: nil) }.map { $0.min()! > 250 ? "-" : $0[2] > $0[0] ? "new" : "old" }
        }
        XCTAssertEqual(pass(.push, .fromLeft), ["new", "old", "old"])
        XCTAssertEqual(pass(.moveIn, .fromLeft)[1...], ["old", "-"])
        XCTAssertEqual(pass(.reveal, .fromLeft), ["new", "old", "old"])
    }
    func testAViewTurnsOver() {
        // Its left side is as high as it was and its right one far; once it has turned, the new one's left side is the far one. Measured on a phone.
        let w = UIWindow.ofThePhone(CGRect(x: 0, y: 0, width: 300, height: 300)), v = UIView(frame: CGRect(x: 65, y: 40, width: 170, height: 220))
        w.backgroundColor = .white
        v.backgroundColor = UIColor(red: 1, green: 0, blue: 0, alpha: 1)
        w.addSubview(v)
        w.isHidden = false
        Frame.stands = 1000
        UIView.transition(with: v, duration: 1, options: [.transitionFlipFromLeft, .curveLinear]) { v.backgroundColor = UIColor(red: 0, green: 0, blue: 1, alpha: 1) }
        /// Its left and its right edge from its middle, how high it is there, and its colour.
        func plate(_ t: Double) -> [Int] {
            Frame.stands = 1000 + t
            let p = seen(w), on = (0..<300).filter { p.at(Double($0) + 0.5, 150.5)[1] < 128 }
            func high(_ x: Int) -> Int { (0..<300).filter { p.at(Double(x) + 0.5, Double($0) + 0.5)[1] < 128 }.count }
            let c = p.at(Double(on.first! + on.last!) / 2, 150.5)
            return [on.first! - 150, on.last! + 1 - 150, high(on.first!), high(on.last!), Int(c[0]), Int(c[2])]
        }
        for (t, apple) in [(0.25, [-60, 50, 220, 182, 159, 0]), (0.4, [-26, 20, 220, 172, 102, 0]), (0.6, [-21, 26, 172, 220, 0, 102]), (0.85, [-67, 76, 194, 220, 0, 198])] {
            XCTAssertLessThanOrEqual(zip(plate(t), apple).map { abs($0 - $1) }.max()!, 1, "\(t): \(plate(t))")
        }
        w.isHidden = true
    }
    func testAPageCurls() {
        let w = UIWindow.ofThePhone(CGRect(x: 0, y: 0, width: 300, height: 300)), v = UIView(frame: CGRect(x: 65, y: 40, width: 170, height: 220))
        w.backgroundColor = .white
        w.addSubview(v)
        w.isHidden = false
        /// What is seen at a place on the page: the red one, the blue one, the back of a page, or the ground.
        func at(_ t: Double, _ places: [(CGFloat, CGFloat)]) -> String {
            Frame.stands = 1000 + t
            let p = seen(w)
            return places.map { x, y in let c = p.at(65 + x, 40 + y).map(Int.init); return c[0] > 2 * max(c[2], 20) ? "r" : c[2] > 2 * max(c[0], 20) ? "b" : min(c[0], c[1], c[2]) > 240 ? "-" : "p" }.joined()
        }
        func goes(_ o: UIView.AnimationOptions) { Frame.stands = 1000; UIView.transition(with: v, duration: 1, options: [o, .curveLinear]) { v.backgroundColor = UIColor(red: 0, green: 0, blue: 1, alpha: 1) } }
        // The places are those of pictures of a phone: the lower left corner leaves the page, and at the end its back is seen.
        v.backgroundColor = UIColor(red: 1, green: 0, blue: 0, alpha: 1)
        goes(.transitionCurlUp)
        XCTAssertEqual(at(0.4, [(20, 205), (-1, 208), (150, 183), (150, 200), (85, 100)]), "rrrbr")
        XCTAssertEqual(at(0.6, [(-8, 167), (20, 155), (20, 185), (140, 118), (140, 140), (168, 40)]), "rrbrbb")
        XCTAssertEqual(at(0.85, [(10, 10), (60, 22), (100, 5), (150, 0), (85, 60), (85, 200)]), "rpprbb")
        XCTAssertEqual(at(1.01, [(10, 10), (160, 210), (-5, 100)]), "bb-")
        // And the way back with the new one
        v.layer.removeAllAnimations()
        v.backgroundColor = UIColor(red: 1, green: 0, blue: 0, alpha: 1)
        goes(.transitionCurlDown)
        XCTAssertEqual(at(0.15, [(10, 10), (60, 22), (100, 5), (150, 0), (85, 60), (85, 200)]), "bppbrr")
        XCTAssertEqual(at(0.6, [(20, 205), (-1, 208), (150, 183), (150, 200), (85, 100)]), "bbbrb")
        w.isHidden = true
    }
    func testAScreenComesByTurningOver() {
        let w = UIWindow.ofThePhone(UIScreen.main.bounds), a = UIViewController(), b = UIViewController()
        (a.view.backgroundColor, b.view.backgroundColor) = (UIColor(red: 1, green: 0, blue: 0, alpha: 1), UIColor(red: 0, green: 0, blue: 1, alpha: 1))
        (b.modalPresentationStyle, b.modalTransitionStyle) = (.fullScreen, .flipHorizontal)
        w.rootViewController = a
        w.isHidden = false
        turn()
        /// Whether red or blue is seen at its left edge, in its middle and at its right one.
        func row() -> String { let p = Pixels(UIScreen.main.picture()); return [2, 200, 400].map { x in let c = p.at(x, 430); return c[1] > 20 || c[0] < 20 && c[2] < 20 ? "-" : c[0] > c[2] ? "a" : "b" }.joined() }
        func goes(_ go: () -> Void) -> [String] {
            Frame.stands = 1000
            go()
            turn()
            defer { Frame.stands = nil; RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.85)) }
            return [0.01, 0.25, 0.5, 0.74].map { Frame.stands = 1000 + $0; return row() }
        }
        var over = 0
        XCTAssertEqual(goes { a.present(b, animated: true) { over += 1 } }, ["aaa", "-a-", "-b-", "bbb"])
        XCTAssertEqual([over, a.view.window == nil ? 1 : 0], [1, 1])
        XCTAssertEqual(row(), "bbb")
        XCTAssertEqual(goes { a.dismiss(animated: true) { over += 1 } }, ["bbb", "-b-", "-a-", "aaa"])
        XCTAssertEqual([over, b.view.window == nil ? 1 : 0, b.view.layer.away ? 1 : 0], [2, 1, 0])
        XCTAssertEqual(row(), "aaa")
        w.isHidden = true
    }
    func testATransitionGoesFromWhatWasSeenLast() {
        // It is added once all is another already.
        let w = UIWindow.ofThePhone(CGRect(x: 0, y: 0, width: 300, height: 100)), v = UIView(frame: CGRect(x: 100, y: 20, width: 100, height: 60)), l = UILabel(frame: CGRect(x: 0, y: 0, width: 50, height: 60))
        w.backgroundColor = .white
        let old = UIView(frame: v.bounds)
        old.backgroundColor = .red
        old.addSubview(l)
        (l.text, l.font, l.textColor) = ("III", .boldSystemFont(ofSize: 40), .black)
        v.addSubview(old)
        w.addSubview(v)
        w.isHidden = false
        for _ in 0..<20 where old.layer.needsLayout() || w.layer.needsLayout() { turn() }
        turn()
        Frame.stands = 1000
        l.text = ""
        old.backgroundColor = .green
        old.removeFromSuperview()
        let new = UIView(frame: v.bounds)
        new.backgroundColor = .blue
        v.addSubview(new)
        let t = CATransition()
        (t.type, t.subtype, t.duration, t.timingFunction) = (.reveal, .fromLeft, 1, CAMediaTimingFunction(name: .linear))
        v.layer.add(t, forKey: nil)
        XCTAssertEqual(v.subviews, [new])
        XCTAssertEqual(l.text, "")
        XCTAssertEqual(old.backgroundColor, .green)
        XCTAssertNil(old.layer.superlayer)
        Frame.stands = 1000.25
        let p = seen(w)
        // The words, the red that was there, and the blue that comes from under it
        XCTAssertEqual([(125..<175).map { p.at(Double($0) + 0.5, 50.5) }.min { $0[0] < $1[0] }!, p.at(190, 50), p.at(110, 50)].map { $0.prefix(3).map { $0 > 128 ? 1 : 0 } }, [[0, 0, 0], [1, 0, 0], [0, 0, 1]], "\([130, 190, 110].map { p.at($0, 50) })")
        w.isHidden = true
    }

    /// Where Apple's simulator has something that goes 100 points with one spring, and is sent back with another before it is there.
    private struct Turns: CustomAnimation {
        nonisolated(unsafe) static var all: [Double] = []
        let over: Double
        func animate<V: VectorArithmetic>(value: V, time: TimeInterval, context: inout AnimationContext<V>) -> V? {
            guard Self.all.isEmpty else { return nil }
            func x(_ v: V?) -> Double { (v?.magnitudeSquared.squareRoot() ?? -1) / value.magnitudeSquared.squareRoot() * 100 }
            let went = Animation.spring(response: 0.5, dampingFraction: 0.7), back = Animation.spring(response: 1, dampingFraction: 0.5, blendDuration: over)
            Self.all = [x(went.animate(value: value, time: 39.999 / 300, context: &context))]
            _ = went.animate(value: value, time: 40.999 / 300, context: &context)
            guard back.shouldMerge(previous: went, value: value, time: 40.999 / 300, context: &context) else { return nil }
            Self.all += [9, 14, 20, 25, 30, 35, 40].map { x(back.animate(value: .zero, time: (40.999 + $0) / 300, context: &context)) }
            return nil
        }
    }
    func testASpringTakesOverFromAnother() {
        for (over, all, most) in [(0.0, [74.248, 79.124, 83.241, 85.337, 86.326, 86.308, 85.386], 0.001), (0.5, [69.668, 69.232, 65.442, 60.322, 54.043, 47.098, 39.882], 0.1), (2, [69.538, 68.928, 64.768, 59.194, 52.335, 44.717, 36.79], 0.1)] {
            let say = Say(), w = window(Slides(say: say))
            Turns.all = []
            withAnimation(Animation(Turns(over: over))) { say.x = 1000 } completion: {}
            turn()
            w.isHidden = true
            XCTAssertEqual(Turns.all.count, all.count + 1)
            for (at, x) in zip(Turns.all, [60.176] + all) { XCTAssertEqual(at, x, accuracy: most) }
        }
    }
    func testWhereWhatIsScrolledIsOnItsWay() {
        let w = UIWindow(frame: CGRect(x: 0, y: 0, width: 100, height: 180))
        w.isHidden = false
        defer { w.isHidden = true }
        func look(_ c: ScrollTransitionConfiguration) -> Pixels {
            let own = UIHostingController(rootView: ScrollView { VStack(spacing: 0) { ForEach(0..<4) { _ in Color.red.frame(height: 100).scrollTransition(c) { v, p in v.opacity(p.isIdentity ? 1 : 0) } } } }.frame(width: 100, height: 180).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading).ignoresSafeArea())
            w.rootViewController = own
            w.layoutIfNeeded()
            return Pixels(UIGraphicsImageRenderer(bounds: w.bounds).image { _ in w.drawHierarchy(in: w.bounds, afterScreenUpdates: true) })
        }
        func isRed(_ p: Pixels, _ y: CGFloat) -> Bool { let c = p.at(50, y); return c[0] > 200 && c[1] < 120 }
        // Of the second one four fifths are in sight: enough for one that goes by time, and not for one that goes with the finger.
        let (timed, held, never) = (look(.animated), look(.interactive), look(.interactive.threshold(.hidden)))
        XCTAssertEqual([isRed(timed, 50), isRed(timed, 150)], [true, true])
        XCTAssertTrue(isRed(held, 50))
        XCTAssertEqual(timed.at(50, 50)[1], timed.at(50, 150)[1])
        XCTAssertGreaterThan(held.at(50, 150)[1], held.at(50, 50)[1])
        // What has to be in by nothing is never in.
        XCTAssertEqual([isRed(never, 50), isRed(never, 150)], [false, false])
    }
}
