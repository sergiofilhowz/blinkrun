@_spi(Modules) import SwiftUI

// Charts with depth. What they are written with is here, so that an app compiles; drawing one isn't, and says so. What takes an angle of
// Spatial is in _Charts_Spatial, so that a flat chart doesn't load what it has no use for.

@MainActor @preconcurrency public protocol Chart3DContent {
    associatedtype Body: Chart3DContent
    @Chart3DContentBuilder @MainActor @preconcurrency var body: Self.Body { get }
}
extension Never: Chart3DContent {}
extension Chart3DContent where Body == Never { public var body: Never { unready("the body of \(Self.self)") } }

@MainActor @preconcurrency public struct Chart3D<Content: Chart3DContent>: View {
    let content: Content
    public nonisolated init(@Chart3DContentBuilder content: () -> Content) { self.content = content() }
    public nonisolated init<Data: RandomAccessCollection, C: Chart3DContent>(_ data: Data, @Chart3DContentBuilder content: @escaping (Data.Element) -> C) where Data.Element: Identifiable, Content == ForEach<Data, Data.Element.ID, C> { self.content = ForEach(data: data, id: { $0.id }, content: content) }
    public nonisolated init<Data: RandomAccessCollection, ID: Hashable, C: Chart3DContent>(_ data: Data, id: KeyPath<Data.Element, ID>, @Chart3DContentBuilder content: @escaping (Data.Element) -> C) where Content == ForEach<Data, ID, C> { self.content = ForEach(data: data, id: { $0[keyPath: id] }, content: content) }
    public var body: some View { let _: Never = unready("Chart3D"); EmptyView() }
}

@resultBuilder public struct Chart3DContentBuilder {
    public static func buildExpression<C: Chart3DContent>(_ c: C) -> C { c }
    public static func buildBlock() -> some Chart3DContent { _Several3D() }
    public static func buildBlock<C: Chart3DContent>(_ c: C) -> C { c }
    public static func buildBlock<each C: Chart3DContent>(_ c: repeat each C) -> some Chart3DContent { _Several3D() }
    public static func buildOptional<C: Chart3DContent>(_ c: C?) -> C? { c }
    public static func buildEither<A: Chart3DContent, B: Chart3DContent>(first: A) -> BuilderConditional<A, B> { BuilderConditional(own: first) }
    public static func buildEither<A: Chart3DContent, B: Chart3DContent>(second: B) -> BuilderConditional<A, B> { BuilderConditional(own: second) }
    public static func buildLimitedAvailability<C: Chart3DContent>(_ c: C) -> some Chart3DContent { _Several3D() }
}
public struct _Several3D: Chart3DContent { public typealias Body = Never }
extension BuilderConditional: Chart3DContent where A: Chart3DContent, B: Chart3DContent { public typealias Body = Never }
extension Optional: Chart3DContent where Wrapped: Chart3DContent { public typealias Body = Never }
extension ForEach: Chart3DContent where Content: Chart3DContent { public typealias Body = Never }
extension Group: Chart3DContent where Content: Chart3DContent { public typealias Body = Never }
extension ForEach where Content: Chart3DContent {
    public nonisolated init(_ data: Data, @Chart3DContentBuilder content: @escaping (Data.Element) -> Content) where Data.Element: Identifiable, ID == Data.Element.ID { self.init(data: data, id: { $0.id }, content: content) }
    public nonisolated init(_ data: Data, id: KeyPath<Data.Element, ID>, @Chart3DContentBuilder content: @escaping (Data.Element) -> Content) { self.init(data: data, id: { $0[keyPath: id] }, content: content) }
}
extension Group where Content: Chart3DContent { public nonisolated init(@Chart3DContentBuilder content: () -> Content) { self.init(own: content()) } }

extension PointMark: Chart3DContent { public nonisolated init(x: PlottableValue<some Plottable>, y: PlottableValue<some Plottable>, z: PlottableValue<some Plottable>) { self.init(x: x, y: y) } }
extension RectangleMark: Chart3DContent { public nonisolated init(x: PlottableValue<some Plottable>, y: PlottableValue<some Plottable>, z: PlottableValue<some Plottable>) { self.init(x: x, y: y) } }
extension RuleMark: Chart3DContent { public nonisolated init(x: PlottableValue<some Plottable>, y: PlottableValue<some Plottable>, z: PlottableValue<some Plottable>) { self.init(x: x) } }
/// A function of two numbers, as a cloth over them.
@MainActor @preconcurrency public struct SurfacePlot: Chart3DContent {
    public typealias Body = Never
    public nonisolated init(x: Text, y: Text, z: Text, function: @escaping @Sendable (Double, Double) -> Double) {}
    public nonisolated init(x: LocalizedStringKey, y: LocalizedStringKey, z: LocalizedStringKey, function f: @escaping @Sendable (Double, Double) -> Double) { self.init(x: Text(x), y: Text(y), z: Text(z), function: f) }
    @_disfavoredOverload public nonisolated init(x: LocalizedStringResource, y: LocalizedStringResource, z: LocalizedStringResource, function f: @escaping @Sendable (Double, Double) -> Double) { self.init(x: Text(x), y: Text(y), z: Text(z), function: f) }
    @_disfavoredOverload public nonisolated init(x: some StringProtocol, y: some StringProtocol, z: some StringProtocol, function f: @escaping @Sendable (Double, Double) -> Double) { self.init(x: Text(x), y: Text(y), z: Text(z), function: f) }
}

/// What is said of a mark in space is kept by nobody: the chart that it is in says that it can't be drawn.
extension Chart3DContent {
    public nonisolated func foregroundStyle(_ s: some Chart3DSurfaceStyle) -> some Chart3DContent { self }
    @_disfavoredOverload public nonisolated func foregroundStyle(_ s: some ShapeStyle) -> some Chart3DContent { self }
    public nonisolated func foregroundStyle<D: Plottable>(by v: PlottableValue<D>) -> some Chart3DContent { self }
    public nonisolated func symbol<S: Chart3DSymbolShape>(_ s: S) -> some Chart3DContent { self }
    public nonisolated func symbolSize(_ n: CGFloat) -> some Chart3DContent { self }
    public nonisolated func metalness(_ n: Double) -> some Chart3DContent { self }
    public nonisolated func roughness(_ n: Double) -> some Chart3DContent { self }
}

public protocol Chart3DSymbolShape {}
public struct BasicChart3DSymbolShape: Chart3DSymbolShape, Hashable, Sendable { let own: Int }
extension Chart3DSymbolShape where Self == BasicChart3DSymbolShape {
    public static var sphere: Self { Self(own: 0) }
    public static var cube: Self { Self(own: 1) }
    public static var cone: Self { Self(own: 2) }
    public static var cylinder: Self { Self(own: 3) }
}
public protocol Chart3DSurfaceStyle: Hashable {}
public struct BasicChart3DSurfaceStyle: Chart3DSurfaceStyle { let isByHeight: Bool; var ink: Gradient?, over: ClosedRange<CGFloat>? }
extension Chart3DSurfaceStyle where Self == BasicChart3DSurfaceStyle {
    public static var heightBased: Self { Self(isByHeight: true) }
    public static var normalBased: Self { Self(isByHeight: false) }
    public static func heightBased(_ g: Gradient, yRange r: ClosedRange<CGFloat>? = nil) -> Self { Self(isByHeight: true, ink: g, over: r) }
    public static func heightBased(yRange r: ClosedRange<CGFloat>) -> Self { Self(isByHeight: true, over: r) }
}
public struct Chart3DCameraProjection: Hashable, Sendable { let own: Int; public static let automatic = Self(own: 0), orthographic = Self(own: 1), perspective = Self(own: 2) }
public struct Chart3DRenderingStyle: Hashable, Sendable { let own: Int; public static let automatic = Self(own: 0), flat = Self(own: 1), volumetric = Self(own: 2) }
/// From where one looks at it, in degrees. The sides are what they are called; where Apple's stands at first isn't known.
public struct Chart3DPose: Hashable, Sendable {
    @_spi(Modules) public var around: Double, up: Double
    @_spi(Modules) public init(_ a: Double, _ u: Double) { (around, up) = (a, u) }
    /// For `.degrees(20)` in an app that doesn't import Spatial: Apple's is an `Angle2D` there, too.
    @_disfavoredOverload public init(azimuth a: Angle, inclination i: Angle) { self.init(a.degrees, i.degrees) }
    public static let `default` = Self(20, 20), front = Self(0, 0), back = Self(180, 0), left = Self(-90, 0), right = Self(90, 0), top = Self(0, 90), bottom = Self(0, -90)
}
extension View {
    public nonisolated func chart3DPose(_ p: Chart3DPose) -> some View { self }
    public nonisolated func chart3DPose(_ p: Binding<Chart3DPose>) -> some View { self }
    public nonisolated func chart3DCameraProjection(_ p: Chart3DCameraProjection = .automatic) -> some View { self }
    public nonisolated func chart3DRenderingStyle(_ s: Chart3DRenderingStyle) -> some View { self }
    public nonisolated func chartZAxis(_ v: Visibility) -> some View { self }
    public nonisolated func chartZAxis<C: AxisContent>(@AxisContentBuilder content: () -> C) -> some View { self }
    public nonisolated func chartZAxisLabel(_ k: LocalizedStringKey, position: AnnotationPosition = .automatic, alignment: Alignment? = nil, spacing: CGFloat? = nil) -> some View { self }
    @_disfavoredOverload public nonisolated func chartZAxisLabel(_ s: some StringProtocol, position: AnnotationPosition = .automatic, alignment: Alignment? = nil, spacing: CGFloat? = nil) -> some View { self }
    public nonisolated func chartZAxisLabel<C: View>(position: AnnotationPosition = .automatic, alignment: Alignment? = nil, spacing: CGFloat? = nil, @ViewBuilder content: () -> C) -> some View { self }
    public nonisolated func chartZScale<D: ScaleDomain, R: PositionScaleRange>(domain: D, range: R, type: ScaleType? = nil) -> some View { self }
    public nonisolated func chartZScale<D: ScaleDomain>(domain: D, type: ScaleType? = nil) -> some View { self }
    public nonisolated func chartZScale<R: PositionScaleRange>(range: R, type: ScaleType? = nil) -> some View { self }
    public nonisolated func chartZSelection<P: Plottable>(value b: Binding<P?>) -> some View { self }
    public nonisolated func chartZSelection<P: Plottable & Comparable>(range b: Binding<ClosedRange<P>?>) -> some View { self }
}
