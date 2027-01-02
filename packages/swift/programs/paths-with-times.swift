// Where a movement along a path is whose times are fewer than its points, or end before it does
import UIKit
@MainActor func pathsWithTimes() {
    let p = CGMutablePath(); p.move(to: .zero); p.addLine(to: CGPoint(x: 100, y: 0)); p.addLine(to: CGPoint(x: 100, y: 100)); p.closeSubpath()
    func at(_ name: String, _ times: [NSNumber]?, _ mode: CAAnimationCalculationMode, _ path: CGPath) {
        let l = CALayer(), w = UIWindow(frame: CGRect(x: 0, y: 0, width: 100, height: 100)); w.windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene; w.layer.addSublayer(l); w.isHidden = false; l.speed = 0
        let a = CAKeyframeAnimation(keyPath: "position"); a.path = path; a.keyTimes = times; a.calculationMode = mode; a.duration = 10; a.beginTime = -1e-9; a.fillMode = .both; a.isRemovedOnCompletion = false
        l.add(a, forKey: "a")
        print(name, [0, 1, 2.5, 4, 5, 6, 8, 9.9, 10, 11].map { t in l.timeOffset = t; CATransaction.flush(); let p = l.presentation()!.position; return String(format: "%.0f %.0f", p.x, p.y) })
    }
    let open = CGMutablePath(); open.move(to: .zero); open.addLine(to: CGPoint(x: 100, y: 0)); open.addLine(to: CGPoint(x: 100, y: 100))
    for (n, p) in [("open", open), ("closed", p)] {
        at(n, nil, .linear, p); at(n + " 3", [0, 0.3, 0.6], .linear, p); at(n + " later", [0.2, 0.3, 0.6], .linear, p); at(n + " 4", [0, 0.3, 0.6, 0.8], .linear, p)
        at(n + " discrete", nil, .discrete, p); at(n + " discrete 3", [0, 0.3, 0.6], .discrete, p); at(n + " discrete 4", [0, 0.3, 0.6, 1], .discrete, p); at(n + " discrete 5", [0, 0.3, 0.6, 0.8, 1], .discrete, p)
        at(n + " paced", nil, .paced, p); at(n + " 2", [0, 1], .linear, p)
    }
}
await pathsWithTimes()
