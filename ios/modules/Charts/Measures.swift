import SwiftUI

// What things measure on Apple's simulator, when nobody says anything of them.

enum Measures {
    /// About as many marks as an axis has.
    static func ticks(_ way: Axis) -> Int { way == .horizontal ? 4 : 5 }
    /// The share of its step that a bar takes.
    static let bar: CGFloat = 0.7, corner: CGFloat = 2
    static let line: CGFloat = 2, rule: CGFloat = 1, point: CGFloat = 64, knot: CGFloat = 64
    /// The lines of an axis that runs along are dashed, and so that a tick goes on with the dashes of its line.
    static func wire(_ way: Axis, _ start: CGFloat) -> StrokeStyle { way == .horizontal ? StrokeStyle(lineWidth: 0.5, dash: [2, 2], dashPhase: start) : StrokeStyle(lineWidth: 0.5) }
    static let faint: any ShapeStyle = Color(uiColor: .tertiaryLabel), words = Font.caption2
    /// Between the plot and the words beside it, or under it.
    static let beside: CGFloat = 4, below: CGFloat = 4, tick: CGFloat = 4, name: CGFloat = 4, title: CGFloat = 4, legend: CGFloat = 8, note: CGFloat = 4
    static func decimals(_ n: Double) -> Int { (0...6).first { let k = pow(10, Double($0)); return abs((n * k).rounded() - n * k) < 1e-6 * max(1, abs(n * k)) } ?? 6 }
    static let colours: [Color] = [.blue, .green, .orange, .purple, .red, .cyan, .yellow]
    static let strokes: [StrokeStyle] = [StrokeStyle(lineWidth: 2), StrokeStyle(lineWidth: 2, dash: [6, 4]), StrokeStyle(lineWidth: 2, dash: [2, 2])]
    static let sizes: ClosedRange<CGFloat> = 10...200
    static let heat = Gradient(colors: [.blue.opacity(0.1), .blue])
    static func heat(_ g: Gradient, _ part: Double) -> Color {
        let all = g.stops
        guard let first = all.first else { return .clear }
        guard let i = all.firstIndex(where: { Double($0.location) >= part }) else { return all.last!.color }
        guard i > 0 else { return first.color }
        let a = all[i - 1], b = all[i], t = b.location > a.location ? (part - Double(a.location)) / Double(b.location - a.location) : 0
        return a.color.mix(with: b.color, by: t)
    }
    /// A moment as its axis says it: by how far the marks are from each other.
    static func words(_ d: Date, _ p: Ticks.Pace?, _ e: EnvironmentValues, _ c: Calendar) -> String {
        var f = Date.FormatStyle(locale: e.locale, calendar: c, timeZone: c.timeZone)
        switch p?.part {
        case .second?: f = f.hour().minute().second()
        case .minute?: f = f.hour().minute()
        case .hour?: f = f.hour()
        case .month?: f = f.month(.abbreviated)
        case .year?: f = f.year()
        default: f = f.month(.abbreviated).day()
        }
        return d.formatted(f)
    }
}

/// The names of the colours, under the plot: as many to a line as fit.
struct Keys: View {
    let all: [(name: String, ink: any ShapeStyle)]
    var body: some View {
        Flow(gapX: 8, gapY: 4) {
            ForEach(all.indices, id: \.self) { i in row(all[i].name, AnyShapeStyle(all[i].ink)) }
        }
    }
    private func row(_ name: String, _ ink: AnyShapeStyle) -> some View { HStack(spacing: 4) { Circle().fill(ink).frame(width: 8, height: 8); Text(verbatim: name).font(.caption).foregroundStyle(.secondary) } }
}
struct Flow: Layout {
    let gapX: CGFloat, gapY: CGFloat
    private func spots(_ width: CGFloat, _ all: Subviews) -> (size: CGSize, at: [CGPoint]) {
        var at: [CGPoint] = [], x: CGFloat = 0, y: CGFloat = 0, high: CGFloat = 0, wide: CGFloat = 0
        for one in all {
            let s = one.sizeThatFits(.unspecified)
            if x > 0, x + s.width > width { x = 0; y += high + gapY; high = 0 }
            at.append(CGPoint(x: x, y: y))
            wide = max(wide, x + s.width); x += s.width + gapX; high = max(high, s.height)
        }
        return (CGSize(width: wide, height: y + high), at)
    }
    func sizeThatFits(proposal p: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize { spots(p.width ?? .infinity, subviews).size }
    func placeSubviews(in r: CGRect, proposal p: ProposedViewSize, subviews: Subviews, cache: inout ()) { for (one, at) in zip(subviews, spots(r.width, subviews).at) { one.place(at: CGPoint(x: r.minX + at.x, y: r.minY + at.y), proposal: .unspecified) } }
}
