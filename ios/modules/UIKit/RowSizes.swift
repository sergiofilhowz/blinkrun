import CoreGraphics

/// What of the rows of a list goes with the size of the text, from the smallest category to the largest. Measured on Apple's simulator
/// (iOS 27.2): there is no one rule that gives these numbers, least of all from the accessibility sizes on.
@MainActor struct RowSizes {
    private let i: Int
    let isLarge: Bool
    init(_ t: UITraitCollection) { let c = t.preferredContentSizeCategory; (i, isLarge) = (c.place, c.place > 6) }
    static func == (a: Self, b: Self) -> Bool { a.i == b.i }

    private static let ones: [CGFloat] = [49, 50, 51, 52, 54, 56, 59, 68, 80, 96, 112, 124], pairs: [CGFloat] = [49, 50, 51, 52, 54, 56, 59, 59, 66, 80, 92, 104]
    /// A row with a line of words, and one with a name before what it is called
    var one: CGFloat { Self.ones[i] + UIFont.room(.body, size: points) }
    var pair: CGFloat { Self.pairs[i] + UIFont.room(.body, size: points) }
    /// What is over and under words of more than one line, all in all: by the size of their letters
    private static let folds: [(CGFloat, CGFloat)] = [(12, 17.6), (13, 19), (14, 20), (15, 21), (16, 68 / 3.0), (17, 71 / 3.0), (19, 25), (21, 83 / 3.0), (23, 91 / 3.0), (28, 35), (30, 36.4), (33, 41), (38, 47), (40, 49), (44, 53.5), (47, 57.3), (53, 190 / 3.0)]
    static func fold(_ p: CGFloat) -> CGFloat {
        guard let n = folds.firstIndex(where: { $0.0 >= p }) else { return folds.last!.1 * p / folds.last!.0 }
        let b = folds[n]
        return n == 0 ? max(0, b.1 + p - b.0) : folds[n - 1].1 + (b.1 - folds[n - 1].1) * (p - folds[n - 1].0) / (b.0 - folds[n - 1].0)
    }
    /// The same of a title with words under it; what is between the two; how far both stand over the middle
    private static let unders: [(CGFloat, CGFloat, CGFloat)] = [(18, 7 / 3.0, 0.5), (55 / 3.0, 8 / 3.0, 1), (59 / 3.0, 8 / 3.0, 2 / 3.0), (20, 3, 4 / 3.0), (22, 10 / 3.0, 1.5), (71 / 3.0, 11 / 3.0, 5 / 3.0), (77 / 3.0, 4, 2), (30, 5, 13 / 6.0), (106 / 3.0, 17 / 3.0, 2.5), (125 / 3.0, 7, 3), (146 / 3.0, 25 / 3.0, 23 / 6.0), (160 / 3.0, 28 / 3.0, 25 / 6.0)]
    /// With letters that an app chose for the two, it goes by how far they are from the usual ones.
    func under(_ title: UIFont?, _ more: UIFont?) -> (room: CGFloat, gap: CGFloat, up: CGFloat, usual: Bool) {
        let u = Self.unders[i], a = title.map { $0.pointSize - UIFont.TextStyle.body.points(Self.all[i]) } ?? 0, b = more.map { $0.pointSize - UIFont.TextStyle.subheadline.points(Self.all[i]) } ?? 0
        if a == 0, b == 0 { return (u.0, u.1, u.2, true) }
        func third(_ v: CGFloat) -> CGFloat { max(0, (v * 3).rounded() / 3) }
        return (max(0, u.0 + 4 * a / 9 + 2 * b / 9), third(u.1 - a / 9 + b / 3), u.2 + a / 18 + 2 * b / 9, false)
    }

    /// What is between a title of the usual letters and the words under it, which go by the line that they stand on: less of small ones.
    func gap(folds: Bool) -> CGFloat { folds || i > 1 ? 3 : CGFloat(i) }
    /// How far down the middle of a picture is that large words begin after
    func middle(_ line: CGFloat) -> CGFloat { i < 7 ? line / 2 : [17.34, 20.1, 24.1, 28.5, 32.1][i - 7] }
    /// What the smallest row of large words has, whatever its letters are
    static let least: CGFloat = 59

    private static let fields: [CGFloat] = [38, 40, 42, 44, 48, 52, 58, 68, 80, 96, 112, 124]
    /// A field of a search bar that stands by itself
    var field: CGFloat { Self.fields[i] }
    /// The glass in it
    var glass: Symbol.Look { Symbol.Look(size: points, scale: i > 8 ? .small : .medium) }

    private static let columns: [CGFloat] = [62 / 3.0, 65 / 3.0, 23, 24, 79 / 3.0, 85 / 3.0, 95 / 3.0]
    /// The column that symbols stand in the middle of, until they are so large that each takes what it needs
    var column: CGFloat { isLarge ? 0 : Self.columns[i] }
    /// The size of the letters that a row's own signs go with
    var points: CGFloat { UIFont.TextStyle.body.points(Self.all[i]) }
    private static let all = UIContentSizeCategory.all

    /// A chevron, a check mark, an i in a ring
    enum Sign: Int { case chevron, check, info }
    /// How large an i in a ring is, and what else is round or a handle, beside those of the usual letters
    var round: Symbol.Look { Symbol.Look(size: points, scale: i > 8 ? .small : i > 6 ? .medium : .large) }
    var ring: CGFloat { Self.rings[i] }
    /// The column of what an edited row could have a sign in, and has none: with large words wider than one that has it. Of the last but one it isn't measured.
    var empty: CGFloat { isLarge ? [37, 131 / 3.0, 157 / 3.0, 182 / 3.0, 203 / 3.0][i - 7] : room }
    var handle: CGFloat { Self.handles[i] }
    /// The room that one of them takes: its column, and with very large words its own
    var room: CGFloat { isLarge ? ring : column }
    private static let rings: [CGFloat] = [64 / 3.0, 68 / 3.0, 24, 77 / 3.0, 85 / 3.0, 95 / 3.0, 104 / 3.0, 98 / 3.0, 39, 37, 44, 148 / 3.0]
    private static let handles: [CGFloat] = [68 / 3.0, 71 / 3.0, 77 / 3.0, 27, 91 / 3.0, 100 / 3.0, 110 / 3.0, 103 / 3.0, 122 / 3.0, 118 / 3.0, 46, 52]
    func look(_ s: Sign) -> UIImage.SymbolConfiguration {
        switch s {
        case .chevron: UIImage.SymbolConfiguration(pointSize: points, weight: .semibold, scale: .small)
        case .check: UIImage.SymbolConfiguration(pointSize: points, weight: .semibold, scale: i > 8 ? .small : .medium)
        case .info: UIImage.SymbolConfiguration(pointSize: points, weight: .regular, scale: i > 8 ? .small : i > 6 ? .medium : .large)
        }
    }
    /// The square that a chevron stands in, as high as it is itself
    var chevron: CGFloat { Self.chevrons[i] }
    private static let chevrons: [CGFloat] = [12, 38 / 3.0, 40 / 3.0, 14, 16, 53 / 3.0, 59 / 3.0, 71 / 3.0, 28, 101 / 3.0, 119 / 3.0, 134 / 3.0]
    /// How far a sign's middle is over the row's: the line that it stands on is where that of letters of 17 points is.
    func lift(_ s: Sign) -> CGFloat { 0.3523 * (points - 17) + (s == .chevron ? 0.06 : s == .check ? 0.03 : 0.14) }
}
