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

/// The marks of a plot, or of whatever else is in it.
extension Collector { func plot(_ c: any ChartContent, _ look: Look, _ say: [(Any, inout Look) -> Void]) { if let v = c as? any Vectored { v.plot(self, look, say) } else { walk(c, look) } } }

@MainActor @preconcurrency public struct VectorizedBarPlotContent<Data: RandomAccessCollection>: VectorizedChartContent, Vectored {
    public typealias Body = Never
    public typealias DataElement = Data.Element
    let data: Data, one: (Data.Element) -> One
    nonisolated init(_ d: Data, _ f: @escaping (Data.Element) -> One) { (data, one) = (d, f) }
    func plot(_ to: Collector, _ look: Look, _ say: [(Any, inout Look) -> Void]) { to.add(data, one, look, say) }
}
@MainActor @preconcurrency public struct BarPlot<Content: ChartContent>: ChartContent, Vectored {
    public typealias Body = Never
    let content: Content
    func plot(_ to: Collector, _ look: Look, _ say: [(Any, inout Look) -> Void]) { to.plot(content, look, say) }
    private nonisolated init<Data: RandomAccessCollection>(_ d: Data, _ f: @escaping (Data.Element) -> One) where Content == VectorizedBarPlotContent<Data> { content = VectorizedBarPlotContent(d, f) }
    public nonisolated init<Data: RandomAccessCollection>(_ d: Data, x: PlottableProjection<Data.Element, some Plottable>, y: PlottableProjection<Data.Element, some Plottable>, width: MarkDimensions<Data.Element> = .automatic, height: MarkDimensions<Data.Element> = .automatic, stacking: MarkStackingMethod = .standard) where Content == VectorizedBarPlotContent<Data> { self.init(d) { One(kind: .bar, x: .at(x.of($0)), y: .at(y.of($0)), width: width.of($0), height: height.of($0), stacking: stacking) } }
    public nonisolated init<Data: RandomAccessCollection, Y: Plottable>(_ d: Data, x: PlottableProjection<Data.Element, some Plottable>, yStart: PlottableProjection<Data.Element, Y>, yEnd: PlottableProjection<Data.Element, Y>, width: MarkDimensions<Data.Element> = .automatic) where Content == VectorizedBarPlotContent<Data> { self.init(d) { One(kind: .bar, x: .at(x.of($0)), y: .between(yStart.of($0), yEnd.of($0)), width: width.of($0)) } }
    public nonisolated init<Data: RandomAccessCollection, X: Plottable>(_ d: Data, xStart: PlottableProjection<Data.Element, X>, xEnd: PlottableProjection<Data.Element, X>, y: PlottableProjection<Data.Element, some Plottable>, height: MarkDimensions<Data.Element> = .automatic) where Content == VectorizedBarPlotContent<Data> { self.init(d) { One(kind: .bar, x: .between(xStart.of($0), xEnd.of($0)), y: .at(y.of($0)), height: height.of($0)) } }
    public nonisolated init<Data: RandomAccessCollection>(_ d: Data, x: PlottableProjection<Data.Element, some Plottable>, yStart: CGFloat? = nil, yEnd: CGFloat? = nil, width: MarkDimensions<Data.Element> = .automatic, stacking: MarkStackingMethod = .standard) where Content == VectorizedBarPlotContent<Data> { self.init(d) { One(kind: .bar, x: .at(x.of($0)), y: .fixed(yStart, yEnd), width: width.of($0), stacking: stacking) } }
    public nonisolated init<Data: RandomAccessCollection>(_ d: Data, xStart: CGFloat? = nil, xEnd: CGFloat? = nil, y: PlottableProjection<Data.Element, some Plottable>, height: MarkDimensions<Data.Element> = .automatic, stacking: MarkStackingMethod = .standard) where Content == VectorizedBarPlotContent<Data> { self.init(d) { One(kind: .bar, x: .fixed(xStart, xEnd), y: .at(y.of($0)), height: height.of($0), stacking: stacking) } }
    public nonisolated init<Data: RandomAccessCollection, X: Plottable>(_ d: Data, xStart: PlottableProjection<Data.Element, X>, xEnd: PlottableProjection<Data.Element, X>, yStart: CGFloat? = nil, yEnd: CGFloat? = nil) where Content == VectorizedBarPlotContent<Data> { self.init(d) { One(kind: .bar, x: .between(xStart.of($0), xEnd.of($0)), y: .fixed(yStart, yEnd)) } }
    public nonisolated init<Data: RandomAccessCollection, Y: Plottable>(_ d: Data, xStart: CGFloat? = nil, xEnd: CGFloat? = nil, yStart: PlottableProjection<Data.Element, Y>, yEnd: PlottableProjection<Data.Element, Y>) where Content == VectorizedBarPlotContent<Data> { self.init(d) { One(kind: .bar, x: .fixed(xStart, xEnd), y: .between(yStart.of($0), yEnd.of($0))) } }
    public nonisolated init<Data: RandomAccessCollection>(_ d: Data, x: PlottableProjection<Data.Element, some Plottable>, yStart: KeyPath<Data.Element, CGFloat>, yEnd: KeyPath<Data.Element, CGFloat>, width: MarkDimensions<Data.Element> = .automatic, stacking: MarkStackingMethod = .standard) where Content == VectorizedBarPlotContent<Data> { self.init(d) { One(kind: .bar, x: .at(x.of($0)), y: .fixed($0[keyPath: yStart], $0[keyPath: yEnd]), width: width.of($0), stacking: stacking) } }
    public nonisolated init<Data: RandomAccessCollection>(_ d: Data, xStart: KeyPath<Data.Element, CGFloat>, xEnd: KeyPath<Data.Element, CGFloat>, y: PlottableProjection<Data.Element, some Plottable>, height: MarkDimensions<Data.Element> = .automatic, stacking: MarkStackingMethod = .standard) where Content == VectorizedBarPlotContent<Data> { self.init(d) { One(kind: .bar, x: .fixed($0[keyPath: xStart], $0[keyPath: xEnd]), y: .at(y.of($0)), height: height.of($0), stacking: stacking) } }
    public nonisolated init<Data: RandomAccessCollection, X: Plottable>(_ d: Data, xStart: PlottableProjection<Data.Element, X>, xEnd: PlottableProjection<Data.Element, X>, yStart: KeyPath<Data.Element, CGFloat>, yEnd: KeyPath<Data.Element, CGFloat>) where Content == VectorizedBarPlotContent<Data> { self.init(d) { One(kind: .bar, x: .between(xStart.of($0), xEnd.of($0)), y: .fixed($0[keyPath: yStart], $0[keyPath: yEnd])) } }
    public nonisolated init<Data: RandomAccessCollection, Y: Plottable>(_ d: Data, xStart: KeyPath<Data.Element, CGFloat>, xEnd: KeyPath<Data.Element, CGFloat>, yStart: PlottableProjection<Data.Element, Y>, yEnd: PlottableProjection<Data.Element, Y>) where Content == VectorizedBarPlotContent<Data> { self.init(d) { One(kind: .bar, x: .fixed($0[keyPath: xStart], $0[keyPath: xEnd]), y: .between(yStart.of($0), yEnd.of($0))) } }
}
extension BarPlot: VectorizedChartContent where Content: VectorizedChartContent { public typealias DataElement = Content.DataElement }
@MainActor @preconcurrency public struct VectorizedRectanglePlotContent<Data: RandomAccessCollection>: VectorizedChartContent, Vectored {
    public typealias Body = Never
    public typealias DataElement = Data.Element
    let data: Data, one: (Data.Element) -> One
    nonisolated init(_ d: Data, _ f: @escaping (Data.Element) -> One) { (data, one) = (d, f) }
    func plot(_ to: Collector, _ look: Look, _ say: [(Any, inout Look) -> Void]) { to.add(data, one, look, say) }
}
@MainActor @preconcurrency public struct RectanglePlot<Content: ChartContent>: ChartContent, Vectored {
    public typealias Body = Never
    let content: Content
    func plot(_ to: Collector, _ look: Look, _ say: [(Any, inout Look) -> Void]) { to.plot(content, look, say) }
    private nonisolated init<Data: RandomAccessCollection>(_ d: Data, _ f: @escaping (Data.Element) -> One) where Content == VectorizedRectanglePlotContent<Data> { content = VectorizedRectanglePlotContent(d, f) }
    public nonisolated init<Data: RandomAccessCollection>(_ d: Data, x: PlottableProjection<Data.Element, some Plottable>, y: PlottableProjection<Data.Element, some Plottable>, width: MarkDimensions<Data.Element> = .automatic, height: MarkDimensions<Data.Element> = .automatic) where Content == VectorizedRectanglePlotContent<Data> { self.init(d) { One(kind: .rectangle, x: .at(x.of($0)), y: .at(y.of($0)), width: width.of($0), height: height.of($0)) } }
    public nonisolated init<Data: RandomAccessCollection, Y: Plottable>(_ d: Data, x: PlottableProjection<Data.Element, some Plottable>, yStart: PlottableProjection<Data.Element, Y>, yEnd: PlottableProjection<Data.Element, Y>, width: MarkDimensions<Data.Element> = .automatic) where Content == VectorizedRectanglePlotContent<Data> { self.init(d) { One(kind: .rectangle, x: .at(x.of($0)), y: .between(yStart.of($0), yEnd.of($0)), width: width.of($0)) } }
    public nonisolated init<Data: RandomAccessCollection, X: Plottable>(_ d: Data, xStart: PlottableProjection<Data.Element, X>, xEnd: PlottableProjection<Data.Element, X>, y: PlottableProjection<Data.Element, some Plottable>, height: MarkDimensions<Data.Element> = .automatic) where Content == VectorizedRectanglePlotContent<Data> { self.init(d) { One(kind: .rectangle, x: .between(xStart.of($0), xEnd.of($0)), y: .at(y.of($0)), height: height.of($0)) } }
    public nonisolated init<Data: RandomAccessCollection>(_ d: Data, x: PlottableProjection<Data.Element, some Plottable>, yStart: CGFloat? = nil, yEnd: CGFloat? = nil, width: MarkDimensions<Data.Element> = .automatic) where Content == VectorizedRectanglePlotContent<Data> { self.init(d) { One(kind: .rectangle, x: .at(x.of($0)), y: .fixed(yStart, yEnd), width: width.of($0)) } }
    public nonisolated init<Data: RandomAccessCollection>(_ d: Data, xStart: CGFloat? = nil, xEnd: CGFloat? = nil, y: PlottableProjection<Data.Element, some Plottable>, height: MarkDimensions<Data.Element> = .automatic) where Content == VectorizedRectanglePlotContent<Data> { self.init(d) { One(kind: .rectangle, x: .fixed(xStart, xEnd), y: .at(y.of($0)), height: height.of($0)) } }
    public nonisolated init<Data: RandomAccessCollection, X: Plottable>(_ d: Data, xStart: PlottableProjection<Data.Element, X>, xEnd: PlottableProjection<Data.Element, X>, yStart: CGFloat? = nil, yEnd: CGFloat? = nil) where Content == VectorizedRectanglePlotContent<Data> { self.init(d) { One(kind: .rectangle, x: .between(xStart.of($0), xEnd.of($0)), y: .fixed(yStart, yEnd)) } }
    public nonisolated init<Data: RandomAccessCollection, Y: Plottable>(_ d: Data, xStart: CGFloat? = nil, xEnd: CGFloat? = nil, yStart: PlottableProjection<Data.Element, Y>, yEnd: PlottableProjection<Data.Element, Y>) where Content == VectorizedRectanglePlotContent<Data> { self.init(d) { One(kind: .rectangle, x: .fixed(xStart, xEnd), y: .between(yStart.of($0), yEnd.of($0))) } }
    public nonisolated init<Data: RandomAccessCollection>(_ d: Data, x: PlottableProjection<Data.Element, some Plottable>, yStart: KeyPath<Data.Element, CGFloat>, yEnd: KeyPath<Data.Element, CGFloat>, width: MarkDimensions<Data.Element> = .automatic) where Content == VectorizedRectanglePlotContent<Data> { self.init(d) { One(kind: .rectangle, x: .at(x.of($0)), y: .fixed($0[keyPath: yStart], $0[keyPath: yEnd]), width: width.of($0)) } }
    public nonisolated init<Data: RandomAccessCollection>(_ d: Data, xStart: KeyPath<Data.Element, CGFloat>, xEnd: KeyPath<Data.Element, CGFloat>, y: PlottableProjection<Data.Element, some Plottable>, height: MarkDimensions<Data.Element> = .automatic) where Content == VectorizedRectanglePlotContent<Data> { self.init(d) { One(kind: .rectangle, x: .fixed($0[keyPath: xStart], $0[keyPath: xEnd]), y: .at(y.of($0)), height: height.of($0)) } }
    public nonisolated init<Data: RandomAccessCollection, X: Plottable>(_ d: Data, xStart: PlottableProjection<Data.Element, X>, xEnd: PlottableProjection<Data.Element, X>, yStart: KeyPath<Data.Element, CGFloat>, yEnd: KeyPath<Data.Element, CGFloat>) where Content == VectorizedRectanglePlotContent<Data> { self.init(d) { One(kind: .rectangle, x: .between(xStart.of($0), xEnd.of($0)), y: .fixed($0[keyPath: yStart], $0[keyPath: yEnd])) } }
    public nonisolated init<Data: RandomAccessCollection, Y: Plottable>(_ d: Data, xStart: KeyPath<Data.Element, CGFloat>, xEnd: KeyPath<Data.Element, CGFloat>, yStart: PlottableProjection<Data.Element, Y>, yEnd: PlottableProjection<Data.Element, Y>) where Content == VectorizedRectanglePlotContent<Data> { self.init(d) { One(kind: .rectangle, x: .fixed($0[keyPath: xStart], $0[keyPath: xEnd]), y: .between(yStart.of($0), yEnd.of($0))) } }
    public nonisolated init<Data: RandomAccessCollection, X: Plottable, Y: Plottable>(_ d: Data, xStart: PlottableProjection<Data.Element, X>, xEnd: PlottableProjection<Data.Element, X>, yStart: PlottableProjection<Data.Element, Y>, yEnd: PlottableProjection<Data.Element, Y>) where Content == VectorizedRectanglePlotContent<Data> { self.init(d) { One(kind: .rectangle, x: .between(xStart.of($0), xEnd.of($0)), y: .between(yStart.of($0), yEnd.of($0))) } }
}
extension RectanglePlot: VectorizedChartContent where Content: VectorizedChartContent { public typealias DataElement = Content.DataElement }
@MainActor @preconcurrency public struct VectorizedRulePlotContent<Data: RandomAccessCollection>: VectorizedChartContent, Vectored {
    public typealias Body = Never
    public typealias DataElement = Data.Element
    let data: Data, one: (Data.Element) -> One
    nonisolated init(_ d: Data, _ f: @escaping (Data.Element) -> One) { (data, one) = (d, f) }
    func plot(_ to: Collector, _ look: Look, _ say: [(Any, inout Look) -> Void]) { to.add(data, one, look, say) }
}
@MainActor @preconcurrency public struct RulePlot<Content: ChartContent>: ChartContent, Vectored {
    public typealias Body = Never
    let content: Content
    func plot(_ to: Collector, _ look: Look, _ say: [(Any, inout Look) -> Void]) { to.plot(content, look, say) }
    private nonisolated init<Data: RandomAccessCollection>(_ d: Data, _ f: @escaping (Data.Element) -> One) where Content == VectorizedRulePlotContent<Data> { content = VectorizedRulePlotContent(d, f) }
    public nonisolated init<Data: RandomAccessCollection, Y: Plottable>(_ d: Data, x: PlottableProjection<Data.Element, some Plottable>, yStart: PlottableProjection<Data.Element, Y>, yEnd: PlottableProjection<Data.Element, Y>) where Content == VectorizedRulePlotContent<Data> { self.init(d) { One(kind: .rule, x: .at(x.of($0)), y: .between(yStart.of($0), yEnd.of($0))) } }
    public nonisolated init<Data: RandomAccessCollection, X: Plottable>(_ d: Data, xStart: PlottableProjection<Data.Element, X>, xEnd: PlottableProjection<Data.Element, X>, y: PlottableProjection<Data.Element, some Plottable>) where Content == VectorizedRulePlotContent<Data> { self.init(d) { One(kind: .rule, x: .between(xStart.of($0), xEnd.of($0)), y: .at(y.of($0))) } }
    public nonisolated init<Data: RandomAccessCollection>(_ d: Data, x: PlottableProjection<Data.Element, some Plottable>, yStart: CGFloat? = nil, yEnd: CGFloat? = nil) where Content == VectorizedRulePlotContent<Data> { self.init(d) { One(kind: .rule, x: .at(x.of($0)), y: .fixed(yStart, yEnd)) } }
    public nonisolated init<Data: RandomAccessCollection>(_ d: Data, xStart: CGFloat? = nil, xEnd: CGFloat? = nil, y: PlottableProjection<Data.Element, some Plottable>) where Content == VectorizedRulePlotContent<Data> { self.init(d) { One(kind: .rule, x: .fixed(xStart, xEnd), y: .at(y.of($0))) } }
    public nonisolated init<Data: RandomAccessCollection>(_ d: Data, x: PlottableProjection<Data.Element, some Plottable>, yStart: KeyPath<Data.Element, CGFloat>, yEnd: KeyPath<Data.Element, CGFloat>) where Content == VectorizedRulePlotContent<Data> { self.init(d) { One(kind: .rule, x: .at(x.of($0)), y: .fixed($0[keyPath: yStart], $0[keyPath: yEnd])) } }
    public nonisolated init<Data: RandomAccessCollection>(_ d: Data, xStart: KeyPath<Data.Element, CGFloat>, xEnd: KeyPath<Data.Element, CGFloat>, y: PlottableProjection<Data.Element, some Plottable>) where Content == VectorizedRulePlotContent<Data> { self.init(d) { One(kind: .rule, x: .fixed($0[keyPath: xStart], $0[keyPath: xEnd]), y: .at(y.of($0))) } }
}
extension RulePlot: VectorizedChartContent where Content: VectorizedChartContent { public typealias DataElement = Content.DataElement }
@MainActor @preconcurrency public struct VectorizedPointPlotContent<Data: RandomAccessCollection>: VectorizedChartContent, Vectored {
    public typealias Body = Never
    public typealias DataElement = Data.Element
    let data: Data, one: (Data.Element) -> One
    nonisolated init(_ d: Data, _ f: @escaping (Data.Element) -> One) { (data, one) = (d, f) }
    func plot(_ to: Collector, _ look: Look, _ say: [(Any, inout Look) -> Void]) { to.add(data, one, look, say) }
}
@MainActor @preconcurrency public struct PointPlot<Content: ChartContent>: ChartContent, Vectored {
    public typealias Body = Never
    let content: Content
    func plot(_ to: Collector, _ look: Look, _ say: [(Any, inout Look) -> Void]) { to.plot(content, look, say) }
    private nonisolated init<Data: RandomAccessCollection>(_ d: Data, _ f: @escaping (Data.Element) -> One) where Content == VectorizedPointPlotContent<Data> { content = VectorizedPointPlotContent(d, f) }
    public nonisolated init<Data: RandomAccessCollection>(_ d: Data, x: PlottableProjection<Data.Element, some Plottable>, y: PlottableProjection<Data.Element, some Plottable>) where Content == VectorizedPointPlotContent<Data> { self.init(d) { One(kind: .point, x: .at(x.of($0)), y: .at(y.of($0))) } }
    public nonisolated init<Data: RandomAccessCollection>(_ d: Data, x: PlottableProjection<Data.Element, some Plottable>, y: CGFloat? = nil) where Content == VectorizedPointPlotContent<Data> { self.init(d) { One(kind: .point, x: .at(x.of($0)), y: .fixed(y, y)) } }
    public nonisolated init<Data: RandomAccessCollection>(_ d: Data, x: CGFloat? = nil, y: PlottableProjection<Data.Element, some Plottable>) where Content == VectorizedPointPlotContent<Data> { self.init(d) { One(kind: .point, x: .fixed(x, x), y: .at(y.of($0))) } }
    public nonisolated init<Data: RandomAccessCollection>(_ d: Data, x: PlottableProjection<Data.Element, some Plottable>, y: KeyPath<Data.Element, CGFloat>) where Content == VectorizedPointPlotContent<Data> { self.init(d) { One(kind: .point, x: .at(x.of($0)), y: .fixed($0[keyPath: y], $0[keyPath: y])) } }
    public nonisolated init<Data: RandomAccessCollection>(_ d: Data, x: KeyPath<Data.Element, CGFloat>, y: PlottableProjection<Data.Element, some Plottable>) where Content == VectorizedPointPlotContent<Data> { self.init(d) { One(kind: .point, x: .fixed($0[keyPath: x], $0[keyPath: x]), y: .at(y.of($0))) } }
}
extension PointPlot: VectorizedChartContent where Content: VectorizedChartContent { public typealias DataElement = Content.DataElement }
@MainActor @preconcurrency public struct VectorizedSectorPlotContent<Data: RandomAccessCollection>: VectorizedChartContent, Vectored {
    public typealias Body = Never
    public typealias DataElement = Data.Element
    let data: Data, one: (Data.Element) -> One
    nonisolated init(_ d: Data, _ f: @escaping (Data.Element) -> One) { (data, one) = (d, f) }
    func plot(_ to: Collector, _ look: Look, _ say: [(Any, inout Look) -> Void]) { to.add(data, one, look, say) }
}
@MainActor @preconcurrency public struct SectorPlot<Content: ChartContent>: ChartContent, Vectored {
    public typealias Body = Never
    let content: Content
    func plot(_ to: Collector, _ look: Look, _ say: [(Any, inout Look) -> Void]) { to.plot(content, look, say) }
    private nonisolated init<Data: RandomAccessCollection>(_ d: Data, _ f: @escaping (Data.Element) -> One) where Content == VectorizedSectorPlotContent<Data> { content = VectorizedSectorPlotContent(d, f) }
    public nonisolated init<Data: RandomAccessCollection>(_ d: Data, angle: PlottableProjection<Data.Element, some Plottable>, innerRadius: MarkDimensions<Data.Element> = .automatic, outerRadius: MarkDimensions<Data.Element> = .automatic, angularInset: CGFloat? = nil) where Content == VectorizedSectorPlotContent<Data> { self.init(d) { One(kind: .sector, angle: angle.of($0), inner: innerRadius.of($0), outer: outerRadius.of($0), inset: angularInset) } }
    public nonisolated init<Data: RandomAccessCollection>(_ d: Data, angle: PlottableProjection<Data.Element, some Plottable>, innerRadius: MarkDimensions<Data.Element> = .automatic, outerRadius: MarkDimensions<Data.Element> = .automatic, angularInset: KeyPath<Data.Element, CGFloat>) where Content == VectorizedSectorPlotContent<Data> { self.init(d) { One(kind: .sector, angle: angle.of($0), inner: innerRadius.of($0), outer: outerRadius.of($0), inset: $0[keyPath: angularInset]) } }
}
extension SectorPlot: VectorizedChartContent where Content: VectorizedChartContent { public typealias DataElement = Content.DataElement }
@MainActor @preconcurrency public struct VectorizedLinePlotContent<Data: RandomAccessCollection>: VectorizedChartContent, Vectored {
    public typealias Body = Never
    public typealias DataElement = Data.Element
    let data: Data, one: (Data.Element) -> One
    nonisolated init(_ d: Data, _ f: @escaping (Data.Element) -> One) { (data, one) = (d, f) }
    func plot(_ to: Collector, _ look: Look, _ say: [(Any, inout Look) -> Void]) { to.add(data, one, look, say) }
}
@MainActor @preconcurrency public struct LinePlot<Content: ChartContent>: ChartContent, Vectored {
    public typealias Body = Never
    let content: Content
    func plot(_ to: Collector, _ look: Look, _ say: [(Any, inout Look) -> Void]) { to.plot(content, look, say) }
    private nonisolated init<Data: RandomAccessCollection>(_ d: Data, _ f: @escaping (Data.Element) -> One) where Content == VectorizedLinePlotContent<Data> { content = VectorizedLinePlotContent(d, f) }
    public nonisolated init<Data: RandomAccessCollection>(_ d: Data, x: PlottableProjection<Data.Element, some Plottable>, y: PlottableProjection<Data.Element, some Plottable>) where Content == VectorizedLinePlotContent<Data> { self.init(d) { One(kind: .line, x: .at(x.of($0)), y: .at(y.of($0))) } }
    public nonisolated init<Data: RandomAccessCollection>(_ d: Data, x: PlottableProjection<Data.Element, some Plottable>, y: PlottableProjection<Data.Element, some Plottable>, series: PlottableProjection<Data.Element, some Plottable>) where Content == VectorizedLinePlotContent<Data> { self.init(d) { One(kind: .line, x: .at(x.of($0)), y: .at(y.of($0)), series: series.of($0)) } }
}
extension LinePlot: VectorizedChartContent where Content: VectorizedChartContent { public typealias DataElement = Content.DataElement }
@MainActor @preconcurrency public struct VectorizedAreaPlotContent<Data: RandomAccessCollection>: VectorizedChartContent, Vectored {
    public typealias Body = Never
    public typealias DataElement = Data.Element
    let data: Data, one: (Data.Element) -> One
    nonisolated init(_ d: Data, _ f: @escaping (Data.Element) -> One) { (data, one) = (d, f) }
    func plot(_ to: Collector, _ look: Look, _ say: [(Any, inout Look) -> Void]) { to.add(data, one, look, say) }
}
@MainActor @preconcurrency public struct AreaPlot<Content: ChartContent>: ChartContent, Vectored {
    public typealias Body = Never
    let content: Content
    func plot(_ to: Collector, _ look: Look, _ say: [(Any, inout Look) -> Void]) { to.plot(content, look, say) }
    private nonisolated init<Data: RandomAccessCollection>(_ d: Data, _ f: @escaping (Data.Element) -> One) where Content == VectorizedAreaPlotContent<Data> { content = VectorizedAreaPlotContent(d, f) }
    public nonisolated init<Data: RandomAccessCollection>(_ d: Data, x: PlottableProjection<Data.Element, some Plottable>, y: PlottableProjection<Data.Element, some Plottable>, stacking: MarkStackingMethod = .standard) where Content == VectorizedAreaPlotContent<Data> { self.init(d) { One(kind: .area, x: .at(x.of($0)), y: .at(y.of($0)), stacking: stacking) } }
    public nonisolated init<Data: RandomAccessCollection, Y: Plottable>(_ d: Data, x: PlottableProjection<Data.Element, some Plottable>, yStart: PlottableProjection<Data.Element, Y>, yEnd: PlottableProjection<Data.Element, Y>) where Content == VectorizedAreaPlotContent<Data> { self.init(d) { One(kind: .area, x: .at(x.of($0)), y: .between(yStart.of($0), yEnd.of($0))) } }
    public nonisolated init<Data: RandomAccessCollection, X: Plottable>(_ d: Data, xStart: PlottableProjection<Data.Element, X>, xEnd: PlottableProjection<Data.Element, X>, y: PlottableProjection<Data.Element, some Plottable>) where Content == VectorizedAreaPlotContent<Data> { self.init(d) { One(kind: .area, x: .between(xStart.of($0), xEnd.of($0)), y: .at(y.of($0))) } }
    public nonisolated init<Data: RandomAccessCollection>(_ d: Data, x: PlottableProjection<Data.Element, some Plottable>, y: PlottableProjection<Data.Element, some Plottable>, series: PlottableProjection<Data.Element, some Plottable>, stacking: MarkStackingMethod = .standard) where Content == VectorizedAreaPlotContent<Data> { self.init(d) { One(kind: .area, x: .at(x.of($0)), y: .at(y.of($0)), stacking: stacking, series: series.of($0)) } }
    public nonisolated init<Data: RandomAccessCollection, Y: Plottable>(_ d: Data, x: PlottableProjection<Data.Element, some Plottable>, yStart: PlottableProjection<Data.Element, Y>, yEnd: PlottableProjection<Data.Element, Y>, series: PlottableProjection<Data.Element, some Plottable>) where Content == VectorizedAreaPlotContent<Data> { self.init(d) { One(kind: .area, x: .at(x.of($0)), y: .between(yStart.of($0), yEnd.of($0)), series: series.of($0)) } }
    public nonisolated init<Data: RandomAccessCollection, X: Plottable>(_ d: Data, xStart: PlottableProjection<Data.Element, X>, xEnd: PlottableProjection<Data.Element, X>, y: PlottableProjection<Data.Element, some Plottable>, series: PlottableProjection<Data.Element, some Plottable>) where Content == VectorizedAreaPlotContent<Data> { self.init(d) { One(kind: .area, x: .between(xStart.of($0), xEnd.of($0)), y: .at(y.of($0)), series: series.of($0)) } }
}
extension AreaPlot: VectorizedChartContent where Content: VectorizedChartContent { public typealias DataElement = Content.DataElement }

// MARK: Functions

/// A curve that a function gives, and the room beneath one.
@MainActor @preconcurrency public struct FunctionLinePlotContent: ChartContent, Known { public typealias Body = Never; let curve: Curve; nonisolated init(_ c: Curve) { curve = c }; func add(_ to: Collector, _ look: Look) { to.add(curve, look) } }
@MainActor @preconcurrency public struct FunctionAreaPlotContent: ChartContent, Known { public typealias Body = Never; let curve: Curve; nonisolated init(_ c: Curve) { curve = c }; func add(_ to: Collector, _ look: Look) { to.add(curve, look) } }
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
extension LinePlot where Content == FunctionLinePlotContent {
    public nonisolated init(x: LocalizedStringKey, y: LocalizedStringKey, domain: ClosedRange<Double>? = nil, function f: @escaping @Sendable (Double) -> Double) { content = FunctionLinePlotContent(Curve(kind: .line, labels: (Text(x), Text(y)), domain: domain) { ($0, f($0), nil) }) }
    @_disfavoredOverload public nonisolated init(x: some StringProtocol, y: some StringProtocol, domain: ClosedRange<Double>? = nil, function f: @escaping @Sendable (Double) -> Double) { content = FunctionLinePlotContent(Curve(kind: .line, labels: (Text(x), Text(y)), domain: domain) { ($0, f($0), nil) }) }
    public nonisolated init(x: Text, y: Text, domain: ClosedRange<Double>? = nil, function f: @escaping @Sendable (Double) -> Double) { content = FunctionLinePlotContent(Curve(kind: .line, labels: (x, y), domain: domain) { ($0, f($0), nil) }) }
    public nonisolated init(x: LocalizedStringKey, y: LocalizedStringKey, t: LocalizedStringKey, domain: ClosedRange<Double>, function f: @escaping @Sendable (Double) -> (x: Double, y: Double)) { content = FunctionLinePlotContent(Curve(kind: .line, labels: (Text(x), Text(y)), domain: domain) { let p = f($0); return (p.x, p.y, nil) }) }
    @_disfavoredOverload public nonisolated init(x: some StringProtocol, y: some StringProtocol, t: some StringProtocol, domain: ClosedRange<Double>, function f: @escaping @Sendable (Double) -> (x: Double, y: Double)) { content = FunctionLinePlotContent(Curve(kind: .line, labels: (Text(x), Text(y)), domain: domain) { let p = f($0); return (p.x, p.y, nil) }) }
    public nonisolated init(x: Text, y: Text, t: Text, domain: ClosedRange<Double>, function f: @escaping @Sendable (Double) -> (x: Double, y: Double)) { content = FunctionLinePlotContent(Curve(kind: .line, labels: (x, y), domain: domain) { let p = f($0); return (p.x, p.y, nil) }) }
}
extension AreaPlot where Content == FunctionAreaPlotContent {
    public nonisolated init(x: LocalizedStringKey, y: LocalizedStringKey, domain: ClosedRange<Double>? = nil, function f: @escaping @Sendable (Double) -> Double) { content = FunctionAreaPlotContent(Curve(kind: .area, labels: (Text(x), Text(y)), domain: domain) { ($0, 0, f($0)) }) }
    @_disfavoredOverload public nonisolated init(x: some StringProtocol, y: some StringProtocol, domain: ClosedRange<Double>? = nil, function f: @escaping @Sendable (Double) -> Double) { content = FunctionAreaPlotContent(Curve(kind: .area, labels: (Text(x), Text(y)), domain: domain) { ($0, 0, f($0)) }) }
    public nonisolated init(x: Text, y: Text, domain: ClosedRange<Double>? = nil, function f: @escaping @Sendable (Double) -> Double) { content = FunctionAreaPlotContent(Curve(kind: .area, labels: (x, y), domain: domain) { ($0, 0, f($0)) }) }
    public nonisolated init(x: LocalizedStringKey, yStart: LocalizedStringKey, yEnd: LocalizedStringKey, domain: ClosedRange<Double>? = nil, function f: @escaping @Sendable (Double) -> (yStart: Double, yEnd: Double)) { content = FunctionAreaPlotContent(Curve(kind: .area, labels: (Text(x), Text(yStart)), domain: domain) { let p = f($0); return ($0, p.yStart, p.yEnd) }) }
    @_disfavoredOverload public nonisolated init(x: some StringProtocol, yStart: some StringProtocol, yEnd: some StringProtocol, domain: ClosedRange<Double>? = nil, function f: @escaping @Sendable (Double) -> (yStart: Double, yEnd: Double)) { content = FunctionAreaPlotContent(Curve(kind: .area, labels: (Text(x), Text(yStart)), domain: domain) { let p = f($0); return ($0, p.yStart, p.yEnd) }) }
    public nonisolated init(x: Text, yStart: Text, yEnd: Text, domain: ClosedRange<Double>? = nil, function f: @escaping @Sendable (Double) -> (yStart: Double, yEnd: Double)) { content = FunctionAreaPlotContent(Curve(kind: .area, labels: (x, yStart), domain: domain) { let p = f($0); return ($0, p.yStart, p.yEnd) }) }
}
