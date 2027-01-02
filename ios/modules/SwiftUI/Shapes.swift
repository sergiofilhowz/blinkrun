@_spi(Modules) import CoreGraphics
public struct Path: Hashable, LosslessStringConvertible, Shape, @unchecked Sendable {
    private var own: CGMutablePath
    /// What it is as long as nothing is added: the edge of a round thing looks different from that of a line around it.
    private var whole: Outline?
    public init() { own = CGMutablePath() }
    public init(_ p: CGPath) { own = p.mutableCopy()! }
    public init(_ r: CGRect) { self.init(); if !r.isNull { own.addRect(r); whole = .rect(r) } }
    public init(roundedRect r: CGRect, cornerSize c: CGSize, style: RoundedCornerStyle = .continuous) {
        self.init()
        if style == .continuous, c.width == c.height { let n = max(0, min(c.width, min(r.width, r.height) / 2)); own.addSmoothRect(r, radii: [n, n, n, n], middle: true); whole = .rounded(r, n) }
        else {
            let (x, y) = (min(c.width, r.width / 2), min(c.height, r.height / 2))
            own.addRoundedRect(in: r, cornerWidth: x, cornerHeight: y)
            if x == y { whole = .rounded(r, x, smooth: false) }
        }
    }
    public init(roundedRect r: CGRect, cornerRadius c: CGFloat, style: RoundedCornerStyle = .continuous) { self.init(roundedRect: r, cornerSize: CGSize(width: c, height: c), style: style) }
    public init(roundedRect r: CGRect, cornerRadii c: RectangleCornerRadii, style: RoundedCornerStyle = .continuous) {
        self.init()
        let most = min(r.width, r.height) / 2, of = { (v: CGFloat) in min(max(0, v), most) }
        let all = [of(c.topLeading), of(c.topTrailing), of(c.bottomTrailing), of(c.bottomLeading)]
        whole = .rounded(r, all, smooth: style == .continuous)
        if style == .continuous { own.addSmoothRect(r, radii: all, middle: true); return }
        own.move(to: CGPoint(x: r.minX + of(c.topLeading), y: r.minY))
        for (corner, next, k) in [(CGPoint(x: r.maxX, y: r.minY), CGPoint(x: r.maxX, y: r.maxY), c.topTrailing), (CGPoint(x: r.maxX, y: r.maxY), CGPoint(x: r.minX, y: r.maxY), c.bottomTrailing), (CGPoint(x: r.minX, y: r.maxY), r.origin, c.bottomLeading), (r.origin, CGPoint(x: r.maxX, y: r.minY), c.topLeading)] { if k > 0 { own.addArc(tangent1End: corner, tangent2End: next, radius: of(k)) } else { own.addLine(to: corner) } }
        own.closeSubpath()
    }
    public init(ellipseIn r: CGRect) { self.init(); own.addEllipse(in: r); whole = .ellipse(r) }
    public init(_ make: (inout Path) -> Void) { self.init(); make(&self) }
    /// What a path says of itself: the numbers of each step and a letter after them, as PDF has them, `q` for a curve with one point.
    public var description: String {
        // Without a step it is a rectangle that is nowhere, unless it was written as nothing.
        if own.isEmpty, whole == nil { return "inf inf m inf inf l inf inf l inf inf l h" }
        func n(_ p: CGPoint...) -> String { p.flatMap { [$0.x, $0.y] }.map { String(format: "%g", Double($0)) }.joined(separator: " ") }
        return own.steps.map { switch $0 { case .move(let p): n(p) + " m"; case .line(let p): n(p) + " l"; case .quad(let p, let c): n(c, p) + " q"; case .curve(let a, let b, let p): n(a, b, p) + " c"; case .close: "h" } }.joined(separator: " ")
    }
    /// The way back; nil if anything in it isn't a step. What goes on from nowhere is left out, and so are numbers without a letter at the end.
    public init?(_ s: String) {
        self.init()
        var all: [CGFloat] = []
        for w in s.split(whereSeparator: \.isWhitespace) {
            if let n = Double(w), n.isFinite { all.append(n); continue }
            let p = stride(from: 0, to: all.count - 1, by: 2).map { CGPoint(x: all[$0], y: all[$0 + 1]) }
            guard let many = ["m": 2, "l": 2, "q": 4, "v": 4, "c": 6, "re": 4, "h": 0][w], all.count == many else { return nil }
            defer { all = [] }
            guard w == "m" || w == "re" || !isEmpty else { continue }
            switch w {
            case "m": move(to: p[0])
            case "l": addLine(to: p[0])
            case "q": addQuadCurve(to: p[1], control: p[0])
            case "v": addCurve(to: p[1], control1: currentPoint ?? p[0], control2: p[0])
            case "c": addCurve(to: p[2], control1: p[0], control2: p[1])
            case "re": addRect(CGRect(x: all[0], y: all[1], width: all[2], height: all[3]))
            default: closeSubpath()
            }
        }
        if isEmpty { whole = .path(own) }
    }
    public var cgPath: CGPath { own.copy()! }
    /// As it goes to the list
    var outline: Outline { whole ?? .path(own.copy()!) }
    public var isEmpty: Bool { own.isEmpty }
    /// Of steps that somebody put together it is known to seven places.
    public var boundingRect: CGRect {
        let r = own.boundingBoxOfPath
        guard whole == nil, !r.isNull else { return r }
        let x = Float(r.minX), y = Float(r.minY)
        return CGRect(x: CGFloat(x), y: CGFloat(y), width: CGFloat(Float(r.maxX) - x), height: CGFloat(Float(r.maxY) - y))
    }
    public var currentPoint: CGPoint? { own.isEmpty ? nil : own.currentPoint }
    public func contains(_ p: CGPoint, eoFill: Bool = false) -> Bool { own.contains(p, using: eoFill ? .evenOdd : .winding) }
    public static func == (a: Path, b: Path) -> Bool { a.own == b.own }
    public func hash(into h: inout Hasher) { h.combine(own) }
    /// A path is a value: the first change of a copy makes it its own.
    private mutating func change(_ f: (CGMutablePath) -> Void) { if !isKnownUniquelyReferenced(&own) { own = own.mutableCopy()! }; whole = nil; f(own) }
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
    public func applying(_ t: CGAffineTransform) -> Path {
        var p = Path(own.mutableCopy(using: [t])!)
        // Moved, made larger or seen in a mirror it is still what it was.
        guard t.b == 0, t.c == 0, t.a != 0, t.d > 0 else { return p }
        p.whole = switch whole {
        case .rect(let r): .rect(r.applying(t))
        case .ellipse(let r): .ellipse(r.applying(t))
        case .rounded(let r, let c, let smooth) where abs(abs(t.a) - t.d) < 1e-6: .rounded(r.applying(t), (t.a < 0 ? [c[1], c[0], c[3], c[2]] : c).map { $0 * t.d }, smooth: smooth)
        default: nil
        }
        return p
    }
    public func offsetBy(dx: CGFloat, dy: CGFloat) -> Path { applying(CGAffineTransform(translationX: dx, y: dy)) }
    public func strokedPath(_ s: StrokeStyle) -> Path { Path((s.dash.isEmpty ? own : own.copy(dashingWithPhase: s.dashPhase, lengths: s.dash)).copy(strokingWithWidth: s.lineWidth, lineCap: s.lineCap, lineJoin: s.lineJoin, miterLimit: s.miterLimit)) }
    public func trimmedPath(from a: CGFloat, to b: CGFloat) -> Path { a <= 0 && b >= 1 ? self : Path(own.part(from: a, to: b)) }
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
public nonisolated protocol Shape: Sendable, Animatable, View { nonisolated func path(in rect: CGRect) -> Path; nonisolated static var role: ShapeRole { get }; nonisolated func sizeThatFits(_ p: ProposedViewSize) -> CGSize; nonisolated var layoutDirectionBehavior: LayoutDirectionBehavior { get } }
/// Whether what is drawn for words from the left is turned over for those from the right.
public enum LayoutDirectionBehavior: Hashable, Sendable { case fixed, mirrors(in: LayoutDirection); public static var mirrors: Self { .mirrors(in: .rightToLeft) } }
extension Shape { public nonisolated var layoutDirectionBehavior: LayoutDirectionBehavior { .mirrors } }
/// Those that are the same from both ends, and lie in their room wherever it is.
protocol Even: Shape {}
extension Even { public nonisolated var layoutDirectionBehavior: LayoutDirectionBehavior { .fixed } }
extension Rectangle: Even {}
extension RoundedRectangle: Even {}
extension RoundedRectangle_Inset: Even {}
extension Capsule: Even {}
extension Circle: Even {}
extension Ellipse: Even {}
extension Shape {
    /// Its path where words go this way. A shape is asked for it in a room that begins at zero, as some don't look where theirs does.
    @MainActor func lies(in r: CGRect, _ way: LayoutDirection, by b: Box? = nil) -> Path {
        let zero = CGRect(origin: .zero, size: r.size)
        if case .mirrors(let turned) = layoutDirectionBehavior, turned == way { return Within.asking(b, r.origin, mirrored: r.width) { path(in: zero) }.applying(CGAffineTransform(a: -1, b: 0, c: 0, d: 1, tx: r.maxX, ty: r.minY)) }
        if self is any Even { return path(in: r) }
        let p = Within.asking(b, r.origin) { path(in: zero) }
        return r.origin == .zero ? p : p.offsetBy(dx: r.minX, dy: r.minY)
    }
}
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
    public nonisolated func path(in r: CGRect) -> Path { let c = base.cornerSize, r = r.insetBy(dx: by, dy: by); return r.isNull ? Path() : Path(roundedRect: r, cornerSize: CGSize(width: max(0, c.width - by), height: max(0, c.height - by)), style: base.style) }
    public nonisolated func inset(by n: CGFloat) -> Self { Self(base: base, by: by + n) }
}
public struct UnevenRoundedRectangle: InsettableShape {
    public var cornerRadii: RectangleCornerRadii, style: RoundedCornerStyle
    public nonisolated init(cornerRadii: RectangleCornerRadii, style: RoundedCornerStyle = .continuous) { (self.cornerRadii, self.style) = (cornerRadii, style) }
    public nonisolated init(topLeadingRadius a: CGFloat = 0, bottomLeadingRadius b: CGFloat = 0, bottomTrailingRadius c: CGFloat = 0, topTrailingRadius d: CGFloat = 0, style: RoundedCornerStyle = .continuous) { self.init(cornerRadii: RectangleCornerRadii(topLeading: a, bottomLeading: b, bottomTrailing: c, topTrailing: d), style: style) }
    public nonisolated func path(in r: CGRect) -> Path { Path(roundedRect: r, cornerRadii: cornerRadii, style: style) }
    public nonisolated func inset(by n: CGFloat) -> UnevenRoundedRectangle_Inset { UnevenRoundedRectangle_Inset(base: self, by: n) }
    public nonisolated var animatableData: RectangleCornerRadii.AnimatableData { get { cornerRadii.animatableData } set { cornerRadii.animatableData = newValue } }
}
public struct UnevenRoundedRectangle_Inset: InsettableShape {
    var base: UnevenRoundedRectangle, by: CGFloat
    public nonisolated func path(in r: CGRect) -> Path {
        let c = base.cornerRadii
        return Path(roundedRect: r.insetBy(dx: by, dy: by), cornerRadii: RectangleCornerRadii(topLeading: max(0, c.topLeading - by), bottomLeading: max(0, c.bottomLeading - by), bottomTrailing: max(0, c.bottomTrailing - by), topTrailing: max(0, c.topTrailing - by)), style: base.style)
    }
    public nonisolated var animatableData: AnimatablePair<RectangleCornerRadii.AnimatableData, CGFloat> { get { AnimatablePair(base.animatableData, by) } set { base.animatableData = newValue.first; by = newValue.second } }
    public nonisolated func inset(by n: CGFloat) -> Self { Self(base: base, by: by + n) }
}
public struct Capsule: InsettableShape { let style: RoundedCornerStyle; public nonisolated init(style: RoundedCornerStyle = .continuous) { self.style = style }; public nonisolated func path(in r: CGRect) -> Path { Path(roundedRect: r, cornerRadius: min(r.width, r.height) / 2, style: style) }; public nonisolated func inset(by n: CGFloat) -> InsetOf<Self> { InsetOf(self, n) } }
public struct Circle: InsettableShape {
    public nonisolated init() {}
    public nonisolated func path(in r: CGRect) -> Path { let d = min(r.width, r.height); return Path(ellipseIn: CGRect(x: r.midX - d / 2, y: r.midY - d / 2, width: d, height: d)) }
    public nonisolated func inset(by n: CGFloat) -> InsetOf<Self> { InsetOf(self, n) }
    public nonisolated func sizeThatFits(_ p: ProposedViewSize) -> CGSize { let s = p.replacingUnspecifiedDimensions(), d = min(s.width, s.height); return CGSize(width: d, height: d) }
}
public struct Ellipse: InsettableShape { public nonisolated init() {}; public nonisolated func path(in r: CGRect) -> Path { Path(ellipseIn: r) }; public nonisolated func inset(by n: CGFloat) -> InsetOf<Self> { InsetOf(self, n) } }
public struct InsetOf<S: Shape>: InsettableShape { var base: S, by: CGFloat; public nonisolated var layoutDirectionBehavior: LayoutDirectionBehavior { base.layoutDirectionBehavior }; public nonisolated var animatableData: AnimatablePair<S.AnimatableData, CGFloat> { get { AnimatablePair(base.animatableData, by) } set { base.animatableData = newValue.first; by = newValue.second } }; nonisolated init(_ s: S, _ n: CGFloat) { (base, by) = (s, n) }; public nonisolated func path(in r: CGRect) -> Path { let r = r.insetBy(dx: by, dy: by); return r.isNull ? Path() : base.path(in: r) }; public nonisolated func inset(by n: CGFloat) -> Self { Self(base, by + n) } }
public struct AnyShape: Shape { let own: any Shape; public nonisolated init<S: Shape>(_ s: S) { own = s }; public nonisolated func path(in r: CGRect) -> Path { own.path(in: r) }; public nonisolated func sizeThatFits(_ p: ProposedViewSize) -> CGSize { own.sizeThatFits(p) } }
extension Shape where Self == Rectangle { public nonisolated static var rect: Rectangle { Rectangle() } }
extension Shape where Self == Circle { public nonisolated static var circle: Circle { Circle() } }
extension Shape where Self == Capsule { public nonisolated static var capsule: Capsule { Capsule() }; public nonisolated static func capsule(style: RoundedCornerStyle) -> Capsule { Capsule(style: style) } }
extension Shape where Self == Ellipse { public nonisolated static var ellipse: Ellipse { Ellipse() } }
extension Shape where Self == RoundedRectangle { public nonisolated static func rect(cornerRadius: CGFloat, style: RoundedCornerStyle = .continuous) -> RoundedRectangle { RoundedRectangle(cornerRadius: cornerRadius, style: style) } }
extension Shape where Self == UnevenRoundedRectangle { public nonisolated static func rect(cornerRadii: RectangleCornerRadii, style: RoundedCornerStyle = .continuous) -> UnevenRoundedRectangle { UnevenRoundedRectangle(cornerRadii: cornerRadii, style: style) }; public nonisolated static func rect(topLeadingRadius a: CGFloat = 0, bottomLeadingRadius b: CGFloat = 0, bottomTrailingRadius c: CGFloat = 0, topTrailingRadius d: CGFloat = 0, style: RoundedCornerStyle = .continuous) -> UnevenRoundedRectangle { UnevenRoundedRectangle(topLeadingRadius: a, bottomLeadingRadius: b, bottomTrailingRadius: c, topTrailingRadius: d, style: style) } }

/// A shape made by changing the path of another one, by numbers that can be between two others.
public struct Redrawn<S: Shape, D: VectorArithmetic & Sendable>: Shape {
    var base: S, by: D
    let change: @Sendable (Path, CGRect, D) -> Path
    /// Whether it takes all the room it is given, whatever the shape it is made from would.
    let fills: Bool
    nonisolated init(_ s: S, _ d: D, fills: Bool = false, _ c: @escaping @Sendable (Path, CGRect, D) -> Path) { (base, by, self.fills, change) = (s, d, fills, c) }
    public nonisolated var animatableData: AnimatablePair<S.AnimatableData, D> { get { AnimatablePair(base.animatableData, by) } set { base.animatableData = newValue.first; by = newValue.second } }
    public nonisolated func path(in r: CGRect) -> Path { change(base.path(in: r), r, by) }
    public nonisolated var layoutDirectionBehavior: LayoutDirectionBehavior { base.layoutDirectionBehavior }
    public nonisolated func sizeThatFits(_ p: ProposedViewSize) -> CGSize { fills ? p.replacingUnspecifiedDimensions() : base.sizeThatFits(p) }
}
extension Shape {
    public nonisolated func fill<S: ShapeStyle>(_ s: S, style: FillStyle = FillStyle()) -> _ShapeView<Self, S> { _ShapeView(shape: self, style: s, fill: style) }
    public nonisolated func fill<S: ShapeStyle>(_ s: S = .foreground, eoFill: Bool, antialiased: Bool = true) -> _ShapeView<Self, S> { _ShapeView(shape: self, style: s, fill: FillStyle(eoFill: eoFill, antialiased: antialiased)) }
    public nonisolated func fill(style: FillStyle = FillStyle()) -> _ShapeView<Self, ForegroundStyle> { _ShapeView(shape: self, style: ForegroundStyle(), fill: style) }
    public nonisolated func stroke<S: ShapeStyle>(_ s: S, style: StrokeStyle, antialiased: Bool = true) -> _ShapeView<Self, S> { _ShapeView(shape: self, style: s, fill: FillStyle(antialiased: antialiased), line: style) }
    public nonisolated func stroke<S: ShapeStyle>(_ s: S, lineWidth: CGFloat = 1, antialiased: Bool = true) -> _ShapeView<Self, S> { stroke(s, style: StrokeStyle(lineWidth: lineWidth), antialiased: antialiased) }
    public nonisolated func stroke(style: StrokeStyle) -> some Shape { Redrawn(self, style.animatableData) { p, _, d in var s = style; s.animatableData = d; return p.strokedPath(s) } }
    public nonisolated func stroke(lineWidth: CGFloat = 1) -> some Shape { stroke(style: StrokeStyle(lineWidth: lineWidth)) }
    public nonisolated func trim(from a: CGFloat = 0, to b: CGFloat = 1) -> some Shape { Redrawn(self, AnimatablePair(a, b)) { p, _, d in p.trimmedPath(from: d.first, to: d.second) } }
    public nonisolated func offset(_ p: CGPoint) -> some Shape { Redrawn(self, p.animatableData) { q, _, d in q.offsetBy(dx: d.first, dy: d.second) } }
    public nonisolated func offset(_ s: CGSize) -> some Shape { offset(CGPoint(x: s.width, y: s.height)) }
    public nonisolated func offset(x: CGFloat = 0, y: CGFloat = 0) -> some Shape { offset(CGPoint(x: x, y: y)) }
    public nonisolated func scale(x: CGFloat = 1, y: CGFloat = 1, anchor: UnitPoint = .center) -> some Shape { Redrawn(self, AnimatablePair(x, y)) { q, r, d in let (cx, cy) = (r.minX + r.width * anchor.x, r.minY + r.height * anchor.y); return q.applying(CGAffineTransform(translationX: cx, y: cy).scaledBy(x: d.first, y: d.second).translatedBy(x: -cx, y: -cy)) } }
    public nonisolated func scale(_ k: CGFloat, anchor: UnitPoint = .center) -> some Shape { scale(x: k, y: k, anchor: anchor) }
    public nonisolated func rotation(_ a: Angle, anchor: UnitPoint = .center) -> some Shape { Redrawn(self, a.radians) { q, r, d in let (cx, cy) = (r.minX + r.width * anchor.x, r.minY + r.height * anchor.y); return q.applying(CGAffineTransform(translationX: cx, y: cy).rotated(by: d).translatedBy(x: -cx, y: -cy)) } }
    public nonisolated func transform(_ t: CGAffineTransform) -> some Shape { Redrawn(self, EmptyAnimatableData()) { q, _, _ in q.applying(t) } }
    public nonisolated func size(_ s: CGSize) -> some Shape { let base = self; return Redrawn(self, s.animatableData, fills: true) { _, r, d in base.path(in: CGRect(origin: r.origin, size: CGSize(width: d.first, height: d.second))) } }
    public nonisolated func size(width: CGFloat, height: CGFloat) -> some Shape { size(CGSize(width: width, height: height)) }
}
extension InsettableShape {
    public nonisolated func strokeBorder(style: StrokeStyle, antialiased: Bool = true) -> some View { strokeBorder(.foreground, style: style, antialiased: antialiased) }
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
