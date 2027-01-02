@_spi(Modules) import SwiftUI

// What a chart is written with. A mark says what it was given and how it is to look; `Collector` walks through all of them once,
// from the outside in, so that what is said nearer to a mark counts.

@MainActor @preconcurrency public protocol ChartContent {
    associatedtype Body: ChartContent
    @ChartContentBuilder @MainActor @preconcurrency var body: Self.Body { get }
}
extension Never: ChartContent {}
/// One that the module knows by itself, so it has no body.
@MainActor protocol Known: ChartContent { func add(_ to: Collector, _ look: Look) }
extension ChartContent where Body == Never { public var body: Never { unready("the body of \(Self.self)") } }

@resultBuilder public struct ChartContentBuilder {
    public static func buildExpression<C: ChartContent>(_ c: C) -> C { c }
    public static func buildBlock() -> _Several { _Several(all: []) }
    public static func buildBlock<C: ChartContent>(_ c: C) -> C { c }
    public static func buildBlock<each C: ChartContent>(_ c: repeat each C) -> _Several { var all: [any ChartContent] = []; repeat all.append(each c); return _Several(all: all) }
    public static func buildIf<C: ChartContent>(_ c: C?) -> C? { c }
    public static func buildEither<A: ChartContent, B: ChartContent>(first: A) -> BuilderConditional<A, B> { BuilderConditional(own: first) }
    public static func buildEither<A: ChartContent, B: ChartContent>(second: B) -> BuilderConditional<A, B> { BuilderConditional(own: second) }
    public static func buildLimitedAvailability<C: ChartContent>(_ c: C) -> AnyChartContent { AnyChartContent(c) }
}
public struct _Several: ChartContent, Known { public typealias Body = Never; let all: [any ChartContent]; func add(_ to: Collector, _ look: Look) { for one in all { to.walk(one, look) } } }
public struct BuilderConditional<A, B> { let own: Any }
extension BuilderConditional: ChartContent, Known where A: ChartContent, B: ChartContent { public typealias Body = Never; func add(_ to: Collector, _ look: Look) { to.walk(own as! any ChartContent, look) } }
public struct AnyChartContent: ChartContent, Known {
    public typealias Body = Never
    let own: any ChartContent
    public nonisolated init(_ c: some ChartContent) { own = c }
    public nonisolated init(erasing c: some ChartContent) { own = c }
    func add(_ to: Collector, _ look: Look) { to.walk(own, look) }
}
/// Marks as one: what is said of it is said of them together.
public struct Plot<Content: ChartContent>: ChartContent, Known {
    public typealias Body = Never
    let content: Content
    public nonisolated init(@ChartContentBuilder content: () -> Content) { self.content = content() }
    func add(_ to: Collector, _ look: Look) { var l = look; l.whole = to.count(); to.walk(content, l) }
}
extension Optional: ChartContent, Known where Wrapped: ChartContent { func add(_ to: Collector, _ look: Look) { if let self { to.walk(self, look) } } }
extension ForEach: ChartContent, Known where Content: ChartContent { func add(_ to: Collector, _ look: Look) { for one in data { to.walk(content(one), look) } } }
extension ForEach where Content: ChartContent {
    public nonisolated init(_ data: Data, @ChartContentBuilder content: @escaping (Data.Element) -> Content) where Data.Element: Identifiable, ID == Data.Element.ID { self.init(data: data, id: { $0.id }, content: content) }
    public nonisolated init(_ data: Data, id: KeyPath<Data.Element, ID>, @ChartContentBuilder content: @escaping (Data.Element) -> Content) { self.init(data: data, id: { $0[keyPath: id] }, content: content) }
}
extension ForEach where Data == Range<Int>, ID == Int, Content: ChartContent { public nonisolated init(_ data: Range<Int>, @ChartContentBuilder content: @escaping (Int) -> Content) { self.init(data: data, id: { $0 }, content: content) } }
extension Group: ChartContent, Known where Content: ChartContent { func add(_ to: Collector, _ look: Look) { to.walk(content, look) } }
extension Group where Content: ChartContent { public nonisolated init(@ChartContentBuilder content: () -> Content) { self.init(own: content()) } }

// MARK: How a mark is to look

/// What modifiers say of a mark. Nothing: nobody said it.
struct Look {
    var ink: (any ShapeStyle)?, inkBy: Told?, opacity = 1.0, corner: CGFloat?, cornerStyle = RoundedCornerStyle.continuous
    var line: StrokeStyle?, lineBy: Told?, way: InterpolationMethod?
    var symbol: Sign?, symbolBy: Told?, size: CGSize?, sizeBy: Told?
    var places: [(by: Told, axis: Axis?, span: MarkDimension)] = []
    var shift: (x0: CGFloat, x1: CGFloat, y0: CGFloat, y1: CGFloat) = (0, 0, 0, 0)
    var z: Double = 0, alignsWithPlot = false
    /// What is done to several at once, each with a number of its own, the outermost first.
    var effects: [(id: Int, what: Effect)] = []
    var label: Text?, value: Text?, name: String?, hidden: Bool?
    /// The plot that it is part of, for who listens.
    var whole: Int?
}
enum Effect { case blur(CGFloat), shadow(Color, CGFloat, CGFloat, CGFloat), clip(any Shape, FillStyle), mask([One]), together, styled((AnyView) -> AnyView) }

/// What one mark was given for one way.
enum Side {
    /// Nothing: all there is of the plot.
    case none
    case at(Told), between(Told, Told)
    /// Points from the start of the plot, whatever the scale says.
    case fixed(CGFloat?, CGFloat?)
    var told: [Told] { switch self { case .at(let t): [t]; case .between(let a, let b): [a, b]; default: [] } }
    var isNone: Bool { if case .none = self { true } else { false } }
}
/// A mark, with all that was said of it.
struct One {
    enum Kind { case bar, line, area, point, rule, rectangle, sector }
    let kind: Kind
    var x = Side.none, y = Side.none
    var width = MarkDimension.automatic, height = MarkDimension.automatic, stacking = MarkStackingMethod.standard
    var series: Told?
    var angle: Told?, inner = MarkDimension.automatic, outer = MarkDimension.automatic, inset: CGFloat?
    var look = Look()
}

/// The marks of a chart, one after the other.
@MainActor final class Collector {
    private(set) var marks: [One] = [], notes: [Note] = []
    /// Functions, and before which mark each is. They go over the domain that the others give.
    var curves: [(own: Curve, look: Look, at: Int)] = []
    private var ids = 0
    func count() -> Int { ids += 1; return ids }
    func walk(_ c: any ChartContent, _ look: Look) {
        if let c = c as? any Known { return c.add(self, look) }
        func open<C: ChartContent>(_ c: C) { walk(c.body, look) }
        open(c)
    }
    func add(_ one: One, _ look: Look) { var one = one; one.look = look; marks.append(one) }
    func note(_ n: Note) { notes.append(n) }
    /// Marks between others, whose notes stay with them.
    func put(_ all: [One], at i: Int) {
        marks.insert(contentsOf: all, at: i)
        notes = notes.map { n in n.marks.lowerBound < i ? n : Note(marks: n.marks.lowerBound + all.count..<n.marks.upperBound + all.count, position: n.position, alignment: n.alignment, spacing: n.spacing, overflow: n.overflow, view: n.view) }
    }
}

/// Content with something more said of it.
public struct _Changed<Content: ChartContent>: ChartContent, Known {
    public typealias Body = Never
    let content: Content, change: (inout Look, Collector) -> Void
    nonisolated init(_ c: Content, _ f: @escaping (inout Look, Collector) -> Void) { (content, change) = (c, f) }
    func add(_ to: Collector, _ look: Look) { var l = look; change(&l, to); to.walk(content, l) }
}
extension ChartContent {
    nonisolated func changed(_ f: @escaping (inout Look) -> Void) -> _Changed<Self> { _Changed(self) { l, _ in f(&l) } }
    nonisolated func effect(_ e: Effect) -> _Changed<Self> { _Changed(self) { l, c in l.effects.append((MainActor.assumeIsolated { c.count() }, e)) } }

    public nonisolated func foregroundStyle<S: ShapeStyle>(_ s: S) -> some ChartContent { changed { $0.ink = s; $0.inkBy = nil } }
    public nonisolated func foregroundStyle<D: Plottable>(by v: PlottableValue<D>) -> some ChartContent { changed { $0.inkBy = v.own; $0.ink = nil } }
    public nonisolated func opacity(_ o: Double) -> some ChartContent { changed { $0.opacity *= o } }
    public nonisolated func cornerRadius(_ r: CGFloat, style: RoundedCornerStyle = .continuous) -> some ChartContent { changed { $0.corner = r; $0.cornerStyle = style } }
    public nonisolated func lineStyle(_ s: StrokeStyle) -> some ChartContent { changed { $0.line = s; $0.lineBy = nil } }
    public nonisolated func lineStyle<D: Plottable>(by v: PlottableValue<D>) -> some ChartContent { changed { $0.lineBy = v.own; $0.line = nil } }
    public nonisolated func interpolationMethod(_ m: InterpolationMethod) -> some ChartContent { changed { $0.way = m } }
    public nonisolated func symbol<S: ChartSymbolShape>(_ s: S) -> some ChartContent { changed { $0.symbol = .shape(s); $0.symbolBy = nil } }
    public nonisolated func symbol<D: Plottable>(by v: PlottableValue<D>) -> some ChartContent { changed { $0.symbolBy = v.own; $0.symbol = nil } }
    public nonisolated func symbol<V: View>(@ViewBuilder symbol: () -> V) -> some ChartContent { let v = AnyView(symbol()); return changed { $0.symbol = .view(v); $0.symbolBy = nil } }
    public nonisolated func symbolSize(_ s: CGSize) -> some ChartContent { changed { $0.size = s; $0.sizeBy = nil } }
    public nonisolated func symbolSize(_ area: CGFloat) -> some ChartContent { changed { $0.size = CGSize(area: area); $0.sizeBy = nil } }
    public nonisolated func symbolSize<D: Plottable>(by v: PlottableValue<D>) -> some ChartContent { changed { $0.sizeBy = v.own; $0.size = nil } }
    public nonisolated func position<P: Plottable>(by v: PlottableValue<P>, axis: Axis? = nil, span: MarkDimension = .automatic) -> some ChartContent { changed { $0.places.append((v.own, axis, span)) } }
    public nonisolated func offset(_ s: CGSize) -> some ChartContent { offset(x: s.width, y: s.height) }
    public nonisolated func offset(x: CGFloat = 0, y: CGFloat = 0) -> some ChartContent { offset(xStart: x, xEnd: x, yStart: y, yEnd: y) }
    public nonisolated func offset(x: CGFloat = 0, yStart: CGFloat = 0, yEnd: CGFloat = 0) -> some ChartContent { offset(xStart: x, xEnd: x, yStart: yStart, yEnd: yEnd) }
    public nonisolated func offset(xStart: CGFloat = 0, xEnd: CGFloat = 0, y: CGFloat = 0) -> some ChartContent { offset(xStart: xStart, xEnd: xEnd, yStart: y, yEnd: y) }
    public nonisolated func offset(xStart: CGFloat = 0, xEnd: CGFloat = 0, yStart: CGFloat = 0, yEnd: CGFloat = 0) -> _Changed<Self> { changed { $0.shift = ($0.shift.x0 + xStart, $0.shift.x1 + xEnd, $0.shift.y0 + yStart, $0.shift.y1 + yEnd) } }
    public nonisolated func zIndex(_ z: Double) -> some ChartContent { changed { $0.z = z } }
    public nonisolated func alignsMarkStylesWithPlotArea(_ on: Bool = true) -> some ChartContent { changed { $0.alignsWithPlot = on } }
    public nonisolated func blur(radius: CGFloat) -> some ChartContent { effect(.blur(radius)) }
    public nonisolated func shadow(color: Color = Color(.sRGBLinear, white: 0, opacity: 0.33), radius: CGFloat, x: CGFloat = 0, y: CGFloat = 0) -> some ChartContent { effect(.shadow(color, radius, x, y)) }
    public nonisolated func clipShape(_ s: some Shape, style: FillStyle = FillStyle()) -> some ChartContent { effect(.clip(s, style)) }
    public nonisolated func mask<C: ChartContent>(@ChartContentBuilder content: () -> C) -> some ChartContent {
        let over = content()
        return _Changed(self) { l, c in MainActor.assumeIsolated { let own = Collector(); own.walk(over, Look()); l.effects.append((c.count(), .mask(own.marks))) } }
    }
    public nonisolated func compositingLayer() -> some ChartContent { effect(.together) }
    public nonisolated func compositingLayer<V: View>(@ViewBuilder style f: @escaping (PlaceholderContentView<Self>) -> V) -> some ChartContent { effect(.styled { AnyView(f(PlaceholderContentView()).holding($0)) }) }
    public nonisolated func accessibilityLabel(_ t: Text) -> some ChartContent { changed { $0.label = t } }
    public nonisolated func accessibilityLabel(_ k: LocalizedStringKey) -> some ChartContent { accessibilityLabel(Text(k)) }
    @_disfavoredOverload public nonisolated func accessibilityLabel(_ r: LocalizedStringResource) -> some ChartContent { accessibilityLabel(Text(r)) }
    @_disfavoredOverload public nonisolated func accessibilityLabel<S: StringProtocol>(_ s: S) -> some ChartContent { accessibilityLabel(Text(s)) }
    public nonisolated func accessibilityValue(_ t: Text) -> some ChartContent { changed { $0.value = t } }
    public nonisolated func accessibilityValue(_ k: LocalizedStringKey) -> some ChartContent { accessibilityValue(Text(k)) }
    @_disfavoredOverload public nonisolated func accessibilityValue(_ r: LocalizedStringResource) -> some ChartContent { accessibilityValue(Text(r)) }
    @_disfavoredOverload public nonisolated func accessibilityValue<S: StringProtocol>(_ s: S) -> some ChartContent { accessibilityValue(Text(s)) }
    public nonisolated func accessibilityIdentifier(_ s: String) -> some ChartContent { changed { $0.name = s } }
    public nonisolated func accessibilityHidden(_ h: Bool) -> some ChartContent { changed { $0.hidden = h } }
}
extension CGSize { /// A circle of this area is so wide.
    init(area: CGFloat) { let side = 2 * (max(0, area) / .pi).squareRoot(); self.init(width: side, height: side) } }

// MARK: Dimensions and ways

/// How long or how thick: a share of the step between two values, less than it by so much, or so many points.
public struct MarkDimension: Hashable, Sendable, ExpressibleByIntegerLiteral, ExpressibleByFloatLiteral {
    enum Own: Hashable, Sendable { case automatic, ratio(CGFloat), inset(CGFloat), fixed(CGFloat) }
    let own: Own
    public static let automatic = Self(own: .automatic)
    public static func ratio(_ r: CGFloat) -> Self { Self(own: .ratio(r)) }
    public static func inset(_ n: CGFloat) -> Self { Self(own: .inset(n)) }
    public static func fixed(_ n: CGFloat) -> Self { Self(own: .fixed(n)) }
    init(own: Own) { self.own = own }
    public init(integerLiteral n: Int) { own = .fixed(CGFloat(n)) }
    public init(floatLiteral n: Double) { own = .fixed(CGFloat(n)) }
    /// How much of `whole` it is.
    func of(_ whole: CGFloat, or usual: CGFloat) -> CGFloat { switch own { case .automatic: usual; case .ratio(let r): whole * r; case .inset(let n): max(0, whole - 2 * n); case .fixed(let n): n } }
}
/// The same, for each of many.
public struct MarkDimensions<DataElement>: ExpressibleByIntegerLiteral, ExpressibleByFloatLiteral {
    let of: (DataElement) -> MarkDimension
    init(_ d: MarkDimension) { of = { _ in d } }
    init(of: @escaping (DataElement) -> MarkDimension) { self.of = of }
    public init(integerLiteral n: Int) { self.init(.fixed(CGFloat(n))) }
    public init(floatLiteral n: Double) { self.init(.fixed(CGFloat(n))) }
    public static var automatic: Self { Self(.automatic) }
    public static func ratio(_ r: CGFloat) -> Self { Self(.ratio(r)) }
    public static func inset(_ n: CGFloat) -> Self { Self(.inset(n)) }
    public static func fixed(_ n: CGFloat) -> Self { Self(.fixed(n)) }
    public static func ratio(_ p: KeyPath<DataElement, CGFloat>) -> Self { Self { .ratio($0[keyPath: p]) } }
    public static func inset(_ p: KeyPath<DataElement, CGFloat>) -> Self { Self { .inset($0[keyPath: p]) } }
    public static func fixed(_ p: KeyPath<DataElement, CGFloat>) -> Self { Self { .fixed($0[keyPath: p]) } }
}
public struct MarkStackingMethod: Hashable, Sendable { let own: Int; public static let standard = Self(own: 0), normalized = Self(own: 1), center = Self(own: 2), unstacked = Self(own: 3) }
public struct InterpolationMethod: Hashable, Sendable, CustomStringConvertible {
    enum Own: Hashable, Sendable { case linear, monotone, cardinal(CGFloat), catmullRom(CGFloat), start, center, end }
    let own: Own
    public static let linear = Self(own: .linear), monotone = Self(own: .monotone), cardinal = Self(own: .cardinal(0)), catmullRom = Self(own: .catmullRom(0.5)), stepStart = Self(own: .start), stepCenter = Self(own: .center), stepEnd = Self(own: .end)
    public static func cardinal(tension: CGFloat) -> Self { Self(own: .cardinal(tension)) }
    public static func catmullRom(alpha: CGFloat) -> Self { Self(own: .catmullRom(alpha)) }
    public var description: String { switch own { case .linear: "linear"; case .monotone: "monotone"; case .cardinal: "cardinal"; case .catmullRom: "catmullRom"; case .start: "stepStart"; case .center: "stepCenter"; case .end: "stepEnd" } }
}

// MARK: Notes beside marks

public struct AnnotationPosition: Hashable, Sendable {
    /// To which side of the mark: −1 before, 1 after, 0 in its middle.
    let x: Int, y: Int, isAutomatic: Bool
    private init(_ x: Int, _ y: Int, _ a: Bool = false) { (self.x, self.y, isAutomatic) = (x, y, a) }
    public static let automatic = Self(0, -1, true), overlay = Self(0, 0), top = Self(0, -1), bottom = Self(0, 1), leading = Self(-1, 0), trailing = Self(1, 0), topLeading = Self(-1, -1), topTrailing = Self(1, -1), bottomLeading = Self(-1, 1), bottomTrailing = Self(1, 1)
}
/// What becomes of a note that doesn't fit into the plot or the chart.
public struct AnnotationOverflowResolution: Hashable, Sendable {
    public struct Boundary: Hashable, Sendable { let own: Int; public static let automatic = Self(own: 0), plot = Self(own: 1), chart = Self(own: 2) }
    public struct Strategy: Hashable, Sendable {
        enum Own: Hashable, Sendable { case automatic, fit(Boundary), padScale, disabled }
        let own: Own
        public static let automatic = Self(own: .automatic), fit = Self(own: .fit(.automatic)), padScale = Self(own: .padScale), disabled = Self(own: .disabled)
        public static func fit(to b: Boundary) -> Self { Self(own: .fit(b)) }
    }
    public var x: Strategy, y: Strategy
    public init(x: Strategy = .automatic, y: Strategy = .automatic) { (self.x, self.y) = (x, y) }
    public static let automatic = Self()
}
public struct AnnotationContext { public let targetSize: CGSize }
struct Note { let marks: Range<Int>, position: AnnotationPosition, alignment: Alignment?, spacing: CGFloat?, overflow: AnnotationOverflowResolution, view: (AnnotationContext) -> AnyView }
public struct _Noted<Content: ChartContent>: ChartContent, Known {
    public typealias Body = Never
    let content: Content, position: AnnotationPosition, alignment: Alignment?, spacing: CGFloat?, overflow: AnnotationOverflowResolution, view: (AnnotationContext) -> AnyView
    func add(_ to: Collector, _ look: Look) { let from = to.marks.count; to.walk(content, look); if to.marks.count > from { to.note(Note(marks: from..<to.marks.count, position: position, alignment: alignment, spacing: spacing, overflow: overflow, view: view)) } }
}
extension ChartContent {
    public nonisolated func annotation<C: View>(position: AnnotationPosition = .automatic, alignment: Alignment? = nil, spacing: CGFloat? = nil, @ViewBuilder content: @escaping () -> C) -> some ChartContent { _Noted(content: self, position: position, alignment: alignment, spacing: spacing, overflow: .automatic) { _ in AnyView(content()) } }
    public nonisolated func annotation<C: View>(position: AnnotationPosition = .automatic, alignment: Alignment? = nil, spacing: CGFloat? = nil, @ViewBuilder content: @escaping (AnnotationContext) -> C) -> some ChartContent { _Noted(content: self, position: position, alignment: alignment, spacing: spacing, overflow: .automatic) { AnyView(content($0)) } }
    public nonisolated func annotation<C: View>(position: AnnotationPosition = .automatic, alignment: Alignment? = nil, spacing: CGFloat? = nil, overflowResolution: AnnotationOverflowResolution, @ViewBuilder content: @escaping () -> C) -> some ChartContent { _Noted(content: self, position: position, alignment: alignment, spacing: spacing, overflow: overflowResolution) { _ in AnyView(content()) } }
    public nonisolated func annotation<C: View>(position: AnnotationPosition = .automatic, alignment: Alignment? = nil, spacing: CGFloat? = nil, overflowResolution: AnnotationOverflowResolution, @ViewBuilder content: @escaping (AnnotationContext) -> C) -> some ChartContent { _Noted(content: self, position: position, alignment: alignment, spacing: spacing, overflow: overflowResolution) { AnyView(content($0)) } }
}
