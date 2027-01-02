@_spi(Modules) import UIKit

// Two views beside each other, or one over the other, as the screen has room for them: made for a phone that folds. This one doesn't:
// what is said of its fold is never asked here, and nobody hears of one.

nonisolated public struct ArrangementView<Primary: View, Secondary: View>: Basic {
    let primary: Primary, secondary: Secondary
    public nonisolated init(@ViewBuilder primary: () -> Primary, @ViewBuilder secondary: () -> Secondary) { (self.primary, self.secondary) = (primary(), secondary()) }
    public nonisolated init(_ c: ArrangementViewStyleConfiguration) where Primary == ArrangementViewStyleConfiguration.Primary, Secondary == ArrangementViewStyleConfiguration.Secondary { (primary, secondary) = (c.primary, c.secondary) }
}
extension ArrangementView: Made {
    func made(_ n: Node) -> some View { AnyView(styled(n.env[told: "arrangementViewStyle"]?.first as? any ArrangementViewStyle ?? AutomaticArrangementViewStyle(), .init(primary: Given(primary), secondary: Given(secondary)))) }
    private func styled<S: ArrangementViewStyle>(_ s: S, _ c: ArrangementViewStyleConfiguration) -> any View { Styled(kind: "arrangementViewStyle", style: s) { $0.makeBody(configuration: c) } }
}
public struct ArrangementViewStyleConfiguration { public typealias Primary = Given; public typealias Secondary = Given; public let primary: Primary, secondary: Secondary }
@MainActor @preconcurrency public protocol ArrangementViewStyle { associatedtype Body: View; typealias Configuration = ArrangementViewStyleConfiguration; @ViewBuilder @MainActor @preconcurrency func makeBody(configuration: Configuration) -> Body }
nonisolated public struct AutomaticArrangementViewStyle: ArrangementViewStyle { public nonisolated init() {}; public func makeBody(configuration c: Configuration) -> some View { SplitArrangementViewStyle().makeBody(configuration: c) } }
/// One after the other. On a phone that stands the second is under the first, whatever their shape, and on one that lies there is only the first.
/// Elsewhere they go along the longer side.
nonisolated public struct SplitArrangementViewStyle: ArrangementViewStyle {
    private var along: Axis.Set = [.horizontal, .vertical]
    public nonisolated init() {}
    public nonisolated func axes(_ a: Axis.Set) -> Self { var s = self; s.along = a; return s }
    public func makeBody(configuration c: Configuration) -> some View {
        BySides { across, down in
            let only = c.primary.frame(maxWidth: .infinity, maxHeight: .infinity)
            if across == .compact, down == .compact { only.environment(\.splitArrangementAxis, .horizontal) }
            else if across == .compact { if along.contains(.vertical) { Halves(axis: .vertical) { c.primary; c.secondary } } else { only } }
            else {
                GeometryReader { g in
                    let axis = g.size.width > g.size.height ? Axis.horizontal : .vertical
                    // Where it may not be split there is only the first.
                    if along.contains(axis == .horizontal ? .horizontal : .vertical) { Halves(axis: axis) { c.primary; c.secondary }.environment(\.splitArrangementAxis, axis) } else { only }
                }
            }
        }
    }
}
private struct BySides<C: View>: View {
    @ViewBuilder let of: (UserInterfaceSizeClass?, UserInterfaceSizeClass?) -> C
    @Environment(\.horizontalSizeClass) private var across
    @Environment(\.verticalSizeClass) private var down
    init(@ViewBuilder _ f: @escaping (UserInterfaceSizeClass?, UserInterfaceSizeClass?) -> C) { of = f }
    var body: some View { of(across, down) }
}
/// The first over the second.
nonisolated public struct OverlayArrangementViewStyle: ArrangementViewStyle {
    public nonisolated init() {}
    /// It says along which a fold may part them.
    public nonisolated func axes(_ a: Axis.Set) -> Self { self }
    public func makeBody(configuration c: Configuration) -> some View { ZStack { c.secondary; c.primary } }
}
extension ArrangementViewStyle where Self == AutomaticArrangementViewStyle { public nonisolated static var automatic: Self { Self() } }
extension ArrangementViewStyle where Self == SplitArrangementViewStyle { public nonisolated static var split: Self { Self() } }
extension ArrangementViewStyle where Self == OverlayArrangementViewStyle { public nonisolated static var overlay: Self { Self() } }

/// How long one of the two wants to be along an axis: in points, or as a part of both.
private struct Share { var least: CGFloat?, ideal: CGFloat?, most: CGFloat?, isPart = false, fits = false }
private struct Shares: LayoutValueKey { static var defaultValue: [Axis: Share] { [:] } }
private struct Halves: Layout {
    let axis: Axis
    func sizeThatFits(proposal p: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize { p.replacingUnspecifiedDimensions() }
    func placeSubviews(in r: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let across = axis == .horizontal, whole = across ? r.width : r.height
        guard subviews.count == 2 else { subviews.first?.place(at: r.origin, proposal: ProposedViewSize(r.size)); return }
        func share(_ v: LayoutSubview) -> Share {
            let s = v[Shares.self][axis] ?? Share()
            if s.fits { let own = v.sizeThatFits(ProposedViewSize(width: across ? nil : r.width, height: across ? r.height : nil)); return Share(ideal: across ? own.width : own.height) }
            return s.isPart ? Share(least: s.least.map { $0 * whole }, ideal: s.ideal.map { $0 * whole }, most: s.most.map { $0 * whole }) : s
        }
        func held(_ x: CGFloat, _ s: Share) -> CGFloat { max(s.least ?? 0, min(x, s.most ?? .infinity)) }
        let all = [share(subviews[0]), share(subviews[1])], i = subviews[1].priority > subviews[0].priority ? 1 : 0, one = all[i], other = all[1 - i]
        // The more important one is as long as it wants to be, the other has what is left of what it wants, and the first what is left then.
        var a = min(whole, held(one.ideal ?? other.ideal.map { whole - held($0, other) } ?? whole / 2, one))
        let b = min(whole - a, held(other.ideal ?? whole - a, other))
        a = whole - b
        let first = i == 0 ? a : b
        for (k, from, long) in [(0, 0, first), (1, first, whole - first)] as [(Int, CGFloat, CGFloat)] {
            subviews[k].place(at: across ? CGPoint(x: r.minX + from, y: r.minY) : CGPoint(x: r.minX, y: r.minY + from), proposal: across ? ProposedViewSize(width: long, height: r.height) : ProposedViewSize(width: r.width, height: long))
        }
    }
}
extension View {
    public nonisolated func arrangementViewStyle(_ s: some ArrangementViewStyle) -> some View { kept("arrangementViewStyle", s) }
    public nonisolated func splitArrangementLayoutRatio(_ r: CGFloat?) -> some View { splitArrangementLayoutRatio(idealHorizontal: r, idealVertical: r) }
    public nonisolated func splitArrangementLayoutRatio(minHorizontal: CGFloat? = nil, idealHorizontal: CGFloat? = nil, maxHorizontal: CGFloat? = nil, minVertical: CGFloat? = nil, idealVertical: CGFloat? = nil, maxVertical: CGFloat? = nil) -> some View {
        layoutValue(key: Shares.self, value: [.horizontal: Share(least: minHorizontal, ideal: idealHorizontal, most: maxHorizontal, isPart: true), .vertical: Share(least: minVertical, ideal: idealVertical, most: maxVertical, isPart: true)])
    }
    public nonisolated func splitArrangementLayoutSize(minWidth: CGFloat? = nil, idealWidth: CGFloat? = nil, maxWidth: CGFloat? = nil, minHeight: CGFloat? = nil, idealHeight: CGFloat? = nil, maxHeight: CGFloat? = nil) -> some View {
        layoutValue(key: Shares.self, value: [.horizontal: Share(least: minWidth, ideal: idealWidth, most: maxWidth), .vertical: Share(least: minHeight, ideal: idealHeight, most: maxHeight)])
    }
    public nonisolated func splitArrangementFixedLayoutSize(horizontal: Bool = true, vertical: Bool = true) -> some View { layoutValue(key: Shares.self, value: [.horizontal: Share(fits: horizontal), .vertical: Share(fits: vertical)]) }
    /// On which side of a fold it goes
    public nonisolated func overlayArrangementEdge(_ e: HorizontalEdge?) -> some View { self }
    @_disfavoredOverload public nonisolated func overlayArrangementEdge(_ e: VerticalEdge?) -> some View { self }
}
private struct SplitAxisKey: EnvironmentKey { static var defaultValue: Axis? { nil } }
private struct OverIndexKey: EnvironmentKey { static var defaultValue: Int { 0 } }
extension EnvironmentValues {
    public var splitArrangementAxis: Axis? { get { self[SplitAxisKey.self] } set { self[SplitAxisKey.self] = newValue } }
    public var overlayArrangementZIndex: Int { get { self[OverIndexKey.self] } set { self[OverIndexKey.self] = newValue } }
}

// MARK: The fold

public struct DeviceHinge: Hashable, Sendable {
    public struct Status: Hashable, Sendable { let own: Int; public static let closed = Self(own: 0), partiallyOpen = Self(own: 1), fullyOpen = Self(own: 2) }
    public var angle: Angle, status: Status
}
public struct DeviceHingeContext: Equatable, Sendable { public var hinge: DeviceHinge? }
extension View {
    /// There is none that could change.
    public nonisolated func onHingeChange(isEnabled: Bool = true, _ f: @escaping (DeviceHingeContext, DeviceHingeContext) -> Void) -> some View { self }
}
