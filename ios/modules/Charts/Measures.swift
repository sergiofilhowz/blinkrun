import SwiftUI

// What things measure on Apple's simulator, when nobody says anything of them.

enum Measures {
    /// About as many marks as an axis has, however long it is.
    static let ticks = 4
    /// The share of its step that a bar takes.
    static let bar: CGFloat = 0.7, corner: CGFloat = 2
    /// How wide a bar is that stands at a number, where nothing says how far it goes.
    static let bare: CGFloat = 8
    static let line: CGFloat = 2, rule: CGFloat = 2, point: CGFloat = 16 * .pi, knot: CGFloat = 16 * .pi
    /// The lines of an axis that runs along are dashed, and so that a tick goes on with the dashes of its line.
    static func wire(_ way: Axis, _ start: CGFloat) -> StrokeStyle { way == .horizontal ? StrokeStyle(lineWidth: 0.5, dash: [2, 2], dashPhase: start) : StrokeStyle(lineWidth: 0.5) }
    static let faint: any ShapeStyle = Color(uiColor: .tertiaryLabel), words = Font.caption2
    /// Between the plot and the words beside it, or under it.
    static let beside: CGFloat = 4, below: CGFloat = 4, tick: CGFloat = 4, name: CGFloat = 4, title: CGFloat = 8, legendBeside: CGFloat = 8, key: CGFloat = 8, sign: CGFloat = 5, note: CGFloat = 4
    static func decimals(_ n: Double) -> Int { (0...6).first { let k = pow(10, Double($0)); return abs((n * k).rounded() - n * k) < 1e-6 * max(1, abs(n * k)) } ?? 6 }
    static let colours: [Color] = [.blue, .green, .orange, .purple, .red, .teal, .yellow]
    static let strokes: [StrokeStyle] = [[], [4, 4], [8, 4], [2, 4, 8, 4], [0, 3]].map { StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round, dash: $0) }
    static let signs: [BasicChartSymbolShape] = [.circle, .cross, .triangle, .plus, .square, .asterisk, .diamond]
    static let knots: [BasicChartSymbolShape] = [.circle, .square, .triangle, .diamond, .pentagon, .plus, .cross, .asterisk]
    static let rim: CGFloat = 2, away: CGFloat = 8
    static let sizes: ClosedRange<CGFloat> = 0...1200
    static let heat = Gradient(colors: [.blue.mix(with: .white, by: 0.8), .blue])
    static func heat(_ g: Gradient, _ part: Double) -> Color {
        let all = g.stops
        guard let first = all.first else { return .clear }
        guard let i = all.firstIndex(where: { Double($0.location) >= part }) else { return all.last!.color }
        guard i > 0 else { return first.color }
        let a = all[i - 1], b = all[i], t = b.location > a.location ? (part - Double(a.location)) / Double(b.location - a.location) : 0
        return a.color.mix(with: b.color, by: t)
    }
    /// A moment as its axis says it: by how far the marks are from each other, and with its day or its year if two of them would say the same.
    static func words(_ d: Date, _ p: Ticks.Pace?, _ e: EnvironmentValues, _ c: Calendar, longer: Bool = false) -> String {
        var f = Date.FormatStyle(locale: e.locale, calendar: c, timeZone: c.timeZone)
        switch p?.part {
        case .second?: f = f.hour().minute().second()
        case .minute?: f = f.hour().minute()
        case .hour?: f = f.hour()
        case .month?: f = f.month(.abbreviated)
        case .year?: f = f.year()
        default: f = f.month(.abbreviated).day()
        }
        if longer { switch p?.part { case .second?, .minute?, .hour?: f = f.month(.abbreviated).day(); case .year?: break; default: f = f.year() } }
        return d.formatted(f)
    }
}

/// What a legend says of each kind: its sign, its line or a spot of its colour, and its name.
struct Key { let name: String, ink: any ShapeStyle; var sign: (any ChartSymbolShape)?, stroke: StrokeStyle?, size: CGFloat? }
/// In columns as wide as the widest of theirs, as many as there is room for.
struct Keys: View {
    let all: [Key], upright: Bool
    var body: some View { Columns(most: upright ? 1 : .max) { ForEach(all.indices, id: \.self) { i in row(all[i]) } } }
    private func row(_ k: Key) -> some View {
        let ink = AnyShapeStyle(k.ink)
        return HStack(spacing: Measures.sign) {
            if let s = k.stroke {
                ZStack {
                    Path { $0.move(to: CGPoint(x: 0, y: 4)); $0.addLine(to: CGPoint(x: 16, y: 4)) }.stroke(ink, style: s)
                    if let sign = k.sign { mark(sign, 8, ink) }
                }.frame(width: 16, height: 8)
            } else { mark(k.sign ?? BasicChartSymbolShape.circle, k.size ?? 8, ink) }
            Text(verbatim: k.name).font(Measures.words).foregroundStyle(.secondary)
        }
    }
    private func mark(_ s: any ChartSymbolShape, _ n: CGFloat, _ ink: AnyShapeStyle) -> some View { AnyChartSymbolShape(s).fill(ink).frame(width: n, height: n) }
}
/// The colours of a scale that has lengths, with a few of its numbers.
struct Heat: View {
    let ink: Gradient, all: [(at: CGFloat, name: String)]
    var body: some View {
        LinearGradient(gradient: ink, startPoint: .leading, endPoint: .trailing).frame(width: 120, height: 12).padding(.bottom, 20).overlay(alignment: .topLeading) {
            ForEach(all.indices, id: \.self) { i in
                Rectangle().fill(AnyShapeStyle(Measures.faint)).frame(width: 1, height: 4).position(x: all[i].at, y: 14)
                Text(verbatim: all[i].name).font(Measures.words).foregroundStyle(.secondary).fixedSize().position(x: all[i].at, y: 25)
            }
        }.padding(.horizontal, 4).accessibilityElement()
    }
}
struct Columns: Layout {
    let most: Int
    private func plan(_ width: CGFloat, _ all: Subviews) -> (wide: [CGFloat], high: [CGFloat]) {
        let sizes = all.map { $0.sizeThatFits(.unspecified) }, gap = Measures.key
        var n = min(most, max(1, sizes.count))
        while true {
            let wide = (0..<n).map { k in stride(from: k, to: sizes.count, by: n).map { sizes[$0].width }.max() ?? 0 }
            if n == 1 || wide.reduce(0, +) + CGFloat(n - 1) * gap <= width { return (wide, stride(from: 0, to: sizes.count, by: n).map { sizes[$0..<min($0 + n, sizes.count)].map(\.height).max() ?? 0 }) }
            n -= 1
        }
    }
    func sizeThatFits(proposal p: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let (w, h) = plan(p.width ?? .infinity, subviews)
        return CGSize(width: w.reduce(0, +) + CGFloat(w.count - 1) * Measures.key, height: h.reduce(0, +) + CGFloat(max(0, h.count - 1)) * Measures.key)
    }
    func placeSubviews(in r: CGRect, proposal p: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let (w, h) = plan(p.width ?? r.width, subviews)
        var y = r.minY
        for (k, high) in h.enumerated() {
            var x = r.minX
            for (i, wide) in w.enumerated() where k * w.count + i < subviews.count { subviews[k * w.count + i].place(at: CGPoint(x: x, y: y + high / 2), anchor: .leading, proposal: .unspecified); x += wide + Measures.key }
            y += high + Measures.key
        }
    }
}
