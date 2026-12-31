@_spi(Modules) import CoreGraphics
public struct Path: Hashable, LosslessStringConvertible, Shape, @unchecked Sendable {
    private var own: CGMutablePath
    public init() { own = CGMutablePath() }
    public init(_ p: CGPath) { own = p.mutableCopy()! }
    public init(_ r: CGRect) { self.init(); own.addRect(r) }
    public init(roundedRect r: CGRect, cornerSize c: CGSize, style: RoundedCornerStyle = .continuous) {
        self.init()
        if style == .continuous, c.width == c.height { let n = max(0, min(c.width, min(r.width, r.height) / 2)); own.addSmoothRect(r, radii: [n, n, n, n]) }
        else { own.addRoundedRect(in: r, cornerWidth: min(c.width, r.width / 2), cornerHeight: min(c.height, r.height / 2)) }
    }
    public init(roundedRect r: CGRect, cornerRadius c: CGFloat, style: RoundedCornerStyle = .continuous) { self.init(roundedRect: r, cornerSize: CGSize(width: c, height: c), style: style) }
    public init(roundedRect r: CGRect, cornerRadii c: RectangleCornerRadii, style: RoundedCornerStyle = .continuous) {
        self.init()
        let most = min(r.width, r.height) / 2, of = { (v: CGFloat) in min(max(0, v), most) }
        if style == .continuous { own.addSmoothRect(r, radii: [of(c.topLeading), of(c.topTrailing), of(c.bottomTrailing), of(c.bottomLeading)]); return }
        own.move(to: CGPoint(x: r.minX + of(c.topLeading), y: r.minY))
        for (corner, next, k) in [(CGPoint(x: r.maxX, y: r.minY), CGPoint(x: r.maxX, y: r.maxY), c.topTrailing), (CGPoint(x: r.maxX, y: r.maxY), CGPoint(x: r.minX, y: r.maxY), c.bottomTrailing), (CGPoint(x: r.minX, y: r.maxY), r.origin, c.bottomLeading), (r.origin, CGPoint(x: r.maxX, y: r.minY), c.topLeading)] { if k > 0 { own.addArc(tangent1End: corner, tangent2End: next, radius: of(k)) } else { own.addLine(to: corner) } }
        own.closeSubpath()
    }
    public init(ellipseIn r: CGRect) { self.init(); own.addEllipse(in: r) }
    public init(_ make: (inout Path) -> Void) { self.init(); make(&self) }
    public init?(_ s: String) { unready("a path out of a string") }
    public var description: String { "\(own)" }
    public var cgPath: CGPath { own.copy()! }
    public var isEmpty: Bool { own.isEmpty }
    public var boundingRect: CGRect { own.boundingBoxOfPath }
    public var currentPoint: CGPoint? { own.isEmpty ? nil : own.currentPoint }
    public func contains(_ p: CGPoint, eoFill: Bool = false) -> Bool { own.contains(p, using: eoFill ? .evenOdd : .winding) }
    public static func == (a: Path, b: Path) -> Bool { a.own == b.own }
    public func hash(into h: inout Hasher) { h.combine(own) }
    /// A path is a value: the first change of a copy makes it its own.
    private mutating func change(_ f: (CGMutablePath) -> Void) { if !isKnownUniquelyReferenced(&own) { own = own.mutableCopy()! }; f(own) }
    public mutating func move(to p: CGPoint) { change { $0.move(to: p) } }
    public mutating func addLine(to p: CGPoint) { change { $0.addLine(to: p) } }
    public mutating func addQuadCurve(to p: CGPoint, control c: CGPoint) { change { $0.addQuadCurve(to: p, control: c) } }
    public mutating func addCurve(to p: CGPoint, control1 a: CGPoint, control2 b: CGPoint) { change { $0.addCurve(to: p, control1: a, control2: b) } }
    public mutating func closeSubpath() { change { $0.closeSubpath() } }
    public mutating func addRect(_ r: CGRect, transform t: CGAffineTransform = .identity) { change { $0.addRect(r, transform: t) } }
    public mutating func addRects(_ all: [CGRect], transform t: CGAffineTransform = .identity) { change { p in for r in all { p.addRect(r, transform: t) } } }
    public mutating func addRoundedRect(in r: CGRect, cornerSize c: CGSize, style: RoundedCornerStyle = .continuous, transform t: CGAffineTransform = .identity) { addPath(Path(roundedRect: r, cornerSize: c, style: style), transform: t) }
    public mutating func addRoundedRect(in r: CGRect, cornerRadii c: RectangleCornerRadii, style: RoundedCornerStyle = .continuous, transform t: CGAffineTransform = .identity) { addPath(Path(roundedRect: r, cornerRadii: c, style: style), transform: t) }
    public mutating func addEllipse(in r: CGRect, transform t: CGAffineTransform = .identity) { change { $0.addEllipse(in: r, transform: t) } }
    public mutating func addLines(_ all: [CGPoint]) { change { $0.addLines(between: all) } }
    public mutating func addArc(center: CGPoint, radius: CGFloat, startAngle a: Angle, endAngle b: Angle, clockwise: Bool, transform t: CGAffineTransform = .identity) { change { $0.addArc(center: center, radius: radius, startAngle: a.radians, endAngle: b.radians, clockwise: clockwise, transform: t) } }
    public mutating func addRelativeArc(center: CGPoint, radius: CGFloat, startAngle a: Angle, delta: Angle, transform t: CGAffineTransform = .identity) { addArc(center: center, radius: radius, startAngle: a, endAngle: a + delta, clockwise: delta.radians < 0, transform: t) }
    public mutating func addArc(tangent1End a: CGPoint, tangent2End b: CGPoint, radius: CGFloat, transform t: CGAffineTransform = .identity) { change { $0.addArc(tangent1End: a, tangent2End: b, radius: radius, transform: t) } }
    public mutating func addPath(_ p: Path, transform t: CGAffineTransform = .identity) { change { $0.addPath(p.own, transform: t) } }
    public func applying(_ t: CGAffineTransform) -> Path { Path(own.mutableCopy(using: [t])!) }
    public func offsetBy(dx: CGFloat, dy: CGFloat) -> Path { applying(CGAffineTransform(translationX: dx, y: dy)) }
    public func strokedPath(_ s: StrokeStyle) -> Path { Path((s.dash.isEmpty ? own : own.copy(dashingWithPhase: s.dashPhase, lengths: s.dash)).copy(strokingWithWidth: s.lineWidth, lineCap: s.lineCap, lineJoin: s.lineJoin, miterLimit: s.miterLimit)) }
    public func trimmedPath(from a: CGFloat, to b: CGFloat) -> Path { Path(own.part(from: a, to: b)) }
    public enum Element: Equatable, Sendable { case move(to: CGPoint), line(to: CGPoint), quadCurve(to: CGPoint, control: CGPoint), curve(to: CGPoint, control1: CGPoint, control2: CGPoint), closeSubpath }
    public func forEach(_ body: (Element) -> Void) {
        withoutActuallyEscaping(body) { body in own.applyWithBlock { e in
            let p = e.pointee.points
            switch e.pointee.type {
            case .moveToPoint: body(.move(to: p[0]))
            case .addLineToPoint: body(.line(to: p[0]))
            case .addQuadCurveToPoint: body(.quadCurve(to: p[1], control: p[0]))
            case .addCurveToPoint: body(.curve(to: p[2], control1: p[0], control2: p[1]))
            default: body(.closeSubpath)
            }
        } }
    }
    public func path(in rect: CGRect) -> Path { self }
}

public enum RoundedCornerStyle: Sendable { case circular, continuous }
public struct RectangleCornerRadii: Hashable, Sendable, Animatable {
    public var topLeading: CGFloat, bottomLeading: CGFloat, bottomTrailing: CGFloat, topTrailing: CGFloat
    public init(topLeading: CGFloat = 0, bottomLeading: CGFloat = 0, bottomTrailing: CGFloat = 0, topTrailing: CGFloat = 0) { (self.topLeading, self.bottomLeading, self.bottomTrailing, self.topTrailing) = (topLeading, bottomLeading, bottomTrailing, topTrailing) }
    public var animatableData: AnimatablePair<AnimatablePair<CGFloat, CGFloat>, AnimatablePair<CGFloat, CGFloat>> { get { AnimatablePair(AnimatablePair(topLeading, bottomLeading), AnimatablePair(bottomTrailing, topTrailing)) } set { (topLeading, bottomLeading, bottomTrailing, topTrailing) = (newValue.first.first, newValue.first.second, newValue.second.first, newValue.second.second) } }
}

public enum ShapeRole: Sendable { case fill, stroke, separator }
public nonisolated protocol Shape: Sendable, Animatable, View { nonisolated func path(in rect: CGRect) -> Path; nonisolated static var role: ShapeRole { get }; nonisolated func sizeThatFits(_ p: ProposedViewSize) -> CGSize }
extension Shape { public nonisolated static var role: ShapeRole { .fill }; public nonisolated func sizeThatFits(_ p: ProposedViewSize) -> CGSize { p.replacingUnspecifiedDimensions() } }
extension Shape { public var body: _ShapeView<Self, ForegroundStyle> { _ShapeView(shape: self, style: ForegroundStyle(), fill: FillStyle()) } }
public nonisolated protocol InsettableShape: Shape { associatedtype InsetShape: InsettableShape; nonisolated func inset(by: CGFloat) -> InsetShape }
public struct _ShapeView<S: Shape, I: ShapeStyle>: ShapeView { public let shape: S; let style: I, fill: FillStyle, under: AnyView?, line: StrokeStyle?; nonisolated init(shape: S, style: I, fill: FillStyle, under: AnyView? = nil, line: StrokeStyle? = nil) { (self.shape, self.style, self.fill, self.under, self.line) = (shape, style, fill, under, line) } }
public protocol ShapeView<Content>: Basic { associatedtype Content: Shape; nonisolated var shape: Content { get } }

public struct Rectangle: InsettableShape { public nonisolated init() {}; public nonisolated func path(in r: CGRect) -> Path { Path(r) }; public nonisolated func inset(by n: CGFloat) -> InsetOf<Self> { InsetOf(self, n) } }
public struct RoundedRectangle: InsettableShape {
    public var cornerSize: CGSize, style: RoundedCornerStyle
    public nonisolated init(cornerRadius: CGFloat, style: RoundedCornerStyle = .continuous) { (cornerSize, self.style) = (CGSize(width: cornerRadius, height: cornerRadius), style) }
    public nonisolated init(cornerSize: CGSize, style: RoundedCornerStyle = .continuous) { (self.cornerSize, self.style) = (cornerSize, style) }
    public nonisolated func path(in r: CGRect) -> Path { Path(roundedRect: r, cornerSize: cornerSize, style: style) }
    public nonisolated func inset(by n: CGFloat) -> RoundedRectangle_Inset { RoundedRectangle_Inset(base: self, by: n) }
    public nonisolated var animatableData: AnimatablePair<CGFloat, CGFloat> { get { AnimatablePair(cornerSize.width, cornerSize.height) } set { cornerSize = CGSize(width: newValue.first, height: newValue.second) } }
}
/// The corners get smaller as the rectangle does.
public struct RoundedRectangle_Inset: InsettableShape {
    let base: RoundedRectangle, by: CGFloat
    public nonisolated func path(in r: CGRect) -> Path { let c = base.cornerSize; return Path(roundedRect: r.insetBy(dx: by, dy: by), cornerSize: CGSize(width: max(0, c.width - by), height: max(0, c.height - by)), style: base.style) }
    public nonisolated func inset(by n: CGFloat) -> Self { Self(base: base, by: by + n) }
}
public struct UnevenRoundedRectangle: InsettableShape {
    public var cornerRadii: RectangleCornerRadii, style: RoundedCornerStyle
    public nonisolated init(cornerRadii: RectangleCornerRadii, style: RoundedCornerStyle = .continuous) { (self.cornerRadii, self.style) = (cornerRadii, style) }
    public nonisolated init(topLeadingRadius a: CGFloat = 0, bottomLeadingRadius b: CGFloat = 0, bottomTrailingRadius c: CGFloat = 0, topTrailingRadius d: CGFloat = 0, style: RoundedCornerStyle = .continuous) { self.init(cornerRadii: RectangleCornerRadii(topLeading: a, bottomLeading: b, bottomTrailing: c, topTrailing: d), style: style) }
    public nonisolated func path(in r: CGRect) -> Path { Path(roundedRect: r, cornerRadii: cornerRadii, style: style) }
    public nonisolated func inset(by n: CGFloat) -> InsetOf<Self> { InsetOf(self, n) }
    public nonisolated var animatableData: RectangleCornerRadii.AnimatableData { get { cornerRadii.animatableData } set { cornerRadii.animatableData = newValue } }
}
public struct Capsule: InsettableShape { let style: RoundedCornerStyle; public nonisolated init(style: RoundedCornerStyle = .continuous) { self.style = style }; public nonisolated func path(in r: CGRect) -> Path { Path(roundedRect: r, cornerRadius: min(r.width, r.height) / 2, style: style) }; public nonisolated func inset(by n: CGFloat) -> InsetOf<Self> { InsetOf(self, n) } }
public struct Circle: InsettableShape {
    public nonisolated init() {}
    public nonisolated func path(in r: CGRect) -> Path { let d = min(r.width, r.height); return Path(ellipseIn: CGRect(x: r.midX - d / 2, y: r.midY - d / 2, width: d, height: d)) }
    public nonisolated func inset(by n: CGFloat) -> InsetOf<Self> { InsetOf(self, n) }
    public nonisolated func sizeThatFits(_ p: ProposedViewSize) -> CGSize { let s = p.replacingUnspecifiedDimensions(), d = min(s.width, s.height); return CGSize(width: d, height: d) }
}
public struct Ellipse: InsettableShape { public nonisolated init() {}; public nonisolated func path(in r: CGRect) -> Path { Path(ellipseIn: r) }; public nonisolated func inset(by n: CGFloat) -> InsetOf<Self> { InsetOf(self, n) } }
public struct ContainerRelativeShape: InsettableShape { public nonisolated init() {}; public nonisolated func path(in r: CGRect) -> Path { Path(r) }; public nonisolated func inset(by n: CGFloat) -> InsetOf<Self> { InsetOf(self, n) } }
public struct InsetOf<S: Shape>: InsettableShape { let base: S, by: CGFloat; nonisolated init(_ s: S, _ n: CGFloat) { (base, by) = (s, n) }; public nonisolated func path(in r: CGRect) -> Path { base.path(in: r.insetBy(dx: by, dy: by)) }; public nonisolated func inset(by n: CGFloat) -> Self { Self(base, by + n) } }
public struct AnyShape: Shape { let own: any Shape; public nonisolated init<S: Shape>(_ s: S) { own = s }; public nonisolated func path(in r: CGRect) -> Path { own.path(in: r) }; public nonisolated func sizeThatFits(_ p: ProposedViewSize) -> CGSize { own.sizeThatFits(p) } }
extension Shape where Self == Rectangle { public nonisolated static var rect: Rectangle { Rectangle() } }
extension Shape where Self == Circle { public nonisolated static var circle: Circle { Circle() } }
extension Shape where Self == Capsule { public nonisolated static var capsule: Capsule { Capsule() }; public nonisolated static func capsule(style: RoundedCornerStyle) -> Capsule { Capsule(style: style) } }
extension Shape where Self == Ellipse { public nonisolated static var ellipse: Ellipse { Ellipse() } }
extension Shape where Self == RoundedRectangle { public nonisolated static func rect(cornerRadius: CGFloat, style: RoundedCornerStyle = .continuous) -> RoundedRectangle { RoundedRectangle(cornerRadius: cornerRadius, style: style) } }
extension Shape where Self == UnevenRoundedRectangle { public nonisolated static func rect(cornerRadii: RectangleCornerRadii, style: RoundedCornerStyle = .continuous) -> UnevenRoundedRectangle { UnevenRoundedRectangle(cornerRadii: cornerRadii, style: style) }; public nonisolated static func rect(topLeadingRadius a: CGFloat = 0, bottomLeadingRadius b: CGFloat = 0, bottomTrailingRadius c: CGFloat = 0, topTrailingRadius d: CGFloat = 0, style: RoundedCornerStyle = .continuous) -> UnevenRoundedRectangle { UnevenRoundedRectangle(topLeadingRadius: a, bottomLeadingRadius: b, bottomTrailingRadius: c, topTrailingRadius: d, style: style) } }

/// A shape made by changing the path of another one.
public struct Redrawn<S: Shape>: Shape { let base: S, change: @Sendable (Path, CGRect) -> Path; nonisolated init(_ s: S, _ c: @escaping @Sendable (Path, CGRect) -> Path) { (base, change) = (s, c) }; public nonisolated func path(in r: CGRect) -> Path { change(base.path(in: r), r) }; public nonisolated func sizeThatFits(_ p: ProposedViewSize) -> CGSize { base.sizeThatFits(p) } }
extension Shape {
    public nonisolated func fill<S: ShapeStyle>(_ s: S, style: FillStyle = FillStyle()) -> _ShapeView<Self, S> { _ShapeView(shape: self, style: s, fill: style) }
    public nonisolated func fill<S: ShapeStyle>(_ s: S = .foreground, eoFill: Bool, antialiased: Bool = true) -> _ShapeView<Self, S> { _ShapeView(shape: self, style: s, fill: FillStyle(eoFill: eoFill, antialiased: antialiased)) }
    public nonisolated func fill(style: FillStyle = FillStyle()) -> _ShapeView<Self, ForegroundStyle> { _ShapeView(shape: self, style: ForegroundStyle(), fill: style) }
    public nonisolated func stroke<S: ShapeStyle>(_ s: S, style: StrokeStyle, antialiased: Bool = true) -> _ShapeView<Self, S> { _ShapeView(shape: self, style: s, fill: FillStyle(antialiased: antialiased), line: style) }
    public nonisolated func stroke<S: ShapeStyle>(_ s: S, lineWidth: CGFloat = 1, antialiased: Bool = true) -> _ShapeView<Self, S> { stroke(s, style: StrokeStyle(lineWidth: lineWidth), antialiased: antialiased) }
    public nonisolated func stroke(style: StrokeStyle) -> some Shape { Redrawn(self) { p, _ in p.strokedPath(style) } }
    public nonisolated func stroke(lineWidth: CGFloat = 1) -> some Shape { stroke(style: StrokeStyle(lineWidth: lineWidth)) }
    public nonisolated func trim(from a: CGFloat = 0, to b: CGFloat = 1) -> some Shape { Redrawn(self) { p, _ in p.trimmedPath(from: a, to: b) } }
    public nonisolated func offset(_ p: CGPoint) -> some Shape { Redrawn(self) { q, _ in q.offsetBy(dx: p.x, dy: p.y) } }
    public nonisolated func offset(_ s: CGSize) -> some Shape { Redrawn(self) { q, _ in q.offsetBy(dx: s.width, dy: s.height) } }
    public nonisolated func offset(x: CGFloat = 0, y: CGFloat = 0) -> some Shape { Redrawn(self) { q, _ in q.offsetBy(dx: x, dy: y) } }
    public nonisolated func scale(x: CGFloat = 1, y: CGFloat = 1, anchor: UnitPoint = .center) -> some Shape { Redrawn(self) { q, r in let (cx, cy) = (r.minX + r.width * anchor.x, r.minY + r.height * anchor.y); return q.applying(CGAffineTransform(translationX: cx, y: cy).scaledBy(x: x, y: y).translatedBy(x: -cx, y: -cy)) } }
    public nonisolated func scale(_ k: CGFloat, anchor: UnitPoint = .center) -> some Shape { scale(x: k, y: k, anchor: anchor) }
    public nonisolated func rotation(_ a: Angle, anchor: UnitPoint = .center) -> some Shape { Redrawn(self) { q, r in let (cx, cy) = (r.minX + r.width * anchor.x, r.minY + r.height * anchor.y); return q.applying(CGAffineTransform(translationX: cx, y: cy).rotated(by: a.radians).translatedBy(x: -cx, y: -cy)) } }
    public nonisolated func transform(_ t: CGAffineTransform) -> some Shape { Redrawn(self) { q, _ in q.applying(t) } }
    public nonisolated func size(_ s: CGSize) -> some Shape { let base = self; return Redrawn(self) { _, r in base.path(in: CGRect(origin: r.origin, size: s)) } }
    public nonisolated func size(width: CGFloat, height: CGFloat) -> some Shape { size(CGSize(width: width, height: height)) }
}
extension InsettableShape {
    public nonisolated func strokeBorder<S: ShapeStyle>(_ s: S, style: StrokeStyle, antialiased: Bool = true) -> _ShapeView<InsetShape, S> { inset(by: style.lineWidth / 2).stroke(s, style: style, antialiased: antialiased) }
    public nonisolated func strokeBorder<S: ShapeStyle>(_ s: S = .foreground, lineWidth: CGFloat = 1, antialiased: Bool = true) -> _ShapeView<InsetShape, S> { strokeBorder(s, style: StrokeStyle(lineWidth: lineWidth), antialiased: antialiased) }
}
/// A shape painted once and then painted again on top.
extension ShapeView {
    public nonisolated func fill<S: ShapeStyle>(_ s: S = .foreground, style: FillStyle = FillStyle()) -> _ShapeView<Content, S> { _ShapeView(shape: shape, style: s, fill: style, under: AnyView(self)) }
    public nonisolated func stroke<S: ShapeStyle>(_ s: S, style: StrokeStyle, antialiased: Bool = true) -> _ShapeView<Content, S> { _ShapeView(shape: shape, style: s, fill: FillStyle(antialiased: antialiased), under: AnyView(self), line: style) }
    public nonisolated func stroke<S: ShapeStyle>(_ s: S, lineWidth: CGFloat = 1, antialiased: Bool = true) -> _ShapeView<Content, S> { stroke(s, style: StrokeStyle(lineWidth: lineWidth), antialiased: antialiased) }
}
extension ShapeView where Content: InsettableShape {
    public nonisolated func strokeBorder<S: ShapeStyle>(_ s: S, style: StrokeStyle, antialiased: Bool = true) -> _ShapeView<Content.InsetShape, S> { _ShapeView(shape: shape.inset(by: style.lineWidth / 2), style: s, fill: FillStyle(antialiased: antialiased), under: AnyView(self), line: style) }
    public nonisolated func strokeBorder<S: ShapeStyle>(_ s: S = .foreground, lineWidth: CGFloat = 1, antialiased: Bool = true) -> _ShapeView<Content.InsetShape, S> { strokeBorder(s, style: StrokeStyle(lineWidth: lineWidth), antialiased: antialiased) }
}
