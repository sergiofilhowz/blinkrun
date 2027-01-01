import CoreGraphics

// How much room a symbol takes. Only three weights of it are drawn, the thinnest, the usual and the boldest, and all others lie between them
// in parts that are the same for every symbol; the small and the large scale are mixed from the same three, so that lines don't grow as much
// as the picture. What is mixed is then laid on whole pixels, side by side:
//   width = the left margin, rounded + the outline, rounded up + the right margin, rounded
//   height = the outline, rounded up, and above and below it the same margin for all, rounded
//   the line that letters stand on = the margin below, rounded + how far the outline goes below it, rounded
// Found in what the 9,649 symbols of iOS 27 measure at 10000 points in nine looks: all of them go by it, but for 274 whose margins are their own in the
// small and in the large scale; those are kept beside the others.

/// How much of each of the three drawn weights is in a weight and a scale.
nonisolated struct SymbolMix {
    let thin, usual, bold: CGFloat
    /// How much larger it is than the usual scale.
    var scale: CGFloat { thin + usual + bold }
    /// Larger or smaller, the middle of a capital stays where it is: so far above the line that letters stand on.
    static let middle: CGFloat = 1443.0 / 4096

    private static let weights: [CGFloat] = [-0.8, -0.6, -0.4, 0, 0.23, 0.3, 0.4, 0.56, 0.62]
    private static let medium: [(CGFloat, CGFloat, CGFloat)] = [(1, 0, 0), (0.77404, 0.22596, 0), (0.33319, 0.66681, 0), (0, 1, 0), (0, 0.82, 0.18), (0, 0.682, 0.318), (0, 0.5, 0.5), (0, 0.236, 0.764), (0, 0, 1)]
    private static let small: [(CGFloat, CGFloat, CGFloat)] = [(0.723537, 0.060156, 0), (0.523651, 0.260043, 0), (0.133671, 0.650024, 0), (-0.161072, 0.944768, 0), (-0.128583, 0.758349, 0.153932), (-0.103676, 0.615427, 0.271946), (-0.070826, 0.426937, 0.427588), (-0.023176, 0.153522, 0.653354), (0.01942, -0.090894, 0.855176)]
    private static let large: [(CGFloat, CGFloat, CGFloat)] = [(1.388874, -0.098124, 0), (1.13684, 0.153912, 0), (0.645124, 0.645637, 0), (0.273489, 1.017278, 0), (0.21126, 0.89532, 0.18418), (0.16336, 0.80207, 0.32533), (0.1004, 0.67899, 0.51137), (0.00898, 0.50025, 0.78153), (-0.026081, 0.293892, 1.022945)]

    init(thin: CGFloat, usual: CGFloat, bold: CGFloat) { (self.thin, self.usual, self.bold) = (thin, usual, bold) }
    init(_ look: Symbol.Look) {
        let w = look.weight, all = look.scale == .small ? Self.small : look.scale == .large ? Self.large : Self.medium
        guard let i = Self.weights.firstIndex(where: { w <= $0 + 0.001 }) else { (thin, usual, bold) = all[8]; return }
        guard i > 0, w < Self.weights[i] - 0.001 else { (thin, usual, bold) = all[i]; return }
        let (a, b) = (all[i - 1], all[i]), k = (w - Self.weights[i - 1]) / (Self.weights[i] - Self.weights[i - 1])
        (thin, usual, bold) = (a.0 + (b.0 - a.0) * k, a.1 + (b.1 - a.1) * k, a.2 + (b.2 - a.2) * k)
    }
    func callAsFunction(_ a: CGFloat, _ b: CGFloat, _ c: CGFloat) -> CGFloat { a * thin + b * usual + c * bold }
    /// The same mixed from drawings of the small scale, as an app's own symbols have them.
    var ofSmall: SymbolMix {
        let u = Self.small[0], r = Self.small[3], b = Self.small[8], d = u.0 * r.1 - u.1 * r.0
        let boldest = bold / b.2, t = thin - boldest * b.0, n = usual - boldest * b.1
        return SymbolMix(thin: (t * r.1 - n * r.0) / d, usual: (n * u.0 - t * u.1) / d, bold: boldest)
    }
}

/// What one drawing measures, in parts of the letters' size: the outline and what is left free beside it, and how far it goes up and down from the middle of a capital.
nonisolated struct SymbolExtent {
    var left: CGFloat, width: CGFloat, right: CGFloat, up: CGFloat, down: CGFloat
    /// What is left free above and below all symbols
    static let margin: CGFloat = 2617.07 / 30000
    static func mixed(_ m: SymbolMix, _ a: Self, _ b: Self, _ c: Self) -> Self { Self(left: m(a.left, b.left, c.left), width: m(a.width, b.width, c.width), right: m(a.right, b.right, c.right), up: m(a.up, b.up, c.up), down: m(a.down, b.down, c.down)) }
}

/// The room of a symbol in points, as it lies on the screen's pixels.
nonisolated struct SymbolRoom {
    let size: CGSize, baseline: CGFloat
    /// What sticks out of a line of the letters it goes with
    let top: CGFloat, bottom: CGFloat
    /// Where the outline is
    let ink: CGRect
    /// What is free at the sides, and above and below
    let left: CGFloat, right: CGFloat, margin: CGFloat
    /// What is left out at the sides where it is lined up
    let out: (left: CGFloat, right: CGFloat)
    /// `margin` is for the scale that it has, `size` is the letters'.
    init(_ x: SymbolExtent, margin: CGFloat, size: CGFloat, sharp: CGFloat = 3, out: (CGFloat, CGFloat) = (0, 0)) {
        let e = size * sharp
        func near(_ v: CGFloat) -> CGFloat { (v * e + 0.5).rounded(.down) }
        func over(_ v: CGFloat) -> CGFloat { (v * e - 0.001).rounded(.up) }
        let l = near(x.left), t = near(x.right), m = near(margin), w = l + over(x.width) + t, h = over(x.up + x.down) + 2 * m, b = m + near(x.down - SymbolMix.middle)
        self.size = CGSize(width: max(0, w) / sharp, height: max(0, h) / sharp)
        baseline = b / sharp
        (left, right, self.margin) = (l / sharp, t / sharp, m / sharp)
        (top, bottom) = ((h - b - near(1950.0 / 2048)) / sharp, (b - near(494.0 / 2048)) / sharp)
        self.out = (near(out.0) / sharp, near(out.1) / sharp)
        ink = CGRect(x: l / sharp, y: (h - m) / sharp - (x.up + x.down) * size, width: x.width * size, height: (x.up + x.down) * size)
    }
}
