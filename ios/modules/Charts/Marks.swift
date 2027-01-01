import SwiftUI

// The marks, with every way that one can be given its sides.

public struct BarMark: ChartContent, Known {
    public typealias Body = Never
    let own: One
    func add(_ to: Collector, _ look: Look) { to.add(own, look) }
    private nonisolated init(_ x: Side, _ y: Side, _ w: MarkDimension = .automatic, _ h: MarkDimension = .automatic, _ s: MarkStackingMethod = .standard) { own = One(kind: .bar, x: x, y: y, width: w, height: h, stacking: s) }
    public nonisolated init<X: Plottable, Y: Plottable>(x: PlottableValue<X>, y: PlottableValue<Y>, width: MarkDimension = .automatic, height: MarkDimension = .automatic, stacking: MarkStackingMethod = .standard) { self.init(.at(x.own), .at(y.own), width, height, stacking) }
    public nonisolated init<X: Plottable, Y: Plottable>(x: PlottableValue<X>, yStart: PlottableValue<Y>, yEnd: PlottableValue<Y>, width: MarkDimension = .automatic) { self.init(.at(x.own), .between(yStart.own, yEnd.own), width) }
    public nonisolated init<X: Plottable, Y: Plottable>(xStart: PlottableValue<X>, xEnd: PlottableValue<X>, y: PlottableValue<Y>, height: MarkDimension = .automatic) { self.init(.between(xStart.own, xEnd.own), .at(y.own), .automatic, height) }
    public nonisolated init<X: Plottable>(x: PlottableValue<X>, yStart: CGFloat? = nil, yEnd: CGFloat? = nil, width: MarkDimension = .automatic, stacking: MarkStackingMethod = .standard) { self.init(.at(x.own), .fixed(yStart, yEnd), width, .automatic, stacking) }
    public nonisolated init<Y: Plottable>(xStart: CGFloat? = nil, xEnd: CGFloat? = nil, y: PlottableValue<Y>, height: MarkDimension = .automatic, stacking: MarkStackingMethod = .standard) { self.init(.fixed(xStart, xEnd), .at(y.own), .automatic, height, stacking) }
    public nonisolated init<X: Plottable>(xStart: PlottableValue<X>, xEnd: PlottableValue<X>, yStart: CGFloat? = nil, yEnd: CGFloat? = nil) { self.init(.between(xStart.own, xEnd.own), .fixed(yStart, yEnd)) }
    public nonisolated init<Y: Plottable>(xStart: CGFloat? = nil, xEnd: CGFloat? = nil, yStart: PlottableValue<Y>, yEnd: PlottableValue<Y>) { self.init(.fixed(xStart, xEnd), .between(yStart.own, yEnd.own)) }
}
public struct LineMark: ChartContent, Known {
    public typealias Body = Never
    let own: One
    func add(_ to: Collector, _ look: Look) { to.add(own, look) }
    public nonisolated init<X: Plottable, Y: Plottable>(x: PlottableValue<X>, y: PlottableValue<Y>) { own = One(kind: .line, x: .at(x.own), y: .at(y.own)) }
    public nonisolated init<X: Plottable, Y: Plottable, S: Plottable>(x: PlottableValue<X>, y: PlottableValue<Y>, series: PlottableValue<S>) { own = One(kind: .line, x: .at(x.own), y: .at(y.own), series: series.own) }
}
public struct AreaMark: ChartContent, Known {
    public typealias Body = Never
    let own: One
    func add(_ to: Collector, _ look: Look) { to.add(own, look) }
    public nonisolated init<X: Plottable, Y: Plottable>(x: PlottableValue<X>, y: PlottableValue<Y>, stacking: MarkStackingMethod = .standard) { own = One(kind: .area, x: .at(x.own), y: .at(y.own), stacking: stacking) }
    public nonisolated init<X: Plottable, Y: Plottable, S: Plottable>(x: PlottableValue<X>, y: PlottableValue<Y>, series: PlottableValue<S>, stacking: MarkStackingMethod = .standard) { own = One(kind: .area, x: .at(x.own), y: .at(y.own), stacking: stacking, series: series.own) }
    public nonisolated init<X: Plottable, Y: Plottable>(x: PlottableValue<X>, yStart: PlottableValue<Y>, yEnd: PlottableValue<Y>) { own = One(kind: .area, x: .at(x.own), y: .between(yStart.own, yEnd.own)) }
    public nonisolated init<X: Plottable, Y: Plottable, S: Plottable>(x: PlottableValue<X>, yStart: PlottableValue<Y>, yEnd: PlottableValue<Y>, series: PlottableValue<S>) { own = One(kind: .area, x: .at(x.own), y: .between(yStart.own, yEnd.own), series: series.own) }
    public nonisolated init<X: Plottable, Y: Plottable>(xStart: PlottableValue<X>, xEnd: PlottableValue<X>, y: PlottableValue<Y>) { own = One(kind: .area, x: .between(xStart.own, xEnd.own), y: .at(y.own)) }
    public nonisolated init<X: Plottable, Y: Plottable, S: Plottable>(xStart: PlottableValue<X>, xEnd: PlottableValue<X>, y: PlottableValue<Y>, series: PlottableValue<S>) { own = One(kind: .area, x: .between(xStart.own, xEnd.own), y: .at(y.own), series: series.own) }
}
public struct PointMark: ChartContent, Known {
    public typealias Body = Never
    let own: One
    func add(_ to: Collector, _ look: Look) { to.add(own, look) }
    public nonisolated init<X: Plottable, Y: Plottable>(x: PlottableValue<X>, y: PlottableValue<Y>) { own = One(kind: .point, x: .at(x.own), y: .at(y.own)) }
    public nonisolated init<X: Plottable>(x: PlottableValue<X>, y: CGFloat? = nil) { own = One(kind: .point, x: .at(x.own), y: .fixed(y, y)) }
    public nonisolated init<Y: Plottable>(x: CGFloat? = nil, y: PlottableValue<Y>) { own = One(kind: .point, x: .fixed(x, x), y: .at(y.own)) }
}
public struct RuleMark: ChartContent, Known {
    public typealias Body = Never
    let own: One
    func add(_ to: Collector, _ look: Look) { to.add(own, look) }
    private nonisolated init(_ x: Side, _ y: Side) { own = One(kind: .rule, x: x, y: y) }
    public nonisolated init<X: Plottable, Y: Plottable>(xStart: PlottableValue<X>, xEnd: PlottableValue<X>, y: PlottableValue<Y>) { self.init(.between(xStart.own, xEnd.own), .at(y.own)) }
    public nonisolated init<X: Plottable>(xStart: PlottableValue<X>, xEnd: PlottableValue<X>, y: CGFloat? = nil) { self.init(.between(xStart.own, xEnd.own), .fixed(y, y)) }
    public nonisolated init<Y: Plottable>(xStart: CGFloat? = nil, xEnd: CGFloat? = nil, y: PlottableValue<Y>) { self.init(.fixed(xStart, xEnd), .at(y.own)) }
    public nonisolated init<X: Plottable, Y: Plottable>(x: PlottableValue<X>, yStart: PlottableValue<Y>, yEnd: PlottableValue<Y>) { self.init(.at(x.own), .between(yStart.own, yEnd.own)) }
    public nonisolated init<Y: Plottable>(x: CGFloat? = nil, yStart: PlottableValue<Y>, yEnd: PlottableValue<Y>) { self.init(.fixed(x, x), .between(yStart.own, yEnd.own)) }
    public nonisolated init<X: Plottable>(x: PlottableValue<X>, yStart: CGFloat? = nil, yEnd: CGFloat? = nil) { self.init(.at(x.own), .fixed(yStart, yEnd)) }
}
public struct RectangleMark: ChartContent, Known {
    public typealias Body = Never
    let own: One
    func add(_ to: Collector, _ look: Look) { to.add(own, look) }
    private nonisolated init(_ x: Side, _ y: Side, _ w: MarkDimension = .automatic, _ h: MarkDimension = .automatic) { own = One(kind: .rectangle, x: x, y: y, width: w, height: h) }
    public nonisolated init<X: Plottable, Y: Plottable>(x: PlottableValue<X>, y: PlottableValue<Y>, width: MarkDimension = .automatic, height: MarkDimension = .automatic) { self.init(.at(x.own), .at(y.own), width, height) }
    public nonisolated init<X: Plottable, Y: Plottable>(xStart: PlottableValue<X>, xEnd: PlottableValue<X>, yStart: PlottableValue<Y>, yEnd: PlottableValue<Y>) { self.init(.between(xStart.own, xEnd.own), .between(yStart.own, yEnd.own)) }
    public nonisolated init<X: Plottable>(xStart: PlottableValue<X>, xEnd: PlottableValue<X>, yStart: CGFloat? = nil, yEnd: CGFloat? = nil) { self.init(.between(xStart.own, xEnd.own), .fixed(yStart, yEnd)) }
    public nonisolated init<Y: Plottable>(xStart: CGFloat? = nil, xEnd: CGFloat? = nil, yStart: PlottableValue<Y>, yEnd: PlottableValue<Y>) { self.init(.fixed(xStart, xEnd), .between(yStart.own, yEnd.own)) }
    public nonisolated init<X: Plottable, Y: Plottable>(x: PlottableValue<X>, yStart: PlottableValue<Y>, yEnd: PlottableValue<Y>, width: MarkDimension = .automatic) { self.init(.at(x.own), .between(yStart.own, yEnd.own), width) }
    public nonisolated init<X: Plottable, Y: Plottable>(xStart: PlottableValue<X>, xEnd: PlottableValue<X>, y: PlottableValue<Y>, height: MarkDimension = .automatic) { self.init(.between(xStart.own, xEnd.own), .at(y.own), .automatic, height) }
    public nonisolated init<X: Plottable>(x: PlottableValue<X>, yStart: CGFloat? = nil, yEnd: CGFloat? = nil, width: MarkDimension = .automatic) { self.init(.at(x.own), .fixed(yStart, yEnd), width) }
    public nonisolated init<Y: Plottable>(xStart: CGFloat? = nil, xEnd: CGFloat? = nil, y: PlottableValue<Y>, height: MarkDimension = .automatic) { self.init(.fixed(xStart, xEnd), .at(y.own), .automatic, height) }
}
public struct SectorMark: ChartContent, Known {
    public typealias Body = Never
    let own: One
    func add(_ to: Collector, _ look: Look) { to.add(own, look) }
    public nonisolated init<V: Plottable>(angle: PlottableValue<V>, innerRadius: MarkDimension = .automatic, outerRadius: MarkDimension = .automatic, angularInset: CGFloat? = nil) { own = One(kind: .sector, angle: angle.own, inner: innerRadius, outer: outerRadius, inset: angularInset) }
}
