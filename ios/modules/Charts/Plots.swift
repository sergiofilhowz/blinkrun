import SwiftUI

// Plots that take all of their data at once, with a key path for each side; and those of a function.

@MainActor @preconcurrency public protocol VectorizedChartContent<DataElement>: ChartContent { associatedtype DataElement }

/// A mark for each element, and what is said of each. What was said of the plot nearer to it is done later, and counts.
@MainActor protocol Vectored: Known { func plot(_ to: Collector, _ look: Look, _ say: [(Any, inout Look) -> Void]) }
extension Vectored { func add(_ to: Collector, _ look: Look) { plot(to, look, []) } }

public struct _ChangedPlot<Content: VectorizedChartContent>: VectorizedChartContent, Vectored {
    public typealias Body = Never
    public typealias DataElement = Content.DataElement
    let content: Content, say: (Any, inout Look) -> Void
    func plot(_ to: Collector, _ look: Look, _ say: [(Any, inout Look) -> Void]) { (content as! any Vectored).plot(to, look, say + [self.say]) }
}
extension VectorizedChartContent {
    nonisolated func each(_ f: @escaping (DataElement, inout Look) -> Void) -> _ChangedPlot<Self> { _ChangedPlot(content: self) { e, l in f(e as! DataElement, &l) } }

    public nonisolated func foregroundStyle<S: ShapeStyle>(_ p: KeyPath<DataElement, S>) -> some VectorizedChartContent<DataElement> { each { $1.ink = $0[keyPath: p]; $1.inkBy = nil } }
    public nonisolated func foregroundStyle<D: Plottable>(by v: PlottableProjection<DataElement, D>) -> some VectorizedChartContent<DataElement> { each { $1.inkBy = v.of($0); $1.ink = nil } }
    public nonisolated func opacity(_ p: KeyPath<DataElement, Double>) -> some VectorizedChartContent<DataElement> { each { $1.opacity *= $0[keyPath: p] } }
    public nonisolated func cornerRadius(_ p: KeyPath<DataElement, CGFloat>, style: RoundedCornerStyle = .continuous) -> some VectorizedChartContent<DataElement> { each { $1.corner = $0[keyPath: p]; $1.cornerStyle = style } }
    public nonisolated func lineStyle(_ p: KeyPath<DataElement, StrokeStyle>) -> some VectorizedChartContent<DataElement> { each { $1.line = $0[keyPath: p]; $1.lineBy = nil } }
    public nonisolated func lineStyle<D: Plottable>(by v: PlottableProjection<DataElement, D>) -> some VectorizedChartContent<DataElement> { each { $1.lineBy = v.of($0); $1.line = nil } }
    public nonisolated func symbol<S: ChartSymbolShape>(_ p: KeyPath<DataElement, S>) -> some VectorizedChartContent<DataElement> { each { $1.symbol = .shape($0[keyPath: p]); $1.symbolBy = nil } }
    public nonisolated func symbol<D: Plottable>(by v: PlottableProjection<DataElement, D>) -> some VectorizedChartContent<DataElement> { each { $1.symbolBy = v.of($0); $1.symbol = nil } }
    public nonisolated func symbolSize(_ p: KeyPath<DataElement, CGFloat>) -> some VectorizedChartContent<DataElement> { each { $1.size = CGSize(area: $0[keyPath: p]); $1.sizeBy = nil } }
    public nonisolated func symbolSize(_ p: KeyPath<DataElement, CGSize>) -> some VectorizedChartContent<DataElement> { each { $1.size = $0[keyPath: p]; $1.sizeBy = nil } }
    public nonisolated func symbolSize<D: Plottable>(by v: PlottableProjection<DataElement, D>) -> some VectorizedChartContent<DataElement> { each { $1.sizeBy = v.of($0); $1.size = nil } }
    public nonisolated func position<D: Plottable>(by v: PlottableProjection<DataElement, D>, axis: Axis? = nil, span: MarkDimension = .automatic) -> some VectorizedChartContent<DataElement> { each { $1.places.append((v.of($0), axis, span)) } }
    public nonisolated func zIndex(_ p: KeyPath<DataElement, Double>) -> some VectorizedChartContent<DataElement> { each { $1.z = $0[keyPath: p] } }
    public nonisolated func accessibilityLabel(_ p: KeyPath<DataElement, Text>) -> some VectorizedChartContent<DataElement> { each { $1.label = $0[keyPath: p] } }
    public nonisolated func accessibilityLabel<S: StringProtocol>(_ p: KeyPath<DataElement, S>) -> some VectorizedChartContent<DataElement> { each { $1.label = Text($0[keyPath: p]) } }
    public nonisolated func accessibilityValue(_ p: KeyPath<DataElement, Text>) -> some VectorizedChartContent<DataElement> { each { $1.value = $0[keyPath: p] } }
    public nonisolated func accessibilityValue<S: StringProtocol>(_ p: KeyPath<DataElement, S>) -> some VectorizedChartContent<DataElement> { each { $1.value = Text($0[keyPath: p]) } }
    public nonisolated func accessibilityIdentifier(_ p: KeyPath<DataElement, String>) -> some VectorizedChartContent<DataElement> { each { $1.name = $0[keyPath: p] } }
    public nonisolated func accessibilityHidden(_ p: KeyPath<DataElement, Bool>) -> some VectorizedChartContent<DataElement> { each { $1.hidden = $0[keyPath: p] } }
}

public struct BarPlot<Data: RandomAccessCollection>: VectorizedChartContent, Vectored {
    public typealias Body = Never
    public typealias DataElement = Data.Element
    let data: Data, one: (Data.Element) -> One
    func plot(_ to: Collector, _ look: Look, _ say: [(Any, inout Look) -> Void]) { to.add(data, one, look, say) }
    public nonisolated init<X: Plottable, Y: Plottable>(_ d: Data, x: PlottableProjection<Data.Element, X>, y: PlottableProjection<Data.Element, Y>, width: MarkDimension = .automatic, height: MarkDimension = .automatic, stacking: MarkStackingMethod = .standard) { data = d; one = { One(kind: .bar, x: .at(x.of($0)), y: .at(y.of($0)), width: width, height: height, stacking: stacking) } }
    public nonisolated init<X: Plottable, Y: Plottable>(_ d: Data, x: PlottableProjection<Data.Element, X>, yStart: PlottableProjection<Data.Element, Y>, yEnd: PlottableProjection<Data.Element, Y>, width: MarkDimension = .automatic) { data = d; one = { One(kind: .bar, x: .at(x.of($0)), y: .between(yStart.of($0), yEnd.of($0)), width: width) } }
    public nonisolated init<X: Plottable, Y: Plottable>(_ d: Data, xStart: PlottableProjection<Data.Element, X>, xEnd: PlottableProjection<Data.Element, X>, y: PlottableProjection<Data.Element, Y>, height: MarkDimension = .automatic) { data = d; one = { One(kind: .bar, x: .between(xStart.of($0), xEnd.of($0)), y: .at(y.of($0)), height: height) } }
    public nonisolated init<X: Plottable>(_ d: Data, x: PlottableProjection<Data.Element, X>, yStart: CGFloat? = nil, yEnd: CGFloat? = nil, width: MarkDimension = .automatic, stacking: MarkStackingMethod = .standard) { data = d; one = { One(kind: .bar, x: .at(x.of($0)), y: .fixed(yStart, yEnd), width: width, stacking: stacking) } }
    public nonisolated init<Y: Plottable>(_ d: Data, xStart: CGFloat? = nil, xEnd: CGFloat? = nil, y: PlottableProjection<Data.Element, Y>, height: MarkDimension = .automatic, stacking: MarkStackingMethod = .standard) { data = d; one = { One(kind: .bar, x: .fixed(xStart, xEnd), y: .at(y.of($0)), height: height, stacking: stacking) } }
}
public struct RectanglePlot<Data: RandomAccessCollection>: VectorizedChartContent, Vectored {
    public typealias Body = Never
    public typealias DataElement = Data.Element
    let data: Data, one: (Data.Element) -> One
    func plot(_ to: Collector, _ look: Look, _ say: [(Any, inout Look) -> Void]) { to.add(data, one, look, say) }
    public nonisolated init<X: Plottable, Y: Plottable>(_ d: Data, x: PlottableProjection<Data.Element, X>, y: PlottableProjection<Data.Element, Y>, width: MarkDimension = .automatic, height: MarkDimension = .automatic) { data = d; one = { One(kind: .rectangle, x: .at(x.of($0)), y: .at(y.of($0)), width: width, height: height) } }
    public nonisolated init<X: Plottable, Y: Plottable>(_ d: Data, xStart: PlottableProjection<Data.Element, X>, xEnd: PlottableProjection<Data.Element, X>, yStart: PlottableProjection<Data.Element, Y>, yEnd: PlottableProjection<Data.Element, Y>) { data = d; one = { One(kind: .rectangle, x: .between(xStart.of($0), xEnd.of($0)), y: .between(yStart.of($0), yEnd.of($0))) } }
    public nonisolated init<X: Plottable, Y: Plottable>(_ d: Data, x: PlottableProjection<Data.Element, X>, yStart: PlottableProjection<Data.Element, Y>, yEnd: PlottableProjection<Data.Element, Y>, width: MarkDimension = .automatic) { data = d; one = { One(kind: .rectangle, x: .at(x.of($0)), y: .between(yStart.of($0), yEnd.of($0)), width: width) } }
    public nonisolated init<X: Plottable, Y: Plottable>(_ d: Data, xStart: PlottableProjection<Data.Element, X>, xEnd: PlottableProjection<Data.Element, X>, y: PlottableProjection<Data.Element, Y>, height: MarkDimension = .automatic) { data = d; one = { One(kind: .rectangle, x: .between(xStart.of($0), xEnd.of($0)), y: .at(y.of($0)), height: height) } }
}
public struct PointPlot<Data: RandomAccessCollection>: VectorizedChartContent, Vectored {
    public typealias Body = Never
    public typealias DataElement = Data.Element
    let data: Data, one: (Data.Element) -> One
    func plot(_ to: Collector, _ look: Look, _ say: [(Any, inout Look) -> Void]) { to.add(data, one, look, say) }
    public nonisolated init<X: Plottable, Y: Plottable>(_ d: Data, x: PlottableProjection<Data.Element, X>, y: PlottableProjection<Data.Element, Y>) { data = d; one = { One(kind: .point, x: .at(x.of($0)), y: .at(y.of($0))) } }
    public nonisolated init<X: Plottable>(_ d: Data, x: PlottableProjection<Data.Element, X>, y: CGFloat? = nil) { data = d; one = { One(kind: .point, x: .at(x.of($0)), y: .fixed(y, y)) } }
    public nonisolated init<Y: Plottable>(_ d: Data, x: CGFloat? = nil, y: PlottableProjection<Data.Element, Y>) { data = d; one = { One(kind: .point, x: .fixed(x, x), y: .at(y.of($0))) } }
}
public struct RulePlot<Data: RandomAccessCollection>: VectorizedChartContent, Vectored {
    public typealias Body = Never
    public typealias DataElement = Data.Element
    let data: Data, one: (Data.Element) -> One
    func plot(_ to: Collector, _ look: Look, _ say: [(Any, inout Look) -> Void]) { to.add(data, one, look, say) }
    public nonisolated init<X: Plottable, Y: Plottable>(_ d: Data, xStart: PlottableProjection<Data.Element, X>, xEnd: PlottableProjection<Data.Element, X>, y: PlottableProjection<Data.Element, Y>) { data = d; one = { One(kind: .rule, x: .between(xStart.of($0), xEnd.of($0)), y: .at(y.of($0))) } }
    public nonisolated init<X: Plottable, Y: Plottable>(_ d: Data, x: PlottableProjection<Data.Element, X>, yStart: PlottableProjection<Data.Element, Y>, yEnd: PlottableProjection<Data.Element, Y>) { data = d; one = { One(kind: .rule, x: .at(x.of($0)), y: .between(yStart.of($0), yEnd.of($0))) } }
    public nonisolated init<X: Plottable>(_ d: Data, x: PlottableProjection<Data.Element, X>, yStart: CGFloat? = nil, yEnd: CGFloat? = nil) { data = d; one = { One(kind: .rule, x: .at(x.of($0)), y: .fixed(yStart, yEnd)) } }
    public nonisolated init<Y: Plottable>(_ d: Data, xStart: CGFloat? = nil, xEnd: CGFloat? = nil, y: PlottableProjection<Data.Element, Y>) { data = d; one = { One(kind: .rule, x: .fixed(xStart, xEnd), y: .at(y.of($0))) } }
}
public struct SectorPlot<Data: RandomAccessCollection>: VectorizedChartContent, Vectored {
    public typealias Body = Never
    public typealias DataElement = Data.Element
    let data: Data, one: (Data.Element) -> One
    func plot(_ to: Collector, _ look: Look, _ say: [(Any, inout Look) -> Void]) { to.add(data, one, look, say) }
    public nonisolated init<V: Plottable>(_ d: Data, angle: PlottableProjection<Data.Element, V>, innerRadius: MarkDimension = .automatic, outerRadius: MarkDimension = .automatic, angularInset: CGFloat? = nil) { data = d; one = { One(kind: .sector, angle: angle.of($0), inner: innerRadius, outer: outerRadius, inset: angularInset) } }
}
public struct LinePlot<Data: RandomAccessCollection>: VectorizedChartContent, Vectored {
    public typealias Body = Never
    public typealias DataElement = Data.Element
    let data: Data, one: (Data.Element) -> One
    var curve: Curve?
    func plot(_ to: Collector, _ look: Look, _ say: [(Any, inout Look) -> Void]) { if let curve { to.add(curve, look) } else { to.add(data, one, look, say) } }
    public nonisolated init<X: Plottable, Y: Plottable>(_ d: Data, x: PlottableProjection<Data.Element, X>, y: PlottableProjection<Data.Element, Y>) { data = d; one = { One(kind: .line, x: .at(x.of($0)), y: .at(y.of($0))) } }
    public nonisolated init<X: Plottable, Y: Plottable, S: Plottable>(_ d: Data, x: PlottableProjection<Data.Element, X>, y: PlottableProjection<Data.Element, Y>, series: PlottableProjection<Data.Element, S>) { data = d; one = { One(kind: .line, x: .at(x.of($0)), y: .at(y.of($0)), series: series.of($0)) } }
}
public struct AreaPlot<Data: RandomAccessCollection>: VectorizedChartContent, Vectored {
    public typealias Body = Never
    public typealias DataElement = Data.Element
    let data: Data, one: (Data.Element) -> One
    var curve: Curve?
    func plot(_ to: Collector, _ look: Look, _ say: [(Any, inout Look) -> Void]) { if let curve { to.add(curve, look) } else { to.add(data, one, look, say) } }
    public nonisolated init<X: Plottable, Y: Plottable>(_ d: Data, x: PlottableProjection<Data.Element, X>, y: PlottableProjection<Data.Element, Y>, stacking: MarkStackingMethod = .standard) { data = d; one = { One(kind: .area, x: .at(x.of($0)), y: .at(y.of($0)), stacking: stacking) } }
    public nonisolated init<X: Plottable, Y: Plottable, S: Plottable>(_ d: Data, x: PlottableProjection<Data.Element, X>, y: PlottableProjection<Data.Element, Y>, series: PlottableProjection<Data.Element, S>, stacking: MarkStackingMethod = .standard) { data = d; one = { One(kind: .area, x: .at(x.of($0)), y: .at(y.of($0)), stacking: stacking, series: series.of($0)) } }
    public nonisolated init<X: Plottable, Y: Plottable>(_ d: Data, x: PlottableProjection<Data.Element, X>, yStart: PlottableProjection<Data.Element, Y>, yEnd: PlottableProjection<Data.Element, Y>) { data = d; one = { One(kind: .area, x: .at(x.of($0)), y: .between(yStart.of($0), yEnd.of($0))) } }
}

// MARK: Functions

/// One place of a curve, for the plots of a function.
public struct FunctionPoint { let x: Told, y: Told, to: Told? }
extension Collector {
    func add<D: Sequence>(_ data: D, _ one: (D.Element) -> One, _ look: Look, _ say: [(Any, inout Look) -> Void]) { for e in data { var l = look; for f in say { f(e, &l) }; add(one(e), l) } }
    /// The function at as many places as a curve needs to be smooth, over its own domain or over that of the chart.
    func add(_ f: Curve, _ look: Look) { curves.append((f, look, marks.count)) }
    /// The marks of the functions, once it is known what they go over: what the app said, or what the other marks do.
    func trace(_ s: ScaleSaid) {
        guard !curves.isEmpty else { return }
        var ends: [Double] = []
        switch s.domain?.own { case .ends(let a, let b): ends = [a, b].compactMap(\.along); case .these(let all): ends = all.compactMap(\.along); default: break }
        if ends.isEmpty { ends = marks.flatMap { $0.x.told.compactMap(\.from.along) } }
        let over = (ends.min() ?? 0)...(ends.max() ?? 1)
        for (i, c) in curves.enumerated().reversed() { put(c.own.marks(over, c.look, i), at: c.at) }
    }
}
struct Curve {
    let kind: One.Kind, labels: (Text, Text), domain: ClosedRange<Double>?, along: (Double) -> (x: Double, y: Double, to: Double?)
    static let steps = 200
    func marks(_ over: ClosedRange<Double>, _ look: Look, _ series: Int) -> [One] {
        let d = domain ?? over
        return (0...Self.steps).compactMap { i in
            let p = along(d.lowerBound + (d.upperBound - d.lowerBound) * Double(i) / Double(Self.steps))
            guard p.x.isFinite, p.y.isFinite, p.to?.isFinite ?? true else { return nil }
            func told(_ l: Text, _ v: Double) -> Told { Told(label: l, from: .number(v)) }
            let s = told(Text(verbatim: ""), Double(series))
            var one = One(kind: kind, x: .at(told(labels.0, p.x)), y: p.to.map { .between(told(labels.1, p.y), told(labels.1, $0)) } ?? .at(told(labels.1, p.y)), stacking: .unstacked, series: s)
            one.look = look
            return one
        }
    }
}
extension LinePlot where Data == [FunctionPoint] {
    public nonisolated init(x: LocalizedStringKey, y: LocalizedStringKey, domain: ClosedRange<Double>? = nil, function f: @escaping @Sendable (Double) -> Double) { self.init(Curve(kind: .line, labels: (Text(x), Text(y)), domain: domain) { ($0, f($0), nil) }) }
    public nonisolated init(x: LocalizedStringKey, y: LocalizedStringKey, t: LocalizedStringKey, domain: ClosedRange<Double>, function f: @escaping @Sendable (Double) -> (x: Double, y: Double)) { self.init(Curve(kind: .line, labels: (Text(x), Text(y)), domain: domain) { let p = f($0); return (p.x, p.y, nil) }) }
    nonisolated init(_ c: Curve) { data = []; one = { _ in One(kind: .line) }; curve = c }
}
extension AreaPlot where Data == [FunctionPoint] {
    public nonisolated init(x: LocalizedStringKey, y: LocalizedStringKey, domain: ClosedRange<Double>? = nil, function f: @escaping @Sendable (Double) -> Double) { self.init(Curve(kind: .area, labels: (Text(x), Text(y)), domain: domain) { ($0, 0, f($0)) }) }
    public nonisolated init(x: LocalizedStringKey, yStart: LocalizedStringKey, yEnd: LocalizedStringKey, domain: ClosedRange<Double>? = nil, function f: @escaping @Sendable (Double) -> (yStart: Double, yEnd: Double)) { self.init(Curve(kind: .area, labels: (Text(x), Text(yStart)), domain: domain) { let p = f($0); return ($0, p.yStart, p.yEnd) }) }
    nonisolated init(_ c: Curve) { data = []; one = { _ in One(kind: .area) }; curve = c }
}

// MARK: In space

/// Charts with depth aren't drawn here.
@MainActor @preconcurrency public protocol Chart3DContent {}
@resultBuilder public struct Chart3DContentBuilder {
    public static func buildBlock<each C: Chart3DContent>(_ c: repeat each C) -> _Several3D { _Several3D() }
    public static func buildIf<C: Chart3DContent>(_ c: C?) -> _Several3D { _Several3D() }
}
public struct _Several3D: Chart3DContent {}
public struct SurfacePlot: Chart3DContent { public nonisolated init(x: LocalizedStringKey, y: LocalizedStringKey, z: LocalizedStringKey, function: @escaping @Sendable (Double, Double) -> Double) {} }
extension PointMark: Chart3DContent { public nonisolated init<X: Plottable, Y: Plottable, Z: Plottable>(x: PlottableValue<X>, y: PlottableValue<Y>, z: PlottableValue<Z>) { self.init(x: x, y: y) } }
extension RuleMark: Chart3DContent {}
extension RectangleMark: Chart3DContent {}
extension ForEach: Chart3DContent where Content: Chart3DContent {}
@MainActor @preconcurrency public struct Chart3D<Content: Chart3DContent>: View {
    public nonisolated init(@Chart3DContentBuilder content: () -> Content) {}
    public nonisolated init<Data: RandomAccessCollection, C: Chart3DContent>(_ data: Data, @Chart3DContentBuilder content: @escaping (Data.Element) -> C) where Data.Element: Identifiable, Content == ForEach<Data, Data.Element.ID, C> {}
    public var body: some View { let _: Never = unready("Chart3D"); EmptyView() }
}
