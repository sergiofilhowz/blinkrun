@_spi(Modules) import SwiftUI

// The view: a chart is solved for the room that it gets, and then drawn in one canvas, with the app's own views in their places.

@MainActor @preconcurrency public struct Chart<Content: ChartContent>: View {
    let content: Content
    @Environment(\.chart) private var said
    @Environment(\.self) private var env
    public nonisolated init(@ChartContentBuilder content: () -> Content) { self.content = content() }
    public nonisolated init<Data: RandomAccessCollection, C: ChartContent>(_ data: Data, @ChartContentBuilder content: @escaping (Data.Element) -> C) where Data.Element: Identifiable, Content == ForEach<Data, Data.Element.ID, C> { self.content = ForEach(data, content: content) }
    public nonisolated init<Data: RandomAccessCollection, ID: Hashable, C: ChartContent>(_ data: Data, id: KeyPath<Data.Element, ID>, @ChartContentBuilder content: @escaping (Data.Element) -> C) where Content == ForEach<Data, ID, C> { self.content = ForEach(data, id: id, content: content) }
    public var body: some View {
        let (content, said, env) = (content, said, env)
        GeometryReader { g in Face(solved: Solved(content, said, env, g.size)) }
    }
}
extension Chart { public nonisolated init<C: ChartContent>(_ data: Range<Int>, @ChartContentBuilder content: @escaping (Int) -> C) where Content == ForEach<Range<Int>, Int, C> { self.content = ForEach(data, content: content) } }

private struct SpotKey: LayoutValueKey { static let defaultValue = CGRect.zero }
/// Each view where its number says.
private struct Spots: Layout {
    func sizeThatFits(proposal p: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize { p.replacingUnspecifiedDimensions() }
    func placeSubviews(in r: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) { for one in subviews { let s = one[SpotKey.self]; one.place(at: CGPoint(x: r.minX + s.minX, y: r.minY + s.minY), proposal: ProposedViewSize(s.size)) } }
}
extension View { fileprivate func spot(_ r: CGRect) -> some View { layoutValue(key: SpotKey.self, value: r) } }

private struct Face: View {
    let solved: Solved
    var body: some View {
        let s = solved, all = CGRect(origin: .zero, size: s.room), proxy = ChartProxy(solved: s)
        let plot = s.said.plot.reduce(AnyView(ChartPlotContent(solved: s))) { v, f in AnyView(f(ChartPlotContent(own: v))) }
        Spots {
            Canvas { c, _ in s.axes(&c) }.spot(all)
            plot.spot(s.plot)
            ForEach(s.views.indices, id: \.self) { i in s.views[i].view.spot(s.views[i].at) }
        }
        .background { ForEach(s.said.under.indices, id: \.self) { i in s.said.under[i].1(proxy).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: s.said.under[i].0) } }
        .overlay { ForEach(s.said.over.indices, id: \.self) { i in s.said.over[i].1(proxy).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: s.said.over[i].0) } }
        .speaks { s.heard() }
    }
}
/// The plot, as `chartPlotStyle` has it in its hand.
@MainActor @preconcurrency public struct ChartPlotContent: View {
    var solved: Solved?, own: AnyView?
    public var body: some View {
        if let own { own } else if let solved {
            Canvas { c, _ in solved.plot(&c) }
            ForEach(solved.forms.indices.filter { solved.forms[$0].view != nil }, id: \.self) { i in let (v, r) = solved.forms[i].view!; v.position(x: r.midX, y: r.midY) }
        }
    }
}
@MainActor @preconcurrency public struct ChartAxisContent: View { public var body: some View { EmptyView() } }

extension Solved {
    func axes(_ c: inout GraphicsContext) {
        for w in wires { var p = Path(); p.move(to: w.from); p.addLine(to: w.to); c.stroke(p, with: .style(w.ink), style: w.stroke) }
        for w in words {
            var t = w.text.font(w.font ?? .caption)
            t = t.foregroundStyle(secondary(or: w.ink))
            c.draw(c.resolve(t), in: CGRect(x: w.at.minX, y: w.at.minY, width: w.at.width + 1, height: w.at.height + 1))
        }
    }
    func plot(_ c: inout GraphicsContext) {
        for f in forms where f.view == nil {
            var c = c
            c.opacity *= f.opacity
            if let r = f.room {
                // The style belongs to the whole plot, and the form cuts its part out of it.
                c.clip(to: f.stroke.map { f.path.strokedPath($0) } ?? f.path)
                c.fill(Path(r), with: .style(f.ink))
            } else if let s = f.stroke { c.stroke(f.path, with: .style(f.ink), style: s) } else { c.fill(f.path, with: .style(f.ink)) }
        }
    }
    /// What is heard of each mark.
    func heard() -> [SpokenPart] {
        marks.indices.compactMap { i in
            let m = marks[i]
            guard m.look.hidden != true, !boxes[i].isNull else { return nil }
            let told = (m.x.told + m.y.told + (m.angle.map { [$0] } ?? []))
            return SpokenPart(at: boxes[i].offsetBy(dx: plot.minX, dy: plot.minY), label: told.first.map { word($0.from) }, value: told.dropFirst().map { word($0.from) }.joined(separator: ", "), name: m.look.name)
        }
    }
}
/// The scales of a chart, for views that the app lays over or under it.
public struct ChartProxy {
    let solved: Solved
    public var plotSize: CGSize { MainActor.assumeIsolated { solved.plot.size } }
}
struct Picking {}
struct Following {}
public protocol ChartScrollTargetBehavior {}
