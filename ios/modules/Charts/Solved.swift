@_spi(Modules) import SwiftUI

// A chart of one size: the scales that its marks ask for, the room that words take, and where everything is.

/// What a chart draws for one mark, or for all those that a line goes through.
struct Form {
    var path: Path, ink: any ShapeStyle, stroke: StrokeStyle?, opacity: Double, effects: [(id: Int, what: Effect)], z: Double, marks: [Int]
    /// Where the style begins and ends, when that isn't the form's own box.
    var room: CGRect?
    var view: (AnyView, CGRect)?
    /// A sign on a line, which is the form before it or before the others of its signs, and hides that.
    var isKnot = false
}
/// Lines and words of the axes, and the app's own views among them; `way` is the axis that they belong to.
struct Wire { let from: CGPoint, to: CGPoint, stroke: StrokeStyle, ink: any ShapeStyle; let way: Axis }
struct Word { let text: Text, at: CGRect, ink: (any ShapeStyle)?, font: Font?; let way: Axis; var turn = 0.0 }
struct Shown { let view: AnyView, at: CGRect; var way: Axis?, rolls = false, isNote = false }

@MainActor final class Solved {
    let said: Said, env: EnvironmentValues, room: CGSize
    let marks: [One], notes: [Note]
    private(set) var x = Scale(.straight, 0, 1), y = Scale(.straight, 0, 1), plot = CGRect.zero
    private(set) var forms: [Form] = [], wires: [Wire] = [], words: [Word] = [], views: [Shown] = []
    /// As large as the plot, or longer the way that it scrolls: what is in it is at the same places as if nobody had scrolled.
    private(set) var field = CGSize.zero
    /// Where each mark is in the plot.
    private(set) var boxes: [CGRect]
    /// What stacking makes of the side of a mark that has a length.
    private var ends: [(Double, Double)?]
    private var upright: [Bool]
    /// The bars of a stack that have others past them
    private var covered: Set<Int> = []
    private(set) lazy var inks = Kinds(said.ink, marks.compactMap(\.look.inkBy))
    private(set) lazy var signs = Kinds(said.symbol, marks.compactMap(\.look.symbolBy), onLines: marks.contains { $0.kind == .line && $0.look.symbolBy != nil })
    private(set) lazy var strokes = Kinds(said.line, marks.compactMap(\.look.lineBy))
    private(set) lazy var sizes = Kinds(said.size, marks.compactMap(\.look.sizeBy), fromZero: true)
    private lazy var lanes: [Axis: [Datum]] = [:]
    /// From where to where the data goes on a scale that goes by it, and whether notes have made that longer.
    private var raw: [Axis: (Double, Double)] = [:], wide = false
    /// The plot stays what it was when notes make a scale longer, though the words of its marks may now be wider.
    private var kept: CGRect?
    /// The notes that are shown, each with its size.
    private lazy var noted: [(Note, (view: AnyView, size: CGSize))] = {
        // A line is one thing, and is noted where it begins.
        notes.filter { !$0.marks.allSatisfy(later.contains) && !isLost($0) }.map { ($0, sized($0)) }
    }()
    /// A note that lies over a point isn't to be seen at Apple's.
    private func isLost(_ n: Note) -> Bool { let p = n.position; return !p.isAutomatic && p.x == 0 && p.y == 0 && n.marks.allSatisfy { marks[$0].kind == .point } }
    /// The marks that a line goes to after its first one.
    private var later: Set<Int> = []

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
        // Notes ask for room, which is known when the plot is.
        for a in [Axis.horizontal, .vertical] { if let r = raw[a], let w = widened(a, r) { raw[a] = w; wide = true } }
        if wide {
            kept = plot
            (forms, wires, words, views) = ([], [], [], [])
            x = scale(.horizontal); y = scale(.vertical)
            arrange()
            draw()
        }
        for (v, n) in noted { place(v, n) }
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
                let v = how == .normalized && whole > 0 ? v / whole * 100 : v
                if v < 0 { ends[i] = (down, down + v); down += v } else { ends[i] = (up, up + v); up += v }
            }
            for sign in [1.0, -1] { covered.formUnion(zip(these, values).filter { $0.1 * sign > 0 }.dropLast().map(\.0)) }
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
        s.sinks = s.isMoment && a == .vertical && own.contains { $0.unit != nil }
        s.calendar = own.lazy.compactMap { $0.unit?.calendar }.first ?? env.calendar
        if let given {
            let all = given.compactMap(\.along)
            (s.low, s.high) = (all.first ?? 0, all.last ?? 1)
            return s
        }
        var low = Double.infinity, high = -Double.infinity
        for i in marks.indices { if let (p, q) = reach(i, a) { low = min(low, p, q); high = max(high, p, q) } }
        guard low <= high else { return s }
        if wide, let w = raw[a] { (low, high) = w }
        if case .log = law {} else if !s.isMoment, auto.zero ?? true { low = min(low, 0); high = max(high, 0) }
        raw[a] = (low, high)
        let marks = said(a, of: way)
        // Marks that the app names itself are all to be seen.
        var ends = s.isMoment
        if case .these(let all)? = marks?.own { ends = true; for v in all.compactMap(\.along) { low = min(low, v); high = max(high, v) } }
        // Numbers go to the next mark of the axis unless the axis says that they don't, and moments only when it says so.
        if case .none = way.axis { ends = true }
        let (down, up) = (marks?.low ?? !ends, marks?.high ?? !ends)
        if down || up { let (p, q) = s.isMoment ? around(low, high, marks, s.calendar) : rounded(low, high, &s, marks, way.scrolls ? way.seen : nil); if down { low = p }; if up { high = q } }
        if let f = auto.change { let all = f([s.isMoment ? .moment(Date(timeIntervalSinceReferenceDate: low)) : .number(low), s.isMoment ? .moment(Date(timeIntervalSinceReferenceDate: high)) : .number(high)]).compactMap(\.along); (low, high) = (all.first ?? low, all.last ?? high) }
        (s.low, s.high) = auto.reversed == true ? (high, low) : (low, high)
        return s
    }
    /// A domain that the data gives ends at marks of the axis.
    private func rounded(_ a: Double, _ b: Double, _ s: inout Scale, _ marks: AxisMarkValues?, _ seen: Double?) -> (Double, Double) {
        guard a != b else { return (a, a) }
        if case .log = s.law { return (pow(10, log10(a).rounded(.down)), pow(10, log10(b).rounded(.up))) }
        if case .symmetric = s.law { let all = Ticks.powers(a, b, outside: true); return (all.first!, all.last!) }
        if case .stride(let step)? = marks?.own, step > 0 { return ((a / step).rounded(.down) * step, (b / step).rounded(.up) * step) }
        var n = Measures.ticks, least = s.isWhole ? 1.0 : 0
        if case .automatic(let wanted, let step)? = marks?.own { n = wanted ?? n; least = max(step ?? 0, least) }
        // What scrolls has as many marks at once as if what is seen of it were all.
        let step = seen.flatMap { $0 < b - a ? Ticks.step(0, $0, about: n, least: least) : nil } ?? Ticks.step(a, b, about: n, least: least, outside: true), all = Ticks.multiples(step, a, b, outside: (true, true))
        s.step_ = (n, step)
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
    struct Axis_ {
        let way: Axis, position: AxisMarkPosition, preset: AxisMarkPreset, marks: [Mark], pace: Ticks.Pace?
        /// Names beside a plot are in it, unless the app asks for another way: on the line where their step begins, as always. At its end they are past it, and have no room of their own.
        var within = false
        /// Two of its moments would be called the same.
        var longer = false
        /// Very large and very small numbers are said with the power of ten that they have.
        var isFar: Bool { let all = numbers; return all.contains { $0 >= 1e6 } || (all.min() ?? 1) < 9.99e-5 }
        /// The decimals that are left then, at least one.
        var parts: Int { max(1, numbers.map { Measures.decimals($0 / pow(10, (log10($0) + 1e-9).rounded(.down))) }.max() ?? 1) }
        private var numbers: [Double] { marks.compactMap { if case .number(let n) = $0.datum, n != 0 { abs(n) } else { nil } } }
        /// All numbers of an axis have as many decimals as the one that needs the most of them.
        var decimals: Int { marks.map { if case .number(let n) = $0.datum { Measures.decimals(n) } else { 0 } }.max() ?? 0 }
    }
    func isNowhere(_ a: Axis) -> Bool { (a == .horizontal ? said.x : said.y).scale.domain == nil && !marks.indices.contains(where: { !side($0, a).told.isEmpty }) }
    private func axis(_ a: Axis, _ s: Scale) -> [Axis_] {
        let way = a == .horizontal ? said.x : said.y
        var all: [Marking] = []
        // Nothing is anywhere on it: a pie, a rule across all of the plot.
        if isNowhere(a) { return [] }
        switch way.axis { case .none: return []; case .usual: markingsOf(AxisMarks(), AxisLook(), &all); case .these(let c): for one in c { markingsOf(one, AxisLook(), &all) } }
        return all.map { m in
            let (values, pace) = values(m.values, s, long.map { $0.axis == a ? Double($0.by) : 1 } ?? 1)
            let isNames = a == .vertical && s.isNames, within = isNames && m.preset == .automatic
            let all = values.compactMap { if case .moment(let d) = $0 { Measures.words(d, pace, env, s.calendar) } else { nil } }
            return Axis_(way: a, position: isNames && m.position == .automatic ? .leading : m.position, preset: m.preset, marks: values.enumerated().map { i, d in Mark(datum: d, parts: m.parts(AxisValue(index: i, count: values.count, own: d)), index: i, next: i + 1 < values.count ? values[i + 1] : nil) }, pace: pace, within: within, longer: Set(all).count < all.count)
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
            if case .symmetric = s.law { return (Ticks.powers(a, b).map { .number($0) }, nil) }
            guard a < b else { return ([], nil) }
            let wanted = n ?? Measures.ticks, least = max(least ?? 0, s.isWhole ? 1 : 0), own = by > 1 ? Ticks.step(0, (b - a) / by, about: wanted, least: least) : s.step_.flatMap { $0.about == wanted ? $0.by : nil }
            return (Ticks.multiples(own ?? Ticks.step(a, b, about: wanted, least: least), a, b).map { .number($0) }, nil)
        case .stride(let step): return (Ticks.multiples(step, a, b).map { .number($0) }, nil)
        case .steps(let part, let count, let c): let p = Ticks.Pace(part: part, count: count, seconds: 0); return (Ticks.moments(moment(a), moment(b), p, c ?? s.calendar).map { .moment($0) }, p)
        }
    }

    // MARK: Room

    private func arrange() {
        var r = CGRect(origin: .zero, size: room)
        if let l = legend() {
            let side = l.side, s = _measured(l.view, env, ProposedViewSize(width: room.width, height: nil)), align = l.align ?? (side.x != 0 && side.y == 0 ? .top : side.y == 0 ? .center : .leading), (kx, ky) = align.parts
            var at = CGRect(x: (room.width - s.width) * kx, y: (room.height - s.height) * ky, width: s.width, height: s.height)
            switch (side.x, side.y) {
            case (0, 1...): at.origin.y = room.height - s.height; r.size.height -= s.height + l.gap
            case (0, ..<0): at.origin.y = 0; r.origin.y += s.height + l.gap; r.size.height -= r.minY
            case (..<0, 0): at.origin.x = 0; r.origin.x += s.width + (l.spacing ?? Measures.legendBeside); r.size.width -= r.minX
            case (1..., 0): at.origin.x = room.width - s.width; r.size.width -= s.width + (l.spacing ?? Measures.legendBeside)
            // In a corner, or in the middle, it takes no room from the plot.
            default: if side.x != 0 { let n = Measures.away; at.origin = CGPoint(x: side.x < 0 ? n : room.width - s.width - n, y: side.y < 0 ? n : room.height - s.height - n) }
            }
            views.append(Shown(view: l.view, at: at))
        }
        // The room for the names of the axes, in whole points. Where they are in it depends on where the plot comes to be.
        var titles: [(view: AnyView, at: CGRect, side: AnnotationPosition, align: Alignment, way: Axis)] = []
        for (i, a) in [Axis.horizontal, .vertical].enumerated() {
            for t in (i == 0 ? said.x : said.y).titles {
                let v = t.view.font(Measures.words).foregroundStyle(.secondary), side = t.position.isAutomatic ? (a == .horizontal ? AnnotationPosition.bottom : .top) : t.position, turned = side.y == 0 && side.x != 0
                let own = _measured(v, env), s = turned ? CGSize(width: own.height, height: own.width) : own, gap = (t.spacing ?? Measures.title) + (turned ? s.width : s.height).rounded(.up)
                var at = CGRect(x: r.minX, y: r.minY, width: s.width, height: s.height)
                if side.y > 0 { at.origin.y = r.maxY - s.height.rounded(.up); r.size.height -= gap } else if side.y < 0 { r.origin.y += gap; r.size.height -= gap } else if side.x < 0 { r.origin.x += gap; r.size.width -= gap } else if side.x > 0 { at.origin.x = r.maxX - s.width.rounded(.up); r.size.width -= gap }
                titles.append((turned ? AnyView(v.fixedSize().rotationEffect(.degrees(90)).frame(width: s.width, height: s.height)) : AnyView(v), at, side, t.alignment ?? (turned ? .center : a == .horizontal ? .leading : .trailing), a))
            }
        }
        // How many words there are depends on the room that they leave: once more with what the first turn found.
        var plot = r, xs: [Axis_] = [], ys: [Axis_] = []
        for _ in 0..<2 {
            x.start = plot.minX; x.end = plot.maxX; y.start = plot.maxY; y.end = plot.minY
            if y.isNames || y.sinks { swap(&y.start, &y.end) }
            xs = axis(.horizontal, x); ys = axis(.vertical, y)
            plot = r
            // Several at one side share its room.
            func most(_ all: [Axis_], _ first: AxisMarkPosition, _ here: Bool, _ n: (CGSize) -> CGFloat) -> CGFloat { all.filter { ($0.position == first) == here }.map { n(size($0)) }.max() ?? 0 }
            let (left, right) = (most(ys, .leading, true, \.width), most(ys, .leading, false, \.width)), (top, bottom) = (most(xs, .top, true, \.height), most(xs, .top, false, \.height))
            plot.origin.x += left; plot.size.width -= left + right; plot.origin.y += top; plot.size.height -= top + bottom
            plot.size.width = max(0, plot.width); plot.size.height = max(0, plot.height)
            if let kept { plot = kept }
        }
        for t in titles {
            var at = t.at
            let (kx, ky) = t.align.parts, whole = t.way == .horizontal ? plot : r
            if t.side.y != 0 { at.origin.x = whole.minX + (whole.width - at.width) * kx } else { at.origin.y = plot.minY + (plot.height - at.height) * ky }
            views.append(Shown(view: t.view, at: at))
        }
        func words(_ all: [Axis_], _ s: Scale, _ n: (CGSize) -> CGFloat) -> CGFloat {
            guard s.isNames, let a = all.first(where: { $0.within || $0.preset == .inset }) else { return 0 }
            return a.marks.flatMap { m in m.parts.map { if case .label(let l) = $0.kind { n(measure(l, $0.look, m.datum, s, a)) + Measures.beside } else { 0 } } }.max() ?? 0
        }
        under = (words(xs, x, \.width), words(ys, y, \.height))
        self.plot = plot
        field = plot.size
        if let (a, k) = long { if a == .horizontal { field.width *= k } else { field.height *= k } }
        func ends(_ s: inout Scale, _ said: ScaleSaid, _ length: CGFloat, down: Bool) {
            let e = said.ends ?? (0, 0, nil), from = e.start, to = e.far ?? length - e.end
            (s.start, s.end) = down ? (length - from, length - to) : (from, to)
        }
        // From here on places are in the plot.
        ends(&x, said.x.scale, field.width, down: false)
        ends(&y, said.y.scale, field.height, down: !(y.isNames || y.sinks))
        // Upwards the last of it is seen first.
        if rolls == .vertical, !y.isNames { lift = field.height - plot.height }
        for one in xs { write(one, x, .horizontal) }
        for one in ys { write(one, y, .vertical) }
    }
    /// How much of the step of a name its words take, when they are in the plot: a bar has the rest.
    private var under: (x: CGFloat, y: CGFloat) = (0, 0)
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
    private func text(_ l: Part.Label, _ d: Datum, _ s: Scale, _ a: Axis_) -> Text? {
        switch l.own {
        case .view: return nil
        case .words(let f): return f(d).map { Text(verbatim: $0) }
        case .usual:
            switch d {
            case .name(let n): return Text(verbatim: n)
            case .number(let n): return Text(verbatim: n == 0 ? n.formatted(.number.locale(env.locale)) : s.isLinear && a.isFar ? n.formatted(.number.notation(.scientific).precision(.fractionLength(a.parts)).locale(env.locale)) : n.formatted(.number.precision(.fractionLength(a.decimals)).locale(env.locale)))
            case .moment(let m): return Text(verbatim: Measures.words(m, a.pace, env, s.calendar, longer: a.longer))
            }
        }
    }
    private func measure(_ l: Part.Label, _ look: AxisLook, _ d: Datum, _ s: Scale, _ a: Axis_) -> CGSize {
        if case .view(let v) = l.own { return _measured(v.font(look.font ?? Measures.words), env) }
        return text(l, d, s, a).map { _measured($0.font(look.font ?? Measures.words), env) } ?? .zero
    }
    private func turned(_ l: Part.Label, _ s: CGSize) -> CGSize { l.turn == .vertical || l.turn == .verticalReversed ? CGSize(width: s.height, height: s.width) : s }
    /// How long a tick is when nobody says it in points: under the plot the line goes on beside its words, beside the plot it's a short one, and only if it's asked for.
    private func length(_ l: AxisTick.Length, _ a: Axis_, _ words: CGFloat) -> CGFloat {
        switch l.own {
        case .points(let n): return n
        case .label(let past), .longest(let past): return words + past
        case .automatic: return a.way == .horizontal ? words : Measures.tick
        case .usual: return a.preset == .extended || a.way == .horizontal && a.preset == .automatic ? words : 0
        }
    }
    /// How much an axis takes beside the plot, in whole points: its words, and the ticks that have a length of their own.
    private func size(_ a: Axis_) -> CGSize {
        var out = CGSize.zero
        for m in a.marks {
            var words = CGSize.zero, tick: CGFloat = 0
            for p in m.parts {
                switch p.kind {
                case .grid: break
                // What goes on past the words goes on past the room, too.
                case .tick(let l, _): switch l.own { case .label, .longest: break; default: tick = max(tick, length(l, a, 0)) }
                case .label(let l):
                    // Inside the plot they take no room from it.
                    if a.preset == .inset || a.within { continue }
                    let s = turned(l, measure(l, p.look, m.datum, a.way == .horizontal ? x : y, a))
                    words.width = max(words.width, s.width.rounded(.up) + (l.x ?? Measures.beside)); words.height = max(words.height, s.height.rounded(.up) + (l.y ?? Measures.below))
                }
            }
            out.width = max(out.width, words.width + tick); out.height = max(out.height, words.height + tick)
        }
        return out
    }
    /// The lines, ticks and words of an axis, in the plot's own places.
    private func write(_ a: Axis_, _ s: Scale, _ way: Axis) {
        // An axis that stays where it is while the plot goes under it is as long as what is seen of it.
        let field = way == rolls ? self.field : plot.size
        let first = a.position == .leading || a.position == .top, flat = way == .horizontal, long = flat ? size(a).height : size(a).width, edge = first ? 0 : flat ? field.height : field.width
        // The room from the plot's beginning to where the chart ends. What is said at a side of a line that has no plot there isn't said.
        let whole = flat ? field.width + room.width - plot.maxX : field.height
        func wire(_ p: CGPoint, _ q: CGPoint, _ w: StrokeStyle?, _ look: AxisLook, from start: CGFloat = 0) {
            let by = look.shift
            wires.append(Wire(from: CGPoint(x: p.x + by.width, y: p.y + by.height), to: CGPoint(x: q.x + by.width, y: q.y + by.height), stroke: w ?? Measures.wire(way, start), ink: look.ink ?? Measures.faint, way: way))
        }
        var said: [Said_] = []
        for m in a.marks {
            guard let at = s.at(m.datum) else { continue }
            // Names are between two lines, and a moment or a number may go from its line to the next.
            let span: (CGFloat, CGFloat)? = s.isNames ? (at - s.step / 2, at + s.step / 2) : { let far = m.next.flatMap { s.at($0) }; return far.map { (at, $0) } }()
            for p in m.parts {
                // The last name has a line at either side.
                let at = s.isNames ? span!.0 : at, all = s.isNames && m.next == nil ? [at, span!.1] : [at]
                switch p.kind {
                case .grid(let stroke): for at in all { wire(flat ? CGPoint(x: at, y: 0) : CGPoint(x: 0, y: at), flat ? CGPoint(x: at, y: field.height) : CGPoint(x: field.width, y: at), stroke, p.look) }
                case .tick(let l, let stroke):
                    let n = length(l, a, long), to = edge + (first ? -n : n)
                    guard n > 0 else { continue }
                    for at in all { wire(flat ? CGPoint(x: at, y: edge) : CGPoint(x: edge, y: at), flat ? CGPoint(x: at, y: to) : CGPoint(x: to, y: at), stroke, p.look, from: edge) }
                case .label(let l):
                    let own = measure(l, p.look, m.datum, s, a), size = turned(l, own), gapX = l.x ?? Measures.beside, gapY = l.y ?? Measures.below, above = first != (a.preset == .inset || a.within && first)
                    var r = CGRect(origin: .zero, size: size), space: CGFloat?
                    if flat {
                        // Where the words of an axis that runs along are: in the middle of their name, or of their time if that is asked for, and else beside their line.
                        r.origin.y = above != (!first && l.anchor?.y == 1) ? edge - gapY - size.height : edge + gapY
                        if s.isNames { r.origin.x = (span!.0 + span!.1 - size.width) / 2; space = s.step }
                        else if p.centred == true, let span { r.origin.x = (span.0 + span.1 - size.width) / 2 }
                        else if a.preset == .aligned { r.origin.x = at - size.width / 2 }
                        else if l.anchor?.x == 1 { r.origin.x = at - gapX - size.width; if at < 0.01 { continue } }
                        else {
                            r.origin.x = at + gapX
                            if at > field.width - 0.01 || r.maxX > whole { continue }
                            // A moment stays between its line and the next, and is cut if it's longer.
                            if s.isMoment, l.turn == .automatic, case .usual = l.own { space = (span?.1 ?? whole) - r.minX; if space! < min(size.width, 2 * size.height) { continue } }
                        }
                    } else {
                        r.origin.x = above ? edge - gapX - size.width : edge + gapX
                        let at = s.isNames ? span!.0 : at
                        switch l.anchor?.y { case 1?: r.origin.y = at - gapY - size.height; if at < 0.01 { continue }; case 0?: r.origin.y = at + gapY; if at > whole - 0.01 { continue }; default: r.origin.y = at - size.height / 2 }
                    }
                    said.append(Said_(at: r, own: own, label: l, mark: m, look: p.look, room: space))
                }
            }
        }
        for one in kept(said, along: way) {
            let r = one.at.offsetBy(dx: one.look.shift.width, dy: one.look.shift.height), turn = one.label.turn == .vertical ? 90.0 : one.label.turn == .verticalReversed ? -90 : 0
            if case .view(let v) = one.label.own {
                let v = v.font(one.look.font ?? Measures.words).foregroundStyle(secondary(or: one.look.ink))
                views.append(Shown(view: turn == 0 ? AnyView(v) : AnyView(v.fixedSize().rotationEffect(.degrees(turn)).frame(width: r.width, height: r.height)), at: r, way: way))
            } else if let t = text(one.label, one.mark.datum, s, a) {
                // Cut to its step
                if turn == 0, one.at.width < one.own.width { views.append(Shown(view: AnyView(t.font(one.look.font ?? Measures.words).foregroundStyle(secondary(or: one.look.ink)).lineLimit(1)), at: r, way: way)); continue }
                words.append(Word(text: t, at: r, ink: one.look.ink, font: one.look.font, way: way, turn: turn))
            }
        }
    }
    /// The words of one mark, before it is known whether there is room for them.
    private struct Said_ { var at: CGRect; let own: CGSize, label: Part.Label, mark: Mark, look: AxisLook, room: CGFloat? }
    /// Names are cut to their steps, and all other words lie over each other if they must. Where the app wants no such thing the first of them stays, or the one that says it is more important.
    private func kept(_ all: [Said_], along way: Axis) -> [Said_] {
        var out: [Said_] = [], rest: [(i: Int, first: Int, gap: CGFloat)] = []
        for (i, one) in all.enumerated() {
            switch one.label.collision.own {
            case .disabled: out.append(one)
            case .greedy(let first, let gap): rest.append((i, first, gap ?? 0))
            case .truncate, .automatic:
                var cut = one
                if case .moment = one.mark.datum { if let room = one.room, one.at.width > room { cut.at.size.width = room } }
                else if let room = one.room.map({ $0 - Measures.name }), one.label.turn == .automatic || one.label.turn == .horizontal, one.at.width > room { cut.at = CGRect(x: one.at.midX - room / 2, y: one.at.minY, width: room, height: one.at.height) }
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

    private func legend() -> (view: AnyView, side: AnnotationPosition, align: Alignment?, spacing: CGFloat?, gap: CGFloat)? {
        var side = AnnotationPosition.automatic, align: Alignment?, spacing: CGFloat?
        switch said.legend {
        case .none: return nil
        case .usual: break
        case .at(let p, let a, let gap, let own): (side, align, spacing) = (p, a, gap); if let own { return (AnyView(own.foregroundStyle(.tint)), side.isAutomatic ? .bottom : side, align, spacing, spacing ?? _room(over: own, env)) }
        }
        if side.isAutomatic { side = .bottom }
        let upright = side.y == 0 && side.x != 0
        var all: [AnyView] = [], keys: [Key] = [], used = Set<Int>()
        func names(_ k: Kinds) -> [Datum] { if case .names(let all) = k.domain { all } else { [] } }
        let kinds = [inks, signs, strokes], words = kinds.map(names)
        // What says the same thing in several ways is said once.
        for i in kinds.indices where !words[i].isEmpty && !used.contains(i) {
            let same = kinds.indices.filter { words[$0] == words[i] }
            used.formUnion(same)
            keys += words[i].map { d in Key(name: word(d), ink: i == 0 ? inks.ink(d) : TintShapeStyle(), sign: same.contains(1) ? signs.sign(d) : nil, stroke: same.contains(2) ? strokes.stroke(d) : nil) }
        }
        if case .lengths(let a, let b) = inks.domain, a < b {
            // It goes on to the next round numbers, with the colours of its ends.
            let n = Ticks.numbers(a, b, about: Measures.ticks), from = n.first!, whole = n.last! - from
            let stops = inks.heat.stops.map { Gradient.Stop(color: $0.color, location: CGFloat((a - from + Double($0.location) * (b - a)) / whole)) }
            all.append(AnyView(Heat(ink: Gradient(stops: stops), all: n.map { (CGFloat(($0 - from) / whole) * 120, word(.number($0))) })))
        }
        if case .lengths(let a, let b) = sizes.domain, a < b {
            keys += Ticks.numbers(a, b, about: Measures.ticks).map { Datum.number($0) }.filter { sizes.size($0) > 0 }.map { Key(name: word($0), ink: TintShapeStyle(), size: CGSize(area: sizes.size($0)).width) }
        }
        if !keys.isEmpty { all.insert(AnyView(Keys(all: keys, upright: upright)), at: 0) }
        guard !all.isEmpty else { return nil }
        let gap = keys.isEmpty ? 8 : _room(over: Text(verbatim: " ").font(Measures.words), env)
        return (all.count == 1 ? all[0] : AnyView(VStack(alignment: .leading, spacing: Measures.key) { ForEach(all.indices, id: \.self) { all[$0] } }), side, align, spacing, spacing ?? gap)
    }
    func word(_ d: Datum) -> String { switch d { case .name(let s): s; case .number(let n): n.formatted(.number.locale(env.locale)); case .moment(let m): m.formatted(Date.FormatStyle(date: .abbreviated, time: .omitted, locale: env.locale)) } }

    // MARK: Forms

    /// The lanes that `position(by:)` makes of a step, and which of them a mark is in.
    private func lane(_ m: One, _ a: Axis, _ from: CGFloat, _ to: CGFloat) -> (CGFloat, CGFloat) {
        var (from, to) = (from, to)
        for p in m.look.places where p.axis == nil || p.axis == a {
            if lanes[a] == nil { var all: [Datum] = []; for m in marks { for q in m.look.places where !all.contains(q.by.from) { all.append(q.by.from) } }; lanes[a] = all }
            let all = lanes[a]!, i = all.firstIndex(of: p.by.from) ?? 0, whole = p.span.of(to - from, or: (to - from) * Measures.bar), pad = (to - from - whole) / 2, each = whole / CGFloat(max(1, all.count))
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
            // A rectangle that is at one value is as thick as a bar.
            let isLong = m.kind == .bar || m.kind == .rectangle
            if let (p, q) = s.band(t) {
                let (p, q) = (min(p, q) + (s.isNames && isLong ? a == .vertical ? under.y : under.x : 0), max(p, q)), (l, h) = lane(m, a, p, q), w = isLong ? size.of(h - l, or: (h - l) * Measures.bar) : 0
                return ((l + h - w) / 2, (l + h + w) / 2)
            }
            guard let c = s.at(t) else { return nil }
            // Between two numbers there is no step that it could have a share of.
            let w = !isLong ? 0 : { switch size.own { case .fixed(let n): n; case .ratio: 0; default: Measures.bare } }()
            let (l, h) = lane(m, a, c - w / 2, c + w / 2)
            return (l, h)
        case .between(let p, let q): return s.at(p).flatMap { p in s.at(q).map { (p, $0) } }
        case .fixed(let p, let q): return m.kind == .point || m.kind == .rule && p == q && p != nil ? (p ?? length / 2, q ?? length / 2) : (p ?? 0, q ?? length)
        case .none: return (0, length)
        }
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
        later = Set(through.flatMap { $0.dropFirst() })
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
            guard m.kind == .bar, m.look.corner == nil else { let n = m.look.corner ?? 0; add(n > 0 ? Path(roundedRect: box, cornerRadius: min(n, box.width / 2, box.height / 2), style: m.look.cornerStyle) : Path(box), m, [i]); break }
            // A bar is round where its value is.
            let n = covered.contains(i) ? 0 : min(Measures.corner, box.width / 2, box.height / 2), (top, bottom, left, right) = upright[i] ? (b < a, b > a, false, false) : (false, false, r < l, r > l)
            add(Path(roundedRect: box, cornerRadii: RectangleCornerRadii(topLeading: top || left ? n : 0, bottomLeading: bottom || left ? n : 0, bottomTrailing: bottom || right ? n : 0, topTrailing: top || right ? n : 0)), m, [i])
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
        // On a line only its rim is seen, and nothing of the line under it.
        case .shape(let s as BasicChartSymbolShape) where m.kind == .line: add((s.rim == nil ? s.strokeBorder(lineWidth: Measures.rim) : s).path(in: box), m, [i]); forms[forms.count - 1].isKnot = true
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
        let outer: CGFloat = if case .inset(let n) = m.outer.own { max(0, whole - n) } else { m.outer.of(whole, or: whole) }, inner: CGFloat = switch m.inner.own { case .automatic: 0; case .ratio(let r): outer * r; case .inset(let n): max(0, outer - n); case .fixed(let n): n }
        let from = t.0 * 2 * .pi - .pi / 2, to = t.1 * 2 * .pi - .pi / 2
        let p = Path(sector: mid, inner, outer, from, to, inset: m.inset ?? 0, corner: m.look.corner ?? 0)
        boxes[i] = p.boundingRect
        add(p, m, [i])
    }

    // MARK: Notes

    private func target(_ n: Note) -> CGRect { n.marks.reduce(CGRect.null) { boxes[$1].isNull ? $0 : $0.union(boxes[$1]) } }
    private func sized(_ n: Note) -> (view: AnyView, size: CGSize) { let b = target(n), v = n.view(AnnotationContext(targetSize: b.isNull ? .zero : b.size)); return (v, _measured(v, env)) }
    private func at(_ n: Note, _ s: CGSize, _ box: CGRect) -> CGRect {
        let gap = n.spacing ?? Measures.note, p = n.position
        let a = n.alignment ?? .center, d: (Alignment) -> (CGFloat, CGFloat) = { a in (a.horizontal == .leading ? 0 : a.horizontal == .trailing ? 1 : 0.5, a.vertical == .top ? 0 : a.vertical == .bottom ? 1 : 0.5) }, k = d(a)
        var r = CGRect(origin: .zero, size: s)
        r.origin.x = p.x < 0 ? box.minX - gap - s.width : p.x > 0 ? box.maxX + gap : box.minX + (box.width - s.width) * k.0
        r.origin.y = p.y < 0 ? box.minY - gap - s.height : p.y > 0 ? box.maxY + gap : box.minY + (box.height - s.height) * k.1
        return r
    }
    /// From where to where a scale goes if all notes that ask for it are to have their room on it: those of a line's later marks count too, though they aren't seen.
    private func widened(_ a: Axis, _ data: (Double, Double)) -> (Double, Double)? {
        let s = a == .horizontal ? x : y, all = notes.filter { [.automatic, .padScale].contains((a == .horizontal ? $0.overflow.x : $0.overflow.y).own) }
        guard !all.isEmpty, case .straight = s.law, s.start != s.end, s.low != s.high else { return nil }
        let length = Double(abs(s.end - s.start)), up = (s.high > s.low) == (s.end > s.start) ? 1.0 : -1
        // Where each is fixed on the scale, and how far it goes from there to either side, in points
        var asks: [(at: Double, down: Double, up: Double)] = []
        for n in all where !isLost(n) && n.marks.contains(where: { reach($0, a) != nil }) {
            let box = target(n)
            guard !box.isNull else { continue }
            let r = at(n, sized(n).size, box), p = a == .horizontal ? n.position.x : n.position.y
            let (from, to, b0, b1) = a == .horizontal ? (r.minX, r.maxX, box.minX, box.maxX) : (r.minY, r.maxY, box.minY, box.maxY), fixed = p < 0 ? b0 : p > 0 ? b1 : (b0 + b1) / 2
            let here = s.low + Double((fixed - s.start) / (s.end - s.start)) * (s.high - s.low), (p0, p1) = (Double(from - fixed) * up, Double(to - fixed) * up)
            asks.append((here, min(p0, p1), max(p0, p1)))
        }
        var (low, high) = data
        for _ in 0..<50 {
            let each = (high - low) / length, (p, q) = asks.reduce(data) { (min($0.0, $1.at + $1.down * each), max($0.1, $1.at + $1.up * each)) }
            if abs(p - low) + abs(q - high) < 1e-6 * each { break }
            (low, high) = (p, q)
            // Notes that are as wide as the plot would never fit.
            if high - low > 4 * (data.1 - data.0) { return nil }
        }
        return (low, high) == data ? nil : (low, high)
    }
    private func place(_ n: Note, _ v: (view: AnyView, size: CGSize)) {
        let box = target(n)
        guard !box.isNull else { return }
        var r = at(n, v.size, box).offsetBy(dx: plot.minX, dy: plot.minY)
        let all = CGRect(origin: .zero, size: room)
        func limits(_ s: AnnotationOverflowResolution.Strategy) -> CGRect? { switch s.own { case .fit(let b): b == .chart ? all : plot; default: nil } }
        if let l = limits(n.overflow.x) { r.origin.x = max(l.minX, min(r.minX, l.maxX - r.width)) }
        if let l = limits(n.overflow.y) { r.origin.y = max(l.minY, min(r.minY, l.maxY - r.height)) }
        views.append(Shown(view: v.view, at: r, rolls: rolls != nil, isNote: true))
    }
}
func secondary(or s: (any ShapeStyle)?) -> AnyShapeStyle { if let s { return AnyShapeStyle(s) }; return AnyShapeStyle(HierarchicalShapeStyle.secondary) }
extension Alignment { /// How far along each way: 0 at the beginning, 1 at the end.
    var parts: (x: CGFloat, y: CGFloat) { (horizontal == .leading ? 0 : horizontal == .trailing ? 1 : 0.5, vertical == .top ? 0 : vertical == .bottom ? 1 : 0.5) } }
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
            move(to: inset > 0 ? at(inset / CGFloat(sin((b - a) / 2)), (a + b) / 2) : mid)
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
    /// Lines have other signs than points.
    var onLines = false
    private let index: [Datum: Int]
    init(_ s: ScaleSaid, _ all: [Told], fromZero: Bool = false, onLines: Bool = false) {
        (said, self.onLines) = (s, onLines)
        var given: [Datum]?
        switch s.domain?.own { case .these(let d): given = d; case .ends(let a, let b): given = [a, b]; default: break }
        let lengths = s.type?.own != .category && (given?.first ?? all.first?.from)?.along != nil && { if case .these = s.domain?.own { false } else { true } }()
        if all.isEmpty && given == nil { (domain, index) = (.none, [:]); return }
        if lengths {
            let v = (given ?? all.map(\.from)).compactMap(\.along)
            (domain, index) = (.lengths(given == nil ? (fromZero ? min(0, v.min() ?? 0) : v.min() ?? 0) : v.first ?? 0, given == nil ? v.max() ?? 1 : v.last ?? 1), [:])
            return
        }
        var names: [Datum] = [], at: [Datum: Int] = [:]
        for d in (given ?? []) + all.map(\.from) where at[d] == nil { at[d] = names.count; names.append(d) }
        (domain, index) = (.names(names), at)
    }
    private func part(_ d: Datum, past: Bool = false) -> Double { if case .lengths(let a, let b) = domain, let v = d.along, a != b { return max(0, past ? (v - a) / (b - a) : min(1, (v - a) / (b - a))) }; return 0 }
    func ink(_ d: Datum) -> any ShapeStyle {
        if let v = said.of?(d) as? any ShapeStyle { return v }
        if case .lengths = domain { return Measures.heat(heat, part(d)) }
        let i = index[d] ?? 0
        if let all = said.all as? [any ShapeStyle], !all.isEmpty { return all[i % all.count] }
        return Measures.colours[i % Measures.colours.count]
    }
    var heat: Gradient { said.all?.first as? Gradient ?? (said.all as? [Color]).map { Gradient(colors: $0) } ?? Measures.heat }
    func sign(_ d: Datum) -> any ChartSymbolShape {
        if let v = said.of?(d) as? any ChartSymbolShape { return v }
        let i = index[d] ?? 0
        if let all = said.all as? [any ChartSymbolShape], !all.isEmpty { return all[i % all.count] }
        let usual = onLines ? Measures.knots : Measures.signs
        return usual[i % usual.count]
    }
    func stroke(_ d: Datum) -> StrokeStyle? {
        if let v = said.of?(d) as? StrokeStyle { return v }
        let all = said.all as? [StrokeStyle] ?? Measures.strokes
        return all.isEmpty ? nil : all[(index[d] ?? 0) % all.count]
    }
    func size(_ d: Datum) -> CGFloat {
        if let v = said.of?(d) as? CGFloat { return v }
        if case .lengths = domain { let r = said.all?.first as? ClosedRange<CGFloat> ?? Measures.sizes; return r.lowerBound + (r.upperBound - r.lowerBound) * CGFloat(part(d, past: true)) }
        let all = said.all as? [CGFloat] ?? [], i = index[d] ?? 0
        return all.isEmpty ? Measures.point * CGFloat(i + 1) : all[i % all.count]
    }
}
