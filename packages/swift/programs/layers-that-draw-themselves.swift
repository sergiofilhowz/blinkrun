// A layer of an app's own is drawn as what changed is laid out, also where nobody takes a picture.
import UIKit
final class Own: CALayer {
    var n = 0
    override func display() { n += 1; print("display", n) }
}
@MainActor func layersThatDrawThemselves() {
    let w = UIWindow(frame: CGRect(x: 0, y: 0, width: 200, height: 200)), v = UIView(frame: w.bounds), o = Own()
    o.frame = v.bounds; o.setNeedsDisplay(); print("asked", o.needsDisplay())
    CATransaction.flush(); print("alone", o.n)
    w.windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene
    v.layer.addSublayer(o); w.addSubview(v); w.isHidden = false
    CATransaction.flush(); print("in a window", o.n, o.needsDisplay())
    CATransaction.flush(); print("again", o.n)
    o.setNeedsDisplay(); RunLoop.main.run(until: Date() + 0.05); print("by the loop", o.n)
}
await layersThatDrawThemselves()
