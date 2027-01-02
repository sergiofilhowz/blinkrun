@_spi(Modules) import UIKit

// Shapes that go by what they lie in: the nearest view around them that says which shape it has, or the screen, whose corners are round too.

extension View {
    public nonisolated func containerShape<S: InsettableShape>(_ s: S) -> some View { kept("containerShape", s) }
    @_disfavoredOverload public nonisolated func containerShape<S: RoundedRectangularShape>(_ s: S) -> some View { kept("containerShape", s) }
}

/// Who asks for a path, while it is drawn or touched, and how far the room it is asked for is from where it is.
struct Within {
    let box: Box, shift: CGPoint, mirrored: CGFloat?
    nonisolated(unsafe) static var now: Within?
    nonisolated static func asking<T>(_ b: Box?, _ shift: CGPoint, mirrored: CGFloat? = nil, _ f: () -> T) -> T {
        let was = now
        now = b.map { Within(box: $0, shift: shift, mirrored: mirrored) }
        defer { now = was }
        return f()
    }
    /// A room as the canvas has it.
    func there(_ r: CGRect) -> CGRect { CGRect(x: (mirrored.map { $0 - r.maxX } ?? r.minX) + shift.x, y: r.minY + shift.y, width: r.width, height: r.height) }
    /// The nearest one around with a shape of its own, and where the room is in it.
    @MainActor func around(_ r: CGRect) -> (own: Marked, shape: any Shape, room: CGRect)? {
        for b in sequence(first: box.over, next: { $0?.over }) {
            guard let b else { break }
            guard let m = b as? Marked, m.name == "containerShape", let s = m.values[0] as? any Shape else { continue }
            let here = there(r)
            guard let a = box.canvas?.view, let b = m.canvas?.view, a !== b else { return (m, s, here) }
            return (m, s, a.convert(here, to: b))
        }
        return nil
    }
    /// How round the corners of its room are to be, to lie in those around it.
    @MainActor func corners(_ r: CGRect) -> RectangleCornerRadii {
        if let (own, shape, room) = around(r) {
            let all = own.frame, out = Within.asking(own, all.origin) { rounds(shape, all.size) }
            func left(_ n: CGFloat, _ dx: CGFloat, _ dy: CGFloat) -> CGFloat { max(0, n - max(0, dx, dy)) }
            let (l, t, e, b) = (room.minX - all.minX, room.minY - all.minY, all.maxX - room.maxX, all.maxY - room.maxY), turned = own.env.layoutDirection == .rightToLeft
            return RectangleCornerRadii(topLeading: left(out.topLeading, turned ? e : l, t), bottomLeading: left(out.bottomLeading, turned ? e : l, b), bottomTrailing: left(out.bottomTrailing, turned ? l : e, b), topTrailing: left(out.topTrailing, turned ? l : e, t))
        }
        guard let v = box.canvas?.view else { return RectangleCornerRadii() }
        let here = there(r), all = [UIRectCorner.topLeft, .topRight, .bottomRight, .bottomLeft].map { v.around($0, here) }, turned = box.env.layoutDirection == .rightToLeft
        return turned ? RectangleCornerRadii(topLeading: all[1], bottomLeading: all[2], bottomTrailing: all[3], topTrailing: all[0]) : RectangleCornerRadii(topLeading: all[0], bottomLeading: all[3], bottomTrailing: all[2], topTrailing: all[1])
    }
    @MainActor private func rounds(_ s: some Shape, _ z: CGSize) -> RectangleCornerRadii {
        if s is ContainerRelativeShape || s is ConcentricRectangle { return Within.now!.corners(CGRect(origin: .zero, size: z)) }
        return (s as? any RoundedRectangularShape)?.radii(z) ?? RectangleCornerRadii()
    }
}

/// The shape of what it lies in, as much smaller as it is away from its edge.
public struct ContainerRelativeShape: InsettableShape {
    public nonisolated init() {}
    public nonisolated var layoutDirectionBehavior: LayoutDirectionBehavior { .fixed }
    public nonisolated func path(in r: CGRect) -> Path {
        guard let now = Within.now else { return Path(r) }
        return MainActor.assumeIsolated {
            guard let (own, shape, room) = now.around(r) else { return Path(r) }
            let all = own.frame, far = max(0, min(room.minX - all.minX, room.minY - all.minY, all.maxX - room.maxX, all.maxY - room.maxY))
            return Within.asking(own, CGPoint(x: room.minX - r.minX, y: room.minY - r.minY)) { Self.smaller(shape, far, r) }
        }
    }
    /// The shape in a room that is so much larger on each side, and then so much smaller than that
    private nonisolated static func smaller<S: Shape>(_ s: S, _ n: CGFloat, _ r: CGRect) -> Path {
        guard n > 0, let s = s as? any InsettableShape else { return s.path(in: r) }
        return less(s, n, r.insetBy(dx: -n, dy: -n))
    }
    private nonisolated static func less<S: InsettableShape>(_ s: S, _ n: CGFloat, _ r: CGRect) -> Path { s.inset(by: n).path(in: r) }
    public nonisolated func inset(by n: CGFloat) -> InsetOf<Self> { InsetOf(self, n) }
}

extension Edge {
    public enum Corner: Int8, CaseIterable, Sendable, CustomDebugStringConvertible {
        case topLeading, topTrailing, bottomLeading, bottomTrailing
        public var debugDescription: String { switch self { case .topLeading: ".topLeading"; case .topTrailing: ".topTrailing"; case .bottomLeading: ".bottomLeading"; case .bottomTrailing: ".bottomTrailing" } }
        /// How round one is: as round as what it lies in leaves for it, or just so much
        public struct Style: Hashable, Sendable {
            let fixed: CGFloat?, least: CGFloat
            public static let concentric = Self(fixed: nil, least: 0)
            public static func concentric(minimum: Style? = nil) -> Self { Self(fixed: nil, least: minimum.map { $0.fixed ?? $0.least } ?? 0) }
            public static func fixed(_ r: CGFloat) -> Self { Self(fixed: r, least: 0) }
        }
        public struct Set: OptionSet, Hashable, Sendable, CustomDebugStringConvertible {
            public var debugDescription: String { told(Corner.allCases.map { ("\($0)", Self($0)) }, of: self) }
            public typealias Element = Self
            public let rawValue: Int8
            public init(rawValue: Int8) { self.rawValue = rawValue }
            public init(_ c: Corner) { rawValue = 1 << c.rawValue }
            public func contains(_ corner: Corner) -> Bool { rawValue & 1 << corner.rawValue != 0 }
            public static let topLeading = Self(.topLeading), topTrailing = Self(.topTrailing), bottomLeading = Self(.bottomLeading), bottomTrailing = Self(.bottomTrailing), all: Self = [.topLeading, .topTrailing, .bottomLeading, .bottomTrailing]
            public static let none: Self = [], top: Self = [.topLeading, .topTrailing], bottom: Self = [.bottomLeading, .bottomTrailing], leading: Self = [.topLeading, .bottomLeading], trailing: Self = [.topTrailing, .bottomTrailing]
        }
    }
}
/// What a set of a few choices says it has: each of them that is in it, by name.
func told<S: OptionSet>(_ all: [(name: String, one: S)], of s: S) -> String { "[" + all.filter { s.isSuperset(of: $0.one) }.map(\.name).joined(separator: ", ") + "]" }

/// From one radius to another; where one of both has none of its own it is at once as the later one.
extension Edge.Corner.Style: Animatable {
    public var animatableData: AnimatablePair<CGFloat, CGFloat> {
        get { AnimatablePair(fixed ?? 0, least) }
        set { self = Self(fixed: fixed.map { _ in newValue.first }, least: newValue.second) }
    }
}
extension RoundedRectangularShapeCorners: Animatable {
    public typealias Two = AnimatablePair<Edge.Corner.Style.AnimatableData, Edge.Corner.Style.AnimatableData>
    public var animatableData: AnimatablePair<Two, Two> {
        get { AnimatablePair(Two(topLeading.animatableData, topTrailing.animatableData), Two(bottomLeading.animatableData, bottomTrailing.animatableData)) }
        set { (topLeading.animatableData, topTrailing.animatableData, bottomLeading.animatableData, bottomTrailing.animatableData) = (newValue.first.first, newValue.first.second, newValue.second.first, newValue.second.second) }
    }
}
extension Edge.Corner.Style: ExpressibleByIntegerLiteral, ExpressibleByFloatLiteral { public init(integerLiteral n: Int) { self.init(fixed: CGFloat(n), least: 0) }; public init(floatLiteral n: Double) { self.init(fixed: n, least: 0) } }

/// The corners of a shape that is a rectangle but for them.
public struct RoundedRectangularShapeCorners: Hashable, Sendable {
    public var topLeading: Edge.Corner.Style, topTrailing: Edge.Corner.Style, bottomLeading: Edge.Corner.Style, bottomTrailing: Edge.Corner.Style
    public init(topLeading: Edge.Corner.Style, topTrailing: Edge.Corner.Style, bottomLeading: Edge.Corner.Style, bottomTrailing: Edge.Corner.Style) { (self.topLeading, self.topTrailing, self.bottomLeading, self.bottomTrailing) = (topLeading, topTrailing, bottomLeading, bottomTrailing) }
    init(each s: Edge.Corner.Style) { self.init(topLeading: s, topTrailing: s, bottomLeading: s, bottomTrailing: s) }
    init(_ n: CGFloat) { self.init(each: .fixed(n)) }
    public static var concentric: Self { Self(each: .concentric) }
    public static func concentric(minimum: Edge.Corner.Style? = nil) -> Self { Self(each: minimum.map { .concentric(minimum: $0) } ?? .concentric) }
    public static func fixed(_ r: CGFloat) -> Self { Self(r) }
    public subscript(c: Edge.Corner) -> Edge.Corner.Style { switch c { case .topLeading: topLeading; case .topTrailing: topTrailing; case .bottomLeading: bottomLeading; case .bottomTrailing: bottomTrailing } }
}
extension RectangleCornerRadii { public subscript(c: Edge.Corner) -> CGFloat { switch c { case .topLeading: topLeading; case .topTrailing: topTrailing; case .bottomLeading: bottomLeading; case .bottomTrailing: bottomTrailing } } }
public nonisolated protocol RoundedRectangularShape: InsettableShape {
    typealias Corners = RoundedRectangularShapeCorners
    nonisolated func corners(in size: CGSize?) -> Corners?
}
extension RoundedRectangularShape {
    fileprivate nonisolated func radii(_ z: CGSize) -> RectangleCornerRadii {
        guard let c = corners(in: z) else { return RectangleCornerRadii() }
        func of(_ s: Edge.Corner.Style) -> CGFloat { min(s.fixed ?? s.least, z.width / 2, z.height / 2) }
        return RectangleCornerRadii(topLeading: of(c.topLeading), bottomLeading: of(c.bottomLeading), bottomTrailing: of(c.bottomTrailing), topTrailing: of(c.topTrailing))
    }
}
extension Rectangle: RoundedRectangularShape { public nonisolated func corners(in size: CGSize?) -> Corners? { Corners(0) } }
extension RoundedRectangle: RoundedRectangularShape { public nonisolated func corners(in size: CGSize?) -> Corners? { Corners(min(cornerSize.width, cornerSize.height)) } }
extension RoundedRectangle_Inset: RoundedRectangularShape { public nonisolated func corners(in size: CGSize?) -> Corners? { Corners(max(0, min(base.cornerSize.width, base.cornerSize.height) - by)) } }
extension UnevenRoundedRectangle: RoundedRectangularShape { public nonisolated func corners(in size: CGSize?) -> Corners? { let c = cornerRadii; return Corners(topLeading: .fixed(c.topLeading), topTrailing: .fixed(c.topTrailing), bottomLeading: .fixed(c.bottomLeading), bottomTrailing: .fixed(c.bottomTrailing)) } }
extension Capsule: RoundedRectangularShape { public nonisolated func corners(in size: CGSize?) -> Corners? { size.map { Corners(min($0.width, $0.height) / 2) } } }
extension Circle: RoundedRectangularShape { public nonisolated func corners(in size: CGSize?) -> Corners? { size.map { Corners(min($0.width, $0.height) / 2) } } }

/// A rectangle whose corners have the same middle as those of what it lies in.
public struct ConcentricRectangle: Shape {
    var all: RoundedRectangularShapeCorners, isUniform: Bool
    public nonisolated init() { self.init(corners: .concentric) }
    public nonisolated init(corners c: Edge.Corner.Style, isUniform: Bool = false) { (all, self.isUniform) = (RoundedRectangularShapeCorners(topLeading: c, topTrailing: c, bottomLeading: c, bottomTrailing: c), isUniform) }
    public nonisolated init(topLeadingCorner a: Edge.Corner.Style = .fixed(0), topTrailingCorner b: Edge.Corner.Style = .fixed(0), bottomLeadingCorner c: Edge.Corner.Style = .fixed(0), bottomTrailingCorner d: Edge.Corner.Style = .fixed(0)) { (all, isUniform) = (RoundedRectangularShapeCorners(topLeading: a, topTrailing: b, bottomLeading: c, bottomTrailing: d), false) }
    public nonisolated init(uniformTopCorners t: Edge.Corner.Style, bottomLeadingCorner l: Edge.Corner.Style = .fixed(0), bottomTrailingCorner r: Edge.Corner.Style = .fixed(0)) { self.init(topLeadingCorner: t, topTrailingCorner: t, bottomLeadingCorner: l, bottomTrailingCorner: r) }
    public nonisolated init(uniformBottomCorners b: Edge.Corner.Style, topLeadingCorner l: Edge.Corner.Style = .fixed(0), topTrailingCorner r: Edge.Corner.Style = .fixed(0)) { self.init(topLeadingCorner: l, topTrailingCorner: r, bottomLeadingCorner: b, bottomTrailingCorner: b) }
    public nonisolated init(uniformTopCorners t: Edge.Corner.Style, uniformBottomCorners b: Edge.Corner.Style) { self.init(topLeadingCorner: t, topTrailingCorner: t, bottomLeadingCorner: b, bottomTrailingCorner: b) }
    public nonisolated init(uniformLeadingCorners l: Edge.Corner.Style, topTrailingCorner t: Edge.Corner.Style = .fixed(0), bottomTrailingCorner b: Edge.Corner.Style = .fixed(0)) { self.init(topLeadingCorner: l, topTrailingCorner: t, bottomLeadingCorner: l, bottomTrailingCorner: b) }
    public nonisolated init(uniformTrailingCorners r: Edge.Corner.Style, topLeadingCorner t: Edge.Corner.Style = .fixed(0), bottomLeadingCorner b: Edge.Corner.Style = .fixed(0)) { self.init(topLeadingCorner: t, topTrailingCorner: r, bottomLeadingCorner: b, bottomTrailingCorner: r) }
    public nonisolated init(uniformLeadingCorners l: Edge.Corner.Style, uniformTrailingCorners r: Edge.Corner.Style) { self.init(topLeadingCorner: l, topTrailingCorner: r, bottomLeadingCorner: l, bottomTrailingCorner: r) }
    public nonisolated var layoutDirectionBehavior: LayoutDirectionBehavior { .mirrors }
    public nonisolated func path(in r: CGRect) -> Path {
        let now = Within.now, most = max(0, min(r.width, r.height) / 2)
        let left = now.map { now in MainActor.assumeIsolated { now.corners(r) } } ?? RectangleCornerRadii()
        func of(_ s: Edge.Corner.Style, _ n: CGFloat) -> CGFloat { min(most, s.fixed ?? max(n, s.least)) }
        var c = RectangleCornerRadii(topLeading: of(all.topLeading, left.topLeading), bottomLeading: of(all.bottomLeading, left.bottomLeading), bottomTrailing: of(all.bottomTrailing, left.bottomTrailing), topTrailing: of(all.topTrailing, left.topTrailing))
        if isUniform { let n = max(c.topLeading, c.topTrailing, c.bottomLeading, c.bottomTrailing); c = RectangleCornerRadii(topLeading: n, bottomLeading: n, bottomTrailing: n, topTrailing: n) }
        return Path(roundedRect: r, cornerRadii: c, style: .continuous)
    }
}
extension Shape where Self == ConcentricRectangle {
    public nonisolated static func rect(corners c: Edge.Corner.Style, isUniform: Bool = false) -> ConcentricRectangle { ConcentricRectangle(corners: c, isUniform: isUniform) }
    public nonisolated static func rect(topLeadingCorner a: Edge.Corner.Style, topTrailingCorner b: Edge.Corner.Style, bottomLeadingCorner c: Edge.Corner.Style, bottomTrailingCorner d: Edge.Corner.Style) -> ConcentricRectangle { ConcentricRectangle(topLeadingCorner: a, topTrailingCorner: b, bottomLeadingCorner: c, bottomTrailingCorner: d) }
    public nonisolated static func rect(uniformTopCorners t: Edge.Corner.Style, bottomLeadingCorner l: Edge.Corner.Style, bottomTrailingCorner r: Edge.Corner.Style) -> ConcentricRectangle { ConcentricRectangle(uniformTopCorners: t, bottomLeadingCorner: l, bottomTrailingCorner: r) }
    public nonisolated static func rect(uniformBottomCorners b: Edge.Corner.Style, topLeadingCorner l: Edge.Corner.Style, topTrailingCorner r: Edge.Corner.Style) -> ConcentricRectangle { ConcentricRectangle(uniformBottomCorners: b, topLeadingCorner: l, topTrailingCorner: r) }
    public nonisolated static func rect(uniformTopCorners t: Edge.Corner.Style, uniformBottomCorners b: Edge.Corner.Style) -> ConcentricRectangle { ConcentricRectangle(uniformTopCorners: t, uniformBottomCorners: b) }
    public nonisolated static func rect(uniformLeadingCorners l: Edge.Corner.Style, topTrailingCorner t: Edge.Corner.Style, bottomTrailingCorner b: Edge.Corner.Style) -> ConcentricRectangle { ConcentricRectangle(uniformLeadingCorners: l, topTrailingCorner: t, bottomTrailingCorner: b) }
    public nonisolated static func rect(uniformTrailingCorners r: Edge.Corner.Style, topLeadingCorner t: Edge.Corner.Style, bottomLeadingCorner b: Edge.Corner.Style) -> ConcentricRectangle { ConcentricRectangle(uniformTrailingCorners: r, topLeadingCorner: t, bottomLeadingCorner: b) }
    public nonisolated static func rect(uniformLeadingCorners l: Edge.Corner.Style, uniformTrailingCorners r: Edge.Corner.Style) -> ConcentricRectangle { ConcentricRectangle(uniformLeadingCorners: l, uniformTrailingCorners: r) }
}
extension Shape where Self == ContainerRelativeShape { public nonisolated static var containerRelative: ContainerRelativeShape { ContainerRelativeShape() } }
