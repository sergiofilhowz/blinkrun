@_spi(Modules) import SwiftUI

/// The scales of a chart, for views that the app lays over or under it, and for its gestures.
public struct ChartProxy {
    let solved: Solved, room: GeometryProxy, shift: CGPoint
    private func main<T>(_ f: @MainActor (Solved) -> T) -> T { let s = solved; return MainActor.assumeIsolated { f(s) } }
    public var plotSize: CGSize { main { $0.field } }
    public var plotAreaSize: CGSize { plotSize }
    public var plotFrame: Anchor<CGRect>? { room._anchor(frame) }
    public var plotAreaFrame: Anchor<CGRect> { room._anchor(frame) }
    public var plotContainerFrame: Anchor<CGRect>? { room._anchor(main { $0.plot }) }
    /// All of the plot, also what of it is scrolled away.
    private var frame: CGRect { main { CGRect(origin: $0.plot.origin, size: $0.field) } }

    public func position<P: Plottable>(forX v: P) -> CGFloat? { main { $0.isNowhere(.horizontal) ? nil : $0.x.at(v.datum) }.map { $0 - shift.x } }
    public func position<P: Plottable>(forY v: P) -> CGFloat? { main { $0.isNowhere(.vertical) ? nil : $0.y.at(v.datum) }.map { $0 - shift.y } }
    public func position<X: Plottable, Y: Plottable>(for v: (x: X, y: Y)) -> CGPoint? { guard let x = position(forX: v.x), let y = position(forY: v.y) else { return nil }; return CGPoint(x: x, y: y) }
    public func positionRange<P: Plottable>(forX v: P) -> ClosedRange<CGFloat>? { range(main { $0.x }, v.datum, shift.x) }
    public func positionRange<P: Plottable>(forY v: P) -> ClosedRange<CGFloat>? { range(main { $0.y }, v.datum, shift.y) }
    public func positionRange<X: Plottable, Y: Plottable>(for v: (x: X, y: Y)) -> CGRect? {
        guard let x = positionRange(forX: v.x), let y = positionRange(forY: v.y) else { return nil }
        return CGRect(x: x.lowerBound, y: y.lowerBound, width: x.upperBound - x.lowerBound, height: y.upperBound - y.lowerBound)
    }
    private func range(_ s: Scale, _ d: Datum, _ by: CGFloat) -> ClosedRange<CGFloat>? {
        guard let c = s.at(d) else { return nil }
        let w = s.isNames ? abs(s.step) : 0
        return (c - w / 2 - by)...(c + w / 2 - by)
    }
    public func value<P: Plottable>(atX p: CGFloat, as: P.Type = P.self) -> P? { main { $0.x.value(at: p + shift.x) }.flatMap { P($0) } }
    public func value<P: Plottable>(atY p: CGFloat, as: P.Type = P.self) -> P? { main { $0.y.value(at: p + shift.y) }.flatMap { P($0) } }
    public func value<X: Plottable, Y: Plottable>(at p: CGPoint, as: (X, Y).Type = (X, Y).self) -> (X, Y)? { guard let x = value(atX: p.x, as: X.self), let y = value(atY: p.y, as: Y.self) else { return nil }; return (x, y) }
    public func angle(at p: CGPoint) -> Angle { let m = main { $0.pie.mid }; return .radians(Double(atan2(p.y - m.y, p.x - m.x)) + .pi / 2) }
    public func value<P: Plottable>(atAngle a: Angle, as: P.Type = P.self) -> P? {
        var part = (a.radians / (2 * .pi)).truncatingRemainder(dividingBy: 1)
        if part < 0 { part += 1 }
        return main { $0.turned }.flatMap { P(.number($0 * part)) }
    }

    public func xDomain<P: Plottable>(dataType: P.Type = P.self) -> [P] { domain(main { $0.x }) }
    public func yDomain<P: Plottable>(dataType: P.Type = P.self) -> [P] { domain(main { $0.y }) }
    private func domain<P: Plottable>(_ s: Scale) -> [P] { s.isNames ? s.names.compactMap { P($0) } : [s.low, s.high].compactMap { P(s.isMoment ? .moment(Date(timeIntervalSinceReferenceDate: $0)) : .number($0)) } }
    private func domain<P: Plottable>(_ k: Kinds) -> [P] { switch k.domain { case .none: []; case .names(let all): all.compactMap { P($0) }; case .lengths(let a, let b): [a, b].compactMap { P(.number($0)) } } }
    public func foregroundStyleDomain<P: Plottable>(dataType: P.Type = P.self) -> [P] { domain(main { $0.inks }) }
    public func symbolDomain<P: Plottable>(dataType: P.Type = P.self) -> [P] { domain(main { $0.signs }) }
    public func symbolSizeDomain<P: Plottable>(dataType: P.Type = P.self) -> [P] { domain(main { $0.sizes }) }
    public func lineStyleDomain<P: Plottable>(dataType: P.Type = P.self) -> [P] { domain(main { $0.strokes }) }
    public func foregroundStyle<P: Plottable>(for v: P) -> AnyShapeStyle? { let k = main { $0.inks }; guard k.knows(v.datum) else { return nil }; return AnyShapeStyle(k.ink(v.datum)) }
    public func symbol<P: Plottable>(for v: P) -> AnyChartSymbolShape? { let k = main { $0.signs }; return k.knows(v.datum) ? AnyChartSymbolShape(k.sign(v.datum)) : nil }
    public func symbolSize<P: Plottable>(for v: P) -> CGFloat? { let k = main { $0.sizes }; return k.knows(v.datum) ? k.size(v.datum) : nil }
    public func lineStyle<P: Plottable>(for v: P) -> StrokeStyle? { let k = main { $0.strokes }; return k.knows(v.datum) ? k.stroke(v.datum) : nil }

    // MARK: Choosing, by a gesture of the app's own

    public func selectXValue(at p: CGFloat) { let v = value(.horizontal, p); main { $0.said.x.picks }.forEach { $0.one?(v) } }
    public func selectYValue(at p: CGFloat) { let v = value(.vertical, p); main { $0.said.y.picks }.forEach { $0.one?(v) } }
    public func selectXRange(from a: CGFloat, to b: CGFloat) { range(.horizontal, a, b, main { $0.said.x.picks }) }
    public func selectYRange(from a: CGFloat, to b: CGFloat) { range(.vertical, a, b, main { $0.said.y.picks }) }
    public func selectAngleValue(at a: Angle) { let v = value(atAngle: a, as: Double.self).map { Datum.number($0) }; main { $0.said.turns }.forEach { $0.one?(v) } }
    private func value(_ a: Axis, _ p: CGFloat) -> Datum? { main { s in a == .horizontal ? s.x.value(at: max(0, min(p + shift.x, s.field.width))) : s.y.value(at: max(0, min(p + shift.y, s.field.height))) } }
    private func range(_ a: Axis, _ p: CGFloat, _ q: CGFloat, _ all: [Picking]) { if let p = value(a, p), let q = value(a, q) { all.forEach { $0.range?((p, q)) } } }
}
extension Solved {
    var turned: Double? { let all = marks.compactMap { $0.kind == .sector ? $0.angle?.from.along : nil }; return all.isEmpty ? nil : all.reduce(0, +) }
    /// How far it is scrolled when a value is where what is seen of it begins.
    func offset(of d: Datum) -> CGPoint? {
        guard let way = rolls else { return nil }
        let s = way == .horizontal ? x : y, t = Told(label: Text(verbatim: ""), from: d)
        guard let at = s.isNames ? s.band(t)?.0 : s.at(d) else { return nil }
        return way == .horizontal ? CGPoint(x: max(0, min(at, field.width - plot.width)), y: 0) : CGPoint(x: 0, y: max(0, min(at - plot.height, field.height - plot.height)))
    }
    func value(atOffset p: CGPoint) -> Datum? { rolls == .horizontal ? x.value(at: p.x) : y.value(at: p.y + plot.height) }
}
extension Kinds { func knows(_ d: Datum) -> Bool { switch domain { case .none: false; case .names(let all): all.contains(d); case .lengths: d.along != nil } } }

// MARK: Choosing

/// Who wants to know what somebody chooses with a finger: one value, or from one to another.
struct Picking { var one: ((Datum?) -> Void)?, range: (((Datum, Datum)?) -> Void)? }
/// Where a chart is scrolled to, for the app to read and to say.
struct Following { let read: () -> Datum?, write: (Datum) -> Void }

private func picking<P: Plottable>(_ b: Binding<P?>) -> Picking { Picking(one: { b.wrappedValue = $0.flatMap { P($0) } }) }
private func picking<P: Plottable & Comparable>(_ b: Binding<ClosedRange<P>?>) -> Picking {
    Picking(range: { r in b.wrappedValue = r.flatMap { r in guard let p = P(r.0), let q = P(r.1) else { return nil }; return min(p, q)...max(p, q) } })
}
extension View {
    public nonisolated func chartXSelection<P: Plottable>(value b: Binding<P?>) -> some View { chart { $0.x.picks.append(picking(b)) } }
    public nonisolated func chartYSelection<P: Plottable>(value b: Binding<P?>) -> some View { chart { $0.y.picks.append(picking(b)) } }
    public nonisolated func chartXSelection<P: Plottable & Comparable>(range b: Binding<ClosedRange<P>?>) -> some View { chart { $0.x.picks.append(picking(b)) } }
    public nonisolated func chartYSelection<P: Plottable & Comparable>(range b: Binding<ClosedRange<P>?>) -> some View { chart { $0.y.picks.append(picking(b)) } }
    public nonisolated func chartAngleSelection<P: Plottable>(value b: Binding<P?>) -> some View { chart { $0.turns.append(picking(b)) } }
    public nonisolated func chartGesture<G: Gesture>(_ f: @escaping (ChartProxy) -> G) -> some View { chart { $0.gesture = { p in AnyGesture(f(p).map { _ in () }) } } }

    public nonisolated func chartScrollableAxes(_ a: Axis.Set) -> some View { chart { $0.x.scrolls = a.contains(.horizontal); $0.y.scrolls = a.contains(.vertical) } }
    public nonisolated func chartXVisibleDomain<P: Plottable & Numeric>(length: P) -> some View { chart { $0.x.seen = length.datum.along } }
    public nonisolated func chartYVisibleDomain<P: Plottable & Numeric>(length: P) -> some View { chart { $0.y.seen = length.datum.along } }
    public nonisolated func chartScrollPosition(initialX v: some Plottable) -> some View { chart { $0.x.begins = v.datum } }
    public nonisolated func chartScrollPosition(initialY v: some Plottable) -> some View { chart { $0.y.begins = v.datum } }
    public nonisolated func chartScrollPosition<P: Plottable>(x b: Binding<P>) -> some View { chart { $0.x.at = Following(read: { b.wrappedValue.datum }, write: { if let v = P($0), v.datum != b.wrappedValue.datum { b.wrappedValue = v } }) } }
    public nonisolated func chartScrollPosition<P: Plottable>(y b: Binding<P>) -> some View { chart { $0.y.at = Following(read: { b.wrappedValue.datum }, write: { if let v = P($0), v.datum != b.wrappedValue.datum { b.wrappedValue = v } }) } }
    public nonisolated func chartScrollTargetBehavior(_ b: some ChartScrollTargetBehavior) -> some View { chart { $0.aims = b } }
}
/// The gestures of a plot, which has none if nobody asked what is chosen in it.
struct Picks: ViewModifier {
    let said: Said, proxy: ChartProxy
    func body(content: Content) -> some View {
        if let g = said.gesture { content.contentShape(Rectangle()).gesture(g(proxy)) }
        else if !said.x.picks.isEmpty || !said.y.picks.isEmpty || !said.turns.isEmpty { content.contentShape(Rectangle()).gesture(pick) }
        else { content }
    }
    /// A finger that goes a bit, or stays for a while and then goes: a tap chooses nothing, and once it is up nothing is chosen any more. How long it has to stay isn't measured.
    private var pick: some Gesture {
        DragGesture().onChanged { take($0.location) }.onEnded { _ in drop() }
            .exclusively(before: LongPressGesture(minimumDuration: 0.5).sequenced(before: DragGesture(minimumDistance: 0)).onChanged { if case .second(_, let d?) = $0 { take(d.location) } }.onEnded { _ in drop() })
    }
    private func take(_ p: CGPoint) {
        if said.x.picks.contains(where: { $0.one != nil }) { proxy.selectXValue(at: p.x) }
        if said.y.picks.contains(where: { $0.one != nil }) { proxy.selectYValue(at: p.y) }
        if !said.turns.isEmpty { proxy.selectAngleValue(at: proxy.angle(at: p)) }
    }
    private func drop() { for p in said.x.picks + said.y.picks + said.turns { p.one?(nil) } }
}

// MARK: Where a scrolled chart stops

public protocol ChartScrollTargetBehavior { func updateTarget(_ target: inout ScrollTarget, context: ChartScrollTargetBehaviorContext) }
@dynamicMemberLookup public struct ChartScrollTargetBehaviorContext {
    let own: ScrollTargetBehaviorContext, solved: Solved, chart: ChartProxy
    public var chartProxy: ChartProxy { chart }
    public subscript<T>(dynamicMember p: KeyPath<ScrollTargetBehaviorContext, T>) -> T { own[keyPath: p] }
}
public struct PagingChartScrollTargetBehavior: ChartScrollTargetBehavior {
    public init() {}
    /// The page that is nearest to where it would go by itself, which may be several away.
    public func updateTarget(_ t: inout ScrollTarget, context c: ChartScrollTargetBehaviorContext) {
        let room = c.own.containerSize
        if c.own.axes.contains(.horizontal), room.width > 0 { t.rect.origin.x = (t.rect.minX / room.width).rounded() * room.width }
        if c.own.axes.contains(.vertical), room.height > 0 { t.rect.origin.y = (t.rect.minY / room.height).rounded() * room.height }
    }
}
public struct ValueAlignedLimitBehavior: Sendable { let own: Int; public static let automatic = Self(own: 0), always = Self(own: 1), never = Self(own: 2) }
public struct MajorValueAlignment<V> { let own: (any Sendable)?, page: Bool; let of: V? ; let part: DateComponents? }
extension MajorValueAlignment { public static var page: Self { Self(own: nil, page: true, of: nil, part: nil) } }
extension MajorValueAlignment where V: Plottable & Numeric { public static func unit(_ u: V) -> Self { Self(own: nil, page: false, of: u, part: nil) } }
extension MajorValueAlignment where V == Date { public static func matching(_ c: DateComponents) -> Self { Self(own: nil, page: false, of: nil, part: c) } }
/// Stops where a value begins that is a multiple of something, or a round time.
public struct ValueAlignedChartScrollTargetBehavior: ChartScrollTargetBehavior {
    /// What it stops at on one way, and what it stops at once it is thrown far
    struct Aim { var unit: Double?, parts: DateComponents?, major: Double?, majorParts: DateComponents? }
    private let x: Aim, y: Aim, limit: ValueAlignedLimitBehavior
    private init(_ x: Aim, _ y: Aim, _ l: ValueAlignedLimitBehavior) { (self.x, self.y, limit) = (x, y, l) }
    private static func aim<T: Plottable & Numeric>(_ u: T, _ m: MajorValueAlignment<T>?) -> Aim { Aim(unit: u.datum.along, major: m?.of?.datum.along, majorParts: m?.part) }
    private static func aim(_ c: DateComponents, _ m: MajorValueAlignment<Date>?) -> Aim { Aim(parts: c, majorParts: m?.part) }
    public init(matching c: DateComponents, majorAlignment m: MajorValueAlignment<Date>? = nil, limitBehavior l: ValueAlignedLimitBehavior = .automatic) { let a = Self.aim(c, m); self.init(a, a, l) }
    public init<T: Plottable & Numeric>(unit u: T, majorAlignment m: MajorValueAlignment<T>? = nil, limitBehavior l: ValueAlignedLimitBehavior = .automatic) { let a = Self.aim(u, m); self.init(a, a, l) }
    public init(xMatching x: DateComponents, yMatching y: DateComponents, xMajorAlignment p: MajorValueAlignment<Date>? = nil, yMajorAlignment q: MajorValueAlignment<Date>? = nil, limitBehavior l: ValueAlignedLimitBehavior = .automatic) { self.init(Self.aim(x, p), Self.aim(y, q), l) }
    public init<Y: Plottable & Numeric>(xMatching x: DateComponents, yUnit y: Y, xMajorAlignment p: MajorValueAlignment<Date>? = nil, yMajorAlignment q: MajorValueAlignment<Y>? = nil, limitBehavior l: ValueAlignedLimitBehavior = .automatic) { self.init(Self.aim(x, p), Self.aim(y, q), l) }
    public init<X: Plottable & Numeric>(xUnit x: X, yMatching y: DateComponents, xMajorAlignment p: MajorValueAlignment<X>? = nil, yMajorAlignment q: MajorValueAlignment<Date>? = nil, limitBehavior l: ValueAlignedLimitBehavior = .automatic) { self.init(Self.aim(x, p), Self.aim(y, q), l) }
    public init<X: Plottable & Numeric, Y: Plottable & Numeric>(xUnit x: X, yUnit y: Y, xMajorAlignment p: MajorValueAlignment<X>? = nil, yMajorAlignment q: MajorValueAlignment<Y>? = nil, limitBehavior l: ValueAlignedLimitBehavior = .automatic) { self.init(Self.aim(x, p), Self.aim(y, q), l) }
    public func updateTarget(_ t: inout ScrollTarget, context c: ChartScrollTargetBehaviorContext) {
        let s = c.solved, calendar = MainActor.assumeIsolated { s.env.calendar }
        MainActor.assumeIsolated {
            guard let way = s.rolls else { return }
            let scale = way == .horizontal ? s.x : s.y, length = way == .horizontal ? c.own.containerSize.width : c.own.containerSize.height
            let aim = way == .horizontal ? x : y
            func at(_ r: CGRect) -> CGFloat { way == .horizontal ? r.minX : r.maxY }
            // Towards what is far it goes to what is large, if it goes at least a page.
            let far = abs(at(t.rect) - at(c.own.originalTarget.rect)) >= length / 2
            let (unit, parts) = far && (aim.major != nil || aim.majorParts != nil) ? (aim.major, aim.majorParts) : (aim.unit, aim.parts)
            guard let here = scale.value(at: max(0, min(at(t.rect), way == .horizontal ? s.field.width : s.field.height))) else { return }
            var to: CGFloat?
            if scale.isNames { to = scale.band(Told(label: Text(verbatim: ""), from: here)).map { $0.0 } }
            else if let unit, let v = here.along { to = scale.at((v / unit).rounded() * unit) }
            else if let parts, case .moment(let d) = here {
                let near = [calendar.nextDate(after: d, matching: parts, matchingPolicy: .nextTime, direction: .backward), calendar.nextDate(after: d, matching: parts, matchingPolicy: .nextTime)].compactMap { $0 }.min { abs($0.timeIntervalSince(d)) < abs($1.timeIntervalSince(d)) }
                to = near.map { scale.at($0.timeIntervalSinceReferenceDate) }
            }
            guard let to else { return }
            if way == .horizontal { t.rect.origin.x = max(0, min(to, s.field.width - length)) } else { t.rect.origin.y = max(0, min(to - length, s.field.height - length)) }
        }
    }
}
extension ChartScrollTargetBehavior where Self == PagingChartScrollTargetBehavior { public static var paging: Self { Self() } }
extension ChartScrollTargetBehavior where Self == ValueAlignedChartScrollTargetBehavior {
    public static func valueAligned<P: Plottable & Numeric>(unit u: P, majorAlignment m: MajorValueAlignment<P>? = nil, limitBehavior l: ValueAlignedLimitBehavior = .automatic) -> Self { Self(unit: u, majorAlignment: m, limitBehavior: l) }
    public static func valueAligned(matching c: DateComponents, majorAlignment m: MajorValueAlignment<Date>? = nil, limitBehavior l: ValueAlignedLimitBehavior = .automatic) -> Self { Self(matching: c, majorAlignment: m, limitBehavior: l) }
    public static func valueAligned(xMatching x: DateComponents, yMatching y: DateComponents, xMajorAlignment p: MajorValueAlignment<Date>? = nil, yMajorAlignment q: MajorValueAlignment<Date>? = nil, limitBehavior l: ValueAlignedLimitBehavior = .automatic) -> Self { Self(xMatching: x, yMatching: y, xMajorAlignment: p, yMajorAlignment: q, limitBehavior: l) }
    public static func valueAligned<Y: Plottable & Numeric>(xMatching x: DateComponents, yUnit y: Y, xMajorAlignment p: MajorValueAlignment<Date>? = nil, yMajorAlignment q: MajorValueAlignment<Y>? = nil, limitBehavior l: ValueAlignedLimitBehavior = .automatic) -> Self { Self(xMatching: x, yUnit: y, xMajorAlignment: p, yMajorAlignment: q, limitBehavior: l) }
    public static func valueAligned<X: Plottable & Numeric>(xUnit x: X, yMatching y: DateComponents, xMajorAlignment p: MajorValueAlignment<X>? = nil, yMajorAlignment q: MajorValueAlignment<Date>? = nil, limitBehavior l: ValueAlignedLimitBehavior = .automatic) -> Self { Self(xUnit: x, yMatching: y, xMajorAlignment: p, yMajorAlignment: q, limitBehavior: l) }
    public static func valueAligned<X: Plottable & Numeric, Y: Plottable & Numeric>(xUnit x: X, yUnit y: Y, xMajorAlignment p: MajorValueAlignment<X>? = nil, yMajorAlignment q: MajorValueAlignment<Y>? = nil, limitBehavior l: ValueAlignedLimitBehavior = .automatic) -> Self { Self(xUnit: x, yUnit: y, xMajorAlignment: p, yMajorAlignment: q, limitBehavior: l) }
}
/// What the app said of where a chart stops, as SwiftUI's own scroll view asks it.
struct Aiming: ScrollTargetBehavior {
    let chart: ChartProxy
    func updateTarget(_ t: inout ScrollTarget, context: TargetContext) { let s = chart.solved; MainActor.assumeIsolated { s.said.aims }?.updateTarget(&t, context: ChartScrollTargetBehaviorContext(own: context, solved: s, chart: chart)) }
}
