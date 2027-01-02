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
    private static let folds: [CGFloat] = [20, 21, 68 / 3.0, 71 / 3.0, 25, 83 / 3.0, 91 / 3.0, 106 / 3.0, 124 / 3.0, 49, 173 / 3.0, 191 / 3.0]
    static func fold(_ p: CGFloat) -> CGFloat {
        let all = UIContentSizeCategory.all.map { UIFont.TextStyle.body.points($0) }
        guard let n = all.firstIndex(where: { $0 >= p }) else { return folds[11] * p / all[11] }
        return n == 0 ? max(0, folds[0] + p - all[0]) : folds[n - 1] + (folds[n] - folds[n - 1]) * (p - all[n - 1]) / (all[n] - all[n - 1])
    }
    /// The same of a title with words under it; what is between the two; how far both stand over the middle
    private static let unders: [(CGFloat, CGFloat, CGFloat)] = [(18, 7 / 3.0, 0.5), (55 / 3.0, 8 / 3.0, 1), (59 / 3.0, 8 / 3.0, 2 / 3.0), (20, 3, 4 / 3.0), (22, 10 / 3.0, 1.5), (71 / 3.0, 11 / 3.0, 5 / 3.0), (77 / 3.0, 4, 2), (30, 5, 13 / 6.0), (106 / 3.0, 17 / 3.0, 2.5), (125 / 3.0, 7, 3), (146 / 3.0, 25 / 3.0, 23 / 6.0), (160 / 3.0, 28 / 3.0, 25 / 6.0)]
    /// With letters that an app chose for the two, it goes by how far they are from the usual ones.
    func under(_ title: UIFont?, _ more: UIFont?) -> (room: CGFloat, gap: CGFloat, up: CGFloat) {
        let u = Self.unders[i], a = title.map { $0.pointSize - UIFont.TextStyle.body.points(Self.all[i]) } ?? 0, b = more.map { $0.pointSize - UIFont.TextStyle.subheadline.points(Self.all[i]) } ?? 0
        if a == 0, b == 0 { return (u.0, u.1, u.2) }
        func third(_ v: CGFloat) -> CGFloat { max(0, (v * 3).rounded() / 3) }
        return (max(0, u.0 + 4 * a / 9 + 2 * b / 9), third(u.1 - a / 9 + b / 3), u.2 + a / 18 + 2 * b / 9)
    }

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
    func look(_ s: Sign) -> UIImage.SymbolConfiguration {
        switch s {
        case .chevron: UIImage.SymbolConfiguration(pointSize: points, weight: .semibold, scale: .small)
        case .check: UIImage.SymbolConfiguration(pointSize: points, weight: .semibold, scale: i > 8 ? .small : .medium)
        case .info: UIImage.SymbolConfiguration(pointSize: points, weight: .regular, scale: i > 8 ? .small : i > 6 ? .medium : .large)
        }
    }
    /// How far a sign's middle is over the row's: the line that it stands on is where that of letters of 17 points is.
    func lift(_ s: Sign) -> CGFloat { 0.3523 * (points - 17) + (s == .chevron ? 0.06 : s == .check ? 0.03 : 0.14) }
}
