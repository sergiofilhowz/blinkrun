/// What an edge of a view is made of, which says how far others stay away from it.
/// The numbers are what Apple's own `ViewSpacing.distance` answers: only words and symbols have some of their own, and only up and down.
enum Rim: Equatable, Sendable {
    case plain
    /// Over a line of text and under it, and what its style adds between lines.
    case words(over: CGFloat, under: CGFloat, lead: CGFloat)
    case symbol(over: CGFloat, under: CGFloat)

    /// `more`: what the letters of the app's language have its lines higher by, which keeps others farther away too.
    static func words(size s: CGFloat, leading: CGFloat, more: CGFloat = 0) -> Rim {
        // (Of the letters' own measures: how deep they go, and with it what is over the capitals.)
        let step = (0.12 * s * 3 - 0.001).rounded(.up) / 3
        return .words(over: 494 / 2048 * s + step + 0.6 * more, under: 1001 / 2048 * s + step + 1.06 * more, lead: max(0, (leading * 3 - 0.001).rounded(.up) / 3))
    }
    /// From the lower edge of this one to the upper edge of another.
    func down(to b: Rim) -> CGFloat {
        switch (self, b) {
        case (.words, .words(_, _, let lead)): lead
        case (.words, .symbol), (.symbol, .words), (.symbol, .symbol): 0
        case (.words(_, let u, _), .plain), (.symbol(_, let u), .plain): u
        case (.plain, .words(let o, _, _)), (.plain, .symbol(let o, _)): o
        case (.plain, .plain): 8
        }
    }
}
public struct ViewSpacing: Sendable {
    var top: [Rim], bottom: [Rim], leading: [Rim], trailing: [Rim]
    init(all: [Rim]) { (top, bottom, leading, trailing) = (all, all, all, all) }
    public init() { self.init(all: [.plain]) }
    public static let zero = Self(all: [])
    /// Nothing at an edge, as a spacer has it, needs no distance.
    public func distance(to b: ViewSpacing, along: Axis) -> CGFloat {
        if along == .horizontal { return trailing.isEmpty || b.leading.isEmpty ? 0 : 8 }
        var most: CGFloat = 0
        for x in bottom { for y in b.top { most = max(most, x.down(to: y)) } }
        return most
    }
    public mutating func formUnion(_ o: ViewSpacing, edges: Edge.Set = .all) {
        if edges.contains(.top) { Self.add(o.top, to: &top) }
        if edges.contains(.bottom) { Self.add(o.bottom, to: &bottom) }
        if edges.contains(.leading) { Self.add(o.leading, to: &leading) }
        if edges.contains(.trailing) { Self.add(o.trailing, to: &trailing) }
    }
    /// Of several lines of text only the highest counts.
    private static func add(_ more: [Rim], to all: inout [Rim]) {
        for r in more where !all.contains(r) {
            if case .words(let over, let under, _) = r, let i = all.firstIndex(where: { if case .words = $0 { true } else { false } }), case .words(let o, let u, _) = all[i] { if over + under > o + u { all[i] = r } } else { all.append(r) }
        }
    }
    public func union(_ o: ViewSpacing, edges: Edge.Set = .all) -> ViewSpacing { var s = self; s.formUnion(o, edges: edges); return s }
    /// The same with these edges as those of a view without words.
    func plain(_ edges: Edge.Set) -> ViewSpacing {
        var s = self
        if edges.contains(.top) { s.top = [.plain] }
        if edges.contains(.bottom) { s.bottom = [.plain] }
        if edges.contains(.leading) { s.leading = [.plain] }
        if edges.contains(.trailing) { s.trailing = [.plain] }
        return s
    }
    static func over(_ all: [ViewSpacing]) -> ViewSpacing { all.reduce(.zero) { $0.union($1) } }
    /// Of several one after the other.
    static func row(_ axis: Axis, _ all: [ViewSpacing]) -> ViewSpacing {
        guard let first = all.first, let last = all.last else { return .zero }
        var s = over(all)
        if axis == .vertical { (s.top, s.bottom) = (first.top, last.bottom) } else { (s.leading, s.trailing) = (first.leading, last.trailing) }
        return s
    }
}
