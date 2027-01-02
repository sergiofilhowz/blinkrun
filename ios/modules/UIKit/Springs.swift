// What opens by itself when something that is carried rests over it.

/// Something that may open: who it is, what is seen of it until then, and what it does.
@_spi(Modules) public struct Sprung {
    /// UIKit darkens a part of a view, and lets it blink before it opens. SwiftUI takes longer, and its button looks pressed by then.
    public enum Look { case shade(UIView, CGRect), pressed((Bool) -> Void) }
    public let id: ObjectIdentifier, look: Look, opens: () -> Void
    public init(_ of: AnyObject, _ l: Look, _ f: @escaping () -> Void) { (id, look, opens) = (ObjectIdentifier(of), l, f) }
}
/// A view that has some
@_spi(Modules) @MainActor public protocol Springing { func spring(at p: CGPoint) -> Sprung? }

/// The finger of one drag, over what may open. Each opens once, until the finger has been elsewhere.
@MainActor final class SpringFinger {
    /// How far it may go for that to be rest
    private static let near: CGFloat = 5
    private var over: Sprung?, at = CGPoint.zero, since = 0.0, opened = false, seen = false, shade: CALayer?
    func goes(_ p: CGPoint, in w: UIWindow?) {
        let found = sequence(first: w?.hitTest(p, with: nil), next: { $0?.superview }).prefix { $0 != nil }.lazy.compactMap { v in (v as? any Springing)?.spring(at: v!.convert(p, from: nil)) }.first { _ in true }
        if found?.id != over?.id { ends(); (over, opened, at, since) = (found, false, p, CACurrentMediaTime()); return }
        guard let found, !opened else { return }
        if hypot(p.x - at.x, p.y - at.y) > Self.near { ends(); (at, since) = (p, CACurrentMediaTime()); return }
        let rests = CACurrentMediaTime() - since, (first, last): (Double, Double) = if case .shade = found.look { (0.1, 1.25) } else { (0.5, 1.72) }
        if rests >= last { opened = true; ends(); found.opens() } else if rests >= first { looks(found, last - rests) }
    }
    private func looks(_ s: Sprung, _ left: Double) {
        switch s.look {
        case .pressed(let f): if !seen { f(true) }
        case .shade(let v, let r):
            CATransaction.begin(); CATransaction.setDisableActions(true)
            if shade == nil { let l = CALayer(); l.frame = r; l.backgroundColor = UIColor.black.cgColor; v.layer.addSublayer(l); shade = l }
            // Twice, a fifth of a second each
            shade!.opacity = Float(left < 0.4 ? 0.2 + 0.18 * (1 - abs(left.truncatingRemainder(dividingBy: 0.2) / 0.1 - 1)) : 0.2)
            CATransaction.commit()
        }
        seen = true
    }
    func ends() {
        if seen, case .pressed(let f) = over?.look { f(false) }
        shade?.removeFromSuperlayer()
        (seen, shade) = (false, nil)
    }
}
