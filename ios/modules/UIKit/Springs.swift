// What opens by itself when something that is carried rests over it.

/// Something that may open: who it is, and what it does then.
@_spi(Modules) public struct Sprung {
    public let id: ObjectIdentifier, opens: () -> Void
    public init(_ of: AnyObject, _ f: @escaping () -> Void) { (id, opens) = (ObjectIdentifier(of), f) }
}
/// A view that has some
@_spi(Modules) @MainActor public protocol Springing { func spring(at p: CGPoint) -> Sprung? }

/// The finger of one drag, over what may open. Each opens once, until the finger has been elsewhere.
@MainActor final class SpringFinger {
    /// How long it rests, and how far it may go for that to be rest
    private static let least = 0.8, near: CGFloat = 5
    private var over: Sprung?, at = CGPoint.zero, since = 0.0, opened = false
    func goes(_ p: CGPoint, in w: UIWindow?) {
        let found = sequence(first: w?.hitTest(p, with: nil), next: { $0?.superview }).prefix { $0 != nil }.lazy.compactMap { v in (v as? any Springing)?.spring(at: v!.convert(p, from: nil)) }.first { _ in true }
        if found?.id != over?.id { (over, opened, at, since) = (found, false, p, CACurrentMediaTime()); return }
        guard let found, !opened else { return }
        if hypot(p.x - at.x, p.y - at.y) > Self.near { (at, since) = (p, CACurrentMediaTime()); return }
        if CACurrentMediaTime() - since >= Self.least { opened = true; found.opens() }
    }
}
