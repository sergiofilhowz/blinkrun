#if !BLINKRUN_IOS
import SwiftUI
import UIKit

/// How things move on Apple's simulator, in numbers: what UIKit puts on a layer for its animations, and where SwiftUI's are at a time.
enum Motions {
    nonisolated(unsafe) static var out: [String: Any] = [:]
    static let bases: [(String, Animation)] = [
        ("default", .default), ("linear", .linear), ("easeIn", .easeIn), ("easeOut", .easeOut), ("easeInOut", .easeInOut), ("easeInOut 1", .easeInOut(duration: 1)), ("curve", .timingCurve(0.2, 0.8, 0.1, 1, duration: 0.5)),
        ("spring", .spring), ("spring()", .spring()), ("spring response .55 .825", .spring(response: 0.55, dampingFraction: 0.825)), ("spring response .4 .5", .spring(response: 0.4, dampingFraction: 0.5)), ("spring response .4 1.5", .spring(response: 0.4, dampingFraction: 1.5)),
        ("spring .6 .2", .spring(duration: 0.6, bounce: 0.2)), ("spring .6 -.3", .spring(duration: 0.6, bounce: -0.3)),
        ("smooth", .smooth), ("snappy", .snappy), ("bouncy", .bouncy), ("interactive", .interactiveSpring), ("interactive()", .interactiveSpring()), ("interpolating", .interpolatingSpring(stiffness: 100, damping: 10)), ("interpolating v", .interpolatingSpring(mass: 1, stiffness: 100, damping: 10, initialVelocity: 5)),
        ("delay", .linear(duration: 0.4).delay(0.3)), ("speed", .linear(duration: 0.4).speed(2)), ("again", .linear(duration: 0.4).repeatCount(3)), ("again on", .linear(duration: 0.4).repeatCount(3, autoreverses: false)), ("again 2", .linear(duration: 0.4).repeatCount(2)),
        ("delay again", .linear(duration: 0.4).delay(0.2).repeatCount(3)), ("again delay", .linear(duration: 0.4).repeatCount(3).delay(0.2)), ("forever", .linear(duration: 0.4).repeatForever()), ("spring again", .spring(duration: 0.4).repeatCount(2)),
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
    static func say(_ a: CAAnimation) -> [String: Any] {
        var d: [String: Any] = ["class": "\(type(of: a))", "duration": a.duration, "begin": a.beginTime, "fill": a.fillMode.rawValue, "repeat": a.repeatCount, "back": a.autoreverses]
        if let f = a.timingFunction { var c: [Float] = []; for i in 1...2 { var p: [Float] = [0, 0]; f.getControlPoint(at: i, values: &p); c += p }; d["timing"] = c }
        if let p = a as? CAPropertyAnimation { d["path"] = p.keyPath; d["additive"] = p.isAdditive }
        if let b = a as? CABasicAnimation { d["from"] = "\(b.fromValue ?? "-")"; d["to"] = "\(b.toValue ?? "-")"; d["by"] = "\(b.byValue ?? "-")" }
        if let s = a as? CASpringAnimation { d["mass"] = s.mass; d["stiffness"] = s.stiffness; d["damping"] = s.damping; d["velocity"] = s.initialVelocity; d["settling"] = s.settlingDuration }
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
/// Moves something once for each of the animations, and writes what was seen of them.
struct MotionsScreen: View {
    @State private var x = 0.0
    var body: some View {
        Color.red.frame(width: 50, height: 50).offset(x: x).task {
            for (n, b) in Motions.bases {
                withAnimation(Animation(Motions.Probe(name: n, base: b))) { x = x == 0 ? 100 : 0 }
                try? await Task.sleep(for: .seconds(0.15))
            }
            let w = UIApplication.shared.connectedScenes.compactMap { ($0 as? UIWindowScene)?.windows.first }.first!
            Motions.uikit(in: w)
            Measures.save("motions", Motions.out)
        }
    }
}
#endif
