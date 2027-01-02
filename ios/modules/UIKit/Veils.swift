import CoreGraphics

// What a page looks like where it goes on under a bar, or under the hour without one: measured on Apple's pictures, a row of px at a time.

@_spi(Modules) extension DisplayList {
    /// A hard edge: what is under there is a blur of itself behind milk, as far as a line. The nearer to that the sharper it is, in a bar that is more than the room that the hour or the home indicator has: `safe`. `low`: it is at the bottom.
    /// `ground`: the page's own colour, which the milk has.
    public func scrolled(under r: CGRect, _ share: CGFloat, dark: Bool, low: Bool = false, ground: VeilGround, safe: CGFloat, scale: CGFloat) {
        let full: CGFloat = !low ? 3.9 : dark ? 4.6 : 5.15, end = low ? r.minY : r.maxY, way: CGFloat = low ? 1 : -1
        let stops = r.height <= safe + 1 ? [ListVeil.Stop(end, deep: full, glass: 1, tone: 1)] : Self.near.map { ListVeil.Stop(end + way * $0, deep: min(full, $1), glass: 1, tone: 1) }
        let milk: (CGFloat, CGFloat) = dark ? (0.7511, -0.1506) : (0.6348, -0.1278)
        var v = Self.veil(dark, dark ? ListTone(0.4949, [0.0307, 0.397, 0, 0], add: Self.milk(ground.color, milk)) : ListTone(0.6093, [0.0285, 0.4943, 0, 0], add: Self.milk(ground.color, milk)), blurs: [1.28, 2.5, full], low ? stops : stops.reversed())
        v.share = share
        v.behind = ground.behind.map { ($0 + (low ? 1 : 0), milk.0, milk.1) }
        veil(v, in: r)
        fill(.rect(CGRect(x: r.minX, y: low ? r.minY : r.maxY - 1 / scale, width: r.width, height: 1 / scale)), .color(CGColor(gray: dark ? 1 : 0, alpha: 0.1 * share)))
    }
    /// How far from the line what is seen sharpest is blurred how much
    private static let near: [(CGFloat, CGFloat)] = [(0, 1.28), (7, 1.36), (12, 1.46), (17, 1.6), (22, 1.96), (27, 2.5), (32, 3.07), (37, 3.58), (42, 3.97), (47, 4.4), (52, 4.71), (57, 4.94), (68, 5.15)]
    private static func veil(_ dark: Bool, _ tone: ListTone, blurs: [CGFloat], _ stops: [ListVeil.Stop]) -> ListVeil { ListVeil(wide: 30, up: dark ? 0.4 : 0.45, down: dark ? 0.6 : 0.31, tone: tone, blurs: blurs, stops: stops) }

    /// So much of a colour, and so much of its light in all three parts
    private static func milk(_ c: CGColor, _ k: (own: CGFloat, light: CGFloat)) -> [CGFloat] {
        let (r, g, b, _) = c.rgba, y = 0.2126 * r + 0.7152 * g + 0.0722 * b
        return [r, g, b].map { k.own * $0 + k.light * y }
    }

    /// What stands over a soft edge: a bar of the system's, or the app's own glass or words
    public enum Floating { case bar, glass, words }
    /// A soft edge: what goes under there fades and loses its edges little by little, which begins beyond what floats there.
    public func softened(under r: CGRect, dark: Bool, low: Bool = false, by f: Floating, ground: VeilGround, safe: CGFloat) {
        // Where it begins, how long its way is, and how much of its fading comes late
        // Glass that ends 102 and 152 points from the edge was measured, and what is higher is as the latter.
        let h = r.height, tall = min(1, (h - 102) / 50), (far, long, late): (CGFloat, CGFloat, CGFloat) = f == .words ? (h + 34.5, 1, max(0, min(1, (146 - h) / 95))) : low ? (115, 1, 0.5) : h <= safe + 1 ? (h + 38, 0.567, 1) : f == .bar ? (h + 34, 0.8, 0.5) : (147 + tall * 30, min(1, 0.82 + tall * 0.18), 0.375 * (1 - max(0, tall)))
        let stops = Self.fading.map { e, t, slow, b, s in ListVeil.Stop(low ? r.maxY - far + e * long : r.minY + far - e * long, plain: s / 3, deep: 3, glass: b, tone: t - slow * late) }
        veil(Self.soft(ground, dark, low, blurs: [0.235, 1.13, 3], low ? stops : stops.reversed()), in: CGRect(x: r.minX, y: low ? r.maxY - far : r.minY, width: r.width, height: far))
    }
    private static func soft(_ ground: VeilGround, _ dark: Bool, _ low: Bool = false, blurs: [CGFloat], _ stops: [ListVeil.Stop]) -> ListVeil {
        let k: CGFloat = dark ? 0.415 : 0.5115
        var v = veil(dark, ListTone(k, [0, k, 0, 0], add: milk(ground.color, (1 - k, 0))), blurs: blurs, stops)
        v.behind = ground.behind.map { ($0 + (low ? 1 : 0), 1 - k, 0) }
        return v
    }
    /// How far in, how much of the veil and what of that comes late, how much of the blur, and the blur of what isn't in that
    private static let fading: [(CGFloat, CGFloat, CGFloat, CGFloat, CGFloat)] = [
        (0, 0, 0, 0, 0.7), (6.7, 0.03, 0, 0.003, 0.75), (10, 0.04, 0, 0.029, 1.1), (16.7, 0.084, 0, 0.064, 1.51), (23.3, 0.142, 0, 0.113, 1.93), (30, 0.212, 0, 0.178, 2.32), (36.7, 0.292, 0, 0.254, 2.67), (43.3, 0.38, 0, 0.341, 2.96), (50, 0.47, 0, 0.432, 3.23),
        (56.7, 0.56, 0, 0.532, 3.4), (63.3, 0.632, 0.01, 0.641, 3.4), (70, 0.704, 0.03, 0.734, 3.4), (76.7, 0.768, 0.045, 0.811, 3.4), (83.3, 0.826, 0.053, 0.875, 3.4), (90, 0.868, 0.06, 0.926, 3.4), (96.7, 0.908, 0.065, 0.96, 3.4), (103, 0.94, 0.067, 0.981, 3.4),
        (110, 0.96, 0.066, 0.992, 3.4), (123, 0.986, 0.055, 1, 3.4), (140, 1, 0.032, 1, 3.4), (165, 1, 0.016, 1, 3.4),
    ]
    /// Under the hour alone what is there gets blurred, the more so the higher it is, and in the dark it darkens as well.
    public func blurred(under r: CGRect, dark: Bool, ground: VeilGround) {
        let stops = Self.bare.map { e, b, s, t in ListVeil.Stop(r.maxY - e * r.height / 62, plain: s / 3, deep: 3.8, glass: b, tone: dark ? t : 0) }
        veil(Self.soft(ground, dark, blurs: [0.235, 1.13, 3.8], stops.reversed()), in: r)
    }
    private static let bare: [(CGFloat, CGFloat, CGFloat, CGFloat)] = [
        (0, 0, 0, 0), (2, 0, 0.7, 0.006), (4.3, 0.01, 0.84, 0.02), (6, 0.024, 1.07, 0.034), (7.7, 0.044, 1.43, 0.048), (9.3, 0.063, 1.64, 0.078), (11, 0.091, 1.91, 0.11), (12.7, 0.124, 2.17, 0.143), (14.3, 0.16, 2.39, 0.18), (16, 0.204, 2.61, 0.22),
        (17.7, 0.251, 2.79, 0.262), (19.3, 0.3, 2.96, 0.302), (21, 0.352, 3.1, 0.346), (22.7, 0.415, 3.3, 0.388), (25.3, 0.53, 4.8, 0.452), (28.7, 0.643, 6.6, 0.532), (32, 0.741, 7.9, 0.591), (35.3, 0.824, 8.9, 0.644), (38.7, 0.9, 9.3, 0.685),
        (42, 0.947, 9.7, 0.711), (45.3, 0.981, 10, 0.738), (52, 1, 10, 0.768), (58, 1, 10, 0.779),
    ]
}
