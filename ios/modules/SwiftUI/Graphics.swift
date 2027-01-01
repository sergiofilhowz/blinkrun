@_spi(Modules) import UIKit
/// What a canvas is asked to draw, in order. Each mark is kept with the state it was made in: they become px when somebody looks.
public struct GraphicsContext: @unchecked Sendable {
    public struct BlendMode: Hashable, Sendable { let own: SwiftUI.BlendMode; public static let normal = Self(own: .normal), multiply = Self(own: .multiply), screen = Self(own: .screen), overlay = Self(own: .overlay), darken = Self(own: .darken), lighten = Self(own: .lighten), plusLighter = Self(own: .plusLighter), sourceAtop = Self(own: .sourceAtop), destinationOut = Self(own: .destinationOut), destinationOver = Self(own: .destinationOver); public static let clear = Self(own: .destinationOut), copy = Self(own: .normal), sourceIn = Self(own: .sourceAtop) }
    public struct Shading: Sendable {
        indirect enum Own: Sendable { case backdrop, foreground, color(Color), style(any ShapeStyle), palette([Shading]), linear(Gradient, CGPoint, CGPoint), radial(Gradient, CGPoint, CGFloat, CGFloat), conic(Gradient, CGPoint, Angle), tiled(Image, CGPoint, CGRect, CGFloat) }
        let own: Own
        public static let foreground = Self(own: .foreground), backdrop = Self(own: .backdrop)
        public static func color(_ c: Color) -> Self { Self(own: .color(c)) }
        public static func color(_ s: Color.RGBColorSpace = .sRGB, red: Double, green: Double, blue: Double, opacity: Double = 1) -> Self { color(Color(s, red: red, green: green, blue: blue, opacity: opacity)) }
        public static func color(_ s: Color.RGBColorSpace = .sRGB, white: Double, opacity: Double = 1) -> Self { color(Color(s, white: white, opacity: opacity)) }
        public static func style<S: ShapeStyle>(_ s: S) -> Self { Self(own: .style(s)) }
        public static func palette(_ all: [Self]) -> Self { Self(own: .palette(all)) }
        public static func linearGradient(_ g: Gradient, startPoint a: CGPoint, endPoint b: CGPoint, options: GradientOptions = []) -> Self { Self(own: .linear(g, a, b)) }
        public static func radialGradient(_ g: Gradient, center: CGPoint, startRadius a: CGFloat, endRadius b: CGFloat, options: GradientOptions = []) -> Self { Self(own: .radial(g, center, a, b)) }
        public static func conicGradient(_ g: Gradient, center: CGPoint, angle: Angle = .zero, options: GradientOptions = []) -> Self { Self(own: .conic(g, center, angle)) }
        public static func tiledImage(_ i: Image, origin: CGPoint = .zero, sourceRect: CGRect = CGRect(x: 0, y: 0, width: 1, height: 1), scale: CGFloat = 1) -> Self { Self(own: .tiled(i, origin, sourceRect, scale)) }
    }
    public struct GradientOptions: OptionSet, Sendable { public let rawValue: UInt32; public init(rawValue: UInt32) { self.rawValue = rawValue }; public static let `repeat` = Self(rawValue: 1), mirror = Self(rawValue: 2), linearColor = Self(rawValue: 4) }
    public struct ClipOptions: OptionSet, Sendable { public let rawValue: UInt32; public init(rawValue: UInt32) { self.rawValue = rawValue }; public static let inverse = Self(rawValue: 1) }
    public struct Filter: Sendable {
        let name: String, values: [any Sendable]
        public static func blur(radius: CGFloat, options: BlurOptions = []) -> Self { Self(name: "blur", values: [radius]) }
        public static func shadow(color: Color = Color(.sRGBLinear, white: 0, opacity: 0.33), radius: CGFloat, x: CGFloat = 0, y: CGFloat = 0, blendMode: BlendMode = .normal, options: ShadowOptions = []) -> Self { Self(name: "shadow", values: [color, radius, x, y]) }
        public static func colorMultiply(_ c: Color) -> Self { Self(name: "colorMultiply", values: [c]) }
        public static func brightness(_ v: Double) -> Self { Self(name: "brightness", values: [v]) }
        public static func saturation(_ v: Double) -> Self { Self(name: "saturation", values: [v]) }
        public static func alphaThreshold(min: Double, max: Double = 1, color: Color = .black) -> Self { Self(name: "alphaThreshold", values: [min, max, color]) }
    }
    public struct BlurOptions: OptionSet, Sendable { public let rawValue: UInt32; public init(rawValue: UInt32) { self.rawValue = rawValue }; public static let opaque = Self(rawValue: 1) }
    public struct ShadowOptions: OptionSet, Sendable { public let rawValue: UInt32; public init(rawValue: UInt32) { self.rawValue = rawValue }; public static let shadowOnly = Self(rawValue: 1), invertsAlpha = Self(rawValue: 2) }
    public struct FilterOptions: OptionSet, Sendable { public let rawValue: UInt32; public init(rawValue: UInt32) { self.rawValue = rawValue }; public static let linearColor = Self(rawValue: 1) }
    public struct ResolvedText {
        let own: Text, env: EnvironmentValues
        public var shading = Shading.foreground
        private func lines(_ s: CGSize) -> TextLines { drawn(in: s).1 }
        func drawn(in s: CGSize) -> (NSAttributedString, TextLines) { MainActor.assumeIsolated { let t = own.attributed(env); return (t, t.lines(width: s.width.isFinite ? s.width : .infinity, atMost: env.lineLimit ?? 0, font: env.words)) } }
        public func measure(in s: CGSize) -> CGSize { let l = lines(s).size, k = env.displayScale; return CGSize(width: (l.width * k - 0.001).rounded(.up) / k, height: (l.height * k - 0.001).rounded(.up) / k) }
        public func firstBaseline(in s: CGSize) -> CGFloat { lines(s).lines.first?.baseline ?? 0 }
        public func lastBaseline(in s: CGSize) -> CGFloat { lines(s).lines.last?.baseline ?? 0 }
    }
    public struct ResolvedImage { let own: Image, env: EnvironmentValues; public var shading: Shading?; public var size: CGSize { own.natural(env) }; public var baseline: CGFloat { size.height } }
    public struct ResolvedSymbol { public var size: CGSize { unready("the size of a view in a canvas") } }

    public enum Mark { case fill(Path, Shading, FillStyle), stroke(Path, Shading, StrokeStyle), text(ResolvedText, CGRect?, CGPoint, UnitPoint), image(ResolvedImage, CGRect?, CGPoint, UnitPoint), layer([Drawn]), letters(LaidLine, Range<Int>, CGSize), core(CGContext) }
    struct Clip { let path: Path, evenOdd: Bool, inverse: Bool }
    /// A mark and how things stood when it was made. What cuts it off is in the canvas's own space.
    public struct Drawn { let mark: Mark, opacity: Double, blend: BlendMode, transform: CGAffineTransform, clips: [Clip], filters: [Filter] }
    final class Marks { var all: [Drawn] = [] }
    private func add(_ m: Mark) { marks.all.append(Drawn(mark: m, opacity: opacity, blend: blendMode, transform: transform, clips: clips, filters: filters)) }
    let marks = Marks()
    public var opacity = 1.0, blendMode = BlendMode.normal, transform = CGAffineTransform.identity
    public internal(set) var environment = EnvironmentValues()
    var clips: [Clip] = [], filters: [Filter] = []
    public var clipBoundingRect: CGRect { clips.reduce(.infinite) { $1.inverse ? $0 : $0.intersection($1.path.boundingRect) } }
    public mutating func scaleBy(x: CGFloat, y: CGFloat) { transform = transform.scaledBy(x: x, y: y) }
    public mutating func translateBy(x: CGFloat, y: CGFloat) { transform = transform.translatedBy(x: x, y: y) }
    public mutating func rotate(by a: Angle) { transform = transform.rotated(by: a.radians) }
    public mutating func concatenate(_ t: CGAffineTransform) { transform = t.concatenating(transform) }
    public mutating func clip(to p: Path, style: FillStyle = FillStyle(), options: ClipOptions = []) { clips.append(Clip(path: p.applying(transform), evenOdd: style.isEOFilled, inverse: options.contains(.inverse))) }
    public mutating func clipToLayer(opacity: Double = 1, options: ClipOptions = [], content: (inout GraphicsContext) throws -> Void) rethrows { unready("a clip by a layer") as Void }
    public mutating func addFilter(_ f: Filter, options: FilterOptions = []) { filters.append(f) }
    public func resolve(_ t: Text) -> ResolvedText { ResolvedText(own: t, env: environment) }
    public func resolve(_ i: Image) -> ResolvedImage { ResolvedImage(own: i, env: environment) }
    public func resolve(_ s: Shading) -> Shading { s }
    public func resolveSymbol<ID: Hashable>(id: ID) -> ResolvedSymbol? { unready("a view in a canvas") }
    public func fill(_ p: Path, with s: Shading, style: FillStyle = FillStyle()) { add(.fill(p, s, style)) }
    public func stroke(_ p: Path, with s: Shading, style: StrokeStyle) { add(.stroke(p, s, style)) }
    public func stroke(_ p: Path, with s: Shading, lineWidth: CGFloat = 1) { stroke(p, with: s, style: StrokeStyle(lineWidth: lineWidth)) }
    public func draw(_ t: ResolvedText, in r: CGRect) { add(.text(t, r, r.origin, .topLeading)) }
    public func draw(_ t: ResolvedText, at p: CGPoint, anchor: UnitPoint = .center) { add(.text(t, nil, p, anchor)) }
    public func draw(_ t: Text, in r: CGRect) { draw(resolve(t), in: r) }
    public func draw(_ t: Text, at p: CGPoint, anchor: UnitPoint = .center) { draw(resolve(t), at: p, anchor: anchor) }
    public func draw(_ i: ResolvedImage, in r: CGRect, style: FillStyle = FillStyle()) { add(.image(i, r, r.origin, .topLeading)) }
    public func draw(_ i: ResolvedImage, at p: CGPoint, anchor: UnitPoint = .center) { add(.image(i, nil, p, anchor)) }
    public func draw(_ i: Image, in r: CGRect, style: FillStyle = FillStyle()) { draw(resolve(i), in: r) }
    public func draw(_ i: Image, at p: CGPoint, anchor: UnitPoint = .center) { draw(resolve(i), at: p, anchor: anchor) }
    public func draw(_ s: ResolvedSymbol, in r: CGRect) { unready("a view in a canvas") as Void }
    public func draw(_ s: ResolvedSymbol, at p: CGPoint, anchor: UnitPoint = .center) { unready("a view in a canvas") as Void }
    public func draw(_ l: Text.Layout.Line, options: Text.Layout.DrawingOptions = []) { add(.letters(l.of, l.of.line.range, l.moved)) }
    public func draw(_ l: Text.Layout.Run, options: Text.Layout.DrawingOptions = []) { add(.letters(l.line.of, l.units, l.line.moved)) }
    public func draw(_ l: Text.Layout.RunSlice, options: Text.Layout.DrawingOptions = []) { add(.letters(l.run.line.of, l.units, l.run.line.moved)) }
    public func drawLayer(content: (inout GraphicsContext) throws -> Void) rethrows { var c = GraphicsContext(); c.environment = environment; try content(&c); add(.layer(c.marks.all)) }
    public func withCGContext(content: (CGContext) throws -> Void) rethrows { let c = CGContext(marksIn: .zero); try content(c); add(.core(c)) }
}
extension Text.Layout { public struct DrawingOptions: OptionSet, Sendable { public let rawValue: UInt32; public init(rawValue: UInt32) { self.rawValue = rawValue }; public static let disablesSubpixelQuantization = Self(rawValue: 1) } }
public struct Canvas<Symbols: View>: Basic {
    public var symbols: Symbols, renderer: (inout GraphicsContext, CGSize) -> Void, isOpaque: Bool, rendersAsynchronously: Bool
    public nonisolated init(opaque: Bool = false, colorMode: ColorRenderingMode = .nonLinear, rendersAsynchronously: Bool = false, renderer: @escaping (inout GraphicsContext, CGSize) -> Void, @ViewBuilder symbols: () -> Symbols) { (self.renderer, isOpaque, self.rendersAsynchronously, self.symbols) = (renderer, opaque, rendersAsynchronously, symbols()) }
}
extension Canvas where Symbols == EmptyView { public nonisolated init(opaque: Bool = false, colorMode: ColorRenderingMode = .nonLinear, rendersAsynchronously: Bool = false, renderer: @escaping (inout GraphicsContext, CGSize) -> Void) { self.init(opaque: opaque, colorMode: colorMode, rendersAsynchronously: rendersAsynchronously, renderer: renderer) { EmptyView() } } }

/// Where a canvas is. Once all is in its place it is asked what it draws, as it would be for a frame, and again when that, its
/// size or something that it read is another.
final class InkBox: Box {
    private var ink: (inout GraphicsContext, CGSize) -> Void, drawn: CGSize?, listed = false
    /// What it drew last.
    private(set) var marks: [GraphicsContext.Drawn] = []
    init(_ n: Node, _ ink: @escaping (inout GraphicsContext, CGSize) -> Void) { self.ink = ink; super.init(n) }
    override func measure(_ p: ProposedViewSize) -> CGSize { p.replacingUnspecifiedDimensions() }
    override func forget() { super.forget(); drawn = nil }
    override func place(_ g: Ground) { if drawn != frame.size { waits() } }
    func take(_ other: @escaping (inout GraphicsContext, CGSize) -> Void) { ink = other; drawn = nil; waits() }
    private func waits() { if !listed, let h = node?.host { listed = true; h.draws(self) } }
    /// Whether it could be drawn: it is on the screen, and there is something of it.
    func draw(_ h: Host) -> Bool {
        guard let node, !node.gone, node.boxes.first === self else { return true }
        guard canvas != nil, h.still || h.shows(node) else { return false }
        listed = false
        drawn = frame.size
        guard frame.width > 0, frame.height > 0 else { return true }
        var c = GraphicsContext()
        c.environment = env
        withObservationTracking { ink(&c, frame.size) } onChange: { [weak self] in
            DispatchQueue.main.async { if let self, self.drawn != nil { self.drawn = nil; self.waits() } }
        }
        marks = c.marks.all
        return true
    }
}
