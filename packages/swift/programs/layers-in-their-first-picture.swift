// What a layer is given before the first picture that it is in is how it begins: only later it gets there by itself
import UIKit
@MainActor func layersInTheirFirstPicture() {
    final class Draws: CALayer {
        let inner = CAShapeLayer()
        override func display() { if inner.superlayer == nil { addSublayer(inner) }; inner.lineWidth = 10; print("display", inner.animationKeys() ?? []) }
    }
    final class Lays: CALayer {
        let inner = CALayer()
        override func layoutSublayers() { inner.frame = bounds; print("layout", inner.animationKeys() ?? []) }
    }
    let w = UIWindow(frame: CGRect(x: 0, y: 0, width: 100, height: 100)), d = Draws(), l = Lays()
    l.addSublayer(l.inner); d.addSublayer(d.inner)
    w.windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene
    w.rootViewController = UIViewController(); w.isHidden = false
    d.frame = w.bounds; l.frame = w.bounds; d.setNeedsDisplay()
    w.layer.addSublayer(d); w.layer.addSublayer(l)
    print("added", d.animationKeys() ?? [], l.animationKeys() ?? [])
    CATransaction.flush()
    print("shown", d.inner.animationKeys() ?? [], l.inner.animationKeys() ?? [])
    d.inner.lineWidth = 3; l.bounds.size.width = 50
    print("changed", d.inner.animationKeys() ?? [], l.animationKeys() ?? [], l.inner.animationKeys() ?? [])
    d.setNeedsDisplay(); CATransaction.flush()
    print("shown", d.inner.animationKeys() ?? [], l.inner.animationKeys() ?? [])
    print(d.inner.presentation()!.lineWidth > 9, l.inner.presentation()!.bounds.width > 90)
}
await layersInTheirFirstPicture()
