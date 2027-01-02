import CoreGraphics

// Shapes made of another one, and what they look like as views.

public nonisolated struct OffsetShape<Content: Shape>: Shape {
    public var shape: Content, offset: CGSize
    public init(shape: Content, offset: CGSize) { (self.shape, self.offset) = (shape, offset) }
    public static var role: ShapeRole { Content.role }
    public func path(in r: CGRect) -> Path { shape.path(in: r).offsetBy(dx: offset.width, dy: offset.height) }
    public var animatableData: AnimatablePair<Content.AnimatableData, CGSize.AnimatableData> { get { AnimatablePair(shape.animatableData, offset.animatableData) } set { (shape.animatableData, offset.animatableData) = (newValue.first, newValue.second) } }
    public var layoutDirectionBehavior: LayoutDirectionBehavior { shape.layoutDirectionBehavior }
    public func sizeThatFits(_ p: ProposedViewSize) -> CGSize { shape.sizeThatFits(p) }
}
extension OffsetShape: InsettableShape where Content: InsettableShape { public nonisolated func inset(by n: CGFloat) -> OffsetShape<Content.InsetShape> { OffsetShape<Content.InsetShape>(shape: shape.inset(by: n), offset: offset) } }

public nonisolated struct ScaledShape<Content: Shape>: Shape {
    public var shape: Content, scale: CGSize, anchor: UnitPoint
    public init(shape: Content, scale: CGSize, anchor: UnitPoint = .center) { (self.shape, self.scale, self.anchor) = (shape, scale, anchor) }
    public static var role: ShapeRole { Content.role }
    public func path(in r: CGRect) -> Path { shape.path(in: r).applying(anchor.around(r) { $0.scaledBy(x: scale.width, y: scale.height) }) }
    public var animatableData: AnimatablePair<Content.AnimatableData, AnimatablePair<CGSize.AnimatableData, UnitPoint.AnimatableData>> {
        get { AnimatablePair(shape.animatableData, AnimatablePair(scale.animatableData, anchor.animatableData)) }
        set { (shape.animatableData, scale.animatableData, anchor.animatableData) = (newValue.first, newValue.second.first, newValue.second.second) }
    }
    public var layoutDirectionBehavior: LayoutDirectionBehavior { shape.layoutDirectionBehavior }
    public func sizeThatFits(_ p: ProposedViewSize) -> CGSize { shape.sizeThatFits(p) }
}

public nonisolated struct RotatedShape<Content: Shape>: Shape {
    public var shape: Content, angle: Angle, anchor: UnitPoint
    public init(shape: Content, angle: Angle, anchor: UnitPoint = .center) { (self.shape, self.angle, self.anchor) = (shape, angle, anchor) }
    public static var role: ShapeRole { Content.role }
    public func path(in r: CGRect) -> Path { shape.path(in: r).applying(anchor.around(r) { $0.rotated(by: angle.radians) }) }
    public var animatableData: AnimatablePair<Content.AnimatableData, AnimatablePair<Angle.AnimatableData, UnitPoint.AnimatableData>> {
        get { AnimatablePair(shape.animatableData, AnimatablePair(angle.animatableData, anchor.animatableData)) }
        set { (shape.animatableData, angle.animatableData, anchor.animatableData) = (newValue.first, newValue.second.first, newValue.second.second) }
    }
    public var layoutDirectionBehavior: LayoutDirectionBehavior { shape.layoutDirectionBehavior }
    public func sizeThatFits(_ p: ProposedViewSize) -> CGSize { shape.sizeThatFits(p) }
}
extension RotatedShape: InsettableShape where Content: InsettableShape { public nonisolated func inset(by n: CGFloat) -> RotatedShape<Content.InsetShape> { RotatedShape<Content.InsetShape>(shape: shape.inset(by: n), angle: angle, anchor: anchor) } }

public nonisolated struct TransformedShape<Content: Shape>: Shape {
    public var shape: Content, transform: CGAffineTransform
    public init(shape: Content, transform: CGAffineTransform) { (self.shape, self.transform) = (shape, transform) }
    public static var role: ShapeRole { Content.role }
    public func path(in r: CGRect) -> Path { shape.path(in: r).applying(transform) }
    public var animatableData: Content.AnimatableData { get { shape.animatableData } set { shape.animatableData = newValue } }
    public var layoutDirectionBehavior: LayoutDirectionBehavior { shape.layoutDirectionBehavior }
    public func sizeThatFits(_ p: ProposedViewSize) -> CGSize { shape.sizeThatFits(p) }
}

/// It takes all the room it is given, whatever the shape it is made from would.
public nonisolated struct _SizedShape<S: Shape>: Shape {
    public var shape: S, size: CGSize, anchor: UnitPoint
    public init(shape: S, size: CGSize, anchor: UnitPoint = .topLeading) { (self.shape, self.size, self.anchor) = (shape, size, anchor) }
    public static var role: ShapeRole { S.role }
    /// At another place than the beginning it forgets where its room is, as Apple's does.
    public func path(in r: CGRect) -> Path { shape.path(in: CGRect(origin: anchor == .topLeading ? r.origin : CGPoint(x: (r.width - size.width) * anchor.x, y: (r.height - size.height) * anchor.y), size: size)) }
    public var animatableData: AnimatablePair<S.AnimatableData, CGSize.AnimatableData> { get { AnimatablePair(shape.animatableData, size.animatableData) } set { (shape.animatableData, size.animatableData) = (newValue.first, newValue.second) } }
    public var layoutDirectionBehavior: LayoutDirectionBehavior { shape.layoutDirectionBehavior }
    public func sizeThatFits(_ p: ProposedViewSize) -> CGSize { p.replacingUnspecifiedDimensions() }
}

public nonisolated struct _TrimmedShape<S: Shape>: Shape {
    public var shape: S, startFraction: CGFloat, endFraction: CGFloat
    public init(shape: S, startFraction: CGFloat = 0, endFraction: CGFloat = 1) { (self.shape, self.startFraction, self.endFraction) = (shape, startFraction, endFraction) }
    public static var role: ShapeRole { S.role }
    public func path(in r: CGRect) -> Path { shape.path(in: r).trimmedPath(from: startFraction, to: endFraction) }
    public var animatableData: AnimatablePair<S.AnimatableData, AnimatablePair<CGFloat, CGFloat>> {
        get { AnimatablePair(shape.animatableData, AnimatablePair(startFraction, endFraction)) }
        set { (shape.animatableData, startFraction, endFraction) = (newValue.first, newValue.second.first, newValue.second.second) }
    }
    public var layoutDirectionBehavior: LayoutDirectionBehavior { shape.layoutDirectionBehavior }
    public func sizeThatFits(_ p: ProposedViewSize) -> CGSize { shape.sizeThatFits(p) }
}

public nonisolated struct _StrokedShape<S: Shape>: Shape {
    public var shape: S, style: StrokeStyle
    public init(shape: S, style: StrokeStyle) { (self.shape, self.style) = (shape, style) }
    public static var role: ShapeRole { .stroke }
    public func path(in r: CGRect) -> Path { shape.path(in: r).strokedPath(style) }
    public var animatableData: AnimatablePair<S.AnimatableData, StrokeStyle.AnimatableData> { get { AnimatablePair(shape.animatableData, style.animatableData) } set { (shape.animatableData, style.animatableData) = (newValue.first, newValue.second) } }
    public var layoutDirectionBehavior: LayoutDirectionBehavior { shape.layoutDirectionBehavior }
    public func sizeThatFits(_ p: ProposedViewSize) -> CGSize { shape.sizeThatFits(p) }
}

/// What two shapes make together, both in the same room.
nonisolated struct JoinedShape<A: Shape, B: Shape>: Shape {
    var one: A, other: B
    let how: @Sendable (Path, Path) -> Path
    func path(in r: CGRect) -> Path { how(one.path(in: r), other.path(in: r)) }
    var animatableData: AnimatablePair<A.AnimatableData, B.AnimatableData> { get { AnimatablePair(one.animatableData, other.animatableData) } set { (one.animatableData, other.animatableData) = (newValue.first, newValue.second) } }
}

extension UnitPoint {
    /// What is done to a path about this point of a room
    fileprivate nonisolated func around(_ r: CGRect, _ f: (CGAffineTransform) -> CGAffineTransform) -> CGAffineTransform {
        let (cx, cy) = (r.minX + r.width * x, r.minY + r.height * y)
        return f(CGAffineTransform(translationX: cx, y: cy)).translatedBy(x: -cx, y: -cy)
    }
}

extension Shape {
    public nonisolated func stroke(style: StrokeStyle) -> some Shape { _StrokedShape(shape: self, style: style) }
    public nonisolated func stroke(lineWidth: CGFloat = 1) -> some Shape { stroke(style: StrokeStyle(lineWidth: lineWidth)) }
    public nonisolated func trim(from a: CGFloat = 0, to b: CGFloat = 1) -> some Shape { _TrimmedShape(shape: self, startFraction: a, endFraction: b) }
    public nonisolated func offset(_ s: CGSize) -> OffsetShape<Self> { OffsetShape(shape: self, offset: s) }
    public nonisolated func offset(_ p: CGPoint) -> OffsetShape<Self> { OffsetShape(shape: self, offset: CGSize(width: p.x, height: p.y)) }
    public nonisolated func offset(x: CGFloat = 0, y: CGFloat = 0) -> OffsetShape<Self> { OffsetShape(shape: self, offset: CGSize(width: x, height: y)) }
    public nonisolated func scale(x: CGFloat = 1, y: CGFloat = 1, anchor: UnitPoint = .center) -> ScaledShape<Self> { ScaledShape(shape: self, scale: CGSize(width: x, height: y), anchor: anchor) }
    public nonisolated func scale(_ k: CGFloat, anchor: UnitPoint = .center) -> ScaledShape<Self> { scale(x: k, y: k, anchor: anchor) }
    public nonisolated func rotation(_ a: Angle, anchor: UnitPoint = .center) -> RotatedShape<Self> { RotatedShape(shape: self, angle: a, anchor: anchor) }
    public nonisolated func transform(_ t: CGAffineTransform) -> TransformedShape<Self> { TransformedShape(shape: self, transform: t) }
    public nonisolated func size(_ s: CGSize) -> some Shape { _SizedShape(shape: self, size: s) }
    public nonisolated func size(_ s: CGSize, anchor: UnitPoint) -> some Shape { _SizedShape(shape: self, size: s, anchor: anchor) }
    public nonisolated func size(width: CGFloat, height: CGFloat, anchor: UnitPoint) -> some Shape { size(CGSize(width: width, height: height), anchor: anchor) }
    public nonisolated func size(width: CGFloat, height: CGFloat) -> some Shape { size(CGSize(width: width, height: height)) }

    public nonisolated func intersection<T: Shape>(_ o: T, eoFill: Bool = false) -> some Shape { JoinedShape(one: self, other: o) { $0.intersection($1, eoFill: eoFill) } }
    public nonisolated func union<T: Shape>(_ o: T, eoFill: Bool = false) -> some Shape { JoinedShape(one: self, other: o) { $0.union($1, eoFill: eoFill) } }
    public nonisolated func subtracting<T: Shape>(_ o: T, eoFill: Bool = false) -> some Shape { JoinedShape(one: self, other: o) { $0.subtracting($1, eoFill: eoFill) } }
    public nonisolated func symmetricDifference<T: Shape>(_ o: T, eoFill: Bool = false) -> some Shape { JoinedShape(one: self, other: o) { $0.symmetricDifference($1, eoFill: eoFill) } }
    public nonisolated func lineIntersection<T: Shape>(_ o: T, eoFill: Bool = false) -> some Shape { JoinedShape(one: self, other: o) { $0.lineIntersection($1, eoFill: eoFill) } }
    public nonisolated func lineSubtraction<T: Shape>(_ o: T, eoFill: Bool = false) -> some Shape { JoinedShape(one: self, other: o) { $0.lineSubtraction($1, eoFill: eoFill) } }
}
extension Path {
    private nonisolated func rule(_ eo: Bool) -> CGPathFillRule { eo ? .evenOdd : .winding }
    public nonisolated func normalized(eoFill: Bool = true) -> Path { Path(cgPath.normalized(using: rule(eoFill))) }
    public nonisolated func intersection(_ o: Path, eoFill: Bool = false) -> Path { Path(cgPath.intersection(o.cgPath, using: rule(eoFill))) }
    public nonisolated func union(_ o: Path, eoFill: Bool = false) -> Path { Path(cgPath.union(o.cgPath, using: rule(eoFill))) }
    public nonisolated func subtracting(_ o: Path, eoFill: Bool = false) -> Path { Path(cgPath.subtracting(o.cgPath, using: rule(eoFill))) }
    public nonisolated func symmetricDifference(_ o: Path, eoFill: Bool = false) -> Path { Path(cgPath.symmetricDifference(o.cgPath, using: rule(eoFill))) }
    public nonisolated func lineIntersection(_ o: Path, eoFill: Bool = false) -> Path { Path(cgPath.lineIntersection(o.cgPath, using: rule(eoFill))) }
    public nonisolated func lineSubtraction(_ o: Path, eoFill: Bool = false) -> Path { Path(cgPath.lineSubtracting(o.cgPath, using: rule(eoFill))) }
}

// MARK: Painted

/// A shape with what it is painted with. One that is painted again has what it was before behind it.
protocol ShapeInked: ShapeView, Painted, Leaf {
    associatedtype Ink: ShapeStyle
    associatedtype Drawn_: Shape
    nonisolated var style: Ink { get }
    nonisolated var filled: FillStyle { get }
    /// Nil is filled.
    nonisolated var line: StrokeStyle? { get }
    nonisolated var behind: (any View)? { get }
    /// What the line goes along
    nonisolated func drawn(_ s: Content, _ line: StrokeStyle?) -> Drawn_
}
extension ShapeInked {
    nonisolated var line: StrokeStyle? { nil }
    nonisolated var behind: (any View)? { nil }
    nonisolated func drawn(_ s: Content, _ line: StrokeStyle?) -> Content { s }
}
public nonisolated struct _ShapeView<Content: Shape, Style: ShapeStyle>: ShapeView {
    public var shape: Content, style: Style, fillStyle: FillStyle
    public init(shape: Content, style: Style, fillStyle: FillStyle = FillStyle()) { (self.shape, self.style, self.fillStyle) = (shape, style, fillStyle) }
}
public nonisolated struct FillShapeView<Content: Shape, Style: ShapeStyle, Background: View>: ShapeView {
    public var shape: Content, style: Style, fillStyle: FillStyle, background: Background
    public init(shape: Content, style: Style, fillStyle: FillStyle, background: Background) { (self.shape, self.style, self.fillStyle, self.background) = (shape, style, fillStyle, background) }
}
public nonisolated struct StrokeShapeView<Content: Shape, Style: ShapeStyle, Background: View>: ShapeView {
    public var shape: Content, style: Style, strokeStyle: StrokeStyle, isAntialiased: Bool, background: Background
    public init(shape: Content, style: Style, strokeStyle: StrokeStyle, isAntialiased: Bool, background: Background) { (self.shape, self.style, self.strokeStyle, self.isAntialiased, self.background) = (shape, style, strokeStyle, isAntialiased, background) }
}
/// Its line lies within the shape.
public nonisolated struct StrokeBorderShapeView<Content: InsettableShape, Style: ShapeStyle, Background: View>: ShapeView {
    public var shape: Content, style: Style, strokeStyle: StrokeStyle, isAntialiased: Bool, background: Background
    public init(shape: Content, style: Style, strokeStyle: StrokeStyle, isAntialiased: Bool, background: Background) { (self.shape, self.style, self.strokeStyle, self.isAntialiased, self.background) = (shape, style, strokeStyle, isAntialiased, background) }
}
extension _ShapeView: ShapeInked { nonisolated var filled: FillStyle { fillStyle } }
extension FillShapeView: ShapeInked { nonisolated var filled: FillStyle { fillStyle }; nonisolated var behind: (any View)? { background } }
extension StrokeShapeView: ShapeInked {
    nonisolated var filled: FillStyle { FillStyle(antialiased: isAntialiased) }
    nonisolated var line: StrokeStyle? { strokeStyle }
    nonisolated var behind: (any View)? { background }
}
extension StrokeBorderShapeView: ShapeInked {
    nonisolated var filled: FillStyle { FillStyle(antialiased: isAntialiased) }
    nonisolated var line: StrokeStyle? { strokeStyle }
    nonisolated var behind: (any View)? { background }
    nonisolated func drawn(_ s: Content, _ line: StrokeStyle?) -> Content.InsetShape { s.inset(by: (line ?? strokeStyle).lineWidth / 2) }
}
extension ShapeInked {
    private var under: (any Painted)? {
        guard let behind, !(behind is EmptyView) else { return nil }
        return behind as? any Painted ?? unready("\(type(of: behind)) behind a shape")
    }
    var wash: (any ShapeStyle)? { under == nil ? style : nil }
    func paint(_ r: CGRect, _ e: EnvironmentValues, _ pen: Pen) {
        let r = pen.snap(r)
        under?.paint(r, e, pen)
        let line = line.map { pen.node?.now(2, $0) ?? $0 }
        let s = drawn(pen.node?.now(1, shape) ?? shape, line).lies(in: r, e.layoutDirection, by: pen.node?.boxes.first).outline, d = pen.dye(style, e)
        // Its edges are smooth, at Apple's too, whatever `isAntialiased` says.
        if let line { pen.stroke(s, in: r, d, line, e) } else { pen.fill(s, in: r, d, e, rule: filled.isEOFilled ? .evenOdd : .winding) }
    }
    func room(_ r: CGRect, _ e: EnvironmentValues) -> CGRect { let far = (line?.lineWidth ?? 0) / -2, all = drawn(shape, line).lies(in: r, e.layoutDirection, by: nil).boundingRect; return all.insetBy(dx: far, dy: far) }
    func begins(_ n: Node, _ was: EnvironmentValues, to new: Self, _ e: EnvironmentValues) {
        n.set(0, from: style, was, to: new.style, e)
        n.set(1, from: shape, was, to: new.shape, e)
        if let line, let to = new.line { n.set(2, from: line, was, to: to, e) }
    }
    func box(_ n: Node) -> Box {
        let s = drawn(shape, line), filled = filled, line = line
        return Filling(n, outline: { [weak n] room, p in let path = s.lies(in: room, n?.env.layoutDirection ?? .leftToRight, by: n?.boxes.first); return line.map { path.strokedPath($0).contains(p) } ?? path.contains(p, eoFill: filled.isEOFilled) }) { s.sizeThatFits($0) }
    }
}
/// A shape painted once and then painted again on top.
extension ShapeView {
    public nonisolated func fill<S: ShapeStyle>(_ s: S = .foreground, style: FillStyle = FillStyle()) -> FillShapeView<Content, S, Self> { FillShapeView(shape: shape, style: s, fillStyle: style, background: self) }
    public nonisolated func stroke<S: ShapeStyle>(_ s: S, style: StrokeStyle, antialiased: Bool = true) -> StrokeShapeView<Content, S, Self> { StrokeShapeView(shape: shape, style: s, strokeStyle: style, isAntialiased: antialiased, background: self) }
    public nonisolated func stroke<S: ShapeStyle>(_ s: S, lineWidth: CGFloat = 1, antialiased: Bool = true) -> StrokeShapeView<Content, S, Self> { stroke(s, style: StrokeStyle(lineWidth: lineWidth), antialiased: antialiased) }
}
extension ShapeView where Content: InsettableShape {
    public nonisolated func strokeBorder<S: ShapeStyle>(_ s: S = .foreground, style: StrokeStyle, antialiased: Bool = true) -> StrokeBorderShapeView<Content, S, Self> { StrokeBorderShapeView(shape: shape, style: s, strokeStyle: style, isAntialiased: antialiased, background: self) }
    public nonisolated func strokeBorder<S: ShapeStyle>(_ s: S = .foreground, lineWidth: CGFloat = 1, antialiased: Bool = true) -> StrokeBorderShapeView<Content, S, Self> { strokeBorder(s, style: StrokeStyle(lineWidth: lineWidth), antialiased: antialiased) }
}
