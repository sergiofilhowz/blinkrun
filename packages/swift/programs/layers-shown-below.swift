// What a layer shows has in it what those below it show, also where only they move.
import QuartzCore
import UIKit

@MainActor func layersShownBelow() {
    let w = UIWindow(frame: CGRect(x: 0, y: 0, width: 200, height: 200)), v = UIView(frame: w.bounds)
    let root = CALayer(), mid = CALayer(), still = CALayer(), shape = CAShapeLayer()
    root.frame = w.bounds
    v.layer.addSublayer(root)
    for l in [mid, still] { root.addSublayer(l) }
    mid.addSublayer(shape)
    func add(_ l: CALayer, _ key: String, _ from: Any, _ to: Any) {
        let a = CABasicAnimation(keyPath: key)
        (a.fromValue, a.toValue, a.duration, a.fillMode, a.isRemovedOnCompletion) = (from, to, 2, .both, false)
        l.add(a, forKey: key)
    }
    add(mid, "position", CGPoint(x: 50, y: 50), CGPoint(x: 100, y: 100))
    add(shape, "fillColor", UIColor.red.cgColor, UIColor.red.cgColor)
    add(shape, "path", CGPath(rect: CGRect(x: 0, y: 0, width: 10, height: 10), transform: nil), CGPath(rect: CGRect(x: 0, y: 0, width: 30, height: 30), transform: nil))
    root.speed = 0
    w.windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene
    w.addSubview(v)
    w.isHidden = false
    CATransaction.flush()
    root.timeOffset = 1
    CATransaction.flush()
    guard let shown = v.layer.presentation(), let r = shown.sublayers?.first, let m = r.sublayers?.first, let s = m.sublayers?.first as? CAShapeLayer else { return print("nothing") }
    print(shown === v.layer, r === root, m === mid, m.model() === mid, r.sublayers?.count ?? 0)
    print(m.position, mid.position, s.path?.boundingBox ?? .null, shape.path == nil)
    print(s.fillColor?.components ?? [], shape.fillColor?.components ?? [])
}
await layersShownBelow()
