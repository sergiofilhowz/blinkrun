import SwiftUI

// What the app says of a scale: the values that it goes over, what they become, and by which law.

public struct ScaleType: Hashable, Sendable {
    enum Own: Hashable, Sendable { case linear, log, power(Double), symmetric(Double), date, category }
    let own: Own
    public static let linear = Self(own: .linear), log = Self(own: .log), squareRoot = Self(own: .power(0.5)), date = Self(own: .date), category = Self(own: .category), symmetricLog = Self(own: .symmetric(1))
    public static func power(exponent: Double) -> Self { Self(own: .power(exponent)) }
    public static func symmetricLog(slopeAtZero: Double) -> Self { Self(own: .symmetric(slopeAtZero)) }
}

/// What a domain comes to.
public struct _Domain {
    enum Own { case these([Datum]), ends(Datum, Datum), automatic(AutomaticScaleDomain) }
    let own: Own
}
public protocol ScaleDomain { var _domain: _Domain { get } }
extension Array: ScaleDomain where Element: Plottable { public var _domain: _Domain { _Domain(own: .these(map(\.datum))) } }
extension ClosedRange: ScaleDomain where Bound: Plottable { public var _domain: _Domain { _Domain(own: .ends(lowerBound.datum, upperBound.datum)) } }
extension Range: ScaleDomain where Bound: Plottable { public var _domain: _Domain { _Domain(own: .ends(lowerBound.datum, upperBound.datum)) } }
public struct AutomaticScaleDomain: ScaleDomain {
    var zero: Bool?, reversed: Bool?, change: (([Datum]) -> [Datum])?
    public var _domain: _Domain { _Domain(own: .automatic(self)) }
}
extension ScaleDomain where Self == AutomaticScaleDomain {
    public static var automatic: Self { Self() }
    public static func automatic(includesZero: Bool? = nil, reversed: Bool? = nil) -> Self { Self(zero: includesZero, reversed: reversed) }
    public static func automatic<V: Plottable>(includesZero: Bool? = nil, reversed: Bool? = nil, dataType: V.Type = V.self, modifyInferredDomain f: @escaping (inout [V]) -> Void) -> Self {
        Self(zero: includesZero, reversed: reversed) { all in var v = all.compactMap { V($0) }; f(&v); return v.map(\.datum) }
    }
}

/// What the values of a scale become.
public protocol ScaleRange { associatedtype VisualValue }
/// Places along the plot: from its start and to its end, so many points from either.
public protocol PositionScaleRange: ScaleRange { var _ends: (start: CGFloat, end: CGFloat, far: CGFloat?) { get } }
public struct PlotDimensionScaleRange: PositionScaleRange { public typealias VisualValue = CGFloat; public var _ends: (start: CGFloat, end: CGFloat, far: CGFloat?) }
extension ClosedRange: ScaleRange where Bound == CGFloat { public typealias VisualValue = CGFloat }
extension ClosedRange: PositionScaleRange where Bound == CGFloat { public var _ends: (start: CGFloat, end: CGFloat, far: CGFloat?) { (lowerBound, 0, upperBound) } }
extension PositionScaleRange where Self == PlotDimensionScaleRange {
    public static var plotDimension: Self { Self(_ends: (0, 0, nil)) }
    public static func plotDimension(padding: CGFloat) -> Self { Self(_ends: (padding, padding, nil)) }
    public static func plotDimension(startPadding: CGFloat = 0, endPadding: CGFloat = 0) -> Self { Self(_ends: (startPadding, endPadding, nil)) }
}

/// What was said of one scale. Nothing: all of it is found in the data.
struct ScaleSaid {
    var domain: _Domain?, type: ScaleType?
    var ends: (start: CGFloat, end: CGFloat, far: CGFloat?)?
    /// Styles, signs or sizes: for each value, or one after the other.
    var of: ((Datum) -> Any?)?, all: [Any]?
}
/// What an axis is: what the system makes of the data, nothing, or what the app wrote.
enum AxisSaid { case usual, none, these([any AxisContent]) }
struct Title { let view: AnyView, position: AnnotationPosition, alignment: Alignment?, spacing: CGFloat? }
enum LegendSaid { case usual, none, at(AnnotationPosition, Alignment?, CGFloat?, AnyView?) }

/// All that is said of the charts in a view.
struct Said {
    var x = Way(), y = Way()
    struct Way {
        /// Whether it is shown and what is in it are said apart, and neither forgets the other.
        var shown = true, marks = AxisSaid.usual
        var axis: AxisSaid { shown ? marks : .none }
        var titles: [Title] = [], scale = ScaleSaid()
        var scrolls = false, seen: Double?, picks: [Picking] = [], begins: Datum?, at: Following?
        var style: ((ChartAxisContent) -> AnyView)?
    }
    var ink = ScaleSaid(), symbol = ScaleSaid(), size = ScaleSaid(), line = ScaleSaid(), angle = ScaleSaid()
    var legendShown = true, legendSaid = LegendSaid.usual
    var legend: LegendSaid { legendShown ? legendSaid : .none }
    var plot: [(ChartPlotContent) -> AnyView] = []
    var under: [(Alignment, (ChartProxy) -> AnyView)] = [], over: [(Alignment, (ChartProxy) -> AnyView)] = []
    var turns: [Picking] = [], gesture: ((ChartProxy) -> AnyGesture<Void>)?, aims: (any ChartScrollTargetBehavior)?
}
private struct SaidKey: EnvironmentKey { static var defaultValue: Said { Said() } }
extension EnvironmentValues { var chart: Said { get { self[SaidKey.self] } set { self[SaidKey.self] = newValue } } }

extension View {
    nonisolated func chart(_ f: @escaping (inout Said) -> Void) -> some View { transformEnvironment(\.chart, transform: f) }

    public nonisolated func chartXAxis(_ v: Visibility) -> some View { chart { $0.x.shown = v != .hidden } }
    public nonisolated func chartYAxis(_ v: Visibility) -> some View { chart { $0.y.shown = v != .hidden } }
    public nonisolated func chartXAxis<C: AxisContent>(@AxisContentBuilder content: () -> C) -> some View { let c = content(); return chart { $0.x.marks = .these([c]) } }
    public nonisolated func chartYAxis<C: AxisContent>(@AxisContentBuilder content: () -> C) -> some View { let c = content(); return chart { $0.y.marks = .these([c]) } }
    public nonisolated func chartXAxisStyle<C: View>(@ViewBuilder content: @escaping (ChartAxisContent) -> C) -> some View { chart { $0.x.style = { AnyView(content($0)) } } }
    public nonisolated func chartYAxisStyle<C: View>(@ViewBuilder content: @escaping (ChartAxisContent) -> C) -> some View { chart { $0.y.style = { AnyView(content($0)) } } }

    public nonisolated func chartXAxisLabel<C: View>(position: AnnotationPosition = .automatic, alignment: Alignment? = nil, spacing: CGFloat? = nil, @ViewBuilder content: () -> C) -> some View { let t = Title(view: AnyView(content()), position: position, alignment: alignment, spacing: spacing); return chart { $0.x.titles.append(t) } }
    public nonisolated func chartXAxisLabel(_ t: Text, position: AnnotationPosition = .automatic, alignment: Alignment? = nil, spacing: CGFloat? = nil) -> some View { chartXAxisLabel(position: position, alignment: alignment, spacing: spacing) { t } }
    public nonisolated func chartXAxisLabel(_ k: LocalizedStringKey, position: AnnotationPosition = .automatic, alignment: Alignment? = nil, spacing: CGFloat? = nil) -> some View { chartXAxisLabel(Text(k), position: position, alignment: alignment, spacing: spacing) }
    @_disfavoredOverload public nonisolated func chartXAxisLabel(_ r: LocalizedStringResource, position: AnnotationPosition = .automatic, alignment: Alignment? = nil, spacing: CGFloat? = nil) -> some View { chartXAxisLabel(Text(r), position: position, alignment: alignment, spacing: spacing) }
    @_disfavoredOverload public nonisolated func chartXAxisLabel<S: StringProtocol>(_ s: S, position: AnnotationPosition = .automatic, alignment: Alignment? = nil, spacing: CGFloat? = nil) -> some View { chartXAxisLabel(Text(s), position: position, alignment: alignment, spacing: spacing) }
    public nonisolated func chartYAxisLabel<C: View>(position: AnnotationPosition = .automatic, alignment: Alignment? = nil, spacing: CGFloat? = nil, @ViewBuilder content: () -> C) -> some View { let t = Title(view: AnyView(content()), position: position, alignment: alignment, spacing: spacing); return chart { $0.y.titles.append(t) } }
    public nonisolated func chartYAxisLabel(_ t: Text, position: AnnotationPosition = .automatic, alignment: Alignment? = nil, spacing: CGFloat? = nil) -> some View { chartYAxisLabel(position: position, alignment: alignment, spacing: spacing) { t } }
    public nonisolated func chartYAxisLabel(_ k: LocalizedStringKey, position: AnnotationPosition = .automatic, alignment: Alignment? = nil, spacing: CGFloat? = nil) -> some View { chartYAxisLabel(Text(k), position: position, alignment: alignment, spacing: spacing) }
    @_disfavoredOverload public nonisolated func chartYAxisLabel(_ r: LocalizedStringResource, position: AnnotationPosition = .automatic, alignment: Alignment? = nil, spacing: CGFloat? = nil) -> some View { chartYAxisLabel(Text(r), position: position, alignment: alignment, spacing: spacing) }
    @_disfavoredOverload public nonisolated func chartYAxisLabel<S: StringProtocol>(_ s: S, position: AnnotationPosition = .automatic, alignment: Alignment? = nil, spacing: CGFloat? = nil) -> some View { chartYAxisLabel(Text(s), position: position, alignment: alignment, spacing: spacing) }

    public nonisolated func chartXScale<D: ScaleDomain, R: PositionScaleRange>(domain: D, range: R, type: ScaleType? = nil) -> some View { chart { $0.x.scale = ScaleSaid(domain: domain._domain, type: type, ends: range._ends) } }
    public nonisolated func chartXScale<D: ScaleDomain>(domain: D, type: ScaleType? = nil) -> some View { chart { $0.x.scale = ScaleSaid(domain: domain._domain, type: type) } }
    public nonisolated func chartXScale<R: PositionScaleRange>(range: R, type: ScaleType? = nil) -> some View { chart { $0.x.scale = ScaleSaid(type: type, ends: range._ends) } }
    public nonisolated func chartXScale(type: ScaleType? = nil) -> some View { chart { $0.x.scale = ScaleSaid(type: type) } }
    public nonisolated func chartYScale<D: ScaleDomain, R: PositionScaleRange>(domain: D, range: R, type: ScaleType? = nil) -> some View { chart { $0.y.scale = ScaleSaid(domain: domain._domain, type: type, ends: range._ends) } }
    public nonisolated func chartYScale<D: ScaleDomain>(domain: D, type: ScaleType? = nil) -> some View { chart { $0.y.scale = ScaleSaid(domain: domain._domain, type: type) } }
    public nonisolated func chartYScale<R: PositionScaleRange>(range: R, type: ScaleType? = nil) -> some View { chart { $0.y.scale = ScaleSaid(type: type, ends: range._ends) } }
    public nonisolated func chartYScale(type: ScaleType? = nil) -> some View { chart { $0.y.scale = ScaleSaid(type: type) } }

    public nonisolated func chartForegroundStyleScale<V: Plottable, S: ShapeStyle>(_ all: KeyValuePairs<V, S>) -> some View { chart { $0.ink = ScaleSaid(domain: _Domain(own: .these(all.map(\.key.datum))), all: all.map { $0.value as any ShapeStyle }) } }
    public nonisolated func chartForegroundStyleScale<V: Plottable, S: ShapeStyle>(mapping: @escaping (V) -> S) -> some View { chart { $0.ink = ScaleSaid(of: { V($0).map { mapping($0) as any ShapeStyle } }) } }
    public nonisolated func chartForegroundStyleScale<V: Plottable, S: ShapeStyle>(domain: [V], mapping: @escaping (V) -> S) -> some View { chart { $0.ink = ScaleSaid(domain: domain._domain, of: { V($0).map { mapping($0) as any ShapeStyle } }) } }
    public nonisolated func chartForegroundStyleScale<D: ScaleDomain, S: ShapeStyle>(domain: D, range: [S], type: ScaleType? = nil) -> some View { chart { $0.ink = ScaleSaid(domain: domain._domain, type: type, all: range.map { $0 as any ShapeStyle }) } }
    public nonisolated func chartForegroundStyleScale<D: ScaleDomain>(domain: D, range: Gradient, type: ScaleType? = nil) -> some View { chart { $0.ink = ScaleSaid(domain: domain._domain, type: type, all: [range]) } }
    public nonisolated func chartForegroundStyleScale<D: ScaleDomain>(domain: D, type: ScaleType? = nil) -> some View { chart { $0.ink = ScaleSaid(domain: domain._domain, type: type) } }
    public nonisolated func chartForegroundStyleScale<S: ShapeStyle>(range: [S], type: ScaleType? = nil) -> some View { chart { $0.ink = ScaleSaid(type: type, all: range.map { $0 as any ShapeStyle }) } }
    public nonisolated func chartForegroundStyleScale(range: Gradient, type: ScaleType? = nil) -> some View { chart { $0.ink = ScaleSaid(type: type, all: [range]) } }
    public nonisolated func chartForegroundStyleScale(type: ScaleType? = nil) -> some View { chart { $0.ink = ScaleSaid(type: type) } }

    public nonisolated func chartSymbolScale<V: Plottable, S: ChartSymbolShape>(_ all: KeyValuePairs<V, S>) -> some View { chart { $0.symbol = ScaleSaid(domain: _Domain(own: .these(all.map(\.key.datum))), all: all.map { $0.value as any ChartSymbolShape }) } }
    public nonisolated func chartSymbolScale<V: Plottable, S: ChartSymbolShape>(mapping: @escaping (V) -> S) -> some View { chart { $0.symbol = ScaleSaid(of: { V($0).map { mapping($0) as any ChartSymbolShape } }) } }
    public nonisolated func chartSymbolScale<V: Plottable, S: ChartSymbolShape>(domain: [V], mapping: @escaping (V) -> S) -> some View { chart { $0.symbol = ScaleSaid(domain: domain._domain, of: { V($0).map { mapping($0) as any ChartSymbolShape } }) } }
    public nonisolated func chartSymbolScale<D: ScaleDomain, S: ChartSymbolShape>(domain: D, range: [S]) -> some View { chart { $0.symbol = ScaleSaid(domain: domain._domain, all: range.map { $0 as any ChartSymbolShape }) } }
    public nonisolated func chartSymbolScale<S: ChartSymbolShape>(range: [S]) -> some View { chart { $0.symbol = ScaleSaid(all: range.map { $0 as any ChartSymbolShape }) } }
    public nonisolated func chartSymbolScale<D: ScaleDomain>(domain: D) -> some View { chart { $0.symbol = ScaleSaid(domain: domain._domain) } }

    public nonisolated func chartLineStyleScale<V: Plottable>(_ all: KeyValuePairs<V, StrokeStyle>) -> some View { chart { $0.line = ScaleSaid(domain: _Domain(own: .these(all.map(\.key.datum))), all: all.map(\.value)) } }
    public nonisolated func chartLineStyleScale<V: Plottable>(mapping: @escaping (V) -> StrokeStyle) -> some View { chart { $0.line = ScaleSaid(of: { V($0).map(mapping) }) } }
    public nonisolated func chartLineStyleScale<D: Collection>(domain: D, mapping: @escaping (D.Element) -> StrokeStyle) -> some View where D.Element: Plottable { chart { $0.line = ScaleSaid(domain: _Domain(own: .these(domain.map(\.datum))), of: { D.Element($0).map(mapping) }) } }
    public nonisolated func chartLineStyleScale<D: ScaleDomain>(domain: D, range: [StrokeStyle]) -> some View { chart { $0.line = ScaleSaid(domain: domain._domain, all: range) } }
    public nonisolated func chartLineStyleScale(range: [StrokeStyle]) -> some View { chart { $0.line = ScaleSaid(all: range) } }
    public nonisolated func chartLineStyleScale<D: ScaleDomain>(domain: D) -> some View { chart { $0.line = ScaleSaid(domain: domain._domain) } }

    public nonisolated func chartSymbolSizeScale(type: ScaleType? = nil) -> some View { chart { $0.size = ScaleSaid(type: type) } }
    public nonisolated func chartSymbolSizeScale<D: Collection>(domain: D, mapping: @escaping (D.Element) -> CGFloat) -> some View where D.Element: Plottable { chart { $0.size = ScaleSaid(domain: _Domain(own: .these(domain.map(\.datum))), of: { D.Element($0).map(mapping) }) } }
    public nonisolated func chartSymbolSizeScale<D: ScaleDomain>(domain: D, range: ClosedRange<CGFloat>, type: ScaleType? = nil) -> some View { chart { $0.size = ScaleSaid(domain: domain._domain, type: type, all: [range]) } }
    public nonisolated func chartSymbolSizeScale<D: ScaleDomain>(domain: D, range: [CGFloat], type: ScaleType? = nil) -> some View { chart { $0.size = ScaleSaid(domain: domain._domain, type: type, all: range) } }
    public nonisolated func chartSymbolSizeScale<D: ScaleDomain>(domain: D, type: ScaleType? = nil) -> some View { chart { $0.size = ScaleSaid(domain: domain._domain, type: type) } }
    public nonisolated func chartSymbolSizeScale(range: ClosedRange<CGFloat>, type: ScaleType? = nil) -> some View { chart { $0.size = ScaleSaid(type: type, all: [range]) } }
    public nonisolated func chartSymbolSizeScale<V: Plottable>(_ all: KeyValuePairs<V, CGFloat>) -> some View { chart { $0.size = ScaleSaid(domain: _Domain(own: .these(all.map(\.key.datum))), all: all.map(\.value)) } }
    public nonisolated func chartSymbolSizeScale<V: Plottable>(mapping: @escaping (V) -> CGFloat) -> some View { chart { $0.size = ScaleSaid(of: { V($0).map(mapping) }) } }

    public nonisolated func chartLegend(_ v: Visibility) -> some View { chart { $0.legendShown = v != .hidden } }
    public nonisolated func chartLegend(position: AnnotationPosition = .automatic, alignment: Alignment? = nil, spacing: CGFloat? = nil) -> some View { chart { $0.legendSaid = .at(position, alignment, spacing, nil) } }
    public nonisolated func chartLegend<C: View>(position: AnnotationPosition = .automatic, alignment: Alignment? = nil, spacing: CGFloat? = nil, @ViewBuilder content: () -> C) -> some View { let v = AnyView(content()); return chart { $0.legendSaid = .at(position, alignment, spacing, v) } }

    public nonisolated func chartPlotStyle<C: View>(@ViewBuilder content: @escaping (ChartPlotContent) -> C) -> some View { chart { $0.plot.append { AnyView(content($0)) } } }
    public nonisolated func chartBackground<V: View>(alignment: Alignment = .center, @ViewBuilder content: @escaping (ChartProxy) -> V) -> some View { chart { $0.under.append((alignment, { AnyView(content($0)) })) } }
    public nonisolated func chartOverlay<V: View>(alignment: Alignment = .center, @ViewBuilder content: @escaping (ChartProxy) -> V) -> some View { chart { $0.over.append((alignment, { AnyView(content($0)) })) } }
}
