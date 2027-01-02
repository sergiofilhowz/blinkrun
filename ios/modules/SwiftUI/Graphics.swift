@_spi(Modules) import UIKit
/// What a canvas is asked to draw, in order. Each mark is kept with the state it was made in: they become px when somebody looks.
public struct GraphicsContext: @unchecked Sendable {
    public struct BlendMode: RawRepresentable, Hashable, Sendable {
        let own: CGBlendMode
        init(own: CGBlendMode) { self.own = own }
        public init(rawValue: Int32) { own = CGBlendMode(rawValue: rawValue) ?? .normal }
        public var rawValue: Int32 { own.rawValue }
        public static let normal = Self(own: .normal), multiply = Self(own: .multiply), screen = Self(own: .screen), overlay = Self(own: .overlay), darken = Self(own: .darken), lighten = Self(own: .lighten)
        public static let colorDodge = Self(own: .colorDodge), colorBurn = Self(own: .colorBurn), softLight = Self(own: .softLight), hardLight = Self(own: .hardLight), difference = Self(own: .difference), exclusion = Self(own: .exclusion)
        public static let hue = Self(own: .hue), saturation = Self(own: .saturation), color = Self(own: .color), luminosity = Self(own: .luminosity)
        public static let clear = Self(own: .clear), copy = Self(own: .copy), sourceIn = Self(own: .sourceIn), sourceOut = Self(own: .sourceOut), sourceAtop = Self(own: .sourceAtop)
        public static let destinationOver = Self(own: .destinationOver), destinationIn = Self(own: .destinationIn), destinationOut = Self(own: .destinationOut), destinationAtop = Self(own: .destinationAtop)
        public static let xor = Self(own: .xor), plusDarker = Self(own: .plusDarker), plusLighter = Self(own: .plusLighter)
    }
    public struct Shading: Sendable {
        indirect enum Own: Sendable { case backdrop, foreground, color(Color), style(any ShapeStyle), palette([Shading]), linear(Gradient, CGPoint, CGPoint, GradientOptions), radial(any ShapeStyle, CGPoint, CGFloat, CGPoint, CGFloat, GradientOptions), conic(Gradient, CGPoint, Angle, GradientOptions), tiled(Image, CGPoint, CGRect, CGFloat) }
        let own: Own
        public static let foreground = Self(own: .foreground), backdrop = Self(own: .backdrop)
        public static func color(_ c: Color) -> Self { Self(own: .color(c)) }
        public static func color(_ s: Color.RGBColorSpace = .sRGB, red: Double, green: Double, blue: Double, opacity: Double = 1) -> Self { color(Color(s, red: red, green: green, blue: blue, opacity: opacity)) }
        public static func color(_ s: Color.RGBColorSpace = .sRGB, white: Double, opacity: Double = 1) -> Self { color(Color(s, white: white, opacity: opacity)) }
        public static func style<S: ShapeStyle>(_ s: S) -> Self { Self(own: .style(s)) }
        public static func palette(_ all: [Self]) -> Self { Self(own: .palette(all)) }
        public static func linearGradient(_ g: Gradient, startPoint a: CGPoint, endPoint b: CGPoint, options: GradientOptions = []) -> Self { Self(own: .linear(g, a, b, options)) }
        public static func radialGradient(_ g: Gradient, center: CGPoint, startRadius a: CGFloat, endRadius b: CGFloat, options: GradientOptions = []) -> Self { Self(own: .radial(g, center, a, center, b, options)) }
        public static func radialGradient(_ g: AnyGradient, startCenter c: CGPoint, startRadius a: CGFloat, endCenter d: CGPoint, endRadius b: CGFloat, options: GradientOptions = []) -> Self { Self(own: .radial(g, c, a, d, b, options)) }
        public static func meshGradient(_ m: MeshGradient) -> Self { style(m) }
        public static func conicGradient(_ g: Gradient, center: CGPoint, angle: Angle = .zero, options: GradientOptions = []) -> Self { Self(own: .conic(g, center, angle, options)) }
        public static func tiledImage(_ i: Image, origin: CGPoint = .zero, sourceRect: CGRect = CGRect(x: 0, y: 0, width: 1, height: 1), scale: CGFloat = 1) -> Self { Self(own: .tiled(i, origin, sourceRect, scale)) }
    }
    public struct GradientOptions: OptionSet, Sendable { public let rawValue: UInt32; public init(rawValue: UInt32) { self.rawValue = rawValue }; public static let `repeat` = Self(rawValue: 1), mirror = Self(rawValue: 2), linearColor = Self(rawValue: 4) }
    public struct ClipOptions: OptionSet, Sendable { public let rawValue: UInt32; public init(rawValue: UInt32) { self.rawValue = rawValue }; public static let inverse = Self(rawValue: 1) }
    public struct Filter: Sendable {
        let parts: @Sendable (EnvironmentValues) -> [ListFilter]
        /// What it is in linear light, if that isn't the same between two turns of the light: a colour that it has goes there too, or stays what it is.
        private var light: (@Sendable (EnvironmentValues) -> [ListFilter])?
        var inLight: Self { let own = self; return Self(turn: turn) { e in own.turn != nil ? [] : own.light?(e) ?? [.toLinear] + own.parts(e) + [.fromLinear] } }
        private var asItIs: Self { var f = self; f.light = parts; return f }
        /// Not a filter of colours, but a place in space for all that is drawn so far.
        var turn: ProjectionTransform?
        init(turn: ProjectionTransform? = nil, _ p: @escaping @Sendable (EnvironmentValues) -> [ListFilter]) { (parts, self.turn) = (p, turn) }
        private static func colors(_ m: [CGFloat]) -> Self { Self { _ in [.colors(m)] } }
        public static func projectionTransform(_ m: ProjectionTransform) -> Self { Self(turn: m) { _ in [] } }
        public static func shadow(color: Color = Color(.sRGBLinear, white: 0, opacity: 0.33), radius: CGFloat, x: CGFloat = 0, y: CGFloat = 0, blendMode: BlendMode = .normal, options: ShadowOptions = []) -> Self {
            Self { e in
                let by = CGSize(width: x, height: y), c = color.seen(in: e)
                return [options.isEmpty && blendMode == .normal ? .shadow(by, radius, c) : .shade(by, radius, c, blendMode.own, above: options.contains(.shadowAbove), only: options.contains(.shadowOnly), inverted: options.contains(.invertsAlpha))]
            }.asItIs
        }
        public static func colorMultiply(_ c: Color) -> Self {
            func by(_ r: Float, _ g: Float, _ b: Float, _ a: Float) -> ListFilter { .colors([CGFloat(r), 0, 0, 0, 0, 0, CGFloat(g), 0, 0, 0, 0, 0, CGFloat(b), 0, 0, 0, 0, 0, CGFloat(a), 0]) }
            var f = Self { e in let c = c.resolve(in: e); return [by(c.red, c.green, c.blue, c.opacity)] }
            f.light = { e in let c = c.resolve(in: e); return [.toLinear, by(c.linearRed, c.linearGreen, c.linearBlue, c.opacity), .fromLinear] }
            return f
        }
        public static func colorMatrix(_ m: ColorMatrix) -> Self { colors([m.r1, m.r2, m.r3, m.r4, m.r5, m.g1, m.g2, m.g3, m.g4, m.g5, m.b1, m.b2, m.b3, m.b4, m.b5, m.a1, m.a2, m.a3, m.a4, m.a5].map { CGFloat($0) }) }
        public static func colorMatrix(_ m: ColorMatrix, isPremultiplied: Bool) -> Self { let plain = colorMatrix(m); return isPremultiplied ? Self { [.withAlpha] + plain.parts($0) + [.withoutAlpha] } : plain }
        /// The colour, wherever something is and as far as it is there.
        public static func alphaMultiply(_ c: Color) -> Self { Self { e in let c = c.resolve(in: e); return [.colors([0, 0, 0, 0, CGFloat(c.red), 0, 0, 0, 0, CGFloat(c.green), 0, 0, 0, 0, CGFloat(c.blue), 0, 0, 0, CGFloat(c.opacity), 0])] } }
        public static func hueRotation(_ a: Angle) -> Self { Self { _ in [.hue(CGFloat(a.radians))] } }
        public static func saturation(_ v: Double) -> Self { Self { _ in [.saturation(CGFloat(v))] } }
        public static func brightness(_ v: Double) -> Self { let b = CGFloat(v); return colors([1, 0, 0, 0, b, 0, 1, 0, 0, b, 0, 0, 1, 0, b, 0, 0, 0, 1, 0]) }
        public static func contrast(_ v: Double) -> Self { let c = CGFloat(v), t = (1 - c) / 2; return colors([c, 0, 0, 0, t, 0, c, 0, 0, t, 0, 0, c, 0, t, 0, 0, 0, 1, 0]) }
        public static func colorInvert(_ v: Double = 1) -> Self { let a = CGFloat(v), k = 1 - 2 * a; return colors([k, 0, 0, 0, a, 0, k, 0, 0, a, 0, 0, k, 0, a, 0, 0, 0, 1, 0]) }
        public static func grayscale(_ v: Double) -> Self { saturation(1 - max(0, min(1, v))) }
        public static var luminanceToAlpha: Self { Self { _ in [.lightness] } }
        public static func blur(radius: CGFloat, options: BlurOptions = []) -> Self { Self { _ in [.blur(radius)] } }
        public static func alphaThreshold(min: Double, max: Double = 1, color: Color = .black) -> Self {
            Self { e in let c = color.resolve(in: e); return [.threshold(CGFloat(min), CGFloat(max)), .colors([0, 0, 0, 0, CGFloat(c.red), 0, 0, 0, 0, CGFloat(c.green), 0, 0, 0, 0, CGFloat(c.blue), 0, 0, 0, CGFloat(c.opacity), 0])] }.asItIs
        }
    }
    public struct BlurOptions: OptionSet, Sendable { public let rawValue: UInt32; public init(rawValue: UInt32) { self.rawValue = rawValue }; public static let opaque = Self(rawValue: 1), dithersResult = Self(rawValue: 2) }
    public struct ShadowOptions: OptionSet, Sendable { public let rawValue: UInt32; public init(rawValue: UInt32) { self.rawValue = rawValue }; public static let shadowAbove = Self(rawValue: 1), shadowOnly = Self(rawValue: 2), invertsAlpha = Self(rawValue: 4), disablesGroup = Self(rawValue: 8) }
    public struct FilterOptions: OptionSet, Sendable { public let rawValue: UInt32; public init(rawValue: UInt32) { self.rawValue = rawValue }; public static let linearColor = Self(rawValue: 1) }
    public struct ResolvedText {
        let own: Text, env: EnvironmentValues
        public var shading = Shading.foreground
        private func lines(_ s: CGSize) -> TextLines { drawn(in: s).1 }
        func drawn(in s: CGSize) -> (NSAttributedString, TextLines) { MainActor.assumeIsolated { let t = own.attributed(env).inOneColour; return (t, t.lines(width: s.width.isFinite ? s.width : .infinity, atMost: env.lineLimit ?? 0, font: env.words)) } }
        /// Where its words are, for whoever draws them: the words, their lines, where these begin, and the room of it all
        @MainActor func place<R>(_ r: CGRect?, _ at: CGPoint, _ anchor: UnitPoint, _ f: (NSAttributedString, TextLines, CGPoint, CGRect) -> R) -> R {
            let size = r?.size ?? CGSize(width: CGFloat.infinity, height: .infinity), all = measure(in: size), from = r?.origin ?? CGPoint(x: at.x - all.width * anchor.x, y: at.y - all.height * anchor.y), (text, laid) = drawn(in: size)
            return f(text, laid.aligned(all.width, env, false), from, CGRect(origin: from, size: all))
        }
        public func measure(in s: CGSize) -> CGSize { let l = lines(s).size, k = env.displayScale; return CGSize(width: (l.width * k - 0.001).rounded(.up) / k, height: (l.height * k - 0.001).rounded(.up) / k) }
        public func firstBaseline(in s: CGSize) -> CGFloat { lines(s).lines.first?.baseline ?? 0 }
        public func lastBaseline(in s: CGSize) -> CGFloat { lines(s).lines.last?.baseline ?? 0 }
    }
    public struct ResolvedImage {
        let own: Image, env: EnvironmentValues
        public var shading: Shading?
        public var size: CGSize { own.natural(env) }
        /// From the top
        public var baseline: CGFloat { let high = size.height, s = own.sign(env); return s.map { high - $0.baseline(env.symbolLook) + $0.free(env.symbolLook).bottom } ?? high }
    }
    /// A view among the canvas's symbols, as it is drawn by itself.
    public struct ResolvedSymbol { let list: DisplayList; public let size: CGSize }
    @MainActor final class Book {
        private let all: any View, env: EnvironmentValues, room: CGSize
        private var found: [AnyHashable: ResolvedSymbol?] = [:]
        init(_ v: any View, _ e: EnvironmentValues, _ room: CGSize) { (all, env, self.room) = (v, e, room) }
        /// It is the first view with this name, and could be as large as the canvas.
        func find<ID: Hashable>(_ id: ID) -> ResolvedSymbol? {
            if let had = found[id] { return had }
            func only<C: View>(_ c: C) -> any View { Only(tag: id, content: c, isOne: true) }
            let v = HostView(frame: .zero), e = env, size: CGSize
            v.host.still = true
            v.host.more = { $0 = e }
            v.host.show(only(all))
            size = v.host.size(ProposedViewSize(room))
            v.frame = CGRect(origin: .zero, size: size)
            v.layoutIfNeeded()
            let list = DisplayList(), none = !Options<ID>(under: v.host.root).all.contains { $0.tag == id }
            if !none { v.layer.writeOwn(into: list, scale: e.displayScale) }
            v.host.end()
            let one = none ? nil : ResolvedSymbol(list: list, size: size)
            found[id] = one
            return one
        }
    }
    var book: Book?

    public enum Mark { case fill(Path, Shading, FillStyle), stroke(Path, Shading, StrokeStyle), text(ResolvedText, CGRect?, CGPoint, UnitPoint), image(ResolvedImage, CGRect?, CGPoint, UnitPoint), layer([Drawn]), symbol(ResolvedSymbol, CGRect), letters(LaidLine, Range<Int>, CGSize), core(CGContext) }
    /// What cuts a mark off: a path in the canvas's own space, or how opaque other marks are.
    enum Clip { case path(Path, evenOdd: Bool, inverse: Bool), layer([Drawn], CGAffineTransform, Double, inverse: Bool) }
    /// A mark and how things stood when it was made. What cuts it off is in the canvas's own space.
    public struct Drawn { let mark: Mark, opacity: Double, blend: BlendMode, transform: CGAffineTransform, clips: [Clip], filters: [Filter] }
    final class Marks { var all: [Drawn] = [] }
    private func add(_ m: Mark) { marks.all.append(Drawn(mark: m, opacity: opacity, blend: blendMode, transform: transform, clips: clips, filters: filters)) }
    let marks = Marks()
    public var opacity = 1.0, blendMode = BlendMode.normal, transform = CGAffineTransform.identity
    public internal(set) var environment = EnvironmentValues()
    var clips: [Clip] = [], filters: [Filter] = []
    /// What is left of the canvas, in the space that one draws in: all of it where only something is left out.
    public var clipBoundingRect: CGRect {
        clips.reduce(room) {
            switch $1 {
            case .path(let p, _, false): $0.intersection(p.boundingRect)
            case .layer(let all, let t, _, false): $0.intersection(MainActor.assumeIsolated { Self.bounds(all, environment, t) })
            default: $0
            }
        }.applying(transform.inverted())
    }
    /// The canvas, and of a layer's what is left of it where that begins
    var room = CGRect.zero
    /// What some marks cover in the space that `t` leads to, with what their filters put around it
    @MainActor private static func bounds(_ all: [Drawn], _ e: EnvironmentValues, _ t: CGAffineTransform) -> CGRect {
        all.reduce(.null) { r, d in
            guard d.opacity > 0 else { return r }
            let to = d.transform.concatenating(t)
            func seen(_ r: CGRect) -> CGRect { r.applying(to) }
            func isBlank(_ s: Shading) -> Bool { if case .color(let c) = s.own { c.resolve(in: e).opacity == 0 } else { false } }
            var all: CGRect = switch d.mark {
            case .fill(let p, let s, _): isBlank(s) ? .null : seen(p.boundingRect)
            case .stroke(let p, let s, let how): isBlank(s) ? .null : seen(p.strokedPath(how).boundingRect)
            case .text(let t, let r, let at, let anchor): seen(t.place(r, at, anchor) { s, l, p, _ in s.covered(l, at: p, font: t.env.words, scale: t.env.displayScale) ?? .null })
            case .image(let i, let r, let at, let anchor): seen(r ?? CGRect(x: at.x - i.size.width * anchor.x, y: at.y - i.size.height * anchor.y, width: i.size.width, height: i.size.height))
            case .symbol(_, let r): seen(r)
            case .layer(let all): bounds(all, e, to)
            default: .infinite
            }
            let long = hypot(t.a, t.b)
            for f in d.filters.flatMap({ $0.parts(e) }) where !all.isNull && all != .infinite {
                switch f {
                case .blur(let s): all = all.insetBy(dx: -3 * s * long, dy: -3 * s * long)
                case .shadow(let by, let s, _), .shade(let by, let s, _, _, _, _, _): all = all.union(all.offsetBy(dx: by.width * long, dy: by.height * long).insetBy(dx: -2.8 * s * long, dy: -2.8 * s * long))
                default: break
                }
            }
            for c in d.clips { if case .path(let p, _, false) = c { all = all.intersection(p.boundingRect.applying(t)) } }
            return r.union(all)
        }
    }
    public mutating func scaleBy(x: CGFloat, y: CGFloat) { transform = transform.scaledBy(x: x, y: y) }
    public mutating func translateBy(x: CGFloat, y: CGFloat) { transform = transform.translatedBy(x: x, y: y) }
    public mutating func rotate(by a: Angle) { transform = transform.rotated(by: a.radians) }
    public mutating func concatenate(_ t: CGAffineTransform) { transform = t.concatenating(transform) }
    public mutating func clip(to p: Path, style: FillStyle = FillStyle(), options: ClipOptions = []) { clips.append(.path(p.applying(transform), evenOdd: style.isEOFilled, inverse: options.contains(.inverse))) }
    public mutating func clipToLayer(opacity: Double = 1, options: ClipOptions = [], content: (inout GraphicsContext) throws -> Void) rethrows { clips.append(.layer(try inner(content), transform, opacity, inverse: options.contains(.inverse))) }
    /// The one that is added last comes first.
    public mutating func addFilter(_ f: Filter, options: FilterOptions = []) { filters.insert(options.contains(.linearColor) ? f.inLight : f, at: 0) }
    public func resolve(_ t: Text) -> ResolvedText { ResolvedText(own: t, env: environment) }
    /// A symbol is only as large as what is painted of it, and fills what it is drawn in with that.
    public func resolve(_ i: Image) -> ResolvedImage { ResolvedImage(own: i.symbolName != nil && !i.stretches ? i.resizable() : i, env: environment) }
    public func resolve(_ s: Shading) -> Shading { s }
    public func resolveSymbol<ID: Hashable>(id: ID) -> ResolvedSymbol? { MainActor.assumeIsolated { book?.find(id) } }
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
    public func draw(_ s: ResolvedSymbol, in r: CGRect) { add(.symbol(s, r)) }
    public func draw(_ s: ResolvedSymbol, at p: CGPoint, anchor: UnitPoint = .center) { draw(s, in: CGRect(x: p.x - s.size.width * anchor.x, y: p.y - s.size.height * anchor.y, width: s.size.width, height: s.size.height)) }
    public func draw(_ l: Text.Layout.Line, options: Text.Layout.DrawingOptions = []) { add(.letters(l.of, l.of.all, l.moved)) }
    public func draw(_ l: Text.Layout.Run, options: Text.Layout.DrawingOptions = []) { add(.letters(l.line.of, l.units, l.line.moved)) }
    public func draw(_ l: Text.Layout.RunSlice, options: Text.Layout.DrawingOptions = []) { add(.letters(l.run.line.of, l.units, l.run.line.moved)) }
    private func inner(_ content: (inout GraphicsContext) throws -> Void) rethrows -> [Drawn] { var c = GraphicsContext(); (c.environment, c.book, c.room) = (environment, book, clipBoundingRect); try content(&c); return c.marks.all }
    public func drawLayer(content: (inout GraphicsContext) throws -> Void) rethrows { add(.layer(try inner(content))) }
    public func withCGContext(content: (CGContext) throws -> Void) rethrows { let c = CGContext(marksIn: .zero); try content(c); add(.core(c)) }
}
/// Five numbers for each part of a colour: what of red, green, blue and alpha becomes it, and what is added.
@frozen public struct ColorMatrix: Equatable, Sendable {
    public var r1: Float = 1, r2: Float = 0, r3: Float = 0, r4: Float = 0, r5: Float = 0
    public var g1: Float = 0, g2: Float = 1, g3: Float = 0, g4: Float = 0, g5: Float = 0
    public var b1: Float = 0, b2: Float = 0, b3: Float = 1, b4: Float = 0, b5: Float = 0
    public var a1: Float = 0, a2: Float = 0, a3: Float = 0, a4: Float = 1, a5: Float = 0
    public init() {}
}
extension Text.Layout { public struct DrawingOptions: OptionSet, Sendable { public let rawValue: UInt32; public init(rawValue: UInt32) { self.rawValue = rawValue }; public static let disablesSubpixelQuantization = Self(rawValue: 1) } }
public struct Canvas<Symbols: View>: Basic {
    public var symbols: Symbols, renderer: (inout GraphicsContext, CGSize) -> Void, isOpaque: Bool, colorMode: ColorRenderingMode, rendersAsynchronously: Bool
    public nonisolated init(opaque: Bool = false, colorMode: ColorRenderingMode = .nonLinear, rendersAsynchronously: Bool = false, renderer: @escaping (inout GraphicsContext, CGSize) -> Void, @ViewBuilder symbols: () -> Symbols) { (self.renderer, isOpaque, self.colorMode, self.rendersAsynchronously, self.symbols) = (renderer, opaque, colorMode, rendersAsynchronously, symbols()) }
}
extension Canvas where Symbols == EmptyView { public nonisolated init(opaque: Bool = false, colorMode: ColorRenderingMode = .nonLinear, rendersAsynchronously: Bool = false, renderer: @escaping (inout GraphicsContext, CGSize) -> Void) { self.init(opaque: opaque, colorMode: colorMode, rendersAsynchronously: rendersAsynchronously, renderer: renderer) { EmptyView() } } }

/// Where a canvas is. Once all is in its place it is asked what it draws, as it would be for a frame, and again when that, its
/// size or something that it read is another.
final class InkBox: Box {
    private var ink: (inout GraphicsContext, CGSize) -> Void, symbols: (any View)?, drawn: CGSize?, listed = false
    /// What it drew last.
    private(set) var marks: [GraphicsContext.Drawn] = []
    init(_ n: Node, _ ink: @escaping (inout GraphicsContext, CGSize) -> Void, _ symbols: (any View)? = nil) { (self.ink, self.symbols) = (ink, symbols); super.init(n) }
    override func measure(_ p: ProposedViewSize) -> CGSize { p.replacingUnspecifiedDimensions() }
    override func forget() { super.forget(); drawn = nil }
    override func place(_ g: Ground) { if drawn != frame.size { waits() } }
    func take(_ other: @escaping (inout GraphicsContext, CGSize) -> Void, _ symbols: (any View)? = nil) { (ink, self.symbols) = (other, symbols); drawn = nil; waits() }
    private func waits() { if !listed, let h = node?.host { listed = true; h.draws(self) } }
    /// Whether it could be drawn: it is on the screen, and there is something of it.
    func draw(_ h: Host) -> Bool {
        guard let node, !node.gone, node.boxes.first === self else { return true }
        guard canvas != nil, h.still || h.shows(node) else { return false }
        listed = false
        drawn = frame.size
        guard frame.width > 0, frame.height > 0 else { return true }
        var c = GraphicsContext()
        (c.environment, c.room) = (env, CGRect(origin: .zero, size: frame.size))
        if let symbols { c.book = GraphicsContext.Book(symbols, env, frame.size) }
        withObservationTracking { ink(&c, frame.size) } onChange: { [weak self] in
            DispatchQueue.main.async { if let self, self.drawn != nil { self.drawn = nil; self.waits() } }
        }
        marks = c.marks.all
        return true
    }
}
