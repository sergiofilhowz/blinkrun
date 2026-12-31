import SwiftUI
import UIKit

/// How things move, in numbers, to be laid beside those of Apple's simulator: what UIKit puts on a layer for its animations, and where SwiftUI's are at a time.
enum Motions {
    nonisolated(unsafe) static var out: [String: Any] = [:]
    static func save() {
        let folder = URL(fileURLWithPath: ProcessInfo.processInfo.environment["MEASURE"] ?? NSTemporaryDirectory())
        try! JSONSerialization.data(withJSONObject: out, options: [.sortedKeys]).write(to: folder.appendingPathComponent("motions.json"))
    }
    static let bases: [(String, Animation)] = [
        ("default", .default), ("linear", .linear), ("easeIn", .easeIn), ("easeOut", .easeOut), ("easeInOut", .easeInOut), ("easeInOut 1", .easeInOut(duration: 1)), ("curve", .timingCurve(0.2, 0.8, 0.1, 1, duration: 0.5)),
        ("spring", .spring), ("spring()", .spring()), ("spring response .55 .825", .spring(response: 0.55, dampingFraction: 0.825)), ("spring response .4 .5", .spring(response: 0.4, dampingFraction: 0.5)), ("spring response .4 1.5", .spring(response: 0.4, dampingFraction: 1.5)),
        ("spring .6 .2", .spring(duration: 0.6, bounce: 0.2)), ("spring .6 -.3", .spring(duration: 0.6, bounce: -0.3)),
        ("smooth", .smooth), ("snappy", .snappy), ("bouncy", .bouncy), ("interactive", .interactiveSpring), ("interactive()", .interactiveSpring()), ("interpolating", .interpolatingSpring(stiffness: 100, damping: 10)), ("interpolating v", .interpolatingSpring(mass: 1, stiffness: 100, damping: 10, initialVelocity: 5)),
        ("delay", .linear(duration: 0.4).delay(0.3)), ("speed", .linear(duration: 0.4).speed(2)), ("again", .linear(duration: 0.4).repeatCount(3)), ("again on", .linear(duration: 0.4).repeatCount(3, autoreverses: false)), ("again 2", .linear(duration: 0.4).repeatCount(2)),
        ("delay again", .linear(duration: 0.4).delay(0.2).repeatCount(3)), ("again delay", .linear(duration: 0.4).repeatCount(3).delay(0.2)), ("forever", .linear(duration: 0.4).repeatForever()), ("spring again", .spring(duration: 0.4).repeatCount(2)), ("flat", .interpolatingSpring(mass: 1, stiffness: 0.01, damping: 100, initialVelocity: 35)),
    ]
    struct Probe: CustomAnimation {
        let name: String, base: Animation
        func animate<V: VectorArithmetic>(value: V, time: TimeInterval, context: inout AnimationContext<V>) -> V? {
            guard Motions.out["swiftui " + name] == nil else { return nil }
            let whole = value.magnitudeSquared.squareRoot()
            var all: [Any] = []
            for i in 0...80 { all.append(base.animate(value: value, time: Double(i) * 0.025, context: &context).map { ($0.magnitudeSquared.squareRoot() / whole * 1e5).rounded() / 1e5 } ?? NSNull()) }
            Motions.out["swiftui " + name] = all
            return nil
        }
    }
    /// Where a value is along its keyframes, every 60th of a second.
    static func keyframes() {
        func line(_ name: String, _ t: KeyframeTimeline<Double>) { out["keys " + name] = [t.duration] + (0...120).map { t.value(time: Double($0) / 60) } }
        line("lines", KeyframeTimeline(initialValue: 10.0) { KeyframeTrack(\.self) { LinearKeyframe(50.0, duration: 0.3); LinearKeyframe(20.0, duration: 0.5, timingCurve: .easeIn); MoveKeyframe(70.0); LinearKeyframe(60.0, duration: 0.2) } })
        line("cubics", KeyframeTimeline(initialValue: 0.0) { KeyframeTrack(\.self) { CubicKeyframe(100.0, duration: 0.5); CubicKeyframe(40.0, duration: 0.25); CubicKeyframe(60.0, duration: 0.75) } })
        line("cubic", KeyframeTimeline(initialValue: 0.0) { KeyframeTrack(\.self) { CubicKeyframe(100.0, duration: 0.5) } })
        line("cubic pushed", KeyframeTimeline(initialValue: 0.0) { KeyframeTrack(\.self) { CubicKeyframe(100.0, duration: 0.5, startVelocity: 300.0, endVelocity: -100.0) } })
        line("cubic after a line", KeyframeTimeline(initialValue: 0.0) { KeyframeTrack(\.self) { LinearKeyframe(50.0, duration: 0.5); CubicKeyframe(100.0, duration: 0.5); LinearKeyframe(0.0, duration: 0.5) } })
        line("springs", KeyframeTimeline(initialValue: 0.0) { KeyframeTrack(\.self) { SpringKeyframe(100.0, duration: 0.4, spring: .bouncy); SpringKeyframe(0.0, spring: .smooth) } })
        line("spring after a line", KeyframeTimeline(initialValue: 0.0) { KeyframeTrack(\.self) { LinearKeyframe(50.0, duration: 0.25); SpringKeyframe(100.0, duration: 0.5); CubicKeyframe(0.0, duration: 0.5) } })
        line("spring pushed", KeyframeTimeline(initialValue: 0.0) { KeyframeTrack(\.self) { SpringKeyframe(100.0, duration: 0.5, spring: .bouncy, startVelocity: 500.0) } })
    }
    static func say(_ a: CAAnimation) -> [String: Any] {
        var d: [String: Any] = ["class": "\(type(of: a))", "duration": a.duration, "begin": a.beginTime, "fill": a.fillMode.rawValue, "repeat": Double(a.repeatCount), "back": a.autoreverses]
        if let f = a.timingFunction { var c: [Double] = []; for i in 1...2 { var p: [Float] = [0, 0]; f.getControlPoint(at: i, values: &p); c += p.map(Double.init) }; d["timing"] = c }
        if let p = a as? CAPropertyAnimation { d["path"] = p.keyPath; d["additive"] = p.isAdditive }
        if let b = a as? CABasicAnimation { d["from"] = "\(b.fromValue ?? "-")"; d["to"] = "\(b.toValue ?? "-")"; d["by"] = "\(b.byValue ?? "-")" }
        if let s = a as? CASpringAnimation { d["mass"] = Double(s.mass); d["stiffness"] = Double(s.stiffness); d["damping"] = Double(s.damping); d["velocity"] = Double(s.initialVelocity); d["settling"] = s.settlingDuration }
        if let g = a as? CAAnimationGroup { d["group"] = (g.animations ?? []).map(say) }
        return d
    }
    static func uikit(in w: UIView) {
        func on(_ name: String, _ go: (UIView) -> Void) {
            let v = UIView(frame: CGRect(x: 10, y: 10, width: 50, height: 50))
            v.backgroundColor = .red
            w.addSubview(v)
            go(v)
            out["uikit " + name] = (v.layer.animationKeys() ?? []).map { k in ["key": k, "is": say(v.layer.animation(forKey: k)!)] }
        }
        func all(_ v: UIView) { v.frame = CGRect(x: 100, y: 200, width: 80, height: 90); v.alpha = 0.5; v.backgroundColor = .blue; v.transform = CGAffineTransform(rotationAngle: 1); v.layer.cornerRadius = 9 }
        on("plain") { v in UIView.animate(withDuration: 0.4) { all(v) } }
        on("delay") { v in UIView.animate(withDuration: 0.4, delay: 0.3, options: []) { v.alpha = 0 } }
        for (n, o) in [("in", UIView.AnimationOptions.curveEaseIn), ("out", .curveEaseOut), ("linear", .curveLinear), ("repeat", [.repeat, .autoreverse]), ("current", .beginFromCurrentState)] { on(n) { v in UIView.animate(withDuration: 0.4, delay: 0, options: o) { v.alpha = 0; v.center.x = 300 } } }
        for (d, z, v0) in [(0.5, 0.5, 0.0), (0.5, 0.8, 0), (0.5, 1, 0), (0.3, 0.7, 0), (1, 0.7, 0), (1, 0.7, 5), (1, 0.1, 0), (1, 1, 3)] { on("spring \(d) \(z) \(v0)") { v in UIView.animate(withDuration: d, delay: 0, usingSpringWithDamping: z, initialSpringVelocity: v0) { v.center.x = 300 } } }
        on("twice") { v in UIView.animate(withDuration: 0.4) { v.center.x = 300 }; UIView.animate(withDuration: 0.4) { v.center.x = 100 } }
        on("hidden") { v in UIView.animate(withDuration: 0.4) { v.isHidden = true } }
        let l = CAShapeLayer()
        l.frame = CGRect(x: 0, y: 0, width: 50, height: 50)
        w.layer.addSublayer(l)
        CATransaction.flush()
        for k in ["position", "bounds", "opacity", "transform", "backgroundColor", "cornerRadius", "hidden", "contents", "path", "strokeEnd", "fillColor", "strokeColor", "lineWidth", "shadowOpacity", "shadowPath", "shadowRadius", "borderWidth", "zPosition", "anchorPoint", "sublayers", "onOrderIn", "contentsRect", "masksToBounds", "sublayerTransform", "mask", "maskedCorners"] { out["action " + k] = l.action(forKey: k).map { ($0 as? CAAnimation).map(say) ?? ["class": "\(type(of: $0))"] } ?? "none" }
        l.position.x = 200
        out["implicit"] = (l.animationKeys() ?? []).map { k in ["key": k, "is": say(l.animation(forKey: k)!)] }
        for (m, k, c, v) in [(1.0, 100.0, 10.0, 0.0), (1, 100, 5, 0), (1, 100, 20, 0), (1, 100, 60, 0), (2, 100, 60, 0), (1, 300, 30, 0), (1, 100, 10, 5), (1, 100, 10, -5), (2, 50, 3, 0)] { let a = CASpringAnimation(); (a.mass, a.stiffness, a.damping, a.initialVelocity) = (m, k, c, v); out["settling \(m) \(k) \(c) \(v)"] = a.settlingDuration }
        for (d, b) in [(0.5, 0.0), (0.5, 0.15), (0.5, 0.3), (0.5, -0.3), (1, 0.5)] { let s = Spring(duration: d, bounce: b); out["settling spring \(d) \(b)"] = [s.settlingDuration, s.stiffness, s.damping, s.mass, s.response, s.dampingRatio, s.value(target: 1.0, initialVelocity: 2, time: 0.2)] }
        for i in 1...9 { out["curve \(i)"] = [UnitCurve.easeInOut.value(at: Double(i) / 10), UnitCurve.circularEaseIn.value(at: Double(i) / 10), UnitCurve.circularEaseOut.value(at: Double(i) / 10), UnitCurve.circularEaseInOut.value(at: Double(i) / 10)] }
    }
}
/// Hears of each value that it is given on its way.
struct Heard: View, Animatable {
    var v: Double
    let say: (Double) -> Void
    var animatableData: Double { get { v } set { v = newValue } }
    var body: some View { let _ = say(v); Color.green.frame(width: 10, height: 10).offset(x: v) }
}
/// Three values one after the other, or a line through keyframes: when the next one is asked for, and what is seen of it.
struct Phased: View {
    let kind: String, trigger: Int
    let say: (Double) -> Void
    private let phases: [Double] = [0, 100, 50]
    private func way(_ p: Double) -> Animation? { p == 100 ? .linear(duration: 0.5) : p == 50 ? .easeInOut(duration: 0.3) : nil }
    private func dot(_ p: Double) -> some View { let _ = say(p); return Color.green.frame(width: 10, height: 10).offset(x: p) }
    private func track(_ v: Double) -> some Keyframes<Double> { KeyframeTrack(\Double.self) { LinearKeyframe(100.0, duration: 0.5); LinearKeyframe(50.0, duration: 0.5) } }
    var body: some View {
        switch kind {
        case "phases": Color.clear.phaseAnimator(phases) { (_, p: Double) in dot(p) }
        case "phases ease": Color.clear.phaseAnimator(phases, content: { (_, p: Double) in dot(p) }, animation: way)
        case "phases triggered": Color.clear.phaseAnimator(phases, trigger: trigger, content: { (_, p: Double) in dot(p) }, animation: way)
        case "keyframed": Color.clear.keyframeAnimator(initialValue: 0.0, content: { (_, v: Double) in dot(v) }, keyframes: track)
        case "keyframed triggered": Color.clear.keyframeAnimator(initialValue: 0.0, trigger: trigger, content: { (_, v: Double) in dot(v) }, keyframes: track)
        default: Color.clear
        }
    }
}
/// Moves something once for each of the animations, and writes what was seen of them.
struct MotionsScreen: View {
    @State private var x = 0.0
    @State private var y = 0.0
    @State private var show = 0
    @State private var heard: [[Double]] = []
    @State private var from = Date()
    private final class Ears { var all: [[Double]] = [], from = Date() }
    @State private var ears = Ears()
    @State private var kind = ""
    @State private var trigger = 0
    /// What becomes of an animation when another change comes while it goes.
    private func twice(_ name: String, _ a: Animation?, _ b: Animation?, to: Double, after: Double) async {
        var t = Transaction(); t.disablesAnimations = true
        withTransaction(t) { y = 0; show += 1 }
        try? await Task.sleep(for: .seconds(0.2))
        (ears.all, ears.from) = ([], Date())
        let ears = ears
        withAnimation(a) { y = 100 }
        try? await Task.sleep(for: .seconds(after))
        ears.all.append([-1, Date().timeIntervalSince(ears.from), to])
        if let b { withAnimation(b) { y = to } } else { y = to }
        try? await Task.sleep(for: .seconds(1.6))
        Motions.out["twice " + name] = ears.all
        Motions.save()
    }
    var body: some View {
        VStack { Color.red.frame(width: 50, height: 50).offset(x: x); Heard(v: y) { [ears] v in ears.all.append([Date().timeIntervalSince(ears.from), v]) }.id(show); Phased(kind: kind, trigger: trigger) { [ears] v in ears.all.append([Date().timeIntervalSince(ears.from), v]) }.frame(width: 50, height: 50) }.task {
            for (n, b) in Motions.bases {
                withAnimation(Animation(Motions.Probe(name: n, base: b))) { x = x == 0 ? 100 : 0 }
                try? await Task.sleep(for: .seconds(0.15))
            }
            Motions.save()
            Motions.keyframes()
            Motions.save()
            for name in ["phases", "phases ease", "phases triggered", "keyframed", "keyframed triggered"] {
                let ears = ears
                (ears.all, ears.from) = ([], Date())
                kind = name
                if name.hasSuffix("triggered") { try? await Task.sleep(for: .seconds(0.3)); ears.all.append([-1, Date().timeIntervalSince(ears.from), 0]); trigger += 1 }
                try? await Task.sleep(for: .seconds(4))
                Motions.out[name] = ears.all
                Motions.save()
            }
            kind = ""
            let line = Animation.linear(duration: 1), swing = Animation.spring(duration: 0.8, bounce: 0.3)
            await twice("linear linear back", line, line, to: 0, after: 0.5)
            await twice("linear linear on", line, line, to: 200, after: 0.5)
            await twice("ease spring", .easeInOut(duration: 1), swing, to: 0, after: 0.5)
            await twice("spring spring", swing, swing, to: 0, after: 0.3)
            await twice("spring other", swing, .spring(duration: 0.3, bounce: 0), to: 0, after: 0.3)
            await twice("spring ease", swing, .easeInOut(duration: 0.5), to: 0, after: 0.3)
            await twice("forever linear", .linear(duration: 0.4).repeatForever(), line, to: 0, after: 0.7)
            await twice("forever default", .linear(duration: 0.4).repeatForever(), .default, to: 100.5, after: 0.7)
            await twice("linear none", line, nil, to: 200, after: 0.5)
            await twice("forever none", .linear(duration: 0.4).repeatForever(), nil, to: 50, after: 0.7)
            await twice("inter inter", .interpolatingSpring(stiffness: 100, damping: 10), .interpolatingSpring(stiffness: 100, damping: 10), to: 0, after: 0.2)
            await twice("ease spring late", .easeInOut(duration: 1), swing.delay(0.2), to: 0, after: 0.5)
            await twice("spring spring late", swing, swing.delay(0.2), to: 0, after: 0.3)
            await twice("spring twice", swing, .spring(duration: 0.8, bounce: 0.3).speed(2), to: 0, after: 0.3)
            for (n, c) in [("red", Color.Resolved(red: 1, green: 0, blue: 0)), ("green", Color.Resolved(red: 0, green: 1, blue: 0)), ("grey", Color.Resolved(red: 0.5, green: 0.5, blue: 0.5)), ("half", Color.Resolved(red: 0.2, green: 0.4, blue: 0.6, opacity: 0.5))] { Motions.out["colour " + n] = "\(c.animatableData)" }
            Motions.out["angle"] = "\(Angle.degrees(90).animatableData)"; Motions.out["point"] = "\(UnitPoint.bottomTrailing.animatableData)"; Motions.out["size"] = "\(CGSize(width: 3, height: 4).animatableData)"
            let w = UIApplication.shared.connectedScenes.compactMap { ($0 as? UIWindowScene)?.windows.first }.first ?? { let w = UIWindow(frame: UIScreen.main.bounds); w.isHidden = false; return w }()
            Motions.uikit(in: w)
            Motions.save()
        }
    }
}
