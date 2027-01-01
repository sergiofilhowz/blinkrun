@_spi(Modules) import SwiftUI

// A chart of one size: the scales that its marks ask for, the room that words take, and where everything is.

/// What a chart draws for one mark, or for all those that a line goes through.
struct Form {
    var path: Path, ink: any ShapeStyle, stroke: StrokeStyle?, opacity: Double, effects: [(id: Int, what: Effect)], z: Double, marks: [Int]
    /// Where the style begins and ends, when that isn't the form's own box.
    var room: CGRect?
    var view: (AnyView, CGRect)?
}
/// Lines and words of the axes.
struct Wire { let from: CGPoint, to: CGPoint, stroke: StrokeStyle, ink: any ShapeStyle; var rolls = false }
struct Word { let text: Text, at: CGRect, ink: (any ShapeStyle)?, font: Font?; var rolls = false, side: Edge?, turn = 0.0 }
struct Shown { let view: AnyView, at: CGRect; var rolls = false, side: Edge? }
/// An axis that the app has in its hand: where its words are, and what the app makes of them.
struct Strip { let side: Edge, at: CGRect, thick: CGFloat, rolls: Bool, style: (ChartAxisContent) -> AnyView }

@MainActor final class Solved {
    let said: Said, env: EnvironmentValues, room: CGSize
    let marks: [One], notes: [Note]
    private(set) var x = Scale(.straight, 0, 1), y = Scale(.straight, 0, 1), plot = CGRect.zero
    private(set) var forms: [Form] = [], wires: [Wire] = [], words: [Word] = [], views: [Shown] = [], strips: [Strip] = []
    /// As large as the plot, or longer the way that it scrolls: what is in it is at the same places as if nobody had scrolled.
    private(set) var field = CGSize.zero
    /// Where each mark is in the plot.
    private(set) var boxes: [CGRect]
    /// What stacking makes of the side of a mark that has a length.
    private var ends: [(Double, Double)?]
    private var upright: [Bool]
    private(set) lazy var inks = Kinds(said.ink, marks.compactMap(\.look.inkBy))
    private(set) lazy var signs = Kinds(said.symbol, marks.compactMap(\.look.symbolBy))
    private(set) lazy var strokes = Kinds(said.line, marks.compactMap(\.look.lineBy))
    private(set) lazy var sizes = Kinds(said.size, marks.compactMap(\.look.sizeBy))
    private lazy var lanes: [Axis: [Datum]] = [:]

    init(_ c: any ChartContent, _ said: Said, _ env: EnvironmentValues, _ room: CGSize) {
        let all = Collector()
        all.walk(c, Look())
        all.trace(said.x.scale)
        (self.said, self.env, self.room, marks, notes) = (said, env, room, all.marks, all.notes)
        boxes = Array(repeating: .null, count: marks.count)
        ends = Array(repeating: nil, count: marks.count)
        upright = marks.map(Self.stands)
        stack()
        x = scale(.horizontal); y = scale(.vertical)
        arrange()
        draw()
    }
    /// Other marks on the scales of a chart: those that cut off its own.
    private init(_ all: [One], on s: Solved) {
        (said, env, room, marks, notes) = (s.said, s.env, s.room, all, [])
        boxes = Array(repeating: .null, count: all.count); ends = Array(repeating: nil, count: all.count); upright = all.map(Self.stands)
        stack()
        (x, y, plot, field, inks, signs, strokes, sizes) = (s.x, s.y, s.plot, s.field, s.inks, s.signs, s.strokes, s.sizes)
        draw()
    }
    func forms(of all: [One]) -> [Form] { Solved(all, on: self).forms }

    // MARK: Which way a mark goes

    /// Whether the length of a bar or an area goes upwards.
    static func stands(_ m: One) -> Bool {
        switch (m.x, m.y) {
        case (_, .between): return true
        case (.between, _): return false
        case (.at(let a), .at(let b)):
            if a.isName != b.isName { return a.isName }
            if (a.unit != nil || a.to != nil) != (b.unit != nil || b.to != nil) { return a.unit != nil || a.to != nil }
            if case .moment = b.from { if case .number = a.from { return false } }
            return true
        case (.at(let a), _): return a.isName || a.unit != nil
        case (_, .at(let b)): return !(b.isName || b.unit != nil)
        default: return true
        }
    }
    private func side(_ i: Int, _ a: Axis) -> Side { a == .horizontal ? marks[i].x : marks[i].y }

    // MARK: One on the other

    private func stack() {
        struct Key: Hashable { let kind: Int, at: Datum?, lanes: [Datum], upright: Bool }
        var all: [Key: [Int]] = [:], order: [Key] = []
        for (i, m) in marks.enumerated() where m.kind == .bar || m.kind == .area {
            let along: Axis = upright[i] ? .vertical : .horizontal, across = side(i, along.other)
            guard case .at(let v) = side(i, along), v.from.along != nil, v.to == nil else { continue }
            guard m.stacking != .unstacked else { ends[i] = (0, v.from.along!); continue }
            var at: Datum?
            if case .at(let t) = across { at = t.unit.flatMap { u in t.span.map { _ = u; return Datum.number($0.0) } } ?? t.from }
            let key = Key(kind: m.kind == .bar ? 0 : 1, at: at, lanes: m.look.places.map(\.by.from), upright: upright[i])
            if all[key] == nil { order.append(key) }
            all[key, default: []].append(i)
        }
        for key in order {
            let these = all[key]!, values = these.map { i -> Double in if case .at(let v) = side(i, upright[i] ? .vertical : .horizontal) { v.from.along! } else { 0 } }
            let how = marks[these[0]].stacking, whole = values.reduce(0) { $0 + abs($1) }
            var up = 0.0, down = 0.0
            for (i, v) in zip(these, values) {
                let v = how == .normalized && whole > 0 ? v / whole : v
                if v < 0 { ends[i] = (down, down + v); down += v } else { ends[i] = (up, up + v); up += v }
            }
            if how == .center { for i in these { ends[i]!.0 -= (up + down) / 2; ends[i]!.1 -= (up + down) / 2 } }
        }
    }
    /// From where to where a mark goes on an axis that has lengths, as far as its values say.
    private func reach(_ i: Int, _ a: Axis) -> (Double, Double)? {
        if let e = ends[i], (a == .vertical) == upright[i] { return e }
        switch side(i, a) {
        case .at(let t): return t.span ?? t.from.along.map { ($0, $0) }
        case .between(let p, let q): guard let p = p.span?.0 ?? p.from.along, let q = q.span?.1 ?? q.from.along else { return nil }; return (p, q)
        default: return nil
        }
    }

    // MARK: Scales

    private func scale(_ a: Axis) -> Scale {
        let way = a == .horizontal ? said.x : said.y, told = way.scale, own = marks.indices.flatMap { side($0, a).told }
        var auto = AutomaticScaleDomain(), given: [Datum]?
        switch told.domain?.own {
        case .these(let all): given = all
        case .ends(let p, let q): given = [p, q]
        case .automatic(let how): auto = how
        case nil: break
        }
        let isNames = told.type?.own == .category || (given?.first ?? own.first?.from).map { if case .name = $0 { true } else { false } } ?? false
        if isNames {
            var all: [Datum] = [], seen = Set<Datum>()
            for d in given ?? own.map(\.from) where seen.insert(d).inserted { all.append(d) }
            if let f = auto.change { all = f(all) }
            if auto.reversed == true { all.reverse() }
            return Scale(names: all)
        }
        var law = Scale.Law.straight
        switch told.type?.own { case .log: law = .log; case .power(let e): law = .power(e); case .symmetric(let c): law = .symmetric(c); default: break }
        var s = Scale(law, 0, 1)
        s.isMoment = (given?.first ?? own.first?.from).map { if case .moment = $0 { true } else { false } } ?? false
        s.isWhole = !own.isEmpty && own.allSatisfy(\.isWhole)
        s.calendar = own.lazy.compactMap { $0.unit?.calendar }.first ?? env.calendar
        if let given {
            let all = given.compactMap(\.along)
            (s.low, s.high) = (all.first ?? 0, all.last ?? 1)
            return s
        }
        var low = Double.infinity, high = -Double.infinity
        for i in marks.indices { if let (p, q) = reach(i, a) { low = min(low, p, q); high = max(high, p, q) } }
        guard low <= high else { return s }
        if case .log = law {} else if !s.isMoment, auto.zero ?? true { low = min(low, 0); high = max(high, 0) }
        let marks = said(a, of: way)
        // Numbers go to the next mark of the axis unless the axis says that they don't, and moments only when it says so.
        let (down, up) = (marks?.low ?? !s.isMoment, marks?.high ?? !s.isMoment)
        if down || up { let (p, q) = s.isMoment ? around(low, high, marks, s.calendar) : rounded(low, high, law, marks); if down { low = p }; if up { high = q } }
        if let f = auto.change { let all = f([s.isMoment ? .moment(Date(timeIntervalSinceReferenceDate: low)) : .number(low), s.isMoment ? .moment(Date(timeIntervalSinceReferenceDate: high)) : .number(high)]).compactMap(\.along); (low, high) = (all.first ?? low, all.last ?? high) }
        (s.low, s.high) = auto.reversed == true ? (high, low) : (low, high)
        return s
    }
    /// A domain that the data gives ends at marks of the axis.
    private func rounded(_ a: Double, _ b: Double, _ law: Scale.Law, _ marks: AxisMarkValues?) -> (Double, Double) {
        guard a != b else { return a == 0 ? (0, 1) : (min(a, 0), max(a, 0)) }
        if case .log = law { return (pow(10, log10(a).rounded(.down)), pow(10, log10(b).rounded(.up))) }
        if case .stride(let step)? = marks?.own, step > 0, marks?.low == true || marks?.high == true { return ((a / step).rounded(.down) * step, (b / step).rounded(.up) * step) }
        var n = Measures.ticks
        if case .automatic(let wanted?, _)? = marks?.own { n = wanted }
        let all = Ticks.numbers(a, b, about: n, outside: true)
        return (all.first ?? a, all.last ?? b)
    }
    /// From the last mark before two moments to the first one after them.
    private func around(_ a: Double, _ b: Double, _ marks: AxisMarkValues?, _ c: Calendar) -> (Double, Double) {
        let (from, to) = (Date(timeIntervalSinceReferenceDate: a), Date(timeIntervalSinceReferenceDate: b))
        var pace: Ticks.Pace?, calendar = c
        switch marks?.own { case .steps(let part, let count, let own): pace = Ticks.Pace(part: part, count: count, seconds: 0); calendar = own ?? c; case .automatic(let n, _): pace = Ticks.moments(from, to, about: n ?? Measures.ticks, c).1; default: break }
        let all = pace.map { Ticks.moments(from, to, $0, calendar, outside: true) } ?? []
        return ((all.first ?? from).timeIntervalSinceReferenceDate, (all.last.map { max($0, to) } ?? to).timeIntervalSinceReferenceDate)
    }
    /// The first values that the app asked for on an axis.
    private func said(_ a: Axis, of way: Said.Way) -> AxisMarkValues? {
        guard case .these(let c) = way.axis else { return nil }
        var all: [Marking] = []
        for one in c { markingsOf(one, AxisLook(), &all) }
        return all.first { $0.values.low != nil || $0.values.high != nil }?.values ?? all.first?.values
    }

    // MARK: Axes

    struct Mark { let datum: Datum, parts: [Part], index: Int, next: Datum? }
    struct Axis_ { let position: AxisMarkPosition, preset: AxisMarkPreset, marks: [Mark], pace: Ticks.Pace? }
    private func axis(_ a: Axis, _ s: Scale) -> [Axis_] {
        let way = a == .horizontal ? said.x : said.y
        var all: [Marking] = []
        // Nothing is anywhere on it: a pie, a rule across all of the plot.
        if way.scale.domain == nil, !marks.indices.contains(where: { !side($0, a).told.isEmpty }) { return [] }
        switch way.axis { case .none: return []; case .usual: markingsOf(AxisMarks(), AxisLook(), &all); case .these(let c): for one in c { markingsOf(one, AxisLook(), &all) } }
        return all.map { m in
            let (values, pace) = values(m.values, s, long.map { $0.axis == a ? Double($0.by) : 1 } ?? 1)
            return Axis_(position: m.position, preset: m.preset, marks: values.enumerated().map { i, d in Mark(datum: d, parts: m.parts(AxisValue(index: i, count: values.count, own: d)), index: i, next: i + 1 < values.count ? values[i + 1] : nil) }, pace: pace)
        }
    }
    /// `by`: how many times as long as what is seen of it the scale is.
    private func values(_ v: AxisMarkValues, _ s: Scale, _ by: Double) -> ([Datum], Ticks.Pace?) {
        let (a, b) = (min(s.low, s.high), max(s.low, s.high))
        func about(_ n: Int?) -> Int { Int((Double(n ?? Measures.ticks) * by).rounded()) }
        func moment(_ t: Double) -> Date { Date(timeIntervalSinceReferenceDate: t) }
        switch v.own {
        case .these(let all): return (all, nil)
        case .automatic(let n, let least):
            if s.isNames { return (s.names, nil) }
            if s.isMoment { let (all, p) = Ticks.moments(moment(a), moment(b), about: about(n), s.calendar); return (all.map { .moment($0) }, p) }
            if case .log = s.law { var all: [Datum] = [], p = log10(a).rounded(.up); while p <= log10(b) + 1e-9 { all.append(.number(pow(10, p))); p += 1 }; return (all, nil) }
            return (Ticks.numbers(a, b, about: about(n), least: max(least ?? 0, s.isWhole ? 1 : 0)).map { .number($0) }, nil)
        case .stride(let step): return (Ticks.multiples(step, a, b).map { .number($0) }, nil)
        case .steps(let part, let count, let c): let p = Ticks.Pace(part: part, count: count, seconds: 0); return (Ticks.moments(moment(a), moment(b), p, c ?? s.calendar).map { .moment($0) }, p)
        }
    }

    // MARK: Room

    private func arrange() {
        var r = CGRect(origin: .zero, size: room)
        if let l = legend(r.width) {
            let s = _measured(l.view, env, ProposedViewSize(width: r.width, height: nil))
            views.append(Shown(view: l.view, at: CGRect(x: 0, y: room.height - s.height, width: r.width, height: s.height)))
            r.size.height -= s.height + l.spacing
        }
        for (i, a) in [Axis.horizontal, .vertical].enumerated() {
            for t in (i == 0 ? said.x : said.y).titles {
                let v = t.view.font(.caption).foregroundStyle(.secondary), s = _measured(v, env), gap = t.spacing ?? Measures.title
                let side = t.position.isAutomatic ? (a == .horizontal ? AnnotationPosition.bottom : .top) : t.position, align = t.alignment ?? (a == .horizontal ? .leading : .trailing)
                _ = align
                if side.y > 0 { views.append(Shown(view: AnyView(v), at: CGRect(x: r.minX, y: r.maxY - s.height, width: s.width, height: s.height))); r.size.height -= s.height + gap }
                else if side.y < 0 { views.append(Shown(view: AnyView(v), at: CGRect(x: r.maxX - s.width, y: r.minY, width: s.width, height: s.height))); r.origin.y += s.height + gap; r.size.height -= s.height + gap }
            }
        }
        // How many words there are depends on the room that they leave: once more with what the first turn found.
        var plot = r, xs: [Axis_] = [], ys: [Axis_] = []
        for _ in 0..<2 {
            x.start = plot.minX; x.end = plot.maxX; y.start = plot.maxY; y.end = plot.minY
            if y.isNames { swap(&y.start, &y.end) }
            xs = axis(.horizontal, x); ys = axis(.vertical, y)
            plot = r
            for one in ys {
                let w = styled(said.y, one, CGSize(width: size(one).width, height: plot.height)).width
                if one.position == .leading { plot.origin.x += w; plot.size.width -= w } else { plot.size.width -= w }
            }
            for one in xs {
                let h = styled(said.x, one, CGSize(width: plot.width, height: size(one).height)).height
                if one.position == .top { plot.origin.y += h; plot.size.height -= h } else { plot.size.height -= h }
            }
            plot.size.width = max(0, plot.width); plot.size.height = max(0, plot.height)
        }
        self.plot = plot
        field = plot.size
        if let (a, k) = long { if a == .horizontal { field.width *= k } else { field.height *= k } }
        func ends(_ s: inout Scale, _ said: ScaleSaid, _ length: CGFloat, down: Bool) {
            let e = said.ends ?? (0, 0, nil), from = e.start, to = e.far ?? length - e.end
            (s.start, s.end) = down ? (length - from, length - to) : (from, to)
        }
        // From here on places are in the plot.
        ends(&x, said.x.scale, field.width, down: false)
        ends(&y, said.y.scale, field.height, down: !y.isNames)
        // Upwards the last of it is seen first.
        if rolls == .vertical, !y.isNames { lift = field.height - plot.height }
        for one in xs { write(one, x, .horizontal) }
        for one in ys { write(one, y, .vertical) }
    }
    /// The way that it scrolls, if what it shows at once is less than all of it.
    var rolls: Axis? { long?.axis }
    /// How much of the field is above the plot before anybody scrolls.
    private(set) var lift: CGFloat = 0
    private var long: (axis: Axis, by: CGFloat)? {
        let all = [(Axis.horizontal, said.x, x), (.vertical, said.y, y)].filter { $0.1.scrolls }
        guard !all.isEmpty else { return nil }
        if all.count > 1 { unready("a chart that scrolls both ways") }
        let (a, way, s) = all[0], whole = s.isNames ? Double(s.names.count) : abs(s.high - s.low)
        guard let seen = way.seen, seen > 0, whole > seen else { return nil }
        return (a, CGFloat(whole / seen))
    }
    private func text(_ l: Part.Label, _ d: Datum, _ s: Scale, _ pace: Ticks.Pace?) -> Text? {
        switch l.own {
        case .view: return nil
        case .words(let f): return f(d).map { Text(verbatim: $0) }
        case .usual:
            switch d {
            case .name(let n): return Text(verbatim: n)
            case .number(let n): return Text(verbatim: n.formatted(.number.locale(env.locale)))
            case .moment(let m): return Text(verbatim: Measures.words(m, pace, env, s.calendar))
            }
        }
    }
    private func measure(_ l: Part.Label, _ look: AxisLook, _ d: Datum, _ s: Scale, _ pace: Ticks.Pace?) -> CGSize {
        if case .view(let v) = l.own { return _measured(v.font(look.font ?? .caption), env) }
        return text(l, d, s, pace).map { _measured($0.font(look.font ?? .caption), env) } ?? .zero
    }
    private func turned(_ l: Part.Label, _ s: CGSize) -> CGSize { l.turn == .vertical || l.turn == .verticalReversed ? CGSize(width: s.height, height: s.width) : s }
    /// What is left of it once the app had it in its hand.
    private func styled(_ way: Said.Way, _ a: Axis_, _ s: CGSize) -> CGSize {
        guard let style = way.style else { return s }
        let across = a.position == .leading || a.position == .trailing
        return _measured(style(ChartAxisContent(across: across, thick: across ? s.width : s.height)), env, across ? ProposedViewSize(width: nil, height: s.height) : ProposedViewSize(width: s.width, height: nil))
    }
    /// How much an axis takes beside the plot.
    private func size(_ a: Axis_) -> CGSize {
        var out = CGSize.zero
        let upright = a.position == .top || a.position == .bottom
        for m in a.marks { for p in m.parts {
            switch p.kind {
            case .grid: break
            case .tick(let l, _): let n = Measures.tick(l); out.width = max(out.width, n); out.height = max(out.height, n)
            case .label(let l):
                // Inside the plot, or told not to, words take no room from it.
                if l.offsets == false || a.preset == .inset { continue }
                let s = turned(l, measure(l, p.look, m.datum, upright ? x : y, a.pace))
                out.width = max(out.width, s.width + (l.x ?? Measures.beside)); out.height = max(out.height, s.height + (l.y ?? Measures.below))
            }
        } }
        return out
    }
    private func write(_ a: Axis_, _ s: Scale, _ way: Axis) {
        let first = a.position == .leading || a.position == .top, style = (way == .horizontal ? said.x : said.y).style
        let side: Edge = way == .horizontal ? first ? .top : .bottom : first ? .leading : .trailing
        if let style {
            let own = size(a), full = styled(way == .horizontal ? said.x : said.y, a, way == .horizontal ? CGSize(width: plot.width, height: own.height) : CGSize(width: own.width, height: plot.height))
            let long = way == rolls ? field : plot.size
            strips.append(Strip(side: side, at: way == .horizontal ? CGRect(x: plot.minX, y: first ? plot.minY - full.height : plot.maxY, width: long.width, height: full.height) : CGRect(x: first ? plot.minX - full.width : plot.maxX, y: plot.minY, width: full.width, height: long.height), thick: way == .horizontal ? own.height : own.width, rolls: rolls == way, style: style))
        }
        let edge = way == .horizontal ? CGRect(x: plot.minX, y: plot.minY, width: way == rolls ? field.width : plot.width, height: plot.height) : CGRect(x: plot.minX, y: plot.minY, width: plot.width, height: way == rolls ? field.height : plot.height)
        func wire(_ p: CGPoint, _ q: CGPoint, _ w: StrokeStyle, _ look: AxisLook) { let (x, y) = (look.shift.width, look.shift.height); wires.append(Wire(from: CGPoint(x: p.x + x, y: p.y + y), to: CGPoint(x: q.x + x, y: q.y + y), stroke: w, ink: look.ink ?? Measures.faint, rolls: rolls == way)) }
        var said: [Said_] = []
        for m in a.marks {
            guard let at = s.at(m.datum) else { continue }
            // From here to the next one: half of it is the middle of a day, or of whatever goes from mark to mark.
            let span: (CGFloat, CGFloat)? = s.isNames ? (at - s.step / 2, at + s.step / 2) : { let far = m.next.flatMap { s.at($0) } ?? s.end; return abs(far - at) < 0.5 ? nil : (at, far) }()
            let middle = span.map { ($0.0 + $0.1) / 2 }
            for p in m.parts {
                // Names are in the middle of their steps unless somebody says otherwise, and all others where they are.
                let centred = p.centred ?? s.isNames
                guard let at = centred ? middle : s.isNames ? span!.0 : at else { continue }
                switch p.kind {
                case .grid(let stroke):
                    if s.isNames && stroke == nil && p.look.ink == nil && p.centred == nil { continue }
                    let w = stroke ?? Measures.grid
                    if way == .horizontal { wire(CGPoint(x: plot.minX + at, y: plot.minY), CGPoint(x: plot.minX + at, y: plot.maxY), w, p.look) } else { wire(CGPoint(x: plot.minX, y: plot.minY + at), CGPoint(x: plot.maxX, y: plot.minY + at), w, p.look) }
                case .tick(let l, let stroke):
                    let n = Measures.tick(l), w = stroke ?? Measures.grid
                    guard n > 0 else { continue }
                    if way == .horizontal { let y = first ? plot.minY : plot.maxY; wire(CGPoint(x: plot.minX + at, y: y), CGPoint(x: plot.minX + at, y: y + (first ? -n : n)), w, p.look) }
                    else { let x = first ? plot.minX : plot.maxX; wire(CGPoint(x: x, y: plot.minY + at), CGPoint(x: x + (first ? -n : n), y: plot.minY + at), w, p.look) }
                case .label(let l):
                    let own = measure(l, p.look, m.datum, s, a.pace), size = turned(l, own), gapX = l.x ?? Measures.beside, gapY = l.y ?? Measures.below
                    var r = CGRect(origin: .zero, size: size), room: CGFloat?
                    // Which point of the words is at the mark: above and below the plot only the side that it is at counts, beside it how high.
                    if way == .horizontal {
                        let x = l.anchor?.x ?? (centred ? 0.5 : 0)
                        r.origin = CGPoint(x: plot.minX + at - x * size.width + (1 - 2 * x) * gapX, y: first == (a.preset == .inset) ? (first ? plot.minY + gapY : plot.maxY + gapY) : (first ? plot.minY - gapY - size.height : plot.maxY - gapY - size.height))
                        if a.preset == .aligned { r.origin.x = m.index == 0 ? plot.minX + at : m.next == nil ? plot.minX + at - size.width : plot.minX + at - size.width / 2 }
                        if centred, s.isNames { room = s.step }
                    } else {
                        r.origin = CGPoint(x: first == (a.preset == .inset) ? (first ? plot.minX + gapX : plot.maxX + gapX) : (first ? plot.minX - gapX - size.width : plot.maxX - gapX - size.width), y: plot.minY + at - (l.anchor?.y ?? 0.5) * size.height)
                        if a.preset == .aligned { r.origin.y = min(max(r.minY, edge.minY), max(edge.minY, edge.maxY - size.height)) }
                    }
                    said.append(Said_(at: r, own: own, label: l, mark: m, look: p.look, room: room))
                }
            }
        }
        line(&said, along: way, a)
        for one in kept(said, along: way) {
            let r = one.at.offsetBy(dx: one.look.shift.width, dy: one.look.shift.height), turn = one.label.turn == .vertical ? 90.0 : one.label.turn == .verticalReversed ? -90 : 0
            if case .view(let v) = one.label.own {
                let v = v.font(one.look.font ?? .caption).foregroundStyle(secondary(or: one.look.ink))
                views.append(Shown(view: turn == 0 ? AnyView(v) : AnyView(v.fixedSize().rotationEffect(.degrees(turn))), at: r, rolls: rolls == way, side: style == nil ? nil : side))
            } else if let t = text(one.label, one.mark.datum, s, a.pace) {
                // Cut to its step
                if turn == 0, one.at.width < one.own.width { views.append(Shown(view: AnyView(t.font(one.look.font ?? .caption).foregroundStyle(secondary(or: one.look.ink)).lineLimit(1)), at: r, rolls: rolls == way, side: style == nil ? nil : side)); continue }
                words.append(Word(text: t, at: r, ink: one.look.ink, font: one.look.font, rolls: rolls == way, side: style == nil ? nil : side, turn: turn))
            }
        }
    }
    /// The words of one mark, before it is known whether there is room for them.
    private struct Said_ { var at: CGRect; let own: CGSize, label: Part.Label, mark: Mark, look: AxisLook, room: CGFloat? }
    /// Words of several lengths beside a plot stand at one edge.
    private func line(_ all: inout [Said_], along way: Axis, _ a: Axis_) {
        guard way == .vertical else { return }
        let wide = all.map(\.at.width).max() ?? 0
        for i in all.indices {
            let how = all[i].label.several?.horizontal, first = a.position == .leading, room = wide - all[i].at.width
            let from = first ? all[i].at.maxX - wide : all[i].at.minX
            switch how { case nil: break; case .leading: all[i].at.origin.x = from; case .center: all[i].at.origin.x = from + room / 2; default: all[i].at.origin.x = from + room }
        }
    }
    /// Of words that would lie over each other the first stays, or the one that says it is more important. Names are cut to their steps instead.
    private func kept(_ all: [Said_], along way: Axis) -> [Said_] {
        var out: [Said_] = [], rest: [(i: Int, first: Int, gap: CGFloat)] = []
        for (i, one) in all.enumerated() {
            switch one.label.collision.own {
            case .disabled: out.append(one)
            case .greedy(let first, let gap): rest.append((i, first, gap ?? 0))
            case .truncate, .automatic:
                guard let room = one.room else { if case .automatic = one.label.collision.own { rest.append((i, 0, 0)) } else { out.append(one) }; continue }
                var cut = one
                if one.label.turn == .automatic || one.label.turn == .horizontal, one.at.width > room { cut.at = CGRect(x: one.at.midX - room / 2, y: one.at.minY, width: room, height: one.at.height) }
                out.append(cut)
            }
        }
        var taken: [CGRect] = []
        for one in rest.enumerated().sorted(by: { ($1.element.first, $0.offset) < ($0.element.first, $1.offset) }).map(\.element) {
            let r = all[one.i].at, wide = way == .horizontal ? r.insetBy(dx: -one.gap, dy: 0) : r.insetBy(dx: 0, dy: -one.gap)
            if !taken.contains(where: { $0.insetBy(dx: 0.01, dy: 0.01).intersects(wide) }) { taken.append(r); out.append(all[one.i]) }
        }
        return out
    }

    // MARK: The legend

    private func legend(_ width: CGFloat) -> (view: AnyView, spacing: CGFloat)? {
        if case .none = said.legend { return nil }
        if case .at(_, _, let gap, let own?) = said.legend { return (own, gap ?? Measures.legend) }
        guard case .names(let all) = inks.domain, !all.isEmpty else { return nil }
        let inks = inks, rows = all.map { d in (String(describing: word(d)), inks.ink(d)) }
        return (AnyView(Keys(all: rows)), Measures.legend)
    }
    func word(_ d: Datum) -> String { switch d { case .name(let s): s; case .number(let n): n.formatted(.number.locale(env.locale)); case .moment(let m): m.formatted(Date.FormatStyle(date: .abbreviated, time: .omitted, locale: env.locale)) } }

    // MARK: Forms

    /// The lanes that `position(by:)` makes of a step, and which of them a mark is in.
    private func lane(_ m: One, _ a: Axis, _ from: CGFloat, _ to: CGFloat) -> (CGFloat, CGFloat) {
        var (from, to) = (from, to)
        for p in m.look.places where p.axis == nil || p.axis == a {
            if lanes[a] == nil { var all: [Datum] = []; for m in marks { for q in m.look.places where !all.contains(q.by.from) { all.append(q.by.from) } }; lanes[a] = all }
            let all = lanes[a]!, i = all.firstIndex(of: p.by.from) ?? 0, whole = p.span.of(to - from, or: (to - from) * 1), pad = (to - from - whole) / 2, each = whole / CGFloat(max(1, all.count))
            (from, to) = (from + pad + CGFloat(i) * each, from + pad + CGFloat(i + 1) * each)
        }
        return (from, to)
    }
    /// From where to where a mark goes, in the plot.
    private func extent(_ i: Int, _ a: Axis) -> (CGFloat, CGFloat)? {
        let m = marks[i], s = a == .horizontal ? x : y, length = a == .horizontal ? field.width : field.height, size = a == .horizontal ? m.width : m.height
        if let e = ends[i], (a == .vertical) == upright[i] { return (s.at(e.0), s.at(e.1)) }
        switch side(i, a) {
        case .at(let t):
            let isLong = m.kind == .bar || m.kind == .rectangle
            if let (p, q) = s.band(t) {
                let (p, q) = (min(p, q), max(p, q)), (l, h) = lane(m, a, p, q), w = isLong ? size.of(h - l, or: (h - l) * (m.kind == .rectangle ? 1 : Measures.bar)) : 0
                return ((l + h - w) / 2, (l + h + w) / 2)
            }
            guard let c = s.at(t) else { return nil }
            let w = isLong ? size.of(near(a), or: near(a) * (m.kind == .rectangle ? 1 : Measures.bar)) : 0
            let (l, h) = lane(m, a, c - w / 2, c + w / 2)
            return (l, h)
        case .between(let p, let q): return s.at(p).flatMap { p in s.at(q).map { (p, $0) } }
        case .fixed(let p, let q): return m.kind == .point || m.kind == .rule && p == q && p != nil ? (p ?? length / 2, q ?? length / 2) : (p ?? 0, q ?? length)
        case .none: return (0, length)
        }
    }
    private var nears: [Axis: CGFloat] = [:]
    /// How far the nearest two values of an axis are from each other.
    private func near(_ a: Axis) -> CGFloat {
        if let n = nears[a] { return n }
        let s = a == .horizontal ? x : y, all = Set(marks.indices.flatMap { side($0, a).told.compactMap { $0.from.along } }).sorted()
        let n = zip(all, all.dropFirst()).map { abs(s.at($1) - s.at($0)) }.min() ?? 20
        nears[a] = n
        return n
    }
    private func draw() {
        struct Key: Hashable { let kind: Int, parts: [Datum?] }
        var lines: [Key: Int] = [:], through: [[Int]] = [], order: [(z: Double, at: Int, line: Int?)] = []
        for (i, m) in marks.enumerated() {
            guard m.kind == .line || m.kind == .area else { order.append((m.look.z, i, nil)); continue }
            let key = Key(kind: m.kind == .line ? 0 : 1, parts: [m.series?.from, m.look.inkBy?.from, m.look.symbolBy?.from, m.look.lineBy?.from] + m.look.places.map(\.by.from))
            if let k = lines[key] { through[k].append(i) } else { lines[key] = through.count; order.append((m.look.z, i, through.count)); through.append([i]) }
        }
        for one in order.enumerated().sorted(by: { ($0.element.z, $0.offset) < ($1.element.z, $1.offset) }).map(\.element) {
            if let l = one.line { line(through[l]) } else if marks[one.at].kind == .sector { sector(one.at) } else { single(one.at) }
        }
        for n in notes { note(n) }
    }
    private func ink(_ l: Look) -> any ShapeStyle { l.inkBy.map { inks.ink($0.from) } ?? l.ink ?? TintShapeStyle() }
    private func add(_ p: Path, _ m: One, _ marks: [Int], stroke: StrokeStyle? = nil) {
        forms.append(Form(path: p, ink: ink(m.look), stroke: stroke, opacity: m.look.opacity, effects: m.look.effects, z: m.look.z, marks: marks, room: m.look.alignsWithPlot ? CGRect(origin: .zero, size: field) : nil))
    }
    private func single(_ i: Int) {
        let m = marks[i]
        guard var (l, r) = extent(i, .horizontal), var (a, b) = extent(i, .vertical) else { return }
        l += m.look.shift.x0; r += m.look.shift.x1; a += m.look.shift.y0; b += m.look.shift.y1
        let box = CGRect(x: min(l, r), y: min(a, b), width: abs(r - l), height: abs(b - a))
        boxes[i] = box
        switch m.kind {
        case .bar, .rectangle:
            let radius = m.look.corner ?? (m.kind == .bar ? Measures.corner : 0)
            add(radius > 0 ? Path(roundedRect: box, cornerRadius: min(radius, box.width / 2, box.height / 2), style: m.look.cornerStyle) : Path(box), m, [i])
        case .rule:
            var p = Path()
            p.move(to: CGPoint(x: l, y: a)); p.addLine(to: CGPoint(x: r, y: b))
            let s = stroke(m.look) ?? StrokeStyle(lineWidth: Measures.rule)
            add(p, m, [i], stroke: s)
        case .point: boxes[i] = sign(i, CGPoint(x: box.midX, y: box.midY))
        default: break
        }
    }
    private func stroke(_ l: Look) -> StrokeStyle? { l.lineBy.flatMap { strokes.stroke($0.from) } ?? l.line }
    /// The sign of a point, and the room that it takes.
    @discardableResult private func sign(_ i: Int, _ at: CGPoint) -> CGRect {
        let m = marks[i], s = m.look.sizeBy.map { CGSize(area: sizes.size($0.from)) } ?? m.look.size ?? CGSize(area: m.kind == .point ? Measures.point : Measures.knot)
        let box = CGRect(x: at.x - s.width / 2, y: at.y - s.height / 2, width: s.width, height: s.height)
        let sign = m.look.symbolBy.map { .shape(signs.sign($0.from)) } ?? m.look.symbol ?? Sign.shape(BasicChartSymbolShape.circle)
        switch sign {
        case .shape(let s): add(s.path(in: box), m, [i])
        case .view(let v):
            let n = _measured(v, env), r = CGRect(x: at.x - n.width / 2, y: at.y - n.height / 2, width: n.width, height: n.height)
            forms.append(Form(path: Path(), ink: ink(m.look), opacity: m.look.opacity, effects: [], z: m.look.z, marks: [i], view: (v, r)))
            return r
        }
        return box
    }
    private func line(_ all: [Int]) {
        let first = marks[all[0]], up = upright[all[0]], along: Axis = first.kind == .area && !up ? .vertical : .horizontal
        var a: [CGPoint] = [], b: [CGPoint] = [], shown: [Int] = []
        for i in all {
            guard let h = extent(i, .horizontal), let v = extent(i, .vertical) else { continue }
            let s = marks[i].look.shift
            shown.append(i)
            if first.kind == .line { a.append(CGPoint(x: h.0 + s.x0, y: v.0 + s.y0)) }
            else if up { a.append(CGPoint(x: h.0 + s.x0, y: v.1 + s.y1)); b.append(CGPoint(x: h.0 + s.x0, y: v.0 + s.y0)) }
            else { a.append(CGPoint(x: h.1 + s.x1, y: v.0 + s.y0)); b.append(CGPoint(x: h.0 + s.x0, y: v.0 + s.y0)) }
        }
        guard !a.isEmpty else { return }
        let way = first.look.way ?? .linear
        var p = Path()
        p.move(to: a[0]); p.go(a, way, along: along)
        if first.kind == .area { let back = Array(b.reversed()); p.addLine(to: back[0]); p.go(back, way.turned, along: along); p.closeSubpath(); add(p, first, shown) }
        else { add(p, first, shown, stroke: stroke(first.look) ?? StrokeStyle(lineWidth: Measures.line, lineCap: .round, lineJoin: .round)) }
        for (k, i) in shown.enumerated() {
            boxes[i] = first.kind == .line ? CGRect(x: a[k].x, y: a[k].y, width: 0, height: 0) : CGRect(x: min(a[k].x, b[k].x), y: min(a[k].y, b[k].y), width: abs(a[k].x - b[k].x), height: abs(a[k].y - b[k].y))
            if marks[i].look.symbol != nil || marks[i].look.symbolBy != nil { sign(i, a[k]) }
        }
    }
    private lazy var turns: [(Double, Double)?] = {
        var at = 0.0, out: [(Double, Double)?] = []
        for m in marks { if m.kind == .sector, let n = m.angle?.from.along { out.append((at, at + n)); at += n } else { out.append(nil) } }
        return at > 0 ? out.map { $0.map { ($0.0 / at, $0.1 / at) } } : out
    }()
    var pie: (mid: CGPoint, radius: CGFloat) { (CGPoint(x: field.width / 2, y: field.height / 2), min(field.width, field.height) / 2) }
    private func sector(_ i: Int) {
        guard let t = turns[i] else { return }
        let m = marks[i], (mid, whole) = pie
        let outer = m.outer.of(whole, or: whole), inner: CGFloat = switch m.inner.own { case .automatic: 0; case .ratio(let r): whole * r; case .inset(let n): max(0, whole - n); case .fixed(let n): n }
        let from = t.0 * 2 * .pi - .pi / 2, to = t.1 * 2 * .pi - .pi / 2
        let p = Path(sector: mid, inner, outer, from, to, inset: m.inset ?? 0, corner: m.look.corner ?? 0)
        boxes[i] = p.boundingRect
        add(p, m, [i])
    }

    // MARK: Notes

    private func note(_ n: Note) {
        let box = n.marks.reduce(CGRect.null) { boxes[$1].isNull ? $0 : $0.union(boxes[$1]) }
        guard !box.isNull else { return }
        let v = n.view(AnnotationContext(targetSize: box.size)), s = _measured(v, env), gap = n.spacing ?? Measures.note, p = n.position
        let a = n.alignment ?? .center, d: (Alignment) -> (CGFloat, CGFloat) = { a in (a.horizontal == .leading ? 0 : a.horizontal == .trailing ? 1 : 0.5, a.vertical == .top ? 0 : a.vertical == .bottom ? 1 : 0.5) }, k = d(a)
        var r = CGRect(origin: .zero, size: s)
        r.origin.x = p.x < 0 ? box.minX - gap - s.width : p.x > 0 ? box.maxX + gap : box.minX + (box.width - s.width) * k.0
        r.origin.y = p.y < 0 ? box.minY - gap - s.height : p.y > 0 ? box.maxY + gap : box.minY + (box.height - s.height) * k.1
        r = r.offsetBy(dx: plot.minX, dy: plot.minY)
        let all = CGRect(origin: .zero, size: room)
        func limits(_ s: AnnotationOverflowResolution.Strategy) -> CGRect? { switch s.own { case .fit(let b): b == .chart ? all : plot; case .automatic: all; default: nil } }
        if let l = limits(n.overflow.x) { r.origin.x = max(l.minX, min(r.minX, l.maxX - r.width)) }
        if let l = limits(n.overflow.y) { r.origin.y = max(l.minY, min(r.minY, l.maxY - r.height)) }
        views.append(Shown(view: v, at: r, rolls: rolls != nil))
    }
}
func secondary(or s: (any ShapeStyle)?) -> AnyShapeStyle { if let s { return AnyShapeStyle(s) }; return AnyShapeStyle(HierarchicalShapeStyle.secondary) }
extension Axis { var other: Axis { self == .horizontal ? .vertical : .horizontal } }
extension InterpolationMethod { /// The same way, gone back.
    var turned: Self { self == .stepStart ? .stepEnd : self == .stepEnd ? .stepStart : self } }
extension Path {
    /// A piece of a ring, from one angle to another, with its sides moved in by `inset` and its corners round.
    init(sector mid: CGPoint, _ inner: CGFloat, _ outer: CGFloat, _ a: Double, _ b: Double, inset: CGFloat, corner: CGFloat) {
        self.init()
        func at(_ r: CGFloat, _ t: Double) -> CGPoint { CGPoint(x: mid.x + r * CGFloat(cos(t)), y: mid.y + r * CGFloat(sin(t))) }
        func off(_ r: CGFloat) -> Double { r > 0 ? asin(min(1, Double(inset / r))) : 0 }
        let (o0, o1) = (a + off(outer), b - off(outer))
        guard o1 > o0, outer > 0 else { return }
        if inner <= 0 {
            let tip = b - a < .pi ? CGPoint(x: mid.x + inset / CGFloat(sin((b - a) / 2)) * CGFloat(cos((a + b) / 2)), y: mid.y + inset / CGFloat(sin((b - a) / 2)) * CGFloat(sin((a + b) / 2))) : mid
            move(to: inset > 0 ? tip : mid)
            addLine(to: at(outer, o0)); addArc(center: mid, radius: outer, startAngle: .radians(o0), endAngle: .radians(o1), clockwise: false)
            closeSubpath()
            return
        }
        let half = CGFloat(sin(min((b - a) / 2, .pi / 2))), most = min(corner, (outer - inner) / 2)
        // A corner is a piece of a circle that touches the ring and the side, so its middle is that far from both.
        let co = max(0, min(most, (outer * half - inset) / (1 + half))), ci = half < 1 ? max(0, min(most, (inner * half - inset) / (1 - half))) : most
        let (so, si) = (Double(asin(min(1, (inset + co) / (outer - co)))), Double(asin(min(1, (inset + ci) / (inner + ci)))))
        func round(_ r: CGFloat, _ t: Double, _ c: CGFloat, _ from: Double, _ to: Double) { if c > 0 { addArc(center: at(r, t), radius: c, startAngle: .radians(from), endAngle: .radians(to), clockwise: false) } }
        addArc(center: mid, radius: outer, startAngle: .radians(a + so), endAngle: .radians(b - so), clockwise: false)
        round(outer - co, b - so, co, b - so, b + .pi / 2)
        round(inner + ci, b - si, ci, b + .pi / 2, b - si + .pi)
        addArc(center: mid, radius: inner, startAngle: .radians(b - si), endAngle: .radians(a + si), clockwise: true)
        round(inner + ci, a + si, ci, a + si + .pi, a + .pi * 3 / 2)
        round(outer - co, a + so, co, a - .pi / 2, a + so)
        closeSubpath()
    }
}

/// What a scale makes of values that are no places: a colour, a sign, a kind of line, a size.
struct Kinds {
    enum Domain { case none, names([Datum]), lengths(Double, Double) }
    let said: ScaleSaid, domain: Domain
    private let index: [Datum: Int]
    init(_ s: ScaleSaid, _ all: [Told]) {
        said = s
        var given: [Datum]?
        switch s.domain?.own { case .these(let d): given = d; case .ends(let a, let b): given = [a, b]; default: break }
        let lengths = s.type?.own != .category && (given?.first ?? all.first?.from)?.along != nil && { if case .these = s.domain?.own { false } else { true } }()
        if all.isEmpty && given == nil { (domain, index) = (.none, [:]); return }
        if lengths {
            let v = (given ?? all.map(\.from)).compactMap(\.along)
            (domain, index) = (.lengths(given == nil ? min(0, v.min() ?? 0) : v.first ?? 0, given == nil ? v.max() ?? 1 : v.last ?? 1), [:])
            return
        }
        var names: [Datum] = [], at: [Datum: Int] = [:]
        for d in (given ?? []) + all.map(\.from) where at[d] == nil { at[d] = names.count; names.append(d) }
        (domain, index) = (.names(names), at)
    }
    private func part(_ d: Datum) -> Double { if case .lengths(let a, let b) = domain, let v = d.along, a != b { return max(0, min(1, (v - a) / (b - a))) }; return 0 }
    func ink(_ d: Datum) -> any ShapeStyle {
        if let v = said.of?(d) as? any ShapeStyle { return v }
        if case .lengths = domain { return Measures.heat(said.all?.first as? Gradient ?? (said.all as? [Color]).map { Gradient(colors: $0) } ?? Measures.heat, part(d)) }
        let i = index[d] ?? 0
        if let all = said.all as? [any ShapeStyle], !all.isEmpty { return all[i % all.count] }
        return Measures.colours[i % Measures.colours.count]
    }
    func sign(_ d: Datum) -> any ChartSymbolShape {
        if let v = said.of?(d) as? any ChartSymbolShape { return v }
        let i = index[d] ?? 0
        if let all = said.all as? [any ChartSymbolShape], !all.isEmpty { return all[i % all.count] }
        return BasicChartSymbolShape.all[i % BasicChartSymbolShape.all.count]
    }
    func stroke(_ d: Datum) -> StrokeStyle? {
        if let v = said.of?(d) as? StrokeStyle { return v }
        let all = said.all as? [StrokeStyle] ?? Measures.strokes
        return all.isEmpty ? nil : all[(index[d] ?? 0) % all.count]
    }
    func size(_ d: Datum) -> CGFloat {
        if let v = said.of?(d) as? CGFloat { return v }
        if case .lengths = domain { let r = said.all?.first as? ClosedRange<CGFloat> ?? Measures.sizes; return r.lowerBound + (r.upperBound - r.lowerBound) * CGFloat(part(d)) }
        let all = said.all as? [CGFloat] ?? [], i = index[d] ?? 0
        return all.isEmpty ? Measures.point * CGFloat(i + 1) : all[i % all.count]
    }
}
