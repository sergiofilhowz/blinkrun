import CoreGraphics
@_spi(Modules) import QuartzCore

/// A large title gives way to the small one in a time of its own, once it is all under the bar, wherever the finger is by then: it fades where it goes on with
/// the page, and the small one comes from below it, out of a blur, as the bar gets its veil. Measured on Apple's simulator (iOS 27.2).
@_spi(Modules) @MainActor public final class Handover {
    public typealias Shares = (small: CGFloat, large: CGFloat)
    private var isOver: Bool?, began = 0.0, from: Shares = (0, 1)
    public init() {}
    /// How much there is of the small one and of its veil, and how much is left of the large one.
    private func now() -> Shares {
        let to: CGFloat = isOver == true ? 1 : 0, t = Frame.time - began
        guard t < 1 else { return (to, 1 - to) }
        func left(_ response: Double, _ part: Double) -> CGFloat { let w = 2 * .pi / response; return 1 - springs(t, mass: 1, stiffness: w * w, damping: 2 * part * w, push: 0) }
        let small = to + (from.small - to) * left(0.45, 1), large = 1 - to + (from.large - 1 + to) * left(0.25, 0.8)
        return (max(0, min(1, small)), max(0, min(1, large)))
    }
    /// Told at every picture whether the large one is under the bar.
    public func at(_ over: Bool, moves: Bool) -> Shares {
        if isOver != over { (from, began) = isOver == nil || !moves ? ((over ? 1 : 0, over ? 0 : 1), 0) : (now(), Frame.time); isOver = over }
        let n = now()
        if began > 0, Frame.time - began < 1 { Frame.moves = true }
        return n
    }
    /// Draws the small one on its way.
    public static func small(_ share: CGFloat, into list: DisplayList, _ draw: () -> Void) {
        guard share > 0 else { return }
        guard share < 1 else { return draw() }
        list.layer(opacity: share, filters: [.blur(4 * (1 - share))])
        list.transform(CGAffineTransform(translationX: 0, y: 14.5 * (1 - share)))
        draw()
        list.restore()
    }
}
