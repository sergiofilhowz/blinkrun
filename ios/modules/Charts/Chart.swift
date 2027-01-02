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
        GeometryReader { g in Face(solved: Solved(content, said, env, g.size), room: g) }.frame(minWidth: 1, idealWidth: 100, minHeight: 1, idealHeight: 100)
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

/// A canvas that what is drawn in it may leave: half a sign at the edge of the plot, half a word above it.
private struct Beyond: View {
    let draw: (inout GraphicsContext) -> Void
    private let by: CGFloat
    /// Views that are drawn among the rest, each by its number
    private let among: [(id: Int, view: AnyView)]
    nonisolated init(by: CGFloat = 50, among: [(id: Int, view: AnyView)] = [], _ f: @escaping (inout GraphicsContext) -> Void) { (self.by, self.among, draw) = (by, among, f) }
    var body: some View {
        Group {
            if among.isEmpty { Canvas { c, _ in c.translateBy(x: by, y: by); draw(&c) } }
            else { Canvas { c, _ in c.translateBy(x: by, y: by); draw(&c) } symbols: { ForEach(among, id: \.id) { $0.view.tag($0.id) } } }
        }.padding(-by).allowsHitTesting(false)
    }
}

private struct Face: View {
    let solved: Solved, room: GeometryProxy
    @State private var hold = Hold()
    @State private var shift = CGPoint.zero
    var body: some View {
        let s = solved, proxy = ChartProxy(solved: s, room: room, shift: s.rolls == nil ? .zero : CGPoint(x: shift.x, y: shift.y - s.lift))
        Spots {
            s.parts(rolling: false, CGPoint.zero)
            if s.rolls == nil { plot(proxy).spot(s.plot) } else { rolling(proxy).spot(s.plot) }
            s.notes(rolling: false, CGPoint.zero)
        }
        .background { ForEach(s.said.under.indices, id: \.self) { i in s.said.under[i].1(proxy).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: s.said.under[i].0) } }
        .overlay { ForEach(s.said.over.indices, id: \.self) { i in s.said.over[i].1(proxy).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: s.said.over[i].0) } }
        .modifier(Heard(solved: s, on: s.rolls == nil))
    }
    private func plot(_ p: ChartProxy) -> some View {
        let own = AnyView(ChartPlotContent(solved: solved).modifier(Picks(said: solved.said, proxy: p)))
        return solved.said.plot.reduce(own) { v, f in AnyView(f(ChartPlotContent(own: v))) }
    }
    private func rolling(_ p: ChartProxy) -> some View {
        let s = solved, along = s.rolls!, way = along == .horizontal ? s.said.x : s.said.y, strip = s.strip, hold = hold
        return ScrollView(along == .horizontal ? .horizontal : .vertical, showsIndicators: false) {
            Spots {
                s.parts(rolling: true, CGPoint(x: s.plot.minX, y: s.plot.minY))
                plot(p).spot(CGRect(origin: .zero, size: s.field))
                s.notes(rolling: true, CGPoint(x: s.plot.minX, y: s.plot.minY))
            }
            .frame(width: s.field.width, height: s.field.height)
            .modifier(Heard(solved: s, on: true))
        }
        // The axis that goes with it is beside what a finger can take hold of.
        .scrollClipDisabled()
        .clipShape(Path(strip.offsetBy(dx: -s.plot.minX, dy: -s.plot.minY)))
        .scrollPosition(Binding(get: { hold.place(way, s) }, set: { _ in }))
        .scrollTargetBehavior(Aiming(chart: p))
        .onScrollGeometryChange(for: CGPoint.self) { $0.contentOffset } action: { _, at in shift = at; hold.went(to: at, way, s) }
    }
}
/// What is heard of the marks, in the plot or in what of it is scrolled.
private struct Heard: ViewModifier {
    let solved: Solved, on: Bool
    func body(content: Content) -> some View { if on { let s = solved; content.speaks { s.heard() }.accessibilityElement(children: .contain) } else { content } }
}
/// What a chart was last scrolled to, and by whom.
@MainActor private final class Hold {
    private var last: Datum?, aim: (at: CGPoint, far: CGFloat)?, began = false
    /// Nowhere, unless the app said another place than where it is.
    func place(_ way: Said.Way, _ s: Solved) -> ScrollPosition {
        let wanted = way.at?.read() ?? (began ? nil : way.begins)
        defer { began = true }
        if let wanted, wanted != last, let at = s.offset(of: wanted) { if aim?.at != at { aim = (at, .infinity) }; last = wanted }
        else if !began, s.lift > 0 { aim = (CGPoint(x: 0, y: s.lift), .infinity) }
        return aim.map { ScrollPosition(point: $0.at) } ?? ScrollPosition()
    }
    func went(to p: CGPoint, _ way: Said.Way, _ s: Solved) {
        guard began else { return }
        // On its way to where the app wants it, what the app said stays. A finger may take it elsewhere.
        if let a = aim { let far = hypot(p.x - a.at.x, p.y - a.at.y); if far <= a.far { aim = far < 0.5 ? nil : (a.at, far); return }; aim = nil }
        guard let follow = way.at, let d = s.value(atOffset: p) else { return }
        follow.write(d)
        last = follow.read()
    }
}
/// The plot, as `chartPlotStyle` has it in its hand.
@MainActor @preconcurrency public struct ChartPlotContent: View {
    var solved: Solved?, own: AnyView?
    public var body: some View {
        if let own { own } else if let solved {
            Traced(solved: solved, at: solved.places)
            ForEach(solved.forms.indices.filter { solved.forms[$0].view != nil }, id: \.self) { i in let (v, r) = solved.forms[i].view!; v.position(x: r.midX, y: r.midY) }
        }
    }
}
/// The lines, ticks and words of an axis, as `chartXAxisStyle` has them in its hand: as large as the plot, and what is beside it sticks out.
@MainActor @preconcurrency public struct ChartAxisContent: View {
    let solved: Solved, way: Axis
    public var body: some View { let size = solved.plot.size; Spots { solved.layer([way], size) }.frame(width: size.width, height: size.height) }
}

/// The forms of a plot, which go from where they were to where they are when the change is animated.
private struct Traced: View, Animatable {
    let solved: Solved
    var at: Places
    nonisolated var animatableData: Places { get { at } set { at = newValue } }
    var body: some View { solved.plot(at) }
}
/// Every corner of every form. Two plots whose forms have as many corners can be between each other; others can't.
struct Places: VectorArithmetic {
    var all: [CGFloat], whole = false
    static let zero = Places(all: [])
    static func - (a: Self, b: Self) -> Self { a.all.count == b.all.count ? Places(all: zip(a.all, b.all).map { $0 - $1 }) : Places(all: a.all, whole: true) }
    static func + (a: Self, b: Self) -> Self { b.whole || a.all.isEmpty ? Places(all: b.all) : a.whole || b.all.isEmpty ? Places(all: a.all) : a.all.count == b.all.count ? Places(all: zip(a.all, b.all).map { $0 + $1 }) : b }
    mutating func scale(by k: Double) { if !whole { for i in all.indices { all[i] *= CGFloat(k) } } }
    var magnitudeSquared: Double { all.reduce(0) { $0 + Double($1 * $1) } }
}
extension Path {
    func corners(_ put: (CGPoint) -> Void) { forEach { switch $0 { case .move(let p), .line(let p): put(p); case .quadCurve(let p, let c): put(p); put(c); case .curve(let p, let a, let b): put(p); put(a); put(b); case .closeSubpath: break } } }
    /// The same path with its corners elsewhere.
    func moved(_ next: () -> CGPoint) -> Path {
        var out = Path()
        forEach { switch $0 { case .move: out.move(to: next()); case .line: out.addLine(to: next()); case .quadCurve: let p = next(); out.addQuadCurve(to: p, control: next()); case .curve: let p = next(), a = next(); out.addCurve(to: p, control1: a, control2: next()); case .closeSubpath: out.closeSubpath() } }
        return out
    }
}

extension Solved {
    /// What scrolls: the plot with the axis that goes the same way.
    var strip: CGRect { rolls == .horizontal ? CGRect(x: plot.minX, y: 0, width: plot.width, height: room.height) : CGRect(x: 0, y: plot.minY, width: room.width, height: plot.height) }
    var places: Places { var all: [CGFloat] = []; for f in forms { f.path.corners { all.append($0.x); all.append($0.y) } }; return Places(all: all) }

    /// Notes lie on the marks.
    func notes(rolling: Bool, _ from: CGPoint) -> some View {
        ForEach(views.indices.filter { views[$0].isNote && views[$0].rolls == rolling }, id: \.self) { i in self.views[i].view.spot(self.views[i].at.offsetBy(dx: -from.x, dy: -from.y)) }
    }
    /// What is beside the plot and behind it: both axes, or the one that scrolls with the plot, or the one that doesn't.
    @ViewBuilder func parts(rolling: Bool, _ from: CGPoint) -> some View {
        let size = rolling ? field : plot.size, at = CGRect(x: plot.minX - from.x, y: plot.minY - from.y, width: size.width, height: size.height), ways = [Axis.horizontal, .vertical].filter { (rolls == $0) == rolling }
        let (x, y) = (rolls == .horizontal ? nil : said.x.style, rolls == .vertical ? nil : said.y.style)
        ForEach(views.indices.filter { views[$0].way == nil && views[$0].rolls == rolling && !views[$0].isNote }, id: \.self) { i in self.views[i].view.spot(self.views[i].at.offsetBy(dx: -from.x, dy: -from.y)) }
        if x == nil && y == nil { Spots { layer(ways, size) }.spot(at) } else {
            if ways.contains(.horizontal) { if let x { x(ChartAxisContent(solved: self, way: .horizontal)).spot(at) } else { Spots { layer([.horizontal], size) }.spot(at) } }
            if ways.contains(.vertical) { if let y { y(ChartAxisContent(solved: self, way: .vertical)).spot(at) } else { Spots { layer([.vertical], size, cut: true) }.spot(at) } }
        }
    }
    /// `cut`: of an axis that is drawn alone because the app styles the one under the plot, nothing is seen below the plot.
    @ViewBuilder func layer(_ ways: [Axis], _ size: CGSize, cut: Bool = false) -> some View {
        let by = words.map { max(50, $0.at.maxX - size.width, $0.at.maxY - size.height, -$0.at.minX, -$0.at.minY) }.max() ?? 50
        Beyond(by: by) { c in if cut { c.clip(to: Path(CGRect(x: -by, y: -by, width: size.width + 2 * by, height: size.height + by))) }; self.axes(&c, ways) }.spot(CGRect(origin: .zero, size: size))
        ForEach(views.indices.filter { views[$0].way.map(ways.contains) ?? false }, id: \.self) { i in self.views[i].view.spot(self.views[i].at) }
    }
    func axes(_ c: inout GraphicsContext, _ ways: [Axis]) {
        for w in wires where ways.contains(w.way) { var p = Path(); p.move(to: w.from); p.addLine(to: w.to); c.stroke(p, with: .style(w.ink), style: w.stroke) }
        for w in words where ways.contains(w.way) {
            let t = w.text.font(w.font ?? Measures.words).foregroundStyle(secondary(or: w.ink))
            guard w.turn != 0 else { c.draw(c.resolve(t), in: CGRect(x: w.at.minX, y: w.at.minY, width: w.at.width + 1, height: w.at.height + 1)); continue }
            var d = c
            d.translateBy(x: w.at.midX, y: w.at.midY); d.rotate(by: .degrees(w.turn))
            d.draw(d.resolve(t), in: CGRect(x: -w.at.height / 2, y: -w.at.width / 2, width: w.at.height + 1, height: w.at.width + 1))
        }
    }
    fileprivate func plot(_ at: Places) -> Beyond {
        var i = 0, paths: [Path] = []
        let now = at.all
        for f in forms { paths.append(f.path.moved { i += 2; return i <= now.count ? CGPoint(x: now[i - 2], y: now[i - 1]) : .zero }) }
        return sheet(0..<forms.count, paths, 0)
    }
    private func sheet(_ r: Range<Int>, _ paths: [Path], _ deep: Int) -> Beyond { Beyond(among: styled(r, paths, deep)) { self.draw(&$0, r, paths, deep) } }
    /// Those at `i` and after it that share its effect
    private func together(_ i: Int, _ r: Range<Int>, _ deep: Int) -> Range<Int> {
        var to = i + 1
        while to < r.upperBound, forms[to].effects.count > deep, forms[to].effects[deep].id == forms[i].effects[deep].id { to += 1 }
        return i..<to
    }
    /// The layers that the app has in its hand as a view, each as large as the plot
    private func styled(_ r: Range<Int>, _ paths: [Path], _ deep: Int) -> [(id: Int, view: AnyView)] {
        var i = r.lowerBound, out: [(id: Int, view: AnyView)] = []
        while i < r.upperBound {
            guard forms[i].effects.count > deep else { i += 1; continue }
            let e = forms[i].effects[deep], these = together(i, r, deep)
            if case .styled(let f) = e.what { out.append((e.id, f(AnyView(sheet(these, paths, deep + 1).frame(width: field.width, height: field.height))))) } else { out += styled(these, paths, deep + 1) }
            i = these.upperBound
        }
        return out
    }
    /// Forms that have the first `deep` of their effects already.
    private func draw(_ c: inout GraphicsContext, _ r: Range<Int>, _ paths: [Path], _ deep: Int) {
        var i = r.lowerBound
        while i < r.upperBound {
            guard forms[i].effects.count > deep else { draw(forms[i], paths[i], &c); i += 1; continue }
            let e = forms[i].effects[deep], these = together(i, r, deep)
            var d = c
            switch e.what {
            case .blur(let n): d.addFilter(.blur(radius: n)); d.drawLayer { self.draw(&$0, these, paths, deep + 1) }
            case .shadow(let ink, let n, let x, let y): d.addFilter(.shadow(color: ink, radius: n, x: x, y: y)); d.drawLayer { self.draw(&$0, these, paths, deep + 1) }
            // The shape is as large as what it cuts: a bar, or all that is in a group.
            case .clip(let s, let style): d.clip(to: s.path(in: these.reduce(CGRect.null) { $0.union(paths[$1].boundingRect) }), style: style); draw(&d, these, paths, deep + 1)
            case .mask(let marks): let cut = forms(of: marks); d.clipToLayer { c in for f in cut { self.draw(f, f.path, &c) } }; draw(&d, these, paths, deep + 1)
            case .together: d.drawLayer { self.draw(&$0, these, paths, deep + 1) }
            case .styled: if let s = d.resolveSymbol(id: e.id) { d.draw(s, at: CGPoint(x: field.width / 2, y: field.height / 2)) }
            }
            i = these.upperBound
        }
    }
    private func draw(_ f: Form, _ path: Path, _ c: inout GraphicsContext) {
        guard f.view == nil else { return }
        var c = c
        c.opacity *= f.opacity
        if let r = f.room {
            // The style belongs to the whole plot, and the form cuts its part out of it.
            c.clip(to: f.stroke.map { path.strokedPath($0) } ?? path)
            c.fill(Path(r), with: .style(f.ink))
        } else if let s = f.stroke { c.stroke(path, with: .style(f.ink), style: s) } else { c.fill(path, with: .style(f.ink)) }
    }

    // MARK: Listening

    func heard() -> [SpokenPart] {
        marks.indices.compactMap { i in
            let m = marks[i]
            guard m.look.hidden != true, !boxes[i].isNull else { return nil }
            let (label, value) = told(m), (at, bin) = m.angle == nil ? spot(i) : (boxes[i], nil)
            return SpokenPart(at: rolls == nil ? at.offsetBy(dx: plot.minX, dy: plot.minY) : at, label: m.look.label.map(spoken) ?? bin ?? label, value: m.look.value.map(spoken) ?? value, name: m.look.name)
        }
    }
    /// Where somebody finds a mark who listens: across all of the plot, as wide as its name has room, or as the one of about ten round steps that its number or time is in, and times are counted from where the axis begins. That one has words of its own.
    private func spot(_ i: Int) -> (CGRect, String?) {
        let m = marks[i], flat = Self.stands(m), s = flat ? x : y, length = flat ? field.width : field.height
        guard let t = (flat ? m.x : m.y).told.first else { return (boxes[i], nil) }
        var (from, to, words) = (CGFloat(0), length, String?.none)
        if s.isNames {
            guard let at = s.at(t.from) else { return (boxes[i], nil) }
            (from, to) = (at - s.step / 2, at + s.step / 2)
        } else if let v = t.span.map({ ($0.0 + $0.1) / 2 }) ?? t.from.along {
            let low = min(s.low, s.high), high = max(s.low, s.high), ends: (Double, Double), name: (Double) -> String
            if s.isMoment {
                let moment = { Date(timeIntervalSinceReferenceDate: $0) }, pace = Ticks.pace(of: high - low, near: 10), c = s.calendar
                var a = moment(low)
                while let b = c.date(byAdding: pace.part, value: pace.count, to: a), b.timeIntervalSinceReferenceDate <= v, b > a { a = b }
                ends = (a.timeIntervalSinceReferenceDate, (c.date(byAdding: pace.part, value: pace.count, to: a) ?? a).timeIntervalSinceReferenceDate)
                name = { moment($0).formatted(Date.FormatStyle(date: .abbreviated, time: .shortened, locale: self.env.locale, calendar: c, timeZone: c.timeZone)) }
            } else {
                let step = Ticks.step(low, high, about: 11), k = (v / step + 1e-9).rounded(.down)
                ends = (k * step, (k + 1) * step)
                name = { $0.formatted(.number.locale(self.env.locale)) }
            }
            (from, to) = (s.at(ends.0), s.at(ends.1))
            words = "\(name(ends.0)) to \(name(ends.1))"
        }
        (from, to) = (min(from, to), max(from, to))
        return (flat ? CGRect(x: from, y: 0, width: to - from, height: field.height) : CGRect(x: 0, y: from, width: field.width, height: to - from), words)
    }
    private func spoken(_ t: Text) -> String { t._said(env) }
    /// A mark is called by what it was given for the axis that it stands on, and worth what the other one says.
    private func told(_ m: One) -> (String?, String?) {
        func all(_ s: Side) -> String? { let t = s.told; return t.isEmpty ? nil : t.map { word($0.from) }.joined(separator: ", ") }
        if let a = m.angle { return (m.look.inkBy.map { word($0.from) }, word(a.from)) }
        let (x, y) = (all(m.x), all(m.y))
        guard let x, let y else { return (x ?? y, nil) }
        return Self.stands(m) ? (x, y) : (y, x)
    }
}
